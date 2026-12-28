"""Gestos do Mago dentro do Blender aberto (Blender MCP). Cada gesto e um arquivo em gestos/ que chama as chaves:

    G = Gesto(dur=1.2)                         # segundos; laco=True se repete; solta=.433 se lanca a carta; ondas=n (ondas inteiras da cauda)
    G.k(0.10, "corpo.z -.12 cauda.meio -30")   # no instante, cada canal chega naquele valor
    G.k(0.22, "corpo.z .3 boca.abre .8", "sai")# terceiro argumento: como ele chega la
    G.h(0.40, "cauda corpo")                   # segura: repete o ultimo valor dos canais com esse comeco

Canal sem chave em 0 comeca no repouso, e volta a ele ate o fim (menos nos lacos). COMO CHEGA: nada = suave, para em cada
chave; passa = nao, use a propria chave; lin; entra, entra4 (acelera ate a chave: golpe, queda); sai, sai4 (arranca e freia);
vai, vai4 (acelera e freia); salto (troca seca).

CANAIS (graus e unidades do icone; angulos: + = para a direita, sentido do relogio)
  base, corpo, copa, aba, estrela, copia1..6, mini, carta:  x z y(+ = para quem ve) gira vira(de lado) tomba
     corpo leva tudo menos a estrela; copa e aba giram em volta do proprio meio, para se separarem
  corpo.estica (+ alto e fino, - amassado, com volume) corpo.treme(0..1.5)
  boca:  abre(-.2 apertada, 1.1 escancarada) sorri(-1.2 brava .. 1) torta(graus) x olho(1 = palpebras) desdem
  abaE abaD ou abas:  .sobe (graus, + = ponta para cima)
  copa.inclina(graus, na base) copa.bojo(bochecha)
  cauda:  raiz meio ponta (graus totais de cada terco; + enrola para a direita, - endireita e vai para a esquerda; repouso 0)
     estira(+.1 = mais comprida) onda(1 = viva, 0 = parada) dura(0..1.4) bola(onde esta o caroco, 0..1) bolo(tamanho dele)
     pega(1 = a ponta encosta na estrela, em px pz do meio dela) alvo(1 = ponta em ax az da tela) toca(1 = ponta em tx tz do chapeu)
  estrela:  sq(+ alta e fina) pop(+ maior) bracos(+ para cima) cabeca perna(+ para a direita)
     cauda(1 = presa a ponta da cauda) abaE abaD(1 = presa a ponta da aba); hx hz = o quanto fica longe do ponto em que se prende
  copiaN.s, mini.s, carta.s: 0 = guardada
  carta.cauda(1 = na ponta da cauda) carta.boca(1 = na boca; x z contam a partir dela). Com solta=, ela voa sozinha dali em diante."""
import json
import math
import os
import runpy
import sys

import bpy
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.environ.get("MAGO_SAIDA") or os.path.join(os.environ["TEMP"], "mago_blender")
F = dict(np.load(os.path.join(AQUI, "forma.npz")))
FPS, GRAU, VOO, POUSO = 60, math.pi / 180, 20, (-3.04, 3.2)
ORDEM = ["idle", "look", "throw_low", "throw_spin", "throw_high", "react", "attack", "damage", "laugh", "hurt", "magic_j", "magic_q", "magic_k", "monster", "numeral"]
CHEGA = {"": None, "lin": "LINEAR", "salto": "CONSTANT",
         "sai": (.22, .68, 0), "sai4": (.16, .84, 0), "vai": (.42, .42, 0), "vai4": (.62, .62, 0), "entra": (.55, .20, 1.9), "entra4": (.72, .14, 2.8)}
LUGAR = {"x": ("location", 0, 1), "z": ("location", 1, 1), "y": ("location", 2, 1), "gira": ("rotation_euler", 2, -GRAU), "vira": ("rotation_euler", 1, GRAU), "tomba": ("rotation_euler", 0, GRAU)}
OSSO = {"base": "Root", "corpo": "Corpo", "copa": "Copa", "aba": "Aba", "cauda": "Cauda", "estrela": "Estrela", "mini": "Mini", "carta": "Carta", **{"copia%d" % i: "Copia%d" % i for i in range(1, 7)}}
CONTAS = {"corpo": {"estica": ("Cauda", "estica"), "treme": ("Corpo", "treme")}, "copa": {"inclina": ("Cauda", "inclina"), "bojo": ("Cauda", "bojo")},
          "cauda": {k: ("Cauda", k) for k in ("raiz", "meio", "ponta", "estira", "onda", "dura", "bola", "bolo", "pega", "px", "pz", "toca", "tx", "tz", "alvo", "ax", "az")},
          "estrela": {k: ("Estrela", k) for k in ("sq", "pop", "bracos", "cabeca", "perna", "cauda", "abaE", "abaD", "hx", "hz")}, "carta": {k: ("Carta", k) for k in ("cauda", "boca")}}
MAPA = {"Hips": "Corpo", "Head": "Copa04", "Tail1": "Copa07", "Tail2": "Copa10", "Tail3": "Copa13", "Tail4": "Copa16", "RightHand": "AbaD2", "LeftHand": "AbaE2", "Star": "Estrela"}

