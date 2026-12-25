"""Parado: flutua respirando e os tracos cantam em onda; o direito cochila, a aureola percebe, a asa da um peteleco e ele acorda num pulo."""
G = Gesto(dur=6.0, laco=True, mola_traco=.6)

# respiracao: o corpo sobe e desce num oito lento, e as asas empurram o ar um pouco antes dele
for i in range(2):
    t = 3.0 * i
    G.k(t, "corpo.z 0")
    G.k(t + 1.5, "corpo.z .10")
    G.k(t + .75, "corpo.x .025")
    G.k(t + 2.25, "corpo.x -.025")
    G.k(t + .45, "asaE.sobe 9 asaE.fora .02")
    G.k(t + 1.30, "asaE.sobe -13 asaE.fora -.01")
    G.k(t + 2.30, "asaE.sobe 3 asaE.fora 0")
G.k(.50, "asaD.sobe 9 asaD.fora .02")
G.k(1.36, "asaD.sobe -13 asaD.fora -.01")
G.k(2.36, "asaD.sobe 4 asaD.fora 0")
# a aureola balanca de leve, com pose de santo
G.k(.90, "aureola.tomba 3 cabeca.gira -1.5")
G.k(2.10, "aureola.tomba -3 cabeca.gira 1.5")
# o corinho: esquerdo, meio, direito
for t in (.10, 1.50):
    for l, a in (("E", 0), ("M", .16), ("D", .34)):
        if l == "D" and t > 1:
            continue
        G.k(t + a, "traco%s.sai 0" % l)
        G.k(t + a + .30, "traco%s.sai .055" % l)
        G.k(t + a + .75, "traco%s.sai 0" % l)
# o direito boceja e vai tombando de sono, com duas pescadas
G.k(1.55, "tracoD.gira 0 tracoD.curva 0 tracoD.z 0")
G.k(2.10, "tracoD.gira -20 tracoD.curva -14")
G.k(2.26, "tracoD.gira -12 tracoD.curva -8", "vai")
G.k(2.76, "tracoD.gira -44 tracoD.curva -30 tracoD.z -.02")
G.k(2.90, "tracoD.gira -36 tracoD.curva -24", "vai")
G.k(3.40, "tracoD.gira -58 tracoD.curva -42 tracoD.z -.05")
# a aureola percebe e olha de lado; o do meio tambem
G.k(2.90, "aureola.vira 0 cabeca.x 0 cabeca.gira 1.5 aureola.tomba -3 tracoM.gira 0")
G.k(3.16, "aureola.vira 22 cabeca.gira -7 cabeca.x .04 aureola.tomba 6", "vai")
G.k(3.30, "tracoM.gira -13", "vai")
G.h(3.62, "aureola cabeca tracoM")
# a asa chega por cima, arma e da o peteleco
G.k(3.20, "asaD.sobe 6 asaD.p1b 0 asaD.z 0")
G.k(3.58, "asaD.sobe 46 asaD.fora -.10 asaD.z .02 asaD.p1b -8", "vai")
G.k(3.74, "asaD.sobe 42 asaD.p1b -10 asaD.p1 -5")
G.k(3.80, "asaD.sobe 60 asaD.fora -.17 asaD.p1b 9 asaD.p1 7", "entra")
# acorda num pulo
G.k(3.79, "tracoD.gira -58 tracoD.curva -42 tracoD.z -.05")
G.k(3.90, "tracoD.gira 16 tracoD.curva 14 tracoD.z .17", "sai")
G.k(4.04, "tracoD.gira -8 tracoD.curva -8 tracoD.z .02", "vai")
G.k(4.18, "tracoD.gira 4 tracoD.curva 3 tracoD.z .03", "vai")
G.k(4.34, "tracoD.gira 0 tracoD.curva 0 tracoD.z 0", "vai")
G.k(3.96, "asaD.sobe 40 asaD.fora -.06 asaD.p1b 0 asaD.p1 0", "vai")
G.k(4.40, "asaD.sobe -13 asaD.fora 0 asaD.z 0", "vai")
G.k(5.30, "asaD.sobe 3")
# todos em pose, e um sorrisinho de quem resolveu
G.k(3.80, "aureola.sorriso 0")
G.k(4.06, "aureola.vira 6 cabeca.gira 3 cabeca.x 0 tracoM.gira 3 aureola.sorriso .30 aureola.tomba 0", "vai")
G.k(4.45, "aureola.vira 0 cabeca.gira 0 tracoM.gira 0 aureola.sorriso .30")
G.k(5.10, "aureola.tomba 3 aureola.sorriso 0 cabeca.gira 1")
# o corinho volta afinado, os tres juntos
for l, a in (("E", 0), ("M", .05), ("D", .10)):
    G.k(4.55 + a, "traco%s.sai 0" % l)
    G.k(4.80 + a, "traco%s.sai .06" % l)
    G.k(5.25 + a, "traco%s.sai 0" % l)
