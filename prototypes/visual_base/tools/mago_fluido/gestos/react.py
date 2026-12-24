"""Susto, quando a carta do outro bate na mesa: encolhe, a copa salta da aba e o tentaculo fica em pe, tremendo.
A estrela se esconde atras dele e espia pelo outro lado. Ninguem foi atingido: e so o pulo."""

CLIP = {
    "n": 37,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
        (2, dict(up=-.10, st=-.18, sm=-.3, c1=2, c2=10, c3=12, wa=0, roll=-2)),
        # o pulo
        (5.5, dict(up=.20, st=.16, z=-.35, roll=-5, pitch=-9, m=.50, sm=.05, lean=-2, c1=0, c2=-62, c3=-62, ln=.18, stiff=1, sh=0, fl=.10, fr=.10)),
        (6.8, dict(sh=2.3, up=.17, st=.13)),
        (12.5, dict(up=.12, st=.11, z=-.30, roll=-4, pitch=-7, m=.42, sm=-.1, c2=-58, c3=-54, ln=.15, sh=1.3, stiff=.8, fl=.08, fr=.08)),
        # desincha: o corpo assenta antes, a ponta cai por ultimo
        (17, dict(up=-.05, st=-.06, z=-.08, roll=6, pitch=3, m=.16, sm=-.4, lean=2, c1=2, c2=-14, c3=6, ln=.04, sh=0, stiff=0, wa=.4, fl=0, fr=0)),
        (19.4, dict(c2=-2, c3=34)),
        (23, dict(up=.03, st=.03, z=0, roll=-2, pitch=0, m=.10, sm=-.3, lean=-2, c1=-3, c2=-16, c3=12, ln=.02)),
        (29, dict(up=0, st=0, roll=1, m=.02, sm=-.1, lean=1, c1=1, c2=0, c3=8, ln=0, wa=.9)),
        (37, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        (2, dict(x=1.04, up=.12, sq=-.24, arm=-12, spin=-4)),
        (6, dict(x=1.20, up=1.02, sq=.14, arm=12, spin=10, pop=.10)),
        # mergulha para tras do chapeu
        (9, dict(x=.90, up=1.16, z=-.30, sq=.04, spin=-10, pop=.04, arm=0)),
        (13, dict(x=.10, up=.42, z=-.75, spin=-50, sq=0, pop=0)),
        # espia pela esquerda, meio escondida; sobe para ver melhor; some de novo
        (17, dict(x=-.62, up=.06, z=-.60, spin=-70)),
        (20, dict(x=-.74, up=.46, spin=-100, sq=.12)),
        (22.6, dict(x=-.74, up=.44, spin=-92, sq=.06)),
        (25, dict(x=-.56, up=.02, spin=-74, sq=-.14, z=-.65)),
        (28.5, dict(x=.10, up=.08, z=-.70, spin=-36, sq=0)),
        (33.5, dict(x=.98, up=.20, z=-.15, spin=6)),
        (37, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
    ],
}
