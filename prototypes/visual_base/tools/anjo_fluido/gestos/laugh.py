"""Venceu: ele tenta nao rir. O olho feliz espia por cima da asa, que esconde a boca como leque; tres risinhos presos, o folego
preso, e a gargalhada escapa: a aureola escancara, as asas batem nos lados e os tracos pulam em canone, como notas. Percebe
que esta sendo visto: congela de boca aberta, com um traco ainda no ar, olha de lado, pigarreia, passa a asa na frente e, atras
dela, ja e santo outra vez. Quase: escapa um ultimo risinho."""
from corpo import E0, REST

LEQUE = dict(rf=-34, rx=-.24, rup=-.30, rz=.8, rt=180, rn=14, rs=.12, rb=8)
FORA = dict(rf=0, rx=0, rup=0, rz=0, rt=0, rn=0, rs=0, rb=0)

CLIP = {
    "n": 70,
    "keys": [
        (0, dict(REST)),
        # olho feliz, e a asa sobe como leque
        (3.4, dict(ho=3, hb=-.36, hup=.17, sg=.04)),
        (.4, dict(FORA)), (1.8, dict(FORA, rf=-8, rx=.05)), (5, dict(LEQUE)),
        # tres risinhos presos
        (5.6, dict(st=0, up=0, hr=0, sg=.04, roll=0)),
        (6.8, dict(st=.11, up=.09, sg=.12, roll=3)), (8.2, dict(st=-.09, up=-.05, sg=.02)),
        (9.4, dict(st=.11, up=.09, sg=.12, roll=-3)), (10.8, dict(st=-.09, up=-.05, sg=.02)),
        (12, dict(st=.14, up=.11, sg=.14, roll=3)), (13.4, dict(st=-.08, up=-.04, sg=.02, roll=0)),
        # prende o folego
        (13.4, dict(sh=0, hb=-.36, sl=0, sf=0, pitch=0)), (16.4, dict(st=-.18, up=-.12, sh=.35, hb=-.44, sl=-.2, sf=-6)), (17.8, dict(st=-.20, up=-.13, sh=.45, ho=3, hb=-.44, sg=.02)),
        # estoura
        (17.4, dict(LEQUE, hup=.17, hs=0, lf=0, lx=0)),
        (20, dict(FORA, st=.16, up=.10, sh=0, ho=89, hb=0, hup=-.06, hs=.12, rx=.20, rf=24, lx=.20, lf=24, sl=.15, sf=10, sg=.13, pitch=-8, roll=0), "o"),
        (21.4, dict(rf=24, lf=24, ho=89, st=.13, roll=0)),
        # ha, ha, ha: abre e quase fecha, e as asas batem nos lados
        (23.2, dict(ho=27, st=-.12, up=-.08, rf=-40, lf=-40, hs=.04, sg=.06, pitch=6, roll=-4)),
        (25, dict(ho=86, st=.13, up=.09, rf=18, lf=18, hs=.08, sg=.13, pitch=-6, roll=-5)),
        (26.8, dict(ho=27, st=-.12, up=-.08, rf=-40, lf=-40, hs=.04, sg=.06, pitch=6, roll=4)),
        (28.6, dict(ho=86, st=.13, up=.09, rf=18, lf=18, hs=.08, sg=.13, pitch=-6, roll=5)),
        (30.4, dict(ho=27, st=-.12, up=-.08, rf=-40, lf=-40, hs=.04, sg=.06, pitch=6, roll=0)),
        (32.2, dict(ho=88, st=.10, up=.08, rf=22, lf=10, hs=.10, sg=.12, pitch=-4, roll=-5)),
        # os tracos pulam em canone, como notas
        (20, dict(aup=0, bup=0, cup=0, ar=0, cr=0)),
        (21.6, dict(aup=.26)), (23.3, dict(aup=0)), (22.8, dict(bup=.28)), (24.5, dict(bup=0)), (24, dict(cup=.26)), (25.7, dict(cup=0)),
        (25.2, dict(aup=.26)), (26.9, dict(aup=0)), (26.4, dict(bup=.28)), (28.1, dict(bup=0)), (27.6, dict(cup=.26)), (29.3, dict(cup=0)),
        (28.8, dict(aup=.26)), (30.5, dict(aup=0)), (30, dict(bup=.28)), (32, dict(bup=.10, ar=0, br=0)), (30.8, dict(cup=0, cr=0)), (32.4, dict(cup=.40, cr=22, cx=.04, ar=-14, br=8)),
        # percebe que esta sendo visto: congela, com o preguicoso ainda no ar
        (39.4, dict(ho=88, st=.10, up=.08, rf=22, lf=10, hs=.10, sg=.12, pitch=-4, roll=-5, aup=0, bup=.10, cup=.40, cr=22, cx=.04, ar=-14, br=8, hy=0, hx=0, rx=.20, lx=.20, sl=.15, sf=10, hup=-.06)),
        # olha de lado; o traco desce de fininho
        (41.4, dict(hy=48, hx=.10, roll=0)), (45, dict(hy=48, hx=.10, ho=88)), (41.6, dict(cup=.40, cr=22, cx=.04)), (45.4, dict(cup=0, cr=0, cx=0, ar=0, br=0, bup=0)),
        # pigarreia, duas vezes
        (45, dict(st=.10, up=.08, hs=.10, sg=.12, sl=.15, sf=10, pitch=-4, rf=22, lf=10, rx=.20, lx=.20)),
        (47, dict(ho=4, hy=0, hx=0, hs=0, st=0, up=0, pitch=0, sg=0, sl=0, sf=0, hup=0, rf=0, lf=0, rx=0, lx=0)),
        (47.8, dict(ho=4)), (48.6, dict(ho=34, st=.08, pitch=8, up=.03)), (49.8, dict(ho=4, st=-.05, pitch=0, up=0)),
        (50.6, dict(ho=30, st=.07, pitch=7, up=.03)), (51.8, dict(ho=5, hb=-.16, st=0, pitch=0, up=0)),
        # passa a asa na frente: atras dela, ja e santo
        (50.6, dict(FORA)), (53.6, dict(rt=180, rz=.8, rx=-.66, rf=-24, rup=-.16, rn=10, rs=.10, rb=4)), (53, dict(ho=5, hb=-.16, hr=0)), (55, dict(ho=E0, hb=0)),
        (58.6, dict(rt=180, rz=.8, rx=.06, rf=-24, rup=-.14, rn=10, rs=.10)), (61, dict(FORA)),
        # um ultimo risinho escapa
        (62.4, dict(ho=E0, hb=0, st=0, up=0, sg=0, aup=0, bup=0, cup=0)), (63.8, dict(ho=4, hb=-.28, st=.09, up=.08, sg=.10)), (65.4, dict(ho=5, hb=-.24, st=-.05, up=-.02, sg=0)), (67.4, dict(ho=E0, hb=0, st=0, up=0)),
        (70, dict(REST)),
    ],
}
