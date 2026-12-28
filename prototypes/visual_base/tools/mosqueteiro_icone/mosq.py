"""Mosqueteiro em giz: tres desenhos, cada um com no maximo 3 figuras. Usa o giz.py do icone do Anjo."""
import math, sys
import numpy as np
sys.path.insert(0, (__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/anjo_icone")
from giz import Piece, Canvas, ellipse, path, rot, bgr, VOID
INK = bgr("#C3C9D1")


def key(t, *ks):
    """Quadros-chave com chegada e saida suaves."""
    if t <= ks[0][0]:
        return ks[0][1]
    for (a, x), (b, y) in zip(ks, ks[1:]):
        if t <= b:
            u = (t - a) / (b - a)
            return x + (y - x) * u * u * (3 - 2 * u)
    return ks[-1][1]


def kick(t, at, tau, rise=.045):
    """Tranco: sobe em poucos quadros e volta sem repique."""
    s = t - at
    if s <= 0:
        return 0.0
    if s < rise:
        u = s / rise
        return u * u * (3 - 2 * u)
    s = (s - rise) / tau
    return (1 + s) * math.exp(-s)


def put(p, ang, at, d, k=1.0):
    return rot((np.asarray(p) - at) * k + at, ang, at) + d


def dedo(cx, y0, y1, w, tomba=0.0):
    a = np.linspace(math.pi, math.tau, 9)
    r = w / 2
    top = np.c_[cx + tomba + np.cos(a) * r, y0 + r + np.sin(a) * r]
    b = np.linspace(0, math.pi, 7)
    return np.vstack([top, np.c_[cx + np.cos(b) * r, y1 - r + np.sin(b) * r]])


# copa baixa de topo reto e aba larga, com um lado dobrado para cima
COPA = path("M-.43 .04 C-.44 -.16 -.42 -.34 -.36 -.47 C-.18 -.55 .22 -.55 .40 -.47 C.44 -.34 .45 -.16 .45 .04 C.20 .13 -.20 .13 -.43 .04")
ABA = path("M-.98 -.62 C-.86 -.52 -.74 -.10 -.36 .10 C.10 .24 .62 .16 1.22 .30 C1.06 .48 .50 .50 .02 .45 C-.62 .38 -1.14 .10 -.98 -.62")
# pluma que sobe da fita e cai para tras, com a ponta enrolada
PLUMA = path("M.36 .06 C.40 -.36 .66 -.80 1.08 -.88 C1.44 -.93 1.70 -.68 1.66 -.34 C1.64 -.16 1.48 -.08 1.38 -.18 C1.48 -.22 1.50 -.34 1.42 -.40 "
             "C1.38 -.33 1.32 -.29 1.24 -.28 C1.25 -.34 1.24 -.39 1.20 -.43 C1.14 -.33 1.06 -.26 .95 -.23 C.96 -.29 .95 -.34 .91 -.38 C.82 -.18 .62 .02 .36 .06")
NERVO = path("M.44 -.06 C.56 -.36 .80 -.62 1.10 -.66 C1.32 -.68 1.50 -.58 1.55 -.38")
CANO = path("M-1.62 -.08 L-1.62 .03 L-1.30 .035 L-1.27 .10 L.02 .13 C.24 .14 .36 .20 .50 .28 L1.08 .54 C1.16 .44 1.18 .28 1.12 .13 C.80 .10 .56 .02 .40 -.05 C.30 -.09 .20 -.085 .08 -.08 L-1.62 -.08")
CAO = path("M.02 -.08 C-.02 -.22 .06 -.33 .22 -.36 L.27 -.29 C.17 -.26 .15 -.18 .19 -.08 L.02 -.08")
GATILHO = path("M-.10 .13 C-.10 .32 .16 .33 .20 .16")
PUNHO = path("M.10 .16 C.06 .34 .12 .50 .22 .60 L.62 .60 C.72 .48 .74 .34 .68 .22 L.10 .16")
CANHAO = path("M.16 .58 L.68 .58 C.72 .76 .80 .90 .92 1.04 C.62 1.17 .24 1.17 -.08 1.04 C.04 .90 .12 .76 .16 .58")
BIGODE = path("M0 .02 C.10 -.12 .32 -.14 .50 .00 C.68 .13 .88 .10 .93 -.06 C.96 -.17 .86 -.24 .78 -.17 C.82 -.36 1.10 -.30 1.10 -.06 C1.10 .22 .82 .37 .54 .33 C.28 .30 .08 .22 0 .02")
OLHO = path("M-.34 -.10 C-.16 -.17 .14 -.10 .32 .06 C.18 .21 -.16 .24 -.34 -.10")
FINO = dict(soft=.6, width=.8)


def chapeu(f, seed=1, copa=COPA, aba=ABA):
    """f(p, t): leva o chapeu inteiro; a aba vem na frente da copa."""
    return [Piece(copa, f, seed=seed, margin=.03), Piece(aba, f, seed=seed + 1, margin=.03)]


def clarao(boca, ang, t, at, r=.13):
    """Tres riscos curtos na boca do cano, por 0,12 s."""
    def op(cv, _, boil):
        u = (t - at) / .12
        if 0 <= u < 1:
            for d in (-32, 0, 32):
                a = math.radians(ang + d)
                v = np.array([math.cos(a), math.sin(a)])
                p = [boca + v * (r + .30 * u), boca + v * (r + .16 + .34 * min(1, u * 1.6))]
                cv.poly(np.array(p), .06 * (1 - u * .6))
    return op


# --------------------------------------------------------------- 1: mosquete, chapeu e mao
class Mosquete:
    nome, fit, tiro = "Mosquete, chapéu e mão", (.80, .10, -.02), 2.25

    def pose(self, t):
        b, c = math.sin(t * math.tau / 5), math.sin(t * math.tau / 5 - .7)
        mira = key(t, (1.0, 0), (1.55, 1), (2.75, 1), (3.55, 0))
        k = kick(t, self.tiro, .11)
        return dict(chapeu=(-5 + 9 * mira - 9 * kick(t, self.tiro + .05, .13), (-.10, -.79 + .025 * c + .03 * mira - .16 * kick(t, self.tiro + .05, .13))),
                    arma=(14 * (1 - mira) + 1.5 * b + 13 * k, (.02 + .02 * b + .17 * k, .30 + .035 * b - .05 * mira - .03 * k)))

    def __init__(self):
        g = (.40, .20)
        arma = lambda p, t: put(p, self.pose(t)["arma"][0], g, self.pose(t)["arma"][1])
        chap = lambda p, t: put(p, self.pose(t)["chapeu"][0], (0, .2), self.pose(t)["chapeu"][1])
        self.g, self.arma = g, arma
        dedos = [Piece(rot(dedo(x, y, .46, .155), 6, (x, .4)), arma, seed=31 + i, hatch=False, margin=.012, **FINO)
                 for i, (x, y) in enumerate([(.62, .10), (.475, .02), (.33, -.03)])]
        indic = Piece(rot(dedo(.17, .10, .46, .15), -38, (.24, .42)), arma, seed=35, hatch=False, margin=.012, **FINO)
        polegar = Piece(rot(dedo(.40, -.26, .10, .16), 38, (.42, 0)), arma, seed=36, hatch=False, **FINO)
        self.ps = chapeu(chap, 1) + [Piece(CANHAO, arma, seed=20, margin=.02), Piece(PUNHO, arma, seed=21, hatch=False, **FINO), polegar,
                                     Piece(CAO, arma, seed=11, hatch=False, soft=.5, width=.7), Piece(CANO, arma, seed=10, soft=.6, width=.8, margin=.02)]
        self.fim = [indic] + dedos

    def __call__(self, t):
        guarda = lambda cv, _, boil: cv.stroke(self.arma(GATILHO, t), .045, closed=False)
        ang, _ = self.pose(t)["arma"]
        return self.ps + [guarda] + self.fim + [clarao(self.arma(np.array([(-1.62, -.025)]), t)[0], 180 + ang, t, self.tiro)]


# --------------------------------------------------------------- 2: chapeu, pluma e bigode
class Bigode:
    nome, fit, tiro = "Pluma e bigode", (.86, -.16, .06), None

    def pose(self, t):
        b, c = math.sin(t * math.tau / 5), math.sin(t * math.tau / 5 - .9)
        tira = key(t, (1.1, 0), (1.55, 1), (2.15, 1), (2.75, 0))
        torce = key(t, (2.7, 0), (2.95, 1), (3.15, .25), (3.40, 1), (3.9, 0))
        return dict(chapeu=(-6 + 1.5 * b + 24 * tira, (-.02 + .10 * tira, -.22 + .03 * b - .34 * tira)),
                    pluma=(7 * c - 26 * (key(t, (1.18, 0), (1.70, 1), (2.25, 1), (2.95, 0)) - tira), (0, 0)),
                    bigode=(3 * c + 5 * tira, (0, .57 + .03 * c + .01 * tira + .15 * torce)), torce=(torce, (0, 0)))

    def __init__(self):
        chap = lambda p, t: put(p, self.pose(t)["chapeu"][0], (0, .2), self.pose(t)["chapeu"][1])

        def pluma(p, t):
            p = np.asarray(p)
            d = np.hypot(*(p - (.40, 0)).T) / 1.35
            a = np.radians(self.pose(t)["pluma"][0]) * d
            q = p - (.40, 0)
            return chap(np.c_[q[:, 0] * np.cos(a) - q[:, 1] * np.sin(a), q[:, 0] * np.sin(a) + q[:, 1] * np.cos(a)] + (.40, 0), t)

        def lado(s):
            def f(p, t):
                v = self.pose(t)
                p = np.asarray(p)
                a = -np.radians(16) * v["torce"][0] * np.clip(p[:, 0], 0, 1.1) ** 1.5
                q = np.c_[p[:, 0] * np.cos(a) - p[:, 1] * np.sin(a), p[:, 0] * np.sin(a) + p[:, 1] * np.cos(a)]
                return put((q + (.035, 0)) * (s, 1), v["bigode"][0], (0, 0), v["bigode"][1])
            return f
        c = chapeu(chap, 1)
        self.ps = [c[0], Piece(PLUMA, pluma, seed=14, soft=.6, width=.85, margin=.03, veins=[NERVO], hatch=True, dense=1.25), c[1],
                   Piece(BIGODE, lado(-1), seed=22, soft=.7, width=.9), Piece(BIGODE, lado(1), seed=23, soft=.7, width=.9)]

    def __call__(self, t):
        return self.ps


# --------------------------------------------------------------- 3: chapeu, olhos e cano apontado para voce
class Mira:
    nome, fit, tiro = "Na mira", (.82, 0, -.16), 2.45

    def pose(self, t):
        b, c = math.sin(t * math.tau / 5), math.sin(t * math.tau / 5 - .8)
        mira = key(t, (.9, 0), (1.45, 1), (3.0, 1), (3.6, 0))
        k = kick(t, self.tiro, .12)
        h = kick(t, self.tiro + .05, .14)
        return dict(chapeu=(3 + 1.2 * c - 6 * mira + 6 * h, (0, -.50 + .025 * c + .06 * mira - .15 * h)),
                    olhos=(0, (.02 * b, .02 * c - .04 * h)), fecha=(mira, (0, 0)),
                    cano=(0, (.12 - .10 * mira + .02 * b, 1.02 + .14 * (1 - mira) + .02 * b - .20 * k)), boca=(0, (1 + .16 * k, 0)))

    def __init__(self):
        chap = lambda p, t: put(p, self.pose(t)["chapeu"][0], (0, .2), self.pose(t)["chapeu"][1])

        def olho(s, at):
            def f(p, t):
                v = self.pose(t)
                a = v["fecha"][0] if s < 0 else .12 * v["fecha"][0]
                p = np.asarray(p)
                return np.c_[p[:, 0] * -s, p[:, 1] * (1 - .93 * a) + (a * (.10 - .9 * p[:, 0] ** 2) if s < 0 else 0)] + at + v["olhos"][1]
            return f

        def cano(p, t):
            """p = (de lado, ao longo): 0 perto do olho, 1 na boca."""
            v = self.pose(t)
            p = np.asarray(p)
            a, b = np.array([.44, .43 + .12 * (1 - v["fecha"][0])]) + v["olhos"][1], np.array(v["cano"][1])
            d = (b - a) / np.hypot(*(b - a))
            u = p[:, 1:2]
            return a + (b - a) * u + np.array([-d[1], d[0]]) * p[:, :1] * (.09 + .19 * u) * (1 + (v["boca"][1][0] - 1) * u)
        disco = lambda p, t: np.asarray(p) * self.pose(t)["boca"][1][0] + self.pose(t)["cano"][1]
        tubo = np.array([(-1, u) for u in np.linspace(0, 1, 12)] + [(1, u) for u in np.linspace(1, 0, 12)], float)
        self.ps = chapeu(lambda p, t: chap(np.asarray(p) * (-1, 1), t), 1) + [Piece(OLHO, olho(-1, (-.45, .20)), seed=8, soft=.6, width=.9), Piece(OLHO, olho(1, (.45, .20)), seed=9, soft=.6, width=.9),
                                     Piece(tubo * (.2, .8), lambda p, t: cano(np.asarray(p) / (.2, .8), t), seed=12, soft=0.4, width=.9, margin=.035),
                                     Piece(ellipse(.37, .37), disco, seed=13, soft=.7, margin=.02), Piece(ellipse(.22, .22), disco, seed=15, hatch=False, soft=.5, width=.9)]

    def __call__(self, t):
        def anel(cv, _, boil):
            u = (t - self.tiro) / .14
            if 0 <= u < 1:
                o = np.array(self.pose(t)["cano"][1])
                for i in range(8):
                    a = i * math.tau / 8 + .2
                    v = np.array([math.cos(a), math.sin(a)])
                    if v[1] < -.35:
                        continue            # nada por cima dos olhos
                    cv.poly(np.array([o + v * (.47 + .18 * u), o + v * (.59 + .26 * min(1, u * 1.6))]), .06 * (1 - u * .6))
        return self.ps + [anel]


OPCOES = [Mosquete, Bigode, Mira]
if __name__ == "__main__":
    import cv2
    ts = [float(x) for x in sys.argv[2:]] or [0.0]
    linhas = []
    for O in OPCOES:
        d, fila = O(), []
        for t in ts:
            c = Canvas(560, 480, 185, ink=INK)
            c.icon(d, t, int(t * 7) % 3)
            fila.append(c.out())
        linhas.append(np.hstack(fila))
    cv2.imwrite(sys.argv[1], np.vstack(linhas))
