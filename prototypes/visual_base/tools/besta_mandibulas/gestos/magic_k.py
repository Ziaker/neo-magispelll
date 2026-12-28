"""K, Roubo Brutal: vem de mansinho, arma a boca em volta da sua carta e espera; fecha, arranca aos puxoes e volta. Ao pousar a sua, a dela sai deslizando para o seu lado, como troco."""
G = Gesto(3.40, batida=1.30, mesa=True, azul=(2,), forca=.9, diz=dict(acao=True, golpe=[1.22, 1.37], contatos=[1.30, 2.50], pausas=[[1.0, 1.24]]))
G.gruda(2, 1.30, 2.50, entra=5)
G.k(0, PARADO)
G.carta(0, 1, "campo", dy=-1.2).carta(0, 2, "seu").carta(1.28, 2, "seu")
# de mansinho, pelo canto
G.k(.10, "olho.z 0 pupila.z 0 bocas.fecha 0"); G.k(.24, "olho.z -.12 pupila.z -.10 bocas.fecha .30 cima.bravo .6 pupila.sx .8", "vai")
G.k(.20, "corpo.x 0 corpo.z 0 corpo.gira 0 corpo.y 0"); G.k(.44, "corpo.x -.50 corpo.z -.12 corpo.gira -9 corpo.y .4", "vai"); G.k(.68, "corpo.y 3.165", "vai"); G.k(.94, "corpo.x -.10 corpo.z -3.74 corpo.y 3.165 corpo.gira 3", "lento"); G.k(.66, "bocas.fecha .30 bocas.abre 0")
# a armadilha armada: a boca abre em volta da carta e o olho sobe para voce
G.k(1.02, "bocas.fecha 0 bocas.abre 1.12 cima.bravo .15 corpo.x 0 corpo.gira 0 corpo.z -3.82", "vai"); G.k(1.10, "olho.z .22 pupila.z .02 pupila.sx 1", "vai"); G.k(1.18, "pupila.abre .7", "vai"); G.k(1.25, "corpo.z -3.80 corpo.y 3.165 bocas.abre 1.42 olho.z .22 corpo.gira 0 corpo.x 0")
G.k(1.30, "bocas.abre 0 bocas.fecha .98", "lin"); G.k(1.30, "corpo.z -3.80 corpo.x 0 corpo.gira 0"); G.k(1.25, "olho.sz 1"); G.k(1.30, "olho.z .08 olho.sz .15", "entra"); G.k(1.42, "olho.sz 1", "sai"); G.k(1.35, "cima.bravo .7 pupila.abre 0"); G.bate(1.30, "contato", .80)
G.k(1.38, "corpo.z -3.80 corpo.x 0 corpo.gira 0"); G.k(1.38, "carta2.s 1.15 carta2.sz 1.15", "vai")
# puxa, a carta resiste, escorrega... e arranca
G.k(1.56, "corpo.z -3.45 corpo.y 3.165 corpo.gira 10 corpo.x -.14", "vai"); G.k(1.72, "corpo.z -3.62 corpo.gira -7 corpo.x .10 corpo.y 3.165 corpo.sz .95 corpo.tomba 0", "vai"); G.k(1.76, "corpo.z -3.63 corpo.gira -8 corpo.x .10")
G.k(1.88, "corpo.y 3.165"); G.k(2.02, "corpo.z -.50 corpo.y .2 corpo.gira 8 corpo.x -.16 corpo.sz 1 corpo.tomba -10", "volta"); G.k(2.16, "corpo.x -.30 corpo.z -.56 corpo.y -.1 corpo.gira 9 corpo.tomba -7 bocas.fecha .98", "vai")
# embala de lado e pousa varrendo
G.k(2.32, "corpo.x -.80 corpo.z -1.20 corpo.y 1.6 corpo.gira 17 corpo.tomba 0", "vai"); G.k(2.36, "corpo.x -.84 corpo.z -1.24 corpo.gira 18"); G.k(2.48, "bocas.fecha .98")
G.carta(2.46, 1, "campo", dy=-1.2); G.carta(2.76, 1, "seu", "sai", gira=356, dy=-1.2)
G.k(2.48, "corpo.x .04 corpo.z -2.78 corpo.y 3.165 corpo.gira -4", "cai"); G.bate(2.50, "contato", .74, (.25, .97)); G.carta(2.55, 2, "campo", "sai")
G.k(2.54, "bocas.fecha .6"); G.k(2.64, "corpo.x 0 corpo.gira 0 corpo.z -2.40 corpo.y 3.0 bocas.fecha .1", "sai")
# e minha
G.k(2.76, "bocas.fecha .1 cima.bravo .7 olho.z .08 pupila.sx 1"); G.morde(2.86, 1.0, .07); G.bate(2.86, "acento", .93); G.k(2.92, "bocas.fecha 1 corpo.z -2.46 corpo.y 2.9 cima.bravo .3"); G.k(3.04, "bocas.fecha 0 cima.bravo .5", "sai"); G.k(3.08, "corpo.z -2.44 corpo.y 2.9"); G.k(3.40, PARADO, "vai")
