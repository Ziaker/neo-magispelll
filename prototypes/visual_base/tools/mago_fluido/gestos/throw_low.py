"""Lancar 1, cuspe: enche as bochechas, segura tremendo, e cospe a carta rasante para a esquerda. O tranco joga o chapeu
para tras e o sopro leva a estrela."""


def _card(t, c):
    if t < 9.6:
        return None
    m, u = c["mouth"], (t - 9.6) / 3.4
    # sai de dentro da boca (atras do labio) e ja vai rasante, ganhando velocidade
    return (m[0] - .02 - 1.36 * u ** 1.4, m[1] + .05 - .16 * u ** 2, c["body"][2] - .04 + (0 if u < .42 else .12 + 1.5 * (u - .42) ** 1.4), -84 + 70 * u ** 1.5)


CLIP = {
    "n": 42, "release": 13, "land": (-1.2, 26), "card": _card,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
        # puxa o ar: recua, achata e a copa incha dos dois lados
        (5, dict(x=.11, up=.03, roll=5, yaw=5, st=.04, puff=.26, m=.10, sm=-.1, lean=2, c1=2, c2=-24, c3=36, ln=.04, wa=.3)),
        (7, dict(sh=0)), (9, dict(x=.20, up=-.08, z=-.15, roll=10, yaw=9, pitch=-6, st=-.10, puff=.66, m=-.06, sm=-.55, lean=3, c1=4, c2=-24, c3=52, ln=.04, sh=1.1)), (10, dict(sh=0)),
        # cospe
        (11.5, dict(m=.62, puff=.06, st=.06, sm=.1)),
        (13, dict(x=-.24, up=.02, z=.34, roll=-11, yaw=-13, pitch=11, st=.11, puff=-.08, m=.58, lean=-8, c1=-14, c2=-34, c3=14, ln=.10, jaw=5, fr=-.12, fl=.08)),
        # tranco: a boca bate mole, ele volta de soco e o tentaculo passa por cima
        (15.6, dict(x=.15, up=.02, z=-.05, roll=6, yaw=5, pitch=0, st=-.10, m=.08, jaw=0, fr=0, fl=0, puff=0, sm=-.2, lean=2, c1=-6, c2=-56, c3=0, ln=.14)),
        (18, dict(m=.26, x=.12, up=-.04, roll=4, st=-.03, c1=0, c2=-30, c3=16, wa=.5)),
        (22.5, dict(x=-.03, up=.03, z=0, roll=-3, yaw=-1, pitch=-1, m=.03, st=.04, sm=.3, lean=-2, c1=-3, c2=-18, c3=34, ln=.04)),
        # sorrisinho torto, de canto
        (28, dict(x=.03, up=.05, roll=5, yaw=2, pitch=2, st=.05, m=.05, sm=.75, jaw=-6, fr=.09, lean=2, c1=0, c2=-20, c3=22, ln=.03, wa=.8)),
        (32.5, dict(up=.02, roll=5, st=.01, sm=.75, jaw=-6, fr=.08, c2=-8, c3=26, ln=.01)),
        (42, {**dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0), "fr": 0}),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # percebe o sopro vindo e se encolhe, ja afastada
        (6, dict(x=1.54, up=.26, spin=12, sq=-.12, arm=-10, z=.05)),
        (11.6, dict(x=1.72, up=.22, spin=20, sq=-.24, arm=-14)),
        # o sopro a arremessa; so depois ela flutua
        (14.4, dict(x=2.08, up=.82, spin=96, sq=.12, arm=10), "o"),
        (20, dict(x=1.96, up=1.42, spin=200, sq=0, arm=10)),
        (26, dict(x=1.70, up=1.02, spin=310, arm=4)),
        (30.5, dict(x=1.40, up=.36, spin=356)),
        (34.5, dict(x=1.10, up=.15, spin=364, sq=-.12, arm=-6)),
        (42, {**dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0), "spin": 360}),
    ],
}
