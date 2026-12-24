"""Motor fluido do Chapeu do Mago (24/12/2026). So numpy: nao precisa do Blender para animar nem para ver.

O corpo e feito de curvas, nao de blocos: a copa e o tentaculo sao um tubo em volta de uma espinha de 12 ossos,
a aba e uma fita de 9 ossos que abre como boca, e a estrela e um bicho solto. Os gestos dizem a INTENCAO (chaves
por canal); o peso, o atraso da ponta, o balanco da aba e das pontas da estrela saem de molas, a 60 quadros por segundo.

Unidades: x para a direita, up para cima, centro do icone em (0, 0). O chapeu parado vai de -1.16 a 1.16 em x e de
-.90 a 1.08 em up. Angulos em graus, + = sentido do relogio (para a direita). Tempo das chaves em 1/30 s, a partir de 0.
"""
import math

import numpy as np
from scipy.spatial import cKDTree

FPS, KEY = 60, 30
K, CENTER = .95, (0.0, 1.95)
NB, NA = 12, 9                       # ossos da copa e da aba
HOME = np.array([1.0, .24])          # onde a estrela fica no icone parado
STAR_R, STAR_K = .24, .3
PIVOT = np.array([0.0, -.66])

# ------------------------------------------------------------------- formas (as mesmas do icone aprovado)


def bez(p, n):
    t = np.linspace(0, 1, n)[:, None]
    p = np.array(p, float)
    return (1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t * t * p[2] + t ** 3 * p[3]


def arc(pts, n):
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]
    q = np.linspace(0, d[-1], n)
    return np.c_[np.interp(q, d, pts[:, 0]), np.interp(q, d, pts[:, 1])]


def up(p):
    return np.array(p, float) * [1, -1]


NT, NV, NS = 49, 7, 49
_left = up(np.r_[bez([(-.56, .40), (-.50, -.10), (-.36, -.62), (-.04, -.94)], 80), bez([(-.04, -.94), (.26, -1.22), (.78, -1.10), (.96, -.60)], 80)[1:]])
_right = up(np.r_[bez([(.56, .40), (.48, .12), (.36, -.20), (.38, -.52)], 80), bez([(.38, -.52), (.46, -.76), (.74, -.80), (.96, -.60)], 80)[1:]])
_base = up(bez([(-.56, .40), (-.20, .50), (.20, .50), (.56, .40)], NV))
_top = up(bez([(-1.16, .46), (-.70, .72), (.70, .72), (1.16, .46)], NS))
_bot = up(bez([(-1.16, .46), (-.92, 1.02), (.92, 1.02), (1.16, .46)], NS))


def _pair():
    """Casa cada ponto do lado de fora com um do lado de dentro, sem cruzar as travessas do tubo."""
    n = 90
    a, b = arc(_left, n), arc(_right, n)
    cost = np.hypot(*(a[:, None] - b[None]).transpose(2, 0, 1))
    ta, tb = np.gradient(a, axis=0), np.gradient(b, axis=0)
    ta, tb = ta / np.hypot(*ta.T)[:, None], tb / np.hypot(*tb.T)[:, None]
    cost = cost ** 2 + .25 * (1 - ta @ tb.T)
    best = np.full((n, n), 1e9)
    frm = np.zeros((n, n), int)
    best[0, 0] = 0
    for i in range(n):
        for j in range(n):
            for m, (di, dj, w) in enumerate(((1, 1, 1.0), (1, 0, .62), (0, 1, .62))):
                if i >= di and j >= dj and (i or j):
                    c = best[i - di, j - dj] + cost[i, j] * w + (.0025 if m else 0)
                    if c < best[i, j]:
                        best[i, j], frm[i, j] = c, m
    i = j = n - 1
    path = [(i, j)]
    while i or j:
        di, dj = ((1, 1), (1, 0), (0, 1))[frm[i, j]]
        i, j = i - di, j - dj
        path.append((i, j))
    path = np.array(path[::-1], float)
    for _ in range(60):                       # travessas espacadas por igual
        path[1:-1] = .5 * path[1:-1] + .25 * (path[:-2] + path[2:])
    at = lambda c, x: np.c_[np.interp(x, np.arange(n), c[:, 0]), np.interp(x, np.arange(n), c[:, 1])]
    la, lb = at(a, path[:, 0]), at(b, path[:, 1])
    mid = (la + lb) / 2
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(mid, axis=0).T))]
    q = np.linspace(0, d[-1], NT)
    ia, ib = np.interp(q, d, path[:, 0]), np.interp(q, d, path[:, 1])
    return at(a, ia), at(b, ib)


