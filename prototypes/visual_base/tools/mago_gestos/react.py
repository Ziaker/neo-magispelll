"""Susto rapido: encolhida curtissima, pico com boca escancarada, copa saltando e tentaculo hirto
tremendo para cima; a estrela dispara esticada, se esconde atras do chapeu, espia pelo lado e volta.
O resto desinfla: a boca fecha aos poucos e o tentaculo desaba mole com ricochete."""

CLIP = {
    "profile": "STYLIZED_CARTOON", "loop": False, "n": 32, "waves": 1,
    "keys": [
        (1, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0,
                      st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=0, tu=0)),
        # antecipacao curtissima: 2-3 quadros de encolhida
        (3, "s", dict(up=-.09, st=-.15, roll=-4, pitch=-3, m=0, sm=-8,
                      c1=4, c2=10, c3=0, ln=0, wa=4, pull=-.02)),
        # disparo rapido mas continuo ate o pico de espanto (quadros 7-9)
        (5, "s", dict(up=.06, st=.06, roll=-6, yaw=-3, pitch=-7, m=.42, sm=-9, pull=.10,
                      lean=-3, c1=-5, c2=-26, c3=14, ln=.22, wa=3)),
        (7, "s", dict(up=.12, st=.11, roll=-7, yaw=-5, pitch=-10, m=.75, sm=-12, pull=.16,
                      lean=-4, c1=-8, c2=-44, c3=18, ln=.36, wa=3)),
        (8, "l", dict(up=.12, st=.11, roll=-7, yaw=-5, pitch=-10, m=.75, sm=-12, pull=.16,
                      lean=0, c1=-8, c2=-39, c3=22, ln=.36, wa=3)),
        (9, "l", dict(up=.10, st=.10, roll=-6, yaw=-4, pitch=-9, m=.70, sm=-11, pull=.14,
                      lean=-4, c1=-7, c2=-43, c3=18, ln=.34, wa=4)),
        (10, "l", dict(up=.08, st=.08, roll=-5, yaw=-3, pitch=-8, m=.62, sm=-10, pull=.10,
                       lean=1, c1=-6, c2=-35, c3=24, ln=.30, wa=5)),
        # comeca a desinflar: boca fecha aos poucos, tentaculo desaba mole (sem virar rosca)
        (13, "s", dict(up=.02, st=-.02, roll=1, yaw=-1, pitch=-1, m=.45, sm=-8, pull=.03,
                       lean=4, c1=-1, c2=-12, c3=10, ln=.18, wa=8)),
        (17, "s", dict(up=-.05, st=-.10, roll=6, yaw=2, pitch=5, m=.28, sm=-7, pull=-.02,
                       lean=14, c1=5, c2=4, c3=-10, ln=.10, wa=10)),
        # ricochete do tentaculo mole
        (21, "s", dict(up=.03, st=.05, roll=-2, yaw=0, pitch=1, m=.14, sm=-4, pull=.02,
                       lean=-4, c1=-6, c2=-26, c3=34, ln=.18, wa=12)),
        (25, "s", dict(up=-.02, st=-.02, roll=2, yaw=0, pitch=0, m=.06, sm=-2, pull=0,
                       lean=4, c1=3, c2=4, c3=-6, ln=.04, wa=11)),
        (28, "s", dict(up=0, st=0, roll=0, yaw=0, pitch=0, m=.02, sm=0, pull=0,
                       lean=0, c1=-1, c2=-2, c3=2, ln=0, wa=10)),
        (32, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0,
                       st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=0, tu=0)),
    ],
    "star": [
        (1, "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # encolhida curtissima de susto
        (3, "s", dict(x=1.04, up=.12, z=0, spin=-6, arm=-16, sq=-.22, pop=-.06)),
        # dispara para o alto esticada de susto (desaceleracao suave preserva as 4 pontas)
        (5, "c", dict(x=1.08, up=.60, z=-.06, spin=8, arm=16, sq=.22, pop=.06)),
        (7, "c", dict(x=1.04, up=1.08, z=-.16, spin=16, arm=20, sq=.28, pop=.10)),
        (9, "c", dict(x=.90, up=1.30, z=-.28, spin=18, arm=16, sq=.20, pop=.06)),
        # mergulha e se esconde atras do chapeu
        (11, "c", dict(x=.42, up=1.04, z=-.68, spin=8, arm=-8, sq=.08, pop=0)),
        (14, "s", dict(x=-.04, up=.20, z=-.76, spin=0, arm=-16, sq=-.14, pop=-.05)),
        # espia pelo lado esquerdo
        (18, "s", dict(x=-.92, up=.44, z=-.30, spin=-16, arm=12, hi=14, sq=.06, pop=.02)),
        (21, "s", dict(x=-.94, up=.48, z=-.26, spin=-18, arm=16, hi=18, sq=.04, pop=.02)),
        # volta por tras do chapeu ao lugar
        (24, "c", dict(x=.06, up=.28, z=-.76, spin=10, arm=-8, sq=.10, pop=0)),
        (28, "s", dict(x=.94, up=.28, z=-.16, spin=6, arm=4, sq=-.05, pop=0)),
        (32, "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
    ],
}
