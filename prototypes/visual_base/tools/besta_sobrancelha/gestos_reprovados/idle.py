"""Parado: respira e pisca; a sobrancelha se espreguica numa onda, como bicho que acorda, e ela fica desconfiada, com um lado erguido."""
G = Gesto(dur=6.0, laco=True)
G.k(0, VOLTA + "sob.fase 0 corpo.z 0 boca.z 0")
G.k(6.0, "sob.fase 2160", "lin")
for t in (0, 3.0):
    G.k(t, "corpo.z 0 boca.z 0")
    G.k(t + 1.5, "corpo.z .07")
    G.k(t + 1.62, "boca.z .025")
for t in (.70, 5.30):
    G.k(t, "olhos.fecha 0 sob.alta 0")
    G.k(t + .08, "olhos.fecha 1 sob.alta -.06")
    G.k(t + .20, "olhos.fecha 0")
    G.k(t + .30, "sob.alta 0")
# a onda corre de um lado ao outro e os olhos sobem para ver
G.k(1.25, "sob.onda 0 olhos.z 0 olhos.arregala 0")
G.k(1.70, "sob.onda .085 sob.alta .19")
G.k(1.78, "olhos.z .06 olhos.arregala .30 olhos.x -.04")
G.k(2.35, "sob.onda .085 sob.alta .19 olhos.x .05 olhos.z .06 olhos.arregala .30")
G.k(2.85, "sob.onda 0 sob.alta 0 olhos.z 0 olhos.x 0 olhos.arregala 0")
# desconfia de voce
G.k(3.10, VOLTA + "corpo.vira 0 corpo.gira 0 olhos.x 0 boca.x 0 olhoE.bravo 0 olhoD.arregala 0")
G.k(3.52, "sobD.alta .30 sobD.arco .12", "vai")
G.k(3.60, "corpo.vira 16 corpo.gira -5 olhoE.bravo .8 olhoD.arregala .5 olhos.x .05 boca.x .04 sobE.alta -.10 sobE.tilt .10", "vai")
G.k(4.45, "sobD.alta .26 sobD.arco .10 corpo.vira 13 corpo.gira -4 olhoE.bravo .8 olhoD.arregala .5 olhos.x .04 boca.x .03 sobE.alta -.10 sobE.tilt .10")
G.k(4.98, VOLTA + "corpo.vira 0 corpo.gira 0 olhos.x 0 boca.x 0 olhoE.bravo 0 olhoD.arregala 0", "vai")
