"""Parado: respira e prova o ar com a lingua, como cobra; olha de lado, passa a lingua de uma presa a outra e sorri."""
G = Gesto(dur=6.0, laco=True)
for t in (0, 3.0):
    G.k(t, "corpo.z 0 boca.z 0")
    G.k(t + 1.5, "corpo.z .07")
    G.k(t + 1.62, "boca.z .025")
G.k(0, VOLTA + "lingua.onda 0 lingua.fase 0")
G.k(6.0, "lingua.fase 2160", "lin")
G.k(.4, "lingua.onda 7")
G.k(5.4, "lingua.onda 7")
for t in (1.55, 5.35):
    G.k(t, "olhos.fecha 0")
    G.k(t + .07, "olhos.fecha 1")
    G.k(t + .17, "olhos.fecha 0")
# prova o ar: recolhe e dispara duas vezes, o garfo treme
for i, t in enumerate((.55, .98)):
    G.k(t, "lingua.comp 1 lingua.garfo 0 lingua.s 1")
    G.k(t + .12, "lingua.comp .38 lingua.garfo -14 lingua.s .5 boca.z .05", "vai")
    G.k(t + .22, "lingua.comp %.2f lingua.garfo 24 lingua.s .15 lingua.ang %d boca.z .01" % (1.42 - .1 * i, 12 - 26 * i), "sai")
    G.k(t + .27, "lingua.garfo -10 lingua.c2 14")
    G.k(t + .32, "lingua.garfo 22 lingua.c2 -14")
    G.k(t + .37, "lingua.garfo -6 lingua.c2 10")
G.k(1.60, VOLTA, "vai")
# olha de lado, desconfiada
G.k(2.05, "olhos.x 0 olhos.bravo 0 corpo.vira 0 corpo.gira 0 boca.x 0")
G.k(2.30, "olhos.x -.11 olhos.bravo .75 corpo.vira -20 corpo.gira 3 boca.x -.04", "vai")
# a lingua vai a presa esquerda e varre o labio por cima ate a direita
G.k(2.45, VOLTA + "lingua.frente 0 boca.largo 0")
G.k(2.62, "lingua.comp 0 lingua.s .4", "vai")
G.lambe(2.66, 1.08, alto=-.06)
G.k(3.02, "olhos.x -.11 olhos.bravo .75 corpo.vira -20 corpo.gira 3 boca.x -.04 boca.largo 0")
G.k(3.52, "olhos.x .09 olhos.bravo .3 corpo.vira 16 corpo.gira -4 boca.x .04", "vai")
G.k(3.74, "boca.largo .2")
# sorriso satisfeito
G.k(3.98, "boca.largo .8 olhos.feliz .0 olhos.bravo .3", "sai")
G.k(4.05, "olhos.feliz .95 olhos.bravo 0", "vai")
G.k(4.55, "boca.largo .7 olhos.feliz .95 corpo.vira 12 corpo.gira -3 olhos.x .07 boca.x .03")
G.k(4.22, "lingua.comp 0 lingua.s .6 lingua.garfo -8")
G.k(4.62, VOLTA, "vai")
G.k(4.95, "boca.largo 0 olhos.feliz 0 corpo.vira 0 corpo.gira 0 olhos.x 0 boca.x 0", "vai")
