"""Anima a Besta no Blender aberto (Blender MCP). Cada gesto e um arquivo em gestos/, com chaves a mao; por cima, cada pedaco da
sobrancelha segue a curva pedida como mola: a ponta de fora chega atrasada e o balanco do rosto a puxa.

Uso, sempre dentro da cena propria:
    exec(open(".../abre.py").read())
    with casa.dentro(): A.testa("mostra")"""
import json
import math
import os
import runpy

import bpy
import numpy as np
from mathutils import Matrix, Vector

import corpo as C

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = __import__("tempfile").gettempdir().replace("\\", "/") + "/sob"
FPS, GRAU, K, DIST = 60, math.pi / 180, C.K, C.DIST
CHEGA = {"": None, "lin": "LINEAR", "salto": "CONSTANT", "passa": "BACK", "quica": "BOUNCE", "mola": "ELASTIC",
         "sai": (.22, .68, 0), "sai4": (.16, .84, 0), "vai": (.42, .42, 0), "lento": (.42, .42, 0), "vai4": (.62, .62, 0), "entra": (.55, .20, 1.9), "entra4": (.72, .14, 2.8)}
LUGAR = {"x": ("location", 0, 1), "z": ("location", 1, 1), "y": ("location", 2, 1), "gira": ("rotation_euler", 2, GRAU), "vira": ("rotation_euler", 1, GRAU), "tomba": ("rotation_euler", 0, GRAU)}
OSSO = {"corpo": "Corpo", "olhos": "Olhos", "olhoE": "OlhoE", "olhoD": "OlhoD", "boca": "Boca", "sob": "Sob", "sobE": "Sob", "sobD": "Sob", "carta1": "Carta1", "carta2": "Carta2", "carta3": "Carta3"}


