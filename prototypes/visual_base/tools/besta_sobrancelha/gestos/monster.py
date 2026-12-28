"""Monstro, Furia Selvagem: encara a propria carta, que se encolhe de medo; insiste, cada vez mais perto, e ela estufa ate o dobro de uma vez; quem se assusta e a Besta."""
G = Gesto(dur=3.20, batida=1.56, mesa=True)
G.carta(0, 1, "campo")
G.k(.03, "corpo.y 0 corpo.z 0")
G.k(.40, "corpo.z -2.80 corpo.y 1.6 corpo.tomba 14 boca.triste .7 olhos.triste .5 sob.tilt -.08", "vai")
G.k(.62, "corpo.z -2.80 corpo.y 1.6 boca.triste .7 olhos.triste .5 sob.tilt -.08")
# encara: a carta se encolhe
G.k(.82, "corpo.z -2.66 corpo.y 2.0 corpo.tomba 14 boca.triste 0 boca.fecha .95 olhos.triste 0 olhos.bravo 1 sob.tilt .07 sob.alta -.05", "vai")
G.carta(.84, 1, "campo")
G.carta(.98, 1, "campo", "vai", s=.72)
G.k(1.10, "corpo.z -2.66 corpo.y 2.0")
# insiste, quase encostando
G.k(1.28, "corpo.z -2.50 corpo.y 2.7 olhos.bravo 1.15", "vai")
G.carta(1.20, 1, "campo", s=.72)
G.carta(1.32, 1, "campo", "vai", s=.62)
G.carta(1.48, 1, "campo", s=.60)
G.k(1.50, "corpo.z -2.50 corpo.y 2.7 corpo.tomba 14 olhos.bravo 1.15 boca.fecha .95 sob.tilt .07 sob.alta -.05 olhos.arregala 0")
# estufa de uma vez e a empurra
G.carta(1.58, 1, "campo", "sai", s=2.2, dz=.10)
G.carta(1.68, 1, "campo", "vai", s=1.92, dz=.06)
G.carta(1.78, 1, "campo", "vai", s=2.0, dz=.08)
G.k(1.66, "corpo.z -.10 corpo.y -1.6 corpo.tomba -12 olhos.bravo 0 olhos.arregala 1.15 boca.fecha 0 boca.bico 1 sob.tilt 0 sob.alta .24", "sai")
G.k(2.04, "corpo.z -.12 corpo.y -1.5 corpo.tomba -10 olhos.arregala 1.1 boca.bico 1 sob.alta .22")
# orgulho
G.k(2.28, "corpo.z .10 corpo.y 0 corpo.tomba -9 olhos.arregala 0 olhos.bravo .7 boca.bico 0 boca.largo .7 sob.alta .05", "vai")
G.carta(2.30, 1, "campo", s=2.0, dz=.08)
G.k(2.70, "corpo.z .08 corpo.tomba -8 olhos.bravo .7 boca.largo .7 sob.alta .05")
G.k(3.20, VOLTA + "corpo.z 0 corpo.tomba 0 olhos.bravo 0 boca.largo 0", "vai")