# ---------- espinha ----------
ESP, TB, MEIA = F["espinha"], F["tb"], F["meia"]
NB = len(ESP) - 1
SEG = np.diff(ESP, axis=0)
SEGL, SEGA = np.hypot(*SEG.T), np.unwrap(np.arctan2(SEG[:, 0], SEG[:, 1]))       # 0 = para cima, + = para a direita
TJ = TB[1:-1]                                                                     # uma dobra em cada junta


def _onde(c, w):
    b = np.where(np.abs(TJ - c) < w, np.cos((TJ - c) / w * math.pi / 2) ** 2, 0)
    return b / b.sum()


BASE = np.stack([_onde(.30, .25), _onde(.54, .32), _onde(.88, .34)])
INCLINA = _onde(.20, .20)
RABO = np.clip((TB[:-1] - .30) / .45, 0, 1)
RABO = RABO * RABO * (3 - 2 * RABO)
TETO = .56 * SEGL[1:] / np.maximum(MEIA[1:-1], .04)                               # pano grosso dobra pouco
MOLE = np.array([.090, .020, .010, .012])
LO, HI, UNI = np.array([-.6, -1.2, -1.5, -.5]), np.array([.6, 1.2, 1.5, .8]), np.array([70 * GRAU, 110 * GRAU, 90 * GRAU, .55])


def ossos(bend, st, ln, z0, tilt):
    """Juntas da copa e direcao de cada osso, no espaco da copa (x, altura), com as dobras em radianos."""
    b, resto = np.empty(NB - 1), 0.0
    for j in range(NB - 1):                              # o que passa do teto vai para a junta de cima
        v = bend[j] + resto
        b[j] = TETO[j] * math.tanh(v / TETO[j]) if j < NB - 2 else v
        resto = (v - b[j]) * .9
    gira = np.r_[tilt, b]
    ang = SEGA + np.cumsum(gira)
    cresce = 1 + st * (1 - .6 * RABO) + 2.2 * ln * RABO
    passo = np.stack([np.sin(ang), np.cos(ang)], 1) * (SEGL * cresce)[:, None]
    p = np.vstack([[0, 0], np.cumsum(passo, 0)]) + ESP[0] + [0, z0]
    return p, ang, gira, cresce


def alcanca(bend, st, ln, z0, tilt, alvo, w, d):
    """Leva a ponta ao alvo mexendo so nas tres dobras e no comprimento, a partir da solucao do quadro anterior."""
    fim = lambda q: ossos(bend + (q[:3] * UNI[:3]) @ BASE, st, max(-.12, ln + q[3] * UNI[3]), z0, tilt)[0][-1]
    mira = fim(np.zeros(4)) * (1 - w) + np.asarray(alvo) * w
    d = d.copy()
    for passo in range(12):
        p = fim(d)
        J = np.stack([(fim(d + np.eye(4)[k] * 1e-3) - p) / 1e-3 for k in range(4)], 1)
        if passo < 8:
            s = np.linalg.solve(J.T @ J + np.diag(MOLE), J.T @ (mira - p) - MOLE * d)
            d = np.clip(d + np.clip(s, -.35, .35), LO, HI)
        else:
            d = np.clip(d + np.clip(J.T @ np.linalg.solve(J @ J.T + np.eye(2) * 4e-3, mira - p), -.12, .12), LO, HI)
    return bend + (d[:3] * UNI[:3]) @ BASE, max(-.12, ln + d[3] * UNI[3]), d


# ---------- molas ----------
def segue(alvo, freq, freio, laco, forca=None, sub=6):
    """Segue o alvo com massa: atrasa, passa do ponto e assenta."""
    x = np.asarray(alvo, float)
    um = x.ndim == 1
    x = x[:, None] if um else x
    w, z = np.broadcast_to(math.tau * np.asarray(freq, float), x.shape), np.broadcast_to(np.asarray(freio, float), x.shape)
    p = np.zeros_like(x) if forca is None else (forca[:, None] if um else forca)
    a, v, dt, out = x[0].copy(), np.zeros(x.shape[1]), 1 / FPS / sub, np.empty_like(x)
    for _ in range(3 if laco else 1):
        for i in range(len(x)):
            j = max(0, i - 1)
            for s in range(sub):
                v = v + dt * (w[i] ** 2 * (x[j] + (x[i] - x[j]) * (s + 1) / sub - a) - 2 * z[i] * w[i] * v + p[i])
                a = a + dt * v
            out[i] = a
    return out[:, 0] if um else out


def acelera(x, laco):
    e = np.r_[x[-5:-1], x, x[1:5]] if laco else np.r_[np.repeat(x[:1], 4, 0), x, np.repeat(x[-1:], 4, 0)]
    s = np.convolve(e, np.array([1, 4, 6, 4, 1]) / 16, "same")
    return ((s[2:] - 2 * s[1:-1] + s[:-2]) * FPS ** 2)[3:-3]


def macio(u):
    u = np.clip(u, 0, 1)
    return u * u * (3 - 2 * u)


def entrega(mola, alvo, quadros=14):
    """No fim do gesto a mola entrega a pose exata, sem salto."""
    n = len(mola)
    w = macio((n - 1 - np.arange(n)) / quadros)
    return alvo + (mola - alvo) * (w[:, None] if mola.ndim > 1 else w)


