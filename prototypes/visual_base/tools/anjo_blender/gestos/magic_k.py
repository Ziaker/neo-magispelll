"""Reforco Angelical: os tracos viram uma barra de peso; ele puxa, treme, quase larga, puxa de novo ate la em cima e exibe o muque."""
G = Gesto(dur=2.8, batida=1.46)


def barra(t, z, chega="", torto=0.0, y=.9):
    """A barra na altura z: o do meio deitado e comprido, os dos lados em pe como anilhas."""
    G.k(t, "tracoM.x .40 tracoM.z %.3f tracoM.gira 90 tracoM.estica 2.95 tracoM.grosso .9 tracoM.y %.2f" % (z - .174, y), chega)
    G.k(t, "tracoE.x -.13 tracoE.z %.3f tracoE.gira -45 tracoE.estica 1.7 tracoE.grosso 2.0 tracoE.y %.2f" % (z - .258 + torto, y), chega)
    G.k(t, "tracoD.x .13 tracoD.z %.3f tracoD.gira 45 tracoD.estica 1.7 tracoD.grosso 2.0 tracoD.y %.2f" % (z - .260 - torto, y), chega)


def maos(t, z, chega="", sobe=16):
    """As asas seguram por baixo e por fora das anilhas."""
    G.k(t, "asa.fora -.13 asa.z %.3f asa.sobe %.0f asa.y 1.0" % (z + .02, sobe), chega)


# os tracos descem e deitam, um de cada vez
G.k(.08, "traco.sai .05 corpo.z .03", "vai")
G.k(.08, "traco.x 0 traco.z 0 traco.gira 0 traco.estica 1 traco.grosso 1 traco.y 0")
G.k(.17, "traco.sai 0")
barra(.36, -.78, "vai")
G.k(.36, "corpo.z -.06 corpo.sz .92 corpo.sx 1.04 aureola.tomba 0 aureola.sorriso 0 aureola.onda 0", "vai")
G.k(.12, "asa.sobe 10")
maos(.38, -.78, "vai", 4)
# respira e puxa: vai ate o rosto, treme...
barra(.50, -.80)
maos(.50, -.80, "", 2)
G.k(.50, "corpo.z -.12 corpo.sz .86 corpo.sx 1.07 aureola.tomba -8", "vai")
barra(.72, -.42, "vai")
maos(.72, -.42, "vai", 20)
G.k(.72, "corpo.z .02 corpo.sz 1.02 corpo.sx .99 aureola.tomba -21 aureola.sorriso -.35 cabeca.z .24", "vai")
for i in range(6):
    s = 1 if i % 2 else -1
    barra(.76 + i * .035, -.42 + .012 * s - i * .004, "", .03 * s)
    G.k(.76 + i * .035, "asaE.z %.3f asaD.z %.3f corpo.x %.3f" % (-.40 + .03 * s, -.40 - .03 * s, .012 * s))
# ... e afunda
barra(1.12, -.86, "vai")
maos(1.12, -.86, "vai", -4)
G.k(1.10, "corpo.z -.24 corpo.x 0 corpo.sz .78 corpo.sx 1.10 aureola.tomba -21 aureola.sorriso .10 cabeca.z .06", "vai")
# agora com o corpo inteiro: ate acima da cabeca
barra(1.42, 1.02, "vai4")
maos(1.43, .52, "vai4", 40)
G.k(1.38, "corpo.z .16 corpo.sz 1.16 corpo.sx .94", "vai4")
G.k(1.46, "aureola.tomba 48 aureola.cuia .60 aureola.sorriso .25", "vai")
G.k(1.30, "aureola.cuia 0 aureola.sorriso -.2")
# trava, com a barra ainda balancando
barra(1.50, .97)
maos(1.51, .48, "", 38)
G.k(1.24, "asa.p1 0 asa.p1b 0")
G.k(1.47, "asa.p1 12 asa.p1b 18 cabeca.z 0", "vai")
G.k(1.76, "asa.p1 10 asa.p1b 14")
G.k(1.50, "corpo.z .12 corpo.sz 1.06 corpo.sx .98")
barra(1.60, 1.0, "", .02)
barra(1.74, .99, "", -.02)
maos(1.74, .50, "", 39)
G.k(1.74, "corpo.z .13 cabeca.gira 0 aureola.tomba 46 aureola.cuia .60 aureola.sorriso .25")
# joga para o alto: os tracos se soltam e caem de volta no lugar
G.k(1.84, "corpo.z .02 corpo.sz .94 corpo.sx 1.03", "vai")
for l, t in (("E", 1.80), ("M", 1.84), ("D", 1.92)):
    G.h(t - .02, "traco" + l)
    G.k(t + .14, "traco%s.z %.2f traco%s.y .2 traco%s.estica 1.1" % (l, .84 if l != "M" else .94, l, l), "vai")
    G.k(t + .22, "traco%s.x 0 traco%s.gira 0 traco%s.y 0 traco%s.grosso 1" % (l, l, l, l), "vai")
    G.k(t + .32, "traco%s.z 0 traco%s.estica 1" % (l, l), "entra")
    G.k(t + .39, "traco%s.z .04" % l, "sai")
    G.k(t + .47, "traco%s.z 0" % l)
# o muque: para um lado, para o outro
G.k(2.00, "asa.fora .08 asa.z -.16 asa.sobe -8 asa.y .1 asa.p1 26 asa.p1b 40 asa.p2 16 asa.p2b 22 asa.p3 4", "vai")
G.k(2.06, "corpo.gira 9 corpo.x -.06 corpo.z .05 corpo.sz 1.05 corpo.sx .99 aureola.tomba 20 aureola.cuia .2 aureola.sorriso .55 cabeca.gira 5", "vai")
G.k(2.12, "asa.p1 30 asa.p1b 44 asaE.sobe 0")
G.k(2.24, "corpo.gira 9 corpo.z .02")
G.k(2.38, "corpo.gira -9 corpo.x .06 corpo.z .05 cabeca.gira -5 asaD.sobe 0 asaE.sobe -8", "vai")
G.k(2.24, "asa.p1 20 asa.p1b 28")
G.k(2.42, "asa.p1 30 asa.p1b 44", "vai")
G.k(2.54, "corpo.gira -9 corpo.z .03 corpo.sz 1 corpo.sx 1 cabeca.gira -5 aureola.tomba 16 aureola.cuia .1 aureola.sorriso .5")
G.k(2.8, "corpo.gira 0 corpo.x 0 corpo.z 0 cabeca.gira 0 cabeca.z 0 aureola.tomba 0 aureola.cuia 0 aureola.sorriso 0 asa.fora 0 asa.z 0 asa.sobe 0 asa.y 0 asa.p1 0 asa.p1b 0 asa.p2 0 asa.p2b 0 asa.p3 0", "vai")
