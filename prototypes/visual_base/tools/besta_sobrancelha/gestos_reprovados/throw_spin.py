"""Lancar 2, a helice: a carta fica na ponta da sobrancelha, que se solta do rosto, gira inteira e arremessa a carta na passagem."""
G = Gesto(dur=1.20, solta=.467).gruda(1, .03, .467, "D", em=(.16, .10), gira=-60 , entra=0, y=.10).lanca(1, volta=450)
G.k(.03, "carta1.s 0")
G.k(.12, "carta1.s 1", "sai")
# arma: a ponta com a carta vai para o alto e para tras, o rosto torce junto
G.k(.02, "sobE.alta 0 sob.gira 0 sob.x 0 sob.z 0 sob.y 0")
G.k(.30, "sobE.alta .34 sob.gira 46 sob.x -.06 sob.z .10 sob.y .5 corpo.gira 9 corpo.x .10 corpo.z -.06", "vai")
G.k(.24, "olhos.x .10 olhos.z .06 olhos.bravo .5 boca.fecha .6", "vai")
G.k(.335, "sobE.alta .36 sob.gira 49 corpo.gira 10")
# gira para a direita e para baixo; a carta sai no caminho da mesa
G.k(.467, "sobE.alta 0 sob.gira -34 sob.y .8 sob.z .16", "entra")
G.k(.48, "corpo.gira -10 corpo.x -.08 corpo.z -.10", "vai")
G.k(.50, "olhos.x .08 olhos.z -.07 boca.fecha 0 boca.abre .35", "vai")
G.k(.66, "sob.gira -205 sob.z .26 sob.x 0", "lin")
G.k(.92, "sob.gira -360 sob.z .12 sob.y .2", "sai")
G.k(1.02, "sob.y 0 sob.z 0", "vai")
# os olhos acompanham a volta ate ela pousar
G.k(.64, "olhos.x -.09 olhos.z 0 olhos.bravo 0 olhos.arregala .3", "vai")
G.k(.80, "olhos.x 0 olhos.z .08 corpo.gira 0 corpo.x 0 corpo.z .03 boca.abre .10", "vai")
G.k(1.00, "olhos.z -.02 olhos.arregala 0 corpo.z -.04 boca.abre 0", "vai")
G.k(1.04, "sob.grossa 1.12 sob.alta -.05", "vai")
G.k(1.20 - 1 / 60, "sob.gira -360")
G.k(1.20, VOLTA + "sob.gira 0", "salto")
G.k(1.20, VOLTA + "olhos.z 0 corpo.z 0")
