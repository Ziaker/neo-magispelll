"""Pensando: o rosto inteiro pesa uma opcao de um lado e a outra do outro, cada vez mais depressa; trava, acha a jogada e bate os dentes de vontade."""
G = Gesto(dur=4.0, laco=True)
P = "corpo.x %.2f corpo.gira %.1f corpo.vira %.1f corpo.z %.2f olhos.x %.3f boca.x %.3f"
G.k(0, VOLTA + P % (0, 0, 0, 0, 0, 0) + " olhos.bravo 0 olhos.arregala 0 boca.fecha 0 boca.abre 0 boca.largo 0")
lado = lambda s, f: P % (.26 * s * f, -9 * s * f, 22 * s * f, -.05 * f, .06 * s * f, -.05 * s * f)
G.k(.12, P % (0, 0, 0, 0, 0, 0))
G.k(.42, lado(-1, 1) + " olhos.bravo .75 boca.fecha .8 sobE.alta -.07 sobD.alta .06", "vai")
G.k(.92, lado(-1, .9) + " sobE.alta -.07 sobD.alta .06")
G.k(1.24, lado(1, 1) + " sobE.alta .06 sobD.alta -.07", "vai")
G.k(1.62, lado(1, .9) + " sobE.alta .06 sobD.alta -.07")
G.k(1.84, lado(-1, .8), "vai")
G.k(1.96, lado(-1, .75))
G.k(2.14, lado(1, .7) + " olhos.bravo .75 boca.fecha .8 olhos.arregala 0 sobE.alta .06 sobD.alta -.07", "vai")
G.k(2.22, lado(1, .66))
# trava: achou
G.k(2.36, P % (0, 0, 0, .10, 0, 0) + " olhos.bravo 0 olhos.arregala .95 boca.fecha .3 sob.alta .17", "sai")
G.k(2.62, P % (0, 0, 0, .08, 0, 0) + " olhos.arregala .95 boca.fecha 0 boca.abre 0 sob.alta .16 olhos.bravo 0 corpo.y 0")
# bate os dentes, tres vezes bem abertas, chegando mais perto
for i in range(3):
    t = 2.64 + .22 * i
    G.k(t + .10, "boca.abre .56 corpo.z .09 corpo.y %.2f" % (.25 + .25 * i), "sai")
    G.k(t + .20, "boca.abre 0 corpo.z .02", "entra")
G.k(3.12, "olhos.arregala .95 olhos.bravo 0 sob.alta .16 boca.largo 0")
G.k(3.36, "olhos.arregala 0 olhos.bravo 1 boca.largo .7 sob.alta -.06 sob.tilt .08 corpo.y .8 corpo.z 0", "vai")
G.k(3.60, "olhos.bravo 1 boca.largo .7 sob.alta -.06 sob.tilt .08 corpo.y .8")
G.k(4.0, VOLTA + "olhos.bravo 0 boca.largo 0 corpo.y 0", "vai")
