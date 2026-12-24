"""Olhando/pensando: o corpo se curva para a frente examinando a mesa, a boca fica torta,
o tentaculo tamborila tres vezes na ponta direita da aba e a estrela anda de um lado para outro
pela frente do chapeu; no fim ela tem a ideia, pula e incha, e o chapeu desperta sorrindo."""

CLIP = {
    "profile": "STYLIZED_CARTOON", "loop": False, "n": 61, "waves": 2,
    "keys": [
        (1, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0,
                      st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=1.02, tu=.02)),
        # leve respiro de antecipacao
        (4, "s", dict(up=.04, pitch=-3, st=.04, yaw=2, wa=10)),
        # curva-se para nos, boca torta de quem pondera
        (9, "s", dict(pitch=11, yaw=-3, roll=4, up=-.03, jaw=-8, sm=-6, m=0, st=.05,
                      lean=-5, c1=-9, c2=-14, c3=26, ln=.75, wa=2, tap=.65, tx=1.22, tu=.42)),
        (11, "s", dict(pitch=11, yaw=-3, roll=4, jaw=-8, sm=-6, m=0, st=.05,
                       lean=-5, c1=-9, c2=-14, c3=26, ln=.75, wa=0, tap=1.0, tx=1.22, tu=.42)),
        # toque 1 (contato de 2 quadros; base travada ate f34 para os 3 toques baterem no mesmo ponto)
        (14, "i", dict(tx=1.04, tu=-.44, up=-.05, roll=5)),
        (15, "l", dict(tx=1.04, tu=-.44, up=-.04, roll=5)),
        (18, "s", dict(tx=1.22, tu=.42, up=-.02, roll=3)),
        # toque 2
        (22, "i", dict(tx=1.04, tu=-.44, up=-.05, roll=5)),
        (23, "l", dict(tx=1.04, tu=-.44, up=-.04, roll=5)),
        (26, "s", dict(tx=1.22, tu=.42, up=-.02, roll=3)),
        # toque 3
        (30, "i", dict(tx=1.04, tu=-.44, up=-.05, roll=5)),
        (31, "l", dict(tx=1.04, tu=-.44, up=-.04, roll=5)),
        (34, "s", dict(pitch=11, yaw=-3, roll=2, jaw=-8, sm=-6, m=0, st=.05,
                       lean=-5, c1=-9, c2=-14, c3=26, ln=.75, wa=0, tap=1.0, tx=1.22, tu=.42)),
        # solta o tamborilar, segue examinando a mesa
        (39, "s", dict(tap=0, tx=1.22, tu=.42, lean=-3, pitch=14, jaw=-7, sm=-5, m=0,
                       c1=-2, c2=-14, c3=20, ln=.22, wa=7, roll=1, yaw=4)),
        # percebe a estrela com a ideia (defasado 2-3 quadros)
        (45, "s", dict(pitch=11, up=-.02, st=-.03, jaw=-4, sm=0, m=.02, yaw=2, wa=6)),
        (49, "s", dict(pitch=-4, up=.09, st=.10, roll=5, yaw=-2, jaw=0, sm=14, m=.10,
                       lean=-2, c1=-9, c2=-36, c3=58, ln=.82, wa=16)),
        (53, "s", dict(pitch=1, up=.04, st=.04, roll=3, sm=15, m=.03,
                       c1=-4, c2=-16, c3=28, ln=.32, wa=13)),
        # assentamento calmo de volta ao repouso
        (57, "s", dict(pitch=0, up=.01, st=.01, roll=1, yaw=0, sm=5, m=0,
                       c1=-1, c2=-4, c3=7, ln=.07, wa=11)),
        (61, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0,
                       st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=1.02, tu=.02)),
    ],
    "star": [
        (1, "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # desce para a frente da borda da aba
        (5, "s", dict(x=.96, up=.04, z=.18, spin=8, arm=-16, leg=0, sq=-.10, pop=0)),
        # passinhos da direita para a esquerda, junto a borda da aba
        (9, "c", dict(x=.74, up=-.40, z=.28, spin=-10, arm=-10, leg=20, sq=.08)),
        (12, "c", dict(x=.48, up=-.32, z=.28, spin=-2, leg=-20, sq=-.04)),
        (15, "c", dict(x=.24, up=-.42, z=.28, spin=6, leg=22, sq=.06)),
        (18, "c", dict(x=.00, up=-.32, z=.28, spin=-4, leg=-22, sq=-.04)),
        (21, "c", dict(x=-.24, up=-.42, z=.28, spin=6, leg=22, sq=.06)),
        (24, "c", dict(x=-.50, up=-.32, z=.26, spin=-6, leg=-20, sq=-.04)),
        # para na esquerda, pensa e vira
        (27, "s", dict(x=-.78, up=-.40, z=.24, spin=-14, arm=-16, leg=14, sq=-.08)),
        (30, "s", dict(x=-.80, up=-.42, z=.24, spin=-10, leg=0, sq=-.12)),
        # volta da esquerda para a direita com passinhos
        (33, "c", dict(x=-.48, up=-.32, z=.26, spin=10, arm=-10, leg=22, sq=.06)),
        (36, "c", dict(x=-.16, up=-.42, z=.28, spin=-6, leg=-22, sq=-.04)),
        (39, "c", dict(x=.18, up=-.32, z=.28, spin=6, leg=20, sq=.06)),
        # agacha na antecipacao da ideia
        (43, "s", dict(x=.50, up=-.44, z=.24, spin=-6, arm=-20, leg=0, sq=-.22, pop=-.06)),
        # eureka! pula, estica os bracos e incha (silhueta nitida)
        (46, "s", dict(x=.72, up=.44, z=.18, spin=10, arm=28, sq=.20, pop=.18)),
        (49, "s", dict(x=.88, up=.82, z=.12, spin=8, arm=34, sq=.06, pop=.28)),
        (53, "s", dict(x=.96, up=.50, z=.06, spin=-4, arm=22, sq=0, pop=.16)),
        # desce e assenta com leve quique
        (57, "s", dict(x=1.02, up=.19, z=0, spin=-4, arm=-6, sq=-.07, pop=.03)),
        (61, "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
    ],
}
