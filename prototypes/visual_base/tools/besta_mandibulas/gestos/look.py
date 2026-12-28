"""Pensando: rumina. Olha as proprias cartas pela fresta dos dentes enquanto a arcada de baixo mastiga a ideia."""
G = Gesto(4.0, laco=True, diz=dict(ciclo=True))
C0 = "corpo.x 0 corpo.z -.04 corpo.y .25 corpo.gira 0 corpo.vira 0 corpo.tomba 10 cima.fecha .20 baixo.fecha .16 cima.bravo .15 olho.x 0 olho.z -.07 pupila.x 0 pupila.z -.07 pupila.abre .2 baixo.x 0 baixo.z 0 baixo.gira 0"
G.k(0, C0)
# mastiga em oito: lado, sobe, outro lado, sobe
for i in range(4):
    s, t = (1, -1)[i % 2], .10 + .46 * i
    G.k(t + .14, "baixo.x %.2f baixo.z -.05 baixo.gira %d" % (.12 * s, -4 * s), "vai"); G.k(t + .32, "baixo.x %.2f baixo.z .05 baixo.gira %d" % (.05 * s, -1 * s), "vai")
G.k(2.06, "baixo.x 0 baixo.z 0 baixo.gira 0", "vai")
# enquanto isso o olho percorre a mao
G.k(.34, "olho.x -.26 pupila.x -.09 corpo.gira -4 corpo.vira -10", "vai"); G.k(.80, "olho.x -.24 pupila.x -.09 corpo.gira -4 corpo.vira -9")
G.k(1.00, "olho.x -.02 pupila.x 0", "vai"); G.k(1.26, "olho.x .02 pupila.x 0 corpo.gira 0 corpo.vira 0", "vai")
G.k(1.48, "olho.x .26 pupila.x .09", "vai"); G.k(1.70, "corpo.gira 4 corpo.vira 10", "vai"); G.k(2.10, "olho.x .24 pupila.x .09 corpo.gira 4 corpo.vira 9")
# para de mastigar: teve uma ideia, olha para voce
G.k(2.34, "bocas.abre 0 pupila.abre .2 cima.fecha .20 baixo.fecha .16 olho.z -.07 pupila.z -.07 corpo.tomba 10 corpo.z -.04")
G.k(2.52, "cima.fecha 0 baixo.fecha 0 bocas.abre .16 pupila.abre 1 olho.x 0 olho.z 0 pupila.x 0 pupila.z 0 corpo.tomba -3 corpo.z .06 corpo.gira 0 corpo.vira 0", "sai")
G.k(3.06, "cima.fecha 0 baixo.fecha 0 bocas.abre .14 pupila.abre .95 olho.z 0 corpo.tomba -2 corpo.z .05")
G.morde(3.24, .95, .12); G.k(3.29, "bocas.fecha .95 corpo.z .02 corpo.tomba 2"); G.k(3.46, "cima.fecha .16 baixo.fecha .13 pupila.abre .4", "sai"); G.k(3.60, "olho.z 0 pupila.z 0 corpo.tomba 4 corpo.z 0")
