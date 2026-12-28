"""Perdeu: nao acredita, murcha e fecha os dentes como cortina; soluca la dentro e da uma ultima espiada."""
G = Gesto(3.70, forca=.6, diz=dict(acao=True, pausas=[[1.75, 2.0]]))
G.k(0, PARADO)
G.k(.16, "corpo.z .14 corpo.y -.5 bocas.abre .8 pupila.ponto 1 olho.sx 1.08 olho.sz 1.08 corpo.tomba -7", "sai"); G.k(.46, "corpo.z .10 corpo.y -.6 bocas.abre .65 olho.x 0 pupila.x 0 corpo.gira 0 corpo.tomba -6")
G.k(.58, "olho.x -.18 pupila.x -.06", "sai"); G.k(.70, "corpo.gira -4 olho.x -.18 pupila.x -.06", "vai"); G.k(.84, "olho.x .18 pupila.x .06", "vai"); G.k(.98, "corpo.gira 4 olho.x .18 pupila.x .06 bocas.abre .55 bocas.triste 0 pupila.ponto 1", "vai")
# murcha
G.k(1.22, "bocas.abre .1 bocas.triste .9 olho.x 0 olho.z -.06 pupila.x 0 pupila.z -.10 pupila.ponto .2 olho.sx 1 olho.sz 1", "vai")
G.k(1.40, "corpo.gira 2 corpo.z .02 corpo.y -.8 corpo.sz 1 corpo.sx 1 corpo.tomba -4", "vai"); G.k(1.88, "corpo.z -.62 corpo.y -1.3 corpo.sz .84 corpo.sx 1.08 corpo.tomba 15 corpo.gira 7", "vai")
G.k(1.50, "bocas.fecha 0"); G.k(2.04, "cima.fecha .85 baixo.fecha .80 bocas.triste .75", "lento"); G.k(2.12, "bocas.fecha 1.0 bocas.triste .7", "vai")
# solucos
for t, h in ((2.24, .16), (2.52, .11), (2.74, .07)):
    G.k(t, "corpo.z -.66 corpo.sz .83 corpo.x .02 corpo.sx 1.08"); G.k(t + .07, "corpo.z %.2f corpo.sz .93 corpo.x -.02 corpo.sx 1.04" % (-.66 + h), "sai"); G.k(t + .21, "corpo.z -.67 corpo.sz .82 corpo.x .02 corpo.sx 1.09", "vai")
# espia, desiste
G.k(2.98, "bocas.fecha 1 corpo.gira 7 olho.x -.10 olho.z .05 pupila.z 0"); G.k(3.08, "cima.fecha .12 baixo.fecha .60 corpo.gira 2 corpo.tomba 9", "sai"); G.k(3.26, "cima.fecha .14 baixo.fecha .60 corpo.z -.60 corpo.sz .86 corpo.sx 1.07 corpo.x 0 corpo.y -1.3 corpo.gira 2 corpo.tomba 9 bocas.triste .6")
G.k(3.70, PARADO, "vai")