L, R = _pair()
T = np.linspace(0, 1, NT)
V = np.linspace(0, 1, NV)
CROWN = L[:, None] * (1 - V[None, :, None]) + R[:, None] * V[None, :, None]
_drop = (_base - CROWN[0])[None] * (np.clip(1 - T / .16, 0, 1) ** 2)[:, None, None]
CROWN = CROWN + _drop
S = np.linspace(0, 1, NS)
BRIM = np.stack([_top, (_top + _bot) / 2, _bot], 1)


def star_shape():
    a = np.arange(8) * math.tau / 8
    r = np.where(np.arange(8) % 2, STAR_R * STAR_K, STAR_R)
    return np.c_[HOME[0] + np.sin(a) * r, HOME[1] + np.cos(a) * r]      # comeca em cima, no sentido do relogio


STAR = star_shape()
LIMB = np.array([(0, 1), (1, 0), (0, -1), (-1, 0)], float) * STAR_R      # N, E, S, W


def tangent(c):
    d = np.gradient(c, axis=0)
    return np.degrees(np.arctan2(d[:, 0], d[:, 1]))                      # 0 = para cima, + = para a direita


def at_param(c, u):
    x = np.linspace(0, 1, len(c))
    return np.c_[np.interp(u, x, c[:, 0]), np.interp(u, x, c[:, 1])]


_mid = CROWN[:, [0, -1]].mean(1)
_mid[:2] = [[0, -.42], [.004, -.42 + (_mid[2, 1] + .42) / 2]]
TB = np.linspace(0, 1, NB)
SPINE = at_param(_mid, TB)
RHO = np.interp(TB, T, np.unwrap(np.radians(tangent(_mid))) * 180 / math.pi)
RHO[0] = 0.0
SEG = np.diff(SPINE, axis=0)
SEGL = np.hypot(*SEG.T)
SEGA = np.degrees(np.arctan2(SEG[:, 0], SEG[:, 1]))
HALF = np.interp(TB, T, np.hypot(*(L - R).T) / 2)
_bm = BRIM[:, 1]
SB = np.linspace(0, 1, NA)
BC = at_param(_bm, SB)
BRHO = np.interp(SB, S, tangent(_bm))


def bspline(u, n):
    """Pesos suaves (quadraticos) de n ossos igualmente espacados, somando 1."""
    x = np.asarray(u, float)[..., None] * (n - 1) - np.arange(n)
    a = np.abs(x)
    w = np.where(a < .5, .75 - a * a, np.where(a < 1.5, .5 * (1.5 - a) ** 2, 0))
    return w / w.sum(-1, keepdims=True)


def lip_weight(t, v):
    near = np.clip(1 - np.asarray(t) / .20, 0, 1) ** 2
    v = np.asarray(v, float)
    b = np.stack([np.clip(1 - np.abs(v - c) / .5, 0, 1) for c in (.25, .75)], -1)
    edge = np.clip(np.minimum(v, 1 - v) / .34, 0, 1)
    edge = edge * edge * (3 - 2 * edge)
    return b / np.maximum(b.sum(-1, keepdims=True), 1e-6) * (near * edge)[..., None]


# ------------------------------------------------------------------- chaves

CH = ("x", "up", "z", "roll", "yaw", "pitch", "m", "sm", "jaw", "jx", "st", "puff", "lean", "c1", "c2", "c3", "ln", "wa", "stiff",
      "aim", "tap", "tx", "tu", "grab", "wx", "wu", "gulp", "ga", "sneer", "fl", "fr", "sh", "ox", "ou", "ar")
SCH = ("x", "up", "z", "spin", "flip", "arm", "hi", "leg", "sq", "pop", "hold", "gr", "gl", "hx", "hu")


def table(keys, channels, start):
    out = {c: [] for c in channels}
    for k in keys:
        f, vals, how = (k[0], k[1], k[2] if len(k) > 2 else "c")
        for c, v in vals.items():
            out[c].append((float(f), float(v), how))
    for c, t in out.items():
        t.sort(key=lambda a: a[0])
        if not t or t[0][0] > 0:
            t.insert(0, (0.0, start.get(c, 0.0), "c"))
    return out


