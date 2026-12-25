"""Magia Numeral, 3-3-3 (Bencao Eterna): nascer do sol. As asas se fecham em casulo, tudo se recolhe, silencio. Desabrocha: as asas
se abrem embaixo, enormes, como quem ergue o sol; a aureola e o disco e os tres tracos sao os raios. A roda anda de terco em terco e
o raio que chega ao alto cresce: um, dois, tres. Com os tres grandes ela completa a volta, majestosa, e para. Depois tudo se recolhe
e a aureola fecha num olho feliz."""
from corpo import E0, REST

N = 104
CLIP = {
    "n": N,
    "keys": sorted([
        (0, dict(REST)),
        # respira fundo
        (4, dict(up=.09, wf=16, wx=.12, wn=8, ho=E0 + 9, st=.04, hs=0, hup=0, wt=0, ws=0, wz=0)),
        # casulo: fecha, encolhe e desce
        (10.5, dict(up=-.14, wt=180, ws=.58, wz=.95, wx=.05, wf=-4, wn=0, ho=1, hs=-.35, hup=.08, st=-.03, sl=-.35)),
        (22, dict(up=-.30, wt=180, ws=.42, wx=.02, wf=-8, ho=1, hs=-.45, st=-.08)),
        (25.4, dict(up=-.34, wt=180, ws=.36, wx=.01, wz=.95, wf=-9, wn=0, wup=0, hup=.08, ho=1, hs=-.45, st=-.13, sl=-.35)),
        (12, dict(car=0, rad=0)), (17, dict(car=1, rad=1, cr=0, sw=0)),
        # desabrocha: as asas primeiro, o sol sobe atras
        (29.6, dict(wt=0, ws=.62, wx=-.30, wup=-.92, wf=-16, wn=22, wz=-.2), "o"),
        (30, dict(up=0, st=.05)), (34, dict(st=0)),
        (26, dict(hup=.08, ho=1)), (31, dict(ho=90)), (34.5, dict(hup=1.06, hs=.20, sl=0), "o"),
        (25, dict(orb=-150)), (35, dict(orb=0, cr=.04, sw=.30), "o"),
        # um
        (35.4, dict(bl=0, hs=.20, ws=.62, wf=-16)), (37.6, dict(bl=.72, hs=.32, ws=.70, wf=-9), "o"), (41, dict(bl=.60, hs=.24, ws=.68, wf=-15)),
        # dois
        (39.4, dict(orb=0)), (45.6, dict(orb=120)),
        (44.6, dict(al=0, hs=.24, ws=.68, wf=-15)), (46.8, dict(al=1.12, hs=.34, ws=.76, wf=-8), "o"), (50.2, dict(al=1.0, hs=.27, ws=.74, wf=-14)),
        # tres
        (48.8, dict(orb=120)), (55, dict(orb=240)),
        (54, dict(cl=0, hs=.27, ws=.74, wf=-14)), (56.2, dict(cl=1.12, hs=.36, ws=.84, wf=-6), "o"), (60, dict(cl=1.0, hs=.30, ws=.80, wf=-13)),
        # completa a volta e para com um raio no alto
        (60, dict(orb=240)), (73.5, dict(orb=360)), (66, dict(wf=-16)), (74, dict(wf=-8, ws=.84, hs=.31)),
        (82, dict(orb=360, car=1, rad=1, al=1.0, bl=.60, cl=1.0, sw=.30, hs=.31, ho=90, hup=1.06, cr=.04, wx=-.30, wup=-.92, wf=-9, wn=22, ws=.84, wz=-.2, sg=0)),
        # recolhe: os raios encolhem e sobem ao leque, por fora do disco
        (85.5, dict(al=0, bl=0, cl=0, cr=.20)), (83, dict(car=1, rad=1)), (90, dict(car=0, rad=0, sg=.16)),
        (85, dict(ho=90, hs=.31, hup=1.06)), (92.5, dict(hs=0, hup=.02, sw=0)), (91.5, dict(ho=2, hb=0)), (92.5, dict(hb=-.12)),
        (95, dict(sg=0, wx=0, wup=0, wf=5, wn=0, ws=0, wz=0)),
        # olho feliz
        (98, dict(ho=2, hb=-.12, hup=0)), (101, dict(ho=E0 + 3, hb=0)), (100, dict(wf=0)),
        (92, dict(orb=360)),
        (N, dict(REST)),
    ], key=lambda k: k[0]),
}
