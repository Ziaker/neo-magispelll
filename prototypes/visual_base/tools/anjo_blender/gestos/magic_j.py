"""Bencao Divina: a aureola vira portal no ceu, uma carta desce como pluma ate a concha das asas, ele se exibe com ela e a guarda."""
G = Gesto(dur=2.4, batida=1.12)
CONCHA = "asa.fora -.72 asa.y .35 asa.p1 12 asa.p1b 25 asa.p2 10 asa.p2b 6"

# encolhe, juntando folego
G.k(.11, "corpo.z -.12 corpo.sz .84 corpo.sx 1.08 cabeca.z -.06 aureola.tomba 8 traco.abre -10 asa.sobe 14 asa.fora .06", "vai")
# a aureola salta para o ceu e deita aberta; os tracos saem da frente em leque, cada um no seu tempo
G.k(.20, "cabeca.x .10 aureola.sz 1.25 aureola.sx .92 aureola.tomba 0", "vai")
G.k(.26, "corpo.z .08 corpo.sz 1.08 corpo.sx .97", "sai")
G.k(.34, "cabeca.z 1.36 cabeca.x 0", "vai")
G.k(.38, "aureola.tomba -52 aureola.sx 1.24 aureola.sz 1.10", "vai")
G.k(.30, "tracoE.gira 40 tracoE.sai .16", "vai")
G.k(.36, "tracoM.sai .10 tracoM.estica 1.2", "vai")
G.k(.42, "tracoD.gira -40 tracoD.sai .16", "vai")
G.k(.46, "cabeca.z 1.36 corpo.z 0 corpo.sz 1 corpo.sx 1")
G.k(.50, "aureola.tomba -42 aureola.sx 1.12 aureola.sz 1")
# as asas descem abertas e se juntam em concha
G.k(.24, "asa.sobe 34 asa.fora .14 asa.z .02", "vai")
G.k(.38, "asa.sobe -44 asa.fora -.20 asa.z -.52 asa.y .2", "vai")
G.k(.50, CONCHA + " asa.sobe -34 asa.z -.58", "vai")
# a carta desce de dentro do portal, em arcos de pluma
G.k(.42, "carta.s 0 carta.x 0 carta.y -.3 carta.z 1.22 carta.gira 0 carta.vira 0")
G.k(.60, "carta.s .74 carta.x .24 carta.y 0 carta.z .86 carta.gira 22 carta.vira 24", "vai")
G.k(.70, "carta.x .02 carta.z .52 carta.gira 0 carta.vira 0 carta.y .15 carta.s .8", "lin")
G.k(.81, "carta.x -.26 carta.z .42 carta.gira -20 carta.vira -24")
G.k(.92, "carta.x 0 carta.z .08 carta.gira 0 carta.vira 0", "lin")
G.k(1.01, "carta.x .15 carta.z .02 carta.gira 11 carta.vira 12")
G.k(1.12, "carta.x 0 carta.z -.38 carta.gira 0 carta.vira 0", "entra")
# a concha corre atras dela, sempre um pouco atrasada, e o portal acompanha
G.k(.56, "corpo.x 0 cabeca.gira 0")
G.k(.70, "corpo.x .12 cabeca.gira 6", "vai")
G.k(.90, "corpo.x -.12 cabeca.gira -6", "vai")
G.k(1.10, "corpo.x .02 cabeca.gira 2", "vai")
# pousa: a concha cede com o peso e devolve
G.k(1.10, CONCHA + " asa.sobe -34 asa.z -.58 corpo.z 0 aureola.tomba -42 cabeca.z 1.36")
G.k(1.22, "corpo.z -.12 asa.z -.70 asa.sobe -20 asa.p1b 32 carta.z -.62 carta.s .8", "sai")
G.k(1.20, "aureola.tomba -16 cabeca.z 1.34 cabeca.gira 0 corpo.x 0", "vai")          # o portal pisca com o baque
G.k(1.34, "corpo.z .04 asa.z -.50 asa.sobe -38 asa.p1b 22 carta.z -.24", "vai")
# ergue a carta com orgulho, de sorriso aberto e cabeca de lado
G.k(1.40, "aureola.tomba 20 aureola.cuia .8 aureola.sorriso .2", "vai")
G.k(1.54, "corpo.z .14 corpo.x .05 corpo.sz 1.04 asa.z -.16 asa.sobe -24 asa.p1b 14 carta.x .05 carta.z .20 carta.s 1.02 carta.gira 7 carta.vira -10", "sai")
G.k(1.54, "aureola.tomba 44 aureola.cuia .62 aureola.sx 1.06 cabeca.z 1.38 cabeca.gira 9 cabeca.x .06", "sai")
G.treme(1.48, 1.80, "traco.gira", 9)
G.k(1.72, "corpo.x -.03 carta.x -.03 carta.gira -4 carta.vira 8 cabeca.gira -5 cabeca.x -.04", "vai")
# abraca a carta: as asas fecham na frente dela, ela some la dentro, e abrem vazias
G.k(1.78, "carta.z .25 carta.s 1.02 corpo.z .14 asa.z -.16 asa.fora -.72 aureola.cuia .62 aureola.tomba 44 cabeca.z 1.38")
G.k(1.90, "asa.fora -.52 asa.sobe 50 asa.z -.20 asa.y .8 asa.p1 0 asa.p1b 4 asa.p2 8 asa.p3 14", "vai")
G.k(1.90, "carta.z -.30 carta.x 0 carta.y -.3 carta.gira 0 carta.vira 0 carta.s .70", "vai")
G.k(1.95, "carta.s 0", "entra")
G.k(1.93, "corpo.z -.04 corpo.x 0 corpo.sz .95 corpo.sx 1.03", "vai")
G.h(1.99, "asa")
# a aureola desce e encaixa no lugar com um saltinho; o traco preguicoso chega por ultimo
G.k(2.06, "cabeca.z -.10 cabeca.x 0 cabeca.gira 0 aureola.tomba 6 aureola.cuia .2 aureola.sx 1.10 aureola.sz .9", "entra")
G.k(2.17, "cabeca.z .10 aureola.sx .97 aureola.sz 1.04 aureola.tomba 0 aureola.cuia 0 aureola.sorriso .3", "sai")
G.k(2.28, "cabeca.z 0 aureola.sx 1 aureola.sz 1")
G.k(2.34, "aureola.sorriso 0")
G.k(2.10, "tracoE.gira 0 tracoE.sai 0 corpo.z -.08", "vai")
G.k(2.18, "tracoM.gira 0 tracoM.sai 0 tracoM.estica 1", "vai")
G.k(2.30, "tracoD.gira 0 tracoD.sai 0", "passa")
G.k(2.24, "corpo.z .03 corpo.sz 1 corpo.sx 1")
G.k(2.36, "corpo.z 0")
G.k(2.20, "asa.sobe 8 asa.fora .04 asa.z .03 asa.p1 0 asa.p1b 0 asa.p2 0 asa.p2b 0 asa.p3 0", "vai")
G.k(2.38, "asa.sobe 0 asa.fora 0 asa.z 0 asa.y 0")
