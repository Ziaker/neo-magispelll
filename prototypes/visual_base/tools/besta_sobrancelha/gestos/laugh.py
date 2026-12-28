"""Venceu: chega perto para manter a pose, a bochecha enche de riso preso e estoura; ela se cala, encara... e desaba em gargalhada outra vez."""
G = Gesto(dur=3.70)
G.k(.05, "corpo.y 0 corpo.z 0")
G.k(.36, "corpo.y 1.5 corpo.tomba 6 boca.fecha .9 olhos.bravo .4 sob.alta .05", "vai")
G.k(.56, "boca.fecha .9 boca.cheia 0 olhos.bravo .4 olhos.feliz 0 corpo.z 0")
# prende o riso: dois soquinhos, a bochecha cresce
G.k(.70, "boca.fecha .2 boca.cheia .55 corpo.z .07", "sai")
G.k(.80, "corpo.z 0 boca.cheia .55 boca.fecha 0")
G.k(.90, "boca.cheia 1 corpo.z .10 corpo.sx 1.05 olhos.bravo 0 olhos.fecha .8 sob.alta .10", "sai")
G.k(1.02, "corpo.z -.06 boca.cheia 1.05 corpo.sx 1.06 corpo.sz .94 olhos.fecha .8 boca.abre 0 corpo.y 1.6 corpo.tomba 8")
# estoura
G.k(1.12, "boca.cheia 0 boca.abre 1.1 olhos.fecha 0 olhos.feliz 1 corpo.z .22 corpo.sx 1 corpo.sz 1.05 corpo.tomba -18 corpo.y .4", "sai")
def ri(t, n, d, gx, base=0):
    for i in range(n):
        s = 1 if i % 2 else -1
        G.k(t + d * (i + .5), "boca.abre .56 corpo.z .0", "vai")
        G.k(t + d * (i + 1), "boca.abre %.2f corpo.z .17 corpo.gira %.1f" % (1.05, base + gx * s), "vai")
G.k(1.12, "corpo.gira 0")
ri(1.12, 4, .19, 7)
G.k(1.90, "boca.abre 1.05 olhos.feliz 1 corpo.tomba -16 corpo.y .4 corpo.sz 1.03 sob.alta .10 corpo.x 0")
# cala e encara
G.k(2.06, "boca.abre 0 boca.fecha .9 olhos.feliz 0 olhos.bravo .5 corpo.z 0 corpo.gira 0 corpo.tomba 7 corpo.y 1.5 corpo.sz 1 sob.alta 0", "vai")
G.k(2.50, "boca.fecha .9 olhos.bravo .5 olhos.feliz 0 corpo.tomba 7 corpo.y 1.5 corpo.z 0 corpo.gira 0 corpo.x 0 boca.cheia 0 boca.abre 0")
G.k(2.60, "boca.fecha 0 boca.cheia .8 corpo.z -.05", "sai")
G.k(2.64, "boca.cheia .8 boca.abre 0")
# desaba de lado
G.k(2.74, "boca.cheia 0 boca.abre 1.12 olhos.bravo 0 olhos.feliz 1 corpo.gira 22 corpo.x -.20 corpo.z .10 corpo.tomba -14 corpo.y .3 sob.alta .10", "sai")
ri(2.74, 3, .17, 5, 20)
G.k(3.25, "corpo.x -.20 corpo.tomba -14 olhos.feliz 1 sob.alta .10")
G.k(3.42, "boca.abre 0 boca.largo .9 corpo.gira 0 corpo.x 0 corpo.z 0 corpo.tomba 0 corpo.y 0", "vai")
G.k(3.52, "boca.largo .9 olhos.feliz 1 sob.alta .06")
G.k(3.70, VOLTA + "boca.largo 0 olhos.feliz 0", "vai")
