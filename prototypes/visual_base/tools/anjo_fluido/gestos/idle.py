"""Parado, em laco de 6 s: flutua, solene. O traco da direita (o preguicoso) cochila e vai tombando; a aureola abre um olho
para ele, a asa o cutuca, os tres se poem em sentido, e a pose volta como se nada tivesse acontecido."""
from corpo import E0, REST

CLIP = {
    "loop": True, "n": 180, "hover": 4,
    "keys": [
        (0, dict(REST)),
        # pisca, sereno
        (16, dict(ho=E0)), (19, dict(ho=2, hb=-.05, sg=-.03)), (23, dict(ho=E0 + 5, hb=0, sg=.03)), (30, dict(ho=E0, sg=0)),
        # o da direita cochila: tomba em dois tempos, acorda um pouco, tomba de vez
        (34, dict(cr=0, cx=0, cup=0, al=0)),
        (52, dict(cr=24, cx=.03, cup=-.03)), (58, dict(cr=27, cx=.03, cup=-.035)), (61, dict(cr=4, cx=0, cup=.03)),
        (82, dict(cr=34, cx=.03, cup=.02)),
        # a aureola percebe: inclina e abre o olho para o lado dele
        (74, dict(hr=0, hx=0, ho=E0, roll=0, hy=0)), (84, dict(hr=9, hx=.04, ho=38, hy=10)), (96, dict(hr=10, hx=.04, ho=36, hy=10)),
        # os outros dois se inclinam para ver
        (80, dict(ar=0, br=0, bx=0)), (88, dict(ar=16, br=13, bx=.03)), (97, dict(ar=17, br=14)),
        # a asa direita sobe por fora e da um peteleco
        (74, dict(wx=0)), (84, dict(wx=.07)), (106, dict(wx=.07)), (114, dict(wx=0)), (86, dict(rf=0, rup=0, rx=0, rb=0, rk=0)), (94, dict(rf=-24, rb=-26, rup=-.02, rx=.10)), (101, dict(rf=50, rb=26, rup=.13, rx=.04, rk=14), "i"),
        # em sentido, os tres de uma vez; a aureola aprova e fecha
        (99, dict(cr=36, cx=.03, cup=.015)), (103, dict(cr=-20, cx=-.03, cup=.13, cl=.22), "o"), (108, dict(cr=6, cx=0, cup=0, cl=.05)), (114, dict(cr=0, cl=0)),
        (100, dict(ar=17, br=14, aup=0, bup=0)), (104, dict(ar=0, br=0, bx=0, aup=.06, bup=.09, al=.12, bl=.12), "o"), (112, dict(aup=0, bup=0, al=0, bl=0)),
        (105, dict(rf=40, rb=6, rup=.09)), (118, dict(rf=0, rb=0, rup=0, rx=0, rk=0)),
        (103, dict(hr=10, hx=.04, ho=37, hy=10)), (112, dict(hr=-3, hx=-.01, ho=12, hy=0)), (124, dict(hr=0, hx=0, ho=E0)),
        # respira fundo, abre as asas e volta a pose de santo
        (126, dict(st=0, wf=0, wx=0, wn=0, up=0)), (138, dict(st=.05, wf=14, wx=.05, wn=9, up=.05, hb=0)), (142, dict(ho=E0)), (147, dict(ho=3, hb=-.10)),
        (156, dict(st=-.02, wf=-6, wx=0, wn=0, up=-.02, ho=3, hb=-.12)), (164, dict(ho=E0 + 3, hb=0)), (172, dict(st=0, wf=0, up=0, ho=E0)),
        (180, dict(REST)),
    ],
}
