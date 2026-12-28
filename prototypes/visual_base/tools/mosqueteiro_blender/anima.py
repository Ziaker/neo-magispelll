"""Gestos do Mosqueteiro dentro do Blender aberto (Blender MCP). Mesmo motor do Anjo (anjo_blender/anima.py), com outros canais.

    G = Gesto(dur=1.2)                          # segundos; laco=True se repete; solta=.433 se lanca a carta
    G.k(0.10, "corpo.z -.12 olhos.fecha 1")     # no instante, cada canal chega naquele valor
    G.k(0.22, "corpo.z .3", "sai")              # terceiro argumento: como ele chega la
    G.h(0.40, "corpo cano")                     # segura o ultimo valor
    G.tiro(0.50)                                # clarao de 0,1 s na boca

CHEGA: nada = suave; lin; entra, entra4 (bate); sai, sai4 (arranca e freia); vai; passa; quica; mola; salto.
CANAIS (graus e unidades do icone; + gira = anti-horario)
  base, corpo, chapeu, olhos, olhoE, olhoD, carta:  x z y(+ = para quem ve) gira vira tomba s sx sz
  olhos ou olhoE/olhoD:  fecha(1 = piscado) feliz(1 = arco para cima) arregala triste
  chapeu.curva v = as duas pontas da aba dobram para cima;  abaE.curva e abaD.curva uma so
  cano:  x z y;  gira ABSOLUTO (0 = cima, 90 = esquerda, 180 = baixo, 270 = direita; repouso 152);
         mira ABSOLUTA (0 = de lado, 90 = na sua cara; repouso 63);  curva (murcha);  boca (tamanho, 1 = normal)
  carta: G.carta("Boca", .08) prende a carta na ponta de um osso; ela sai em "solta"."""
import importlib
import json
import math
import os
import re
import runpy
import sys

import bpy
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = __import__("tempfile").gettempdir().replace("\\", "/") + "/saida"
FPS = 60
ORDEM = ["idle", "look", "throw_low", "throw_spin", "throw_high", "react", "attack", "damage", "laugh", "hurt", "magic_j", "magic_q", "magic_k", "monster", "numeral"]
# (quanto a saida da chave anterior e a chegada nesta seguram, em fracao do trecho; velocidade na chegada)
CHEGA = {"": None, "lin": "LINEAR", "salto": "CONSTANT", "passa": "BACK", "quica": "BOUNCE", "mola": "ELASTIC",
         "sai": (.22, .68, 0), "sai4": (.16, .84, 0), "vai": (.42, .42, 0), "vai4": (.62, .62, 0), "entra": (.55, .20, 1.9), "entra4": (.72, .14, 2.8)}
GRAU = math.pi / 180
VOO = 20                                                # quadros da carta no ar
LUGAR = {"x": ("location", 0, 1), "z": ("location", 1, 1), "y": ("location", 2, 1), "gira": ("rotation_euler", 2, GRAU), "vira": ("rotation_euler", 1, GRAU), "tomba": ("rotation_euler", 0, GRAU)}
OSSO = {"base": "Root", "corpo": "Corpo", "chapeu": "Chapeu", "olhos": "Olhos", "olhoE": "OlhoE", "olhoD": "OlhoD", "cano": "Cano", "carta": "Carta", "clarao": "Clarao"}
REPOUSO = {("Cano", "rotation_euler", 2): 152 * GRAU, ("Cano", "rotation_euler", 0): 63 * GRAU, ("Cano", '["boca"]', -1): 1.0}
FORMAS = ("fecha", "feliz", "arregala", "triste")
CEDE = {"1": .35, "2": .80}                              # quanto cada osso da aba cede a inercia
LENTE = {"Hips": "Corpo", "Head": "Chapeu", "RightHand": "Boca", "RightForeArm": "Cano", "LeftHand": "OlhoE", "Tail1": "AbaE2", "Tail2": "AbaD2"}


