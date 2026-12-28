"""Numeral, Furia Sanguinaria: aspira a sua mao inteira, uma carta por gole; mastiga, engasga e cospe as tres no Cemiterio como caroco."""
G = Gesto(4.60, batida=1.42, mesa=True, azul=(1, 2, 3), forca=.9, diz=dict(acao=True, contatos=[.84, 1.13, 1.42, 3.14, 3.40, 3.66]))
G.k(0, PARADO)
GIRO = (-8, 0, 8)
for i in (1, 2, 3):
    G.carta(0, i, "mao%d" % i, gira=GIRO[i - 1], s=.05)
# esvazia e abre: aspira
G.k(.08, "bocas.fecha 0 corpo.y 0 corpo.z 0"); G.k(.28, "corpo.y -1.0 corpo.z .14 corpo.sx .95 corpo.sz .90 corpo.tomba -10 bocas.fecha .85", "vai"); G.k(.34, "corpo.y -1.05 bocas.fecha .85")
G.k(.50, "corpo.y .8 corpo.z -.12 corpo.sx 1.02 corpo.sz 1.04 corpo.tomba 8 bocas.fecha 0 bocas.abre 1.30 pupila.abre 1 olho.z .05", "sai")
G.treme(.52, .82, "olho.x", .02, .06, cai=False)
TAM = ((1.02, 1.04), (1.06, 1.08), (1.12, 1.13))
for i, (sai, chega) in enumerate(((.50, .82), (.76, 1.11), (.98, 1.40)), 1):
    c, lado = "carta%d." % i, (-1, 1, 0)[i - 1]
    # o par de cartas da mao se estreita (monta.py) e abre como uma carta de costas
    m = 1.4
    G.carta(sai - .10, i, "mao%d" % i, gira=GIRO[i - 1], s=.05); G.k(sai - .084, "%ssz %.3f %ssx %.3f" % (c, m, c, .30), "salto"); G.k(sai - .02, "%ssz %.3f %ssx %.3f" % (c, m, c, m), "sai")
    G.k(sai, "%sz %.2f %sgira %d" % (c, -6.2, c, GIRO[i - 1] + 6 * (lado or 1)), "vai")
    # espiral para dentro da boca, encolhendo
    G.k(sai + .22, "%sx %.2f %sz -2.6 %sy 2.6 %sgira %d %ss 1.05 %ssz 1.05" % (c, lado * 1.1 + (.5 if lado == 0 else 0), c, c, c, 170 * (lado or 1), c, c), "vai")
    G.k(chega, "%sx 0 %sz %.2f %sy %.2f %sgira %d %ss .36 %ssz .36" % (c, c, -.14, c, .72, c, 350 * (lado or 1), c, c), "vai")
    G.k(chega + .05, "%ss 0 %ssz 0" % (c, c))
    # gole
    ab = 1.30 - .08 * i
    G.k(chega - .05, "bocas.abre %.2f bocas.fecha 0" % ab); G.k(chega + .02, "bocas.abre 0 bocas.fecha 1.04 corpo.z -.11 corpo.x %.2f corpo.sx %.2f corpo.sz %.2f" % (-.08 * lado, TAM[i - 1][0], TAM[i - 1][1] - .08), "entra"); G.bate(chega + .02, "acento", .86)
    if i < 3:
        G.k(chega + .06, "bocas.fecha 1.04"); G.k(chega + .17, "bocas.fecha 0 bocas.abre %.2f corpo.z -.11 corpo.x %.2f corpo.sx %.2f corpo.sz %.2f corpo.gira %d" % (ab - .08, .10 * lado, *TAM[i - 1], 5 * lado), "sai")