def giro(e):
    """Euler XYZ do Blender (x, y, z) -> matriz, nos eixos da tela."""
    (a, b, c), s = np.cos(e), np.sin(e)
    X, Y, Z = np.array([[1, 0, 0], [0, a, -s[0]], [0, s[0], a]]), np.array([[b, 0, s[1]], [0, 1, 0], [-s[1], 0, b]]), np.array([[c, -s[2], 0], [s[2], c, 0], [0, 0, 1]])
    return Z @ Y @ X


# ---------- chaves ----------
def abre_canal(c, v):
    """Um canal do gesto vira um ou mais (osso, propriedade, indice, valor)."""
    peca, _, q = c.partition(".")
    if peca in ("abaE", "abaD", "abas"):
        if q != "sobe":
            raise ValueError("canal desconhecido: " + c)
        return [("Aba%s%d" % (l, i), "rotation_euler", 2, v * s * f * GRAU) for l, s in (("E", -1), ("D", 1)) if peca[-1] in (l, "s") for i, f in ((1, .55), (2, .6))]
    if peca == "boca":
        if q in ("abre", "sorri", "olho", "desdem"):
            return [("Aba", '["%s"]' % q, -1, v)]
        return [("Aba",) + {"torta": ("rotation_euler", 2, -v * GRAU), "x": ("location", 0, v)}[q]]
    if peca in CONTAS and q in CONTAS[peca]:
        o, p = CONTAS[peca][q]
        return [(o, '["%s"]' % p, -1, v)]
    if q in LUGAR:
        p, i, f = LUGAR[q]
        return [(OSSO[peca], p, i, v * f)]
    if q in ("s", "sx", "sz"):
        return [(OSSO[peca], "scale", i, v) for i in {"s": (0, 1, 2), "sx": (0,), "sz": (1,)}[q]]
    raise ValueError("canal desconhecido: " + c)


SOME = ("Carta", "Mini") + tuple("Copia%d" % i for i in range(1, 7))


def neutro(osso, prop):
    return 1.0 if prop == '["onda"]' or (prop == "scale" and osso not in SOME) else 0.0


class Gesto:
    def __init__(self, dur, laco=False, solta=None, ondas=None, puxa=1.0, batida=None, voo=(0.0, 540), declara=None):
        self.dur, self.laco, self.solta, self.puxa, self.batida, self.voo, self.declara = dur, laco, solta, puxa, batida, voo, declara or {}
        self.ondas = ondas or max(1, round(.95 * dur))
        self.canais, self.nomes = {}, {}
        self.N = int(round(dur * FPS)) + 1

    def k(self, t, texto, chega=""):
        f = int(round(t * FPS)) + 1
        tok = texto.replace(",", " ").split()
        if len(tok) % 2 or f > self.N:
            raise ValueError("chave ruim em %.2f: %s" % (t, texto))
        CHEGA[chega]
        for c, v in zip(tok[::2], tok[1::2]):
            for o, p, i, x in abre_canal(c, float(v)):
                self.canais.setdefault((o, p, i), {})[f] = (x, chega)
                self.nomes.setdefault(c.partition(".")[0], set()).add((o, p, i))
        return self

    def h(self, t, pecas):
        f = int(round(t * FPS)) + 1
        for p in pecas.replace(",", " ").split():
            alvo = [(o, q, i) for o, q, i, _ in abre_canal(p, 0.0)] if "." in p else self.nomes.get(p, ())
            for c in alvo:
                antes = [q for q in self.canais.get(c, {}) if q < f]
                if antes and f not in self.canais[c]:
                    self.canais[c][f] = (self.canais[c][max(antes)][0], "")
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
        return self


def arm():
    return bpy.data.objects["Mago"]


def curva(act, o, p, i):
    return act.fcurve_ensure_for_datablock(arm(), 'pose.bones["%s"]%s' % (o, p if p.startswith("[") else "." + p), index=max(i, 0), group_name=o)


def malhas(on):
    for ob in arm().children:
        if ob.type == "MESH":
            ob.hide_viewport = not on


def carrega(nome):
    return runpy.run_path(os.path.join(AQUI, "gestos", nome + ".py"), init_globals={"Gesto": Gesto})["G"]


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


def todos():
    a = arm()
    r = {(o, p, i) for o in a.pose.bones.keys() for p in ("location", "rotation_euler", "scale") for i in range(3)}
    return r | {(o.name, '["%s"]' % k, -1) for o in a.pose.bones for k in o.keys() if isinstance(o[k], float)}


