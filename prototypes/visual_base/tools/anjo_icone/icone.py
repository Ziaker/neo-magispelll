"""Icone do Anjo: aureola, 3 tracos e duas asas pequenas. Sao 3 figuras, o maximo que o GDD permite.
A aureola e os tracos seguem as medidas do icone original (angel-halo.png, 293x223).

  python icone.py saida.jpg     as opcoes ao lado da Besta e do Chapeu"""
import math

import numpy as np

from giz import Piece, ellipse, path, rot

K = 1 / 140.5                                   # pixels do original para raio 1 de aureola
O = np.array([145.6, 167.0])

# asa direita: uma silhueta so, tres pontas; raiz embaixo, do lado de dentro
ASA = path("M.02 .27 C-.05 .10 -.02 -.07 .11 -.18 C.25 -.30 .46 -.31 .66 -.50 C.71 -.31 .62 -.16 .43 -.09 "
           "C.51 -.07 .59 -.04 .66 .01 C.57 .12 .45 .17 .30 .16 C.37 .19 .43 .22 .49 .27 C.35 .37 .16 .37 .02 .27", 12)


def capsula(w, h, n=9):
    a = np.linspace(math.pi, math.tau, n)
    r = w / 2
    top = np.c_[np.cos(a) * r, np.sin(a) * r - (h / 2 - r)]
    return np.vstack([top, -top])


def aureola(R, y, aro=1.0, traco=1.0, seed=1, margin=.05):
    """R = meia largura. Aro cheio, vao e os tres tracos, nas proporcoes do original. aro e traco afinam o aro e tracos em relacao ao original (1 = igual); as pontas do aro ficam com a espessura da borda de baixo."""
    put = lambda q: (np.asarray(q, float) - O) * K * R + (0, y)
    vao = ellipse(140.5 - 25.5 * aro, 49.3 - 22.1 * aro, 145.6 + .5 * aro, 167.0 - 3.4 * aro, 60)
    out = [Piece(put(ellipse(140.5, 49.3, 145.6, 167.0, 72)), seed=seed, solid=True, soft=.6, width=.6, margin=margin),
           Piece(put(vao), seed=seed + 1, hatch=False, soft=.5, width=.6)]
    # o tremor engorda um pouco os inclinados; larg devolve os tres a mesma espessura
    for i, (cx, cy, h, g, larg) in enumerate([(48.3, 76.3, 48.8, -45, .87), (145.4, 36.5, 61.0, 0, 1), (242.3, 75.8, 48.8, 45, .92)]):
        out.append(Piece(put(rot(capsula(21.1 * traco * larg, h), g) + [cx, cy]), seed=seed + 5 + i, solid=True, width=.45, soft=.5))
    return out


def anjo(R, y, size, at, ang=0.0, aro=1.0, traco=1.0):
    """R e y: meia largura e altura da aureola; size, at e ang: tamanho, lugar e giro da asa direita.
    A esquerda e o espelho dela, com o mesmo riscado e outro tremor no contorno."""
    def make():
        p = rot(ASA * size, ang) + at
        asa = dict(width=.85, soft=.6, dense=.9)
        return [Piece(p, lambda q, t: q * [-1, 1], seed=20, **asa), Piece(p, seed=21, **asa)] + aureola(R, y, aro, traco)
    return make


R, FINO = .57, dict(aro=.52, traco=.62)          # meia largura da aureola; aro e tracos mais finos que os do original
# APROVADO pelo criador em 24/12/2026: "Dos lados". As outras duas foram descartadas e ficam so para refazer a folha.
FINAIS = [("Embaixo", anjo(R, -.15, .84, (.13, .51), **FINO)),
          ("Abertas", anjo(R, -.13, .86, (.39, .47), -8, **FINO)),
          ("Dos lados", anjo(R, .22, .84, (R + .17, .14), -4, **FINO))]

if __name__ == "__main__":
    import sys

    import cv2

    from giz import BLUE, GOLD, RED, Canvas, beast, hat
    cels = []
    for d, cor in [(beast, RED), (hat, BLUE)] + [((lambda t, ps=mk(): ps), GOLD) for _, mk in FINAIS]:
        c = Canvas(480, 480, 165, ink=cor)
        c.icon(d, 0, 0)
        cels.append(c.out())
    cv2.imwrite(sys.argv[1], np.hstack(cels))
