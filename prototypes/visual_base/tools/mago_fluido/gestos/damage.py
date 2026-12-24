"""Receber dano: a pancada amassa a copa e o joga para tras. O tentaculo pega a estrela pela ponta antes que ela va
embora, os dois se sacodem feito cachorro molhado e voltam a guarda num estalo, de cara fechada."""

CLIP = {
    "n": 38, "drag": 1.15,
    "keys": [
        (0, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
        # a pancada: tudo amassa no mesmo instante, com a cauda espirrando para fora
        (1.6, dict(x=.05, up=-.14, z=-.4, roll=7, pitch=8, st=-.40, puff=.20, m=-.12, sm=-.3, lean=4, c1=6, c2=-14, c3=-16, wa=0), "o"),
        # estica no rebote enquanto e jogado para tras
        (5, dict(x=-.34, up=.18, z=-1.5, roll=-13, yaw=-14, pitch=-16, st=.16, puff=-.06, m=.28, sm=0, lean=-8, c1=-10, c2=-34, c3=0, ln=.10, aim=0, fr=-.14, fl=.10)),
        # pega a estrela no ar, pela ponta dela
        (9, dict(x=-.22, up=.08, z=-1.35, roll=-10, yaw=-9, pitch=-6, st=.04, m=.14, sm=-.2, lean=-2, c1=-4, c2=-30, c3=-16, ln=.34, aim=1, ox=-.21, ou=.02, fr=0, fl=0)),
        (13, dict(x=-.10, up=-.10, z=-.7, roll=-3, yaw=-2, pitch=6, st=-.14, m=-.10, sm=-.8, lean=2, c1=4, c2=-14, c3=4, ln=.05, aim=1, ox=-.19, ou=.08)),
        # sacode
        (15.5, dict(aim=0, roll=14, x=.10, lean=5, z=-.35, st=0)), (18.2, dict(roll=-15, x=-.10, lean=-5, c1=0, c2=-10, c3=16, ln=0)), (20.9, dict(roll=10, x=.07, lean=3, z=-.05)), (23.4, dict(roll=-6, x=-.03, sm=-.6)),
        # junta e estala de volta a guarda, de cara fechada
        (25.6, dict(st=-.12, up=-.08, roll=1, x=0, z=-.1, pitch=4, yaw=0, lean=2, c2=-2, c3=26, m=-.10, sm=-.7)),
        (28.2, dict(st=.14, up=.08, z=.95, roll=-3, pitch=11, sm=-1.0, jaw=4, m=-.12, lean=2, c2=-34, c3=6, ln=.03, wa=.3), "o"),
        (31, dict(st=.10, up=.06, z=.85, roll=-3, pitch=10, sm=-.9, jaw=4)),
        (34.4, dict(st=-.04, up=-.02, z=.15, roll=1, pitch=1, sm=-.2, jaw=0, c2=-4, c3=14)),
        (38, dict(x=0, up=0, z=0, roll=0, yaw=0, pitch=0, m=0, sm=0, jaw=0, jx=0, st=0, puff=0, lean=0, c1=0, c2=0, c3=0, ln=0, wa=1.0, stiff=0, aim=0, tap=0, grab=0, sh=0)),
    ],
    "star": [
        (0, dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0)),
        (1.6, dict(x=1.36, up=.16, sq=-.26, spin=14, arm=-14), "o"),
        # voa, rodando
        (6, dict(x=1.78, up=.96, spin=120, sq=.08, arm=6, z=-.4)),
        (9, dict(x=1.72, up=1.12, spin=176, sq=0, z=-.7)),
        # fisgada: volta de tranco
        (13, dict(x=1.36, up=.40, spin=300, sq=.10, arm=-6, z=-.4)),
        # se sacode no mesmo compasso
        (15.5, dict(x=1.68, up=.12, spin=390, sq=-.10, arm=8, z=-.2)), (18.2, dict(x=1.24, up=.34, spin=326, sq=.04, arm=-8)),
        (20.9, dict(x=1.58, up=.12, spin=386, sq=-.06, arm=8, z=0)), (23.4, dict(x=1.18, up=.30, spin=346, arm=-6)),
        (25.6, dict(x=1.10, up=.12, spin=360, sq=-.16, arm=0)),
        # pula para a guarda junto com ele
        (28.6, dict(x=1.24, up=.48, sq=.08, pop=.20, arm=12, z=.5), "o"), (31, dict(x=1.22, up=.44, pop=.16, arm=10, z=.45)),
        (35, dict(x=1.02, up=.19, pop=0, sq=-.06, arm=0, z=.05)),
        (38, {**dict(x=1.0, up=.24, z=0, spin=0, flip=0, arm=0, hi=0, leg=0, sq=0, pop=0), "spin": 360}),
    ],
}
