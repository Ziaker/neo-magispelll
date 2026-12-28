"""Pensando: a lingua vira pendulo de relogio, os olhos vao junto no tique-taque; quando a ideia chega ela estala reta para cima."""
G = Gesto(dur=2.7, mole=.45)
G.k(.14, "corpo.z -.04 lingua.comp .55 lingua.s .3 boca.fecha .5", "vai")
G.k(.40, "corpo.z .16 corpo.gira 6 boca.fecha .9 olhoE.bravo .75 olhoD.arregala .4 olhos.z .03", "vai")
# tique-taque: a lingua chega, os olhos chegam um pouco depois, a cabeca pende para o outro lado
G.k(.36, "lingua.comp 1.75 lingua.s 0 lingua.garfo -10 lingua.larga 1.1", "vai")
for i, t in enumerate((.42, .78, 1.12, 1.44)):
    s, a = (1 if i % 2 == 0 else -1), (40, 44, 40, 30)[i]
    G.k(t, "lingua.ang %d corpo.x %.2f corpo.gira %.1f" % (a * s, -.07 * s, 4.5 * s), "vai")
    G.k(t + .05, "olhos.x %.2f olhos.z -.03" % (.10 * s), "vai")
    if i < 3:
        G.k(t + .20, "olhos.z .03")
G.k(1.12, "olhoE.bravo .75 olhoD.arregala .4 olhos.fecha 0")
G.k(1.22, "olhos.fecha .9", "vai")
G.k(1.34, "olhos.fecha .15")
# para no meio do caminho: a ideia vem chegando
G.k(1.58, "lingua.ang 6 lingua.comp 1.2 corpo.z .02 corpo.sz .92 corpo.sx 1.05 corpo.x 0 corpo.gira 0 olhos.x 0 olhos.fecha .5", "vai")
G.k(1.60, "corpo.z .12 olhoE.bravo .75 olhoD.arregala .4 boca.fecha .9")
G.k(1.66, "corpo.z -.02 olhos.fecha .6", "vai")
# estala para cima, por fora do olho
G.k(1.66, "lingua.ang 8 lingua.c1 0 lingua.comp 1.1")
G.k(1.78, "lingua.ang 112 lingua.c1 62 lingua.comp 3.5 lingua.garfo -22 lingua.larga 1.6", "sai")
G.k(1.77, "olhos.fecha 0 olhoE.bravo 0 olhos.arregala 1 olhos.z .12 olhos.x .04 corpo.z .20 corpo.sz 1.07 corpo.sx .97 corpo.x -.30 boca.fecha 0 boca.largo .7", "sai")
G.k(2.00, "corpo.z .14 corpo.sz 1 corpo.sx 1 olhos.arregala .95 lingua.comp 3.3 lingua.ang 112 lingua.c1 62 lingua.larga 1.55 corpo.x -.30 lingua.garfo -22 boca.largo .7 olhos.x .04 olhos.z .12")
# recolhe com um estalo e fica com cara de quem ja sabe
G.k(2.15, "lingua.comp .30 lingua.ang 20 lingua.c1 20 lingua.larga 1 lingua.garfo 0", "entra")
G.k(2.18, "olhos.arregala 0 olhos.bravo .9 boca.largo .9 corpo.x -.04 corpo.z -.05 olhos.z 0 olhos.x 0", "vai")
G.k(2.26, "lingua.comp .30 lingua.ang 0 lingua.c1 0 lingua.s .5")
G.k(2.44, "lingua.comp 1.12 lingua.s 1", "sai")
G.k(2.42, "olhos.bravo .9 boca.largo .8 corpo.z .02")
G.k(2.7, VOLTA + "olhos.bravo 0 boca.largo 0 corpo.x 0 corpo.z 0")
