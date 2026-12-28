"""Anima a Besta nova no Blender aberto (Blender MCP). Um gesto por personagem em gestos/, com chaves a mao; chifres e dedos seguem como mola.

Uso, sempre dentro da cena propria:
    exec(open(".../abre.py").read())
    with casa.dentro(): A.cria("Caveira")"""
import json
import math
import os
import runpy

import bpy
import numpy as np

import corpo as C

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = __import__("tempfile").gettempdir().replace("\\", "/") + "/nova"
FPS, GRAU, K, DIST = 60, math.pi / 180, C.K, C.DIST
CHEGA = {"": None, "salto": "CONSTANT", "passa": "BACK", "sai": (.22, .68, 0), "vai": (.42, .42, 0), "lento": (.42, .42, 0), "entra": (.55, .20, 1.9)}
LUGAR = {"x": ("location", 0, K), "z": ("location", 1, K), "y": ("location", 2, 1), "gira": ("rotation_euler", 2, -GRAU), "vira": ("rotation_euler", 1, GRAU), "tomba": ("rotation_euler", 0, GRAU)}


def abre_canal(c, v):
    """Um canal do gesto vira um ou mais (osso, propriedade, indice, valor). Nos pares, x e gira positivos vao para fora; gira = sentido do relogio."""
    peca, _, q = c.partition(".")
    out = []
    for osso, lado, parte in C.ficha()[2][peca]:
        if q in LUGAR:
            p, i, f = LUGAR[q]
            out.append((osso, p, i, v * f * (lado if q in ("x", "gira") else 1) * (parte if q == "gira" else 1)))
        elif q in ("s", "sx", "sz"):
            out += [(osso, "scale", i, v) for i in {"s": (0, 1, 2), "sx": (0,), "sz": (1,)}[q]]
        elif q in C.formas().get(osso, ()):
            out.append((osso, '["%s"]' % q, -1, v))
        else:
            raise ValueError("canal desconhecido: " + c)
    return out


neutro = lambda p: 1.0 if p == "scale" else 0.0


class Gesto:
    def __init__(self, dur):
        self.dur, self.canais, self.N = dur, {}, int(round(dur * FPS)) + 1

    def q(self, t):
        return int(round(t * FPS)) + 1

    def k(self, t, texto, chega=""):
        CHEGA[chega]
        tok, f = texto.split(), self.q(t)
        if len(tok) % 2 or f > self.N:
            raise ValueError("chave ruim em %.2f: %s" % (t, texto))
        for c, v in zip(tok[::2], tok[1::2]):
            for o, p, i, x in abre_canal(c, float(v)):
                self.canais.setdefault((o, p, i), {})[f] = (x, chega)
        return self

    def h(self, t):
        """Segura tudo ate t."""
        f = self.q(t)
        for ks in self.canais.values():
            a = [q for q in ks if q < f]
            if a and f not in ks:
                ks[f] = (ks[max(a)][0], "")
        return self

    def treme(self, t0, t1, canal, forca, passo=.05):
        n = max(2, int(round((t1 - t0) / passo)))
        base = {}
        for o, p, i, _ in abre_canal(canal, 0.0):
            q = {f: v for f, (v, _) in self.canais.get((o, p, i), {}).items() if f <= self.q(t0)}
            base[(o, p, i)] = q[max(q)] if q else neutro(p)
        for j in range(n + 1):
            w = 0 if j in (0, n) else (1 if j % 2 else -1)
            for o, p, i, x in abre_canal(canal, forca * w):
                self.canais.setdefault((o, p, i), {})[self.q(t0 + (t1 - t0) * j / n)] = (base[(o, p, i)] + x, "")
        return self


def arm():
    return next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")


def curva(act, o, p, i):
    return act.fcurve_ensure_for_datablock(arm(), 'pose.bones["%s"]%s' % (o, p if p.startswith("[") else "." + p), index=max(i, 0), group_name=o)


def malhas(on):
    for ob in arm().children:
        ob.hide_viewport = not on


def densa(fc, vals):
    fc.keyframe_points.clear()
    fc.keyframe_points.add(len(vals))
    co = np.empty(len(vals) * 2)
    co[::2], co[1::2] = np.arange(1, len(vals) + 1), vals
    fc.keyframe_points.foreach_set("co", co)
    for k in fc.keyframe_points:
        k.interpolation = "LINEAR"
    fc.update()


def cria(nome):
    g = runpy.run_path(os.path.join(AQUI, "gestos", nome + ".py"), init_globals={"Gesto": Gesto, "np": np, "math": math})["G"]
    return faz(g, nome)


