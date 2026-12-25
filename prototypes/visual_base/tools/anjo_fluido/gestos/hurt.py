"""Perdeu uma vida: o golpe o joga para tras e a luz se apaga. Os tres tracos ficam no ar um instante e caem como palitos: a, b e, depois
de hesitar, o c. A aureola murcha, as asas cobrem o rosto e ele soluca tres vezes. Abre uma fresta, espia, ve que tem gente olhando e
fecha depressa. Entao se recompoe, ofendido: encara, a e b saltam para o lugar, e so um olhar de lado faz o c levantar."""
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


N = 84
A, B, C = ((float(S_C[i, 0]), float(S_C[i, 1]), float(S_A[i])) for i in range(3))
# deitados no chao, tortos
CA, CB, CC = (-.62, -1.04, -96), (.02, -1.07, 84), (.63, -1.02, 103)
COBRE = dict(wx=-.17, wup=-.12, wf=7, wb=0)

KEYS = [
    (0, dict(REST)),
    # o golpe: para tras, olho arregalado, asas arrancadas para cima
    (3, dict(z=-1.5, up=.02, pitch=-16, roll=-7, ho=70, hr=-10, wf=33, wx=.27, wb=18, sk=0), "o"),
    (1, dict(sh=0)), (2.5, dict(sh=.5)), (6, dict(sh=0)),
    (6.5, dict(z=-1.1, up=0, pitch=-10, roll=-5, ho=68, hr=-6, hup=0, hb=0, wf=31, wx=.25, wb=14, wup=0)),
    # murcha
    (11, dict(z=-.25, up=0, pitch=3, roll=0, ho=26)), (14, dict(ho=3, hb=-.20, hup=-.10, hr=4, wf=-8, wx=.04, wb=-14)),
    (18, dict(z=0, pitch=0, hb=-.36, hup=-.18, hr=5, wf=-46, wup=-.10, wx=.02, wb=-22)),
    # as asas cobrem o rosto
    (21.5, dict(wt=0, wz=0, ws=0, wf=-48, wup=-.11, wx=.02, wb=-22, hb=-.36, hup=-.18, hr=5)),
    (23, dict(wz=.9)), (26, dict(COBRE, wt=180, ws=.45, hup=-.20, hb=-.18, hr=0)),
    # tres solucos, o ultimo maior, com um traco pulando no chao
    (28, dict(COBRE, hup=-.22)), (29.4, dict(wup=.14, wf=17, wx=-.15, hup=-.02), "o"), (32.2, dict(COBRE, hup=-.22)),
    (33, dict(COBRE, hup=-.22)), (34.4, dict(wup=.11, wf=16, wx=-.15, hup=-.04), "o"), (37, dict(COBRE, hup=-.22)),
    (38, dict(COBRE, hup=-.22)), (39.8, dict(wup=.27, wf=25, wx=-.16, hup=.10), "o"), (43, dict(COBRE, hup=-.22)),
    # pausa; a fresta; o olho abre e olha para os lados
    (46.5, dict(COBRE, ho=3, hb=-.18, hup=-.22, hx=0, hy=0)),
    (49.2, dict(wx=.24, wup=-.12, wf=6, ho=42, hb=0, hup=0)),
    (51.2, dict(hx=-.15, hy=-22, hr=-5, ho=36)), (53.4, dict(hx=.15, hy=22, hr=5, ho=36)),
    # tem gente olhando
    (55, dict(hx=0, hy=0, hr=0, ho=68, hup=.02), "o"), (57.8, dict(ho=68, hup=.02, wx=.24, wup=-.12, wf=6, hb=0)),
    # fecha depressa
    (59.3, dict(COBRE, ho=3, hb=-.12, hup=-.20)), (61.5, dict(COBRE, ws=.45, st=0, up=0)),
    # se encolhe e abre de uma vez, ofendido
    (64, dict(wx=-.19, wup=-.22, ws=.36, wf=2, st=-.08, up=-.04, wt=180, wz=.9, ho=3, hb=-.12, hup=-.22, hz=0)),
    (66.4, dict(wt=0, ws=.26, wf=26, wx=.20, wup=.02, wb=20, st=.06, up=.03, ho=44, hb=0, hup=0, hz=.9, hr=-8), "o"), (65.6, dict(wz=.6)), (67, dict(wz=0)),
    (71, dict(ho=42, hz=.9, hr=-8, hx=0, hy=0, wf=24, wx=.19, wb=15, ws=.24, st=.05)),
    # olha de lado para o c, que levanta num pulo
    (73, dict(hr=11, hx=.04, hy=14, ho=34, wf=20)), (75.4, dict(hr=11, hx=.04, hy=14, ho=34, wf=20, hz=.7, wx=.17, ws=.18, wup=.02)),
    # pisca, sereno: nada aconteceu
    (78.4, dict(hr=-2, hx=0, hy=0, ho=3, hb=-.06, hz=.1, wf=2, wb=0, wx=.02, ws=.02, wup=0, st=-.02, up=-.01, sk=0)), (80, dict(ho=3, hb=-.06)), (81.5, dict(sk=1)),
    (73, dict(cl=0)), (75.2, dict(cl=.5)), (77.6, dict(cl=0)),
    (65, dict(al=0, bl=0)), (67, dict(al=.45)), (68, dict(bl=.45)), (70, dict(al=0)), (71, dict(bl=0)),
    # soltos, passam na frente da aureola
    (4, dict(az=0, bz=0, cz=0)), (7, dict(az=.75, bz=.75, cz=.75)), (65, dict(az=.75, bz=.75)), (66.5, dict(az=1.4, bz=1.4)), (69, dict(az=1.2, bz=1.4)), (72, dict(az=0, bz=0)), (76, dict(cz=.75)), (80, dict(cz=0)),
    (N, dict(REST)),
]
ONDE = {
    "a": [(0, *A), (1, *A), (3, -.56, .52, -52, "o"), (7, -.56, .48, -58), (11.2, *CA, "i"), (65, *CA), (66, -.62, -1.10, -90), (68, -.54, .56, -40, "o"), (71, -.54, .44, -50), (75.6, -.52, .42, -50), (80, *A), (N, *A)],
    "b": [(0, *B), (1, *B), (3, 0, .74, 0, "o"), (9, 0, .72, 0), (10.4, .01, .72, 14), (14, *CB, "i"), (66, *CB), (67, .02, -1.12, 88), (69, -.05, .92, -6, "o"), (72, -.03, .74, 0), (75.6, .0, .72, 4), (80, *B), (N, *B)],
    # o c olha para onde os outros estavam, disfarca, e cai
    "c": [(0, *C), (1, *C), (3, .56, .52, 52, "o"), (11, .54, .44, 47), (13.2, .48, .42, 4), (15, .52, .42, 56), (16.4, .52, .39, 50), (20.4, *CC, "i"), (38.4, *CC), (39.8, .63, -.92, 92, "o"), (41.4, *CC, "i"),
          (73, *CC), (74, .70, -1.08, 88), (75.2, .80, -.2, 20), (76.8, .56, .56, 30, "o"), (79.2, .43, .24, 62), (80.6, .42, .21, 58), (82.4, *C), (N, *C)],
}
CLIP = {"n": N, "keys": KEYS + soltos(N, KEYS, ONDE)}