def lente_ossos():
    """Papeis do Motion Lens: a cadeia do lado direito da sobrancelha faz as vezes do braco."""
    lado, n = C.TIRAS[C.QUAL][-1]
    m = n // 2 + 1 if lado == "M" else 1
    return {"Hips": "Corpo", "Head": "Boca", "RightHand": "%s%d" % (lado, n), "RightForeArm": "%s%d" % (lado, (m + n) // 2), "RightArm": "%s%d" % (lado, m), "LeftHand": "OlhoE", "LeftForeArm": "Olhos"}


_F = {}


def forma(nome, lado, n):
    """A linha do meio na forma pedida, com os mesmos n pontos repartidos por igual."""
    if (nome, lado, n) not in _F:
        q = C.suave(C.FORMAS[nome])
        q = np.vstack([(q * [-1, 1])[::-1][:-1], q]) if lado == "M" else q if lado == "D" else (q * [-1, 1])[::-1]
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
        k = np.linspace(0, s[-1], n)
        _F[nome, lado, n] = np.c_[np.interp(k, s, q[:, 0]), np.interp(k, s, q[:, 1])]
    return _F[nome, lado, n]


def linha_viva(lado, n, v):
    """Pontos da linha do meio da tira (icone, y para cima) e espessura, com os canais de um quadro."""
    p = C.juntas(lado, n)[1]
    x = p[:, 0]
    u = np.clip((x + .30) / .60, 0, 1)
    d = u * u * (3 - 2 * u)                          # quanto vale o lado direito; na monocelha os dois se misturam no meio
    m = lambda q: v[q + "E"] * (1 - d) + v[q + "D"] * d
    a = np.sqrt(x * x + .02)
    p = p + sum(v[f] * (forma(f, lado, n) - p) for f in C.FORMAS)
    y = p[:, 1] + m("alta") + m("tilt") * (a - .62) + m("arco") * (1 - ((np.abs(x) - .62) / .40) ** 2).clip(-1.2)
    y = y + v["onda"] * np.sin(v["fase"] * GRAU - 3.6 * x)
    return np.c_[p[:, 0], y], m("grossa")


SO_EXPRESSAO = {"alta": .30, "tilt": .40, "arco": .20, "grossa": 1.2}      # regra do criador: a sobrancelha nao sai do lugar nem vira objeto


def abre_canal(c, v):
    """Um canal do gesto vira um ou mais (osso, propriedade, indice, valor)."""
    peca, _, q = c.partition(".")
    if peca.startswith("sob") and v and abs(v) > SO_EXPRESSAO.get(q, 0):
        raise ValueError("a sobrancelha so faz expressao: %s %.2f" % (c, v))
    osso = OSSO[peca]
    if osso == "Sob" and (q in C.PADRAO or q + "D" in C.PADRAO):
        return [(osso, '["%s"]' % c, -1, v) for c in ([q] if q in C.PADRAO else [q + l for l in (peca[3:] or "ED")])]
    if peca == "boca" and q in C.BOCA_FORMAS:
        return [("Labio", '["%s"]' % q, -1, v)]
    if peca in ("olhos", "olhoE", "olhoD") and q in C.OLHO_FORMAS:
        return [(o, '["%s"]' % q, -1, v) for o in (("OlhoE", "OlhoD") if peca == "olhos" else (osso,))]
    if q == "frente":
        return [(osso, '["frente"]', -1, v)]
    if q in LUGAR:
        p, i, f = LUGAR[q]
        return [(osso, p, i, v * f)]
    if q in ("s", "sx", "sz"):
        return [("Labio" if peca == "boca" else osso, "scale", i, v) for i in {"s": (0, 1, 2), "sx": (0,), "sz": (1,)}[q]]
    raise ValueError("canal desconhecido: " + c)


VOLTA = "sob.alta 0 sob.tilt 0 sob.arco 0 sob.grossa 1 sob.erica 0 sob.onda 0 " + "".join("sob.%s 0 " % f for f in C.FORMAS)       # a sobrancelha no repouso


def neutro(o, p, i=-1):
    if o == "Sob" and p[0] == "[":
        return C.PADRAO[p[2:-2]]
    return 1.0 if p == "scale" and not o.startswith("Carta") else 0.0


# lugares da mesa de verdade, vistos da Besta: (x, z, y, tamanho, achatada pela perspectiva)
LUGARES = {"campo": (0, -3.29, 3.2, 1.29, .60), "vaga": (1.016, -3.315, 3.2, 1.29, .60), "seu": (0, -4.30, 3.2, 1.51, .70), "cemiterio": (2.594, -3.757, 3.2, 1.25, .60),
           "leque": (0, -2.30, .3, .8, 1), "mao1": (-1.0, -6.5, 5, 1.4, 1), "mao2": (0, -6.4, 5, 1.4, 1), "mao3": (1.0, -6.5, 5, 1.4, 1)}


class Gesto:
    def __init__(self, dur, laco=False, mole=1.0, solta=None, batida=None, mesa=False, azul=()):
        """mesa: o gesto vai ate a mesa e e gravado num quadro alto; azul: cartas que sao suas."""
        self.dur, self.laco, self.mole, self.solta, self.batida, self.mesa, self.azul = dur, laco, mole, solta, batida, mesa, azul
        self.canais, self.nomes, self.cola, self.voo = {}, {}, [], {}
        self.N = int(round(dur * FPS)) + 1

    def q(self, t):
        return int(round(t * FPS)) + 1

    def k(self, t, texto, chega=""):
        f = self.q(t)
        tok = texto.replace(",", " ").split()
        if len(tok) % 2:
            raise ValueError("canal sem valor em %.2f: %s" % (t, texto))
        if f > self.N:
            raise ValueError("chave em %.2f passa do fim (%.2f)" % (t, self.dur))
        CHEGA[chega]
        for c, v in zip(tok[::2], tok[1::2]):
            for o, p, i, x in abre_canal(c, float(v)):
                self.canais.setdefault((o, p, i), {})[f] = (x, chega)
                self.nomes.setdefault(c.partition(".")[0], set()).add((o, p, i))
        return self

    def carta(self, t, i, onde, chega="", gira=0, dx=0, dz=0, s=1.0):
        """A carta i pousada num lugar da mesa."""
        x, z, y, w, chata = LUGARES[onde]
        c = "carta%d." % i
        return self.k(t, " ".join("%s%s %.4f" % (c, q, v) for q, v in (("x", x + dx), ("z", z + dz), ("y", y), ("gira", gira), ("s", w * s), ("sz", w * s * chata))), chega)

    def solta_s(self, t, i, s, chega=""):
        return self.k(t, "carta%d.s %.3f carta%d.sz %.3f" % (i, s, i, s), chega)

    def h(self, t, pecas):
        """Segura o ultimo valor destas pecas ate t."""
        f = self.q(t)
        for p in pecas.replace(",", " ").split():
            for c in self.nomes.get(p, ()):
                antes = [q for q in self.canais[c] if q < f]
                if antes and f not in self.canais[c]:
                    self.canais[c][f] = (self.canais[c][max(antes)][0], "")
        return self

    def treme(self, t0, t1, canal, forca, passo=.04, cai=True):
        n = max(2, int(round((t1 - t0) / passo)))
        base = {}
        for o, p, i, _ in abre_canal(canal, 0.0):
            q = {f: v for f, (v, _) in self.canais.get((o, p, i), {}).items() if f <= self.q(t0)}
            base[(o, p, i)] = q[max(q)] if q else neutro(o, p, i)
        for j in range(n + 1):
            w = 0 if j in (0, n) else (1 if j % 2 else -1) * (1 - j / n * .8 if cai else 1)
            for o, p, i, x in abre_canal(canal, forca * w):
                self.canais.setdefault((o, p, i), {})[self.q(t0 + (t1 - t0) * j / n)] = (base[(o, p, i)] + x, "")
                self.nomes.setdefault(canal.partition(".")[0], set()).add((o, p, i))
        return self


    def bate(self, t, n, dura=.28, forca=.34, sobe=.07, cai=1.0):
        """Bater de asas: as pontas sobem devagar e descem com forca; o meio faz o contrario."""
        for i in range(n):
            f = forca * cai ** i
            self.k(t + dura * (i + .42), "sob.tilt %.3f sob.alta %.3f" % (f, -sobe * cai ** i), "vai")
            self.k(t + dura * (i + 1), "sob.tilt %.3f sob.alta %.3f" % (-f * .85, sobe * cai ** i), "sai")
        return self

    def gruda(self, i, t0, t1, onde="boca", em=(0, -.3), gira=0.0, entra=3, y=-.05, fixo=False):
        """A carta i anda presa: E, M ou D (ponta ou meio da sobrancelha), sob (ponto a partir do meio dela) ou boca. em = distancia (x, z)
        ate o centro da carta; fixo = a carta nao gira junto e a distancia vale na tela. entra = quadros para chegar la."""
        if onde != "boca":
            raise ValueError("carta so se prende na boca")
        self.cola.append((i, self.q(t0), self.q(t1), onde, em, gira * GRAU, entra, y, fixo))
        return self

    def lanca(self, i, alvo=(1.016, -3.315, 3.2), volta=540, quadros=20, some=200, deita=.60, forca=.15):
        """Depois de solta, a carta voa no rumo em que ia ate o alvo (x, z, y) e some."""
        self.voo[i] = (np.array(alvo, float), volta * GRAU, quadros, some, deita, forca)
        return self


def arm():
    return next(o for o in bpy.context.scene.objects if o.type == "ARMATURE" and o.name.startswith("Besta"))


def curva(act, o, p, i):
    return act.fcurve_ensure_for_datablock(arm(), 'pose.bones["%s"]%s' % (o, p if p.startswith("[") else "." + p), index=max(i, 0), group_name=o)


def malhas(on):
    for ob in arm().children:
        ob.hide_viewport = not on


def densa(fc, vals):
    for m in list(fc.modifiers):
        fc.modifiers.remove(m)
    fc.keyframe_points.clear()
    fc.keyframe_points.add(len(vals))
    co = np.empty(len(vals) * 2)
    co[::2], co[1::2] = np.arange(1, len(vals) + 1), vals
    fc.keyframe_points.foreach_set("co", co)
    for k in fc.keyframe_points:
        k.interpolation = "LINEAR"
    fc.update()


def cria(nome):
    g = runpy.run_path(os.path.join(AQUI, "gestos", nome + ".py"), init_globals={"Gesto": Gesto, "np": np, "math": math, "VOLTA": VOLTA})["G"]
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
    todos = {(o, p, i) for o in list(OSSO.values()) + ["Labio"] for p in ("location", "rotation_euler", "scale") for i in (0, 1, 2)}
    todos |= {("Olho" + l, '["%s"]' % q, -1) for q in C.OLHO_FORMAS for l in "ED"} | {("Labio", '["%s"]' % q, -1) for q in C.BOCA_FORMAS}
    todos |= {("Sob", '["%s"]' % q, -1) for q in C.PADRAO} | {("Carta%d" % i, '["frente"]', -1) for i in (1, 2, 3)}
    for c in sorted(todos | set(g.canais)):
        o, p, i = c
        ks = dict(g.canais.get(c, {}))
        n = neutro(o, p, i)
        if ks and min(ks) > 22 and not g.laco:       # quieto ate perto da primeira chave
            ks[min(ks) - 14] = (n, "")
        ks.setdefault(1, (n, ""))
        if g.laco:
            ks[g.N] = (ks[1][0] if p != '["fase"]' else ks.get(g.N, ks[1])[0], ks.get(g.N, (0, ""))[1])
        elif len(ks) > 1 or ks[1][0] != n:
            u = max(ks)
            if abs(ks[u][0] - n) > 1e-4 and not o.startswith("Carta") and p != '["fase"]':
                avisos.append("%s %s nao volta ao repouso (fica em %.2f)" % (o, p + ("[%d]" % i if i >= 0 else ""), ks[u][0] / (GRAU if p == "rotation_euler" else 1)))
        fc = curva(act, o, p, i)
        fs = sorted(ks)
        if not g.laco and p != '["fase"]' and c in g.canais and not o.startswith("Carta"):
            for f0, f1 in zip(fs[:-1], fs[1:]):              # duas chaves distantes: ele espera quieto e so entao vai, em vez de deslizar
                if f1 - f0 > 26 and ks[f1][1] != "lento" and abs(ks[f1][0] - ks[f0][0]) > 1e-4:
                    ks[f1 - 16] = (ks[f0][0], "")
            fs = sorted(ks)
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
        if g.laco and len(fs) > 1:
            fc.modifiers.new("CYCLES")
        fc.update()
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, g.N
    act["laco"], act["solta"], act["batida"], act["mesa"], act["azul"] = g.laco, g.solta or 0.0, g.batida or 0.0, g.mesa, "".join(map(str, g.azul))
    act.use_frame_range, act.frame_start, act.frame_end, act.use_cyclic = True, 1, g.N, g.laco
    malhas(False)
    amolece(g, act)
    if g.cola or g.voo:
        cartas(g, act)
    malhas(True)
    sc.frame_set(1)
    return g, avisos


def le(act, o, p, i, N):
    fc = curva(act, o, p, i)
    return np.array([fc.evaluate(f + 1) for f in range(N)])


def amolece(g, act):
    """Da os canais a pose de cada pedaco da sobrancelha. Cada um e uma mola presa ao rosto: dentro mais firme, ponta de fora mais mole."""
    a, sc, N, dt = arm(), bpy.context.scene, g.N, 1 / FPS
    v = {q: le(act, "Sob", '["%s"]' % q, -1, N) for q in C.PADRAO}
    M = np.zeros((N, 4, 4))
    for f in range(N):
        sc.frame_set(f + 1)
        M[f] = a.pose.bones["Sob"].matrix
    vezes = 3 if g.laco else 1
    volta = lambda x: np.concatenate([x[:-1]] * vezes + [x[-1:]]) if g.laco else x
    for lado, n in C.TIRAS[C.QUAL]:
        s0, p0 = C.juntas(lado, n)
        viva = [linha_viva(lado, n, {q: x[f] for q, x in v.items()}) for f in range(N)]
        alvo, grossa = np.array([p for p, _ in viva]) * K, np.array([w for _, w in viva])          # (N, n, 2)
        # aceleracao do rosto em cada ponto, vista de dentro dele
        ponto = np.einsum("fij,nj->fni", M, np.c_[p0[:, 0] * K, (p0[:, 1] - C.PIVO) * K, np.zeros(n), np.ones(n)])[..., :3]
        pl, al = volta(ponto), volta(alvo)
        n_ = len(pl)
        ac = np.zeros_like(pl)
        ac[1:-1] = (pl[2:] - 2 * pl[1:-1] + pl[:-2]) / dt ** 2
        R = volta(M[:, :3, :3])
        puxa = np.clip(-np.einsum("fji,fnj->fni", R, ac)[..., :2] * .42 * g.mole, -70, 70)
        fora = np.clip((np.abs(p0[:, 0]) - .15) / .85, 0, 1)
        w = (34 - 15 * fora)[:, None]
        amort = (.62 - .20 * fora)[:, None]
        x, vel, out = al[0].copy(), np.zeros((n, 2)), np.zeros_like(al)
        for f in range(n_):
            for q in range(4):
                meta = al[max(f - 1, 0)] + (al[f] - al[max(f - 1, 0)]) * (q + 1) / 4
                vel += (puxa[f] + w * w * (meta - x) - 2 * amort * w * vel) * dt / 4
                x = x + vel * dt / 4
            out[f] = x
        if g.laco:
            out = out[-N:]
        else:                                        # termina exatamente no repouso
            u = np.clip((N - 1 - np.arange(N)) / 12, 0, 1)[:, None, None]
            out = al + (out - al) * u
        d = np.gradient(out, axis=1)
        d0 = np.gradient(s0) * K
        giro = np.unwrap(np.arctan2(d[..., 1], d[..., 0]), axis=0)
        comp = (np.hypot(d[..., 0], d[..., 1]) / d0).clip(.55, 2.0)
        larga = grossa / comp ** .35
        for i in range(n):
            o = "%s%d" % (lado, i + 1)
            for prop, j, y in (("location", 0, out[:, i, 0] - s0[i] * K), ("location", 1, out[:, i, 1]), ("location", 2, .17 - .10 * (out[:, i, 0] / K) ** 2),
                               ("rotation_euler", 2, giro[:, i]), ("scale", 0, comp[:, i]), ("scale", 1, larga[:, i])):
                fc = curva(act, o, prop, j)
                densa(fc, np.broadcast_to(y, N))
                if g.laco:
                    fc.modifiers.new("CYCLES")


def cartas(g, act):
    """Cartas presas na sobrancelha ou nos dentes, e o voo depois de soltas (no jogo vale a carta de verdade)."""
    a, sc, N = arm(), bpy.context.scene, g.N
    lado, n = C.TIRAS[C.QUAL][-1]
    alca = {"E": "%s1" % lado, "M": "%s%d" % (lado, (n + 1) // 2), "D": "%s%d" % (lado, n), "sob": "Sob", "boca": "Boca"}
    canais = [("location", 0), ("location", 1), ("location", 2), ("rotation_euler", 2)]
    corpo_y = le(act, "Corpo", "location", 2, N)
    for i in sorted({c[0] for c in g.cola} | set(g.voo)):
        o = "Carta%d" % i
        livre = np.stack([le(act, o, p, j, N) for p, j in canais], 1)
        s = le(act, o, "scale", 0, N)
        chata = np.where(s > .05, le(act, o, "scale", 1, N) / np.maximum(s, .05), 1.0)
        out, preso = livre.copy(), np.zeros(N, bool)
        for _, f0, f1, onde, em, gira, entra, y, fixo in sorted((c for c in g.cola if c[0] == i), key=lambda c: c[1]):
            m = []
            for f in range(f0 - 1, f1):
                sc.frame_set(f + 1)
                b = a.pose.bones[alca[onde]]
                eixo = b.x_axis
                gz = math.atan2(eixo.z, eixo.x)
                d = Vector((em[0], em[1], y))
                h = b.head
                if onde == "sob":
                    d = Vector((em[0] * b.scale[0], em[1] * b.scale[1], y))
                if fixo:
                    p = h + Vector((d.x, -d.z, d.y))
                else:
                    c_, s_ = math.cos(gz), math.sin(gz)
                    p = h + Vector((d.x * c_ - d.y * s_, -d.z, d.x * s_ + d.y * c_))
                m.append((p.x, p.z, -p.y, (0 if fixo else gz) + gira))
            m = np.array(m)
            m[:, 3] = np.unwrap(m[:, 3])
            m[:, 3] += round((out[max(f0 - 2, 0), 3] - m[0, 3]) / math.tau) * math.tau
            w = np.ones(len(m)) if not entra else np.clip(np.arange(1, len(m) + 1) / entra, 0, 1)
            w = (w * w * (3 - 2 * w))[:, None]
            de = out[f0 - 1:f1].copy()
            out[f0 - 1:f1] = de * (1 - w) + m * w
            preso[f0 - 1:f1] = True
            # solta: o que ainda falta ate as chaves livres se desfaz ate a proxima chave; sem chave, fica onde estava
            fim = out[f1 - 1]
            prox = min((f for (oo, pp, _), ks in g.canais.items() if oo == o and pp == "location" for f in ks if f > f1), default=None)
            if prox is None:
                out[f1:] = fim
            else:
                u = np.clip((np.arange(f1, N) - f1 + 1) / (prox - f1), 0, 1)[:, None]
                q = u * u * (3 - 2 * u)
                out[f1:] = fim * (1 - q) + livre[f1:] * q
        s = np.where(s < .04, 0, np.where(s < .8, .44 + .45 * s, s))    # entra e sai ja com cara de carta, nunca como um ponto
        deita = chata
        if i in g.voo:
            fim, volta, quadros, some, chato, forca = g.voo[i]
            f1 = max(c[2] for c in g.cola if c[0] == i) - 1
            vel = out[f1] - out[f1 - 1]
            vel[:3] *= min(1, forca / max(1e-6, np.linalg.norm(vel[:3])))
            reto = round((out[f1, 3] + math.copysign(volta, vel[3] or 1)) / math.tau) * math.tau
            fim = np.r_[fim, reto]
            for j in range(1, N - f1):
                u = min(1, j / quadros)
                q = u * u * (3 - 2 * u)
                out[f1 + j] = out[f1] * (1 - q) + fim * q + vel * quadros * u * (1 - u) ** 2
                out[f1 + j, 2] = max(out[f1 + j, 2], out[f1, 2] + (corpo_y[f1 + j] + .95 - out[f1, 2]) * min(1, j / 2))      # a cabeca avanca junto: a carta vai sempre na frente
                s[f1 + j] = (s[f1] * (1 - q) + 1.29 * q) * (j < quadros + some)
                deita[f1 + j] = 1 - (1 - chato) * q
        for (p, j), x in zip(canais, out.T):
            densa(curva(act, o, p, j), x)
        for j in range(3):
            densa(curva(act, o, "scale", j), s * (deita if j == 1 else 1))


def usa(nome):
    a = arm()
    act = bpy.data.actions["mv_" + nome]
    a.animation_data_create()
    a.animation_data.action, a.animation_data.action_slot = act, act.slots[0]
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, int(act.frame_range[1])
    tinge(act.get("azul", ""))
    return act


def tinge(azuis):
    """As cartas que sao suas ficam azuis."""
    for ob in arm().children:
        if "Carta" not in ob.name or "Fundo" in ob.name:
            continue
        cor = "BtAzul" if ob.name.split("Carta")[1][0] in azuis else "BtRubro"
        for m in ob.modifiers:
            if m.type == "NODES":
                p = getattr(m.properties.inputs, next(i.identifier for i in m.node_group.interface.items_tree if i.item_type == "SOCKET" and i.name == "Tinta"))
                if not p.value.name.startswith(cor):       # so escreve quando muda
                    p.value = next((x for x in bpy.data.materials if x.name.startswith(cor)), None) or C.J.material(cor, "#6BB6FF")
                    ob.update_tag()


def pontos():
    out = {"olhoE": "OlhoE", "olhoD": "OlhoD", "boca": "Boca"}
    for lado, n in C.TIRAS[C.QUAL]:
        out.update({"sob" + lado + str(j): "%s%d" % (lado, j) for j in (1, (n + 1) // 2, n)})
    return out


def confere(nome):
    """Pulos de um quadro para o outro, saidas do quadro e trancos."""
    act, a, sc = usa(nome), arm(), bpy.context.scene
    PONTOS = pontos()
    N = int(act.frame_range[1])
    malhas(False)
    T, vista = {k: np.zeros((N, 3)) for k in PONTOS}, {k: np.ones(N) for k in PONTOS}
    for f in range(N):
        sc.frame_set(f + 1)
        for k, o in PONTOS.items():
            b = a.pose.bones[o]
            T[k][f] = b.head
    malhas(True)
    av = []
    for k, p in T.items():
        some = vista[k] < .05
        if some.all():
            continue
        p = p.copy()
        p[some] = np.nan
        tela = np.c_[p[:, 0:1], p[:, 2:3]] * (9.0 / (9.0 + p[:, 1:2]))
        v = np.linalg.norm(np.diff(tela, axis=0), axis=1)
        ruim = [int(i) + 2 for i in np.flatnonzero(np.nan_to_num(v) > .46)]
        if ruim:
            av.append("%s anda mais de .46 em 1 quadro: %s" % (k, ruim[:12]))
        ac = np.linalg.norm(tela[2:] - 2 * tela[1:-1] + tela[:-2], axis=1)
        ruim = [int(i) + 2 for i in np.flatnonzero(np.nan_to_num(ac) > .32)]
        if ruim:
            av.append("%s muda de velocidade de repente: %s" % (k, ruim[:12]))
        fora = [int(i) + 1 for i in np.flatnonzero(np.abs(np.nan_to_num(tela)).max(1) > 2.35)]
        if fora and not k.startswith("carta"):
            av.append("%s sai do quadro: %d a %d" % (k, fora[0], fora[-1]))
    return av


def lente(nome):
    """Motion Lens na acao: nota e alertas altos e medios."""
    import motion_lens as L
    act, sc = usa(nome), bpy.context.scene
    N = int(act.frame_range[1])
    malhas(False)
    sc.motion_lens_ground_z = -10.0
    sc.motion_lens_analyze_color = False
    sc.motion_lens_bone_map = json.dumps(lente_ossos())
    pasta = os.path.join(SAIDA, "lens")
    os.makedirs(pasta, exist_ok=True)
    sc.motion_lens_output_dir = pasta
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": N, **({"loop_tolerance": .01} if act["laco"] else {})})
    r = L.analyze_motion(bpy.context, armature_name=arm().name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
    with open(os.path.join(pasta, nome + ".txt"), "w", encoding="utf-8") as h:
        h.write(L.build_report(bpy.context, analysis=r))
    malhas(True)
    al = {}
    for i in r.all_issues:
        if i.severity in ("ALTO", "MEDIO"):
            al.setdefault("%s %s" % (i.severity, i.kind), []).append((i.frame, i.bone))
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


def testa(nome, passo=4, cel=240, colunas=8, quadros=None, lens=True):
    g, av = cria(nome)
    av += confere(nome)
    print("GESTO %s " % C.QUAL + "%s: %d quadros, %.2f s%s" % (nome, g.N, g.dur, ", laco" if g.laco else ""))
    for x in av:
        print("  AVISO", x)
    if lens:
        nota, viola, al = lente(nome)
        print("  LENS nota %.1f, contrato %s" % (nota, viola or "ok"))
        print("    " + "; ".join("%s %s" % (k, sorted({f for f, _ in v})[:12]) for k, v in al.items() if k.startswith("ALTO") or "pop" in k))
    print("  FOLHA", folha(nome, quadros, passo, cel, colunas))


# quadro final em pixels, 200 por unidade, e a linha do centro do rosto: o comum e o alto, que alcanca a mesa inteira
QUADROS = {False: (1312, 1920, 680, 100), True: (2540, 3900, 560, 52)}


def grava(nome, de=1, ate=None, passo=1, onde="quadros"):
    """Quadros finais, de fundo transparente."""
    act, sc = usa(nome), bpy.context.scene
    cam = sc.camera.data
    w, h, acima, pct = QUADROS[bool(act.get("mesa"))]
    cam.sensor_fit, cam.lens, cam.shift_y = "HORIZONTAL", 36 * DIST / (w / C.UNID), (acima - h / 2) / w
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, pct
    ate = min(ate or 10 ** 6, int(act.frame_range[1]))
    pasta = os.path.join(SAIDA, onde, nome)
    os.makedirs(pasta, exist_ok=True)
    for v in os.listdir(pasta) if de == 1 else ():      # nada de quadro velho no fim
        os.remove(os.path.join(pasta, v))
    for f in range(de, ate + 1, passo):
        sc.frame_set(f)
        sc.render.filepath = os.path.join(pasta, "%04d.png" % f)
        bpy.ops.render.render(write_still=True)