def faz(g, nome):
    a = arm()
    a.animation_data_create()
    a.animation_data.action = None
    velha = bpy.data.actions.get("mv_" + nome)
    if velha:
        bpy.data.actions.remove(velha)
    act = bpy.data.actions.new("mv_" + nome)
    act.use_fake_user = True
    a.animation_data.action = act
    avisos = []
    ossos = [b.name for b in a.pose.bones if b.name != "Root"]
    todos = {(o, p, i) for o in ossos for p in ("location", "rotation_euler", "scale") for i in (0, 1, 2)} | {(o, '["%s"]' % q, -1) for o, ks in C.formas().items() for q in ks}
    for c in sorted(todos | set(g.canais)):
        o, p, i = c
        ks, n = dict(g.canais.get(c, {})), neutro(p)
        ks.setdefault(1, (n, ""))
        fs = sorted(ks)
        if abs(ks[fs[-1]][0] - ks[1][0]) > 1e-4:
            avisos.append("%s %s nao volta ao comeco" % (o, p))
        fc = curva(act, o, p, i)
        fc.keyframe_points.add(len(fs))
        for k, f in zip(fc.keyframe_points, fs):
            k.co = (f, ks[f][0])
            k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED"
        pts = list(fc.keyframe_points)
        for k, q, prox in zip(pts[:-1], pts[1:], fs[1:]):
            e = CHEGA[ks[prox][1]]
            if isinstance(e, str):
                k.interpolation, k.easing, k.back = e, "EASE_OUT", 1.4
                continue
            k.interpolation = "BEZIER"
            if e:
                dt, dv = q.co[0] - k.co[0], q.co[1] - k.co[1]
                k.handle_right_type = q.handle_left_type = "FREE"
                k.handle_right = (k.co[0] + e[0] * dt, k.co[1])
                q.handle_left = (q.co[0] - e[1] * dt, q.co[1] - e[2] * e[1] * dv)
        fc.update()
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, g.N
    act.use_frame_range, act.frame_start, act.frame_end = True, 1, g.N
    malhas(False)
    amolece(g, act)
    malhas(True)
    sc.frame_set(1)
    return g, avisos


def amolece(g, act):
    """Chifres e dedos: o giro pedido chega por mola, e o balanco do corpo puxa a ponta."""
    molas = C.ficha()[3]
    a, sc, N, dt = arm(), bpy.context.scene, g.N, 1 / FPS
    pe = {b: np.zeros((N, 2)) for b in molas}
    base = np.zeros((N, 3, 3))
    for f in range(N):
        sc.frame_set(f + 1)
        base[f] = a.pose.bones["Corpo"].matrix.to_3x3().normalized()
        for b in molas:
            h = a.pose.bones[b].head
            pe[b][f] = h.x, h.z
    fim = np.clip((N - 1 - np.arange(N)) / 14, 0, 1)
    ponta = {"Ponta": (0, 1), "Chifre": (.7, .7), "Dedo": (0, 1)}
    for b, (w, z, puxa) in molas.items():
        fc = curva(act, b, "rotation_euler", 2)
        alvo = np.array([fc.evaluate(f + 1) for f in range(N)])
        ac = np.zeros((N, 2))
        ac[1:-1] = (pe[b][2:] - 2 * pe[b][1:-1] + pe[b][:-2]) / dt ** 2
        ac = np.clip(-ac * .42, -60, 60)
        d = np.array(next(v for k, v in ponta.items() if b.startswith(k)), float)
        if b.startswith("Chifre"):
            d = d * [-1 if b.endswith("E") else 1, 1]
        if b.startswith("Dedo"):
            t = -C.DEDOS[int(b[-1]) - 1][1] * GRAU
            d = np.array([-math.sin(t), math.cos(t)])
        th, om, out = alvo[0], 0.0, np.zeros(N)
        for f in range(N):
            giro = th + math.atan2(base[f][2, 0], base[f][0, 0])
            e = np.array([d[0] * math.cos(giro) - d[1] * math.sin(giro), d[0] * math.sin(giro) + d[1] * math.cos(giro)])
            for k in range(4):
                m = alvo[max(f - 1, 0)] + (alvo[f] - alvo[max(f - 1, 0)]) * (k + 1) / 4
                om += (puxa * (e[0] * ac[f, 1] - e[1] * ac[f, 0]) + w * w * (m - th) - 2 * z * w * om) * dt / 4
                th += om * dt / 4
            out[f] = th
        densa(fc, alvo + (out - alvo) * fim)


def usa(nome):
    a = arm()
    act = bpy.data.actions["mv_" + nome]
    a.animation_data_create()
    a.animation_data.action, a.animation_data.action_slot = act, act.slots[0]
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, int(act.frame_range[1])
    return act


