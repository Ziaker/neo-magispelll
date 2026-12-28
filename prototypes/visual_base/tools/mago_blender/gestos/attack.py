"""Atacar: arma o bote com a cauda em mola, salta de boca escancarada em quem olha e fecha a mordida; sacode a presa, solta e limpa os beicos
com o proprio tentaculo, enquanto a estrela, que foi de garupa, comemora com um mortal por cima do chapeu."""
G = Gesto(dur=1.45, batida=.50, puxa=.75)

# afunda e recua, com o sorriso crescendo; a cauda enrola como mola
G.k(.09, "corpo.z -.10 corpo.estica -.14 corpo.y -.35 corpo.x .03 boca.sorri .3")
G.k(.11, "cauda.raiz 8 cauda.meio 6 cauda.ponta 26 cauda.onda .3")
G.k(.22, "corpo.z -.12 corpo.y -1.7 corpo.x .10 corpo.gira 9 corpo.estica -.26 corpo.tomba -10 boca.sorri .75 boca.abre .06", "vai")
G.k(.25, "cauda.raiz 14 cauda.meio 30 cauda.ponta 72 copa.inclina 5 copa.bojo .10", "vai")
# rebola antes de pular
G.k(.28, "corpo.gira 12 corpo.x .13 corpo.estica -.30 corpo.y -1.8 boca.abre .10")
# o bote: a boca abre cedo e chega aberta
G.k(.29, "aba.sx 1")
G.k(.40, "boca.abre 1.0 boca.sorri .35 aba.sx 1.22", "vai")
G.k(.42, "corpo.y 2.5 corpo.z .50 corpo.x -.08 corpo.gira -5 corpo.estica .16 corpo.tomba 0", "vai")
G.k(.43, "cauda.raiz -4 cauda.meio -16 cauda.ponta 30 copa.inclina -4 copa.bojo 0", "vai")
G.k(.46, "boca.abre 1.06 aba.sx 1.30 corpo.y 2.8 corpo.estica -.02 corpo.z .52")
# a mordida, em .50
G.k(.50, "boca.abre -.10 aba.sx 1 corpo.z .22 corpo.y 3.0 corpo.gira 3", "entra")
G.k(.533, "corpo.estica -.30 corpo.z .14 boca.abre -.18", "sai")
G.k(.60, "corpo.estica -.20 corpo.z .16 corpo.y 2.95 corpo.gira 1 boca.sorri -.25")
# sacode a presa, cada vez menos
G.k(.62, "cauda.raiz 0 cauda.meio -20 cauda.ponta 24 cauda.onda .5 copa.inclina 0")
G.k(.66, "corpo.gira 14 corpo.x .13 corpo.vira 12 corpo.estica -.02 corpo.z .30 corpo.y 2.7 boca.torta -5", "vai")
G.k(.74, "corpo.gira -16 corpo.x -.26 corpo.vira -12 corpo.z .20 corpo.y 2.4 boca.torta 6", "vai")
G.k(.82, "corpo.gira 9 corpo.x .10 corpo.vira 7 corpo.z .24 corpo.y 1.9 boca.torta -3 boca.sorri -.1", "vai")
# solta e recua
G.k(.82, "boca.abre -.15 cauda.meio -10 cauda.ponta 24")
G.k(.90, "boca.abre .42 boca.sorri .5 boca.torta 0", "sai")
G.k(.98, "corpo.y .7 corpo.x 0 corpo.gira -6 corpo.vira 0 corpo.z .06 corpo.estica .06", "vai")
G.k(1.02, "boca.abre .12 boca.sorri .85")
# o tentaculo limpa o canto da boca: desce por fora, encosta, esfrega e sai num estalo
G.k(.80, "cauda.toca 0 cauda.tx 1.05 cauda.tz -.20")
G.k(.96, "cauda.toca 1 cauda.raiz 4 cauda.meio 6 cauda.ponta 10", "vai")
G.k(.98, "cauda.tx .98 cauda.tz -.46 cauda.estira 0")
G.k(1.13, "cauda.raiz 12 cauda.meio 16 cauda.ponta 2 cauda.estira .05", "vai")
G.k(1.14, "cauda.tx .66 cauda.tz -.62 corpo.gira -8 corpo.x -.03 corpo.y .3 boca.torta -5", "vai")
G.k(1.06, "cauda.tz -.56")
G.k(1.17, "cauda.tx .64")
G.k(1.12, "corpo.estica -.07 corpo.z -.03 boca.abre .05")
G.k(1.27, "cauda.tx 1.02 cauda.tz -.42 corpo.gira 6 corpo.x .04 boca.torta 4", "vai")
G.k(1.22, "cauda.tz -.58 cauda.toca 1")
G.k(1.28, "cauda.raiz 6 cauda.meio 8 cauda.ponta 14 cauda.estira 0", "vai")
G.k(1.27, "corpo.estica .05 corpo.z .04", "vai")
G.k(1.37, "cauda.toca 0", "vai")
G.k(1.39, "corpo.gira 0 corpo.x 0 corpo.y 0 boca.torta 0", "vai")
G.k(1.36, "boca.sorri .6 boca.abre .02")

# estrela: monta no alto da copa
G.k(.07, "estrela.z -.07 estrela.sq -.20 estrela.gira -12")
G.k(.11, "estrela.x .06 estrela.y -.2")
G.k(.15, "estrela.z .92 estrela.sq .16", "sai")
G.k(.22, "estrela.x -.80 estrela.z .66 estrela.y -1.5 estrela.gira -90 estrela.sq -.16 estrela.bracos -10", "entra")
G.k(.30, "estrela.x -.76 estrela.z .60 estrela.gira -84 estrela.sq -.20")
# vai junto no salto, fica no ar e cai sentada na ponta da cauda
G.k(.44, "estrela.x .06 estrela.z 1.72 estrela.y 1.7 estrela.gira -10 estrela.sq .14 estrela.bracos 16", "vai")
G.k(.41, "estrela.cauda 0 estrela.hx .04 estrela.hz .22")
G.k(.55, "estrela.cauda 1 estrela.sq -.20 estrela.gira 12 estrela.bracos 0", "vai")
G.k(.68, "estrela.gira 34 estrela.sq .06 estrela.bracos 10")
G.k(.77, "estrela.gira -26")
# salta da garupa e comemora com um mortal por cima do chapeu
G.k(.80, "estrela.cauda 1 estrela.sq -.18 estrela.gira 0 estrela.x .44 estrela.z 1.10 estrela.y 1.9")
G.k(.89, "estrela.cauda 0 estrela.sq .20 estrela.bracos 14", "vai")
G.k(1.05, "estrela.z 2.25 estrela.sq 0 estrela.pop .15", "sai")
G.k(1.08, "estrela.x -.35 estrela.y .7 estrela.gira -200")
G.k(1.26, "estrela.x .52 estrela.gira 0")
G.k(1.27, "estrela.z -.08 estrela.y .45", "entra")
G.k(1.30, "estrela.sq -.20 estrela.bracos -8 estrela.pop 0")
G.k(1.38, "estrela.z .10 estrela.sq .08 estrela.bracos 8 estrela.x .02 estrela.y 0")
G.k(1.45, "corpo.estica 0 corpo.z 0 boca.sorri 0 boca.abre 0 estrela.x 0 estrela.z 0 estrela.sq 0 estrela.bracos 0 cauda.onda 1 cauda.raiz 0 cauda.meio 0 cauda.ponta 0")