def abre_canal(c, v):
    """Um canal do gesto vira um ou mais (osso, propriedade, indice, valor)."""
    peca, _, q = c.partition(".")
    if q == "curva":
        if peca == "chapeu":
            return abre_canal("abaE.curva", v) + abre_canal("abaD.curva", v)
        if peca in ("abaE", "abaD"):
            l = peca[-1]
            return [("Aba%s%d" % (l, i), "rotation_euler", 2, v * (-1 if l == "E" else 1) * p * GRAU) for i, p in ((1, .45), (2, .55))]
        return [("Cano%d" % i, "rotation_euler", 2, v / 3 * GRAU) for i in (1, 2, 3)]
    if q in FORMAS:
        return [(o, '["%s"]' % q, -1, v) for o in (("OlhoE", "OlhoD") if peca == "olhos" else (OSSO[peca],))]
    osso = OSSO[peca]
    if peca == "cano" and q in ("mira", "boca"):
        return [(osso, "rotation_euler", 0, v * GRAU) if q == "mira" else (osso, '["boca"]', -1, v)]
    if q in LUGAR:
        p, i, f = LUGAR[q]
        return [(osso, p, i, v * f)]
    if q in ("s", "sx", "sz", "sy"):
        return [(osso, "scale", i, v) for i in {"s": (0, 1, 2), "sx": (0,), "sz": (1,), "sy": (2,)}[q]]
    raise ValueError("canal desconhecido: " + c)


def neutro(osso, prop, i=-1):
    return REPOUSO.get((osso, prop, i), 1.0 if prop == "scale" and osso not in ("Carta", "Clarao") else 0.0)


class Gesto:
    forca = .14                                          # rapidez da carta ao sair da boca do cano, por quadro

    def __init__(self, dur, laco=False, solta=None, mola_aba=1.0, batida=None):
        self.dur, self.laco, self.solta, self.mola_aba, self.batida = dur, laco, solta, mola_aba, batida
        self.presa = None
        self.canais = {}                                 # (osso, prop, indice) -> {quadro: (valor, chega)}
        self.nomes = {}                                  # canal escrito -> chaves dele, para o h()
        self.N = int(round(dur * FPS)) + 1

    def k(self, t, texto, chega=""):
        f = int(round(t * FPS)) + 1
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

    def h(self, t, pecas):
        f = int(round(t * FPS)) + 1
        for p in pecas.replace(",", " ").split():
            for c in self.nomes.get(p, ()):
                antes = [q for q in self.canais[c] if q < f]
                if antes and f not in self.canais[c]:
                    self.canais[c][f] = (self.canais[c][max(antes)][0], "")
        return self

    def tiro(self, t, forca=1.0):
        """Clarao na boca: abre em 1 quadro e some em 6."""
        self.k(t - 1 / 60, "clarao.s 0")
        self.k(t + 1 / 60, "clarao.s %.2f" % (.85 * forca), "sai")
        self.k(t + .07, "clarao.s %.2f" % (1.15 * forca))
        self.k(t + .10, "clarao.s 0", "entra")
        return self

    def carta(self, lado, t, alvo=0.0, volta=540, frente=.33):
        """A carta nasce em t na ponta da asa (E ou D), anda presa a ela e sai em "solta" rumo a mesa, no x alvo."""
        self.presa = (lado, t, alvo, volta, frente)
        return self

    def treme(self, t0, t1, canal, forca, passo=.04, cai=True):
        """Tremor de um lado para o outro em volta do ultimo valor do canal."""
        n = max(2, int(round((t1 - t0) / passo)))
        base = {}
        for o, p, i, _ in abre_canal(canal, 0.0):
            q = {f: v for f, (v, _) in self.canais.get((o, p, i), {}).items() if f <= int(round(t0 * FPS)) + 1}
            base[(o, p, i)] = q[max(q)] if q else neutro(o, p, i)
        for j in range(n + 1):
            w = 0 if j in (0, n) else (1 if j % 2 else -1) * (1 - j / n * .8 if cai else 1)
            f = int(round((t0 + (t1 - t0) * j / n) * FPS)) + 1
            for o, p, i, x in abre_canal(canal, forca * w):
                self.canais.setdefault((o, p, i), {})[f] = (base[(o, p, i)] + x, "")
                self.nomes.setdefault(canal.partition(".")[0], set()).add((o, p, i))
        return self


