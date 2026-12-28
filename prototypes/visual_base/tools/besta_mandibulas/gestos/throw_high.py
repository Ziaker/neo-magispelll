"""Cometa, estilingue: prende a carta na arcada de baixo, puxa essa arcada para longe e mira; solta, os dentes estalam e a carta sai atirada."""
G = Gesto(1.50, solta=.767, forca=.8, diz=dict(acao=True, contatos=[.20, .767]))
G.gruda(1, .20, .767, em=(.02, -.42), frente=.16, entra=4, osso="Baixo")
G.lanca(1, volta=360, quadros=21, forca=.5, trava=(-2.42, -1.19, 3.2, 2.45))
G.segue = {}
G.k(0, PARADO)
G.k(0, "carta1.x .10 carta1.z -2.30 carta1.y .3 carta1.gira 2 carta1.s 1.3 carta1.sz 1.3"); G.k(.20, "carta1.s 1.3 carta1.sz 1.3"); G.k(.40, "carta1.s 1.05 carta1.sz 1.05", "vai")
G.k(.02, "olho.z 0 pupila.z 0"); G.k(.09, "olho.z -.14 pupila.z -.10 corpo.z .09 corpo.x -.13 corpo.y -.2 bocas.abre .2", "sai"); G.k(.16, "bocas.abre .95 bocas.fecha 0", "vai")
G.k(.20, "corpo.z -1.30 corpo.y .15 corpo.x -.02 corpo.gira 0 bocas.abre 0 bocas.fecha .74 cima.bravo .5 baixo.z 0", "cai"); G.bate(.20, "contato", .84)
# sobe e aponta a boca para a esquerda
G.k(.42, "corpo.z .22 corpo.x .16 corpo.y -.15 corpo.gira -78 bocas.fecha .5", "vai"); G.k(.34, "baixo.z 0")
# puxa a arcada de baixo como um elastico, tremendo no fim
G.k(.44, "cima.z 0 olho.x 0 pupila.x 0"); G.k(.60, "corpo.x -.30 corpo.z .34 corpo.gira -94 bocas.fecha 0 baixo.z -1.25 cima.z .08 olho.z .02 olho.x 0 pupila.z .12 pupila.x -.04 cima.bravo .9 pupila.sx .8", "sai")
G.k(.70, "corpo.x -.36 corpo.z .36 corpo.gira -99 baixo.z -1.50 cima.z .10"); G.treme(.60, .70, "baixo.x", .025, .0333, False)
# solta
for t, z in ((.717, -1.36), (.733, -.88), (.75, -.22), (.767, .30)):
    G.k(t, "baixo.z %g" % z)
G.k(.733, "corpo.x -.44 bocas.fecha 0 cima.z .09"); G.k(.767, "cima.z 0 corpo.x -.62 corpo.z .40 corpo.gira -88 bocas.fecha .6"); G.bate(.767, "acento", .90)
G.k(.80, "baixo.z .22 corpo.x -.78 corpo.z .34 corpo.gira -76 bocas.fecha .82", "sai")
G.k(.93, "baixo.z -.12 corpo.x -.10 corpo.z -.08 corpo.gira 5 bocas.fecha .2 cima.z 0 olho.z 0 olho.x -.12 pupila.x -.10 pupila.z -.04", "vai")
G.k(1.10, "baixo.z .03 corpo.x .05 corpo.z -.01 corpo.gira -2 bocas.fecha 0 bocas.abre .15 cima.bravo .2 olho.x 0 olho.z -.12 pupila.x 0 pupila.z -.10", "vai"); G.k(1.24, "baixo.z 0 cima.bravo 0 pupila.sx 1", "vai"); G.k(1.50, PARADO, "vai")
