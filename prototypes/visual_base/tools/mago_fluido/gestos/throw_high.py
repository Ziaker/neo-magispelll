"""Lancar 3, tapa: a boca joga a carta para o alto com a estrela surfando nela; a estrela pula fora
e o tentaculo, armado la em cima, desce um tapa na carta."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from motor import curve  # noqa: E402

P = {"x": [(3.6, -.16, "c"), (5, -.80, "c"), (6.2, -1.10, "c"), (9, -1.22, "c"), (12.5, -1.18, "c"), (13.6, -1.18, "c"), (15, -1.56, "c")],
     "u": [(3.6, -.62, "c"), (5, -.46, "c"), (6.2, .16, "c"), (9, 1.10, "c"), (12.5, 1.46, "c"), (13.6, 1.44, "c"), (15, .40, "c")],
     "a": [(3.6, -84, "c"), (6, -98, "c"), (9, -92, "c"), (12.5, -84, "c"), (13.6, -84, "c"), (15, -136, "c")],
     "z": [(3.6, -.05, "c"), (4.6, -.05, "l"), (4.8, .12, "l"), (8, .10, "c"), (11, -.10, "c"), (15, -.06, "c")]}


def _card(t, c):
    if t < 3.6:
        return None
    return tuple(float(curve(P[k], [t])[0]) for k in ("x", "u", "z", "a"))


CLIP = {
    "n": 43, "release": 15, "land": (-.9, -22), "card": _card, "drag": .6,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
        # agacha e cospe para cima
        (2.6, dict(up=-.09, st=-.14, roll=5, x=.06, m=.04, puff=.16, lean=2, c1=2, c2=-16, c3=34, wa=.2)),
        (5, dict(up=.09, st=.10, roll=-10, x=-.04, m=.56, puff=-.04, sm=.3, lean=-3, c1=2, c2=-40, c3=30, ln=.07, pitch=-6, jaw=5, fr=-.10, fl=.06)),
        # arma o tapa la no alto, a direita da carta
        (10, dict(up=.03, st=.10, roll=0, x=.06, m=.06, puff=0, sm=.1, pitch=-6, lean=4, c1=8, c2=-56, c3=-20, ln=.22, grab=0, wx=-.72, wu=2.14, stiff=.8, jaw=0, fr=0, fl=0)),
        # recua a ponta para a direita ate o ultimo instante
        (12.5, dict(roll=7, x=.12, st=.12, m=0, ln=.26, up=.06, lean=6, c1=12, c2=-34, c3=-4, grab=0, stiff=1.4)),
        # o tapa
        (13.8, dict(grab=1, wx=-1.06, wu=1.78, roll=-4), "i"),
        (15, dict(wx=-1.42, wu=.92, roll=-13, x=-.10, up=.05, z=.20, pitch=10, st=-.05, lean=-8, c1=-14, c2=-90, c3=-110, ln=.26, stiff=1.0, sm=-.3, m=.05)),
        (17.5, dict(grab=0, wx=-1.30, wu=.2)),
        (19, dict(roll=-13, x=-.10, up=-.11, z=.12, pitch=7, st=-.09, lean=-6, c1=-16, c2=-66, c3=-70, ln=.12, stiff=0, wa=.4, sm=.3, m=0)),
        (25, dict(roll=5, x=.03, up=.05, z=0, pitch=-1, st=.06, lean=3, c1=2, c2=-26, c3=28, ln=.03, sm=.8, m=.04)),
        # risadinha em dois tempos
        (28.6, dict(roll=2, up=-.01, st=-.04, m=.02, c2=-6, c3=22)), (31.2, dict(x=0, up=.05, st=.05, m=.17, lean=0, c1=0, c2=-20, c3=12, ln=.02, sm=.8, wa=.8)),
        (33.8, dict(up=-.01, st=-.04, m=.02, c2=-4, c3=18)), (36, dict(up=.01, st=.01, m=.05, sm=.6)),
        (43, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        (2.2, dict(x=1.10, up=.10, sq=-.20, spin=-8, arm=-10)),
        # salta por cima de tudo e pousa na beirada da carta
        (3.9, dict(x=1.02, up=1.40, sq=.12, spin=-24, z=.1, arm=6)),
        (5.4, dict(x=.42, up=2.26, spin=-54, z=.2)),
        (6.9, dict(x=-.50, up=2.28, spin=-80)),
        (8.4, dict(x=-1.10, up=1.58, sq=.02, spin=-90, z=.26)),
        (9.4, dict(x=-1.22, up=1.72, sq=-.18, spin=-90, arm=-6)),
        (10.6, dict(x=-1.20, up=1.90, sq=-.10, spin=-90, arm=8)),
        # pula fora antes do tapa e da uma pirueta
        (12.4, dict(x=-.96, up=2.40, sq=.14, spin=-40, arm=8), "o"),
        (15, dict(x=-.22, up=2.46, sq=.06, spin=30, z=.2)),
        (19, dict(x=.70, up=2.28, sq=0, spin=170)),
        (24, dict(x=1.50, up=1.20, spin=310, z=.05)),
        (28, dict(x=1.42, up=.42, spin=356)),
        (32, dict(x=1.12, up=.14, spin=364, sq=-.14, arm=-8, z=0)),
        (36, dict(x=1.02, up=.29, spin=358, sq=.04, arm=4)),
        (43, {**dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0), "spin": 360}),
    ],
}
