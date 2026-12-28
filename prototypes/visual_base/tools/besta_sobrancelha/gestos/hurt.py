"""Perdeu: murcha, se enche de raiva e da o bote; no meio do caminho a forca acaba e a boca fecha mole; tenta de novo e so sai um biquinho; desiste num bufo."""
G = Gesto(dur=3.70, mole=.8)
G.k(.06, "corpo.z 0 corpo.y 0")
G.k(.36, "corpo.z -.22 corpo.tomba 9 boca.triste 1 olhos.triste 1 sob.tilt -.16", "vai")
G.k(.60, "corpo.z -.24 corpo.tomba 9 boca.triste 1 olhos.triste 1 sob.tilt -.16 corpo.y 0 boca.fecha 0 olhos.bravo 0")
# raiva
G.k(.80, "olhos.triste 0 olhos.bravo 1.1 boca.triste 0 boca.fecha .9 corpo.y -1.8 corpo.z .02 corpo.tomba -4 sob.tilt .08 sob.alta -.05", "vai")
G.k(.92, "corpo.y -2.0 boca.fecha .9 boca.abre 0 corpo.z .02 corpo.tomba -4")
# o bote que morre no meio
G.k(1.06, "corpo.y 1.3 corpo.z .06 corpo.tomba 3 boca.fecha 0 boca.abre .95", "entra")
G.k(1.20, "corpo.y 1.5 boca.abre .92 olhos.bravo 1.1 sob.tilt .08 sob.alta -.05 corpo.z .06 boca.triste 0 olhos.triste 0")
G.k(1.62, "corpo.y .9 corpo.z -.16 corpo.tomba 10 boca.abre 0 boca.triste .8 olhos.bravo 0 olhos.triste .8 sob.tilt -.14 sob.alta 0", "vai")
G.k(1.74, "corpo.y .8 corpo.z -.17 boca.triste .8 olhos.triste .8 olhos.bravo 0 sob.tilt -.14 corpo.tomba 10")
# de novo, so um biquinho
G.k(1.90, "corpo.y -.2 corpo.z -.04 corpo.tomba -2 olhos.triste 0 olhos.bravo .9 boca.triste 0 boca.fecha .8 sob.tilt .06", "vai")
G.k(2.02, "corpo.y .8 boca.fecha 0 boca.bico .9 corpo.z -.04", "entra")
G.k(2.24, "corpo.y .8 boca.bico .9 olhos.bravo .9 olhos.triste 0 sob.tilt .06 corpo.z -.05 corpo.tomba 0 corpo.gira 0 olhos.fecha 0")
# desiste
G.k(2.56, "corpo.y -.4 corpo.z -.36 corpo.gira 11 corpo.tomba 9 corpo.x -.10 boca.bico 0 boca.triste 1 olhos.bravo 0 olhos.triste 1 olhos.fecha .35 sob.tilt -.18", "vai")
G.k(2.70, "corpo.z -.37 boca.triste 1 corpo.gira 11 corpo.sz 1 corpo.x -.10 olhos.fecha .35 boca.cheia 0")
# bufo: enche, solta e afunda
G.k(2.88, "boca.triste 0 boca.cheia .9 corpo.z -.24 corpo.sz 1.04 corpo.gira 8", "vai")
G.k(2.94, "boca.cheia .9 boca.bico 0")
G.k(3.04, "boca.cheia 0 boca.bico .7 corpo.z -.42 corpo.sz .93 olhos.fecha .75 corpo.gira 11", "entra")
G.k(3.16, "boca.bico 0 boca.triste .9", "vai")
G.k(3.32, "corpo.z -.42 corpo.sz .95 corpo.gira 11 corpo.x -.10 corpo.y -.4 corpo.tomba 9 olhos.fecha .75 olhos.triste 1 boca.triste .9 sob.tilt -.18")
G.k(3.70, VOLTA + "corpo.z 0 corpo.y 0 corpo.sz 1 corpo.gira 0 corpo.x 0 corpo.tomba 0 olhos.fecha 0 olhos.triste 0 boca.triste 0", "vai")
