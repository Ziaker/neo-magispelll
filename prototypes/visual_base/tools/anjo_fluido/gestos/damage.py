"""Receber dano: a pancada vem da frente. Tudo amassa e e jogado para tras; a aureola e arrancada e roda no ar como moeda, os
tracos voam cada um para um lado, as asas viram do avesso. A aureola cai bamboleando como prato na mesa ate as duas asas a
agarrarem, em susto. Os tracos caem de volta: tac, tac... e o c, atrasado e torto. Ela olha feio, ele se endireita."""
import math

from corpo import E0, REST

CAI, PEGA = 12.0, 20.5                                   # a aureola bate na mesa; as asas a agarram


def _prato():
    """Prato que cai na mesa: tomba cada vez menos e cada vez mais depressa."""
    out, f, t = [], 0.0, CAI
    while t < PEGA - .3:
        u = (t - CAI) / (PEGA - CAI)
        a = 1 - .55 * u
        out.append((t, dict(hr=27 * a * math.cos(f), ho=17 + 13 * a * math.sin(f), hx=.07 * a * math.sin(f),
                          rup=-.13 * a * math.cos(f), lup=.13 * a * math.cos(f), rf=-20 * a * math.cos(f), lf=20 * a * math.cos(f))))
        f += .5 * math.tau / (5.2 - 2.6 * u)
        t += .5
    return out


CLIP = {
    "n": 40, "soft": .85,
    "keys": [
        (0, dict(REST)),
        # a pancada: tudo amassa e vai para tras
        (.8, dict(x=.72, up=-.10, z=-2.3, st=-.60, roll=20, sh=0), "l"), (2.4, dict(x=.48, up=.02, z=-1.5, st=-.36, roll=14)), (2, dict(sh=.5)), (4, dict(sh=.4)), (5.5, dict(sh=0)),
        (4.5, dict(x=.40, up=.02, z=-1.3, st=.06, roll=9)), (12, dict(x=.03, up=0, z=0, roll=0, st=0)),
        # a aureola e arrancada e gira como moeda
        (1.4, dict(hup=0, hy=0, ho=E0, hr=0)), (.8, dict(hq=.16), "l"), (3, dict(hq=0)),
        (6.8, dict(hup=.86, hx=.10), "o"), (4, dict(ho=66, hr=10)), (9.5, dict(ho=60, hr=20)),
        (CAI, dict(hup=0, hx=0), "y"), (CAI, dict(hy=720), "l"),
        # bate, a mesa imaginaria devolve um pouco
        (CAI + 1.4, dict(hup=.07)), (CAI + 2.8, dict(hup=0)),
        *_prato(), (CAI - 1.5, dict(rup=0, lup=0, rf=0, lf=0)), (PEGA, dict(rup=0, lup=0, rf=0, lf=0)),
        # os tracos se espalham em tres direcoes
        (.8, dict(sk=1, ax=0, aup=0, ar=0, az=0, bx=0, bup=0, br=0, bz=0, cx=0, cup=0, cr=0, cz=0)), (2, dict(sk=0)),
        (6, dict(ax=-.95, aup=.50, ar=-200, az=.7, bx=-.25, bup=1.15, br=170, bz=1.0, cx=.62, cup=.60, cr=190, cz=.3), "o"),
        (14, dict(ax=-.55, aup=.80, ar=-290, az=.3, bx=0, bup=1.12, br=280, bz=.4, cx=.45, cup=.95, cr=300, cz=.2)),
        # as asas viram do avesso, as penas atrasadas
        (.9, dict(wf=-46, wb=60, wx=.02, wn=0, wk=0), "l"), (4, dict(wf=-26, wk=62, wb=56, wx=.30, wn=30)),
        (7.5, dict(wf=-22, wk=54, wb=44, wx=.36, wn=26)), (10, dict(wk=0, wf=-10, wb=-20, wn=6, wx=.36)),
        # susto: maos ao alto, e agarram
        (13, dict(wf=44, wb=10, wn=24, wx=.44, wup=.06)), (18.5, dict(wf=48, wb=0, wn=22, wx=.44, wt=0, wup=.06)),
        (PEGA, dict(wt=170, wf=20, wx=.20, wn=0, wup=0), "i"),
        (PEGA, dict(hr=0, hx=0, ho=30), "i"), (PEGA + 1.5, dict(ho=30)),
        (PEGA - 2, dict(sg=0)), (PEGA, dict(sg=.10)), (25, dict(sg=.10)), (28, dict(sg=.03)), (37, dict(sg=.03)),
        # tac, tac
        (18, dict(ax=-.10, aup=.70, ar=-310, az=0)), (22, dict(ax=0, aup=0, ar=-360), "y"),
        (19, dict(bup=1.0, br=300, bz=0)), (24, dict(bup=0, br=360), "y"),
        (PEGA + .5, dict(sk=0)), (PEGA + 1.5, dict(sk=1)),
        (24, dict(wt=170, wf=20, wx=.20, ho=E0, wup=0)), (28, dict(wt=0, wf=0, wx=.06)),
        # ... e o c, torto
        (21, dict(cx=.35, cup=.92, cr=310, cz=0)), (27.2, dict(cx=.03, cup=-.03, cr=402), "y"), (30, dict(cx=.02, cup=.07, cr=392)),
        # a aureola olha feio
        (27.6, dict(hr=0, hx=0, ho=E0, hb=0, hy=720, rx=0)), (30, dict(rx=.12)), (35, dict(rx=.10)), (30, dict(hr=15, hx=.06, ho=8, hb=-.03)), (34.2, dict(hr=16, hx=.06, ho=8, hb=-.03)),
        # ele se endireita num pulo
        (33.4, dict(cx=.02, cup=.07, cr=392, cl=0)), (34.6, dict(cx=-.02, cup=.17, cr=345, cl=.2), "o"), (36.6, dict(cx=0, cup=0, cr=360, cl=0)),
        (37, dict(hr=0, hx=0, ho=E0, hb=0)),
        (40, {**REST, "hy": 720, "ar": -360, "br": 360, "cr": 360}),
    ],
}
