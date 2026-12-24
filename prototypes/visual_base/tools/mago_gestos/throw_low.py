"""Arremesso baixo (throw_low): a boca recua e infla, escancara e cospe a carta rasante para a esquerda."""

def _card(f, ctx):
    if f < 10:
        return None
    m = ctx[-1]["mouth"]
    # f=10 emerge de dentro da boca bem aberta (z entre copa e aba), depois dispara rasante para frente e esquerda
    pts = {
        10: (-0.06, -0.02, 0.015, -78),
        11: (-0.36, -0.02, 0.22,  -64),
        12: (-0.70, -0.04, 0.50,  -48),
        13: (-1.04, -0.09, 0.85,  -30),
        14: (-1.34, -0.16, 1.24,  -14),
    }
    dx, dy, z, a = pts[f]
    return (m.x + dx, m.y + dy, z, a)


CLIP = {
    "profile": "STYLIZED_CARTOON",
    "loop": False,
    "n": 39,
    "release": 14,
    "land": (-1.0, 26),
    "card": _card,
    "keys": [
        (1,  "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=0, tu=0)),
        # antecipacao: recua para a direita, achata e enche a boca; tentaculo enrola
        (4,  "c", dict(x=.08, up=-.04, roll=6, yaw=4, pitch=-3, st=-.07, lean=3, m=.03, sm=-5, jaw=2, c1=-4, c2=-16, c3=20, ln=.06, wa=13)),
        (7,  "c", dict(x=.18, up=-.11, z=-.05, roll=12, yaw=9, pitch=-6, st=-.14, lean=6, m=.02, sm=-12, jaw=5, c1=-9, c2=-42, c3=24, ln=.16, wa=7)),
        # defasagem: corpo ja comeca a virar para frente em f=8 enquanto a cauda ainda esta enrolada
        (9,  "c", dict(x=.12, up=-.05, z=0, roll=5, yaw=2, pitch=3, st=-.04, lean=4, m=.36, sm=-6, jaw=2, c1=-10, c2=-46, c3=32, ln=.24, wa=5)),
        # acao: boca escancara e cospe a carta rasante para a esquerda
        (10, "c", dict(x=.01, up=-.01, z=.03, roll=-1, yaw=-3, pitch=7, st=.02, lean=-2, m=.64, sm=0, jaw=0, c1=-7, c2=-32, c3=40, ln=.34, wa=5)),
        (12, "c", dict(x=-.16, up=.03, z=.08, roll=-10, yaw=-10, pitch=12, st=.08, lean=-6, m=.68, sm=4, c1=-3, c2=-16, c3=48, ln=.50, wa=8)),
        (14, "c", dict(x=-.24, up=.01, z=.06, roll=-15, yaw=-13, pitch=13, st=.09, lean=-9, m=.58, sm=0, c1=2, c2=-4, c3=46, ln=.60, wa=13)),
        # passagem do ponto: coice suave, boca bate fechada e tentaculo chicoteia
        (16, "s", dict(x=-.12, up=-.05, z=-.01, roll=-9, yaw=-5, pitch=1, st=-.05, lean=-5, m=0, sm=-8, jaw=4, c1=6, c2=6, c3=24, ln=.44, wa=16)),
        (19, "s", dict(x=.08, up=-.06, z=-.03, roll=3, yaw=3, pitch=-4, st=-.09, lean=2, m=0, sm=-9, jaw=7, c1=6, c2=8, c3=-4, ln=.22, wa=16)),
        (22, "c", dict(x=.09, up=.01, z=0, roll=6, yaw=4, pitch=1, st=.04, lean=4, m=.03, sm=10, jaw=-5, c1=2, c2=2, c3=-4, ln=.10, wa=13)),
        # sorrisinho torto satisfeito
        (26, "s", dict(x=.04, up=.04, roll=4, yaw=2, pitch=3, st=.04, lean=2, m=0, sm=16, jaw=-9, c1=-3, c2=-12, c3=16, ln=.07, wa=11)),
        (33, "c", dict(x=-.01, up=.01, roll=1, yaw=0, pitch=1, st=.01, lean=0, m=0, sm=7, jaw=-3, c1=-1, c2=-5, c3=6, ln=.02, wa=10)),
        # assentamento calmo ate o repouso
        (39, "s", dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, pull=0, st=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=10, aim=0, tap=0, tx=0, tu=0)),
    ],
    "star": [
        (1,  "s", dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        # atrasa 2 quadros, percebe o chapeu inflando e foge para cima-direita
        (3,  "c", dict(x=1.04, up=.22, z=0, spin=4, sq=-.08, arm=3)),
        (6,  "c", dict(x=1.28, up=.48, z=.08, spin=18, sq=.20, arm=13, leg=-12)),
        (9,  "s", dict(x=1.42, up=.64, z=.12, spin=26, sq=-.10, arm=15, leg=-18)),
        # empurrada um pouco pelo sopro do cuspe
        (12, "s", dict(x=1.50, up=.78, z=.14, spin=38, sq=.16, arm=16, leg=16, pop=.06)),
        (16, "c", dict(x=1.78, up=.80, z=.10, spin=12, sq=-.08, arm=11, leg=-14, pop=0)),
        # volta comemorando com giro inteiro (sem encostar na ponta da cauda)
        (20, "c", dict(x=1.92, up=1.12, z=.14, spin=145, sq=.24, arm=16, hi=0, leg=22, pop=.08)),
        (24, "c", dict(x=1.74, up=.74, z=.10, spin=285, sq=.12, arm=14, hi=26, leg=-12, pop=.04)),
        (27, "c", dict(x=1.36, up=.20, z=.04, spin=352, sq=-.16, arm=12, hi=20, leg=0, pop=0)),
        (32, "c", dict(x=1.05, up=.25, z=0, spin=362, sq=.07, arm=5, hi=9, leg=0)),
        (39, "s", dict(x=1.0, up=.24, z=0, spin=360, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
    ],
}