def curve(keys, t):
    """Curva continua pelas chaves. c = passa sem parar e so freia onde muda de rumo (nunca passa do ponto).
    s = chega parando. i = acelera ate a chave (batida). o = sai disparado e freia. y = gravidade. l = reta."""
    t = np.asarray(t, float)
    f = np.array([k[0] for k in keys])
    v = np.array([k[1] for k in keys])
    how = [k[2] for k in keys]
    n = len(f)
    if n == 1:
        return np.full(len(t), v[0])
    h, d = np.diff(f), np.diff(v) / np.maximum(np.diff(f), 1e-6)
    m = np.zeros(n)
    for i in range(1, n - 1):
        if how[i] == "c" and d[i - 1] * d[i] > 0:
            a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (a + b) / (a / d[i - 1] + b / d[i])
    out = np.interp(t, f, v)
    for i in range(n - 1):
        q = (t >= f[i]) & (t <= f[i + 1])
        if not q.any() or h[i] < 1e-6:
            continue
        u, k = (t[q] - f[i]) / h[i], how[i + 1]
        e = {"l": u, "i": u ** 2.6, "o": 1 - (1 - u) ** 2.6, "y": u * u if v[i + 1] < v[i] else 1 - (1 - u) ** 2}.get(k)
        if e is not None:
            out[q] = v[i] + (v[i + 1] - v[i]) * e
            continue
        out[q] = ((2 * u ** 3 - 3 * u * u + 1) * v[i] + (u ** 3 - 2 * u * u + u) * m[i] * h[i]
                  + (3 * u * u - 2 * u ** 3) * v[i + 1] + (u ** 3 - u * u) * m[i + 1] * h[i])
    return out


# ------------------------------------------------------------------- molas

def follow(target, freq, damp, loop, force=None, sub=6):
    """Segue o alvo com massa: atrasa, passa do ponto e assenta. freq em Hz (numero ou vetor), por coluna ou quadro."""
    x = np.asarray(target, float)
    one = x.ndim == 1
    x = x[:, None] if one else x
    n = len(x)
    w = np.broadcast_to(math.tau * np.asarray(freq, float), x.shape) if np.ndim(freq) else np.full(x.shape, math.tau * freq)
    z = np.broadcast_to(np.asarray(damp, float), x.shape)
    p = np.zeros_like(x) if force is None else (force[:, None] if one else force)
    a, v, dt = x[0].copy(), np.zeros(x.shape[1]), 1 / FPS / sub
    out = np.empty_like(x)
    for lap in range(3 if loop else 1):
        for i in range(n):
            j = max(0, i - 1)
            for s in range(sub):
                u = (s + 1) / sub
                g = x[j] + (x[i] - x[j]) * u
                v = v + dt * (w[i] ** 2 * (g - a) - 2 * z[i] * w[i] * v + p[i])
                a = a + dt * v
            out[i] = a
    return out[:, 0] if one else out


def accel(x, loop):
    """Aceleracao suave em unidades por segundo ao quadrado."""
    x = np.asarray(x, float)
    ext = np.r_[x[-5:-1], x, x[1:5]] if loop else np.r_[np.repeat(x[:1], 4, 0), x, np.repeat(x[-1:], 4, 0)]
    k = np.array([1, 4, 6, 4, 1]) / 16
    s = np.convolve(ext, k, "same")
    return ((s[2:] - 2 * s[1:-1] + s[:-2]) * FPS ** 2)[3:-3]


def smooth(u):
    u = np.clip(u, 0, 1)
    return u * u * (3 - 2 * u)


def settle(sim, target, frames=14):
    """No fim do gesto a mola entrega a pose exata, sem salto."""
    n = len(sim)
    w = smooth((n - 1 - np.arange(n)) / frames)
    return target + (sim - target) * (w[:, None] if sim.ndim > 1 else w)


# ------------------------------------------------------------------- curvatura do tentaculo

_tj = TB[1:]                             # uma dobra em cada junta


def _bump(c, w):
    b = np.where(np.abs(_tj - c) < w, np.cos((_tj - c) / w * math.pi / 2) ** 2, 0)
    return b / b.sum()


BASIS = np.stack([_bump(.30, .25), _bump(.54, .32), _bump(.88, .34)])     # c1 raiz, c2 meio, c3 ponta: graus TOTAIS da regiao
LEAN = _bump(.20, .20)
TAIL = smooth((_tj - .30) / .45)


def rot2(v, deg):
    a = np.radians(deg)
    c, s = np.cos(a), np.sin(a)
    return np.stack([v[..., 0] * c + v[..., 1] * s, -v[..., 0] * s + v[..., 1] * c], -1)


# A parte larga do chapeu e pano grosso: cada junta tem um teto de dobra, e o que passa dele vai para a junta de cima.
CAP = np.degrees(.56 * SEGL / np.maximum(HALF[1:], .04))


