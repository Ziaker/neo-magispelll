"""Lancar 1, a bandeja: a asa esquerda vira bandeja de mordomo com a carta em pe em cima; ele recua para a direita, de olho
fechado, com desdem, e num golpe seco serve a carta para a esquerda. Os tracos vao no vento dela; no fim, uma mesura."""
import math

from corpo import REST, curve

ONDE = [(1, .50, "c"), (4, .62, "c"), (9.5, .58, "c"), (11.6, .60, "c"), (13, .84, "i")]              # onde ela pisa, da raiz a ponta
TOMBA = [(1, 10, "c"), (4, -7, "c"), (6, 6, "c"), (8.4, -4, "c"), (10.6, 1, "c"), (13, 34, "i")]


def _card(t, p):
    if t < 1.2:
        return None
    tip, elb = p["tipl"], p["elbl"]
    slope = p["angl"] + 90
    k, a = float(curve(ONDE, [t])[0]), slope * .6 + float(curve(TOMBA, [t])[0])
    # em pe na borda de cima da asa: tombada, ela gira sobre a quina e nao entra na bandeja; as penas passam um dedo na frente
    foot, r, n, up = elb + (tip - elb) * k, math.radians(a), math.radians(slope), .31 * abs(math.sin(math.radians(a - slope)))
    return (foot[0] + math.sin(r) * .44 + math.sin(n) * up, foot[1] + math.cos(r) * .44 + math.cos(n) * up,
            foot[2] - .10 + .14 * max(0, t - 12), a, min(1, (t - 1.2) / 2.6))


CLIP = {
    "n": 42, "release": 13, "land": (-1.2, 26), "card": _card,
    "keys": [
        (0, dict(REST)),
        # estende a bandeja; a aureola confere a carta com o canto do olho
        (1.2, dict(lf=6, lup=-.05, x=.04)),
        (3.8, dict(lf=-46, lx=.10, lup=0, ls=.35, lb=10, x=0, roll=-2, ho=27, hy=-16, hr=-5, hx=-.04, rf=7), "o"),
        (3, dict(ar=0, aup=0)), (4.4, dict(ar=-10, aup=.05)),
        # recua e arma, de olho fechado: desdem
        (5.4, dict(x=0, roll=-2, up=0, lf=-46, lx=.10, lup=0, lb=10, ho=27, hy=-16, hr=-5, hx=-.04, hb=0, sg=0, rf=7, rx=0, rb=0, ar=-10, aup=.05, br=0, cr=0)),
        (7.6, dict(ho=1.5, hy=0, hb=-.11)),
        (9.4, dict(x=.40, roll=12, up=.03, lx=-.05, lup=.10, lb=14, hr=8, hx=.05, sg=.05, rf=-20, rx=.10, rb=-10, ar=13, br=14, cr=16, aup=0)),
        (10.8, dict(x=.46, roll=13.5, up=.04, lf=-44, lx=-.08, lup=.12, hr=10, ho=1.5, hb=-.12, sg=.05, rf=-26, rx=.06, rb=-12, ls=.35, sh=0)),
        # o golpe: o corpo puxa, a asa varre, a carta sai rasante
        (11, dict(x=.46, roll=13.5, up=.04)), (14.2, dict(x=-.12, up=-.08, roll=-13)),
        (11.2, dict(lf=-44, lx=-.08, lup=.12, lb=14)), (14.4, dict(lf=-46, lx=.14, lup=-.03, lb=0)),
        (12, dict(ar=13, br=14, cr=16, ax=0, bx=0, cx=0, aup=0, hy=0, ho=1.5, hb=-.12)),
        (14, dict(ho=34, hy=-10, hb=0, hr=-6, hx=0, sg=.03, rf=8, rx=.16, rb=20, rup=.05), "o"),
        (14.6, dict(ar=-24, ax=-.16, aup=-.05)), (15.2, dict(br=-36, bx=-.17)), (16, dict(cr=-48, cx=-.12)),
        # segura, servida
        (19.4, dict(x=-.13, up=-.06, roll=-12, lf=-37, lx=.14, lup=-.02, lb=22, ls=.33, ho=32, hy=-10, hr=-5, sg=.03, rf=6, rx=.15, rb=16, rup=.05,
                    ar=-22, ax=-.15, aup=-.04, br=-33, bx=-.15, cr=-42, cx=-.10)),
        # se apruma, impecavel
        (24, dict(x=.02, up=.06, roll=1, st=.05, lf=6, lx=.02, lup=.02, lb=0, ls=.10, ho=17, hy=0, hr=0, rf=6, rx=.03, rb=0, rup=.02, wf=0, wx=0, wb=0, wup=0,
                  ar=0, ax=0, aup=.03, br=0, bx=0, bup=.04, hup=.02, hb=0)),
        (25.2, dict(cr=0, cx=0, cup=.03)),
        # a mesura: os tres se dobram em fila, as asas abrem como saia
        (25, dict(up=.06, st=.05, hup=.02, ho=17, hb=0, ar=0, br=0, aup=.03, bup=.04, sg=.03)), (26.6, dict(cr=0, cx=0, cup=.03)),
        (29, dict(up=-.16, st=-.08, x=0, roll=0, hup=-.10, ho=3, hb=.27, lf=0, lx=0, lup=0, ls=.05, rf=0, rx=0, rup=0, wf=-52, wx=.14, wup=-.03, wb=16, sg=.11,
                  ar=-38, ax=-.10, aup=-.03, br=-60, bx=-.16, bup=-.12)),
        (30.4, dict(cr=-92, cx=-.20, cup=0)),
        (33.4, dict(up=-.16, st=-.08, hup=-.10, ho=3, hb=.27, wf=-52, wx=.14, wup=-.03, wb=16, sg=.11, ar=-38, ax=-.10, aup=-.03, br=-60, bx=-.16, bup=-.12, ls=.05)),
        (37, dict(cr=-92, cx=-.20, cup=0)),
        (38, dict(up=.02, st=.02, hup=0, ho=None, hb=0, wf=5, wx=0, wup=0, wb=0, sg=0, ar=0, ax=0, aup=0, br=0, bx=0, bup=0, ls=0)),
        (40, dict(cr=6, cx=0, cup=.02)),
        (42, dict(REST)),
    ],
}
