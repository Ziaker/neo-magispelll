"""Parado: o tentaculo ondula, a estrela cutuca, foge por tras e aparece do outro lado; a boca tenta morde-la;
o tentaculo a pesca e a traz de volta."""

CLIP = {
    "profile": "STYLIZED_CARTOON", "loop": True, "n": 181, "waves": 5,
    "keys": [
        (1, "s", dict(x=0, up=0, roll=0, yaw=0, m=0, sm=0, jaw=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0)),
        # respira e percebe o cutucao
        (16, "s", dict(up=.06, st=.05, sm=4, c2=-16, c3=26, ln=.30, wa=18)),
        (30, "s", dict(up=0, st=0, sm=0, c2=2, c3=0, ln=.1, wa=12)),
        (34, "o", dict(c2=-26, c1=-4, c3=22, ln=.3, roll=-4, m=.12, wa=3)),
        (40, "s", dict(c2=-20, c3=14)),
        (46, "o", dict(c2=-38, c1=-8, c3=62, ln=.55, roll=-7, m=.2, up=.05)),
        (56, "s", dict(c2=0, c1=2, c3=0, ln=.2, roll=3, m=0, sm=-8, wa=14, up=0)),
        # procura: o tentaculo vira periscopio
        (72, "s", dict(c1=-9, c2=-34, c3=58, ln=.9, st=.08, roll=4, yaw=10, sm=-4, wa=14, x=.05)),
        (80, "s", dict(c2=-46, c3=50, ln=1.0, lean=-4)),
        (88, "s", dict(c1=-6, c2=-24, c3=62, ln=.9, roll=2, yaw=-4, lean=5, wa=18)),
        # ela aparece a esquerda: susto e bocada
        (98, "s", dict(roll=-6, yaw=-14, m=.16, sm=6, c1=-14, c2=-62, c3=4, ln=.5, lean=-3, x=0, wa=8)),
        (107, "s", dict(roll=8, x=.10, up=.06, m=.72, sm=8, c1=-4, c2=-34, c3=60, ln=.6, wa=4)),
        (111, "i", dict(roll=-15, x=-.16, up=-.05, m=0, sm=0, st=-.10, c2=12, c3=0, ln=.1)),
        (115, "o", dict(roll=-11, m=.05, st=.04, sm=-10, jaw=3)),
        # pesca
        (124, "s", dict(roll=-2, x=0, up=.02, jaw=0, m=0, sm=-4, st=.06, c1=-6, c2=-24, c3=36, ln=.5, wa=10, aim=0)),
        (134, "s", dict(aim=1, sm=8, st=.04)),
        (152, "s", dict(aim=1, roll=2, yaw=0, up=.03, ln=0, c1=0, c2=0, c3=0, st=.02)),
        (164, "s", dict(aim=0, sm=16, wa=12, roll=3)),
        (181, "s", dict(x=0, up=0, roll=0, sm=0, st=0, lean=0, wa=10)),
    ],
    "star": [
        (1, "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        (12, "c", dict(x=1.05, up=.32, spin=9, arm=14)),
        (24, "s", dict(x=1.12, up=.22, spin=-8, arm=-6, sq=-.12)),
        # cutuca duas vezes a ponta do tentaculo
        (32, "o", dict(x=.98, up=.42, spin=-20, sq=.30, hi=40)),
        (38, "s", dict(x=1.16, up=.38, spin=0, sq=0, hi=0)),
        (44, "o", dict(x=.98, up=.58, spin=-24, sq=.34, hi=44)),
        (52, "s", dict(x=1.22, up=.42, spin=10, sq=0, hi=0, arm=30)),
        # foge por tras do chapeu
        (56, "s", dict(x=1.24, up=.36, z=0, sq=-.22, arm=-10)),
        (66, "c", dict(x=.75, up=-.05, z=-.7, spin=-200, sq=.2)),
        (78, "s", dict(x=-.10, up=.0, z=-.8, spin=-360, sq=0, arm=0)),
        (88, "s", dict(x=-.30, up=.05)),
        # espia e acena
        (94, "b", dict(x=-1.02, up=.10, z=-.3, spin=-376, pop=.10)),
        (97, "s", dict(hi=34, arm=-6)),
        (100, "s", dict(hi=-14)),
        (103, "s", dict(hi=34)),
        (106, "s", dict(hi=-14, arm=0, z=.1, x=-1.02, up=.10)),
        # escapa da mordida por cima
        (111, "o", dict(x=-1.18, up=.95, spin=-330, arm=10, hi=0, sq=.35, z=.1, pop=0)),
        (117, "c", dict(x=-.62, up=1.85, spin=-250, sq=0)),
        (126, "c", dict(x=.45, up=2.08, spin=-120, arm=30)),
        (134, "s", dict(x=1.0, up=1.12, spin=-20, arm=-14, sq=-.10)),
        # pescada: esperneia e se entrega
        (138, "s", dict(leg=26, spin=8)),
        (142, "s", dict(leg=-26, spin=-10)),
        (146, "s", dict(leg=18, spin=6)),
        (154, "s", dict(x=1.02, up=.46, leg=0, spin=0, arm=-20)),
        (166, "s", dict(x=1.0, up=.20, arm=16, sq=.06)),
        (181, "s", dict(x=1.0, up=.24, z=0, spin=0, arm=0, sq=0, flip=0)),
    ],
}
