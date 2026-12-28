"""Lancar 2, o chicote: o tentaculo mergulha atras da copa, pesca a carta pela ponta, arma torcendo o corpo inteiro para um lado e
estala para o outro; a estrela, agarrada na aba, e sacudida junto e sai tonta."""
G = Gesto(dur=1.15, solta=.467, voo=(0.0, 720))

# toma impulso, e a ponta passa por cima e mergulha la atras
G.k(.05, "corpo.x .05 corpo.z .05 corpo.gira -3 corpo.estica .08 boca.sorri .3 cauda.ponta 14")
G.k(.16, "corpo.x .08 corpo.z -.08 corpo.y -.10 corpo.gira 8 corpo.vira 12 corpo.estica -.20 boca.sorri -.2 boca.torta 4", "vai")
G.k(.04, "cauda.dura 0")
G.k(.12, "cauda.dura .8")
G.k(.15, "copa.inclina -20 cauda.raiz -60 cauda.meio -215 cauda.ponta -130 cauda.estira .26 cauda.onda .2", "vai")
G.k(.20, "cauda.meio -205 cauda.ponta -140 cauda.dura .8 cauda.estira .20")
G.k(.25, "cauda.estira .02", "vai")
# pesca a carta e arma, torcendo inteiro
G.k(.285, "corpo.x -.12 corpo.z .02 corpo.y -.20 corpo.gira -20 corpo.vira -26 corpo.estica .05 boca.sorri -.5 boca.torta -5", "vai")
G.k(.30, "copa.inclina -10 cauda.raiz -20 cauda.meio -72 cauda.ponta -36 cauda.estira .10 cauda.dura .4", "vai")
G.k(.345, "corpo.x -.28 corpo.z -.09 corpo.gira -24 corpo.vira -30 corpo.estica -.13 copa.inclina -13 cauda.meio -80 cauda.ponta -50")
# estala: corpo, raiz, ponta
G.k(.43, "corpo.x -.02 corpo.z .10 corpo.y .50 corpo.gira 11 corpo.vira 24 corpo.estica .10 boca.sorri -.2 boca.torta 5 boca.abre .10", "vai")
G.k(.445, "copa.inclina 6 cauda.raiz 8 cauda.meio -40", "vai")
G.k(.47, "cauda.ponta 56 cauda.estira .07 cauda.dura .3", "vai")
G.k(.57, "corpo.x .08 corpo.z -.11 corpo.y .40 corpo.gira 16 corpo.estica -.14", "sai")
G.k(.59, "cauda.raiz 16 cauda.meio 6 cauda.ponta 34 cauda.estira .05 cauda.dura 0", "sai")
# a aba estala junto e sacode a estrela
G.k(.37, "abaD.sobe 0")
G.k(.433, "abaD.sobe -32", "vai")
G.k(.53, "abaD.sobe 36", "vai")
G.k(.58, "abaD.sobe 32")
G.k(.70, "abaD.sobe 0")
# volta, passa do ponto e assenta
G.k(.75, "corpo.x -.07 corpo.z .06 corpo.y 0 corpo.gira -8 corpo.vira -4 corpo.estica .08 boca.abre 0 boca.torta 0", "vai")
G.k(.79, "copa.inclina -3 cauda.raiz -8 cauda.meio -36 cauda.ponta 26 cauda.estira .03 cauda.onda 1", "vai")
# de peito estufado, balanca de um lado para o outro e da uma ultima estaladinha com a ponta
G.k(.88, "corpo.x .04 corpo.gira 5 corpo.vira 0 corpo.z -.03 corpo.estica -.05 boca.sorri .8", "vai")
G.k(.93, "copa.inclina 2 cauda.raiz 2 cauda.meio -30 cauda.ponta -26", "vai")
G.k(1.00, "corpo.x -.01 corpo.gira -2 corpo.z .05 corpo.estica .05 boca.sorri .85 cauda.meio -4 cauda.ponta 50", "vai")
G.k(1.15, "corpo.x 0 corpo.gira 0 corpo.z 0 corpo.estica 0 boca.sorri 0 copa.inclina 0 cauda.raiz 0 cauda.meio 0 cauda.ponta 0 cauda.estira 0")

# a carta estava escondida atras da copa: a ponta a fisga la e a traz pendurada
G.k(.12, "carta.s 0 carta.x -.02 carta.z -.06 carta.y -.70 carta.gira 6 carta.cauda 0")
G.k(.12 + 1 / 60, "carta.s .72", "salto")
G.k(.15, "carta.s .72")
G.k(.20, "carta.s 1")
G.k(.13, "carta.cauda 0")
G.k(.15, "carta.x .04")
G.k(.183, "carta.x -.02")
G.k(.20, "carta.cauda 1 carta.x 0 carta.z 0 carta.gira 0 carta.y -.70", "vai")
G.k(.25, "carta.y -.70")
G.k(.31, "carta.y 0")

# a estrela se agarra na aba
G.k(.05, "estrela.x .08 estrela.z -.10 estrela.sq -.18 estrela.bracos -8")
G.k(.09, "estrela.abaD 0 estrela.hx .14 estrela.hz .15")
G.k(.12, "estrela.x .20 estrela.z .08 estrela.sq .14 estrela.gira 14")
G.k(.20, "estrela.abaD 1 estrela.sq -.10 estrela.gira -10 estrela.bracos 10", "vai")
G.k(.31, "estrela.gira -36 estrela.hx .08 estrela.hz .14 estrela.sq .06")
G.k(.37, "estrela.gira -48 estrela.hx .04 estrela.hz .15")
G.k(.433, "estrela.gira 78 estrela.hx .14 estrela.hz -.04 estrela.sq .30", "vai")
G.k(.50, "estrela.gira 92 estrela.hx .10 estrela.hz .02 estrela.sq .26")
G.k(.60, "estrela.gira 100 estrela.hx .14 estrela.hz .08 estrela.sq .20")
G.k(.63, "estrela.abaD 1 estrela.x .60 estrela.z .20")
# larga e volta cambaleando
G.k(.75, "estrela.abaD 0 estrela.x 1.00 estrela.z .62 estrela.gira 320 estrela.sq 0", "vai")
G.k(.86, "estrela.x .58 estrela.z .36 estrela.gira 416 estrela.bracos -4")
G.k(.96, "estrela.x .32 estrela.z -.08 estrela.gira 318 estrela.sq -.10 estrela.bracos 8")
G.k(1.06, "estrela.x -.04 estrela.z .06 estrela.gira 386 estrela.sq .04")
G.k(1.15, "estrela.x 0 estrela.z 0 estrela.gira 360 estrela.sq 0 estrela.bracos 0")
