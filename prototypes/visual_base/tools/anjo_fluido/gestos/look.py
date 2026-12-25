"""Pensando, em laco de 4 s: asa no queixo, aureola semicerrada, ele olha com cara de sabio para um lado e para o outro enquanto
os tracos tamborilam, a-b-c, com o c sempre atrasado. O b tem uma ideia e pula; ele arregala e ergue a asa como quem vai falar...
pensa melhor, murcha, e volta a tamborilar."""
from corpo import REST

MAO = dict(rf=64, rx=-.58, rup=-.59, rk=-16, rb=10)
POSE = dict(REST) | MAO | dict(up=.10, ho=9, hup=.18, hr=8, hx=.05, lf=-14, lup=-.06, lx=.06)


def toca(n, t, h=.20):
    """Um toque de dedo: sobe, bate na aureola e volta."""
    return [(t - 3.6, {n + "up": 0, n + "l": 0}), (t - 1.4, {n + "up": h, n + "l": .2}), (t, {n + "up": -.05, n + "l": -.28}, "i"), (t + 2.2, {n + "up": 0, n + "l": 0})]


def rodada(t, c=7.5):
    return toca("a", t) + toca("b", t + 3) + toca("c", t + c)


CLIP = {
    "loop": True, "n": 120, "hover": 2,
    "keys": [
        (0, POSE),
        *rodada(8), *rodada(24), *rodada(40, 9.5),
        # olha para a direita, demora; olha para a esquerda, demora mais; a asa coca o queixo
        (3, dict(hr=8, hx=.05, yaw=0, ho=9, rb=10, rx=-.58, lx=.06)), (12, dict(hr=15, hx=.15, yaw=10, ho=12, rb=20, rx=-.50)), (25, dict(hr=15, hx=.15, yaw=10, ho=9, rb=16, rx=-.50, rup=-.59, lx=.06)),
        (36, dict(hr=-15, hx=-.13, yaw=-10, ho=12, rb=4, rx=-.66, lx=.22, rup=-.58)),
        (41, dict(rb=24, rup=-.53)), (45, dict(rb=0, rup=-.62)), (49, dict(rb=24, rup=-.53)), (53, dict(rb=4, rup=-.58)),
        # para tudo: fecha o olho, o b se encolhe, a asa larga o queixo
        (53, dict(hr=-15, hx=-.13, yaw=-10, ho=6, hup=.18, up=.10, st=0, sg=0, rf=64, rx=-.66, rk=-16, lf=-14, lup=-.06, lx=.22)), (54.5, dict(bup=0, bl=0, ar=0, cr=0)),
        (57.4, dict(ho=3, hr=0, hx=0, yaw=0, up=.02, st=-.10, bup=-.08, bl=-.42, hup=.12, lf=-22, lup=-.08, rb=0)),
        (56.4, dict(rf=54, rx=-.52, rup=-.70)), (59.4, dict(rf=8, rx=.12, rup=-.60, ho=3, up=.01, st=-.11, sg=0, hup=.12, bup=-.09, bl=-.44, lf=-24, lx=.18, lup=-.09, ar=0, cr=0)),
        # eureca
        (62, dict(ho=88, up=.10, st=.08, hup=0, sg=.12, lf=14, lx=.24, lup=.10), "o"), (62.2, dict(bup=.44, bl=1.25), "o"), (62.4, dict(ar=16, cr=-16), "o"),
        (63.2, dict(rf=66, rx=.30, rup=.28, rk=-16, rb=0), "o"),
        (73, dict(ho=84, up=.11, st=.05, sg=.12, bup=.40, bl=1.05, br=0, bx=0, rf=62, rx=.30, rup=.26, rk=-16, hr=0, hb=0, lf=10, lx=.22, lup=.08, lb=0, ar=14, cr=-14)),
        # pensa melhor...
        (79, dict(ho=42, hr=-9, up=.07, st=0, bup=.36, bl=.5, rf=40, rup=.10, rx=.14)),
        # murcha
        (88, dict(ho=1.5, hr=0, hb=-.15, up=-.10, st=-.08, sg=0, bup=-.15, bl=-.30, br=62, bx=.03, rf=-32, rx=.05, rup=-.10, rk=-6, rb=-16, lf=-36, lx=.05, lup=-.10, lb=-16, ar=-16, cr=16)),
        (95, dict(ho=2, hup=0, hx=0, hb=-.15, up=-.10, st=-.08, bup=-.15, bl=-.28, br=66, bx=.03, rf=-35, rx=.05, rup=-.10, rk=-6, rb=-18, lf=-38, lb=-18, ar=-16, cr=16, hr=0)),
        # asa de volta ao queixo, por baixo, e tamborila
        (100, dict(rx=-.10, rup=-.70, rf=-10)), (107, {**MAO, "hup": .18, "hr": 8, "hx": .05, "ho": 9}),
        (101.5, dict(hb=0, st=0, up=.06, bup=.06, bl=.05, br=-8, ar=0, cr=0, bx=0)), (105, dict(bup=0, br=0, bl=0)), (107, dict(lf=-14, lx=.06, lup=-.06, lb=0, up=.10)),
        *toca("a", 109), *toca("b", 112), *toca("c", 116.8),
        (120, POSE),
    ],
}
