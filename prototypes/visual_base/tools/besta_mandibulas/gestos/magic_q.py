"""Q, Troca Predatoria: morde a propria carta, sacode como presa e a arremessa no Cemiterio; vai buscar outra, vira de costas no caminho e a carimba no lugar com o queixo."""
G = Gesto(3.60, batida=2.76, mesa=True, forca=.9, diz=dict(acao=True, contatos=[.46, 1.00, 1.90, 2.76], pausas=[[1.2, 1.5]]))
G.gruda(1, .46, 1.00, entra=4).gruda(2, 1.90, 2.75, entra=4)
G.k(0, PARADO + "carta2.frente 1 carta2.vira 0")
G.carta(0, 1, "campo").carta(0, 2, "cemiterio", gira=6).carta(.44, 1, "campo").carta(1.88, 2, "cemiterio", gira=6)
# desce e morde
G.k(.13, "corpo.z .12 corpo.tomba -7 pupila.z -.08 olho.z -.05 bocas.abre .2", "vai"); G.k(.41, "corpo.z -2.74 corpo.y 3.165 corpo.tomba 0 bocas.abre .9 cima.bravo .5", "cai"); G.k(.16, "corpo.x 0"); G.k(.28, "corpo.x -.22", "vai"); G.k(.41, "corpo.x 0", "vai"); G.k(.46, "bocas.abre 0 bocas.fecha .72 corpo.z -2.78 corpo.y 3.165 olho.z .08 pupila.z 0", "entra")
G.k(.52, "carta1.s 1.1 carta1.sz 1.1", "vai")
# sacode, cada vez mais forte
G.k(.52, "corpo.x 0 corpo.gira 0 corpo.vira 0 corpo.z -2.78 corpo.y 3.165"); G.k(.62, "corpo.x -.22 corpo.gira 12 corpo.vira -12 corpo.z -2.35 corpo.y 2.8", "vai"); G.k(.73, "corpo.x .28 corpo.gira -15 corpo.vira 16 corpo.z -2.30", "vai")
G.k(.86, "corpo.x -.62 corpo.gira 27 corpo.vira -26 corpo.z -2.10 corpo.y 2.4 bocas.fecha .72", "vai"); G.k(.90, "corpo.x -.66 corpo.gira 28 corpo.vira -27")
G.k(1.00, "corpo.x .46 corpo.gira -24 corpo.vira 26 corpo.z -2.25 corpo.y 2.8 bocas.fecha .6", "corre"); G.k(1.04, "bocas.fecha 0 bocas.abre .6", "sai"); G.k(1.12, "corpo.x .66 corpo.gira -31 corpo.vira 30", "sai")
G.carta(1.30, 1, "cemiterio", "entra", gira=-348, dx=.10, dz=-.08, dy=-.25).carta(3.60, 1, "cemiterio", gira=-348, dx=.10, dz=-.08, dy=-.25)
G.k(1.04, "carta1.sx 1.1"); G.k(1.12, "carta1.sx .30", "entra"); G.k(1.134, "carta1.frente 1", "salto")            # vira a face no voo: no Cemiterio todas ficam abertas
# acompanha a queda com o olho e volta ao prumo
G.k(1.10, "olho.x 0 olho.z .08 pupila.x 0"); G.k(1.22, "olho.x .20 olho.z -.10 pupila.x .09 pupila.z -.07 cima.bravo .2", "vai"); G.k(1.36, "corpo.x .30 corpo.gira -4 corpo.vira 8 corpo.z -2.05 corpo.y 2.0 bocas.abre .25", "vai"); G.k(1.50, "corpo.x .28 corpo.gira -5 corpo.z -2.08 corpo.y 2.0 corpo.sz 1 corpo.sx 1 bocas.abre .25")
# salta sobre o Cemiterio e pega a outra
G.k(1.62, "corpo.x .10 corpo.z -2.26 corpo.gira -14 corpo.sz .90 corpo.sx 1.05 corpo.vira 0", "vai"); G.k(1.73, "corpo.x 1.20 corpo.z -1.95 corpo.gira 14 corpo.sz 1.02 corpo.sx 1 corpo.y 2.8 bocas.abre .9", "vai")
G.k(1.86, "corpo.x 2.57 corpo.z -3.24 corpo.y 3.165 corpo.gira 4 bocas.abre .95", "cai"); G.k(1.90, "bocas.abre 0 bocas.fecha .72 olho.x 0 olho.z .08 pupila.x 0 pupila.z 0", "entra"); G.bate(1.90, "contato", .80)
G.k(1.97, "corpo.x 2.57 corpo.z -3.26 corpo.y 3.165 corpo.gira 4 carta2.s 1.1 carta2.sz 1.1", "vai")
# volta em arco; no meio, a carta vira de costas
G.k(2.08, "corpo.y 3.165"); G.k(2.18, "corpo.x 1.25 corpo.z -1.70 corpo.gira -12 corpo.y 2.6", "vai"); G.k(2.40, "corpo.x 0 corpo.z -1.95 corpo.gira 3 corpo.y 2.8", "vai")
G.k(2.167, "carta2.vira 0"); G.k(2.233, "carta2.vira 88", "entra"); G.k(2.25, "carta2.frente 0 carta2.vira -88", "salto"); G.k(2.317, "carta2.vira 0", "sai")
# carimba
G.k(2.58, "corpo.z -1.62 corpo.y 2.6 corpo.gira 0 corpo.tomba -10 corpo.sz 1.04 corpo.sx 1", "vai"); G.k(2.63, "corpo.z -1.60 corpo.tomba -11 bocas.fecha .72")
G.k(2.75, "corpo.z -2.82 corpo.y 3.165 corpo.tomba 0", "entra"); G.bate(2.76, "contato", .74); G.carta(2.784, 2, "campo", "sai")
G.k(2.78, "bocas.fecha .8 corpo.sz 1"); G.k(2.90, "corpo.z -2.46 corpo.y 3.0 bocas.fecha .35", "sai"); G.k(3.02, "corpo.z -2.52 corpo.y 2.9 cima.bravo 0 cima.fecha .2 baixo.fecha .2 olho.z 0", "vai")
G.morde(3.14, .95, .07); G.k(3.18, "bocas.fecha .95 corpo.z -2.50 corpo.y 2.8"); G.k(3.30, "bocas.fecha 0", "sai"); G.k(3.60, PARADO, "vai")
