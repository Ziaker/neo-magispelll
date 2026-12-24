"""Perdeu: o golpe apaga a estrela, que cai desmaiada em cima da aba. O tentaculo a cutuca, espera, cutuca mais forte;
ela acorda, ele a levanta pela ponta, e os dois encaram, ofendidos."""

CLIP = {
    "n": 72, "drag": .8,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
        # o golpe: a base vai primeiro, a copa fica para tras
        (2, dict(x=-.26, up=.02, z=-.6, roll=-14, yaw=-12, pitch=-12, st=-.14, m=.30, sm=-.4, lean=5, c1=4, c2=2, c3=-16, wa=0)),
        (6, dict(x=-.38, up=-.10, z=-.9, roll=-19, yaw=-14, pitch=-14, st=-.10, m=.16, sm=-.6, lean=-6, c1=-10, c2=0, c3=0)),
        (12, dict(x=-.22, up=-.12, z=-.5, roll=-9, yaw=-7, pitch=2, st=-.12, m=-.10, sm=-.8, lean=4, c1=10, c2=16, c3=0, wa=.3, fr=0)),
        # a aba cede quando ela cai em cima
        (14.2, dict(fr=-.16)), (17, dict(fr=0)), (18.8, dict(fr=-.06)), (21, dict(fr=0)),
        # nota a estrela caida
        (20, dict(x=-.04, up=-.05, z=-.1, roll=2, yaw=3, pitch=4, st=-.03, m=0, sm=-.6, lean=3, c1=4, c2=-14, c3=18, ln=.02, wa=.4)),
        # arma, cutuca, recolhe
        (24.4, dict(roll=2, pitch=4, lean=1, c1=0, c2=-34, c3=36, ln=.03, aim=0, ox=.13, ou=.20)),
        (26.8, dict(aim=1, roll=11, x=.05, st=.03, lean=4, c1=2, c2=-16, c3=0, ln=.12), "i"),
        (29, dict(aim=0, roll=5, x=.01, st=0, lean=2, c1=0, c2=-28, c3=26, ln=.03)),
        # espera... nada
        (32.4, dict(roll=6, pitch=7, lean=4, c1=4, c2=-20, c3=22, sm=-.5)),
        # arma mais alto, cutuca com forca
        (35.4, dict(aim=0, roll=-2, lean=-3, c1=-4, c2=-50, c3=40, ln=.06, st=.03)),
        (37.4, dict(aim=1, roll=14, x=.08, lean=4, c1=2, c2=-14, c3=-4, st=.03, ln=.14), "i"),
        (39.6, dict(aim=0, roll=5, x=.02, lean=2, c1=0, c2=-30, c3=26, st=0, ln=.03, sm=-.3)),
        # ela acorda; ele a levanta pela ponta
        (43.6, dict(aim=0, roll=5, pitch=5, c2=-22, c3=16, ox=.02, ou=.22)),
        (46.4, dict(aim=1, roll=11, x=.05, sm=-.1, up=-.03, ln=.12)),
        (52, dict(aim=1, up=.05, roll=0, pitch=0, x=0, z=0, st=.05, lean=0, sm=0, yaw=0, ox=-.16, ou=.13, ln=.05, c1=0, c2=-24, c3=20)),
        (54, dict(aim=0)),
        # junta e estala: encaram, ofendidos
        (55.4, dict(z=-.2, up=-.06, st=-.10, roll=4, sm=-.5, c2=-6, c3=24, m=-.04)),
        (58, dict(z=.70, up=.05, st=.09, roll=-6, yaw=-4, pitch=13, sm=-1.25, sneer=1, m=-.12, lean=4, c1=2, c2=-14, c3=44, ln=.03, wa=.2, sh=0), "o"),
        (59, dict(sh=.35)), (63, dict(z=.66, up=.04, st=.07, roll=-6, pitch=12, sm=-1.2, sneer=1, sh=.35, c2=-14, c3=42)), (64.5, dict(sh=0)),
        (72, {**dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0), "sneer": 0}),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # arremessada para cima, rodando
        (3, dict(x=1.38, up=.86, spin=70, arm=-6, z=.2, sq=.06)),
        (7.5, dict(x=1.40, up=1.30, spin=170, arm=-10)),
        # cai deitada na aba, quica e fica: desmaiada
        (14, dict(x=.78, up=-.42, spin=315, sq=-.20, arm=-12, z=.05), "y"),
        (12.6, dict(gr=0, hx=-.31, hu=.15)), (14, dict(gr=1, hu=.15)),
        (16.4, dict(hu=.36, spin=300, sq=.02), "y"), (18.8, dict(hu=.15, spin=315, sq=-.24, arm=-14), "y"),
        # primeira cutucada: so balanca
        (26.8, dict(spin=315, hx=-.31)), (28, dict(spin=299, hx=-.31, sq=-.16), "o"), (31, dict(spin=315, hx=-.29, sq=-.24)),
        # segunda: pula do lugar
        (37.4, dict(spin=315, hx=-.29, hu=.15)), (39.2, dict(hu=.40, spin=280, sq=.06, arm=0, hx=-.24), "o"), (41.4, dict(hu=.17, spin=318, sq=-.18), "y"),
        # acorda num arrepio
        (42.6, dict(spin=338, sq=-.02, arm=8)), (43.8, dict(spin=314, arm=-6)), (45, dict(spin=340, arm=6, hu=.20)),
        (46.4, dict(gr=1, x=1.02, up=-.36, spin=330, sq=0)), (48, dict(gr=0)),
        # de pe
        (52, dict(x=1.14, up=.32, spin=360, sq=.06, arm=4, z=.2)),
        (55.4, dict(x=1.12, up=.18, sq=-.16, arm=-4, z=0)),
        # incha e encara
        (58.4, dict(x=1.26, up=.34, spin=350, pop=.12, arm=12, sq=.04, z=.45), "o"),
        (63, dict(x=1.25, up=.33, spin=350, pop=.11, arm=11, z=.42)),
        (72, {**dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0), "spin": 360}),
    ],
}
