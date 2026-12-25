"""Atacar, quando ganha a batalha: de olho fechado, calmo demais, ele tira a propria aureola, gira-a na ponta da asa como uma
moeda e a arremessa em quem olha. Ela bate no vidro e volta como bumerangue, enquanto os tracos a seguem com a cabeca; a asa
esquerda a apara sem olhar, roda-a como prato e a pousa no lugar, torta. Um toquinho da outra asa a endireita."""
from corpo import E0, REST

CLIP = {
    "n": 60, "hit": 16,
    "keys": [
        (0, dict(REST)),
        # calma absoluta: o olho fecha, as asas sobem devagar, o corpo recua
        (2, dict(ho=2.5, hb=-.05)), (4.8, dict(ho=2.5, hb=0)),
        (.4, dict(wf=0, wb=0, wup=0, wx=0, wn=0, ws=0, z=0)), (5.6, dict(wf=32, wb=16, wup=.14, wx=.12, wn=8, ws=.08, z=-.9)),
        # a asa direita mergulha, engancha a aureola e a poe para girar na ponta
        (4.2, dict(rf=0, rx=0, rup=0, rb=0)), (5.8, dict(rf=-14, rx=-.10, rup=-.26, rb=-12)), (7.8, dict(rf=8, rx=.12, rup=.08, rb=10)),
        (5, dict(hx=0, hup=0, hy=0, hz=0, sk=1, aup=0, bup=0, cup=0)),
        (5.8, dict(hx=.10, hup=.02, ho=20)), (7.8, dict(hx=1.08, hup=1.34, ho=90, sk=0, aup=-.24, bup=-.34, cup=-.24)),
        # arma: o corpo torce para tras, a outra asa aponta
        (6, dict(roll=0, x=0)), (10.7, dict(roll=11, x=.08, rf=18, z=-1.3, hx=1.12, hup=1.40)),
        # arremessa; os tracos ficam no ar, espantados
        (10.4, dict(up=0)), (10.8, dict(hx=1.10, hup=1.40, hz=0, hy=300)), (13, dict(hx=.62, hup=.86, hz=2.2)),
        (13, dict(rf=-66, rx=.20, rup=-.02, rb=-34, roll=-7, x=-.06), "o"),
        (10.4, dict(lf=0, lx=0, lb=0)), (12.6, dict(lf=-34, lx=.12, lb=-14)),
        (11, dict(al=0, bl=0, cl=0, sf=0, sg=0)), (13, dict(al=.30, bl=.42, cl=.30, sf=0, aup=-.16, bup=-.22, cup=-.16), "o"),
        (16, dict(hx=0, hup=.18, hz=6.6, hy=540, roll=0, x=0, z=-1.3, up=.20)),
        # em cruz, simetrico, dentro do aro
        (13, dict(wf=32, wb=16, wx=.12)), (16, dict(rf=0, lf=0, rx=0, lx=0, rb=0, lb=0, rup=0, ws=.10, wn=14, wf=10, wb=4, wx=.02)), (17.8, dict(wf=14, wb=6, wn=14, wx=.02)), (20.4, dict(wf=32, ws=0, wn=8, wb=16, wx=.12)),
        # bate no vidro
        (15.4, dict(hq=0, sh=0)), (16.2, dict(hq=.16, sh=.5), "i"), (17.6, dict(hq=.12, sh=.2)), (19, dict(hq=0, sh=0)),
        (17.6, dict(hx=0, hup=.18, up=.20, hz=6.6, hy=540, z=-1.3, al=.30, bl=.42, cl=.30, sf=0, aup=-.16, bup=-.22, cup=-.16)),
        # volta por fora, pela direita e por cima
        (20.4, dict(hx=.74, hup=.92, hz=4.0, hy=650, al=0, bl=0, cl=0, sf=0, aup=-.24, bup=-.34, cup=-.24)),
        (23.4, dict(hx=1.04, hup=1.44, hz=1.4, hy=790)), (26, dict(hx=.50, hup=1.86, hz=.3)), (28.6, dict(hx=-.72, hup=1.55, hz=0)),
        (31, dict(hx=-1.14, hup=.96, hy=1080, ho=25)), (27, dict(ho=90, z=0, up=0)),
        # os tracos a seguem com a cabeca
        (17.6, dict(ar=0, br=0, cr=0, roll=0)), (21, dict(ar=40, roll=6)), (22, dict(br=36)), (24, dict(cr=36)),
        (25.4, dict(ar=22, br=20)), (28.4, dict(ar=-24, roll=-4)), (29.4, dict(br=-28, cr=8)),
        # e, na hora de aparar, disfarcam: olham para o outro lado; o preguicoso ainda espia
        (32, dict(ar=16, roll=3)), (32.8, dict(br=18, cr=-34)), (34.4, dict(cr=-34)), (36, dict(cr=14)), (36.4, dict(ar=16, br=18, roll=3)),
        # a asa esquerda espera, em pe
        (24, dict(wf=32, wup=.14, wx=.12, rf=0, lf=0, rx=0, lx=0, lup=0)),
        (29, dict(wf=0, wb=0, wup=0, wx=0, wn=0, rf=0, rx=0, lf=42, lx=.32, lup=.12)),
        (31.4, dict(lup=0)), (33.4, dict(lup=.12)), (35.6, dict(lf=42, lx=.32, lup=.12)),
        (31.4, dict(hup=.84)), (33.4, dict(hup=.97)),
        # prato
        (31, dict(hr=0)), (32.2, dict(hr=15, ho=15)), (33.6, dict(hr=-14, ho=34)), (35, dict(hr=11, ho=17)), (36.4, dict(hr=-4, ho=26)),
        # pousa, torta: os tracos pulam por cima dela, um de cada vez
        (35.2, dict(aup=-.08, ax=0)), (36.6, dict(hx=-1.14, hup=.97, sk=0, bup=-.10, cup=-.06)), (38.4, dict(hx=-.50, hup=.50)),
        (37.4, dict(aup=.56, ax=.10, ar=0, roll=0)), (39, dict(bup=.48, br=0)), (40.6, dict(cup=.34, cr=0, hx=0, hup=0, hr=15, ho=E0, sk=1)),
        (41, dict(aup=.09, ax=0)), (43.6, dict(aup=0)), (42.2, dict(bup=0)), (44.4, dict(cup=0)),
        (39.6, dict(st=0)), (41.2, dict(st=-.07)), (43.4, dict(st=.02)), (45.4, dict(st=0)),
        (36.8, dict(lf=54, lup=.20)), (39, dict(lf=-14, lx=.16, lup=0)), (43.4, dict(lf=0, lx=0)),
        # o toquinho
        (45, dict(rf=0, rup=0, rx=0, rb=0, hr=15)), (47, dict(rf=-22, rup=-.12, rb=-16)), (48.8, dict(rf=30, rup=.04, rx=-.14, rb=16), "i"),
        (48.4, dict(hr=15)), (50.2, dict(hr=-5), "o"), (53, dict(hr=0)), (54, dict(rf=0, rup=0, rx=0, rb=0)),
        # e pisca, satisfeito
        (51, dict(ho=E0, hb=0, st=0)), (53, dict(ho=3, hb=-.10, st=.04)), (55, dict(ho=3, hb=-.10)), (57, dict(ho=E0, hb=0, st=0)),
        (60, dict(REST, ho=E0, hy=1080)),
    ],
}
