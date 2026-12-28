"""Susto: o rosto foge para tras de olho enorme, mas o sorriso fica parado no lugar; ele percebe, murcha num bico e corre atras; os olhos se apertam, um de cada vez."""
G = Gesto(dur=1.70, mole=.7)
G.k(.04, "corpo.y 0 corpo.z 0 boca.y 0 boca.z 0 olhos.arregala 0 olhos.y 0 boca.largo 0")
G.k(.13, "corpo.y -2.6 corpo.z .55 boca.y 2.6 boca.z -.62 olhos.arregala 1.15 olhos.s 1.18 sob.alta .24 boca.largo .7", "sai")
G.k(.50, "corpo.y -2.5 corpo.z .52 boca.y 2.5 boca.z -.59 olhos.arregala 1.15 olhos.s 1.18 sob.alta .24 boca.largo .65 boca.bico 0")
# o sorriso percebe
G.k(.60, "boca.largo 0 boca.bico 1 boca.y 2.5 boca.z -.59", "vai")
G.k(.68, "boca.y 2.5 boca.z -.59 boca.bico 1")
G.k(.80, "boca.y 0 boca.z .04", "entra")
G.k(.86, "boca.z 0 corpo.z .48 corpo.y -2.4 olhos.arregala 1.1 olhos.s 1.15 sob.alta .22 olhoE.bravo 0 olhoD.bravo 0")
# desconfia: um olho, depois o outro, chegando perto
G.k(.98, "olhoE.arregala 0 olhoE.bravo 1 sobE.alta -.06 sobE.tilt .07 olhos.s 1.05", "vai")
G.k(1.10, "olhoD.arregala 1.05 olhoD.bravo 0 sobD.alta .20 sobD.tilt 0 boca.bico 1 boca.fecha 0 corpo.tomba 0")
G.k(1.24, "olhoD.arregala 0 olhoD.bravo 1 sobD.alta -.06 sobD.tilt .07 olhos.s 1 boca.bico 0 boca.fecha .8 corpo.y .9 corpo.z -.05 corpo.tomba 9", "vai")
G.k(1.44, "olhos.bravo 1 sob.alta -.06 sob.tilt .07 boca.fecha .8 corpo.y .9 corpo.z -.05 corpo.tomba 9")
G.k(1.70, VOLTA + "olhos.bravo 0 boca.fecha 0 corpo.y 0 corpo.z 0 corpo.tomba 0", "vai")
