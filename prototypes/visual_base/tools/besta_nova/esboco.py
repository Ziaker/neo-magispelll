"""Silhuetas paradas da Besta nova, ao lado do Mago e do Anjo.  python esboco.py saida.png"""
import os
import sys

import cv2
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "anjo_icone"))
import icone  # noqa: E402
from giz import BLUE, GOLD, RED, Canvas, Piece, beast, ellipse, flip, hat, path, rot  # noqa: E402

par = lambda d: np.vstack([path(d), flip(path(d))[1:-1]])            # metade direita, do topo ao pe, e o espelho
mancha = lambda p, s=1, **k: Piece(p, seed=s, **k)
furo = lambda p, s: Piece(p, seed=s, hatch=False, soft=.6, width=.85)


def folha(l, a, g, x, y):
    t = np.linspace(0, 1, 20)
    p = np.vstack([np.c_[(t - .5) * l, -np.sin(np.pi * t) * a * .42], np.c_[(t[::-1][1:-1] - .5) * l, np.sin(np.pi * t[::-1][1:-1]) * a * .58]])
    return rot(p, g) + [x, y]


def caveira():
    c = par("M0 -.60 Q.20 -.64 .32 -.56 C.62 -.48 .86 -.66 .90 -1.12 C1.22 -.66 1.04 -.18 .57 -.16 C.62 -.02 .62 .08 .52 .16 C.40 .22 .35 .30 .35 .46 L.27 .78 L.15 .50 Q.08 .54 0 .54")
    q = par("M0 .82 Q.22 .80 .42 .50 C.50 .84 .30 1.14 0 1.14")
    return [mancha(q, 5), mancha(c, 1), furo(folha(.36, .40, -28, .27, -.10), 3), furo(flip(folha(.36, .40, -28, .27, -.10)), 4)]


def bocolho():
    def mand(n, desl):
        t = np.linspace(0, np.pi, 60)
        fora = np.c_[-np.cos(t) * 1.12, -np.sin(t) ** .8 * .92]
        e = lambda x: -np.sqrt(np.clip(1 - (x / 1.12) ** 2, 0, 1)) * .66 + .02
        xs = np.linspace(.92, -.92, 2 * n + 1)
        dentro = [(x, e(x) + (.27 * (1 - .35 * abs(x)) if i % 2 else 0)) for i, x in enumerate(xs)]
        return np.vstack([fora, dentro])
    olho = ellipse(.31, .31, 0, 0, 40)
    return [mancha(mand(4, 0) + [0, -.10], 1), mancha(mand(5, 0) * [1, -1] + [0, .10], 2), mancha(olho, 3), furo(folha(.50, .22, 90, 0, 0) * [1, 1], 4)]


def pegada():
    alm = par("M0 -.16 C.16 -.18 .26 -.02 .38 .08 C.62 .24 .74 .48 .60 .70 C.46 .90 .24 .80 0 .80") * [1.08, 1.05] + [0, .12]
    dedo = path("M0 -.46 C.05 -.26 .19 -.14 .17 .06 C.15 .26 -.15 .26 -.17 .06 C-.19 -.14 -.05 -.26 0 -.46")
    ds = [rot(dedo * 1.12, g) + p for g, p in ((-30, (-.82, -.02)), (-9, (-.33, -.50)), (9, (.33, -.50)), (30, (.82, -.02)))]
    boca = np.vstack([path("M-.42 .52 Q0 .66 .42 .52 L.30 .76 L.20 .63 Q0 .70 -.20 .63 L-.30 .76")]) + [0, .06]
    return [mancha(d, 2 + i) for i, d in enumerate(ds)] + [mancha(alm, 1), furo(boca, 9)]


def perfil():
    c = path("M.44 -1.10 C.36 -.86 .22 -.70 .10 -.62 C-.10 -.56 -.24 -.44 -.36 -.30 C-.56 -.22 -.78 -.20 -.98 -.14 C-1.10 -.08 -1.08 .08 -.96 .12 L-.86 .14 L-.76 .42 L-.62 .15 C-.40 .12 -.12 .14 .10 .26 L.22 .52 L.38 .42 L.50 .82 L.66 .52 L.92 .66 L.84 .30 L1.10 .22 L.90 -.06 L1.04 -.26 L.80 -.40 C.80 -.70 .66 -.94 .44 -1.10")
    q = path("M-.70 .56 L-.52 .34 L-.42 .48 C-.26 .44 -.10 .42 .02 .40 L.16 .66 C-.06 .80 -.44 .82 -.66 .74 Q-.76 .66 -.70 .56")
    return [mancha(q, 5), mancha(c, 1), furo(folha(.36, .30, 20, -.02, -.20), 3)]


def lobo():
    c = par("M0 -.44 L.20 -.54 C.30 -.80 .46 -1.00 .66 -1.12 C.80 -.88 .80 -.60 .72 -.34 L1.04 .02 L.78 .06 L.86 .38 L.58 .32 L.46 .50 L.36 .44 L.27 .74 L.16 .50 Q.08 .56 0 .56")
    q = par("M0 .84 Q.18 .82 .36 .60 C.40 .88 .24 1.08 0 1.08")
    o = folha(.40, .34, -32, .32, -.06)
    return [mancha(q, 5), mancha(c, 1), furo(o, 3), furo(flip(o), 4)]


ESB = [("Caveira", caveira), ("Olho na boca", bocolho), ("Pegada", pegada), ("Lobo de lado", perfil), ("Lobo de frente", lobo)]
if __name__ == "__main__":
    anjo = icone.FINAIS[2][1]()
    fila = [(beast, RED), (hat, BLUE), (lambda t: anjo, GOLD)] + [((lambda t, p=f(): p), RED) for _, f in ESB]
    c = []
    for d, cor in fila:
        g, p = Canvas(440, 400, 150, ink=cor), Canvas(440, 150, 57, ink=cor)
        g.icon(d, 0, 0), p.icon(d, 0, 0)
        c.append(np.vstack([g.out(), p.out()]))
    cv2.imwrite(sys.argv[1], np.vstack([np.hstack(c[:4]), np.hstack(c[4:])]))
