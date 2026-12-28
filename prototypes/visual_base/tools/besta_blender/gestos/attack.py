"""Atacar: o bote da cobra. Recolhe-se longe, estreita os olhos e salta de bocarra aberta na sua cara; crava as presas e rasga para baixo."""
G = Gesto(dur=1.45, batida=.50)
# mira: a lingua prova o ar e some
G.k(.08, "olhos.bravo 1 lingua.comp 1.4 lingua.garfo 10 lingua.s .1 corpo.z -.04", "sai")
G.k(.15, "lingua.comp .25 lingua.garfo -10", "entra")
G.k(.17, "lingua.comp 0")
# recolhe para o fundo, como mola
G.k(.10, "corpo.y 0 corpo.x 0 corpo.gira 0 boca.fecha 0")
G.k(.32, "corpo.y -3.4 corpo.z .20 corpo.x .10 corpo.gira -8 corpo.sz .90 corpo.sx 1.06 boca.fecha .9 olhos.z -.05", "vai")
G.k(.37, "corpo.y -3.6 corpo.z .22 corpo.gira -9 boca.fecha .9")
# salta: a boca abre no caminho
G.k(.38, "boca.abre 0")
G.k(.405, "boca.fecha 0", "lin")
G.k(.45, "boca.abre 1.15 olhos.z .16", "sai")
G.k(.475, "corpo.y 3.7 corpo.z .02 corpo.x 0 corpo.gira 4 corpo.sz 1.06 corpo.sx 1", "entra")
# crava
G.k(.505, "boca.abre 1.15 olhos.z .16")
G.k(.54, "boca.abre 0 boca.largo .5 olhos.z .02", "entra")
# rasga para baixo e para o lado
G.k(.54, "corpo.z -.02 corpo.y 3.75 corpo.gira 4")
G.k(.64, "corpo.z -.40 corpo.x -.16 corpo.gira 17 corpo.y 3.3 corpo.sz 1.05", "sai")
G.k(.70, "corpo.z -.42 corpo.x -.17 corpo.gira 18 corpo.y 3.1 olhos.bravo 1 boca.largo .5")
G.k(.92, "corpo.z .06 corpo.x .02 corpo.gira -3 corpo.y 0 corpo.sz 1", "vai")
# volta lambendo as presas
G.k(.84, "lingua.comp 0 lingua.s 0")
G.lambe(.88, .40)
G.k(.96, "olhos.bravo 1 boca.largo .5 corpo.gira -3")
G.k(1.12, "olhos.bravo .3 olhoD.fecha .9 corpo.gira 3 corpo.z 0", "vai")
G.k(1.24, "olhoD.fecha .9")
G.k(1.45, VOLTA + "olhos.bravo 0 olhoD.fecha 0 boca.largo 0 corpo.gira 0 corpo.x 0 olhos.z 0")
