"""J, Recuperacao Selvagem: o olho acha o Cemiterio antes do corpo; ela salta em arco, engole duas cartas, volta de boca cheia, mostra as duas la dentro e as derruba na mao."""
G = Gesto(3.10, batida=2.42, mesa=True, forca=.9, diz=dict(acao=True, contatos=[.98, 2.42], pausas=[[.40, .55]]))
G.gruda(1, .97, 2.27, em=(-.36, .02), frente=-.04, gira=-7, entra=3).gruda(2, .97, 2.27, em=(.36, -.02), frente=-.035, gira=8, entra=3)
G.k(0, PARADO + "carta1.frente 1 carta2.frente 1")
G.carta(0, 1, "cemiterio", gira=-7, dx=-.16).carta(0, 2, "cemiterio", gira=9, dx=.16, dz=-.04).carta(.90, 1, "cemiterio", gira=-7, dx=-.16).carta(.90, 2, "cemiterio", gira=9, dx=.16, dz=-.04)
G.tam(1.0, 1, .62).tam(1.0, 2, .62); G.k(1.0, "carta1.sz .62 carta2.sz .62")
# so o olho
G.k(.12, "olho.x 0 olho.z 0 pupila.x 0 pupila.z 0 pupila.abre 0"); G.k(.22, "olho.x .22 olho.z -.10 pupila.x .09 pupila.z -.08", "sai"); G.k(.36, "pupila.abre .9", "vai")
# agacha e salta
G.k(.40, "corpo.x 0 corpo.z 0 corpo.gira 0 corpo.y 0 bocas.abre 0"); G.k(.52, "corpo.x -.30 corpo.z -.22 corpo.gira -13 corpo.sz .88 corpo.sx 1.05 corpo.y -.5 bocas.abre .2", "vai")
G.k(.55, "corpo.x -.31 corpo.z -.23 corpo.gira -13 corpo.y -.5"); G.k(.70, "corpo.x .80 corpo.z .26 corpo.gira 16 corpo.sz 1.02 corpo.sx 1 corpo.y 1.2 bocas.abre .7", "vai"); G.k(.95, "corpo.x 2.57 corpo.z -3.70 corpo.y 3.26 corpo.gira 8 bocas.abre 1.25 olho.x 0 olho.z .12 pupila.x 0 pupila.z 0", "cai")
G.k(1.0, "bocas.abre 0 bocas.fecha 1.05 corpo.z -3.74 corpo.sz 1", "entra"); G.bate(.98, "contato", .80)
# fuca de boca cheia
G.k(1.10, "corpo.gira -9 corpo.x 2.46 corpo.z -3.66", "vai"); G.k(1.20, "corpo.gira 9 corpo.x 2.62 corpo.z -3.72", "vai"); G.k(1.30, "corpo.gira 0 corpo.x 2.55 corpo.z -3.74 corpo.y 3.26 corpo.sz .94", "vai")
# volta
G.k(1.62, "corpo.x 1.05 corpo.z .20 corpo.y 1.2 corpo.gira -14 corpo.sz 1.02", "volta"); G.k(1.80, "corpo.x 0 corpo.z -.12 corpo.y .5 corpo.gira 3 corpo.sz .96", "vai"); G.k(1.92, "corpo.z .02 corpo.gira 0 corpo.sz 1 bocas.fecha 1.03 olho.z .12 pupila.abre .9", "vai")
# abre e mostra
G.k(2.01, "bocas.fecha 0 bocas.abre 1.25 corpo.tomba -8 corpo.z .08 corpo.y .7", "sai"); G.treme(2.03, 2.17, "olho.x", .03, .08); G.k(2.19, "bocas.abre 1.2 corpo.tomba -8 corpo.z .08 corpo.y .7 olho.z .12")
# derruba na mao; com as cartas na boca o olho fica fechado e abre quando elas caem
G.k(1.93, "olho.sz 1"); G.k(1.95, "olho.sz 0"); G.k(2.27, "olho.sz 0"); G.k(2.38, "olho.sz 1", "sai")
G.k(2.28, "corpo.tomba 14 corpo.z -.10 corpo.y .5 bocas.abre 1.0", "vai"); # as duas viram de costas e entram na ponta do leque, onde ficam
for i, (dx, dz, gr) in ((1, (.92, -.24, 21)), (2, (1.20, -.41, 28))):
    G.carta(2.42, i, "leque", "entra", gira=gr - 14, dx=dx - .25, dz=dz + .42, s=1.35).carta(2.60, i, "leque", "vai", gira=gr, dx=dx, dz=dz, s=1.63, dy=.15 * i).carta(3.10, i, "leque", gira=gr, dx=dx, dz=dz, s=1.63, dy=.15 * i)
    G.k(2.42, "carta%d.vira 0" % i); G.k(2.50, "carta%d.vira 88" % i, "entra"); G.k(2.517, "carta%d.frente 0 carta%d.vira -88" % (i, i), "salto"); G.k(2.60, "carta%d.vira 0" % i, "sai")
G.k(2.46, "bocas.abre .9 corpo.tomba 14"); G.morde(2.56, .95, .07); G.bate(2.56, "acento", .88); G.k(2.62, "bocas.fecha .95 corpo.tomba 10 olho.z 0 pupila.abre .3", "vai"); G.k(2.78, "bocas.fecha 0 bocas.ri .55 corpo.tomba -3 corpo.z .04 corpo.y .1", "sai"); G.k(2.95, "bocas.ri .30", "lin"); G.k(3.10, PARADO, "vai")
