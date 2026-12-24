"""Arremesso girado (throw_spin): o tentaculo puxa a carta de tras da copa, enrola para a esquerda e chicoteia para a direita."""

def _card(f, ctx):
    if f < 4:
        return None
    t = ctx[-1]["tip"]
    # acompanha a ponta do tentaculo; z sai de tras da copa (-0.30) para a frente (+0.38)
    z_keys = [
        (4,  -0.30),
        (5,  -0.18),
        (6,  -0.04),
        (8,   0.12),
        (11,  0.22),
        (13,  0.29),
        (15,  0.38),
    ]
    # angulo continuo em graus, acelerando para combinar com land spin -34/q
    a_keys = [
        (4,    65.0),
        (6,    46.0),
        (9,     2.0),
        (11,  -38.0),
        (12,  -64.0),
        (13,  -94.0),
        (14, -128.0),
        (15, -162.0),
    ]

    def interp(pts, fr):
        for (a, va), (b, vb) in zip(pts, pts[1:]):
            if fr <= b:
                u = (fr - a) / (b - a)
                return va + (vb - va) * u
        return pts[-1][1]

    return (t.x, t.y, interp(z_keys, f), interp(a_keys, f))


CLIP = {
    "profile": "STYLIZED_CARTOON",
    "loop": False,
    "n": 40,
    "release": 15,
    "land": (1.0, -34),
    "card": _card,
    "keys": [
        (1,  "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=0, tu=0)),
        # busca a carta atras da copa (sem subir acima do quadro)
        (4,  "c", dict(x=-.04, up=.01, z=-.04, roll=-5, yaw=-8, pitch=-3, st=-.02, lean=-3, m=0, sm=-4, jaw=3, c1=-5, c2=-20, c3=-4, ln=.18, wa=10)),
        (6,  "c", dict(x=-.11, up=-.03, z=-.02, roll=-11, yaw=-13, pitch=-4, st=-.04, lean=-7, m=0, sm=-8, jaw=-4, c1=-8, c2=-34, c3=-2, ln=.34, wa=6)),
        # enrola para a esquerda (corpo ja prepara a virada enquanto a cauda ainda atrasa 1-2 quadros)
        (8,  "c", dict(x=-.19, up=-.06, z=-.04, roll=-18, yaw=-17, pitch=-4, st=-.06, lean=-10, m=0, sm=-12, jaw=-9, c1=-10, c2=-42, c3=0, ln=.44, wa=3)),
        (10, "c", dict(x=-.14, up=-.02, z=-.01, roll=-12, yaw=-12, pitch=-1, st=-.03, lean=-7, m=0, sm=-12, jaw=-2, c1=-10, c2=-44, c3=2, ln=.46, wa=3)),
        # chicoteia em arco continuo dentro do quadro (sem esticar para fora no topo)
        (12, "c", dict(x=-.06, up=.02, z=.03, roll=2, yaw=2, pitch=6, st=.02, lean=2, m=0, sm=-10, jaw=6, c1=-3, c2=-18, c3=6, ln=.52, wa=6)),
        (13, "c", dict(x=-.10, up=.03, z=.06, roll=9, yaw=9, pitch=9, st=.04, lean=5, m=0, sm=-8, jaw=8, c1=-2, c2=-13, c3=4, ln=.36, wa=9)),
        (15, "c", dict(x=-.14, up=.01, z=.07, roll=16, yaw=16, pitch=12, st=.05, lean=8, m=0, sm=-4, jaw=10, c1=0, c2=-9, c3=2, ln=.32, wa=12)),
        # passagem do ponto: chicote estala para a direita e rebate
        (17, "s", dict(x=-.08, up=-.03, z=.02, roll=18, yaw=16, pitch=11, st=-.02, lean=9, m=0, sm=2, jaw=6, c1=2, c2=-4, c3=2, ln=.30, wa=17)),
        (20, "c", dict(x=-.02, up=-.04, z=-.01, roll=-1, yaw=-2, pitch=-1, st=-.06, lean=-1, m=0, sm=10, jaw=-2, c1=0, c2=-10, c3=10, ln=.32, wa=17)),
        # solta um sorriso satisfeito no fim
        (24, "s", dict(x=.03, up=.03, z=0, roll=3, yaw=2, pitch=2, st=.04, lean=2, m=.05, sm=17, jaw=0, c1=-2, c2=-6, c3=8, ln=.12, wa=14)),
        (32, "c", dict(x=-.01, up=.01, roll=1, yaw=0, pitch=0, st=.01, lean=0, m=0, sm=8, jaw=0, c1=-1, c2=-3, c3=4, ln=.03, wa=11)),
        # assentamento
        (40, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=0, tu=0)),
    ],
    "star": [
        (1,  "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # percebe o enrolamento e mergulha para agarrar o canto direito da aba
        (4,  "c", dict(x=1.08, up=.22, z=.08, spin=10, sq=-.12, arm=8)),
        (7,  "c", dict(x=1.05, up=-.08, z=.14, spin=20, sq=.16, arm=17, leg=16)),
        (9,  "s", dict(x=.92, up=-.24, z=.14, spin=-16, sq=-.10, arm=18, leg=-22)),
        # acompanha o canto direito da aba no vento e esperneia (folga da carta em f=15)
        (11, "c", dict(x=1.08, up=-.40, z=.14, spin=12, sq=.20, arm=18, leg=36)),
        (13, "c", dict(x=1.12, up=-.62, z=.14, spin=34, sq=.28, arm=18, leg=-36)),
        (15, "c", dict(x=1.12, up=-.72, z=.14, spin=44, sq=.28, arm=18, leg=34)),
        (17, "c", dict(x=1.14, up=-.78, z=.14, spin=38, sq=.22, arm=18, leg=-28)),
        (20, "c", dict(x=1.18, up=-.42, z=.14, spin=-6, sq=-.14, arm=16, leg=20)),
        # solta a aba, sobe se recompondo e volta pro lugar
        (24, "c", dict(x=1.14, up=.16, z=.08, spin=12, sq=.16, arm=11, leg=-10)),
        (28, "c", dict(x=1.04, up=.32, z=.03, spin=-5, sq=.07, arm=7, hi=18, leg=0)),
        (33, "c", dict(x=1.0, up=.21, z=0, spin=2, sq=-.06, arm=2, hi=0, leg=0)),
        (40, "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
    ],
}
