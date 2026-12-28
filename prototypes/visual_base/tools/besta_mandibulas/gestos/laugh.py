"""Venceu: enche o peito, ri batendo os dentes, cada vez mais solta, e chega perto para morder o ar bem na sua cara."""
G = Gesto(3.70, forca=.8, diz=dict(acao=True, golpe=[2.62, 2.78], contatos=[2.70, 2.94]))
G.k(0, PARADO)
G.k(.28, "corpo.z -.16 corpo.sz .93 corpo.sx 1.04 bocas.fecha .30 corpo.tomba 8 pupila.s 1", "vai"); G.k(.36, "pupila.s .4 olho.feliz .3", "vai")
G.k(.48, "corpo.z .32 corpo.sz 1.05 corpo.sx .98 bocas.fecha 0 bocas.ri 1.08 olho.feliz 1 corpo.tomba -13 corpo.y -.4", "sai")
# gargalhada: tempo, altura e lado mudam a cada batida
t = .60
for i, (d, h, g) in enumerate(((.28, .24, 7), (.25, .32, -7), (.25, .22, 9), (.28, .34, -10), (.34, .18, 4))):
    G.k(t, "corpo.z %.2f corpo.sz .96 bocas.fecha .46 baixo.z .03 corpo.tomba %d" % (-.06 + .02 * i, -4 - i), "vai")
    G.k(t + d * .5, "corpo.z %.2f corpo.sz 1.02 bocas.fecha 0 baixo.z -.10 corpo.gira %d corpo.x %.2f corpo.tomba %d" % (h, g, g * .020, -12 - i), "vai")
    t += d
G.k(2.06, "corpo.z 0 corpo.gira 0 corpo.x 0 corpo.sz 1 baixo.z 0 bocas.fecha .20 corpo.tomba -6 corpo.y -.4 bocas.ri 1.0 olho.feliz 1 corpo.sx 1", "vai"); G.k(2.16, "olho.feliz 1 pupila.s .4 bocas.ri 1")
# chega perto, encara
G.k(2.24, "olho.feliz .44", "vai"); G.k(2.46, "olho.feliz 0 pupila.s 1", "vai"); G.k(2.30, "bocas.ri .35 bocas.fecha 0", "vai"); G.k(2.52, "corpo.y 2.3 corpo.z -.10 corpo.gira -9 corpo.tomba 6 bocas.abre .7 bocas.ri 0 pupila.abre .7", "vai"); G.k(2.65, "bocas.abre 1.15 bocas.fecha 0 corpo.y 2.35 corpo.gira -9")
G.k(2.70, "bocas.abre 0 bocas.fecha 1.05 corpo.y 2.6", "lin"); G.bate(2.70, "acento", .90); G.k(2.77, "bocas.fecha 1.05 corpo.gira -9 corpo.y 2.6 corpo.z -.10"); G.k(2.86, "bocas.fecha 0 bocas.abre .55 corpo.gira 6 corpo.x .05", "vai"); G.k(2.94, "bocas.abre 0 bocas.fecha 1.05", "entra"); G.k(3.00, "bocas.fecha 1.05 corpo.gira 6 corpo.x .05 corpo.y 2.5 corpo.z -.10 pupila.abre .7")
G.k(3.16, "bocas.fecha 0 bocas.ri .8 pupila.abre 0", "sai"); G.k(3.34, "corpo.y .1 corpo.z .05 corpo.gira 0 corpo.x 0 corpo.tomba -4 bocas.ri .7", "vai"); G.k(3.70, PARADO, "vai")
