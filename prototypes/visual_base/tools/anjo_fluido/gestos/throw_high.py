"""Lancar 3, o arco: a carta cai do alto e a aureola a apara como cama elastica: afunda, verga, segura tremendo e dispara a
carta para cima e para a esquerda. Os tracos abrem caminho e voltam um a um; o da direita cai no lugar errado e se corrige."""
import numpy as np

from corpo import AT, REST, curve, solve, to_world

TOCA = 4.6                                               # quando ela encosta na aureola
GIRO = [(1, 16, "c"), (TOCA, 3, "c"), (6.6, -5, "c"), (9, 3, "c"), (11.5, 0, "c"), (13.4, 0, "c"), (15, -13, "i")]
SOLTA = [(1, 0, "c"), (13.6, 0, "c"), (15, .10, "i")]    # o elastico a joga um pouco a frente da propria aureola
FOGE = [(1, 0, "c"), (13.4, 0, "c"), (15, -.20, "i")]
_corpo = {}


def _card(t, p):
    if t < 1:
        return None
    if not _corpo:                                       # a curva da aureola em cada quadro, para a carta pousar nela de verdade
        _corpo.update(solve({k: v for k, v in CLIP.items() if k not in ("card", "release", "land")}))
    i = int(round(t * 2))
    h = _corpo["halo"][i]
    foot = to_world(_corpo["body"][i], np.array([[h[0], h[1] - .30 * h[8]]]) + AT)[0]
    fall = 2.75 * max(0.0, 1 - ((t - 1) / (TOCA - 1)) ** 2) if t < TOCA else 0
    a = float(curve(GIRO, [t])[0])
    return (foot[0] + float(curve(FOGE, [t])[0]), foot[1] + .44 + fall + float(curve(SOLTA, [t])[0]), -.02 + .16 * max(0, t - 14), a, 1)


CLIP = {
    "n": 43, "release": 15, "land": (-.9, -22), "card": _card,
    "keys": [
        (0, dict(REST)),
        # olha para cima e abre a cama elastica; os tracos saem da frente, o da direita so na ultima hora
        (.6, dict(ho=None, hup=0, ax=0, aup=0, ar=0)), (3, dict(ho=33, hup=.05, wf=8, wx=.05)),
        (2.8, dict(ax=-.40, aup=.06, ar=-14)), (1.2, dict(bx=0, bup=0, br=0)), (3.6, dict(bx=.52, bup=.10, br=28)),
        (2.6, dict(cx=0, cup=0, cr=0)), (4.6, dict(cx=.44, cup=.06, cr=20), "o"),
        # a carta pousa e afunda tudo; os tracos ficam no ar, espiando
        (4.2, dict(sk=1)), (6.4, dict(sk=0)),
        (4.6, dict(hup=.05, ho=30, hb=0, st=0, up=0, wf=8, wx=.05, wup=0, wb=0, bup=.10, ax=-.40, aup=.06, ar=-14, bx=.52, br=28)),
        (7, dict(hup=-.36, ho=3, hb=.62, st=-.06, up=-.05, wf=-34, wx=.16, wup=-.06, wb=20, bup=.26)),
        (8.8, dict(hup=-.26, hb=.46, st=-.02, up=-.02, wf=-26, wb=8, bup=.22)),
        # puxa mais para baixo e segura, tensa
        (11.6, dict(hup=-.52, ho=2, hb=.88, st=-.12, up=-.10, wf=-62, wx=.18, wup=-.12, wb=-6, ax=-.44, aup=.02, ar=-6, bx=.52, bup=.36, br=20, cx=.46, cup=.02, cr=20, sh=0)),
        (12.4, dict(sh=.4)), (13.4, dict(hup=-.56, ho=2, hb=.94, st=-.14, up=-.11, wf=-66, wx=.18, wup=-.13, wb=-10, sh=.4)), (14.2, dict(sh=0)),
        # dispara
        (15.8, dict(hup=.30, hb=-.42, st=.18, up=.12, ho=3)), (13.6, dict(wf=-66, wx=.18, wup=-.13)), (16.4, dict(wf=6, wx=.24, wup=.12, wb=20)),
        # so depois que ela passa o vento chupa os tres para cima
        (13.4, dict(ax=-.44, aup=.02, ar=-6, bx=.52, bup=.36, br=20, cx=.46, cup=.02, cr=20)), (15.4, dict(sk=0)), (17.8, dict(sk=1)),
        (16.2, dict(ax=-.50, aup=-.08, ar=-10, al=0)), (18.2, dict(ax=-.16, aup=.40, ar=0, al=.3), "o"),
        (16, dict(bx=.54, bup=-.04, br=24)), (16.6, dict(bx=.54, bup=-.04, br=24, bl=0)), (18.8, dict(bx=-.06, bup=.52, br=-6, bl=.3), "o"),
        (17, dict(cx=.48, cup=-.06, cr=22, cl=0)), (19.8, dict(cx=.22, cup=.56, cr=26, cl=.25), "o"),
        (19.6, dict(hup=.28, hb=-.40, st=.14, up=.11, ho=12, wf=4, wx=.22, wup=.10, wb=8, hr=0)),
        # desce balancando
        (20.8, dict(ax=-.14, aup=.40, al=.2, bx=-.05, bup=.52, br=-6, bl=.2)), (22.4, dict(cx=.18, cup=.60, cr=34, cl=.1)),
        (24, dict(hup=-.08, hb=.12, ho=26, st=-.06, up=-.05, hr=-9, wf=-10, wx=.04, wup=0, wb=0)),
        (24, dict(ax=0, aup=0, ar=0, al=0), "y"), (25.4, dict(bx=0, bup=0, br=0, bl=0), "y"),
        (27.5, dict(hup=.03, hb=0, ho=17, st=.02, up=.02, hr=6, wf=4, wx=0)), (31, dict(hup=0, hr=-4, st=0, up=0, wf=0, ho=9)),
        # o preguicoso cai do lado errado, entre os outros dois; os tres se olham; ele salta por cima do regente para o lugar
        (28, dict(cx=-.61, cup=.12, cr=-58, cl=0), "y"),
        (27.4, dict(ax=0, ar=0, bx=0, br=0)), (28.8, dict(ax=-.07, ar=-14, bx=.08, br=14), "o"),
        (32, dict(cx=-.61, cup=.12, cr=-58, ax=-.07, ar=-14, bx=.08, br=14, ho=8, hr=-5)),
        (32.8, dict(cup=.06, cx=-.61, cr=-58)), (34.6, dict(cx=-.46, cup=.62, cr=-46)), (35.8, dict(cx=-.16, cup=.66, cr=-20)), (37.6, dict(cx=.05, cup=.02, cr=8), "y"),
        (33.4, dict(bup=0, bl=0, br=14, bx=.08)), (35.2, dict(bup=-.05, bl=-.35, br=4, bx=.02)), (37.6, dict(bup=.02, bl=.05, br=-2, bx=0)), (36, dict(ax=0, ar=0, ho=11, hr=-3)), (38.6, dict(br=0, bup=0, bl=0, hr=0, ho=None)), (40, dict(cx=0, cup=0, cr=0)),
        (43, dict(REST)),
    ],
}
