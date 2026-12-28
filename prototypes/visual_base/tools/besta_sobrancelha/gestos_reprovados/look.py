"""Pensando: a sobrancelha vira lagarta e passeia pela testa, de um lado ao outro, enquanto os olhos a seguem."""
G = Gesto(dur=4.0, laco=True)
G.k(0, VOLTA + "sob.x 0 sob.z 0 sob.gira 0 corpo.x 0 corpo.gira 0 corpo.z 0 olhos.x 0 olhos.z 0 olhoE.bravo .35 olhoD.arregala .15 boca.fecha .75 boca.x 0")
# (chega em, x da lagarta depois do passo): junta, depois estica
de = 0
for t, x, d in ((.10, -.40, .84), (1.35, .02, .72), (2.07, .42, .72), (3.15, 0, .74)):
    meio = de + (x - de) * .30
    G.k(t, "sob.x %.2f sob.lagarta .06%s" % (de, "" if t < .5 else " sob.prancha %.2f" % (.8 if de else .25)))
    G.k(t + d * .50, "sob.x %.2f sob.lagarta .95 sob.grossa 1.12 sob.gira %.1f" % (meio, -5 * np.sign(x - de)), "vai")
    G.k(t + d, "sob.x %.2f sob.lagarta .06 sob.grossa 1 sob.gira %.1f sob.prancha %.2f" % (x, -4 * x, .8 if x else .25 if t < 3 else 0), "vai")         # estica reta, deitada na testa, sem encostar no olho
    G.k(t + d * .62, "olhos.x %.3f" % (de * .42))
    G.k(t + d + .06, "olhos.x %.3f olhos.z .055" % (x * .42), "vai")
    G.k(t + d + .10, "corpo.gira %.1f boca.x %.3f corpo.x %.3f" % (-9 * x, -x * .12, x * .10), "vai")
    de = x
G.k(.50, "sob.alta .16", "vai")
G.k(3.40, "sob.alta .16")
G.k(4.0, "sob.alta 0")
G.k(1.60, "corpo.z .04")
G.k(2.6, "corpo.z .015")
G.k(.94, "olhoE.bravo 0 olhoD.arregala .15 olhoE.arregala .15 olhoD.bravo .35")
G.k(1.30, "olhoE.bravo 0 olhoE.arregala .15 olhoD.bravo .35 olhoD.arregala 0")
G.k(2.1, "olhoE.bravo .55 olhoE.arregala 0 olhoD.bravo 0 olhoD.arregala .35", "vai")
G.k(3.1, "olhoE.bravo .55 olhoD.arregala .35")