def yields(bend):
    out, carry = np.empty(NB - 1), 0.0
    for j in range(NB - 1):
        b = bend[j] + carry
        out[j] = CAP[j] * math.tanh(b / CAP[j]) if j < NB - 2 else b
        carry = (b - out[j]) * .9
    return out


def spine(bend, st, ln, base, tilt):
    """Juntas e direcoes da copa dadas as dobras (graus por junta)."""
    bend = yields(bend)
    turn = np.r_[tilt, tilt + np.cumsum(bend)]
    grow = 1 + st * (1 - .6 * TAIL) + 2.2 * ln * TAIL
    ang = SEGA + (turn[:-1] + turn[1:]) / 2
    step = np.stack([np.sin(np.radians(ang)), np.cos(np.radians(ang))], -1) * (SEGL * grow)[:, None]
    return np.vstack([[SPINE[0] + base], SPINE[0] + base + np.cumsum(step, 0)]), RHO + turn, np.r_[grow[0], (grow[:-1] + grow[1:]) / 2, grow[-1]]


PULL = np.array([.090, .020, .010, .012])       # quanto custa mexer raiz, meio, ponta e comprimento: a copa fica de pe, a cauda estica

LO, HI = np.array([-.6, -1.2, -1.5, -.5]), np.array([.6, 1.2, 1.5, .8])


def reach(bend, st, ln, base, tilt, goal, w, warm):
    """Leva a ponta ate o alvo mexendo so nas tres dobras e no comprimento. Parte da solucao do quadro anterior: nunca salta."""
    d = warm.copy()
    unit = np.array([70.0, 110.0, 90.0, .55])
    tip = lambda q: spine(bend + (q[:3] * unit[:3]) @ BASIS, st, max(-.12, ln + q[3] * unit[3]), base, tilt)[0][-1]
    aim = tip(np.zeros(4)) * (1 - w) + goal * w
    for _ in range(10):
        e = aim - tip(d)
        J = np.stack([(tip(d + np.eye(4)[k] * 1e-3) - tip(d)) / 1e-3 for k in range(4)], 1)
        H = J.T @ J + np.diag(PULL)
        step = np.linalg.solve(H, J.T @ e - PULL * d)
        d = np.clip(d + np.clip(step, -.35, .35), LO, HI)
    # fecha o que a regularizacao deixou aberto
    for _ in range(4):
        e = aim - tip(d)
        J = np.stack([(tip(d + np.eye(4)[k] * 1e-3) - tip(d)) / 1e-3 for k in range(4)], 1)
        d = np.clip(d + np.clip(J.T @ np.linalg.solve(J @ J.T + np.eye(2) * 4e-3, e), -.12, .12), LO, HI)
    return bend + (d[:3] * unit[:3]) @ BASIS, max(-.12, ln + d[3] * unit[3]), d


# ------------------------------------------------------------------- resolver um gesto

def euler(roll, yaw, pitch):
    """Mesma ordem do Blender (XYZ): pitch em X, roll em Y, yaw em Z. Mundo: x direita, y para dentro da tela, z para cima."""
    a, b, c = np.radians([pitch, roll, yaw])
    X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Z @ Y @ X


def to_world(body, p, depth=0.0):
    """Ponto do espaco do chapeu -> (x, up, z) com z + para a camera."""
    p = np.atleast_2d(p)
    q = np.c_[p[:, 0] - PIVOT[0], np.full(len(p), -depth), p[:, 1] - PIVOT[1]] @ euler(*body[3:6]).T
    return np.c_[q[:, 0] + PIVOT[0] + body[0], q[:, 2] + PIVOT[1] + body[1], -q[:, 1] + body[2]]


def to_hat(body, w):
    q = np.array([w[0] - PIVOT[0] - body[0], -(w[2] - body[2]), w[1] - PIVOT[1] - body[1]])
    r = euler(*body[3:6]).T @ q
    return np.array([r[0] + PIVOT[0], r[2] + PIVOT[1]])


