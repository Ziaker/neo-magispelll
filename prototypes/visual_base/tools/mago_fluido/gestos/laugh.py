"""Venceu: segura o riso, estoura numa gargalhada, engata duas curtas, toma folego e solta outra, chicoteando a cauda
para o alto. A estrela da estrelinhas do lado, no mesmo compasso, pousa na ponta dele e os dois comemoram."""

HA = [(13.5, 1.0, 1), (19.5, .80, -1), (24, .66, 1), (31.5, 1.0, -1), (38, .62, 1)]     # pico de cada gargalhada, forca, lado
GAP = [b[0] - a[0] for a, b in zip(HA, HA[1:])] + [6]
LOW = [f + min(3.2, .52 * g) for (f, _, _), g in zip(HA, GAP)]                         # vale depois de cada uma


def laughs():
    out = []
    for (f, a, s), lo in zip(HA, LOW):
        out += [
            (f, dict(m=.16 + .56 * a, st=.10 * a, sm=.55)),
            (f + .8, dict(up=.05 + .10 * a, roll=8 * a * s, x=.07 * a * s, pitch=-10 * a, lean=5 * a * s, jaw=-3 * s * a)),
            (lo, dict(m=.14, st=-.09 * a, sm=.7)),
            (lo + .8, dict(up=-.03, roll=1.5 * s, x=.01 * s, pitch=-3 * a, lean=1 * s)),
        ]
    return out


def whips():
    """A cauda e jogada para o alto na gargalhada e enrola macia no vale, sempre longe da aba."""
    out = []
    for (f, a, s), lo in zip(HA, LOW):
        out += [(f + 1.2, dict(c1=-8 * a, c2=-26 - 34 * a, c3=6 - 34 * a, ln=.04 + .12 * a)), (lo + 1.4, dict(c1=2, c2=-14, c3=26, ln=.02))]
    return out


def hops():
    """Uma estrelinha por gargalhada, de um lado para o outro: impulso, meia volta no ar, pouso."""
    out = []
    for i, ((f, a, s), lo) in enumerate(zip(HA, LOW)):
        out += [((f + lo) / 2 - .4, dict(up=.70 + 1.0 * a, sq=.10, arm=10), "y"),
                (lo + .9, dict(up=.42, sq=-.20, arm=-8), "y"),
                (lo + .9, dict(x=(1.62, 1.96)[i % 2 == 0], spin=-180 * (i + 1)))]
    return out


CLIP = {
    "n": 68, "drag": .7,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
        # segura o riso: labios apertados, inchando, tremendo cada vez mais
        (4, dict(up=-.05, st=-.08, sm=.3, puff=.12, pitch=4, sh=.4, c2=-10, c3=16, wa=.4, m=-.04)),
        (9.5, dict(up=-.10, st=-.19, sm=.15, puff=.32, pitch=6, sh=1.3, c1=4, c2=-14, c3=24, m=-.12)),
        (11.5, dict(sh=0, m=-.10, puff=.26)), (13.5, dict(puff=0)),
        *laughs(), *whips(),
        # toma folego antes da grande
        (28.6, dict(st=-.13, up=-.07, m=.10, puff=.12, c3=32, pitch=3, roll=2)), (31.5, dict(puff=0)),
        # oferece a ponta da cauda
        (44, dict(m=.18, sm=.7, up=.02, roll=0, x=0, pitch=-2, st=.03, lean=0, jaw=0, c1=0, c2=-30, c3=20, ln=.06, grab=0, wx=1.00, wu=1.30)),
        (47.6, dict(grab=1, wu=1.34)),
        # a estrela pousa: ele cede com o peso e joga os dois para cima
        (49.6, dict(up=-.09, st=-.11, sm=.6, m=.06, wu=1.14)),
        (53, dict(up=.10, st=.11, m=.38, sm=.9, roll=3, pitch=-6, wu=1.52, wx=1.04)),
        (56, dict(up=.02, st=.01, m=.22, wu=1.34, grab=1)),
        (59, dict(up=-.03, st=-.04, m=.05, sm=.7, roll=0, pitch=0, grab=0, c1=0, c2=-10, c3=20, ln=0)),
        (63, dict(up=.01, st=.02, sm=.3)),
        (68, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        (5, dict(x=1.36, up=.14, sq=-.16, arm=-10, spin=-6)),
        (11.5, dict(x=1.62, up=.10, sq=-.26, arm=-14, spin=8)),
        *hops(),
        # salta para a ponta da cauda
        (45, dict(x=1.46, up=2.10, sq=.08, arm=10), "y"),
        (48, dict(x=1.00, up=1.59, spin=-1080, sq=0, arm=0, hold=0, hx=0, hu=.25), "y"),
        (48.6, dict(hold=1)),
        (49.8, dict(sq=-.26, arm=-10)), (53, dict(sq=.12, arm=18, pop=.24, x=1.02, up=1.74)),
        (55.6, dict(hold=1, x=1.04, up=1.68, pop=.12, sq=-.08)),
        # e volta para o lugar
        (56.8, dict(hold=0)), (57.6, dict(x=1.16, up=1.76, sq=.06, arm=6), "y"),
        (63, dict(x=1.05, up=.19, sq=-.14, arm=0, pop=0), "y"),
        (68, {**dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0), "spin": -1080}),
    ],
}
