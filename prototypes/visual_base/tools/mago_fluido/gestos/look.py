"""Pensando, em laco de 4 s: debrucado na mesa, de boca torta, ele tamborila o tentaculo na aba enquanto a estrela anda
de um lado para o outro. Ela acha que teve a ideia, ele se anima, ela repensa, murcha, e os dois voltam a pensar."""

POSE = dict(x=0, up=-.04, z=.25, roll=3, yaw=-3, pitch=10, m=0, sm=-.35, jaw=-6, jx=.05, st=-.02, lean=5, c1=0, c2=-14, c3=22, ln=.04, wa=.7, tap=0,
            tx=1.12, tu=-.06, fr=0, aim=0)


def steps(a, b, x0, x1, every=5):
    """Passinhos: um pulo curto por passo, trocando a perna e o balanco."""
    out, n = [], round((b - a) / every)
    floor = lambda x: -.43 + .17 * (x / 1.16) ** 2          # em pe na aba, que sobe para as pontas
    for k in range(n):
        f = a + k * every
        x = x0 + (x1 - x0) * (k + .5) / n
        s = 1 if k % 2 else -1
        out += [(f + every * .45, dict(x=x, up=floor(x) + .15, spin=11 * s, leg=16 * s, sq=.10)), (f + every, dict(up=floor(x + (x1 - x0) * .5 / n), spin=-3 * s, leg=0, sq=-.12))]
    return out


CLIP = {
    "loop": True, "n": 120, "hover": 2, "waves": 4,
    "keys": [
        (0, POSE),
        # tamborila: dois toques juntos, um solto e mais um, cada um empurra a ponta da aba
        (12, dict(tap=0, wa=.6)),
        (19, dict(tap=1, tx=1.16, tu=.06, wa=.2, lean=1, ln=.10)),
        (20.5, dict(fr=.12)), (23, dict(tx=1.05, tu=-.35, fr=.12), "i"), (24.6, dict(fr=.02)), (26.6, dict(tx=1.16, tu=-.02, fr=.12)),
        (29.4, dict(tx=1.05, tu=-.35, fr=.12), "i"), (31, dict(fr=.02)), (35.4, dict(tx=1.20, tu=.16, fr=.12)),
        (39.6, dict(tx=1.05, tu=-.35, fr=.12, roll=5), "i"), (41.2, dict(fr=0)), (44.6, dict(tx=1.16, tu=0, fr=.10)),
        (47.6, dict(tx=1.05, tu=-.35, fr=.10), "i"), (49.2, dict(fr=.02)), (52.5, dict(tap=1, tx=1.14, tu=.02, fr=0)),
        (62, dict(tap=0, tx=1.14, tu=.34, c1=0, lean=5, ln=.04, roll=2, pitch=12, jaw=-7, wa=.6)),
        # a estrela pula com a ideia: ele levanta, esperancoso
        (72, dict(pitch=11, up=-.06, st=-.05, sm=-.35, jaw=-6, z=.25, lean=4, c2=-14, c3=22, yaw=-3, m=0, aim=0)),
        (81, dict(pitch=-5, up=.09, st=.09, sm=.55, jaw=1, jx=0, z=.10, roll=5, yaw=6, lean=9, c1=6, c2=-44, c3=40, ln=.12, m=.13, aim=0, wa=.8)),
        (90, dict(pitch=-3, up=.07, st=.06, sm=.5, m=.08, roll=6, aim=.2, ln=.10)),
        # ela desiste, ele suspira
        (99, dict(up=.02, sm=-.1, m=.07, aim=0, st=.02, c2=-20, c3=30, pitch=4)),
        (109, dict(pitch=12, up=-.07, st=-.07, sm=-.45, jaw=-7, jx=.05, roll=2, m=0, z=.25, c1=2, c2=-6, c3=14, ln=.02, lean=5, yaw=-3)),
        (120, POSE),
    ],
    "star": [
        (0, dict(x=.98, up=-.31, z=.35, spin=0, flip=0, arm=-6, hi=0, leg=0, sq=-.08, pop=0)),
        *steps(3, 38, .92, -.88),
        # para, coca a cabeca e vira
        (42, dict(x=-.93, up=-.30, spin=-10, sq=-.06, arm=0)), (44.6, dict(spin=-30, sq=.10, up=-.23)), (47.2, dict(spin=-6, sq=-.08, up=-.31)), (49.8, dict(spin=-30, sq=.10, up=-.23)), (52.4, dict(spin=-4, sq=-.08, up=-.31)),
        (55, dict(spin=16, sq=.04, up=-.28)), (57.5, dict(spin=0, sq=-.06, up=-.32)),
        *steps(58, 73, -.86, .02),
        # eureca
        (75, dict(x=.20, up=-.48, sq=-.28, arm=-14, pop=-.04, spin=-6)), (78.6, dict(x=1.12, up=.02)),
        (81.6, dict(x=1.62, up=.86, sq=.16, arm=14, pop=.16, spin=14, z=.25)),
        (86, dict(x=1.62, up=1.34, sq=0, arm=16, pop=.26, spin=4, z=.15)),
        (91, dict(x=1.60, up=1.24, arm=12, pop=.18, spin=-4)),
        # repensa: balanca que nao e murcha
        (95, dict(spin=-16, arm=2, pop=.06)), (99, dict(spin=14, x=1.48, up=1.0, pop=0)), (103, dict(spin=-10, arm=-16, sq=-.06, pop=-.06)),
        (112, dict(x=1.34, up=.10, spin=6, arm=-12, sq=.06, z=.30)),
        (120, dict(x=.98, up=-.31, z=.35, spin=0, arm=-6, sq=-.08, pop=0)),
    ],
}