def solve(spec):
    loop, n30 = spec.get("loop", False), spec["n"]
    N = int(round(n30 * FPS / KEY)) + 1
    t = np.arange(N) * KEY / FPS
    kt, st_ = table(spec["keys"], CH, {"wa": 1.0, "ou": .06, "ar": .19}), table(spec["star"], SCH, {"x": HOME[0], "up": HOME[1]})
    c = {k: curve(v, t) for k, v in kt.items()}
    q = {k: curve(v, t) for k, v in st_.items()}
    if spec.get("hover"):
        a = math.tau * np.arange(N) / (N - 1) * spec["hover"]
        sin = lambda x: np.sin(x) - np.sin(x[0])            # parte da pose exata, para os gestos emendarem
        c["up"], c["x"] = c["up"] + .040 * sin(a), c["x"] + .022 * sin(a / 2 + .7) * (spec["hover"] % 2 == 0)
        c["roll"], c["st"] = c["roll"] + 1.3 * sin(a + 1.9), c["st"] + .018 * sin(a + .9)
        q["up"], q["spin"] = q["up"] + .035 * sin(a - .8), q["spin"] + 3.0 * sin(a - .2)
    fix = (lambda s, g: s) if loop else (lambda s, g: settle(s, g))
    soft = 1.0 if loop else smooth(np.arange(N) / 8)      # o gesto parte da pose exata, sem salto
    # Massa do corpo: tira a quina das chaves sem atrasar o gesto.
    for k, fr in (("x", 9), ("up", 9), ("z", 9), ("roll", 7.5), ("yaw", 7.5), ("pitch", 7.5), ("st", 8), ("m", 10), ("sm", 6.5), ("jaw", 6), ("jx", 6), ("puff", 7), ("sneer", 6)):
        lead = .85 / (math.pi * fr) * FPS          # adianta o alvo o mesmo tanto que a mola atrasa
        tt = np.arange(N) + lead * .9 * soft
        ahead = np.interp(tt % (N - 1) if loop else np.minimum(tt, N - 1), np.arange(N), c[k])
        c[k] = fix(follow(ahead, fr, .78, loop), c[k])
    shake = c["sh"] * np.sin(math.tau * 12.5 * np.arange(N) / FPS)
    c["x"], c["roll"] = c["x"] + shake * .022, c["roll"] + shake * 1.5
    ax, au, ar = accel(c["x"], loop), accel(c["up"], loop), accel(np.radians(c["roll"]), loop)
    rr = np.radians(c["roll"])
    side = ax * np.cos(rr) + au * -np.sin(rr) * .6           # aceleracao de lado, no espaco do chapeu
    lift = au * np.cos(rr) + ax * np.sin(rr)

    # Tentaculo: alvo por junta + onda que corre da raiz para a ponta; a ponta e mais mole que a raiz.
    waves = spec.get("waves", max(1, round(.95 * (N - 1) / FPS)))     # ondas inteiras: comeca e acaba na mesma pose
    ph = math.tau * waves * np.arange(N) / (N - 1)
    want = np.outer(c["lean"], LEAN) + np.outer(c["c1"], BASIS[0]) + np.outer(c["c2"], BASIS[1]) + np.outer(c["c3"], BASIS[2])
    want += (c["wa"][:, None] * 5.2 * np.sin(ph[:, None] - _tj[None] * 4.4 + spec.get("phase", 0.0))) * _tj[None] ** 1.3
    fr = (6.2 - 3.0 * _tj)[None] * (1 + 1.1 * c["stiff"][:, None])
    # Inercia: o chapeu acelera para um lado e o tentaculo fica para tras.
    drag = -(side[:, None] * 17 + np.degrees(ar)[:, None] * .16) * (.25 + .75 * _tj[None]) * (1 - .6 * c["stiff"][:, None]) * spec.get("drag", 1.0)
    drag = np.clip(drag, -5200, 5200)
    lead = (1.1 / (math.pi * fr) * FPS)
    idx = np.arange(N)[:, None] + lead * .75 * (soft if loop else soft[:, None])
    ahead = np.stack([np.interp(idx[:, j] % (N - 1) if loop else np.minimum(idx[:, j], N - 1), np.arange(N), want[:, j]) for j in range(NB - 1)], 1)
    bend = follow(ahead, fr, .42 + .22 * c["stiff"][:, None], loop, drag)
    ln = follow(c["ln"], 6.0, .62, loop)
    if not loop:
        bend, ln = settle(bend, want), settle(ln, c["ln"])

    # Aba: as pontas atrasam quando o corpo sobe, desce ou gira.
    fl = follow(c["fl"], 4.6, .26, loop, np.clip(-lift * 1.5 - np.degrees(ar) * .012, -260, 260))
    fr_ = follow(c["fr"], 4.6, .26, loop, np.clip(-lift * 1.5 + np.degrees(ar) * .012, -260, 260))
    if not loop:
        fl, fr_ = settle(fl, c["fl"]), settle(fr_, c["fr"])
    fl, fr_ = .30 * np.tanh(fl / .30), .30 * np.tanh(fr_ / .30)

    body = np.stack([c[k] for k in ("x", "up", "z", "roll", "yaw", "pitch")], 1)
    out = {"N": N, "loop": loop, "body": body, "cp": np.empty((N, NB, 2)), "ca": np.empty((N, NB)), "cs": np.empty((N, NB, 2)), "lip": np.empty((N, 2, 2)),
           "bp": np.empty((N, NA, 2)), "ba": np.empty((N, NA)), "bs": np.empty((N, NA, 2)), "tip": np.empty((N, 3)), "mouth": np.empty((N, 3)), "tipa": np.empty(N)}

    # Estrela: molas nas pontas; estica no rumo em que voa.
    sp = np.stack([q["x"], q["up"], q["z"]], 1)
    out["star"] = sp
    out["spin"], out["flip"] = q["spin"], q["flip"]

    warm = {"aim": np.zeros(4), "tap": np.zeros(4), "grab": np.zeros(4)}
    out["br"], out["bl"] = np.empty((N, 3)), np.empty((N, 3))
    near = sp.copy()
    laps = 2 if loop else 1
    for lap in range(laps):
        for i in range(N):
            m, sm = c["m"][i], c["sm"][i]
            base, tilt = np.array([0, m * .13]), c["lean"][i] * .12
            b, l = bend[i], ln[i]
            # Aba: bacia lisa no meio (o queixo), cantos presos perto da copa, pontas que curvam.
            X, Y = _bm[:, 0], _bm[:, 1]
            qx = X / 1.16
            r = np.abs(qx)
            wd = 1 - .20 * m - .30 * c["st"][i]
            x = X * wd
            bowl = np.where(r < .80, np.maximum(0, 1 - (r / .80) ** 2.3) ** 1.35, 0)
            y = Y - m * .56 * bowl + sm * .34 * (r ** 2.0 - .16) + np.where(qx > 0, fr_[i], fl[i]) * r ** 2 + m * .10 * r ** 2
            y = y + c["st"][i] * .05
            pt = rot2(np.c_[x + c["jx"][i] * (1 - r ** 2), y - PIVOT[1]], c["jaw"][i]) + [0, PIVOT[1]]
            bt = np.interp(SB, S, np.unwrap(np.radians(tangent(pt))) * 180 / math.pi)
            lam = np.interp(SB, S, np.hypot(*np.gradient(pt, axis=0).T) / np.hypot(*np.gradient(_bm, axis=0).T))
            out["bp"][i], out["ba"][i] = at_param(pt, SB), bt
            out["bs"][i] = np.stack([np.clip(lam, .6, 1.7) ** -.35 * (1 - .10 * m), lam], 1)
            out["bl"][i], out["br"][i] = to_world(body[i], pt[[0, -1]])
            h = min(1, max(0, q["gr"][i]))
            near[i] = sp[i] * (1 - h) + (out["br"][i] + [q["hx"][i], q["hu"][i], .05]) * h
            if c["aim"][i] > .002:
                goal = to_hat(body[i], near[i] + [c["ox"][i], c["ou"][i], 0])     # a ponta toca a borda da estrela (ox, ou), nao o centro
                b, l, warm["aim"] = reach(b, c["st"][i], l, base, tilt, goal, min(1, c["aim"][i]), warm["aim"])
            else:
                warm["aim"] = warm["aim"] * .8
            if c["tap"][i] > .002:
                b, l, warm["tap"] = reach(b, c["st"][i], l, base, tilt, np.array([c["tx"][i], c["tu"][i]]), min(1, c["tap"][i]), warm["tap"])
            else:
                warm["tap"] = warm["tap"] * .8
            if c["grab"][i] > .002:
                goal = to_hat(body[i], np.array([c["wx"][i], c["wu"][i], body[i][2]]))
                b, l, warm["grab"] = reach(b, c["st"][i], l, base, tilt, goal, min(1, c["grab"][i]), warm["grab"])
            else:
                warm["grab"] = warm["grab"] * .8
            if lap < laps - 1:
                continue
            p, a, g = spine(b, c["st"][i], l, base, tilt)
            wide = (1 + c["st"][i]) ** -.62 * np.interp(TB, [0, .35, 1], [1, 1, 1]) * (1 + 2.2 * max(l, 0) * np.r_[0, TAIL]) ** -.40
            wide = wide * (1 + c["puff"][i] * np.exp(-((TB - .26) / .20) ** 2))
            wide[0] *= 1 - .10 * m
            if c["ga"][i] > .001:
                wide = wide * (1 + c["ga"][i] * np.exp(-((TB - c["gulp"][i]) / .10) ** 2))
            # Por dentro da curva o tubo nao pode dobrar sobre si mesmo.
            turn = np.abs(np.gradient(np.radians(a))) / np.maximum(np.r_[SEGL[0], (SEGL[1:] + SEGL[:-1]) / 2, SEGL[-1]] * g, 1e-3)
            rest = np.abs(np.gradient(np.radians(RHO))) / np.r_[SEGL[0], (SEGL[1:] + SEGL[:-1]) / 2, SEGL[-1]]
            tight = turn * HALF * wide
            wide = wide * np.minimum(1, np.maximum(1.0, rest * HALF) / np.maximum(tight, 1e-6)) ** .85
            out["cp"][i], out["ca"][i], out["cs"][i] = p, a, np.stack([wide, g], 1)
            arch = m * c["ar"][i]
            out["lip"][i] = [[0, arch + c["sneer"][i] * -.07], [0, arch + c["sneer"][i] * .07]]
            out["tipa"][i] = a[-1] + c["roll"][i]
            out["tip"][i] = to_world(body[i], p[-1])[0]

            out["mouth"][i] = to_world(body[i], [[c["jx"][i] * .5, -.52 - m * .16]])[0]

    # A estrela pode se agarrar a ponta do tentaculo ("hold") ou a ponta da aba ("gr" direita, "gl" esquerda), a (hx, hu) dela.
    for ch, to in (("hold", "tip"), ("gr", "br"), ("gl", "bl")):
        if q[ch].any():
            h = np.clip(q[ch], 0, 1)[:, None]
            sp = sp * (1 - h) + (out[to] + np.stack([q["hx"], q["hu"], np.full(N, .05)], 1)) * h
            out["star"] = sp
    vel = np.gradient(sp[:, :2], axis=0) * FPS
    fast = np.hypot(*vel.T)
    far = np.stack([accel(sp[:, 0], loop), accel(sp[:, 1], loop)], 1)
    lag = follow(np.zeros((N, 2)), 5.0, .24, loop, np.clip(-far * .55, -75, 75))
    lag = lag if loop else settle(lag, 0 * lag)
    lag = .055 * np.tanh(lag / .055)
    tw = follow(np.zeros(N), 5.0, .3, loop, np.clip(-accel(q["spin"], loop) * .5, -9000, 9000))
    tw = 9 * np.tanh((tw if loop else settle(tw, 0 * tw)) / 9)
    limbs = np.empty((N, 4, 2))
    for i in range(N):
        way = vel[i] / max(fast[i], 1e-6)
        k = .22 * math.tanh(max(0, fast[i] - 1.6) / 9)
        for b in range(4):
            v = LIMB[b] * (1 + q["pop"][i]) * (1 + (q["sq"][i] if b % 2 == 0 else -q["sq"][i] * .6))
            sw = [0, -q["arm"][i] - q["hi"][i], q["leg"][i], q["arm"][i]][b]
            w = rot2(rot2(v, sw * .75 + tw[i]), q["spin"][i])            # no mundo
            w = w + way * (w @ way) * k - (w - way * (w @ way)) * k * .35 + lag[i]
            w = rot2(w, -q["spin"][i])
            # A silhueta de quatro pontas nunca se perde: cada ponta gira ate 13 graus e estica ate um terco.
            ln_ = np.hypot(*w)
            base_a = math.atan2(LIMB[b][0], LIMB[b][1])
            da = (math.atan2(w[0], w[1]) - base_a + math.pi) % math.tau - math.pi
            da = math.radians(13) * math.tanh(da / math.radians(13))
            ln_ = STAR_R * (1 + q["pop"][i]) * float(np.clip(ln_ / (STAR_R * (1 + q["pop"][i])), .74, 1.34))
            limbs[i, b] = np.array([math.sin(base_a + da), math.cos(base_a + da)]) * ln_ - LIMB[b]
    out["limbs"] = limbs
    out["pop"] = q["pop"]
    out["card"] = None
    if "card" in spec:
        out["release"] = int(round(spec["release"] * FPS / KEY))
        rows = []
        for i in range(out["release"] + 1):
            v = spec["card"](i * KEY / FPS, {k: out[k][i] for k in ("tip", "mouth", "star", "tipa", "body")})
            rows.append(None if v is None else np.array(v, float))
        out["card"], out["land"] = rows, spec["land"]
    out["m"] = c["m"]
    return out