def confere(nome):
    """Pulos de um quadro para o outro, na tela."""
    act, a, sc = usa(nome), arm(), bpy.context.scene
    N, ossos = int(act.frame_range[1]), [b.name for b in a.pose.bones if b.name != "Root"]
    malhas(False)
    T = {o: np.zeros((N, 3)) for o in ossos}
    for f in range(N):
        sc.frame_set(f + 1)
        for o in ossos:
            T[o][f] = a.pose.bones[o].tail
    malhas(True)
    av = []
    for o, p in T.items():
        tela = np.c_[p[:, 0], p[:, 2]] * (DIST / (DIST + p[:, 1:2]))
        for q, lim, txt in ((np.diff(tela, axis=0), .40, "anda demais"), (tela[2:] - 2 * tela[1:-1] + tela[:-2], .28, "muda de repente")):
            ruim = [int(i) + 2 for i in np.flatnonzero(np.hypot(*q.T) > lim)]
            if ruim:
                av.append("%s %s: %s" % (o, txt, ruim[:10]))
    return av


def lente(nome):
    """Motion Lens na acao: nota, contrato e alertas altos."""
    import motion_lens as L
    act, sc = usa(nome), bpy.context.scene
    N = int(act.frame_range[1])
    malhas(False)
    sc.motion_lens_ground_z, sc.motion_lens_analyze_color = -10.0, False
    sc.motion_lens_bone_map = json.dumps(C.ficha()[4])
    pasta = os.path.join(SAIDA, "lens")
    os.makedirs(pasta, exist_ok=True)
    sc.motion_lens_output_dir = pasta
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": N})
    r = L.analyze_motion(bpy.context, armature_name=arm().name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
    with open(os.path.join(pasta, nome + ".txt"), "w", encoding="utf-8") as h:
        h.write(L.build_report(bpy.context, analysis=r))
    malhas(True)
    al = {}
    for i in r.all_issues:
        if i.severity == "ALTO":
            al.setdefault(i.kind, []).append((i.frame, i.bone))
    return r.overall_score, r.contract.get("violations"), al


NUM = {c: [int(x, 2) for x in s.split()] for c, s in {"0": "111 101 101 101 111", "1": "010 110 010 010 111", "2": "111 001 111 100 111", "3": "111 001 111 001 111", "4": "101 101 111 001 001",
                                                     "5": "111 100 111 001 111", "6": "111 100 111 101 111", "7": "111 001 010 010 010", "8": "111 101 111 101 111", "9": "111 101 111 001 111"}.items()}


def numero(im, n, x, y, e=2):
    for c in str(n):
        for l, b in enumerate(NUM[c]):
            for k in range(3):
                if b >> (2 - k) & 1:
                    im[y + l * e:y + l * e + e, x + k * e:x + k * e + e] = (.94, .91, .84)
        x += 4 * e


def pinta(f, tam):
    """Um quadro da cena sobre o fundo do jogo, 0..1, de cima para baixo."""
    sc = bpy.context.scene
    sc.render.resolution_percentage = max(1, round(tam * 100 / sc.render.resolution_x))
    os.makedirs(SAIDA, exist_ok=True)
    sc.render.filepath = os.path.join(SAIDA, "_q.png")
    sc.frame_set(f)
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(sc.render.filepath, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    p = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(p)
    bpy.data.images.remove(im)
    sc.render.resolution_percentage = 100
    p = p.reshape(h, w, 4)[::-1]
    return p[..., :3] * p[..., 3:] + np.array([8, 9, 11]) / 255 * (1 - p[..., 3:])


def salva(rgb, p):
    h, w = rgb.shape[:2]
    im = bpy.data.images.new("_folha", w, h, alpha=False)
    im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(np.dstack([rgb[::-1], np.ones((h, w), np.float32)]).astype(np.float32).ravel())
    im.filepath_raw, im.file_format = p, "PNG"
    im.save()
    bpy.data.images.remove(im)


def folha(nome, quadros=None, passo=4, cel=240, colunas=8, saida=None):
    act = usa(nome)
    quadros = quadros or list(range(1, int(act.frame_range[1]) + 1, passo))
    ims = [pinta(f, cel) for f in quadros]
    out = np.zeros((-(-len(ims) // colunas) * (cel + 3), colunas * (cel + 3), 3), np.float32) + .17
    for i, (f, im) in enumerate(zip(quadros, ims)):
        im = np.ascontiguousarray(im)
        numero(im, f, 5, 4)
        y, x = (i // colunas) * (cel + 3), (i % colunas) * (cel + 3)
        im = im[:cel, :cel]
        out[y:y + im.shape[0], x:x + im.shape[1]] = im
    p = saida or os.path.join(SAIDA, nome + ".png")
    salva(out, p)
    return p