def cria(nome):
    """Le o arquivo do gesto e monta a acao no esqueleto: chaves a mao e, por cima, a vida da cauda, das abas e da estrela."""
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
    avisos, H = [], {}
    tudo = todos()
    if set(g.canais) - tudo:
        raise ValueError("canais sem lugar no esqueleto: %s" % sorted(set(g.canais) - tudo))
    for c in sorted(tudo):                               # todo gesto escreve em todos os ossos: nenhum herda pose de outro
        o, p, i = c
        ks = dict(g.canais.get(c, {}))
        n = neutro(o, p)
        if ks and min(ks) > 22 and not g.laco:
            ks[min(ks) - 14] = (n, "")
        ks.setdefault(1, (n, ""))
        if g.laco:
            ks[g.N] = (ks[1][0], ks.get(g.N, (0, ""))[1])
        elif len(ks) > 1 and o not in SOME and not (p.startswith("[") and p[2:-2] in ("px", "pz", "tx", "tz", "ax", "az", "hx", "hz", "bola")):
            volta = 360 * GRAU if p == "rotation_euler" else 1e9
            fim = ks[max(ks)][0] - n
            if abs(fim - round(fim / volta) * volta) > 1e-4:
                avisos.append("%s %s nao volta ao repouso (fica em %.2f)" % (o, p + ("[%d]" % i if i >= 0 else ""), ks[max(ks)][0] / (GRAU if p == "rotation_euler" else 1)))
        fc = curva(act, o, p, i)
        fs = sorted(ks)
        fc.keyframe_points.add(len(fs))
        for k, f in zip(fc.keyframe_points, fs):
            k.co = (f, ks[f][0])
            k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED"
        if g.laco and len(fs) > 1:
            fc.modifiers.new("CYCLES")
        fc.update()
        pts = list(fc.keyframe_points)
        for k, q, prox in zip(pts[:-1], pts[1:], fs[1:]):
            e = CHEGA[ks[prox][1]]
            if isinstance(e, str):
                k.interpolation = e
                continue
            k.interpolation = "BEZIER"
            if e:                                        # alcas a mao: arranca macio, chega freando ou batendo
                dt, dv = q.co[0] - k.co[0], q.co[1] - k.co[1]
                k.handle_right_type = q.handle_left_type = "FREE"
                k.handle_right = (k.co[0] + e[0] * dt, k.co[1])
                q.handle_left = (q.co[0] - e[1] * dt, q.co[1] - e[2] * e[1] * dv)
        fc.update()
        if len(fs) > 1 or ks[fs[0]][0]:
            H[c] = np.array([fc.evaluate(f + 1) for f in range(g.N)])
        else:
            H[c] = np.full(g.N, float(ks[1][0]))
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, g.N
    act["solta"], act["laco"], act["batida"], act["declara"] = g.solta or 0.0, g.laco, g.batida or 0.0, json.dumps(g.declara)
    act.use_frame_range, act.frame_start, act.frame_end = True, 1, g.N
    act.use_cyclic = g.laco
    vive(g, act, H)
    sc.frame_set(1)
    return g, avisos


PE = {"Root": (0, -.95, 0), "Corpo": (0, -.66, 0), "Copa": (.12, .22, 0), "Aba": (0, -.62, 0)}
PAI = {"Corpo": "Root", "Copa": "Corpo", "Aba": "Corpo"}
CASA = np.array([1.0, .24, .06])


