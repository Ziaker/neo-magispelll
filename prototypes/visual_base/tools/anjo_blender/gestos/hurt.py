"""Perdeu uma vida: os tracos caem um a um, ele cobre o rosto e solucha, espia por uma fresta se alguem viu e recomeca o drama; por fim se sacode, ofendido."""
G = Gesto(dur=3.0)
ESCONDE = "asa.y .75 asa.fora -.50 asa.z -.12 asa.sobe 54 asa.p1 2 asa.p1b 4 asa.p2 10 asa.p2b 4 asa.p3 20 asa.p3b 6"

# leva o choque: olho aberto, sem ar
G.k(.10, "corpo.z .06 corpo.sz 1.06 corpo.sx .97 aureola.tomba 38 asa.sobe 12 traco.sai .05", "sai")
G.k(.24, "corpo.z .04 aureola.tomba 32 traco.sai .03")
# os tracos murcham e caem um a um em cima da aureola
for l, t, z, g, x in (("E", .24, -.075, 44, -.02), ("M", .40, -.17, -86, -.12), ("D", .62, -.075, -44, .02)):
    G.k(t, "traco%s.gira 0 traco%s.z 0 traco%s.x 0 traco%s.curva 0" % (l, l, l, l))
    G.k(t + .13, "traco%s.gira %.0f traco%s.z %.3f traco%s.x %.2f" % (l, g, l, z, l, x), "entra")
    G.k(t + .18, "traco%s.z %.3f traco%s.gira %.0f" % (l, z + .055, l, g * .82), "sai")
    G.k(t + .24, "traco%s.z %.3f traco%s.gira %.0f traco%s.curva %.0f" % (l, z, l, g, l, 14 if g > 0 else -14), "vai")
# a cada queda a aureola cede e a boca entorta
G.k(.37, "cabeca.gira 0 cabeca.z 0")
G.k(.43, "cabeca.gira 6 cabeca.z -.04 aureola.tomba 10 aureola.sorriso -.35", "vai")
G.k(.58, "cabeca.gira -6 cabeca.z -.07 aureola.tomba 4 aureola.sorriso -.55", "vai")
G.k(.80, "cabeca.gira 3 cabeca.z -.10 aureola.tomba 2 aureola.sorriso -.80", "vai")
# as asas despencam
G.k(.30, "asa.sobe 12 asa.z 0")
G.k(.66, "asa.sobe -46 asa.z -.10 asa.p1b -14 asa.p2 -8 asa.p3 -10 corpo.z -.14 corpo.sz .95 corpo.sx 1.01", "vai")
G.h(.90, "asa corpo cabeca aureola")
# esconde o rosto
G.k(.92, "aureola.sx 1")
G.k(1.10, "aureola.sx .82 tracoE.x .10 tracoD.x -.10", "vai")          # encolhe para caber atras das maos
G.k(1.76, "aureola.sx .82")
G.k(1.90, "aureola.sx .96", "vai")
G.k(2.04, "aureola.sx .96")
G.k(2.12, "aureola.sx .82", "vai")
G.k(2.36, "aureola.sx .82")
G.k(2.48, "aureola.sx 1", "vai")
G.k(1.10, ESCONDE + " corpo.z -.18 cabeca.gira 0 cabeca.z -.08", "vai")
# solucos: sobe de uma vez, desce devagar, balancando os ombros
for i, t in enumerate((1.16, 1.36, 1.56)):
    q = 1 - .15 * i
    G.k(t, "corpo.z -.18 corpo.sz .96 asa.z -.12")
    G.k(t + .06, "corpo.z %.2f corpo.sz %.2f asa.z -.08 corpo.gira %.1f corpo.x %.2f" % (-.18 + .13 * q, .96 + .07 * q, (4 if i % 2 else -4) * q, (.04 if i % 2 else -.04) * q), "sai")
G.k(1.74, "corpo.z -.18 corpo.sz .97 corpo.gira 0 corpo.x 0 asa.z -.12")
# abre uma fresta e espia: sera que alguem viu?
G.k(1.76, "asaD.fora -.50 asaD.sobe 54 aureola.tomba 2 aureola.sorriso -.80 cabeca.x 0")
G.k(1.90, "asaD.fora -.16 asaD.sobe 34 aureola.tomba 48 aureola.sorriso 0 cabeca.x .10 cabeca.gira -8 cabeca.z .02", "vai")
G.k(2.04, "cabeca.x .13 cabeca.gira -10 aureola.tomba 44 asaD.fora -.14")
# viram: fecha na hora e capricha no drama
G.k(2.12, "asaD.fora -.50 asaD.sobe 54 aureola.tomba 0 aureola.sorriso -.8 cabeca.x 0 cabeca.gira 0 cabeca.z -.08", "vai")
G.k(2.10, "corpo.z -.18 corpo.gira 0 corpo.x 0")
G.k(2.24, "corpo.z .10 corpo.gira 13 corpo.x -.08 corpo.sz 1.06 corpo.sx .97", "vai")
G.k(2.34, "corpo.z .10 corpo.gira 14")
# desiste: larga as asas e se sacode, ofendido; os tracos voltam num pulo, o direito por ultimo
G.h(2.36, "asa cabeca aureola")
G.k(2.48, "corpo.z -.12 corpo.gira -5 corpo.x .03 corpo.sz .93 corpo.sx 1.03 aureola.tomba -14 aureola.sorriso -.2 cabeca.z .02", "vai")
G.k(2.56, "asa.sobe -34 asa.fora .10 asa.z -.04 asa.y .1 asa.p1 0 asa.p1b -8 asa.p2 0 asa.p2b 0 asa.p3 0 asa.p3b 0", "vai")
for l, t in (("E", 2.42), ("M", 2.48), ("D", 2.62)):
    G.h(t, "traco" + l)
    G.k(t + .11, "traco%s.gira 0 traco%s.z .12 traco%s.x 0 traco%s.curva 0" % (l, l, l, l), "vai")
    G.k(t + .22, "traco%s.z 0" % l, "vai")
G.k(2.57, "corpo.gira 5 corpo.x -.02 corpo.z 0", "vai")
G.k(2.66, "corpo.gira -3 corpo.x .01 corpo.sz 1 corpo.sx 1", "vai")
G.k(2.74, "asa.sobe 10 asa.p1b 0 asa.y 0", "vai")
G.k(2.76, "corpo.gira 0 corpo.x 0 traco.sai 0 cabeca.gira 6 aureola.tomba -8", "vai")
G.k(3.0, "corpo.z 0 cabeca.gira 0 cabeca.z 0 aureola.tomba 0 aureola.sorriso 0 asa.sobe 0 asa.fora 0 asa.z 0", "vai")