def arm():
    return bpy.data.objects["Mosq"]


def caminho(o, p):
    return 'pose.bones["%s"]%s' % (o, p if p.startswith("[") else "." + p)


def curva(act, o, p, i):
    return act.fcurve_ensure_for_datablock(arm(), caminho(o, p), index=max(i, 0), group_name=o)


def malhas(on):
    for ob in arm().children:
        ob.hide_viewport = not on


def carrega(nome):
    return runpy.run_path(os.path.join(AQUI, "gestos", nome + ".py"), init_globals={"Gesto": Gesto})["G"]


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
    """Le o arquivo do gesto e monta a acao no esqueleto: chaves a mao e, por cima, a inercia de penas e tracos."""
    g = carrega(nome)
    a = arm()
    if a.animation_data is None:
        a.animation_data_create()
    for t in list(a.animation_data.nla_tracks):
        a.animation_data.nla_tracks.remove(t)
    a.animation_data.action = None
    velha = bpy.data.actions.get(nome)
    if velha:
        bpy.data.actions.remove(velha)
    act = bpy.data.actions.new(nome)
    act.use_fake_user = True
    a.animation_data.action = act
    avisos = []
    # todo gesto escreve em todos os ossos de controle: nenhum herda pose de outro
    dirigidos = {"Boca", "Coronha"}
    todos = {(o, p, i) for o in a.pose.bones.keys() if o not in dirigidos for p in ("location", "rotation_euler", "scale") for i in (0, 1, 2)}
    todos |= {("Olho" + l, '["%s"]' % q, -1) for q in FORMAS for l in "ED"} | {("Cano", '["boca"]', -1)}
    for c in sorted(todos | set(g.canais)):
        o, p, i = c
        ks = dict(g.canais.get(c, {}))
        n = neutro(o, p, i)
        if ks and min(ks) > 22 and not g.laco:          # quieto ate perto da primeira chave, em vez de deslizar desde o comeco
            ks[min(ks) - 14] = (n, "")
        ks.setdefault(1, (n, ""))
        if g.laco:
            ks[g.N] = (ks[1][0], ks.get(g.N, (0, ""))[1])
        elif len(ks) > 1 or ks[1][0] != n:
            u = max(ks)
            if abs(ks[u][0] - n) > 1e-4 and o not in ("Carta", "Clarao"):
                avisos.append("%s %s nao volta ao repouso (fica em %.2f)" % (o, p + ("[%d]" % i if i >= 0 else ""), ks[u][0] / (GRAU if p == "rotation_euler" else 1)))
        fc = curva(act, o, p, i)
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
            if e:                                        # alcas a mao: arranca macio, chega freando ou batendo
                dt, dv = q.co[0] - k.co[0], q.co[1] - k.co[1]
                k.handle_right_type = q.handle_left_type = "FREE"
                k.handle_right = (k.co[0] + e[0] * dt, k.co[1])
                q.handle_left = (q.co[0] - e[1] * dt, q.co[1] - e[2] * e[1] * dv)
        if g.laco and len(fs) > 1:
            fc.modifiers.new("CYCLES")
        fc.update()
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, g.N
    act["solta"], act["laco"], act["batida"] = g.solta or 0.0, g.laco, g.batida or 0.0
    act.use_frame_range, act.frame_start, act.frame_end = True, 1, g.N
    act.use_cyclic = g.laco
    inercia(g, act)
    if g.presa:
        prende(g, act)
    return g, avisos


