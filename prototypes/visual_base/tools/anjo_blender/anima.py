"""Gestos do Anjo dentro do Blender aberto (Blender MCP). Cada gesto e um arquivo em gestos/ que chama as chaves:

    G = Gesto(dur=1.2)                         # segundos; laco=True se repete; solta=.433 se lanca a carta
    G.k(0.10, "corpo.z -.12 asa.sobe -30")     # no instante, cada canal chega naquele valor
    G.k(0.22, "corpo.z .3 asa.sobe 70", "sai") # terceiro argumento: como ele chega la
    G.h(0.40, "asa corpo")                     # segura: repete o ultimo valor dos canais com esse comeco

Canal sem chave em 0 comeca no repouso. Todo canal precisa voltar ao repouso ate o fim (menos nos lacos, em que
o fim e igual ao comeco).

COMO CHEGA: nada = curva suave que para em cada chave; lin; entra, entra4 (acelera ate a chave: golpe, queda);
sai, sai4 (arranca logo e freia muito: reacao, explosao); vai (acelera e freia); passa (passa um pouco e volta); quica; mola; salto (troca seca).

CANAIS (graus e unidades do icone; o aro tem raio .54; + gira = anti-horario)
  base, corpo, cabeca, aureola, carta:  x z y(+ = para quem ve) gira vira(de lado) tomba(+ abre a aureola) s sx sz
     base gira em volta do chao; corpo leva tudo; cabeca leva aureola e tracos; aureola so o aro
     aureola parada tem 17 graus de inclinacao: tomba -21 = so uma linha, tomba 73 = redonda de frente
  aureola: sorriso(-1..1 curva o aro) arco(1 = fecha em forma de telhado) cuia(1 = fecha em forma de sorriso) onda(tremula) bico
  tracoE tracoM tracoD (esquerdo, meio, direito) ou traco (os tres):  x z y gira s estica grosso(espessura, 1 = normal) curva(+ = anti-horario) sai(para fora, no rumo dele)
     traco.abre v = leque: o esquerdo gira +v e o direito -v
  asaE asaD ou asa (as duas, espelhadas):  sobe(+ = ponta para cima) fecha(+ = vira para quem ve) rola fora(+ = afasta) z y s sx sz
     dobra(o braco) p1 p1b (pena grande: base e ponta) p2 p2b p3 p3b (+ = para cima)
     leque v = p1 +v e p3 -v;  curva v = todas as penas dobram v
     asaE.x e asaD.x sao x da tela, sem espelho
  carta.s 0 = guardada. A carta fica solta no espaco. Nos lancamentos use G.carta("E", .08): ela anda presa a ponta da asa e sai em "solta"."""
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
SAIDA = os.environ.get("ANJO_SAIDA") or os.path.join(os.environ["TEMP"], "anjo_blender")
FPS = 60
ORDEM = ["idle", "look", "throw_low", "throw_spin", "throw_high", "react", "attack", "damage", "laugh", "hurt", "magic_j", "magic_q", "magic_k", "monster", "numeral"]
# (quanto a saida da chave anterior e a chegada nesta seguram, em fracao do trecho; velocidade na chegada)
CHEGA = {"": None, "lin": "LINEAR", "salto": "CONSTANT", "passa": "BACK", "quica": "BOUNCE", "mola": "ELASTIC",
         "sai": (.22, .68, 0), "sai4": (.16, .84, 0), "vai": (.42, .42, 0), "vai4": (.62, .62, 0), "entra": (.55, .20, 1.9), "entra4": (.72, .14, 2.8)}
GRAU = math.pi / 180
VOO = 20                                                # quadros da carta no ar
LUGAR = {"x": ("location", 0, 1), "z": ("location", 1, 1), "y": ("location", 2, 1), "gira": ("rotation_euler", 2, GRAU), "vira": ("rotation_euler", 1, GRAU), "tomba": ("rotation_euler", 0, GRAU)}
OSSO = {"base": "Root", "corpo": "Corpo", "cabeca": "Cabeca", "aureola": "Aureola", "carta": "Carta", "tracoE": "TracoE", "tracoM": "TracoM", "tracoD": "TracoD"}
RUMO = {"E": (-.707, .707), "M": (0, 1), "D": (.707, .707)}
PENAS = {"dobra": "Braco", "p1": "Pena1", "p1b": "Pena1b", "p2": "Pena2", "p2b": "Pena2b", "p3": "Pena3", "p3b": "Pena3b"}
# quanto cada osso cede a inercia
CEDE_PENA = {"Pena1": .35, "Pena1b": .75, "Pena2": .30, "Pena2b": .65, "Pena3": .28, "Pena3b": .55}
CEDE_TRACO = {"1": .30, "2": .55, "3": .70}
LENTE = {"Hips": "Corpo", "Head": "Aureola", "RightHand": "Pena1bD", "LeftHand": "Pena1bE", "RightForeArm": "BracoD", "LeftForeArm": "BracoE", "Tail1": "TracoE3", "Tail2": "TracoM3", "Tail3": "TracoD3"}