def vive(g, act, H):
    """Grava por cima das chaves o que tem massa: a cauda dobra com atraso e e jogada pela inercia, as pontas da aba e da estrela balancam,
    e o que esta preso (estrela na cauda, carta na boca) acompanha."""
    N, laco = g.N, g.laco
    P = lambda o, k: H[(o, '["%s"]' % k, -1)]
    L = lambda o: np.stack([H[(o, "location", i)] for i in range(3)], 1)
    R = lambda o: np.stack([H[(o, "rotation_euler", i)] for i in range(3)], 1)
    fecha = (lambda s, x: s) if laco else entrega
    treme = P("Corpo", "treme") * np.sin(math.tau * 12.5 * np.arange(N) / FPS)
    cx, cr = L("Corpo"), R("Corpo")
    if np.abs(treme).max() > 0:
        cx[:, 0] += treme * .022
        cr[:, 2] += treme * 1.5 * GRAU
        densa(curva(act, "Corpo", "location", 0), cx[:, 0])
        densa(curva(act, "Corpo", "rotation_euler", 2), cr[:, 2])

    def mundo(o, i, p):
        """Do espaco do osso (icone parado) para a tela: x, altura, para quem ve."""
        p = np.asarray(p, float)
        while o:
            b = np.array(PE[o])
            loc, rot = (cx[i], cr[i]) if o == "Corpo" else (LS[o][i], RS[o][i])
            p = giro(rot) @ (p - b) + b + loc
            o = PAI.get(o)
        return p

    def volta(o, i, p):
        linha = []
        while o:
            linha.append(o)
            o = PAI.get(o)
        p = np.asarray(p, float)
        for o in linha[::-1]:
            b = np.array(PE[o])
            loc, rot = (cx[i], cr[i]) if o == "Corpo" else (LS[o][i], RS[o][i])
            p = giro(rot).T @ (p - b - loc) + b
        return p

    LS, RS = {o: L(o) for o in ("Root", "Copa", "Aba")}, {o: R(o) for o in ("Root", "Copa", "Aba")}
    # inercia: o meio da copa acelera para um lado e a cauda fica para tras
    meio = np.array([mundo("Copa", i, (.05, .1, 0)) for i in range(N)])
    ax, az = acelera(meio[:, 0], laco), acelera(meio[:, 1], laco)
    ang = -np.unwrap(cr[:, 2] + RS["Copa"][:, 2] + RS["Root"][:, 2])
    ar = acelera(ang, laco) / GRAU
    lado = ax * np.cos(ang) - az * np.sin(ang) * .6
    alto = az * np.cos(ang) + ax * np.sin(ang)
    st, bojo, dura = P("Cauda", "estica"), P("Cauda", "bojo"), P("Cauda", "dura")
    fase = math.tau * g.ondas * np.arange(N) / (N - 1)
    quer = np.outer(P("Cauda", "inclina"), INCLINA) + np.outer(P("Cauda", "raiz"), BASE[0]) + np.outer(P("Cauda", "meio"), BASE[1]) + np.outer(P("Cauda", "ponta"), BASE[2])
    quer += P("Cauda", "onda")[:, None] * 3.9 * np.sin(fase[:, None] - TJ[None] * 4.4) * TJ[None] ** 1.3
    fr = (6.2 - 3.0 * TJ)[None] * (1 + 1.1 * dura[:, None])
    puxa = -(lado[:, None] * 12.5 + ar[:, None] * .12) * (.25 + .75 * TJ[None]) * (1 - .6 * dura[:, None]) * g.puxa
    puxa = np.clip(puxa, -3900, 3900)
    comeco = 1.0 if laco else macio(np.arange(N) / 8)
    idx = np.arange(N)[:, None] + 1.1 / (math.pi * fr) * FPS * .75 * (comeco if laco else comeco[:, None])
    q = np.arange(N)
    antes = np.stack([np.interp(idx[:, j] % (N - 1) if laco else np.minimum(idx[:, j], N - 1), q, quer[:, j]) for j in range(NB - 1)], 1)
    bend = fecha(segue(antes, fr, .42 + .22 * dura[:, None], laco, puxa), quer) * GRAU
    ln = fecha(segue(P("Cauda", "estira"), 6.0, .62, laco), P("Cauda", "estira"))
    # pontas da aba
    pontas = {}
    for l, s in (("E", 1), ("D", -1)):
        f = np.clip(-alto * 1.5 - s * ar * .012, -260, 260)
        m = fecha(segue(np.zeros(N), 4.6, .26, laco, f), np.zeros(N))
        m = .26 * np.tanh(m / .26) * 105 * GRAU * (-s)
        for i, k in ((1, .55), (2, .6)):
            v = H[("Aba%s%d" % (l, i), "rotation_euler", 2)] + m * k
            densa(curva(act, "Aba%s%d" % (l, i), "rotation_euler", 2), v)
        pontas[l] = H[("Aba%s1" % l, "rotation_euler", 2)] / .55 + m
    abre, sorri = P("Aba", "abre"), P("Aba", "sorri")
    densa(curva(act, "Aba", "scale", 0), H[("Aba", "scale", 0)] * (1 - .30 * st))
    # estrela solta
    es = L("Estrela") + CASA
    eg = R("Estrela")[:, 2].copy()

    def ponta_aba(l, i):
        s = -1 if l == "E" else 1
        x, z = s * 1.16 * (1 - .20 * abre[i]) * (1 - .3 * st[i]), -.46 + .10 * abre[i] + .285 * sorri[i]
        a = pontas[l][i]
        return mundo("Aba", i, (x, z + s * .42 * math.sin(a), .03))

    pega, toca, alvo = P("Cauda", "pega"), P("Cauda", "toca"), P("Cauda", "alvo")
    quente = {k: np.zeros(4) for k in "pta"}
    rot, esc, z0s, tip, tipa = np.empty((N, NB)), np.empty((N, NB, 2)), np.empty(N), np.empty((N, 3)), np.empty(N)
    presa = {l: np.clip(P("Estrela", "aba" + l), 0, 1) for l in "ED"}
    na_cauda = np.clip(P("Estrela", "cauda"), 0, 1)
    hx, hz = P("Estrela", "hx"), P("Estrela", "hz")
    for volta_ in range(2 if laco else 1):
        for i in range(N):
            z0, tilt = .13 * abre[i] + st[i] * .02, P("Cauda", "inclina")[i] * .12 * GRAU
            for l in "ED":
                if presa[l][i] > 0:
                    b = ponta_aba(l, i) + [hx[i], hz[i], .05]
                    es[i] = (L("Estrela")[i] + CASA) * (1 - presa[l][i]) + b * presa[l][i]
            b, n = bend[i], ln[i]
            for k, w, meta in (("p", pega[i], es[i] + [P("Cauda", "px")[i], P("Cauda", "pz")[i], 0]), ("t", toca[i], None),
                               ("a", alvo[i], np.array([P("Cauda", "ax")[i], P("Cauda", "az")[i], cx[i, 2]]))):
                if w > .002:
                    m = np.array([P("Cauda", "tx")[i], P("Cauda", "tz")[i]]) if meta is None else volta("Copa", i, meta)[:2]
                    b, n, quente[k] = alcanca(b, st[i], n, z0, tilt, m, min(1, w), quente[k])
                else:
                    quente[k] = quente[k] * .8
            p, a, gira, cresce = ossos(b, st[i], n, z0, tilt)
            larga = (1 + st[i]) ** -.62 * (1 + 2.2 * max(n, 0) * RABO) ** -.40 * np.ones(NB)
            u = (TB[:-1] + TB[1:]) / 2
            larga *= 1 + bojo[i] * np.exp(-((u - .26) / .20) ** 2)
            larga *= 1 + P("Cauda", "bolo")[i] * np.exp(-((u - P("Cauda", "bola")[i]) / .10) ** 2)
            larga[0] *= 1 - .06 * max(0, abre[i])
            # por dentro da curva o tubo nao pode dobrar sobre si mesmo
            curva_, repouso = np.abs(np.gradient(a)) / (SEGL * cresce), np.abs(np.gradient(SEGA)) / SEGL
            aperto, folga = curva_ * MEIA[:-1] * larga, np.maximum(1.0, repouso * MEIA[:-1])
            larga *= np.minimum(1, folga / np.maximum(aperto, 1e-6)) ** .85
            rot[i], esc[i], z0s[i] = -gira, np.stack([larga, cresce], 1), z0
            tip[i], tipa[i] = mundo("Copa", i, (p[-1, 0], p[-1, 1], .25)), a[-1] + ang[i]
            if na_cauda[i] > 0:
                es[i] = es[i] * (1 - na_cauda[i]) + (tip[i] + [hx[i], hz[i], .05]) * na_cauda[i]
    for j in range(NB):
        n = "Copa%02d" % (j + 1)
        densa(curva(act, n, "rotation_euler", 2), rot[:, j])
        densa(curva(act, n, "scale", 0), esc[:, j, 0])
        densa(curva(act, n, "scale", 1), esc[:, j, 1])
    # Copa01 nasce inclinado: sobe pelo eixo dele
    d = SEG[0] / SEGL[0]
    densa(curva(act, "Copa01", "location", 1), z0s * d[1])
    densa(curva(act, "Copa01", "location", 0), -z0s * d[0])
    # estrela: pontas moles, esticada no rumo do voo
    for i in range(3):
        densa(curva(act, "Estrela", "location", i), es[:, i] - CASA[i])
    vel = np.gradient(es[:, :2], axis=0) * FPS
    corre = np.hypot(*vel.T)
    longe = np.stack([acelera(es[:, 0], laco), acelera(es[:, 1], laco)], 1)
    fica = segue(np.zeros((N, 2)), 5.0, .24, laco, np.clip(-longe * .55, -75, 75))
    fica = .055 * np.tanh(fecha(fica, 0 * fica) / .055)
    rola = segue(np.zeros(N), 5.0, .3, laco, np.clip(acelera(eg, laco) / GRAU * .5, -9000, 9000))
    rola = 9 * np.tanh(fecha(rola, 0 * rola) / 9) * GRAU
    sq, pop, br = P("Estrela", "sq"), P("Estrela", "pop"), P("Estrela", "bracos") * GRAU
    sw = {"N": -P("Estrela", "cabeca") * GRAU, "S": P("Estrela", "perna") * GRAU, "E": -br, "D": br}      # + = anti-horario
    for l, v in {"N": (0, 1), "E": (-1, 0), "S": (0, -1), "D": (1, 0)}.items():
        gg, ee = np.empty(N), np.empty(N)
        base = np.array(v, float)
        for i in range(N):
            w = base * .24 * (1 + pop[i]) * (1 + (sq[i] if l in "NS" else -.6 * sq[i]))
            gira2 = lambda p, t: np.array([p[0] * math.cos(t) - p[1] * math.sin(t), p[0] * math.sin(t) + p[1] * math.cos(t)])
            w = gira2(w, eg[i] + sw[l][i] * .9 + rola[i])
            u, k = vel[i] / max(corre[i], 1e-6), .22 * math.tanh(max(0, corre[i] - 1.6) / 9)
            w = w + u * (w @ u) * k - (w - u * (w @ u)) * k * .35 + fica[i]
            w = gira2(w, -eg[i])
            da = math.atan2(base[0] * w[1] - base[1] * w[0], base @ w)
            gg[i], ee[i] = 17 * GRAU * math.tanh(da / (17 * GRAU)), np.clip(np.hypot(*w) / .24 / (1 + pop[i]), .70, 1.38) * (1 + pop[i])
        densa(curva(act, "Ponta" + l, "rotation_euler", 2), gg)
        densa(curva(act, "Ponta" + l, "scale", 1), ee)
        densa(curva(act, "Ponta" + l, "scale", 0), (1 + pop) * np.sqrt(1 / np.maximum(ee / (1 + pop), .5)))
    for i in range(3):
        densa(curva(act, "Estrela", "scale", i), H[("Estrela", "scale", i)] * (1 + .55 * pop))
    carta(g, act, H, tip, tipa, ang, lambda i: mundo("Aba", i, (H[("Aba", "location", 0)][i] * .5, -.50 - .16 * abre[i], .0)))


