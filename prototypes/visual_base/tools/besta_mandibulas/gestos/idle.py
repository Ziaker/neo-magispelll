"""Parado: respira de boca entreaberta, pisca mordendo, olha de lado e bate os dentes duas vezes."""
G = Gesto(6.0, laco=True, diz=dict(ciclo=True))
G.k(0, PARADO)
G.k(1.05, "bocas.abre .48 corpo.z .08 corpo.y .20 corpo.sz 1.02 pupila.abre .40", "vai")
G.k(1.90, "bocas.abre .04 corpo.z 0 corpo.y 0 corpo.sz 1 pupila.abre .05", "vai")
G.morde(2.03, 1.0, .12).k(2.07, "bocas.fecha 1"); G.k(2.21, "bocas.fecha 0 bocas.abre .12", "sai")
# algo ao lado chama o olho; o rosto vai atras, sem pressa
G.k(2.62, "olho.x 0 pupila.x 0 corpo.gira 0 corpo.vira 0"); G.k(2.74, "olho.x .20 pupila.x .10", "sai")
G.k(3.06, "corpo.gira 4 corpo.vira 12 corpo.x .06 bocas.abre .22", "vai"); G.k(3.62, "olho.x .19 pupila.x .10 corpo.gira 4 corpo.vira 12 corpo.x .06")
G.k(3.76, "olho.x -.05 pupila.x -.03", "sai"); G.k(4.10, "corpo.gira -1.5 corpo.vira -3 corpo.x -.01 olho.x 0 pupila.x 0", "vai"); G.k(4.34, "corpo.gira 0 corpo.vira 0 corpo.x 0", "vai")
# dente com dente, duas vezes
G.k(4.50, "bocas.abre .42 corpo.z .06", "vai"); G.morde(4.64, 1.0, .12); G.k(4.67, "bocas.fecha 1 corpo.z -.02")
G.k(4.79, "bocas.fecha .35 corpo.z .01", "vai"); G.k(4.92, "bocas.fecha 1 corpo.z -.02", "entra"); G.k(4.96, "bocas.fecha 1"); G.k(5.18, "bocas.fecha 0 bocas.abre .12 corpo.z .02", "sai")
