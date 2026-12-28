"""Monstro, Furia Selvagem: ergue uma carta na lingua e urra para ela duas vezes; a cada urro ela e a carta crescem, ate a carta ter o dobro."""
G = Gesto(dur=2.3).gruda(1, .05, 1.62, "garfo", .30, gira=0, entra=0, y=-.30, fixo=True)
G.afunda = .9
G.k(.085, "carta1.s 0")
G.k(.15, "carta1.s .85", "sai")
G.alcanca(.12, .1, -1.40, garfo=-12)
G.k(.12, "corpo.z -.08 olhos.z -.04", "vai")
# ergue ao lado do rosto, como bandeja
G.alcanca(.42, 1.32, -.34, c1=46, c2=60, garfo=-14, abre=.15)
G.k(.42, "corpo.x -.52 corpo.z .02 corpo.vira 22 corpo.gira 5 olhos.x .10 olhos.z .02 olhos.bravo .7 boca.abre .15", "vai")
G.alcanca(.98, 1.36, -.34, c1=46, c2=60, garfo=-14, abre=.15, chega="")
# dois urros, cada um precedido de folego
for i, (t, s, c) in enumerate(((.62, 1.12, 1.25), (1.06, 1.26, 1.70))):
    s0, c0 = ((1, .85), (1.12, 1.25))[i]
    G.k(t, "corpo.s %.2f corpo.z %.2f corpo.gira 8 corpo.x -.66 corpo.y -.6 boca.abre .10 boca.fecha .5 olhos.bravo 1 carta1.s %.2f" % (s0 * .91, -.06, c0), "vai")
    G.k(t + .10, "corpo.s %.2f corpo.z .10 corpo.gira -8 corpo.x -.54 corpo.y .5 boca.abre %.2f boca.fecha 0 olhos.bravo .6 olhos.z .14" % (s * 1.05, 1.05 + .1 * i), "sai")
    G.k(t + .13, "carta1.s %.2f" % (c * 1.14), "sai")
    G.k(t + .20, "corpo.s %.2f carta1.s %.2f" % (s, c), "vai")
    G.treme(t + .13, t + .32, "boca.x", .03, .03)
    G.treme(t + .13, t + .32, "carta1.tomba", 9, .03)
    G.k(t + .32, "corpo.s %.2f corpo.gira -7 corpo.x -.56 corpo.y .5 boca.abre %.2f olhos.z .14 corpo.z .10 carta1.s %.2f" % (s, 1.0 + .1 * i, c))
G.alcanca(1.40, 1.46, -.34, c1=46, c2=60, garfo=-14, abre=.15, chega="")
# bate a carta na mesa
G.k(1.52, "corpo.z .20 corpo.x -.30 corpo.gira 6 corpo.vira 0 boca.abre .5 corpo.s 1.26 olhos.x 0 olhos.bravo 1", "vai")
G.alcanca(1.50, 1.0, .25, c1=60, c2=60, garfo=-14, abre=.5)
G.alcanca(1.62, .10, -1.20, y=.8, c1=0, c2=0, garfo=0, abre=.5, chega="entra")
G.k(1.63, "corpo.z .08 corpo.x 0 corpo.gira 0 corpo.y .5", "entra")
G.k(1.62, "carta1.s 1.70 carta1.x .1 carta1.z -2.3 carta1.y .5")
G.k(1.74, "carta1.s 1.70")
G.k(1.86, "carta1.s 0", "vai")
# desincha bufando
G.k(1.72, "corpo.s 1.26 corpo.z .05 boca.abre .5 lingua.comp 1.4")
G.k(1.94, "corpo.s .96 corpo.z .03 corpo.y 0 boca.abre 0 boca.largo .7 olhos.z 0 lingua.comp .4 lingua.mira 0", "vai")
G.k(2.06, "corpo.s 1.02 olhos.bravo 1 boca.largo .6", "vai")
G.k(2.3, VOLTA + "corpo.s 1 olhos.bravo 0 boca.largo 0 corpo.z 0", "vai")
