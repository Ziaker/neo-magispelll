"""A mesma cena para as tres opcoes: parada, desconfia, fica brava, leva um susto que arranca a sobrancelha do rosto, ri e descansa."""
G = Gesto(dur=8.3)
TUDO = "corpo.x 0 corpo.z 0 corpo.gira 0 corpo.vira 0 corpo.sx 1 corpo.sz 1 olhos.z 0 olhos.x 0 olhos.fecha 0 olhos.bravo 0 olhos.arregala 0 olhos.feliz 0 boca.x 0 boca.z 0 boca.fecha 0 boca.bico 0 boca.abre 0 boca.largo 0 "
G.k(0, TUDO + VOLTA)
# respira e pisca
G.k(.55, "corpo.z .05")
G.k(.62, "olhos.fecha 0 sob.alta 0")
G.k(.69, "olhos.fecha 1 sob.alta -.07")
G.k(.80, "olhos.fecha 0 sob.alta .02")
G.k(1.10, "corpo.z 0 " + VOLTA)
# desconfia: uma sobe, a outra aperta; duas sacudidas
G.k(1.10, "corpo.gira 0 corpo.vira 0 boca.x 0 olhos.bravo 0 olhos.arregala 0 olhos.x 0 boca.largo 0")
G.k(1.26, "sobD.alta -.10 sobE.alta -.05 corpo.z -.03 olhos.bravo .35", "vai")
G.k(1.42, "sobD.alta .36 sobD.arco .14 sobE.alta -.12 sobE.tilt .12 corpo.gira -5 corpo.vira 15 corpo.z .02 olhoE.bravo .85 olhoD.bravo 0 olhoD.arregala .55 boca.x .04 olhos.x .04", "sai")
G.k(1.92, "sobD.alta .32 sobD.arco .12 sobE.alta -.12 corpo.gira -6")
for i in (0, 1):
    G.k(2.02 + .22 * i, "sobD.alta .12 olhoD.arregala .35", "vai")
    G.k(2.12 + .22 * i, "sobD.alta .40 olhoD.arregala .6", "sai")
G.k(2.62, "sobD.alta .34 sobD.arco .12 sobE.alta -.12 sobE.tilt .12 corpo.gira -6 corpo.vira 15 corpo.z .02 olhoE.bravo .85 olhoD.arregala .55 boca.x .04 olhos.x .04 olhoD.bravo 0")
# brava: sobe tudo, desaba em cima dos olhos e o pelo fica em pe
G.k(2.90, "sob.alta .26 sob.tilt -.10 sob.arco 0 corpo.z .13 corpo.gira 0 corpo.vira 0 olhos.bravo 0 olhos.arregala .35 boca.x 0 olhos.x 0 boca.fecha 0 corpo.sz 1.04 corpo.sx .98 sob.grossa 1", "vai")
G.k(3.01, "sob.alta -.20 sob.tilt .46 corpo.z -.12 olhos.bravo 1 olhos.arregala 0 boca.fecha 1 corpo.sz .91 corpo.sx 1.07 sob.grossa 1.22", "entra")
G.k(3.20, "corpo.z -.04 corpo.sz 1 corpo.sx 1 sob.grossa 1.05 sob.alta -.16", "vai")
G.k(3.16, "sob.erica 0")
G.k(3.36, "sob.erica 1", "sai")
G.k(3.60, "sob.erica .72")
G.k(3.82, "sob.erica 1")
G.treme(3.26, 3.92, "corpo.x", .014, passo=.05, cai=False)
G.h(3.98, "corpo sob olhos boca")
# susto: encolhe e o rosto pula; a sobrancelha sai voando, paira, e volta quicando
G.k(4.10, "corpo.z -.12 corpo.sz .93 corpo.sx 1.05 sob.alta -.20 olhos.bravo 1 olhos.arregala 0 boca.fecha 1 boca.bico 0", "vai")
G.k(4.24, "olhos.bravo 0 olhos.arregala 1", "sai")
G.k(4.19, "boca.fecha 0 boca.bico 1 corpo.z .10 corpo.sz 1.09 corpo.sx .95 sob.grossa .92", "sai")
G.k(4.28, "sob.alta .90 sob.tilt -.40 sob.arco .10 sob.erica .55", "sai")
G.k(4.40, "corpo.z .05 corpo.sz 1 corpo.sx 1")
G.k(4.50, "olhos.z .03 sob.alta 1.0 sob.tilt -.18 sob.arco .04")
G.k(4.68, "olhos.z .11 sob.alta .90 sob.tilt -.55 sob.arco .14 sob.erica .4")
G.k(4.86, "sob.alta .98 sob.tilt -.20 sob.arco .04 olhos.arregala 1 boca.bico 1 corpo.z .05")
G.k(5.06, "sob.alta -.10 sob.tilt .06 sob.arco -.04 sob.erica 0", "entra")
G.k(5.02, "olhos.arregala .9 olhos.fecha 0 olhos.z .10 boca.bico 1 corpo.z .05 corpo.sz 1 corpo.sx 1 sob.grossa 1")
G.k(5.10, "olhos.arregala 0 olhos.fecha 1 olhos.z -.03 corpo.z -.10 corpo.sz .92 corpo.sx 1.06 sob.grossa 1.25 boca.bico .5")
G.k(5.21, "sob.alta .22 sob.grossa .95 corpo.z .02 corpo.sz 1.02 corpo.sx 1 olhos.z 0", "sai")
G.k(5.33, "sob.alta -.05 sob.grossa 1.1 olhos.fecha 1 boca.bico 0", "entra")
G.k(5.41, "sob.alta .07 sob.grossa 1 sob.arco 0", "sai")
G.k(5.50, "sob.alta 0 sob.tilt 0 olhos.fecha 0 corpo.z 0 corpo.sz 1", "vai")
# ri: o rosto sacode e a sobrancelha quica fora de compasso
G.k(5.62, "olhos.feliz 0 boca.abre 0 corpo.z -.03 sob.alta 0 corpo.gira 0 olhos.fecha 0 sob.tilt 0")
G.k(5.80, "olhos.feliz 1 boca.abre .82 corpo.z .10 corpo.gira 4 sob.alta .18 sob.tilt -.20 sob.arco .06", "sai")
for i in range(5):
    f = 1 - i * .13
    G.k(5.90 + .21 * i, "corpo.z %.3f boca.abre %.3f" % (-.02, .82 - .20 * f))
    G.k(6.00 + .21 * i, "corpo.z %.3f boca.abre %.3f corpo.gira %.2f" % (.10 * f, .82, (-4 if i % 2 == 0 else 4) * f))
    G.k(5.94 + .21 * i, "sob.alta %.3f sob.tilt %.3f" % (-.02, .02))
    G.k(6.045 + .21 * i, "sob.alta %.3f sob.tilt %.3f" % (.14 + .26 * f, -.34))
G.k(7.02, "olhos.feliz 1 sob.arco .06")
# descansa
G.k(7.36, "olhos.feliz 0 boca.abre 0 corpo.z 0 corpo.gira 0 " + VOLTA, "vai")
G.k(7.60, TUDO + VOLTA)