def carta(g, act, H, tip, tipa, ang, boca):
    N = g.N
    s = H[("Carta", "scale", 0)].copy()
    if s.max() < .03:
        return
    c = np.stack([H[("Carta", "location", i)] for i in range(3)] + [H[("Carta", "rotation_euler", 2)]], 1)
    nc, nb = np.clip(H[("Carta", '["cauda"]', -1)], 0, 1), np.clip(H[("Carta", '["boca"]', -1)], 0, 1)
    livre = c.copy()
    for i in range(N):
        if nb[i] > 0:
            b = boca(i)
            c[i] = c[i] * (1 - nb[i]) + np.r_[b + livre[i, :3], livre[i, 3] - ang[i]] * nb[i]
        if nc[i] > 0:                                    # pendurada pela beirada, na direcao da ponta
            d = np.array([math.sin(tipa[i]), math.cos(tipa[i]), 0])
            c[i] = c[i] * (1 - nc[i]) + np.r_[tip[i] + d * .33 + [livre[i, 0], livre[i, 1], .06 + livre[i, 2]], livre[i, 3] - tipa[i]] * nc[i]
    deita = np.ones(N)
    if g.solta:                                          # daqui em diante, so a indicacao do voo: no jogo vale o voo que ja existe
        f1 = int(round(g.solta * FPS))
        alvo, volta = g.voo
        v = c[f1] - c[f1 - 1]
        v[:3] *= min(1, .15 / max(1e-6, np.linalg.norm(v[:3])))
        reto = round((c[f1, 3] + math.copysign(volta * GRAU, v[3] or 1)) / math.tau) * math.tau
        fim = np.array([alvo, POUSO[0], POUSO[1], reto])
        for i in range(1, N - f1):
            u = min(1, i / VOO)
            w = u * u * (3 - 2 * u)
            c[f1 + i] = c[f1] * (1 - w) + fim * w + v * VOO * u * (1 - u) ** 2
            s[f1 + i], deita[f1 + i] = i < VOO + 20, 1 - .42 * w
    for i, (p, j) in enumerate([("location", 0), ("location", 1), ("location", 2), ("rotation_euler", 2)]):
        densa(curva(act, "Carta", p, j), c[:, i])
    for i in range(3):
        densa(curva(act, "Carta", "scale", i), s * (deita if i == 1 else 1))


