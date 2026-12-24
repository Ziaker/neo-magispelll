"""Arremesso alto (throw_high): a boca lanca a carta para o alto pela esquerda com a estrela montada; o tentaculo corta para baixo."""

def _card(f, ctx):
    if f < 5:
        return None
    pts = {
        5:  (-0.42, -0.10, 0.04, -76),
        6:  (-0.88,  0.28, 0.12, -82),
        7:  (-1.14,  0.70, 0.18, -86),
        8:  (-1.22,  1.06, 0.20, -88),
        9:  (-1.24,  1.38, 0.20, -90),
        10: (-1.24,  1.62, 0.20, -90),
        11: (-1.20,  1.78, 0.20, -90),
        12: (-1.14,  1.88, 0.20, -88),
        13: (-1.20,  1.86, 0.22, -86),
        14: (-1.24,  1.72, 0.28, -74),
    }
    x, y, z, a = pts[min(f, 14)]
    if f < 15:
        return pts[f]
    # o tentaculo bate na carta por cima: dai ate soltar ela desce colada na ponta
    t = ctx[-1]["tip"]
    return (t.x + .06, t.y - .20, (.42, .78)[f - 15], (-42, -20)[f - 15])


CLIP = {
    "profile": "STYLIZED_CARTOON",
    "loop": False,
    "n": 41,
    "release": 16,
    "land": (-0.4, -22),
    "card": _card,
    "keys": [
        (1,  "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=0, tu=0)),
        # antecipacao: agacha e mira a boca para o alto-esquerda
        (3,  "c", dict(x=.03, up=-.06, roll=-6, yaw=-4, pitch=-8, st=-.10, lean=-3, m=.08, sm=4, c1=-4, c2=-18, c3=14, ln=.12, wa=12)),
        (5,  "c", dict(x=-.03, up=-.01, roll=-12, yaw=-8, pitch=-12, st=.02, lean=-5, m=.60, sm=10, c1=-6, c2=-26, c3=18, ln=.28, wa=8)),
        (7,  "c", dict(x=-.07, up=.03, roll=-9, yaw=-6, pitch=-11, st=.06, lean=-4, m=.62, sm=11, c1=-8, c2=-32, c3=24, ln=.46, wa=6)),
        # fecha a boca acompanhando a subida e prepara o pulo (cauda atrasa 1-2q)
        (10, "c", dict(x=.01, up=-.05, roll=-1, yaw=-2, pitch=-6, st=-.04, lean=-1, m=.18, sm=7, c1=-9, c2=-34, c3=20, ln=.68, wa=5)),
        (12, "c", dict(x=.02, up=-.04, roll=2, yaw=1, pitch=-4, st=-.06, lean=1, m=0, sm=4, jaw=3, c1=-9, c2=-32, c3=16, ln=.76, wa=4)),
        # pulinho + golpe de cima para baixo (tudo confortavelmente dentro do quadro)
        (14, "c", dict(x=-.02, up=.16, z=.04, roll=-5, yaw=-4, pitch=2, st=.06, lean=-4, m=.06, sm=-4, jaw=5, c1=-11, c2=-46, c3=4, ln=.76, wa=4)),
        (15, "c", dict(x=.06, up=.18, z=.07, roll=-11, yaw=-8, pitch=8, st=.07, lean=-8, m=.14, sm=-6, jaw=7, c1=-9, c2=-52, c3=2, ln=.76, wa=6)),
        (16, "c", dict(x=.10, up=.14, z=.07, roll=-14, yaw=-10, pitch=12, st=.05, lean=-10, m=.18, sm=-5, jaw=5, c1=-9, c2=-60, c3=0, ln=.74, wa=10)),
        (18, "c", dict(x=.06, up=.01, z=.02, roll=-11, yaw=-7, pitch=8, st=-.02, lean=-6, m=.06, sm=3, jaw=2, c1=-9, c2=-58, c3=4, ln=.60, wa=15)),
        # aterrissa achatando
        (21, "s", dict(x=-.01, up=-.15, z=-.02, roll=-3, yaw=-2, pitch=2, st=-.15, lean=-2, m=0, sm=11, jaw=0, c1=-9, c2=-46, c3=22, ln=.36, wa=17)),
        (25, "c", dict(x=.04, up=.06, z=0, roll=4, yaw=2, pitch=2, st=.07, lean=2, m=0, sm=16, c1=-4, c2=-18, c3=20, ln=.18, wa=14)),
        (33, "c", dict(x=.01, up=.01, roll=1, yaw=0, pitch=0, st=.01, lean=0, m=0, sm=7, c1=-1, c2=-6, c3=8, ln=.04, wa=11)),
        # assentamento
        (41, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=0, tu=0)),
    ],
    "star": [
        (1,  "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # agacha e salta pela frente do chapeu para montar na carta a esquerda
        (3,  "c", dict(x=1.04, up=.16, z=.10, spin=10, sq=-.20, arm=10)),
        (5,  "c", dict(x=.10, up=1.20, z=.22, spin=-18, sq=.32, arm=17, leg=-16)),
        (7,  "c", dict(x=-1.14, up=1.04, z=.24, spin=4, sq=-.14, arm=18, leg=16)),
        # surfando na carta que sobe
        (9,  "c", dict(x=-1.24, up=1.72, z=.24, spin=-8, sq=.14, arm=19, leg=10)),
        (11, "c", dict(x=-1.20, up=2.08, z=.24, spin=8, sq=-.16, arm=15, leg=-10)),
        # salta antes do golpe, da uma pirueta inteira dentro do quadro e pousa de volta
        (13, "c", dict(x=-.46, up=2.36, z=.26, spin=88, flip=16, sq=.24, arm=13, leg=20)),
        (16, "c", dict(x=.38, up=2.30, z=.24, spin=208, flip=20, sq=.10, arm=15, leg=-14)),
        (20, "c", dict(x=1.02, up=1.66, z=.16, spin=316, flip=10, sq=.14, arm=17, leg=12)),
        (24, "c", dict(x=1.22, up=.84, z=.06, spin=356, flip=0, sq=.16, arm=15, leg=-8)),
        (28, "c", dict(x=1.03, up=.19, z=0, spin=362, flip=0, sq=-.18, arm=11, leg=0)),
        (33, "c", dict(x=1.0, up=.28, z=0, spin=360, sq=.08, arm=5, hi=12)),
        (41, "s", dict(x=1.0, up=.24, z=0, spin=360, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
    ],
}