# ------------------------------------------------------------------- pele

_grid_t, _grid_v = np.meshgrid(np.linspace(0, 1, 241), np.linspace(0, 1, 61), indexing="ij")


def _at_grid(t, v):
    f = lambda a: np.stack([np.interp(t, T, a[:, j]) for j in range(a.shape[1])], -1)
    row = np.stack([f(CROWN[:, :, k]) for k in (0, 1)], -1)                 # (..., NV, 2)
    j = np.clip(v * (NV - 1), 0, NV - 1 - 1e-9)
    a = np.floor(j).astype(int)
    u = (j - a)[..., None]
    return np.take_along_axis(row, a[..., None, None].repeat(2, -1), -2)[..., 0, :] * (1 - u) + np.take_along_axis(row, (a + 1)[..., None, None].repeat(2, -1), -2)[..., 0, :] * u


_crown_dense = _at_grid(_grid_t.ravel(), _grid_v.ravel())
_crown_tree = cKDTree(_crown_dense)
_sg, _wg = np.meshgrid(np.linspace(0, 1, 401), np.linspace(0, 1, 21), indexing="ij")
_brim_dense = at_param(_top, _sg.ravel()) * (1 - _wg.ravel()[:, None]) + at_param(_bot, _sg.ravel()) * _wg.ravel()[:, None]
_brim_tree = cKDTree(_brim_dense)


