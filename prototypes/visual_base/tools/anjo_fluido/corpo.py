"""Corpo vivo do Anjo (25/12/2026): as 3 figuras do icone aprovado (aureola, 3 tracos, duas asas) com peso e molas.
So numpy. Os gestos dizem a INTENCAO, em chaves por canal; atraso, balanco das penas e tremor saem das molas, a 60 qps.

Unidades: x para a direita, up para cima, z para quem ve. Centro do icone em (0, 0). Parado ele vai de -1.31 a 1.31 em x
e de -.45 a .45 em up; o centro da aureola fica em (0, -.22), com meia largura .57. Angulos em graus, + = sentido do
relogio (para a direita). Tempo das chaves em 1/30 s, a partir de 0.

CANAIS (parado = tudo 0, menos os indicados)
 corpo    x up z  roll yaw pitch   st (estica para cima, amassa se negativo)   sh (tremor 0..1)
 aureola  hx hup hz hr (tomba)  ho (abertura em graus: 0 = de perfil, um risco; 19 = PARADO; 90 = circulo de frente; pode dar voltas)
          hy (gira no eixo vertical, como moeda)  hs (tamanho, 0 = normal)  hq (achata: + largo e baixo)  hb (curva: + sorriso, - olho feliz)
 tracos   em grupo: sg (afasta da aureola)  sf (abre o leque)  sl (comprimento)  sw (grossura)  sb (verga)  sk (PARADO 1 = seguem a aureola; 0 = ficam no ar)
          um a um, com prefixo a (esquerda), b (meio) e c (direita): ax aup az ar (gira) al (comprimento)
          carrossel: car (0..1) poe os tres em roda na aureola; orb (graus; com 0 o do meio fica no fundo, que e o alto da tela, e os outros dois a 120 de cada lado), cr (raio extra), cu (altura), rad (0 em pe, 1 raio de sol)
 asas     as duas, espelhadas, com prefixo w; e so a esquerda (l) ou so a direita (r), que se SOMAM ao w:
          wx (+ para fora) wup wz  wf (+ levanta a ponta, girando na raiz)  wk (cotovelo, + levanta)  wb (curva das penas, + para cima)
          wn (abre as penas)  wt (gira no eixo vertical: 90 aponta para quem ve, 180 aponta para DENTRO, na frente da aureola)  ws (tamanho)
          wh (0..1: a asa acompanha a aureola em vez do corpo)  wp (1 = enfiada na aureola: a parte abaixo da borda da frente some)
          ap bp cp (o mesmo, para cada traco)
Ordem na tela: z. A aureola tem duas metades: o fundo fica atras de z=0 e a frente na frente; para cobrir a aureola inteira use z >= .6.
"""
import importlib.util
import math
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "anjo_icone"))
import giz  # noqa: E402
import icone  # noqa: E402

