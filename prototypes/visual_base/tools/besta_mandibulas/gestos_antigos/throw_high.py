"""Lancar 3, para o alto: agacha, joga a carta para cima e acompanha com o olho, parada, ate ela cair no lugar."""
G = Gesto(1.45, solta=.45, diz=dict(acao=True, contatos=[.45, 1.08])).gruda(1, .02, .45, em=(0, -.42), entra=9, gira=-5).lanca(1, volta=-720, quadros=34, forca=.10, sobe=2.3)
G.k(0, PARADO)
# a carta sobe da mao e ela a abocanha de olho fechado
G.k(.02, "carta1.x .35 carta1.z -3.1 carta1.y .3 carta1.gira 12"); G.k(.02, "carta1.s 1.3 carta1.sz 1.3", "salto"); G.k(.16, "carta1.s 1 carta1.sz 1", "vai"); G.k(.09, "bocas.abre .30 bocas.fecha 0 olho.sz 1 olho.z -.05", "vai")
G.k(.17, "bocas.abre 0 bocas.fecha .78 olho.sz 0 olho.z 0", "entra"); G.k(.45, "olho.sz 0"); G.k(.483, "olho.sz 1", "sai")
G.k(.28, "corpo.z -.42 corpo.sz .86 corpo.sx 1.07 corpo.tomba 12 corpo.gira -5 olho.z .08 pupila.z .08 bocas.fecha .78", "vai"); G.k(.34, "corpo.z -.45 corpo.sz .84 corpo.sx 1.08 corpo.tomba 13 corpo.gira -5")
G.k(.45, "corpo.z .42 corpo.sz 1.06 corpo.sx .96 corpo.tomba -14 corpo.gira 3 bocas.fecha .74 bocas.abre 0", "corre"); G.k(.49, "bocas.fecha 0 bocas.abre .8", "sai")
G.k(.60, "corpo.z .54 corpo.tomba -17 corpo.sz 1 corpo.sx 1 olho.z .14 pupila.z .11 pupila.abre .6", "sai")
# parada: so o olho anda
G.k(.78, "corpo.z .10 corpo.tomba -9 corpo.gira 1 olho.z .16 pupila.z .12 bocas.abre .55", "vai"); G.k(.82, "olho.x .03 pupila.x .03")
G.k(1.04, "olho.z -.14 pupila.z -.07 olho.x .14 pupila.x .08 pupila.abre .2 corpo.tomba 6 corpo.z -.06 corpo.gira 4 corpo.x .05 bocas.abre .40", "vai")
G.morde(1.10, .95, .06); G.bate(1.10, "acento", .94); G.k(1.15, "bocas.fecha .95 corpo.z -.08", "vai"); G.k(1.28, "corpo.x 0 bocas.fecha 0 bocas.abre .10 olho.x 0 olho.z 0 pupila.x 0 pupila.z 0", "sai"); G.k(1.45, PARADO, "vai")