class Skin:
    """Prende pontos do desenho parado aos ossos. part: 0 copa, 1 aba, 2 estrela."""

    def __init__(self, part, pts, tv=None):
        self.part, self.p = part, np.asarray(pts, float)
        if part == 0:
            if tv is None:
                d, i = _crown_tree.query(self.p, k=4)
                w = 1 / (d + 1e-5)
                w /= w.sum(1, keepdims=True)
                tv = ((_grid_t.ravel()[i] * w).sum(1), (_grid_v.ravel()[i] * w).sum(1))
            self.t = tv[0]
            lw = lip_weight(*tv)
            self.w = np.c_[bspline(tv[0], NB) * (1 - lw.sum(-1, keepdims=True)), lw]     # 12 ossos da copa + 2 do labio
        elif part == 1:
            if tv is None:
                d, i = _brim_tree.query(self.p, k=4)
                w = 1 / (d + 1e-5)
                tv = (((_sg.ravel()[i] * w).sum(1)) / w.sum(1),)
            self.t = tv[0]
            self.w = bspline(tv[0], NA)
        else:
            d = self.p - HOME
            tip = np.clip(d @ LIMB.T / STAR_R ** 2, 0, 1)                  # 1 na ponta do membro
            self.w = smooth(tip)
            self.t = np.zeros(len(self.p))

    def pose(self, s, i):
        """Posicao no mundo (x, up, z) no quadro i."""
        if self.part == 2:
            q = self.p - HOME
            q = q * (1 + .55 * s["pop"][i]) + self.w @ s["limbs"][i]
            q = rot2(q, s["spin"][i])
            f = math.radians(s["flip"][i])
            return np.c_[q[:, 0] * math.cos(f), q[:, 1], q[:, 0] * -math.sin(f) + .06] + s["star"][i]
        rest_p, rest_a = (SPINE, RHO) if self.part == 0 else (BC, BRHO)
        pos, ang, sc = (s["cp"][i], s["ca"][i], s["cs"][i]) if self.part == 0 else (s["bp"][i], s["ba"][i], s["bs"][i])
        if self.part == 0:                      # o labio anda com a base da copa, mais o deslocamento dele
            rest_p, rest_a = np.r_[rest_p, rest_p[[0, 0]]], np.r_[rest_a, rest_a[[0, 0]]]
            pos, ang, sc = np.r_[pos, pos[[0, 0]] + s["lip"][i]], np.r_[ang, ang[[0, 0]]], np.r_[sc, sc[[0, 0]]]
        d = self.p[:, None] - rest_p[None]
        loc = rot2(d, -rest_a[None])                                       # x = travessa, y = ao longo
        loc = loc * sc[None]
        q = ((rot2(loc, ang[None]) + pos[None]) * self.w[..., None]).sum(1)
        return to_world(s["body"][i], q, 0 if self.part == 0 else .03)


def blend(a, i, b, j, w):
    """Mistura duas poses como o AnimationPlayer do jogo. w = 0 so a; w = 1 so b."""
    o = {}
    for k in ("body", "cp", "ca", "cs", "lip", "bp", "ba", "bs", "star", "limbs", "pop"):
        o[k] = (a[k][i] * (1 - w) + b[k][j] * w)[None]
    for k in ("spin", "flip"):
        d = (b[k][j] - a[k][i] + 180) % 360 - 180
        o[k] = np.array([a[k][i] + d * w])
    return o
