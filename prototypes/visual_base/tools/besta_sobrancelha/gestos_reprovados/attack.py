"""Atacar, a chifrada: a sobrancelha vira dois chifres, ela baixa a cabeca, recua bufando e investe contra voce; ergue com tudo e volta."""
G = Gesto(dur=1.55, batida=.50)
# os chifres crescem enquanto recua
G.k(.02, "sob.taca 0 corpo.y 0 corpo.tomba 0")
G.k(.22, "sob.taca 1 sob.grossa 1.12 sob.alta .07", "vai")
G.k(.18, "olhos.bravo 1 boca.fecha .9", "vai")
G.k(.33, "corpo.y -2.9 corpo.z -.02 corpo.tomba 16 corpo.sz .94 corpo.sx 1.04", "vai")
G.k(.375, "corpo.y -3.1 corpo.z -.05 corpo.tomba 20 boca.fecha .9")
# investe
G.k(.50, "corpo.y 3.2 corpo.z -.42 corpo.tomba 30 corpo.sz 1.05 corpo.sx .98", "entra")
G.k(.48, "boca.abre 0")
# crava e ergue, de lado
G.k(.51, "corpo.gira 0 corpo.x 0")
G.k(.68, "corpo.z .02 corpo.tomba -16 corpo.gira 17 corpo.x -.12 corpo.y 2.7", "sai")
G.k(.60, "boca.fecha 0 boca.abre .8", "vai")
G.k(.76, "corpo.z .03 corpo.gira 18 corpo.x -.13 corpo.y 2.5 corpo.tomba -16 olhos.bravo 1 boca.abre .75 sob.taca 1 sob.grossa 1.12 sob.alta .07")
# volta; os chifres abaixam e viram sobrancelha
G.k(1.06, "corpo.y 0 corpo.z -.04 corpo.tomba 0 corpo.gira -3 corpo.x 0 corpo.sz 1 corpo.sx 1 boca.abre 0 boca.largo .6", "vai")
G.k(1.14, "sob.taca 0 sob.grossa 1.1 sob.alta -.10 sob.tilt .16", "vai")
G.k(1.28, "sob.alta -.06 sob.tilt .10 olhos.bravo .9 boca.largo .6 corpo.gira 0")
G.k(1.55, VOLTA + "corpo.z 0 olhos.bravo 0 boca.largo 0", "vai")
