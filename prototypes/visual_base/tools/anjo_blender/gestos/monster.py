"""Protecao Divina: vira um brasao; a aureola cresce e e a borda, as asas fecham no meio como portoes, os tracos se plantam em cima como coroa; aguenta um golpe e nem treme."""
G = Gesto(dur=2.4, batida=.56)
FECHADO = "asa.sobe 33 asa.fora -.55 asa.z -.24 asaE.y .5 asaD.y .62 asa.fecha 0 asa.s 1.52 asa.p1 6 asa.p1b -4 asa.p2 6 asa.p3 14"

# junta forca
G.k(.13, "corpo.z -.16 corpo.sz .82 corpo.sx 1.10 aureola.tomba -14 asa.sobe -20 asa.fora .08 traco.sai -.04 traco.z 0", "vai")
# a borda abre, os tracos sobem e os portoes se armam dos lados
G.k(.36, "corpo.z .10 corpo.sz 1.04 corpo.sx .98 aureola.tomba 73 aureola.s 1.80 cabeca.z .22", "sai")
G.k(.14, "aureola.s 1 cabeca.z 0 asa.s 1 asa.fecha 0 asa.y 0")
G.k(.36, "traco.sai .04 traco.z .92 traco.estica 1.3", "sai")
G.k(.38, "asa.sobe 30 asa.fora .06 asa.z -.16 asa.y .6 asa.fecha 58 asa.s 1.40", "vai")
G.k(.44, "asa.fora .08 asa.fecha 62")
# fecham com um baque, e a coroa crava logo depois: um, dois, tres
G.k(.56, FECHADO, "entra")
G.k(.55, "aureola.s 1.76 cabeca.z .22 corpo.z .10")
G.k(.62, "aureola.s 1.86 corpo.z .02 corpo.sz .96 corpo.sx 1.03", "sai")
G.k(.74, "aureola.s 1.76 corpo.z .06 corpo.sz 1 corpo.sx 1", "vai")
for l, t in (("E", .58), ("M", .64), ("D", .72)):
    G.h(t - .04, "traco" + l)
    G.k(t + .04, "traco%s.sai .03 traco%s.z .60 traco%s.estica 1.1" % (l, l, l), "entra")
    G.k(t + .10, "traco%s.z .70 traco%s.estica 1.25" % (l, l), "sai")
    G.k(t + .18, "traco%s.z .65 traco%s.estica 1.2" % (l, l))
# firme, respirando
G.k(1.02, "corpo.z .08 aureola.s 1.78 asa.s 1.54")
# o golpe chega: recua, a borda ondula, e volta mais firme
G.k(1.04, "corpo.y 0 corpo.gira 0 aureola.onda 0 asa.s 1.52 aureola.sx 1.78")
G.k(1.11, "corpo.y -1.1 corpo.gira 5 corpo.z .14 aureola.onda .34 asa.s 1.40", "sai")
G.k(1.19, "aureola.onda -.22")
G.k(1.27, "aureola.onda .12")
G.k(1.35, "aureola.onda 0")
G.k(1.30, "corpo.y .5 corpo.gira -2 corpo.z .06 asa.s 1.60 aureola.s 1.86", "vai")
G.k(1.44, "corpo.y 0 corpo.gira 0 asa.s 1.52 aureola.s 1.76", "vai")
G.h(1.58, "asa aureola traco corpo cabeca")
# abre uma fresta e espia por entre os portoes, orgulhoso
G.k(1.60, "aureola.sorriso 0 aureola.cuia 0")
G.k(1.80, "asa.fecha 0 asa.fora -.10 asa.sobe 26 asa.s 1.24 asa.z -.16", "vai")
G.k(1.84, "aureola.s 1.12 aureola.tomba 44 aureola.cuia .60 aureola.sorriso .25 cabeca.z .12 corpo.z .08", "vai")
G.k(2.00, "aureola.tomba 40 cabeca.gira 6 corpo.z .06")
G.k(1.80, "cabeca.gira 0")
for l, t in (("E", 1.66), ("M", 1.72), ("D", 1.82)):
    G.h(t, "traco" + l)
    G.k(t + .24, "traco%s.sai .02 traco%s.z .04 traco%s.estica 1" % (l, l, l), "vai")
    G.k(t + .40, "traco%s.z 0 traco%s.sai 0" % (l, l))
G.k(1.96, "asa.y .2 asa.fora .10 asa.sobe 18 asa.s 1.12", "vai")
G.k(2.16, "asa.sobe -8 asa.fora .04 asa.s 1 asa.z 0 asa.y 0 asa.p1 0 asa.p1b 0 asa.p2 0 asa.p3 0", "vai")
G.k(2.4, "aureola.s 1 aureola.tomba 0 aureola.cuia 0 aureola.sorriso 0 cabeca.z 0 cabeca.gira 0 corpo.z 0 asa.sobe 0 asa.fora 0", "vai")
