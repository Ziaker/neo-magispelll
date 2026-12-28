"""Lancar 3, a cabecada: equilibra a carta no meio da sobrancelha, joga para o alto, salta e cabeceia para a mesa."""
G = Gesto(dur=1.25, solta=.50).gruda(1, .03, .20, "M", em=(0, .46), entra=0, y=-.32).gruda(1, .47, .50, "M", em=(0, .16), entra=3, y=.34).lanca(1, volta=360)
G.k(.03, "carta1.s 0")
G.k(.11, "carta1.s 1", "sai")
# abaixa com ela e a joga
G.k(.13, "corpo.z -.24 corpo.sz .90 corpo.sx 1.05 olhos.z .06 boca.fecha .6 sob.tilt .14", "vai")
G.k(.24, "corpo.z .10 corpo.sz 1.05 corpo.sx .98 sob.tilt -.10", "sai")
G.k(.36, "carta1.x .02 carta1.z 1.98 carta1.y -.45 carta1.gira 14")
G.k(.30, "olhos.z .12 olhos.arregala .5", "vai")
# salta de cabeca para tras
G.k(.30, "corpo.tomba 0 corpo.y 0")                    # so inclina depois que a carta ja subiu
G.k(.40, "corpo.z .30 corpo.y -.9 corpo.tomba -22 sob.tilt .06", "vai")
G.k(.42, "olhos.arregala 0 olhos.bravo .9")
# cabeceia: a sobrancelha fica reta e grossa na batida
G.k(.50, "corpo.z .18 corpo.y 1.3 corpo.tomba 18 sob.prancha .75 sob.grossa 1.45 boca.fecha .9", "entra")
G.k(.56, "corpo.z -.18 corpo.tomba 22 olhos.z -.04 olhos.fecha .8 sob.grossa 1.2", "vai")
G.k(.60, "sob.prancha .7 corpo.y 1.3 olhos.bravo .9")
G.k(.80, "corpo.y 0 corpo.tomba -4 corpo.z .06 corpo.sz 1 corpo.sx 1 sob.prancha 0 sob.grossa 1 olhos.fecha 0 boca.fecha 0 boca.largo .6", "vai")
G.k(.84, "sob.alta .10 sob.tilt 0", "vai")
G.k(.94, "corpo.tomba 0 corpo.z 0 olhos.bravo .7 boca.largo .6")
G.k(1.25, VOLTA + "olhos.z 0 olhos.bravo 0 boca.largo 0", "vai")