G.k(1.50, "corpo.x 0 bocas.fecha 1.04 corpo.gira 0 corpo.tomba 6 corpo.y .75", "vai")
# mastiga de boca cheia
G.k(1.66, "corpo.y .2 corpo.z 0 corpo.tomba 0 corpo.sx 1.10 corpo.sz 1.06 baixo.x 0 baixo.z 0 pupila.abre 0 olho.z 0", "vai")
for j in range(3):
    s, u = (1, -1)[j % 2], 1.70 + .27 * j
    G.k(u + .10, "baixo.x %.2f baixo.z -.24 cima.z .05 baixo.gira %d corpo.gira %d corpo.sz 1.02" % (.20 * s, -7 * s, 3 * s), "vai"); G.k(u + .22, "baixo.x %.2f baixo.z .03 cima.z 0 baixo.gira 0 corpo.sz 1.08" % (.03 * s), "entra")
G.k(2.58, "baixo.x 0 baixo.z 0 corpo.gira 0 corpo.sz 1.06 corpo.z 0", "vai")
# engole... e engasga
G.k(2.70, "corpo.z -.12 corpo.sz .96 corpo.sx 1.14 corpo.tomba 6 bocas.fecha 1.04", "vai"); G.k(2.84, "corpo.z .24 corpo.sz 1.18 corpo.sx 1.04 corpo.tomba -10 cima.fecha .15 baixo.fecha .85 pupila.ponto 1 olho.z .10", "sai"); G.treme(2.86, 3.00, "corpo.x", .02, .035, cai=False)
G.k(3.00, "cima.fecha .18 baixo.fecha .85 corpo.z .20 corpo.sx 1.05 corpo.sz 1.16 corpo.tomba -10 corpo.gira 0 corpo.vira 0 corpo.y .2")
# cospe tres carocos
for i, (t, am) in enumerate(((3.14, 1.10), (3.40, 1.05), (3.66, 1.0)), 1):
    c = "carta%d." % i
    G.k(t - .08, "corpo.x -.10 corpo.gira -7 corpo.vira 10 corpo.y 0 corpo.z .08 corpo.sx %.2f corpo.sz %.2f bocas.fecha .95 pupila.ponto 0 olho.z 0" % (1.10 - .03 * i, 1.12 - .04 * i), "vai")
    G.k(t, "corpo.x .22 corpo.gira 13 corpo.vira 24 corpo.y .5 corpo.z -.06 corpo.sx %.2f corpo.sz %.2f bocas.fecha 0 bocas.abre %.2f" % (1.04 - .02 * i, 1.0, am), "entra"); G.k(t + .04, "bocas.abre %.2f" % am)
    G.k(t - .02, "%sx .22 %sz -.10 %sy .42 %sgira %d %ss 0 %ssz 0 %sfrente 1" % (c, c, c, c, 40 * i, c, c, c)); G.k(t, "%sx .28 %sz -.14 %sy .55 %ss .42 %ssz .42" % (c, c, c, c, c))
    G.carta(t + .30, i, "cemiterio", "sai", gira=360 + (-12, 10, -3)[i - 1], dx=(-.12, .12, 0)[i - 1], dz=(.03, -.06, 0)[i - 1], dy=-.30 * (3 - i))
G.k(3.74, "corpo.x .20 corpo.gira 12 corpo.vira 22 corpo.y .4 corpo.z -.04 bocas.abre .9")
G.morde(3.86, .95, .08); G.k(3.90, "bocas.fecha .95 corpo.x .16 corpo.gira 9 pupila.s 1")
G.k(4.06, "corpo.x 0 corpo.gira -4 corpo.vira 0 corpo.y .1 corpo.z .08 corpo.tomba -7 corpo.sx 1 corpo.sz 1 bocas.fecha 0 bocas.ri .9 olho.z -.06", "sai"); G.k(4.26, "corpo.gira 3 corpo.z .04 bocas.ri .9 olho.z -.06 corpo.tomba -6 corpo.y .1", "vai"); G.k(4.40, "olho.z 0 bocas.ri .5", "vai"); G.k(4.60, PARADO, "vai")
