"""Lancar 1, cuspida: enche de ar de boca fechada e cospe a carta na mesa; o coice joga o rosto para tras."""
G = Gesto(1.25, solta=.433, diz=dict(acao=True, contatos=[.433, .74])).gruda(1, .02, .433, em=(0, -.02), frente=-.04, entra=0).lanca(1, volta=360, quadros=15, forca=.10)
G.k(0, PARADO)
G.k(.02, "carta1.s 0 carta1.sz 0"); G.k(.38, "carta1.s 0 carta1.sz 0"); G.k(.417, "carta1.s .55 carta1.sz .55"); G.k(.433, "carta1.s .85 carta1.sz .85")
G.k(.10, "bocas.fecha 1 corpo.sz .97", "entra")
# enche: cresce e recua
G.k(.31, "corpo.sx 1.14 corpo.sz 1.55 corpo.y -1.2 corpo.z .16 corpo.tomba -10 corpo.gira -4 corpo.x -.14", "vai"); G.k(.36, "corpo.sx 1.15 corpo.sz 1.60 corpo.y -1.25 corpo.z .17 corpo.tomba -11 bocas.fecha 1.05")
# cospe
G.k(.433, "bocas.fecha 0 bocas.abre 1.15 cima.bravo .5 corpo.y 1.1 corpo.z -.16 corpo.tomba 13 corpo.sx .94 corpo.sz 1.02 corpo.gira 3 corpo.x .10 olho.bravo .8 pupila.bravo .8 pupila.sx .8", "entra")
G.bate(.433, "acento", .84)
G.k(.467, "corpo.y 1.15 corpo.z -.18 corpo.tomba 13 bocas.abre 1.15 bocas.fecha 0")
# coice
G.k(.60, "corpo.y -1.0 corpo.z .14 corpo.x .16 corpo.tomba -7 corpo.sx 1 corpo.sz 1 bocas.abre .75", "sai"); G.k(.67, "bocas.abre .55 cima.bravo .6")
G.k(.74, "bocas.abre 0 bocas.fecha .95 cima.bravo 0 olho.bravo 0 pupila.bravo 0", "entra"); G.k(.80, "bocas.fecha .95 corpo.y -.35 corpo.z -.03 corpo.tomba 3 pupila.sx 1", "vai")
G.k(.96, "bocas.fecha 0 bocas.abre .15 corpo.tomba 0 corpo.y .06 corpo.z .02 corpo.gira 0 corpo.x 0", "sai"); G.k(1.25, PARADO, "vai")