_s = importlib.util.spec_from_file_location("mago_motor", os.path.join(HERE, "..", "mago_fluido", "motor.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
curve, table, follow, accel, settle, smooth, euler = _m.curve, _m.table, _m.follow, _m.accel, _m.settle, _m.smooth, _m.euler
FPS, KEY = _m.FPS, _m.KEY

R = icone.R
AT = np.array([0, -.22])                                 # centro da aureola parada
PIVOT = np.array([0, -.10])
TH, KAP = .0472 * R, .1335                               # meia grossura do aro; o fundo parece mais fino que a frente
MID = R - TH
SIN0 = (49.3 / 140.5 - .0472 * (1 - KAP)) * R / MID
E0 = math.degrees(math.asin(SIN0))                       # abertura do icone parado
VIEW = 9.0                                               # distancia da camera


def rot(p, deg):
    """Gira no sentido do relogio, com up para cima."""
    a = np.radians(deg)
    c, s = np.cos(a), np.sin(a)
    return np.stack([p[..., 0] * c + p[..., 1] * s, -p[..., 0] * s + p[..., 1] * c], -1)


# ------------------------------------------------------------------- formas, tiradas do icone aprovado
_put = lambda q: ((np.asarray(q, float) - icone.O) * icone.K * R + (0, .22)) * [1, -1]
_dado = [(48.3, 76.3, 48.8, -45, .87), (145.4, 36.5, 61.0, 0, 1), (242.3, 75.8, 48.8, 45, .92)]
S_C = np.array([_put([(cx, cy)])[0] for cx, cy, *_ in _dado])     # centro, giro e comprimento de cada traco
S_A = np.array([d[3] for d in _dado], float)
S_L = np.array([d[2] for d in _dado]) * icone.K * R
S_K = np.sqrt(1 - (S_C[:, 0] / MID) ** 2)                # quanto cada traco sobe quando a aureola abre
TRACOS = [_put(giz.rot(icone.capsula(21.1 * icone.FINO["traco"] * d[4], d[2]), d[3]) + [d[0], d[1]]) for d in _dado]

_W0 = np.array([R + .17, .14])
_asa = lambda q: (giz.rot(np.asarray(q, float) * .84, -4) + _W0) * [1, -1]
ASA = _asa(icone.ASA)                                    # asa direita; a esquerda e o espelho
JOINT = _asa([(.05, .25), (.11, .03), (.30, -.22), (.66, -.50), (.66, .01), (.09, .14), (.49, .27)])
RAIZ, COTO, DOBRA, PONTA, PONTA2, RAIZ3, PONTA3 = JOINT
OSSOS_ASA = [("Braco", 0, 1), ("Pena1", 1, 2), ("Pena1b", 2, 3), ("Pena2", 1, 4), ("Pena3", 5, 6)]


def _seg(p, a, b):
    t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.hypot(*(p - a - t[:, None] * (b - a)).T)


def wing_weights(p):
    d = np.stack([_seg(p, JOINT[a], JOINT[b]) for _, a, b in OSSOS_ASA], 1)
    w = np.exp(-((d - d.min(1, keepdims=True)) / .055) ** 1.6)
    return w / w.sum(1, keepdims=True)


def stroke_weights(p, i):
    t = rot(p - S_C[i], -S_A[i])[:, 1] / S_L[i] + .5     # 0 embaixo, 1 em cima
    x = np.clip(t, 0, 1)[:, None] * 2 - np.arange(3)
    a = np.abs(x)
    w = np.where(a < 1, 1 - a, 0)
    w = w * w * (3 - 2 * w)
    return w / w.sum(1, keepdims=True)


# ------------------------------------------------------------------- canais
BODY = ("x", "up", "z", "roll", "yaw", "pitch", "st", "sh")
HALO = ("hx", "hup", "hz", "hr", "ho", "hy", "hs", "hq", "hb")
GROUP = ("sg", "sf", "sl", "sw", "sb", "sk", "car", "orb", "cr", "cu", "rad")
ONE = ("x", "up", "z", "r", "l", "p")
WING = ("x", "up", "z", "f", "k", "b", "n", "t", "s", "h", "p")
CH = BODY + HALO + GROUP + tuple(i + c for i in "abc" for c in ONE) + tuple(i + c for i in "wlr" for c in WING)
REST = {c: 0.0 for c in CH} | {"ho": E0, "sk": 1.0}


def lead(x, freq, loop, amount=.85):
    """Adianta o alvo o tanto que a mola atrasa, para o gesto bater na hora da chave."""
    N = len(x)
    go = 1.0 if loop else smooth(np.arange(N) / 8)
    at = np.arange(N) + amount / (math.pi * freq) * FPS * go
    return np.interp(at % (N - 1) if loop else np.minimum(at, N - 1), np.arange(N), x)


def spring(x, freq, damp, loop, force=None, amount=.8):
    s = follow(lead(x, freq, loop, amount), freq, damp, loop, force)
    return s if loop else settle(s, x)


def solve(spec):
    """Resolve um gesto: devolve a pose de cada peca em cada quadro."""
    loop, N = spec.get("loop", False), int(round(spec["n"] * FPS / KEY)) + 1
    t = np.arange(N) * KEY / FPS
    keys = [(k[0], {c: (E0 if c == "ho" and v is None else v) for c, v in k[1].items()}, *k[2:]) for k in spec["keys"]]
    for k in keys:
        bad = set(k[1]) - set(CH)
        assert not bad, f"canal desconhecido: {bad}"
    c = {k: curve(v, t) for k, v in table(keys, CH, REST).items()}
    if spec.get("hover"):                                # flutua: voltas inteiras, para o laco fechar
        a = math.tau * np.arange(N) / (N - 1) * spec["hover"]
        sin = lambda x: np.sin(x) - np.sin(x[0])
        c["up"], c["wf"], c["wb"] = c["up"] + .045 * sin(a), c["wf"] - 7 * sin(a + .9), c["wb"] - 9 * sin(a - .1)
        c["hr"], c["hup"] = c["hr"] + 1.2 * sin(a + 1.9), c["hup"] + .018 * sin(a - .7)
        c["sg"] = c["sg"] + .012 * sin(a - 1.3)
    soft = spec.get("soft", 1.0)                         # 1 = molas normais; menos = mais duro
    for k, f in (("x", 9), ("up", 9), ("z", 9), ("roll", 7.5), ("yaw", 7.5), ("pitch", 7.5), ("st", 8)):
        c[k] = spring(c[k], f, .78, loop)
    shake = c["sh"] * np.sin(math.tau * 12.5 * np.arange(N) / FPS)
    c["x"], c["roll"] = c["x"] + shake * .022, c["roll"] + shake * 1.5
    ax, au = accel(c["x"], loop), accel(c["up"], loop)
    ar = accel(c["roll"], loop)
    cap = lambda v, m: m * np.tanh(np.asarray(v) / m) * soft

    # aureola
    for k, f, d, force in (("hx", 9, .7, cap(-ax * .25, 40)), ("hup", 9, .7, cap(-au * .25, 40)), ("hz", 9, .75, None), ("ho", 9, .62, None), ("hy", 9, .7, None),
                           ("hs", 8, .55, None), ("hq", 8, .5, None), ("hb", 7, .5, cap(-au * .12, 12)), ("hr", 6.5, .5, cap(-ax * 14 - ar * .15, 1800))):
        c[k] = spring(c[k], f, d, loop, force)
    halo = np.stack([c[k] for k in HALO], 1)
    e = np.abs(np.sin(np.radians(c["ho"])))

    # tracos: cada um com uma mola diferente, por isso nunca chegam juntos
    S = np.empty((N, 3, 7))                              # x up z giro comprimento grossura verga
    big = 1 + c["hs"]
    for i, n in enumerate("abc"):
        way = i - 1
        off = np.tile(S_C[i] - AT, (N, 1))
        off[:, 1] += MID * (e - SIN0) * S_K[i] + c["hb"] * ((S_C[i, 0] / R) ** 2 - .5) * .7
        ang = S_A[i] + way * c["sf"]
        out = rot(np.array([0.0, 1.0]), S_A[i])
        off = rot(off * big[:, None] + out * c["sg"][:, None], way * c["sf"])
        # em roda na aureola
        th = np.radians(90 - c["orb"] - 120 * way)      # orb + = sentido do relogio
        rc = (R + .26) * (1 + c["cr"]) * big
        spun = np.stack([np.cos(th) * rc, np.sin(th) * rc * np.sin(np.radians(c["ho"])) + c["cu"]], 1)
        deep = -np.sin(th) * rc * np.cos(np.radians(c["ho"]))
        ray = (np.degrees(np.arctan2(np.cos(th), np.sin(th) * np.sign(np.sin(np.radians(c["ho"])) + 1e-9))) + 180) % 360 - 180
        w = np.clip(c["car"], 0, 1)
        off = off * (1 - w)[:, None] + spun * w[:, None]
        turn = (ray * c["rad"] - ang + 180) % 360 - 180
        ang = ang + turn * w
        # seguem a aureola (sk) e somam o que e so deste traco
        hold = c["sk"]
        off = rot(off, c["hr"] * hold) + AT + np.stack([c["hx"], c["hup"]], 1) * hold[:, None]
        ang = ang + c["hr"] * hold + c[n + "r"]
        x, u = off[:, 0] + c[n + "x"], off[:, 1] + c[n + "up"]
        f = (6.4, 7.6, 5.6)[i]
        x, u = spring(x, f, .50, loop, cap(-ax * .55, 60), .95), spring(u, f, .50, loop, cap(-au * .55, 60), .95)
        lean = spring(ang, f + .6, .48, loop, cap(-ax * 26, 2600), .95)
        S[:, i] = np.stack([x, u, c[n + "z"] + deep * w + c["hz"] * hold, lean, (1 + c["sl"]) * (1 + c[n + "l"]) * big, 1 + c["sw"],
                            c["sb"] * (1 if way == 0 else way) + spring(0 * x, 6.5, .35, loop, cap(ax * 60, 5200))], 1)

    # asas: o braco manda, as penas atrasam
    A = np.empty((N, 2, 10))                             # x up z braco cotovelo penas leque volta tamanho enfiada
    for j, n in enumerate("lr"):
        g = {k: c["w" + k] + c[n + k] for k in WING}
        side = 2 * j - 1
        pull = cap(-au * 30 + side * ax * -10, 3000)
        f = spring(g["f"], 5.6, .58, loop, pull)
        k = spring(g["k"], 5.0, .50, loop, pull * .5)
        whip = -(accel(f, loop) + accel(k, loop)) * .55 - au * 55
        b = spring(g["b"], 4.0, .36, loop, cap(whip, 6500), .7)
        n_ = spring(g["n"], 5.0, .45, loop, cap(np.abs(whip) * .25, 900))
        tw = spring(g["t"], 7.5, .7, loop)
        px, pu, pz = spring(g["x"], 7.5, .62, loop), spring(g["up"], 7.5, .62, loop), spring(g["z"], 8, .8, loop)
        h = np.clip(g["h"], 0, 1)
        root = np.stack([side * RAIZ[0] + side * px, RAIZ[1] + pu], 1)
        swung = rot(root - AT, c["hr"]) + AT + np.stack([c["hx"], c["hup"]], 1)
        root = root * (1 - h)[:, None] + swung * h[:, None]
        A[:, j] = np.stack([root[:, 0], root[:, 1], pz + c["hz"] * h, f + -side * c["hr"] * h, k, b, n_, tw, 1 + g["s"], np.clip(g["p"], 0, 1)], 1)
    out = {"N": N, "loop": loop, "body": np.stack([c[k] for k in BODY[:7]], 1), "halo": halo, "tracos": S, "asas": A,
           "enfia": np.stack([np.clip(c[n + "p"], 0, 1) for n in "abc"], 1), "card": None, "spec": spec}
    if "card" in spec:
        last = N - 1 if "release" not in spec else int(round(spec["release"] * FPS / KEY))
        rows = []
        for i in range(last + 1):
            v = spec["card"](i * KEY / FPS, points(out, i))
            rows.append(None if v is None else np.array(v, float))
        out["card"] = rows
        if "release" in spec:
            out["release"], out["land"] = last, spec["land"]
    return out


# ------------------------------------------------------------------- da pose para os pontos

def to_world(b, p, z=0.0):
    """Ponto do corpo (x, up) e profundidade -> (x, up, z) no mundo, com o amassado e os giros do corpo."""
    p = np.atleast_2d(p)
    s = b[6]
    q = np.stack([(p[:, 0] - PIVOT[0]) * (1 + s) ** -.5, -np.broadcast_to(z, len(p)).astype(float), (p[:, 1] - PIVOT[1]) * (1 + s)], 1) @ euler(*b[3:6]).T
    return np.c_[q[:, 0] + PIVOT[0] + b[0], q[:, 2] + PIVOT[1] + b[1], -q[:, 1] + b[2]]


def flat(w):
    """Mundo -> tela, com y para baixo, em unidades do icone."""
    s = VIEW / (VIEW - np.minimum(w[:, 2], VIEW - 1.5))
    return np.stack([w[:, 0] * s, -w[:, 1] * s], 1)


def wing_bones(a, side):
    """Juntas e giros dos 5 ossos de uma asa, ja no corpo. Devolve (giro, origem parada, origem na pose) por osso, sem o espelho."""
    f, k, b, n = -a[3], -a[4], -a[5], -a[6]
    ang = [f, f + k + n * .5 + b * .35, f + k + n * .5 + b, f + k + b * .7, f + k * .5 - n * .6 + b * .5]
    g = a[8]
    p1 = rot(COTO - RAIZ, ang[0]) * g
    p2 = p1 + rot(DOBRA - COTO, ang[1]) * g
    p3 = rot(RAIZ3 - RAIZ, ang[0]) * g
    return ang, [RAIZ, COTO, DOBRA, COTO, RAIZ3], [np.zeros(2), p1, p2, p1, p3]


def pose_wing(a, side, p, w):
    """p: pontos da asa DIREITA parada. Devolve (x, up, z) no corpo."""
    ang, o, q = wing_bones(a, side)
    d = sum(w[:, j:j + 1] * (rot(p - o[j], ang[j]) * a[8] + q[j]) for j in range(5))
    t = math.radians(a[7])
    return np.c_[side * d[:, 0] * math.cos(t) + a[0], d[:, 1] + a[1], d[:, 0] * math.sin(t) + a[2]]


def stroke_bones(s, i):
    """Tres ossos: base, meio e ponta. Devolve giros e centros."""
    L = S_L[i] * s[4] / 2
    a = [s[3] - s[6] / 2, s[3], s[3] + s[6] / 2]
    up = lambda g: rot(np.array([0.0, 1.0]), g)
    c = s[:2]
    return a, [c - up((a[0] + a[1]) / 2) * L, c, c + up((a[1] + a[2]) / 2) * L]


def pose_stroke(s, i, p, w):
    a, c = stroke_bones(s, i)
    q = rot(p - S_C[i], -S_A[i])
    d = 0
    for j in range(3):
        loc = np.stack([q[:, 0] * s[5], (q[:, 1] - (j - 1) * S_L[i] / 2) * (s[4] if j == 1 else 1)], 1)
        d = d + w[:, j:j + 1] * (rot(loc, a[j]) + c[j])
    return d


def ring(h, a):
    """Aro na pose h, nos angulos a: meio, borda de fora, borda de dentro e profundidade, no corpo. A borda de dentro some (None) de perfil."""
    x, u, z, r, o, y, s, q, b = h
    e, y = math.radians(o), math.radians(y)
    e1 = np.array([math.cos(y), 0.0])
    e2 = np.array([math.cos(e) * math.sin(y), math.sin(e)])
    M = np.stack([e1, e2], 1)
    cs = np.stack([np.cos(a), np.sin(a)])
    U, D, V = np.linalg.svd(M)
    Q = U @ V
    ce = abs(math.cos(e))
    th = np.stack([cs[0], cs[1] * (1 - KAP * ce / math.cos(math.radians(E0)))])
    half = (Q @ th).T * TH
    n = U @ (np.array([[max(D[1], .02)], [D[0]]]) * (V @ cs))
    n = (n / np.hypot(*n)).T * TH
    lam = smooth(1 - D[1] / .28)
    half = half * (1 - lam) + n * lam
    mid = (M @ cs).T * MID
    k1, k2 = D * MID - TH
    hole = None
    if k2 > .012:
        f = np.diag([min(1, k2 / (.10 * R)) ** .5, min(1, k1 / (.10 * R)) ** .5])
        hole = (U @ f @ U.T @ (mid - (Q @ th).T * TH).T).T + [0, .0126 * R * ce / math.cos(math.radians(E0)) * (1 if e2[1] > 0 else -1)]
    deep = MID * (np.cos(a) * math.sin(y) - np.sin(a) * math.cos(e) * math.cos(y))

    def put(p):
        p = p * [(1 + s) * (1 + q), (1 + s) / (1 + q)]
        p = np.stack([p[:, 0], p[:, 1] + b * ((p[:, 0] / R) ** 2 - .5)], 1)
        return rot(p, r) + AT + [x, u]
    return put(mid), put(mid + half), None if hole is None else put(hole), deep * (1 + s) + z


def points(s, i):
    """Pontos uteis do quadro, no mundo: para prender a carta e para conferir."""
    b, A = s["body"][i], s["asas"][i]
    W = lambda p, z=0.0: to_world(b, np.atleast_2d(p), z)[0]
    out = {"halo": W(AT + s["halo"][i][:2], s["halo"][i][2]), "body": b, "ho": s["halo"][i][4], "hr": s["halo"][i][3] + b[3]}
    for j, n in enumerate("lr"):
        q = pose_wing(A[j], 2 * j - 1, np.array([PONTA, PONTA2, COTO]), wing_weights(np.array([PONTA, PONTA2, COTO])))
        out["tip" + n], out["mid" + n], out["elb" + n] = (W(v[:2], v[2]) for v in q)
        d = out["tip" + n] - out["elb" + n]
        out["ang" + n] = math.degrees(math.atan2(d[0], d[1]))
    for j, n in enumerate("abc"):
        q = s["tracos"][i][j]
        out[n] = W(q[:2], q[2])
    return out


ANGLES = {"body": (3, 4, 5), "halo": (3, 4, 5), "tracos": (3,), "asas": (7,)}


def blend(a, i, b, j, w):
    """Mistura duas poses como o AnimationPlayer do jogo; voltas inteiras contam como a mesma pose."""
    o = {"N": 1, "enfia": np.where(w < .5, a["enfia"][i], b["enfia"][j])[None]}
    for k in ("body", "halo", "tracos", "asas"):
        p, q = a[k][i], b[k][j].copy()
        for c in ANGLES[k]:
            q[..., c] = p[..., c] + (q[..., c] - p[..., c] + 180) % 360 - 180
        o[k] = (p * (1 - w) + q * w)[None]
    return o
