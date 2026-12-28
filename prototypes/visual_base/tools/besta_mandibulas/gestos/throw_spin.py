"""Giro, chicotada: morde a carta, vira o corpo para a esquerda e segura; varre em arco pela frente ate a direita, a cabeca antes e a carta depois, e no estalo a carta se solta."""
G = Gesto(1.40, solta=.717, forca=.9, diz=dict(acao=True, contatos=[.20, .717]))
G.gruda(1, .20, .717, em=(.05, -.36), cabo=.34, entra=4, dobra={.20: 0, .267: 0, .37: -16, .47: 40, .54: 30, .60: 36, .65: 54, .667: 54, .683: 42, .70: 16, .717: -12})
G.lanca(1, volta=-540, quadros=20, forca=.55, laco=(2.0, -1.75))
G.segue = {}
G.k(0, PARADO)
G.k(0, "carta1.x .10 carta1.z -2.30 carta1.y .3 carta1.gira 2 carta1.s 1.3 carta1.sz 1.3"); G.k(.20, "carta1.s 1.3 carta1.sz 1.3"); G.k(.40, "carta1.s 1.05 carta1.sz 1.05", "vai")
# morde
G.k(.02, "olho.z 0 pupila.z 0"); G.k(.09, "olho.z -.14 pupila.z -.10 corpo.z .12 corpo.y -.2 corpo.gira 0 bocas.abre .2", "sai"); G.k(.16, "bocas.abre .95 bocas.fecha 0", "vai")
G.k(.20, "corpo.z -1.30 corpo.y .15 corpo.x .04 corpo.gira 4 corpo.vira 0 bocas.abre 0 bocas.fecha .74 cima.bravo .5", "cai"); G.bate(.20, "contato", .82)
G.k(.25, "corpo.z -1.24 corpo.x .04 corpo.gira 2 corpo.y .1 corpo.vira 0", "vai")
# vira para o lado e arma: sobe, passa do alto e desce devagar por fora, ja na curva do arco
G.k(.43, "corpo.x -.90 corpo.z .40 corpo.y -.2 corpo.gira 26 corpo.vira -34 bocas.fecha .72 cima.bravo .7", "sai")
G.k(.52, "corpo.x -1.10 corpo.z .36 corpo.y -.32 corpo.gira 32 corpo.vira -38"); G.k(.60, "corpo.x -1.20 corpo.z .22 corpo.y -.30 corpo.gira 33 corpo.vira -38 bocas.fecha .78 cima.bravo .9")
# chicoteia: arco por baixo e pela frente
for t, x, z, y, a, v in ((.633, -1.08, -.02, -.1, 29, -32), (.65, -.86, -.20, .15, 23, -24), (.667, -.50, -.35, .5, 12, -12), (.683, -.05, -.41, .85, -3, 2), (.70, .42, -.31, 1.0, -21, 16), (.717, .80, -.06, 1.0, -38, 27), (.733, 1.04, .24, .8, -50, 32)):
    G.k(t, "corpo.x %g corpo.z %g corpo.y %g corpo.gira %g corpo.vira %g" % (x, z, y, a, v))
G.k(.70, "bocas.fecha .78 bocas.abre 0"); G.k(.75, "bocas.fecha 0 bocas.abre .85 cima.bravo .4", "sai")
# o tranco a segura no fim do arco; o corpo devolve
G.k(.80, "corpo.x 1.02 corpo.z .32 corpo.y .5 corpo.gira -55 corpo.vira 32", "sai"); G.k(.86, "olho.x .12 pupila.x .10 olho.z -.06 pupila.z -.06 bocas.abre .7")
G.k(1.02, "corpo.x -.14 corpo.z .02 corpo.y 0 corpo.gira 12 corpo.vira -8 bocas.abre .25", "vai"); G.k(1.04, "olho.x .06 olho.z -.12 pupila.x .04 pupila.z -.10 cima.bravo 0")
G.k(1.18, "corpo.x .04 corpo.z 0 corpo.gira -4 corpo.vira 2 bocas.abre .12", "vai"); G.k(1.40, PARADO, "vai")
