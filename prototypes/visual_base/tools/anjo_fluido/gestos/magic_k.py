"""K, Reforco Angelical: halterofilista. Os tres tracos pulam, deitam no ar e caem empilhados na aureola, a, b, c; ela afunda,
treme com o peso, ergue tudo e faz muque, vaidosa. Depois lanca os tres com um tranco e eles voltam aos lugares, o c por ultimo."""
import numpy as np

import corpo as C
from corpo import E0, REST

_PONTA = C.PONTA[None]


def mao(hup, dx=.52, dy=-.17, wf=0, wk=0, ws=0, wb=0):
    """Asas com a ponta debaixo da aureola: dx, dy contados do centro dela, que esta em hup."""
    p = C.pose_wing([0, 0, 0, wf, wk, wb, 0, 0, 1 + ws, 0], 1, _PONTA, C.wing_weights(_PONTA))[0]
    return dict(hup=hup, wx=dx - p[0] - C.RAIZ[0], wup=C.AT[1] + hup + dy - p[1] - C.RAIZ[1], wf=wf, wk=wk, ws=ws, wb=wb)


AUREOLA_E_ASAS = [
    (0, dict(REST)),
    # se encolhe para dar impulso aos tracos
    (3.5, dict(up=-.05, st=-.08, ho=8, hq=.08, hup=-.03, wf=-12, wx=.06, wup=0, wb=-8, hb=.03, wk=0, ws=0, wz=0)),
    # olha para cima, espera; as asas descem e se poem debaixo dela
    (7, dict(up=.02, st=.04, ho=33, hq=0, hup=.04, hb=0, wf=12, wx=.14, wup=.02, wb=0)),
    (9, dict(wx=.16, wup=-.16, wf=-8, wk=8)),
    (5, dict(sw=0)), (12, dict(sw=.25)), (58, dict(sw=.25)), (63, dict(sw=0)),
    (13, dict(up=0, st=0, ho=30, **mao(.04, wf=-6, wk=18), wz=-.6)),
    # a: tunc
    (14, dict(ho=30, hb=0, hq=0, **mao(.04, wf=-6, wk=18))), (15.4, dict(ho=15, hq=.14, hb=.06, **mao(-.14, wf=-18, wk=36)), "o"), (18.2, dict(ho=22, hq=.02, hb=0, **mao(-.05, wf=-10, wk=24))),
    # b: tunc
    (19, dict(ho=22, hq=.02, **mao(-.05, wf=-10, wk=24))), (20.4, dict(ho=10, hq=.20, hb=.08, **mao(-.27, wf=-26, wk=48)), "o"), (23.6, dict(ho=17, hq=.05, hb=.02, **mao(-.15, wf=-16, wk=34))),
    # c, o mais pesado: os bracos cedem
    (25, dict(ho=17, hq=.05, hb=.02, hr=0, **mao(-.15, wf=-16, wk=34))), (26.6, dict(ho=5, hq=.32, hb=.12, **mao(-.55, .56, -.12, wf=-48, wk=80)), "o"),
    # treme com o peso
    (27, dict(sh=0)), (28, dict(sh=.45)), (31.6, dict(sh=.45)), (32.6, dict(sh=0)),
    (29.4, dict(ho=8, hq=.20, hb=.07, hr=-4, **mao(-.44, .55, -.14, wf=-40, wk=68))), (31.2, dict(hr=4)),
    # toma impulso
    (33.4, dict(ho=4, hq=.28, hb=.10, hr=0, st=-.05, **mao(-.60, .56, -.12, wf=-52, wk=86))),
    # ergue de uma vez, bracos esticados
    (36.6, dict(ho=14, hq=-.05, hb=0, st=.10, hs=.05, **mao(.70, .62, -.20, wf=-6, ws=.3)), "i"),
    (39.8, dict(ho=10, hq=0, st=.04, hs=.05, wz=-.6, **mao(.68, .62, -.19, wf=-6, ws=.3))),
    # muque: os bracos abrem dos lados e dobram, olho feliz
    (43, dict(ho=17, hup=.40, hb=-.26, hq=0, hs=.14, wup=.06, wx=.10, wf=-78, wk=126, ws=.62, wb=6, wz=0, st=-.03), "o"),
    # bombeia duas vezes e balanca a cabeca
    (45, dict(wk=104, st=-.02, hr=0, hup=.39)), (47, dict(wk=138, st=.05, hr=-9, hup=.45)), (49.2, dict(wk=106, st=-.02, hup=.39)), (51.4, dict(wk=138, st=.05, hr=9, hup=.45)),
    (54, dict(wk=120, st=0, hr=0, hb=-.26, ho=17, hup=.40, hs=.14, wf=-78, ws=.62, wx=.10, wup=.06, wb=6)),
    # encolhe e da o tranco
    (56.6, dict(up=0, hup=.08, ho=8, hb=.06, hq=.16, hs=.06, wf=-92, wk=90, wup=-.10, wx=.12, ws=.3, st=-.10, hr=0, wb=0)),
    (58.6, dict(up=.05, hup=.46, ho=36, hb=0, hq=-.05, hs=0, wf=46, wk=6, wup=.30, wx=.16, ws=.1, st=.08), "i"),
    (62.5, dict(up=0, hup=.05, ho=30, hq=0, wf=10, wk=0, wup=.05, wx=.10, ws=0, st=0)),
    (66, dict(hup=0, ho=E0 - 3)), (69, dict(ho=E0)),
    (72, dict(REST)),
]

