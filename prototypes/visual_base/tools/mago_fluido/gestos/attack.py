"""Atacar, quando ganha a batalha: arma o bote, salta para cima de quem olha com a boca escancarada e morde na cara.
Sacode a presa, mastiga duas vezes e engole: o pedaco sobe pelo tentaculo e empurra a estrela para o alto."""

CLIP = {
    "n": 60, "hit": 15.6, "drag": .75,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
        # arma o bote: afunda, recua e enrola a cauda como mola
        (5, dict(ar=.30, up=-.06, z=-.45, roll=5, pitch=-6, st=-.12, sm=.2, x=.05, lean=4, c1=8, c2=-10, c3=26, wa=.2, puff=.06)),
        (9, dict(up=-.16, z=-1.1, roll=8, yaw=5, pitch=-14, st=-.24, puff=.20, m=.14, sm=.5, x=.10, lean=8, c1=18, c2=-26, c3=52, ln=0)),
        # o bote: a boca abre cedo e chega aberta na cara de quem olha
        (12, dict(up=.16, z=1.5, roll=-3, yaw=-3, pitch=0, st=.14, puff=-.04, m=1.0, sm=.3, x=-.02, lean=-4, c1=-6, c2=-58, c3=-10, ln=.07)),
        (14.2, dict(up=.30, z=2.75, m=1.0, st=.02, pitch=8)),
        # a mordida: fecha de uma vez e amassa
        (15.6, dict(up=-.08, z=3.2, roll=-6, pitch=13, m=-.24, st=-.32, sm=.1, puff=.10, ln=-.05, c1=4, c2=-14, c3=26, sh=0), "i"),
        (16.4, dict(sh=.9)), (17.6, dict(st=-.26, up=-.06, m=-.24, z=3.1)), (19.4, dict(sh=0, z=2.95, st=-.03, up=0, puff=0, m=-.22, roll=-7, x=-.06)),
        # sacode a presa
        (21.8, dict(roll=11, x=.16, yaw=9, z=2.7, lean=6, c1=0, c2=-30, c3=20, ln=.05, m=-.22)), (24.6, dict(roll=-11, x=-.16, yaw=-9, lean=-6)), (27.2, dict(roll=6, x=.07, yaw=5, z=2.0, lean=3, pitch=4)),
        # mastiga duas vezes, ja recuando
        (27.2, dict(m=-.18)), (29.4, dict(m=.46, st=.08, sm=.2, x=0, yaw=0, roll=2, z=1.7, pitch=-2)), (31.4, dict(m=-.20, st=-.13, puff=.10, pitch=5, z=1.35)),
        (33.6, dict(m=.34, st=.07, pitch=-2, roll=-2, z=1.0)), (35.6, dict(m=-.18, st=-.12, puff=.12, pitch=4, z=.7)),
        # engole: o caroco sobe da base ate a ponta e empurra a estrela
        (35, dict(gulp=.10, ga=0, lean=0, c1=0, c2=-24, c3=20)),
        (38, dict(gulp=.26, ga=.46, m=-.04, st=-.03, puff=0, sm=.4, roll=0, z=.35, pitch=-3, c2=-40, c3=16, up=.02, ln=.02)),
        (42.5, dict(gulp=.74, ga=.95, st=-.05, z=.10, up=-.02, c2=-38, c3=14, ln=.02, sm=.7)),
        (45.4, dict(gulp=1.0, ga=1.35, st=.15, up=.08, c1=-4, c2=-54, c3=-20, ln=.10)),
        (46.8, dict(ga=0)),
        (48.8, dict(st=-.07, up=-.04, z=0, c1=2, c2=-8, c3=24, ln=0, sm=.8)),
        # acompanha a volta dela
        (52, dict(st=.06, up=.04, roll=-3, c1=0, c2=-28, c3=2, m=.10)), (55.6, dict(st=-.05, up=-.03, roll=3, c2=-4, c3=20, sm=.8, m=0)),
        (60, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # aponta o alvo
        (5, dict(x=1.42, up=.42, spin=-10, sq=-.06, arm=6, z=-.2)),
        (9, dict(x=1.62, up=.24, spin=-22, sq=-.18, arm=-10, z=-.6)),
        # vai junto, por cima
        (14.5, dict(x=1.50, up=1.34, spin=50, sq=.05, arm=5, z=1.5)),
        (20, dict(x=1.50, up=1.76, spin=90, sq=0, arm=6, z=1.7)),
        (25, dict(x=1.60, up=1.54, spin=86, arm=6, z=1.4)),
        (31, dict(x=1.62, up=1.16, spin=40, arm=0, z=.8)),
        # senta na ponta e e lancada pelo caroco
        (37, dict(x=1.30, up=1.80, spin=10, sq=.04, z=.2, hold=0, hx=.02, hu=.25)),
        (41, dict(x=.92, up=1.50, spin=0, sq=-.12, z=.05, hold=1)),
        (45.4, dict(x=.72, up=1.92, sq=-.18, arm=-10, spin=4, hold=1)),
        (46.4, dict(hold=0)),
        (49, dict(x=1.02, up=2.30, sq=.08, arm=10), "o"),
        (55.4, dict(x=1.22, up=.50, spin=350, sq=.04, arm=6, z=0), "y"),
        (57.4, dict(x=1.10, up=.20, sq=-.10, arm=0)),
        (60, {**dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0), "spin": 360}),
    ],
}