def prende(g, act):
    """Grava a carta quadro a quadro na ponta da asa; depois de solta, so a indicacao do voo (no jogo vale o voo que ja existe)."""
    a, sc = arm(), bpy.context.scene
    lado, t0, alvo, volta, frente = g.presa
    f0, f1 = int(round(t0 * FPS)), int(round(g.solta * FPS))
    malhas(False)
    p, deita = np.zeros((g.N, 4)), np.ones(g.N)          # x, z, y, giro; altura da carta, que deita na mesa ao chegar
    for f in range(f1 + 1):
        sc.frame_set(f + 1)
        b = a.pose.bones[lado]
        if lado == "Boca":                               # sai da boca do cano, no rumo dele
            e = a.pose.bones["Cano3"]
            d = e.tail - e.head
            p[f] = b.head.x + d.x / d.length * frente, b.head.z + d.z / d.length * frente, -b.head.y + .10, math.atan2(d.z, d.x) - math.pi / 2
            continue
        d = b.tail - b.head
        n = math.hypot(d.x, d.z)
        p[f] = b.tail.x + d.x / n * frente, b.tail.z + d.z / n * frente, -b.tail.y + .08, math.atan2(d.z, d.x) - math.pi / 2
    malhas(True)
    p[:f1 + 1, 3] = np.unwrap(p[:f1 + 1, 3])
    v = p[f1] - p[f1 - 1]
    v[:3] *= min(1, .15 / max(1e-6, np.linalg.norm(v[:3])))        # sai no rumo da mao, sem fugir da tela
    if lado == "Boca":                                             # o tiro sai no rumo do cano
        r = p[f1, 3] + math.pi / 2
        v[:3] = math.cos(r) * g.forca, math.sin(r) * g.forca, 0
    reto = round((p[f1, 3] + math.copysign(volta * GRAU, v[3] or 1)) / (2 * math.pi)) * 2 * math.pi
    fim = np.array([alvo, -3.2, 3.2, reto])                        # pousa no espaco do meio da mesa, em pe
    s = np.zeros(g.N)
    s[f0:f1 + 1] = np.clip((np.arange(f1 + 1 - f0) + 1) / 7, 0, 1)
    for i in range(1, g.N - f1):
        u = min(1, i / VOO)
        w = u * u * (3 - 2 * u)
        p[f1 + i] = p[f1] * (1 - w) + fim * w + v * VOO * u * (1 - u) ** 2
        s[f1 + i], deita[f1 + i] = i < VOO + 20, 1 - .42 * w      # pousada, ela passa a ser da mesa
    for c, (prop, i) in enumerate([("location", 0), ("location", 1), ("location", 2), ("rotation_euler", 2)]):
        densa(curva(act, "Carta", prop, i), p[:, c])
    for i in range(3):
        densa(curva(act, "Carta", "scale", i), s * (deita if i == 1 else 1))
    sc.frame_set(1)


def inercia(g, act):
    """As pontas da aba chegam atrasadas: mola com amortecimento, puxada pela aceleracao do chapeu. Gravada em chaves."""
    a, sc = arm(), bpy.context.scene
    N, h = g.N, 1 / FPS
    malhas(False)
    P, T = {l: np.zeros((N, 2)) for l in "ED"}, np.zeros(N)
    for f in range(N):
        sc.frame_set(f + 1)
        for l in "ED":
            t = a.pose.bones["Aba%s1" % l].tail
            P[l][f] = t.x, t.z
        x = a.pose.bones["Aba"].x_axis
        T[f] = math.atan2(x.z, x.x)
    T = np.unwrap(T)
    voltas = 2 if g.laco else 1
    for l, s in (("E", -1), ("D", 1)):
        ps = np.vstack([P[l][:-1]] * voltas + [P[l][-1:]]) if g.laco else P[l]
        th = np.r_[np.tile(T[:-1], voltas), T[-1:]] if g.laco else T
        n = len(ps)
        ac, aa = np.zeros((n, 2)), np.zeros(n)
        ac[1:-1] = (ps[2:] - 2 * ps[1:-1] + ps[:-2]) / h ** 2
        aa[1:-1] = (th[2:] - 2 * th[1:-1] + th[:-2]) / h ** 2
        x = v = 0.0
        out = np.zeros(n)
        for f in range(n):
            lado = np.array([-math.sin(th[f]), math.cos(th[f])]) * s      # para cima, na ponta deste lado
            puxa = float(np.clip(-(ac[f] @ lado) * .60 - aa[f] * .35, -220, 220))
            for _ in range(4):
                v += (puxa - 2 * .40 * 16 * v - 256 * x) * h / 4
                x += v * h / 4
            out[f] = x
        out = np.tanh(out * g.mola_aba / .6) * .6
        out = out[-N:] if g.laco else out * np.clip((n - 1 - np.arange(n)) / 8, 0, 1)
        for parte, q in CEDE.items():
            fc = curva(act, "Aba%s%s" % (l, parte), "rotation_euler", 2)
            mao = np.array([fc.evaluate(f + 1) for f in range(N)])
            for m in list(fc.modifiers):
                fc.modifiers.remove(m)
            densa(fc, mao + out * q)
            if g.laco:
                fc.modifiers.new("CYCLES")
    malhas(True)
    sc.frame_set(1)