# ---------- conferir ----------
def usa(nome):
    a = arm()
    act = bpy.data.actions[nome]
    for t in list(a.animation_data.nla_tracks):
        a.animation_data.nla_tracks.remove(t)
    a.animation_data.action, a.animation_data.action_slot = act, act.slots[0]
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, int(act.frame_range[1])
    return act


PONTOS = {"ponta da cauda": ("Copa16", 1), "meio da cauda": ("Copa10", 1), "aba esquerda": ("AbaE2", 1), "aba direita": ("AbaD2", 1), "estrela": ("Estrela", 0), "carta": ("Carta", 0)}


def confere(nome):
    """Pulos de um quadro para o outro e saidas do quadro, na tela."""
    act, a, sc = usa(nome), arm(), bpy.context.scene
    N = int(act.frame_range[1])
    malhas(False)
    T = {k: np.zeros((N, 3)) for k in PONTOS}
    vista = np.zeros(N)
    for f in range(N):
        sc.frame_set(f + 1)
        for k, (o, ponta) in PONTOS.items():
            b = a.pose.bones[o]
            T[k][f] = b.tail if ponta else b.head
        vista[f] = a.pose.bones["Carta"].scale[0]
    malhas(True)
    av = []
    for k, p in T.items():
        if k == "carta":
            if vista.max() < .03:
                continue
            p = np.where(vista[:, None] < .5, np.nan, p)
        d = 9.0 / (9.0 + p[:, 1:2])
        tela = np.c_[p[:, 0:1], p[:, 2:3] - .69] * d + [0, .69]
        v = np.nan_to_num(np.linalg.norm(np.diff(tela, axis=0), axis=1))
        ruim = [int(i) + 2 for i in np.flatnonzero(v > .45)]
        if ruim:
            av.append("%s anda mais de .45 em 1 quadro: %s" % (k, ruim[:12]))
        ac = np.nan_to_num(np.linalg.norm(tela[2:] - 2 * tela[1:-1] + tela[:-2], axis=1))
        ruim = [int(i) + 2 for i in np.flatnonzero(ac > .30)]
        if ruim:
            av.append("%s muda de velocidade de repente: %s" % (k, ruim[:12]))
        t = np.nan_to_num(tela)
        fora = [int(i) + 1 for i in np.flatnonzero((np.abs(t[:, 0]) > 2.36) | (t[:, 1] > 3.05) | (t[:, 1] < -1.75))]
        if fora and k != "carta":
            av.append("%s sai do quadro: %d a %d" % (k, fora[0], fora[-1]))
    return av