VAO, LARGO = .215, .62                                   # distancia entre as barras e o comprimento delas deitadas
DEITA = (-225, 270, 225)                                 # giro ate ficar na horizontal
SOLTA = 58.4
# por traco: pula, chega no alto, cai, bate na pilha, altura; volta: alto (tempo, x, up) e chegada
IDA = [(3.5, 7.6, 10.6, 14.0, 1.02), (4.8, 9.8, 15.4, 19.0, 1.42), (6.4, 12.2, 21.2, 25.0, 1.82)]
VOLTA = [((61.4, -.82, 1.18), 65.4), ((62.2, -.10, 1.56), 67.0), ((63.2, .92, 1.70), 69.4)]


def _tracos():
    """Posicao de cada traco: no ar em relacao a tela, na pilha em relacao a aureola ja com as molas."""
    ho, hs, hq, hb, hup = C.solve({"n": 72, "keys": AUREOLA_E_ASAS})["halo"][:, [4, 6, 7, 8, 1]].T
    t = np.arange(len(ho)) * C.KEY / C.FPS
    e, big = np.abs(np.sin(np.radians(ho))), 1 + hs
    topo = (C.MID * e / (1 + hq) + np.maximum(-.5 * hb, -.10 * hb)) * big + .165
    rows = [dict() for _ in t]
    for i, n in enumerate("abc"):
        (p0, p1, p2, p3, alto), ((q1, qx, qu), q2) = IDA[i], VOLTA[i]
        (ox, ou), casa = C.S_C[i] - C.AT, C.S_C[i, 1]
        c = lambda *k: C.curve([(a, b, *(m or ["c"])) for a, b, *m in k], t)
        x = c((0, ox), (p0, ox), (p1 - 1, ox * 1.55), (p1 + 2.4, 0), (SOLTA, 0), (q1 - .6, qx, "o"), (q2, ox), (72, ox))
        u = c((0, casa), (p0 - 2, casa), (p0, casa - .06), (p1, alto, "o"), (p2, alto + .03), (p3, .06 + i * VAO, "y"), (SOLTA, 1.0 + i * VAO), (q1, qu, "o"), (q2, casa, "y"), (72, casa))
        g = c((0, 0), (p3 - 1.2, 0), (p3, 1, "l"), (SOLTA, 1), (SOLTA + 1.2, 0, "l"), (72, 0))
        folga = c((0, 0), (p3 - 2, 0), (p3 - .4, .075 * i), (p3 + 1.2, .06 * i), (p3 + 3.4, 0), (33.4, 0), (35.2, -.15), (36.8, 0), (72, 0))      # desconta o que a mola passa do ponto
        z = c((0, 0), (p1, 0), (p3 - .5, .62), (SOLTA - .4, .62), (SOLTA + 3, 0), (72, 0))      # na frente da aureola inteira
        up = u * (1 - g) + (C.AT[1] + hup + topo + i * VAO) * g + folga
        fu = (ou + C.MID * (e - C.SIN0) * C.S_K[i] + hb * ((C.S_C[i, 0] / C.R) ** 2 - .5) * .7) * big
        r = c((0, 0), (p0, 0), (p1 + 1.4, DEITA[i], "o"), (SOLTA, DEITA[i]), (q2 - 1, 0), (72, 0))
        m = LARGO / C.S_L[i]
        L = c((0, 1), (p0 - 2, 1), (p0, .72), (p0 + 1.6, 1.35), (p1 + 2.4, m), (p3, m), (p3 + 1.2, m * 1.14), (p3 + 4, m), (SOLTA, m), (q1, 1), (q2 - .6, 1.15), (q2 + .8, .8), (72, 1))
        for k, row in enumerate(rows):
            row |= {n + "x": x[k] - ox * big[k], n + "up": up[k] - C.AT[1] - hup[k] - fu[k], n + "r": r[k], n + "l": L[k] / big[k] - 1, n + "z": z[k]}
    return [(float(a), row, "l") for a, row in zip(t, rows)]


CLIP = {"n": 72, "keys": AUREOLA_E_ASAS + _tracos()}
