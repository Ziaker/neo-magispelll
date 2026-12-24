"""Deboche depois de um golpe bom: riso preso que estoura em 5 gargalhadas enquanto o tentaculo bate
na aba fora do compasso; a estrela da estrelinhas por cima do chapeu e bate as maos com a ponta no fim."""

CLIP = {
    "profile": "STYLIZED_CARTOON", "loop": False, "n": 58, "waves": 2,
    "keys": [
        (1, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0,
                      c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=1.0, tu=-.38)),
        # riso preso (1-9): boca fechada, sorriso crescendo, sacudidas curtas e antecipacao para frente
        (3, "s", dict(up=-.05, roll=-4, pitch=3, sm=8, st=-.11, lean=-2, c1=-3, c2=-14, c3=18, ln=.12, wa=13)),
        (5, "s", dict(up=.04, roll=5, pitch=5, sm=14, st=.06, lean=3, c1=-5, c2=-22, c3=30, ln=.20, wa=16)),
        (7, "s", dict(up=-.06, roll=-5, pitch=6, sm=17, st=-.12, lean=-3, c1=-7, c2=-28, c3=40, ln=.26, wa=16)),
        (9, "s", dict(up=-.06, roll=3, pitch=8, m=.02, sm=18, st=-.13, lean=2, c1=-8, c2=-34, c3=48, ln=.32, wa=12)),
        # 5 gargalhadas (picos boca ~12, 18, 24, 30, 36); corpo defasado em ~1 quadro; batidas na aba em 15, 27, 33
        # gargalhada 1 (maior abertura inicial) + arma batida 1
        (12, "s", dict(m=.70, sm=18, jaw=4, st=.09, c1=-9, c2=-44, c3=60, ln=.46, wa=7, tap=0)),
        (13, "s", dict(x=-.08, up=.10, z=-.08, roll=-9, yaw=-6, pitch=-16, lean=-4)),
        # vale 1 (15) + BATIDA 1 na aba
        (15, "i", dict(m=.20, sm=14, jaw=1, st=-.04, tap=1.0, tx=1.0, tu=-.38, ln=.36, wa=3)),
        (16, "s", dict(x=-.01, up=-.01, z=-.03, roll=-1, yaw=-1, pitch=-8, lean=-1, tap=.86, tx=1.02, tu=-.34)),
        # gargalhada 2 (a mais forte)
        (18, "s", dict(m=.78, sm=18, jaw=-5, st=.11, tap=.15, c1=-8, c2=-38, c3=56, ln=.42, wa=8)),
        (19, "s", dict(x=.10, up=.13, z=-.12, roll=11, yaw=7, pitch=-20, lean=5)),
        # vale 2 (21) + levanta alto para batida 2
        (21, "s", dict(m=.18, sm=15, jaw=-1, st=-.05, tap=0, c1=-10, c2=-46, c3=62, ln=.52, wa=6)),
        (22, "s", dict(x=.02, up=-.02, z=-.04, roll=2, yaw=1, pitch=-10, lean=1)),
        # gargalhada 3
        (24, "s", dict(m=.64, sm=16, jaw=6, st=.08, tap=.08, c1=-9, c2=-42, c3=58, ln=.48, wa=7)),
        (25, "s", dict(x=-.08, up=.09, z=-.10, roll=-10, yaw=-6, pitch=-17, lean=-4)),
        # vale 3 (27) + BATIDA 2 na aba
        (27, "i", dict(m=.24, sm=14, jaw=2, st=-.04, tap=1.0, tx=1.0, tu=-.38, ln=.36, wa=3)),
        (28, "s", dict(x=0, up=-.01, z=-.04, roll=-2, yaw=-1, pitch=-8, lean=-1, tap=.82, tx=1.02, tu=-.33)),
        # gargalhada 4 + ergue para batida 3
        (30, "s", dict(m=.70, sm=17, jaw=-3, st=.09, tap=0, c1=-9, c2=-44, c3=60, ln=.48, wa=7)),
        (31, "s", dict(x=.07, up=.10, z=-.09, roll=8, yaw=5, pitch=-17, lean=4)),
        # vale 4 (33) + BATIDA 3 na aba
        (33, "i", dict(m=.18, sm=14, jaw=0, st=-.03, tap=1.0, tx=1.0, tu=-.38, ln=.34, wa=3)),
        (34, "s", dict(x=.01, up=.00, z=-.03, roll=1, yaw=1, pitch=-8, lean=0, tap=.70, tx=1.0, tu=-.32)),
        # gargalhada 5 (desacelerando); cauda recolhe para deixar espaco a estrela
        (36, "s", dict(m=.50, sm=15, jaw=3, st=.06, tap=0, c1=-8, c2=-34, c3=58, ln=.38, wa=9)),
        (37, "s", dict(x=-.05, up=.06, z=-.05, roll=-5, yaw=-3, pitch=-11, lean=-2)),
        # risinhos menores
        (39, "s", dict(m=.15, sm=13, jaw=0, st=-.02, c1=-8, c2=-34, c3=52, ln=.36, wa=10)),
        (41, "s", dict(m=.30, sm=14, jaw=-2, st=.04, x=.03, up=.03, z=-.02, roll=4, yaw=2, pitch=-5, lean=2,
                       c1=-9, c2=-36, c3=52, ln=.46, wa=8, aim=0)),
        (43, "s", dict(m=.10, sm=13, jaw=0, st=.02, x=.01, up=.02, z=0, roll=2, yaw=1, pitch=-1, lean=1,
                       aim=.35, wa=6)),
        # bate as maos no alto com a estrela (aim curto em torno do quadro 46)
        (45, "s", dict(x=.02, up=.05, z=.02, roll=3, yaw=2, pitch=1, m=.18, sm=16, jaw=0, st=.05, lean=2,
                       aim=.80, wa=4)),
        (46, "s", dict(aim=.84, up=.06, sm=17, m=.20)),
        (48, "s", dict(x=.01, up=.03, z=.01, roll=2, yaw=1, pitch=1, m=.10, sm=14, jaw=0, st=.03, lean=1,
                       aim=.28, wa=6)),
        # assentamento calmo nos ultimos quadros (50-58)
        (51, "s", dict(x=0, up=.01, z=0, roll=-1, yaw=0, pitch=0, m=.02, sm=8, jaw=0, st=0, lean=0,
                       aim=0, c1=-4, c2=-18, c3=26, ln=.18, wa=11)),
        (54, "s", dict(roll=1, sm=3, c1=-1, c2=-6, c3=8, ln=.05, wa=11)),
        (58, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0,
                       c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=1.0, tu=-.38)),
    ],
    "star": [
        (1, "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # preparacao: agacha antes de sair dando estrelinha
        (6, "s", dict(x=1.20, up=.15, z=.06, arm=-14, sq=-.22, pop=.02)),
        (9, "o", dict(x=1.26, up=.86, z=.16, arm=12, sq=.22, pop=.06)),
        # estrelinhas da direita para a esquerda, bem alto e sem achatar a silhueta (sq=0 no giro)
        (14, "c", dict(x=.62, up=1.84, z=.18, arm=11, sq=0, pop=.08)),
        (19, "c", dict(x=-.26, up=2.24, z=.20, arm=10, sq=0, pop=.08)),
        (24, "c", dict(x=-1.18, up=1.68, z=.16, arm=11, sq=0, pop=.06)),
        (27, "s", dict(x=-1.46, up=1.22, z=.12, arm=7, sq=-.12, pop=0)),
        # volta da esquerda para a direita num arco alto, bem acima da ponta do tentaculo
        (31, "c", dict(x=-.78, up=1.92, z=.18, arm=10, sq=0, pop=.06)),
        (36, "c", dict(x=.26, up=2.30, z=.20, arm=11, sq=0, pop=.08)),
        (41, "c", dict(x=1.18, up=1.90, z=.14, arm=11, sq=0, pop=.06)),
        (44, "s", dict(x=1.30, up=1.34, z=.04, arm=10, sq=.04, pop=.04)),
        # toque no alto com a ponta do tentaculo (quadro 46)
        (46, "b", dict(x=1.28, up=1.20, z=.02, arm=12, hi=12, sq=.06, pop=.18)),
        (48, "s", dict(x=1.32, up=1.26, z=.02, arm=8, hi=6, sq=.03, pop=.08)),
        # volta flutuando com calma ate o repouso
        (53, "s", dict(x=1.08, up=.58, z=0, arm=4, hi=0, sq=-.05, pop=0)),
        (58, "s", dict(x=1.0, up=.24, z=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # spin separado em linear: -360 indo para a esquerda, +360 voltando (giros nitidos de ~20-26 graus/quadro)
        (6, "s", dict(spin=0)),
        (27, "l", dict(spin=-360)),
        (28, "s", dict(spin=-360)),
        (44, "l", dict(spin=-24)),
        (46, "s", dict(spin=-16)),
        (52, "s", dict(spin=0)),
        (58, "s", dict(spin=0)),
    ],
}
