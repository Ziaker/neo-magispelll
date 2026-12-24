"""Levou dano: golpe frontal sem aviso joga o chapeu para tras e derruba a estrela nocauteada na ponta
direita da aba; o tentaculo a cutuca, ela mexe a perna, ele a ajuda a levantar e os dois encaram
ofendidos e desafiadores antes de voltar ao repouso."""

CLIP = {
    "profile": "STYLIZED_CARTOON", "loop": False, "n": 58, "waves": 2,
    "keys": [
        (1, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0,
                      c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=1.0, tu=-.42)),
        # impacto sem aviso (quadros 1-4): jogado para tras/esquerda, careta, copa amassada, cauda arrastada para a direita
        (2, "o", dict(x=-.22, up=.03, z=-.26, roll=-15, yaw=-9, pitch=-14, m=.28, sm=-14, jaw=-7, st=-.13, lean=-9,
                      c1=7, c2=11, c3=-4, ln=.22, wa=2)),
        (4, "o", dict(x=-.40, up=-.07, z=-.46, roll=-23, yaw=-15, pitch=-20, m=.38, sm=-16, jaw=-10, st=-.16, lean=-14,
                      c1=10, c2=14, c3=-10, ln=.38, wa=0)),
        # segura a dor: boca fecha numa careta apertada e corpo ainda recolhido
        (8, "s", dict(x=-.28, up=-.09, z=-.32, roll=-16, yaw=-10, pitch=-12, m=.06, sm=-16, jaw=-8, st=-.12, lean=-8,
                      c1=7, c2=11, c3=-5, ln=.24, wa=2)),
        (13, "s", dict(x=-.11, up=-.04, z=-.11, roll=-5, yaw=-3, pitch=-3, m=0, sm=-13, jaw=-4, st=-.05, lean=-3,
                       c1=2, c2=4, c3=0, ln=.08, wa=4)),
        # se recompoe e nota a estrela caida na ponta direita da aba
        (19, "s", dict(x=.03, up=-.02, z=0, roll=4, yaw=3, pitch=2, m=0, sm=-10, jaw=-2, st=-.03, lean=2,
                       c1=-4, c2=-12, c3=16, ln=.14, wa=5, aim=0)),
        # preocupado: se debruca devagar e da 2 cutucoes claros (quadros 26 e 32), com recuo visivel entre eles
        (24, "s", dict(x=.06, up=-.03, z=.04, roll=8, yaw=6, pitch=5, m=0, sm=-12, jaw=0, st=-.02, lean=4,
                       c1=-6, c2=-24, c3=28, ln=.22, wa=4, aim=.25)),
        # cutucao 1 (quadro 26)
        (26, "s", dict(roll=10, pitch=7, aim=.96, wa=2)),
        # puxa bem para tras (quadro 29) para a pausa ficar nitida
        (29, "s", dict(roll=6, pitch=4, aim=.14, c1=-8, c2=-34, c3=38, ln=.24, wa=4)),
        # cutucao 2 (quadro 32)
        (32, "s", dict(roll=10, pitch=7, aim=.96, wa=2)),
        # afasta um pouco (35-36) para mostrar a estrela mexendo a perna
        (35, "s", dict(roll=7, pitch=4, aim=.22, c1=-7, c2=-28, c3=32, ln=.22, sm=-9, wa=4)),
        (37, "s", dict(roll=7, pitch=4, aim=.35, sm=-7, wa=4)),
        # ajuda a estrela a levantar com carinho (quadros 39-44)
        (39, "s", dict(x=.05, up=-.01, z=.04, roll=8, yaw=4, pitch=3, sm=-6, st=.02, aim=.95, wa=3)),
        (43, "s", dict(x=.01, up=.05, z=.06, roll=3, yaw=2, pitch=2, sm=-4, st=.05, lean=2, aim=.90, wa=5)),
        (46, "s", dict(x=0, up=.03, z=.08, roll=-2, yaw=-2, pitch=7, sm=-10, jaw=5, st=.06, lean=-2,
                       aim=0, c1=-7, c2=-24, c3=44, ln=.18, wa=8)),
        # ofendido e desafiador: inclina para a camera, boca fechada e torta, cauda em gancho firme (sem virar agulha)
        (50, "s", dict(x=-.03, up=.05, z=.18, roll=-5, yaw=-4, pitch=18, m=0, sm=-14, jaw=9, st=.08, lean=-3,
                       c1=-8, c2=-28, c3=52, ln=.22, wa=6)),
        (52, "s", dict(x=-.02, up=.04, z=.14, roll=-4, yaw=-3, pitch=15, m=0, sm=-12, jaw=7, st=.06, lean=-2,
                       c1=-6, c2=-22, c3=40, ln=.16, wa=8)),
        # assentamento calmo ate o repouso (52-58)
        (58, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0,
                       c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=1.0, tu=-.42)),
    ],
    "star": [
        (1, "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # atingida: arremessada e girando (silhueta nitida no impacto)
        (4, "o", dict(x=1.42, up=.86, z=.18, arm=-14, leg=10, sq=0, pop=.08)),
        (4, "l", dict(spin=120)),
        (8, "c", dict(x=1.28, up=1.00, z=.20, arm=-28, leg=-12, sq=.06, pop=.02)),
        (8, "l", dict(spin=240)),
        # cai nocauteada na ponta direita da aba (curva "y" = gravidade) e quica uma vez
        (13, "y", dict(up=-.40)),
        (13, "o", dict(x=.99, z=.18, arm=-38, leg=8, sq=-.22, pop=0)),
        (13, "l", dict(spin=340)),
        (16, "y", dict(up=-.12)),
        (16, "s", dict(x=1.00, z=.18, arm=-34, leg=-4, sq=.08, pop=0, spin=375)),
        (19, "y", dict(up=-.40)),
        (19, "s", dict(x=.99, z=.18, arm=-38, leg=0, sq=-.20, pop=0, spin=395)),
        # desacordada bem apoiada sobre a ponta direita da aba: acompanha leve descida da aba quando ele inclina
        (24, "s", dict(x=1.00, up=-.43, z=.18, spin=395, arm=-38, leg=0, sq=-.20, pop=0)),
        # cutucao 1 (26): nao reage alem do empurraozinho
        (26, "i", dict(up=-.47, sq=-.27)),
        (28, "s", dict(up=-.42, sq=-.20)),
        # cutucao 2 (32): acorda e mexe a perna com nitidez (quadros 34-37)
        (31, "s", dict(up=-.42, sq=-.20, leg=0)),
        (32, "i", dict(up=-.47, sq=-.27)),
        (35, "s", dict(up=-.39, sq=-.12, leg=38, arm=-34)),
        (37, "s", dict(up=-.35, sq=-.10, leg=-28, arm=-24)),
        # o tentaculo a ajuda a levantar com carinho (39-44)
        (39, "s", dict(x=1.04, up=-.08, z=.16, spin=380, arm=-12, leg=14, sq=.14, pop=0)),
        (43, "s", dict(x=.98, up=.34, z=.14, spin=356, arm=12, leg=0, sq=.14, pop=.04)),
        # se sacode toda (45-48)
        (45, "s", dict(x=1.04, up=.34, z=.16, spin=326, arm=36, leg=24, sq=-.12, pop=.08)),
        (47, "s", dict(x=1.02, up=.36, z=.16, spin=390, arm=-16, leg=-24, sq=.12, pop=.12)),
        (49, "s", dict(x=.94, up=.36, z=.16, spin=348, arm=28, leg=14, sq=-.04, pop=.20)),
        # incha de orgulho ao lado do chapeu e encara a gente junto com ele
        (51, "o", dict(x=.98, up=.34, z=.18, spin=360, arm=30, leg=0, sq=.06, pop=.32)),
        (53, "s", dict(x=1.00, up=.30, z=.12, spin=360, arm=18, leg=0, sq=.04, pop=.22)),
        # volta ao repouso com calma
        (58, "s", dict(x=1.0, up=.24, z=0, spin=360, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
    ],
}