def lente(nome):
    """Motion Lens 1.5 na acao: auditoria, principios de animacao pela camera e squash e stretch da copa e da estrela."""
    import motion_lens as Lens
    from motion_lens_parts import principles_cli, squash_blender
    from motion_lens_parts.principles import report
    act, sc = usa(nome), bpy.context.scene
    N = int(act.frame_range[1])
    malhas(False)
    sc.motion_lens_ground_z = -10.0
    sc.motion_lens_analyze_color = False
    sc.motion_lens_bone_map = json.dumps(MAPA)
    pasta = os.path.join(SAIDA, "lens")
    os.makedirs(pasta, exist_ok=True)
    sc.motion_lens_output_dir = pasta
    dec = {**json.loads(act["declara"]), "ciclo": bool(act["laco"])}
    if act["batida"]:
        dec.setdefault("contatos", [act["batida"]])
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": N, "principios": dec, **({"loop_tolerance": .01} if act["laco"] else {})})
    r = Lens.analyze_motion(bpy.context, armature_name="Mago", profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
    with open(os.path.join(pasta, nome + ".txt"), "w", encoding="utf-8") as h:
        h.write(Lens.build_report(bpy.context, analysis=r))
    print("  MOTION LENS nota %.1f, contrato %s" % (r.overall_score, r.contract.get("violations") or "ok"))
    al = {}
    for i in r.all_issues:
        if i.severity in ("ALTO", "MEDIO"):
            al.setdefault("%s %s" % (i.severity, i.kind), []).append((i.frame, i.bone))
    for k, v in al.items():
        print("   ", k, v[:9])
    malhas(True)
    pr = principles_cli.measure(bpy.context, "Mago", skip=("Carta", "Mini", "Cauda") + tuple("Copia%d" % i for i in range(1, 7)))[0]
    with open(os.path.join(pasta, nome + "_principios.json"), "w", encoding="utf-8") as h:
        json.dump(pr, h, ensure_ascii=False, indent=1, default=str)
    for x in report.lines(pr):
        print("    PRINCIPIO", x)
    for alvo in ("Copa1", "Estrela1"):
        try:
            q = squash_blender.audit(bpy.context, alvo)
            print("    SQUASH", alvo, [(e.get("papel"), e.get("quadro"), e.get("quanto")) for e in q.get("eventos", [])][:9], "alertas:", [(e.get("tipo"), e.get("quadro")) for e in q.get("alertas", [])][:6])
        except Exception as e:
            print("    SQUASH", alvo, "nao medido:", e)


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
    """Um quadro da cena, sobre o fundo do jogo, em 0..1 e de cima para baixo."""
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


def salva(rgb, p):
    h, w = rgb.shape[:2]
    im = bpy.data.images.new("_folha", w, h, alpha=False)
    im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(np.dstack([rgb[::-1], np.ones((h, w), np.float32)]).astype(np.float32).ravel())
    im.filepath_raw, im.file_format = p, "PNG"
    im.save()
    bpy.data.images.remove(im)


def monta_folha(ims, nums, colunas, p, corta=True):
    cel = ims[0].shape[0]
    y0, y1, x0, x1 = 0, cel, 0, cel
    if corta:
        cheio = np.max([im[..., 2] for im in ims], 0) > .2
        ys, xs = np.flatnonzero(cheio.any(1)), np.flatnonzero(cheio.any(0))
        y0, y1, x0, x1 = max(0, ys[0] - 20), min(cel, ys[-1] + 8), max(0, xs[0] - 6), min(cel, xs[-1] + 7)
    ims = [np.ascontiguousarray(im[y0:y1, x0:x1]) for im in ims]
    h, w = ims[0].shape[:2]
    out = np.zeros((-(-len(ims) // colunas) * (h + 4), colunas * (w + 4), 3), np.float32) + .17
    for i, (f, im) in enumerate(zip(nums, ims)):
        numero(im, f, 5, 4)
        y, x = (i // colunas) * (h + 4), (i % colunas) * (w + 4)
        out[y:y + h, x:x + w] = im
    salva(out, p)
    return p


def folha(nome, quadros=None, passo=3, de=1, ate=None, cel=300, colunas=7):
    act = usa(nome)
    quadros = quadros or list(range(de, (ate or int(act.frame_range[1])) + 1, passo))
    return monta_folha([pinta(f, cel) for f in quadros], quadros, colunas, os.path.join(SAIDA, nome + ".png"))


def testa(nome, passo=3, cel=300, colunas=7, de=1, ate=None, quadros=None, lens=True):
    """Tudo de uma vez: monta a acao, confere, passa no Motion Lens e desenha a folha."""
    g, av = cria(nome)
    av += confere(nome)
    print("GESTO %s: %d quadros, %.2f s%s" % (nome, g.N, g.dur, ", laco" if g.laco else ""))
    for x in av:
        print("  AVISO", x)
    if lens:
        lente(nome)
    print("  FOLHA", folha(nome, quadros, passo, de, ate, cel, colunas))


def poe(texto, nome="_pose"):
    """Pose parada, para achar uma forma antes de animar."""
    a = arm()
    g = Gesto(2 / FPS, laco=False)
    for c, v in zip(texto.split()[::2], texto.split()[1::2]):
        g.k(0, "%s %s" % (c, v))
        g.k(2 / FPS, "%s %s" % (c, v))
    return g


def poses(textos, png="poses.png", cel=300, colunas=6):
    global carrega
    velho, ims = carrega, []
    try:
        for t in textos:
            carrega = lambda _n, t=t: poe("cauda.onda 0 " + t)
            cria("_pose")
            ims.append(pinta(2, cel))
    finally:
        carrega = velho
        bpy.data.actions.remove(bpy.data.actions["_pose"])
    print("POSES", monta_folha(ims, list(range(1, len(ims) + 1)), colunas, os.path.join(SAIDA, png)))
