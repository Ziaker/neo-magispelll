"""Susto: a carta do outro bate na mesa e o santo perde a pose. A aureola arregala, os tracos ficam em pe como cabelo e as
asas abrem duras. Depois ele se da conta: as asas alisam a aureola para baixo, a e b descem na hora, e ela encara, desconfiada,
o c, que ainda esta em pe. Ele desce. Nada aconteceu."""
from corpo import E0, REST

CLIP = {
    "n": 37,
    "keys": [
        (0, dict(REST)),
        # encolhe num piscar
        (1.4, dict(up=-.07, st=-.12, ho=4, wf=-10, wup=-.04, aup=-.04, bup=-.05, cup=-.03, al=0, bl=0, cl=0, ar=0, cr=0, wn=0, wx=0, ws=0, z=0)),
        # arregala, cabelo em pe, penas espetadas, corpo para tras
        (4, dict(up=.30, z=-.6, st=.10, ho=90, wx=.48, wup=.30, wf=4, wn=48, ws=.30)),
        (3.0, dict(aup=.30, al=1.0, ar=18)), (3.4, dict(bup=.34, bl=1.1)), (3.9, dict(cup=.30, cl=1.0, cr=-18)),
        # segura, tremendo de leve
        (3.4, dict(sh=0)), (5, dict(sh=.45)), (10, dict(sh=.25)), (13, dict(sh=0)),
        (13, dict(up=.25, z=-.55, st=.06, ho=88, wx=.46, wup=.28, wf=2, wn=44, ws=.27, wz=0, wb=0)),
        # se da conta: as asas vem por cima da aureola...
        (17.4, dict(up=.05, z=-.05, st=0, ho=60, wx=.36, wup=.24, wf=92, wn=0, ws=0, wz=.7, wb=16)),
        # ...e alisam para os lados e para baixo; ela vai fechando debaixo delas
        (23, dict(up=-.05, z=0, st=-.06, ho=7, wx=.20, wup=-.08, wf=44, wz=.6, wb=-16)),
        # a desce logo, b em seguida
        (13, dict(aup=.28, ar=18, bup=.32, cup=.28, cr=-18)), (18, dict(aup=.34, al=.95, ar=22, bup=.32, bl=1.0, cup=.36, cl=.95, cr=-22)),
        (20.6, dict(aup=.34, al=.95, ar=22)), (23, dict(aup=-.04, al=-.16, ar=0), "i"), (25, dict(aup=0, al=0)),
        (23, dict(bup=.32, bl=1.0)), (25.2, dict(bup=-.04, bl=-.16), "i"), (27.4, dict(bup=0, bl=0)),
        # semicerrada, desconfiada: vira para o que ficou em pe
        (23.6, dict(hr=0, hx=0)), (27, dict(hr=12, hx=.05, ho=7, wf=-4, wx=.05, wup=0, wz=0, wb=0, up=0, st=0)), (30.8, dict(hr=12, hx=.05, ho=7)),
        (27, dict(cup=.28, cl=1.0, cr=-38)), (30, dict(cup=.28, cl=.95, cr=-38)), (32.2, dict(cup=-.04, cl=-.18, cr=0), "i"), (34.4, dict(cup=0, cl=0)),
        # pose de santo
        (34.2, dict(hr=0, hx=0, ho=E0 + 3, wf=2, wx=0)),
        (37, dict(REST)),
    ],
}
