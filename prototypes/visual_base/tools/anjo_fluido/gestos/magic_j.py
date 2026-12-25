"""J, Bencao Divina: a aureola vira um poco. A asa direita arregaca, mergulha ate o cotovelo, remexe para os dois lados, acha e
puxa com esforco um As; ergue a carta bem alto, os tracos viram raios de gloria em volta dela, e depois a guarda numa mesura."""
import numpy as np

import corpo as C
from corpo import E0, REST

_PONTA = C.PONTA[None]
_L = float(np.hypot(*(C.PONTA - C.RAIZ)))


def mao(x, up, wf, ws=0, **mais):
    """Asa direita com a ponta em (x, up). wf 35 = apontada para cima, 125 para a esquerda, 215 para baixo."""
    p = C.pose_wing([0, 0, 0, wf, mais.get("rk", 0), mais.get("rb", 0), 0, 0, 1 + ws, 0], 1, _PONTA, C.wing_weights(_PONTA))[0]
    return dict(rx=x - p[0] - C.RAIZ[0], rup=up - p[1] - C.RAIZ[1], rf=wf, rs=ws, **mais)


POCO = dict(ho=44, hs=.28, hup=-.42, hq=0, hb=0)          # a frente do aro fica em up -1.13, o fundo em -.15
SOBE, FORA, SOME, SUMIU = 37.4, 41.0, 55.5, 60.5


def _carta(t, p):
    """Presa na ponta da asa direita, no eixo dela."""
    if t < 34 or t > SUMIU:
        return None
    a = p["angr"]
    d = np.array([np.sin(np.radians(a)), np.cos(np.radians(a))])
    c = p["tipr"][:2] + d * .30
    return (c[0], c[1], p["tipr"][2] - .06, a, 1 - float(C.smooth((t - SOME) / (SUMIU - SOME))), 1 if t < FORA else 0)


CLIP = {
    "n": 66, "card": _carta,
    "keys": [
        (0, dict(REST)),
        # pisca e toma folego
        (3, dict(ho=5, hup=-.04, st=-.05, up=-.03, wf=-8)),
        # vira poco; asas e tracos se afastam
        (8, dict(**POCO, st=.03, up=0, wf=0, lx=.30, lup=-.16, lf=-10, sg=.05)),
        # a asa direita arregaca: sobe por fora, abre as penas, passa por cima
        (4, mao(1.26, .32, 0, 0, rn=0)), (8, mao(1.35, 1.0, 30, .15, rn=16)), (11, mao(.72, 1.75, 85, .3, rn=18)), (13.4, mao(.25, .95, 170, .35, rn=4, rz=.1)),
        # mergulha
        (14.4, dict(rp=0)), (14.8, dict(rp=1)),
        (16.4, mao(.10, -1.30, 195, .35, rn=-4), "i"),
        # remexe para um lado e para o outro
        (20.5, mao(-.42, -1.20, 208, .35)), (24.5, mao(.40, -1.22, 178, .35)), (28.5, mao(-.36, -1.36, 206, .35)), (31, mao(.05, -1.40, 192, .35)),
        # puxa
        (SOBE - 2.4, mao(.05, -1.42, 192, .35)), (SOBE, mao(.04, -1.36, 194, .35)),
        (FORA, mao(.0, .55, 200, .35)),
        (44, mao(-.25, .80, 110, .30)),
        (47, mao(.12, .62, 60, .25)), (54, mao(.12, .62, 60, .25)),
        (60, mao(1.2, -.3, -20, .1)), 
        (66, dict(REST)),
    ],
}
