"""Susto: a carta bate na mesa, ele pula de olho arregalado, some atras das asas, espia por cima e disfarca de santo."""
G = Gesto(dur=1.1)
MAOS = "asa.y .55 asa.fora -.47 asa.z -.10 asa.sobe 56 asa.p1 0 asa.p1b 0 asa.p2 8 asa.p2b 4 asa.p3 18 asa.p3b 6"

# a batida: encolhe inteiro em 3 quadros, olho apertado, tracos para dentro
G.k(.05, "corpo.z -.20 corpo.sz .77 corpo.sx 1.15 aureola.tomba -21 traco.sai -.07 traco.estica .85 asa.sobe -24 asa.fora -.06 asa.curva 8", "sai")
# salta esticado e um pouco para tras
G.k(.10, "corpo.sz 1.26 corpo.sx .85", "vai")
G.k(.18, "corpo.z .50 corpo.x -.07 corpo.gira 5 corpo.sz .99 corpo.sx 1.01", "sai")
# o olho arregala 2 quadros depois e cada traco espeta no seu tempo
G.k(.08, "aureola.tomba -17 aureola.s 1")
G.k(.17, "aureola.tomba 73 aureola.s 1.18", "sai")
for l, t, v in (("E", .06, .38), ("M", .08, .46), ("D", .085, .38)):
    G.k(t, "traco%s.sai -.07 traco%s.estica .85" % (l, l))
    G.k(t + .09, "traco%s.sai %.2f traco%s.estica 1.55" % (l, v, l), "vai")
    G.k(t + .16, "traco%s.sai %.2f traco%s.estica 1.25" % (l, v - .06, l))
# as asas abrem por ultimo, maos espalmadas
G.k(.09, "asa.sobe -30 asa.fora -.04 asa.p1 4 asa.p2 4 asa.p3 4")
G.k(.20, "asa.sobe 12 asa.fora .30 asa.z .10 asa.p1 34 asa.p1b 12 asa.p2 4 asa.p2b 0 asa.p3 -34 asa.p3b -14", "sai")
# pendurado no ar, ainda subindo um fio
G.k(.29, "corpo.z .54 corpo.x -.10 corpo.gira 7 aureola.s 1.07 asa.sobe 18 asa.fora .27")
G.k(.36, "corpo.z .49 asa.sobe 26 asa.fora .20 asa.y .1")
# cai e se esconde: olho fechado atras das asas
G.k(.45, "corpo.z -.14 corpo.x .02 corpo.gira -3 corpo.sz 1.10 corpo.sx .94", "entra")
G.k(.50, "corpo.sz .82 corpo.sx 1.10 corpo.z -.22", "sai")
G.k(.36, "aureola.tomba 73 cabeca.z 0")
G.k(.49, MAOS + " aureola.tomba -8 aureola.s .94 traco.sai -.02 traco.estica .8 cabeca.z -.06", "vai")
G.k(.60, "corpo.z -.10 corpo.sz 1.02 corpo.sx .99 corpo.x 0 corpo.gira 0")
# espia: o rosto sobe por cima das asas, meio aberto, olhando de lado
G.k(.55, "cabeca.z -.06 cabeca.x 0 cabeca.gira 0 aureola.tomba -8 traco.sai -.02")
G.k(.67, "cabeca.z .36 cabeca.x .05 cabeca.gira -10 aureola.tomba 42 aureola.s 1 traco.sai .14 traco.estica 1", "sai")
G.k(.56, "asaD.z -.10 asaD.sobe 56")
G.k(.70, "asaD.z -.24 asaD.sobe 47")
G.k(.76, "cabeca.z .38 cabeca.x .08 cabeca.gira -12 aureola.tomba 38")
G.h(.75, "asa")
G.h(.77, "traco")
# disfarca: varre as asas em arco para os lados e volta a ser santo
G.k(.90, "aureola.tomba -6 cabeca.z .03 cabeca.x -.03 cabeca.gira 5 corpo.z .05 corpo.sz 1 corpo.sx 1", "vai")
G.k(.91, "asa.sobe -16 asa.fora .10 asa.z -.05 asa.y .1 asa.p2 0 asa.p2b 0 asa.p3 0 asa.p3b 0", "vai")
for l, t in (("E", .88), ("M", .92), ("D", .96)):
    G.k(t, "traco%s.sai -.03" % l, "vai")
G.k(1.1, "corpo.z 0 cabeca.z 0 cabeca.x 0 cabeca.gira 0 aureola.tomba 0 asa.sobe 0 asa.fora 0 asa.z 0 asa.y 0 traco.sai 0")
