"""Rasante, bote: abocanha a carta, encolhe, salta e se lanca por cima contra quem joga; trava de boca escancarada e a carta segue rente a mesa."""
G = Gesto(1.45, solta=.683, forca=.75, diz=dict(acao=True, contatos=[.20, .70]))
G.gruda(1, .20, .683, em=(.03, -.34), cabo=.36, entra=4, aba={.20: 0, .32: 12, .40: -2, .50: 2, .60: 14, .65: 46, .667: 50, .683: 40}, dobra={.20: 0, .32: 0, .41: 14, .53: -10, .60: -3, .65: -1, .683: -1})
G.lanca(1, volta=360, quadros=20, forca=.45)
G.segue = {}
G.k(0, PARADO)
G.k(0, "carta1.x .10 carta1.z -2.30 carta1.y .3 carta1.gira 2 carta1.s 1.3 carta1.sz 1.3"); G.k(.20, "carta1.s 1.3 carta1.sz 1.3"); G.k(.40, "carta1.s 1.05 carta1.sz 1.05", "vai")
# abocanha
G.k(.02, "olho.z 0 pupila.z 0"); G.k(.09, "olho.z -.14 pupila.z -.10 corpo.z .09 corpo.x .13 corpo.y -.2 bocas.abre .2", "sai"); G.k(.16, "bocas.abre .95 bocas.fecha 0", "vai")
G.k(.20, "corpo.z -1.30 corpo.y .15 corpo.x .02 bocas.abre 0 bocas.fecha .74 cima.bravo .5", "cai"); G.bate(.20, "contato", .84)
# encolhe em cima da mao e salta, de costas arqueadas, por fora
G.k(.32, "corpo.z -1.20 corpo.y .05 corpo.x -.14 corpo.gira 3 corpo.sz .95 corpo.sx 1.03 corpo.tomba 14 bocas.fecha .72", "vai")
G.k(.39, "corpo.z -.30 corpo.y -.35 corpo.x -.32 corpo.gira -5 corpo.sz 1.03 corpo.sx .98 corpo.tomba -10", "vai")
G.k(.50, "corpo.z 1.02 corpo.y -.70 corpo.x -.36 corpo.gira -10 corpo.sz 1 corpo.sx 1 corpo.tomba -18 bocas.fecha .66", "sai")
# no alto, demora e vira o rosto para a mesa
G.k(.60, "corpo.z 1.12 corpo.y -.60 corpo.x -.26 corpo.gira -4 corpo.tomba 8 cima.bravo 1")
# da o bote por cima, contra quem joga
for t, z, y, x, a, r in ((.617, 1.07, -.45, -.22, 11, -3), (.633, .86, -.10, -.16, 16, 0), (.65, .52, .45, -.09, 22, 2), (.667, .06, 1.10, -.02, 28, 2.5), (.683, -.42, 1.75, .05, 31, 2.5), (.70, -.72, 2.15, .10, 29, 2.5)):
    G.k(t, "corpo.z %g corpo.y %g corpo.x %g corpo.tomba %g corpo.gira %g" % (z, y, x, a, r))
G.k(.667, "bocas.fecha .75 bocas.abre 0"); G.k(.717, "bocas.fecha 0 bocas.abre 1.0"); G.bate(.70, "acento", .84)
# trava escancarada enquanto a carta segue sozinha, e recolhe
G.k(.75, "corpo.z -.84 corpo.y 2.25 corpo.x .17 corpo.tomba 24 corpo.gira 4 bocas.abre 1.12 olho.z -.06 pupila.z -.08", "sai"); G.k(.82, "corpo.z -.76 corpo.x .24 corpo.y 2.05 corpo.tomba 20 bocas.abre 1.0")
G.k(1.06, "corpo.z .07 corpo.y -.10 corpo.x .05 corpo.gira -2 corpo.tomba -5 bocas.abre .2 cima.bravo .3 olho.z -.12 pupila.z -.10", "vai"); G.k(1.24, "corpo.z 0 corpo.y .02 corpo.x -.05 corpo.gira 0 corpo.tomba 3 bocas.abre .1 cima.bravo 0", "vai"); G.k(1.45, PARADO, "vai")