def usa(nome):
    a = arm()
    act = bpy.data.actions[nome]
    for t in list(a.animation_data.nla_tracks):
        a.animation_data.nla_tracks.remove(t)
    a.animation_data.action, a.animation_data.action_slot = act, act.slots[0]
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, int(act.frame_range[1])
    return act


PONTOS = {"chapeu": ("Chapeu", 1), "olhoE": ("OlhoE", 0), "olhoD": ("OlhoD", 0), "boca": ("Boca", 0), "abaE": ("AbaE2", 1), "abaD": ("AbaD2", 1), "carta": ("Carta", 0)}


def confere(nome):
    """Pulos de um quadro para o outro, saidas do quadro e do espaco que o jogo da ao rosto, comeco e fim no repouso."""
    act, a, sc = usa(nome), arm(), bpy.context.scene
    N = int(act.frame_range[1])
    malhas(False)
    T = {k: np.zeros((N, 3)) for k in PONTOS}
    vista = np.zeros(N)
    for f in range(N):
        sc.frame_set(f + 1)
        for k, (o, ponta) in PONTOS.items():
            b = a.pose.bones[o]
            q = b.tail if ponta else b.head
            T[k][f] = q
        vista[f] = a.pose.bones["Carta"].scale[0]
    malhas(True)
    av = []
    for k, p in T.items():
        if k == "carta":
            if vista.max() < .03:
                continue
            p = p.copy()
            p[vista < .03] = np.nan
        d = 9.0 / (9.0 + p[:, 1:2])                          # tamanho na tela
        tela = np.c_[p[:, 0:1], p[:, 2:3]] * d
        v = np.linalg.norm(np.diff(tela, axis=0), axis=1)
        ruim = [int(i) + 2 for i in np.flatnonzero(np.nan_to_num(v) > .42)]
        if ruim:
            av.append("%s anda mais de .42 em 1 quadro: %s" % (k, ruim[:12]))
        ac = np.linalg.norm(tela[2:] - 2 * tela[1:-1] + tela[:-2], axis=1)
        ruim = [int(i) + 2 for i in np.flatnonzero(np.nan_to_num(ac) > .30)]
        if ruim:
            av.append("%s muda de velocidade de repente: %s" % (k, ruim[:12]))
        fora = [int(i) + 1 for i in np.flatnonzero((np.abs(np.nan_to_num(tela[:, 0])) > 2.4) | (np.nan_to_num(tela[:, 1]) > 2.4) | (np.nan_to_num(tela[:, 1]) < -2.4))]
        if fora and k != "carta":
            av.append("%s sai do quadro: %d a %d" % (k, fora[0], fora[-1]))
    return av


