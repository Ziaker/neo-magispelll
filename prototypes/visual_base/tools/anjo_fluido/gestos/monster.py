"""Protecao Divina, o portao: ele cresce, abre tudo, e as asas batem fechadas na frente, pontas para baixo, num escudo. No compasso, as tres
lancas caem de pe no escudo (a, b, c) e a aureola pousa torta em cima, como coroa. Algo invisivel bate: o escudo recua, as penas vibram, nada
passa. A aureola desce por tras, uma asa abre como porta e o olho espia. Tudo certo: sorri, e o portao se abre."""
import math

import numpy as np

from corpo import E0, FPS, KEY, MID, R, REST, S_A, S_C, S_K, SIN0, curve, solve


def soltos(n, keys, onde):
    """Tracos por posicao na tela (tempo, x, up, giro[, jeito]). Com sk=0 a abertura e a curva da aureola ainda empurrariam os tracos: aqui isso e descontado."""
    halo, t = solve({"n": n, "keys": keys})["halo"], np.arange(n * FPS // KEY + 1) * KEY / FPS
    sk = curve([(k[0], k[1]["sk"], "c") for k in keys if "sk" in k[1]], t)
    e, out = np.abs(np.sin(np.radians(halo[:, 4]))), []
    for i, c in enumerate("abc"):
        track = lambda j: curve([(k[0], k[j], k[4] if len(k) > 4 else "c") for k in onde[c]], t)
        push = (MID * (e - SIN0) * S_K[i] + halo[:, 8] * ((S_C[i, 0] / R) ** 2 - .5) * .7) * (1 - sk)
        for a, x, u, r in zip(t, track(1) - S_C[i, 0], track(2) - S_C[i, 1] - push, track(3) - S_A[i]):
            out.append((float(a), {c + "x": float(x), c + "up": float(u), c + "r": float(r)}, "l"))
    return out


N = 66
A, B, C = ((float(S_C[i, 0]), float(S_C[i, 1]), float(S_A[i])) for i in range(3))
ESCUDO = dict(wt=180, wz=.9, wf=-110, wup=.85, wx=.12, ws=1.15, wb=4, wk=0, wn=0)
LANCA = dict(al=3.8, bl=4.2, cl=3.8, sw=.2)              # lancas dos lados com .95, a do meio com 1.29
COROA = dict(hz=1.3, hup=1.12, ho=E0, hr=-8, hx=0, hy=0)
LA, LB, LC = (-.5, .15, 0), (0, .02, 0), (.5, .15, 0)    # plantadas na frente do escudo

KEYS = [
    (0, dict(REST)),
    # recolhe, solene
    (4, dict(ho=3, st=-.08, up=-.06, wf=-16, wx=-.04, wb=-14, z=-.1, sg=0, sk=1)),
    # cresce e abre tudo
    (5, dict(sk=0)), (8.6, dict(ho=80, hup=.10, st=.08, up=.05, z=.25, wf=30, wx=.42, ws=.75, wb=24, wn=14, wup=-.05, wt=0, wz=0, hz=0, hr=0), "o"),
    (11, dict(ho=84, hup=.12, st=.08, up=.05, z=.25, wf=36, wx=.44, ws=.78, wb=26, wn=14, wup=0, wt=0, wz=0)),
    # bate fechado
    (13.8, dict(ESCUDO, z=.35, st=0, up=0, pitch=0), "i"), (12.4, dict(wz=.9)),
    (13.4, dict(sh=0)), (14.2, dict(sh=.45)), (16.4, dict(sh=.1)), (17, dict(sh=.3)), (19, dict(sh=0)),
    (15.2, dict(z=-.35, pitch=-5, st=-.05), "o"), (18, dict(z=.05, pitch=1, st=0)), (20, dict(z=0, pitch=0)),
    # a aureola salta e pousa em cima, torta
    (11.5, dict(ho=84, hup=.12, hz=0, hr=0)), (14, dict(ho=50, hup=1.45, hz=1.3, hr=6), "o"), (17, dict(ho=26, hup=1.50, hr=5)), (19.6, dict(COROA), "i"), (28, dict(COROA)),
    (6, dict(al=0, bl=0, cl=0, sw=0)), (10, dict(al=1.6, bl=1.6, cl=1.6, sw=.1)), (14, dict(LANCA)),
    (5, dict(az=0, bz=0, cz=0)), (12, dict(az=1.3, bz=1.3, cz=1.3)),
    # algo invisivel bate no escudo
    (28, dict(z=0, up=0, pitch=0, st=0, sh=0, wn=0, wb=4, wx=.12)),
    (29.2, dict(z=-.95, up=-.03, pitch=-11, st=-.07, sh=.5, wn=16, wb=-10, wx=.16, hup=1.30, hr=6, ho=30), "o"),
    (30.6, dict(wn=-6, wb=12)), (32, dict(wn=8, wb=-2, sh=.25, hup=1.10, hr=-13, ho=E0)), (33.4, dict(wn=-3, wb=7)), (35, dict(wn=0, wb=4, sh=0, hr=-8, hup=1.12)),
    (32.6, dict(z=.22, up=.02, pitch=3, st=.03, wx=.12)), (36, dict(z=0, up=0, pitch=0, st=0)),
    # a coroa sobe, passa para tras e desce
    (37.5, dict(COROA)), (40, dict(hup=1.42, hr=0, ho=12, hz=.6)), (41, dict(hz=-1.4)), (44, dict(hup=.45, hx=-.34, ho=3, hz=-2.6)),
    # a porta da esquerda abre e o olho espia
    (42.6, dict(lt=0, lx=0)), (45.4, dict(lt=-62, lx=-.08), "o"), (46, dict(ho=3)), (47.6, dict(ho=48, hr=0, hx=-.36, hup=.42)),
    (49, dict(hx=-.40, hy=0, hr=-4)), (51, dict(hx=-.30, hr=5, ho=44)), (52.6, dict(hx=-.34, hr=0, ho=40, hup=.42, hb=0, hz=-2.6)),
    # tudo certo: o portao se abre
    (52, dict(ESCUDO, lt=-62, lx=-.08)), (52.5, dict(LANCA)),
    (54.6, dict(ho=10, hb=-.10, hup=.30, hx=-.15, wx=.08)),
    (59, dict(wt=0, wz=0, wf=26, wup=.02, wx=.34, ws=.5, wb=20, lt=0, lx=0, ho=40, hb=0, hup=.06, hx=0, hz=0, st=.05, up=.04)),
    (57, dict(al=.8, bl=.8, cl=.8, sw=.05, az=.6, bz=.6, cz=.6)), (60, dict(al=.2, bl=.2, cl=.2, sw=0, az=0, bz=0, cz=0, sk=0)), (64, dict(sk=1)),
    (62.5, dict(wf=-3, wx=.02, ws=.05, wb=-4, ho=14, hup=0, st=-.01, up=-.01)),
    (N, dict(REST)),
]
ONDE = {
    "a": [(0, *A), (4, A[0], A[1] - .06, A[2]), (8.6, -.62, .74, -30, "o"), (11, -.55, 1.05, -6), (12.6, -.5, 1.30, 0), (14.6, *LA, "i"), (28, *LA), (29.4, -.5, .22, 5, "o"), (31, -.5, .13, -4), (33, *LA),
          (42.6, *LA), (45.4, -.92, .17, -5, "o"), (52.5, -.92, .17, -5), (56.6, -.74, .74, -30), (60, -.52, .34, -45), (N, *A)],
    "b": [(0, *B), (4, B[0], B[1] - .06, 0), (8.6, 0, 1.02, 0, "o"), (12.4, 0, 1.36, 0), (14, 0, 1.38, 0), (16.2, *LB, "i"), (28, *LB), (29.6, 0, .10, -4, "o"), (31.2, 0, 0, 3), (33, *LB), (53.2, *LB), (57.4, 0, 1.0, 0), (61, 0, .52, 0), (N, *B)],
    "c": [(0, *C), (4, C[0], C[1] - .06, C[2]), (8.6, .62, .74, 30, "o"), (12.6, .52, 1.26, 4), (16, .5, 1.32, 0), (18.4, *LC, "i"), (28, *LC), (30, .5, .24, 6, "o"), (32, .5, .13, -4), (34, *LC),
          (54.4, *LC), (58.6, .74, .78, 30), (62.4, .50, .30, 50), (N, *C)],
}
CLIP = {"n": N, "keys": KEYS + soltos(N, KEYS, ONDE)}
