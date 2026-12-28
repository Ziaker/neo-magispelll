"""Perdeu: a sobrancelha pesa e desaba sobre os olhos; ela ergue um lado para espiar, o lado cai; suspira e a sobrancelha volta devagar."""
G = Gesto(dur=3.40, mole=1.1)
G.k(.12, "olhos.arregala .8 corpo.z .07 boca.fecha .4 sob.alta .14", "sai")
G.k(.36, "olhos.arregala .7 corpo.z .05 sob.alta .12 sob.tilt 0 boca.fecha .4 boca.triste 0")
# murcha
G.k(.74, "olhos.arregala 0 olhos.triste 1 boca.fecha 0 boca.triste 1 sob.tilt -.52 sob.alta .02", "vai")
G.k(.62, "corpo.z .05 corpo.sz 1")
# desaba nos olhos
G.k(.80, "sob.z 0")
G.k(1.02, "sob.z -.27 sob.grossa 1.35", "entra")
G.k(1.10, "corpo.z -.26 corpo.sz .92 corpo.sx 1.05 olhos.fecha .8 boca.triste 1", "vai")
G.k(1.30, "corpo.z -.19 corpo.sz 1 corpo.sx 1 sob.grossa 1.18 sob.z -.25", "vai")
# espia por baixo, com esforco
G.k(1.44, "sobE.alta .02 olhoE.fecha .8 corpo.gira 0 olhoE.arregala 0 olhoE.triste 1")
G.k(1.80, "sobE.alta .44 sobE.tilt -.30 olhoE.fecha 0 olhoE.triste .6 olhoE.arregala .35 corpo.gira -6 corpo.z -.14", "vai")
G.treme(1.82, 2.08, "sobE.alta", .02, .045, cai=False)
G.k(2.08, "corpo.gira -6 olhoE.arregala .35 olhoE.fecha 0 olhoE.triste .6 corpo.z -.14 sobE.tilt -.30")
G.k(2.22, "sobE.alta .0 sobE.tilt -.52 olhoE.fecha .8 olhoE.arregala 0 olhoE.triste 1", "entra")
G.k(2.28, "corpo.z -.27 corpo.gira 3 corpo.sz .94 corpo.sx 1.03", "vai")
# suspira: enche, solta, e ela sobe devagar
G.k(2.56, "corpo.z -.10 corpo.sz 1.05 corpo.sx .98 corpo.gira 0 boca.triste .7", "vai")
G.k(2.60, "sob.z -.25 sob.alta 0 sob.tilt -.52 sob.grossa 1.18 olhos.fecha .8 olhos.triste 1")
G.k(2.90, "corpo.z -.18 corpo.sz .97 corpo.sx 1.01 boca.triste 1 boca.bico .25", "vai")
G.k(3.08, "sob.z -.02 sob.grossa 1 olhos.fecha .1 sob.tilt -.40", "vai")
G.k(3.12, "boca.bico 0 boca.triste .8")
G.k(3.40, VOLTA + "sob.z 0 olhos.fecha 0 olhos.triste 0 boca.triste 0 corpo.z 0 corpo.sz 1 corpo.sx 1", "vai")
