"""Lancar 1, o cuspe: puxa o ar, incha as bochechas, segura tremendo com a cauda em mola e cospe a carta rasante; o tranco o joga
para tras, o sopro leva a estrela rodando, e ela volta tonta enquanto ele da um sorriso torto."""
G = Gesto(dur=1.15, solta=.433)

# puxa o ar: estica para cima e para tras, boquinha aberta
G.k(.10, "corpo.x .05 corpo.z .10 corpo.y -.10 corpo.gira 3 corpo.estica .15 boca.abre .20 boca.sorri -.2 copa.bojo -.10", "sai")
G.k(.13, "cauda.raiz -4 cauda.meio -30 cauda.ponta 10 copa.inclina 2", "sai")
# engole: a copa incha de uma vez e o corpo senta
G.k(.19, "corpo.x .10 corpo.z -.10 corpo.y -.22 corpo.gira 7 corpo.vira 8 corpo.estica -.04 boca.abre -.20 boca.sorri -.45 copa.bojo .40", "vai")
G.k(.23, "cauda.raiz -8 cauda.meio -52 cauda.ponta 62 copa.inclina 2", "vai")
# segura: cada vez mais cheio, tremendo
G.k(.21, "corpo.treme 0")
G.k(.34, "corpo.treme 1.1")
G.k(.36, "copa.bojo .66 corpo.x .13 corpo.z -.13 corpo.y -.28 corpo.gira 9 corpo.estica -.08 cauda.raiz -10 cauda.meio -66 cauda.ponta 84 boca.abre -.20 boca.sorri -.60")
G.k(.38, "corpo.treme 0")
# cospe: a carta desce de tras da copa para dentro da boca e sai por cima do labio
G.k(.42, "boca.abre .92 boca.sorri -.1", "vai")
G.k(.42, "copa.bojo -.08", "vai")
G.k(.433, "corpo.y -.02", "vai")
G.k(.45, "corpo.x -.16 corpo.z .08 corpo.gira -12 corpo.vira 0 corpo.estica .17", "vai")
G.k(.47, "copa.inclina -9 cauda.raiz -10 cauda.meio -36 cauda.ponta 10", "vai")
G.k(.49, "corpo.x -.17 corpo.y .24 corpo.gira -13 corpo.estica .15 boca.abre .88")
G.k(.34, "carta.s 0 carta.boca 1 carta.x .04 carta.z .46 carta.y -.40 carta.gira 97")
G.k(.34 + 1 / 60, "carta.s 1", "salto")
G.k(.383, "carta.z .42 carta.y -.36 carta.gira 97")
G.k(.40, "carta.x .06")
G.k(.417, "carta.y -.06")
G.k(.433, "carta.y .15")
G.k(.45, "carta.x -.08 carta.y .32 carta.z -.26 carta.gira 78", "entra")
# tranco: um soco para tras, ele quase vira; a cauda passa por cima e a boca bate mole
G.k(.60, "corpo.x .20 corpo.z .16 corpo.y -.45 corpo.gira 17 corpo.vira 10 corpo.estica -.10 boca.abre .16", "vai")
G.k(.66, "cauda.raiz 6 cauda.meio -16 cauda.ponta 34 copa.inclina 6", "vai")
G.k(.67, "corpo.z -.09 corpo.estica -.17")
G.k(.69, "boca.abre .36 boca.torta 5")
G.k(.79, "corpo.x -.04 corpo.z .05 corpo.y 0 corpo.gira -5 corpo.vira 0 corpo.estica .07 boca.abre 0 boca.torta 0 copa.bojo 0", "vai")
# sorriso torto: um canto sobe, o outro nao; meneia a cabeca, satisfeito
G.k(.76, "boca.sorri -.1 abaD.sobe 0 abaE.sobe 0")
G.k(.90, "boca.sorri .75 boca.torta -7 abaD.sobe 24 abaE.sobe -18 corpo.gira 6 corpo.z -.02 corpo.x .04 corpo.estica -.03", "vai")
G.k(.94, "cauda.raiz 0 cauda.meio -18 cauda.ponta 30 copa.inclina 3")
G.k(1.01, "boca.sorri .75 boca.torta -7 abaD.sobe 26 abaE.sobe -18 corpo.gira 4 corpo.z .05 corpo.estica .03")
G.k(1.15, "boca.sorri 0 boca.torta 0 corpo.gira 0 corpo.z 0 corpo.x 0 corpo.estica 0 cauda.meio 0 cauda.ponta 0 copa.inclina 0 abas.sobe 0", "vai")

# a estrela chega perto para ver a bochecha
G.k(.12, "estrela.x .10 estrela.z .06 estrela.gira 6")
G.k(.27, "estrela.x .34 estrela.z -.12 estrela.gira -14 estrela.bracos 6 estrela.y .1")
G.k(.37, "estrela.x .42 estrela.z -.16 estrela.gira -26 estrela.sq -.18 estrela.bracos -10")
# o sopro a leva
G.k(.43, "estrela.gira 0")
G.k(.53, "estrela.x 1.00 estrela.z .44 estrela.sq .18 estrela.y .5", "sai")
G.k(.67, "estrela.x 1.06 estrela.z 1.26 estrela.sq 0 estrela.bracos 8")
G.k(.80, "estrela.x .60 estrela.z .90")
G.k(.86, "estrela.gira 690 estrela.y .1")
G.k(.91, "estrela.x .20 estrela.z -.10 estrela.sq -.18 estrela.bracos -8", "vai")
# tonta: cambaleia para um lado e para o outro
G.k(.96, "estrela.gira 756 estrela.x .22")
G.k(1.04, "estrela.gira 698 estrela.z .08 estrela.x -.02 estrela.sq .05 estrela.bracos 6")
G.k(1.10, "estrela.gira 728 estrela.x .03")
G.k(1.15, "estrela.gira 720 estrela.z 0 estrela.x 0 estrela.y 0 estrela.sq 0 estrela.bracos 0")
