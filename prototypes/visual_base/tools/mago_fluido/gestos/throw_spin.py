"""Lancar 2, chicote: o tentaculo mergulha atras da copa, puxa a carta de la, arma para a esquerda e estala para a direita.
A estrela se agarra na aba e e sacudida junto."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from motor import curve, smooth  # noqa: E402

A = [(4, -70, "c"), (7.5, -40, "c"), (10.5, -34, "c"), (12.6, 20, "c"), (14, 84, "c")]


def _card(t, c):
    if t < 4.6:
        return None
    a = float(curve(A, [t])[0])
    # nasce atras da copa e sai de la puxada pela ponta
    w = float(smooth((t - 5) / 2.6))
    b, p = c["body"], c["tip"]
    x, u = (b[0] - .16) * (1 - w) + p[0] * w, (b[1] + .16) * (1 - w) + p[1] * w
    z = -.30 if t < 8 else min(.30, -.30 + (t - 8) * .30)
    return (x, u, b[2] + z, a)


CLIP = {
    "n": 42, "release": 14, "land": (1.7, 30), "card": _card, "drag": .7,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
        # se encolhe para o lado contrario
        (1.8, dict(x=.06, up=-.05, roll=4, st=-.08, c2=6, c3=26, wa=.6, sm=0)),
        # mergulha a ponta atras da copa
        (5.4, dict(x=.05, up=.01, roll=3, yaw=4, st=.03, lean=0, c1=-22, c2=-112, c3=-104, ln=.10, wa=.2, stiff=.6, sm=-.2)),
        # puxa a carta e arma, afundando cada vez mais
        (10.6, dict(x=-.26, up=-.06, z=-.10, roll=-19, yaw=-15, pitch=-4, st=-.07, lean=-10, c1=-22, c2=-66, c3=-26, ln=.12, sm=-.5, jaw=-5, stiff=.4)),
        # estala: primeiro o corpo, depois a raiz, por ultimo a ponta
        (13, dict(x=-.10, up=.05, z=.10, roll=4, yaw=6, pitch=6, st=.05, lean=4, c1=0, c2=-52, c3=-30, ln=.12)),
        (15.6, dict(x=.02, up=.02, z=.16, roll=14, yaw=14, pitch=9, st=.03, lean=7, c1=12, c2=-26, c3=-22, ln=.10, sm=-.2, jaw=4, stiff=.2)),
        (18.6, dict(x=.13, up=-.05, z=.08, roll=15, yaw=12, pitch=6, st=-.06, lean=4, c1=2, c2=-26, c3=10, ln=.07, wa=.4, stiff=0)),
        (23.5, dict(x=-.03, up=.02, z=0, roll=-4, yaw=-2, pitch=-1, st=.03, lean=-3, c1=-6, c2=-26, c3=26, ln=.04, sm=.4, jaw=0, m=0)),
        # risadinha em dois tempos
        (27.5, dict(x=.02, up=.05, roll=3, yaw=1, pitch=-2, st=.05, lean=1, c1=1, c2=-22, c3=12, ln=.03, sm=.8, m=.16, wa=.8)),
        (30, dict(up=-.01, st=-.04, m=.02, c2=-6, c3=20)), (32.6, dict(up=.03, st=.03, m=.11, roll=2, c2=-16, c3=12, ln=.01)), (35.2, dict(up=-.01, st=-.02, m=0, sm=.7, c2=-4, c3=14)),
        (42, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # agarra a ponta direita da aba com um braco
        (4, dict(x=1.24, up=-.12, spin=10, sq=.08, gr=0, hx=.10, hu=.19, z=.05)),
        (7, dict(gr=1, spin=-8, arm=10)),
        (10.6, dict(spin=-30, sq=.04, hx=.06, hu=.20)),
        (13, dict(spin=-6, sq=.10, hx=-.02, hu=.24)),
        (15.6, dict(spin=40, sq=.16, hx=.25, hu=.02)),
        (18.6, dict(spin=58, hx=.15, hu=-.19, gr=1)),
        # larga, tonta, e volta por fora
        (23, dict(x=1.56, up=-.16, gr=0, spin=22, sq=0, arm=0)),
        (28, dict(x=1.42, up=.24, spin=-12, arm=8)),
        (33, dict(x=1.12, up=.17, spin=6, sq=-.08, arm=0)),
        (42, {**dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0), "hx": .15, "hu": .10}),
    ],
}