def abre_canal(c, v):
    """Um canal do gesto vira um ou mais (osso, propriedade, indice, valor)."""
    peca, _, q = c.partition(".")
    if peca == "asa":
        if q == "x":
            raise ValueError("asa.x nao existe: use asa.fora, ou asaE.x e asaD.x")
        return abre_canal("asaE." + q, v) + abre_canal("asaD." + q, v)
    if peca == "traco":
        if q == "abre":
            return abre_canal("tracoE.gira", v) + abre_canal("tracoD.gira", -v)
        return sum((abre_canal("traco%s.%s" % (l, q), v) for l in "EMD"), [])
    if peca in ("asaE", "asaD"):
        l = peca[-1]
        s = 1 if l == "D" else -1
        if q in PENAS:
            return [(PENAS[q] + l, "rotation_euler", 2, v * s * GRAU)]
        if q == "leque":
            return abre_canal(peca + ".p1", v) + abre_canal(peca + ".p3", -v)
        if q == "curva":
            return sum((abre_canal("%s.%s" % (peca, p), v) for p in ("p1", "p1b", "p2", "p2b", "p3", "p3b")), [])
        m = {"sobe": ("rotation_euler", 2, s * GRAU), "fecha": ("rotation_euler", 1, -s * GRAU), "rola": ("rotation_euler", 0, GRAU), "fora": ("location", 0, s),
             "x": ("location", 0, 1), "z": ("location", 1, 1), "y": ("location", 2, 1)}
        osso = "Asa" + l
    else:
        osso, m = OSSO[peca], LUGAR
        if peca.startswith("traco"):
            l = peca[-1]
            if q == "curva":
                return [("%s%d" % (osso, i), "rotation_euler", 2, v / 3 * GRAU) for i in (1, 2, 3)]
            if q == "grosso":
                return [(osso, '["grosso"]', -1, v)]
            if q == "estica":
                return [(osso + "1", "scale", 1, v)]
            if q == "sai":
                return [(osso, "location", 0, v * RUMO[l][0]), (osso, "location", 1, v * RUMO[l][1])]
        if peca == "aureola" and q in ("sorriso", "arco", "cuia", "onda", "bico"):
            return [(osso, '["%s"]' % q, -1, v)]
    if q in m:
        p, i, f = m[q]
        return [(osso, p, i, v * f)]
    if q in ("s", "sx", "sz", "sy"):
        return [(osso, "scale", i, v) for i in {"s": (0, 1, 2), "sx": (0,), "sz": (1,), "sy": (2,)}[q]]
    raise ValueError("canal desconhecido: " + c)


def neutro(osso, prop):
    return 1.0 if prop == '["grosso"]' or (prop == "scale" and osso != "Carta") else 0.0


class Gesto:
    def __init__(self, dur, laco=False, solta=None, mola_asa=1.0, mola_traco=1.0, batida=None):
        self.dur, self.laco, self.solta, self.mola_asa, self.mola_traco, self.batida = dur, laco, solta, mola_asa, mola_traco, batida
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
                for l in ("E", "M", "D"):                # "asaD" tambem encontra o que foi escrito em "asa"
                    for g in ("asa", "traco"):
                        if c.startswith(g + ".") and o.rstrip("123b").endswith(l):
                            self.nomes.setdefault(g + l, set()).add((o, p, i))
                    if re.match("(asa|traco)[EMD]", c):
                        self.nomes.setdefault(re.match("asa|traco", c)[0], set()).add((o, p, i))
        return self

    def h(self, t, pecas):
        f = int(round(t * FPS)) + 1
        for p in pecas.replace(",", " ").split():
            for c in self.nomes.get(p, ()):
                antes = [q for q in self.canais[c] if q < f]
                if antes and f not in self.canais[c]:
                    self.canais[c][f] = (self.canais[c][max(antes)][0], "")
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
            base[(o, p, i)] = q[max(q)] if q else neutro(o, p)
        for j in range(n + 1):
            w = 0 if j in (0, n) else (1 if j % 2 else -1) * (1 - j / n * .8 if cai else 1)
            f = int(round((t0 + (t1 - t0) * j / n) * FPS)) + 1
            for o, p, i, x in abre_canal(canal, forca * w):
                self.canais.setdefault((o, p, i), {})[f] = (base[(o, p, i)] + x, "")
                self.nomes.setdefault(canal.partition(".")[0], set()).add((o, p, i))
        return self


