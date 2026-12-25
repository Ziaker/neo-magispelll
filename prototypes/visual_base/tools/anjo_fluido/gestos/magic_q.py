"""Visao Celestial (Q): as asas se fecham como palpebras e, quando se abrem, a aureola e um olho gigante, com o traco do meio de
pupila. Procura de um lado, do outro, devagar; encara quem ve, com a pupila em fenda; pisca uma vez, a pupila deita e corre como
um ferrolho ate as duas bordas: clique, trancada."""
import numpy as np

import corpo as C
from corpo import E0, REST

N = 74
# a aureola e o olho
OLHO = [
    (0, dict(ho=E0, hs=0, hup=0, sg=0)),
    (2.5, dict(ho=E0 + 9, hs=0, hup=0)), (7.5, dict(ho=1, hs=-.25, hup=.07)),
    (11.4, dict(ho=1, hs=-.25, hup=.07, sg=0)), (15.4, dict(ho=90, hs=.60, hup=.30, sg=.05), "i"),
    # aperta para procurar, arregala para encarar
    (18.5, dict(ho=90)), (23, dict(ho=48)), (38, dict(ho=48, hs=.60, sg=.05)), (42, dict(ho=90, hs=.72, sg=.08)),
    # pisca
    (49.6, dict(ho=90)), (51.4, dict(ho=1), "l"), (52.2, dict(ho=1)), (54.6, dict(ho=90)),
    # o clique
    (57.4, dict(hs=.72)), (58.2, dict(hs=.67), "i"), (59.6, dict(hs=.72)),
    (63.4, dict(ho=90, hs=.72, hup=.30, sg=.08)), (66, dict(sg=.20)), (69, dict(ho=E0 + 5, hs=0, hup=0, sg=.05)), (N, dict(ho=E0, hs=0, hup=0, sg=0)),
]
# a pupila: p = quanto ela esta dentro do olho, l = comprimento, j = pulo
PUPILA = [
    (0, dict(p=0, l=0, j=0)), (7, dict(p=0, l=0)), (11, dict(p=1, l=.2)), (15.2, dict(l=.55)), (39, dict(l=.55)), (42.5, dict(l=1.75)),
    (55.4, dict(l=1.75)), (57.2, dict(l=1.45)), (58.2, dict(l=3.0), "i"), (62.4, dict(l=3.0)), (63.8, dict(l=.3)),
    (64.6, dict(p=1, j=0, l=.1)), (67.4, dict(p=0, j=.20, l=.35), "o"), (70.2, dict(j=-.03, l=-.12), "y"), (72, dict(j=0, l=0)), (N, dict(p=0, l=0, j=0)),
]


def _pupila():
    """Chaves do traco do meio, tiradas da aureola: fica no centro dela, se recolhe quando a palpebra fecha e nunca passa da borda."""
    t = np.arange(2 * N + 1) / 2
    o = {k: C.curve(v, t) for k, v in C.table(OLHO, C.CH, REST).items() if k in ("ho", "hs", "sg")}
    ho, hs = C.spring(o["ho"], 9, .62, False), C.spring(o["hs"], 8, .55, False)
    q = {k: C.curve(v, t) for k, v in C.table(PUPILA, ("p", "l", "j"), {}).items()}
    e = np.abs(np.sin(np.radians(ho)))
    base = (C.S_C[1, 1] - C.AT[1] + C.MID * (e - C.SIN0)) * (1 + hs) + o["sg"]
    room = 2 * (C.MID - C.TH) * np.where((t > 55) & (t < 64), 1.02, e * .90) / C.S_L[1] - 1
    l = np.minimum(q["l"], np.where(q["p"] > .5, np.maximum(room, -.85), 9))
    return [(a, dict(bup=j - w * b, bl=c), "l") for a, w, b, c, j in zip(t, q["p"], base, l, q["j"])]


CLIP = {
    "n": N,
    "keys": sorted([(0, dict(REST))] + OLHO[1:] + _pupila()[1:] + [
        # respira, e as asas se fecham na frente
        (0, dict(wt=0, ws=0, wx=0, wup=0, wf=0, wz=0)),
        (2.5, dict(up=.06, wf=14, wx=.08, wz=.1)),
        (7.4, dict(up=-.03, wt=180, ws=.82, wz=.95, wx=.17, wup=-.04, wf=-6)),
        (12, dict(up=-.03, wt=180, ws=.83, wz=.95, wx=.17, wup=-.04, wf=-8)),
        # abrem de uma vez
        (15.6, dict(up=0, wt=0, ws=.40, wz=0, wx=.62, wup=-.04, wf=40), "i"),
        (38, dict(wx=.62, wf=34)), (42, dict(wx=.62, wf=40)),
        (57.2, dict(wf=40)), (58.4, dict(wf=30), "i"),
        (62.4, dict(wt=0, ws=.40, wx=.62, wup=-.04, wf=32)), (69.5, dict(wx=0, ws=0, wup=0, wf=-5)), (72.5, dict(wf=0)),
        (7, dict(bz=0)), (11, dict(bz=-.6)), (54.6, dict(bz=-.6)), (56.5, dict(bz=.1)), (68, dict(bz=.1)), (71, dict(bz=0)),
        # grossa enquanto procura, fenda quando encara, ferrolho no fim
        (12, dict(sw=0)), (15, dict(sw=2.0)), (39, dict(sw=2.0)), (42.5, dict(sw=-.30)), (57.2, dict(sw=-.30)), (58.4, dict(sw=.5), "i"),
        (62.4, dict(sw=.5)), (66, dict(sw=0)),
        # olha para a esquerda, para a direita
        (19.5, dict(hx=0, bx=0, lx=0, rx=0)), (23.5, dict(hx=-.17, bx=-.34, lx=.13, rx=-.13)), (28.5, dict(hx=-.17, bx=-.34, lx=.13, rx=-.13)),
        (34.5, dict(hx=.17, bx=.34, lx=-.13, rx=.13)), (38.5, dict(hx=.17, bx=.34, lx=-.13, rx=.13)),
        # encara
        (42, dict(hx=0, bx=0, lx=0, rx=0)), (38.5, dict(z=0)), (42.6, dict(z=.8)), (63, dict(z=.8)), (69, dict(z=0)),
        # a tranca
        (54.4, dict(br=0)), (57.2, dict(br=90)), (57.8, dict(sh=0)), (58.4, dict(sh=.4)), (60, dict(sh=0)), (62.4, dict(br=90)), (65, dict(br=0)),
        # o c, um tiquinho atrasado
        (64, dict(cup=0)), (68, dict(cup=.22)), (70.6, dict(cup=.20)), (73, dict(cup=0)),
        (N, dict(REST)),
    ], key=lambda k: k[0]),
}