def lente(nome, pasta=None):
    """Motion Lens na acao: nota e alertas altos e medios."""
    import motion_lens as L
    act, sc = usa(nome), bpy.context.scene
    N = int(act.frame_range[1])
    malhas(False)
    sc.motion_lens_ground_z = -10.0
    sc.motion_lens_analyze_color = False
    sc.motion_lens_bone_map = json.dumps(LENTE)
    pasta = pasta or os.path.join(SAIDA, "lens")
    os.makedirs(pasta, exist_ok=True)
    sc.motion_lens_output_dir = pasta
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": N, **({"loop_tolerance": .01} if act["laco"] else {})})
    r = L.analyze_motion(bpy.context, armature_name="Mosq", profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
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


def numero(im, n, x, y, e=3):
    for c in str(n):
        for l, b in enumerate(NUM[c]):
            for k in range(3):
                if b >> (2 - k) & 1:
                    im[y + l * e:y + l * e + e, x + k * e:x + k * e + e] = (.94, .91, .84)
        x += 4 * e


def pinta(f, tam):
    """Um quadro da cena, ja sobre o fundo do jogo, em 0..1 e de cima para baixo."""
    sc = bpy.context.scene
    antes = sc.render.resolution_percentage, sc.render.filepath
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
    sc.render.resolution_percentage, sc.render.filepath = antes
    p = p.reshape(h, w, 4)[::-1]
    return p[..., :3] * p[..., 3:] + np.array([8, 9, 11]) / 255 * (1 - p[..., 3:])


def folha(nome, quadros=None, passo=3, de=1, ate=None, cel=300, colunas=7, caminho_png=None):
    """Folha de quadros da acao, numerados, cortada no que o Anjo ocupa. cel=364 e o tamanho real no celular de 1080. Devolve o caminho do PNG."""
    act = usa(nome)
    ate = ate or int(act.frame_range[1])
    quadros = quadros or list(range(de, ate + 1, passo))
    ims = [pinta(f, cel) for f in quadros]
    cheio = np.max([im[..., 0] for im in ims], 0) > .2
    ys, xs = np.flatnonzero(cheio.any(1)), np.flatnonzero(cheio.any(0))
    y0, y1, x0, x1 = max(0, ys[0] - 22), min(cel, ys[-1] + 10), max(0, xs[0] - 8), min(cel, xs[-1] + 9)
    ims = [np.ascontiguousarray(im[y0:y1, x0:x1]) for im in ims]
    h, w = ims[0].shape[:2]
    lin = -(-len(ims) // colunas)
    out = np.zeros((lin * (h + 4), colunas * (w + 4), 3), np.float32) + .17
    for i, (f, im) in enumerate(zip(quadros, ims)):
        numero(im, f, 5, 4)
        y, x = (i // colunas) * (h + 4), (i % colunas) * (w + 4)
        out[y:y + h, x:x + w] = im
    p = caminho_png or os.path.join(SAIDA, nome + ".png")
    salva(out, p)
    return p


def rastro(nome, de, ate, passo=2, tam=700):
    """Quadros de um trecho somados numa imagem so, os velhos mais escuros: mostra o arco e o espacamento."""
    usa(nome)
    fs = list(range(de, ate + 1, passo))
    out = None
    for i, f in enumerate(fs):
        im = pinta(f, tam) * (.22 + .78 * i / max(1, len(fs) - 1))
        out = im if out is None else np.maximum(out, im)
    p = os.path.join(SAIDA, nome + "_rastro.png")
    salva(out, p)
    print("  RASTRO", p)


def salva(rgb, p):
    h, w = rgb.shape[:2]
    im = bpy.data.images.new("_folha", w, h, alpha=False)
    im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(np.dstack([rgb[::-1], np.ones((h, w), np.float32)]).astype(np.float32).ravel())
    im.filepath_raw, im.file_format = p, "PNG"
    im.save()
    bpy.data.images.remove(im)


def testa(nome, passo=3, cel=300, colunas=7, de=1, ate=None, quadros=None, lens=True):
    """Tudo de uma vez: monta a acao, confere, passa no Motion Lens e desenha a folha."""
    g, av = cria(nome)
    av += confere(nome)
    print("GESTO %s: %d quadros, %.2f s%s" % (nome, g.N, g.dur, ", laco" if g.laco else ""))
    for x in av:
        print("  AVISO", x)
    if lens:
        nota, viola, al = lente(nome)
        print("  MOTION LENS nota %.1f, contrato %s" % (nota, viola or "ok"))
        for k, v in al.items():
            print("   ", k, v[:10])
    print("  FOLHA", folha(nome, quadros, passo, de, ate, cel, colunas))