def arm():
    return bpy.data.objects["Anjo"]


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
    todos = {(o, p, i) for o in a.pose.bones.keys() for p, i in [("location", 0), ("location", 1), ("location", 2), ("rotation_euler", 0), ("rotation_euler", 1), ("rotation_euler", 2),
                                                                ("scale", 0), ("scale", 1), ("scale", 2)]} | {("Aureola", '["%s"]' % q, -1) for q in ("sorriso", "arco", "cuia", "onda", "bico")} | {("Traco" + l, '["grosso"]', -1) for l in "EMD"}
    for c in sorted(todos | set(g.canais)):
        o, p, i = c
        ks = dict(g.canais.get(c, {}))
        n = neutro(o, p)
        if ks and min(ks) > 22 and not g.laco:          # quieto ate perto da primeira chave, em vez de deslizar desde o comeco
            ks[min(ks) - 14] = (n, "")
        ks.setdefault(1, (n, ""))
        if g.laco:
            ks[g.N] = (ks[1][0], ks.get(g.N, (0, ""))[1])
        elif len(ks) > 1 or ks[1][0] != n:
            u = max(ks)
            if abs(ks[u][0] - n) > 1e-4 and o != "Carta":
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
        b = a.pose.bones["Pena1b" + lado]
        d = b.tail - b.head
        n = math.hypot(d.x, d.z)
        p[f] = b.tail.x + d.x / n * frente, b.tail.z + d.z / n * frente, -b.tail.y - .08, math.atan2(d.z, d.x) - math.pi / 2
    malhas(True)
    p[:f1 + 1, 3] = np.unwrap(p[:f1 + 1, 3])
    v = p[f1] - p[f1 - 1]
    v[:3] *= min(1, .15 / max(1e-6, np.linalg.norm(v[:3])))        # sai no rumo da mao, sem fugir da tela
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
    """Penas e tracos chegam atrasados: mola com amortecimento, puxada pela aceleracao do osso pai. Gravada em chaves."""
    a, sc = arm(), bpy.context.scene
    N = g.N
    malhas(False)
    voltas = 2 if g.laco else 1
    pos, ang = {}, {}
    alvos = ["TracoE", "TracoM", "TracoD", "BracoE", "BracoD"]
    P = np.zeros((N, len(alvos), 2))
    D = np.zeros((N, len(alvos), 2))
    for f in range(N):
        sc.frame_set(f + 1)
        for j, o in enumerate(alvos):
            b = a.pose.bones[o]
            d = b.tail - b.head
            P[f, j] = b.tail.x, b.tail.z
            D[f, j] = d.x, d.z
    h = 1 / FPS
    for j, o in enumerate(alvos):
        ps = np.vstack([P[:-1, j]] * voltas + [P[-1:, j]]) if g.laco else P[:, j]
        ds = np.vstack([D[:-1, j]] * voltas + [D[-1:, j]]) if g.laco else D[:, j]
        th = np.unwrap(np.arctan2(ds[:, 1], ds[:, 0]))
        n = len(ps)
        ac = np.zeros((n, 2))
        ac[1:-1] = (ps[2:] - 2 * ps[1:-1] + ps[:-2]) / h ** 2
        aa = np.zeros(n)
        aa[1:-1] = (th[2:] - 2 * th[1:-1] + th[:-2]) / h ** 2
        asa = o.startswith("Braco")
        l = o[-1]
        s = 1 if l == "D" else -1
        rumo = np.array([.8 * s, .45]) if asa else np.array([RUMO[l][0], RUMO[l][1]])
        lado = np.array([-rumo[1], rumo[0]])
        forca = (g.mola_asa if asa else g.mola_traco)
        w, z = (15.0, .42) if asa else (19.0, .30)
        w *= 2 if False else 1
        x = v = 0.0
        out = np.zeros(n)
        for f in range(n):
            puxa = -(ac[f] @ lado) * (.55 if asa else 1.5) - (aa[f] * .85 if asa else 0)
            puxa = float(np.clip(puxa, -260, 260))
            for _ in range(4):
                v += (puxa - 2 * z * w * v - w * w * x) * h / 4
                x += v * h / 4
            out[f] = x
        out = np.tanh(out * forca / .75) * .75
        out = out[-N:] if g.laco else out * np.clip((n - 1 - np.arange(n)) / 8, 0, 1)      # termina parado
        cede = CEDE_PENA if asa else CEDE_TRACO
        for parte, q in cede.items():
            osso = parte + l if asa else o + parte
            fc = curva(act, osso, "rotation_euler", 2)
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


PONTOS = {"aureola": ("Aureola", 0), "tracoE": ("TracoE3", 1), "tracoM": ("TracoM3", 1), "tracoD": ("TracoD3", 1), "asaE": ("Pena1bE", 1), "asaD": ("Pena1bD", 1), "carta": ("Carta", 0)}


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
        tela = np.c_[p[:, 0:1], p[:, 2:3] - .27] * d + [0, .27]
        v = np.linalg.norm(np.diff(tela, axis=0), axis=1)
        ruim = [int(i) + 2 for i in np.flatnonzero(np.nan_to_num(v) > .42)]
        if ruim:
            av.append("%s anda mais de .42 em 1 quadro: %s" % (k, ruim[:12]))
        ac = np.linalg.norm(tela[2:] - 2 * tela[1:-1] + tela[:-2], axis=1)
        ruim = [int(i) + 2 for i in np.flatnonzero(np.nan_to_num(ac) > .30)]
        if ruim:
            av.append("%s muda de velocidade de repente: %s" % (k, ruim[:12]))
        fora = [int(i) + 1 for i in np.flatnonzero((np.abs(np.nan_to_num(tela[:, 0])) > 2.0) | (np.nan_to_num(tela[:, 1]) > 2.25) | (np.nan_to_num(tela[:, 1]) < -1.7))]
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
    r = L.analyze_motion(bpy.context, armature_name="Anjo", profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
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
