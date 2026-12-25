"""Atacar: estreita o olho, agarra a propria aureola, arma la atras e a arremessa em quem ve; ela volta como bumerangue e ele a veste de novo, vaidoso."""
G = Gesto(dur=1.45, batida=.50)
PEGA = "asa.sobe 48 asa.fora -.04 asa.z -.10 asa.y .5 asa.p1b 12 asa.p3 8"

# estreita o olho e abre as maos
G.k(.08, "corpo.z -.07 corpo.sz .93 corpo.sx 1.04 aureola.tomba -15 asa.fora .10 asa.sobe -12 traco.abre -6", "vai")
# pega pelos lados: a aureola vira disco
G.k(.18, PEGA + " aureola.tomba 73", "vai")
# arma: leva tudo para tras e para o alto, torcido
G.k(.16, "corpo.x .02 corpo.gira -2 corpo.y 0")
G.k(.30, "corpo.x .24 corpo.z .20 corpo.gira -20 corpo.y -1.1 corpo.sz 1.05 corpo.sx .97 aureola.s 1", "sai")
G.k(.36, "corpo.x .27 corpo.z .23 corpo.gira -23 corpo.y -1.3 aureola.x 0 aureola.z 0 aureola.y 0 aureola.vira 0 asa.sobe 48 asa.fora -.04 asa.z -.10 asa.y .5")
# arremessa: o corpo chicoteia primeiro, a aureola sai e cresce ate a batida
G.k(.45, "corpo.x -.16 corpo.z -.14 corpo.gira 13 corpo.y .5 corpo.sz .96 corpo.sx 1.02", "entra")
G.k(.50, "aureola.x .18 aureola.z .08 aureola.y 3.1 aureola.vira 0", "entra")
G.k(.50, "asa.sobe -26 asa.fora .08 asa.z -.06 asa.y .7 asa.p1b 0 asa.p3 0", "vai")
G.k(.53, "corpo.x -.18 corpo.gira 14 corpo.z -.17")
# batida: achata e ricocheteia
G.k(.50, "aureola.sx 1 aureola.sz 1")
G.k(.54, "aureola.sx 1.16 aureola.sz .88 aureola.y 3.15")
G.k(.60, "aureola.sx 1 aureola.sz 1")
# volta dando cambalhotas num arco por cima, do lado direito
G.k(.56, "aureola.tomba 73")
G.k(.70, "aureola.x 1.15 aureola.y .9", "vai")
G.k(.74, "aureola.z .98", "vai")
G.k(.84, "aureola.x .74 aureola.y -1.4")
G.k(.96, "aureola.x 0 aureola.z 0 aureola.y 0 aureola.tomba 433", "vai")
# sem chao, os tracos caem de susto, acompanham o voo de cabeca virada e recebem o tranco
for l, a in (("E", 0), ("M", .02), ("D", .06)):
    G.k(.08, "traco%s.z 0" % l)
    G.k(.18, "traco%s.z .27" % l, "vai")
    G.k(.46 + a, "traco%s.z .25 traco%s.gira 0" % (l, l))
    G.k(.60 + a, "traco%s.z -.12 traco%s.gira 8" % (l, l), "vai")
    G.k(.74 + a, "traco%s.z .05 traco%s.gira -30" % (l, l), "vai")
    G.k(.90 + a, "traco%s.z .02 traco%s.gira -8" % (l, l), "vai")
    G.k(1.02 + a, "traco%s.z .16 traco%s.gira 6" % (l, l), "vai")
    G.k(1.16 + a, "traco%s.z 0 traco%s.gira 0" % (l, l), "vai")
# espera de olho no alto e abre as maos
G.k(.66, "corpo.x .02 corpo.z -.02 corpo.gira -3 corpo.y 0 corpo.sz 1 corpo.sx 1", "vai")
G.k(.84, "corpo.x .06 corpo.z .08 corpo.gira -7 asa.sobe 16 asa.fora .20 asa.z .06 asa.y .4", "vai")
# agarra com um tranco
G.k(.96, PEGA, "entra")
G.k(1.04, "corpo.x -.18 corpo.z -.18 corpo.gira 11 corpo.y -.6 corpo.sz .86 corpo.sx 1.06", "sai")
G.k(.96 + 1 / 60, "aureola.tomba 73", "salto")
# veste, da uma ajeitada de lado e sorri
G.k(1.04, "aureola.sorriso 0 cabeca.gira 0 aureola.tomba 73 asa.sobe 48 asa.fora -.04 asa.z -.10")
G.k(1.17, "corpo.x .03 corpo.z .06 corpo.gira -3 corpo.y 0 corpo.sz 1.04 corpo.sx .98 aureola.tomba -4 aureola.sorriso .5 cabeca.gira -9", "vai")
G.k(1.19, "asa.sobe 34 asa.z .02", "vai")
G.k(1.17, "cabeca.z 0")
G.k(1.27, "cabeca.gira 7 cabeca.z .03 aureola.sorriso .5", "vai")
G.k(1.30, "corpo.x 0 corpo.z -.02 corpo.gira 0 corpo.sz 1 corpo.sx 1 asa.sobe -8 asa.fora .04 asa.z 0 asa.y 0 asa.p1b 0 asa.p3 0", "vai")
G.k(1.45, "corpo.z 0 cabeca.gira 0 cabeca.z 0 aureola.tomba 0 aureola.sorriso 0 asa.sobe 0 asa.fora 0 traco.abre 0")
