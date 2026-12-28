"""J, prova do Rasgo: recua torcida e da duas cabecadas de lado, uma para cada talho; depois puxa as duas cartas para fora do rasgo com o queixo e fecha a boca com ele."""
G = Gesto(2.50, forca=.7, diz=dict(acao=True, golpe=[.26, .42], contatos=[.38, .69, 1.96]))
G.k(0, PARADO)
G.k(.18, "corpo.x .42 corpo.z .20 corpo.gira 22 corpo.y -1.4 corpo.tomba -6 bocas.fecha .45 cima.bravo .7 bocas.abre 0 pupila.sx .8", "vai"); G.k(.25, "corpo.x .45 corpo.z .21 corpo.gira 24 corpo.y -1.5 bocas.fecha .48")
G.k(.38, "corpo.x -.50 corpo.z -.16 corpo.gira -24 corpo.y 1.5 corpo.tomba 8 bocas.fecha 0 bocas.abre 1.25 pupila.sx 1", "corre"); G.k(.46, "corpo.x -.55 corpo.z -.18 corpo.gira -27 corpo.y 1.4 bocas.abre 1.1", "sai")
G.k(.56, "corpo.x -.42 corpo.z .10 corpo.gira -16 corpo.y .4 bocas.abre .5", "vai")
G.k(.69, "corpo.x .62 corpo.z -.20 corpo.gira 24 corpo.y 1.5 corpo.tomba 6 bocas.abre 1.25", "corre"); G.k(.80, "corpo.x .66 corpo.z -.22 corpo.gira 27 corpo.y 1.3 bocas.abre 1.0", "sai")
# espia o rasgo
G.k(.98, "corpo.x .10 corpo.z -.22 corpo.gira 4 corpo.y .8 corpo.tomba 16 bocas.abre .35 olho.z -.12 pupila.z -.08 pupila.abre .8 cima.bravo .2", "vai"); G.k(1.06, "corpo.z -.24 corpo.tomba 17")
# puxa uma, puxa a outra
G.k(1.22, "corpo.x .14 corpo.z .26 corpo.gira 10 corpo.tomba -10 bocas.abre .9 olho.z 0 pupila.z 0", "sai"); G.k(1.30, "corpo.x -.04 corpo.z -.02 corpo.gira 0 corpo.tomba 4 bocas.abre .4", "vai")
G.k(1.44, "corpo.x -.14 corpo.z .28 corpo.gira -10 corpo.tomba -10 bocas.abre .9", "sai"); G.k(1.62, "corpo.x 0 corpo.z .10 corpo.gira 0 corpo.y .5 corpo.tomba -4 bocas.abre .8 pupila.abre .4", "vai")
G.k(1.88, "bocas.abre 1.15 corpo.z .16 bocas.fecha 0", "vai"); G.k(1.96, "bocas.abre 0 bocas.fecha 1.05 corpo.z -.10 corpo.tomba 8", "entra"); G.bate(1.96, "acento", .88); G.k(2.06, "bocas.fecha 1.0 corpo.z -.08 cima.bravo 0")
G.k(2.22, "bocas.fecha 0 bocas.ri .6 corpo.z .05 corpo.tomba -3 corpo.y .1 pupila.abre 0", "sai"); G.k(2.50, PARADO, "vai")
