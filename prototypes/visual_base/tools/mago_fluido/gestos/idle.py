"""Parado, em laco de 6 s: a estrela cutuca o tentaculo e foge por tras; ele procura; ela aparece do outro lado e acena;
a boca tenta morde-la, ela pula por cima, e o tentaculo a pesca de volta."""

CLIP = {
    "loop": True, "n": 180, "hover": 4, "waves": 6,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0)),
        # primeiro cutucao: a ponta encolhe, contrariada
        (22, dict(c2=0, c3=0, wa=1.0, roll=0, sm=0, ln=0)),
        (27, dict(c2=-34, c3=62, wa=.4, roll=-3, sm=-.35, ln=.02)),
        (35, dict(c2=-12, c3=16, wa=.7, roll=-1, sm=-.2)),
        # segundo: recua mais e se arma
        (40, dict(c1=0, c2=-16, c3=18, m=0, ln=.02, st=0)),
        (46, dict(c1=-14, c2=-62, c3=96, m=.10, ln=.10, st=.05, roll=-6, wa=.4, sm=-.5)),
        # procura: vira periscopio, olha para um lado e para o outro
        (57, dict(c1=8, c2=-74, c3=58, ln=.18, st=.07, roll=5, x=.06, yaw=8, m=.04, lean=6, wa=.6, sm=-.4)),
        (66, dict(c1=14, c2=-56, c3=78, ln=.22, roll=6, x=.07, yaw=10, lean=8)),
        (77, dict(c1=-14, c2=-76, c3=52, ln=.22, st=.08, roll=0, x=0, yaw=-2, lean=-4)),
        # ela esta ali: vira devagar, com um sorriso que vai crescendo
        (87, dict(c1=-18, c2=-82, c3=-24, ln=.18, roll=-10, x=-.10, yaw=-12, lean=-10, m=.10, sm=.4, st=.03, wa=.5)),
        # bocada: recua, escancara e fecha onde ela estava
        (95, dict(c1=-6, c2=-70, c3=64, ln=.10, roll=9, x=.14, up=.07, m=.74, sm=.3, st=.10, yaw=-6, lean=4, z=-.1)),
        (100, dict(roll=-15, x=-.34, up=-.07, m=.02, sm=.2, st=-.12, yaw=-14, lean=-10, c1=-16, c2=-30, c3=30, z=.35, jx=0), "i"),
        (104.4, dict(roll=-12, x=-.30, up=-.03, m=.32, st=.05, z=.30, jx=-.13, c1=-8, c2=-40, c3=44, ln=.06)),
        (107.6, dict(m=-.06, jx=.13, st=-.08, sm=0, roll=-10, x=-.29)), (110.8, dict(m=.27, jx=-.11, st=.04, roll=-13)), (113.6, dict(m=-.06, jx=.08, st=-.07, roll=-11, x=-.27, z=.26)),
        (116.6, dict(m=.24, jx=0, st=.02, sm=-.5, roll=-8, x=-.22, up=0)),
        (121, dict(m=0, sm=-.55, roll=2, x=0, up=.03, z=.05, yaw=0, lean=0, c1=0, c2=-60, c3=50, ln=.16, st=.03, aim=0, wa=.6)),
        # olha para cima, acha e pesca
        (128, dict(c1=4, c2=-60, c3=30, ln=.22, roll=4, x=.04, up=.03, sm=-.2, aim=.35, ox=-.17, ou=.13)),
        (133, dict(aim=1, sm=.35)), (136, dict(roll=9, st=.09, x=.07, up=.05)), (141, dict(roll=-3, st=-.07, x=-.03, up=-.03)), (146, dict(roll=7, st=.05, x=.05, up=.02)), (151.5, dict(roll=0, st=-.05, x=0, up=-.02)),
        (158, dict(aim=1, ln=.02, c1=0, c2=-10, c3=6, roll=2, x=.02, up=.01, st=.02, sm=.6, wa=.5)),
        (168, dict(aim=0, sm=.7, c2=-14, c3=20, roll=1, st=0)),
        (180, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0)),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # toma impulso e cutuca
        (5, dict(up=.36, x=1.04, spin=-12, sq=.06)), (9.5, dict(up=.18, x=1.10, spin=10, sq=-.12)), (14, dict(up=.30, x=1.18, spin=2, sq=.04)), (19.5, dict(x=1.32, up=.18, spin=20, sq=-.20, arm=-8)),
        (24, dict(x=1.04, up=.42, spin=-16, sq=.16, arm=10)),
        (31, dict(x=1.24, up=.34, spin=6, sq=0, arm=0)),
        (36, dict(x=1.30, up=.30, spin=12, sq=-.14, arm=-10)),
        (43, dict(x=1.02, up=.56, spin=-20, sq=.18, arm=12)),
        # foge por tras do chapeu
        (50, dict(x=1.30, up=.62, z=-.1, spin=14, sq=0, arm=6)),
        (60, dict(x=.92, up=-.02, z=-.55, spin=-60, arm=0)),
        (70, dict(x=.05, up=-.06, z=-.70, spin=-130)),
        (78, dict(x=-.80, up=.04, z=-.55, spin=-166)),
        # espia e acena
        (85, dict(x=-1.36, up=.06, z=-.22, spin=-188, arm=0, pop=.06)),
        (87.6, dict(up=.24, spin=-162, sq=.10)), (90.2, dict(up=.06, spin=-212, sq=-.08)), (92.8, dict(up=.24, spin=-164, sq=.10)),
        # pula por cima da mordida e ri la do alto
        (96, dict(x=-1.38, up=.08, z=.05, spin=-190, sq=-.20, leg=0, pop=0)),
        (100, dict(x=-1.42, up=.98, z=.10, sq=.20, spin=-210)),
        (109, dict(x=-.62, up=2.02, z=.10, sq=0, spin=-268)),
        (119, dict(x=.50, up=2.12, z=.08, spin=-338, arm=10)),
        (127, dict(x=1.26, up=1.66, z=.05, spin=-366, arm=-6, sq=-.06)),
        (132, dict(x=1.30, up=1.46, spin=-352, arm=6, sq=.06)),
        # pescada: cabo de guerra, ela puxa para cima, ele puxa de volta, e no fim ela se entrega
        (136, dict(x=1.44, up=1.78, spin=-330, sq=.12)),
        (141, dict(x=1.14, up=1.00, spin=-390, sq=-.10)),
        (146, dict(x=1.40, up=1.36, spin=-334, sq=.10)),
        (151.5, dict(x=1.10, up=.52, spin=-380, sq=-.08)),
        (160, dict(x=1.06, up=.34, spin=-360, arm=-8, sq=0)),
        (169, dict(x=.99, up=.20, arm=6, sq=-.05, spin=-357)),
        (180, dict(x=1.0, up=.24, z=0, spin=-360, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
    ],
}
