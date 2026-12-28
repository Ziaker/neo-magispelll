"""Perdeu: a estrela se apaga, gira tonta e cai desmaiada na aba, que cede; o tentaculo cutuca de leve, espera, cutuca mais forte;
ela acorda num arrepio, ele a levanta pela ponta, e os dois encaram quem ve, ofendidos."""
G = Gesto(dur=3.0, ondas=2)

# a noticia: os dois levantam, sem ar
G.k(.10, "corpo.z .07 corpo.estica .07 boca.abre .12 boca.sorri -.3 cauda.meio -22 cauda.ponta 4", "sai")
G.k(.12, "estrela.z .26 estrela.x .06 estrela.sq .14 estrela.pop .10 estrela.bracos 14", "sai")
# ela roda, tonta, e apaga
G.k(.27, "estrela.x .30 estrela.z .40 estrela.gira 34 estrela.sq 0 estrela.bracos 4")
G.k(.40, "estrela.x .02 estrela.z .46 estrela.gira -32 estrela.pop -.14 estrela.bracos -8")
G.k(.50, "estrela.x .02 estrela.z .46 estrela.gira 10 estrela.bracos -14 estrela.cabeca 14 estrela.pop -.26")
# despenca de lado na aba
G.k(.66, "estrela.x -.24 estrela.z -.55 estrela.sq .10", "entra")
G.k(.66, "estrela.gira 296 estrela.pop -.24")
G.k(.60, "estrela.abaD 0 estrela.hx -.34 estrela.hz .19")
G.k(.66, "estrela.abaD 1")
G.k(.70, "estrela.sq .30 estrela.hz .20 estrela.pop -.12")
G.k(.77, "estrela.hz .36 estrela.gira 256 estrela.sq .12", "sai")
G.k(.85, "estrela.hz .19 estrela.gira 272 estrela.sq .34 estrela.bracos -16", "entra")
# a aba cede, bate de volta e assenta
G.k(.65, "abaD.sobe 0")
G.k(.72, "abaD.sobe -24", "sai")
G.k(.82, "abaD.sobe 5", "vai")
G.k(.90, "abaD.sobe -10", "vai")
G.k(1.0, "abaD.sobe -4", "vai")
# ele acompanha a queda com a boca aberta e se inclina para ver
G.k(.42, "corpo.z .05 corpo.estica .05 boca.abre .14 cauda.meio -26 cauda.ponta 8 corpo.gira 0")
G.k(.74, "corpo.z -.07 corpo.estica -.08 corpo.gira 5 boca.abre .20 boca.sorri -.5", "vai")
G.k(.92, "corpo.z -.02 corpo.estica 0 corpo.gira 3 boca.abre 0 boca.sorri -.6 copa.inclina 4")
# arma e cutuca de leve: ela so balanca
G.k(.88, "cauda.pega 0 cauda.px .10 cauda.pz .55")
G.k(1.06, "cauda.pega 1", "vai")
G.k(1.10, "cauda.pz .48 cauda.px .06")
G.k(1.18, "cauda.pz .15 cauda.px .02", "entra")
G.k(1.18, "estrela.gira 272 estrela.sq .32 estrela.hz .19 estrela.hx -.34 abaD.sobe -4")
G.k(1.22, "estrela.gira 286 estrela.sq .38 estrela.hz .20 abaD.sobe -11", "sai")
G.k(1.32, "estrela.gira 266 estrela.sq .30 estrela.hz .19 abaD.sobe -3", "vai")
G.k(1.42, "estrela.gira 272 estrela.sq .33 abaD.sobe -4")
G.k(1.29, "cauda.pz .46 cauda.px .10", "vai")
# espera... nada; olha mais de perto
G.k(1.10, "corpo.gira 3 corpo.z -.02 copa.inclina 4 boca.sorri -.6")
G.k(1.19, "corpo.gira 7 corpo.x .03 corpo.estica -.03", "vai")
G.k(1.32, "corpo.gira 4 corpo.x 0 corpo.estica 0")
G.k(1.48, "corpo.gira 6 corpo.tomba 6 copa.inclina 7 cauda.pz .42 cauda.px .16 boca.torta -5")
# arma mais alto e cutuca com forca
G.k(1.48, "estrela.hz .18")
G.k(1.62, "estrela.hz .12", "vai")                       # ele se ergue e a aba leva a estrela junto
G.k(1.63, "cauda.pz .74 cauda.px .04 corpo.gira -2 corpo.z .03 corpo.estica .05 copa.inclina 0 corpo.tomba 2", "vai")
G.k(1.71, "cauda.pz .12 cauda.px 0", "entra")
G.k(1.72, "corpo.gira 10 corpo.x .06 corpo.z -.07 corpo.estica -.09 copa.inclina 6 boca.torta 0", "vai")
G.k(1.71, "estrela.gira 272 estrela.sq .33 estrela.hz .19 abaD.sobe -4 estrela.pop -.12 estrela.bracos -16 estrela.cabeca 14")
G.k(1.75, "abaD.sobe -16 estrela.sq .38 estrela.gira 280 estrela.hz .30", "sai")
# ela acorda num arrepio
G.k(1.784, "estrela.hz .44", "sai")                     # sai de cima da aba antes de se abrir
G.k(1.84, "estrela.hz .49 estrela.gira 352 estrela.sq .20 estrela.pop .10 estrela.bracos 18 estrela.cabeca 0", "sai")
G.k(1.84, "abaD.sobe 7", "vai")
G.k(1.94, "estrela.hz .25 estrela.sq -.10 abaD.sobe -8", "vai")
for i, t in enumerate((1.89, 1.93, 1.97, 2.01, 2.05)):
    G.k(t, "estrela.gira %d estrela.bracos %d" % ((371, 349, 368, 353, 362)[i], (4, 16)[i % 2]))
G.k(1.80, "cauda.pz .50 cauda.px .06", "sai")
G.k(1.90, "corpo.gira 1 corpo.x 0 corpo.z .02 corpo.estica .03 copa.inclina 2 boca.sorri -.35 boca.abre .08")
# ele a levanta pela ponta
G.k(2.04, "cauda.pz .20 cauda.px 0 abaD.sobe 0 estrela.abaD 1 estrela.x -.12 estrela.z -.30")
G.k(2.12, "estrela.abaD 0 corpo.z -.04 corpo.estica -.05")
G.k(2.27, "estrela.x .10 estrela.z .28 estrela.gira 366 estrela.sq .08 corpo.z .06 corpo.estica .06 corpo.gira -1", "vai")
G.k(2.27, "cauda.pega 1 corpo.y 0 corpo.tomba 0 boca.abre 0 boca.desdem 0")
G.k(2.36, "cauda.pega 0")
# encolhem juntos e encaram, ofendidos
G.k(2.36, "corpo.z -.08 corpo.estica -.12 corpo.y -.1 boca.sorri -.6 estrela.x .08 estrela.z .16 estrela.sq -.18 estrela.pop 0 estrela.gira 362 estrela.y 0", "vai")
G.k(2.38, "cauda.raiz 0 cauda.meio -10 cauda.ponta 24")
G.k(2.47, "corpo.z .10 corpo.y .95 corpo.estica .08 corpo.tomba 12 corpo.gira -6 corpo.vira -4 boca.sorri -1.1 boca.desdem 1 boca.abre -.03", "sai")
G.k(2.49, "estrela.x .30 estrela.z .14 estrela.y .7 estrela.pop .22 estrela.bracos 14 estrela.sq .06 estrela.gira 350", "sai")
G.k(2.52, "cauda.raiz 4 cauda.meio -14 cauda.ponta 46", "sai")
G.k(2.36, "copa.z 0")
G.k(2.47, "copa.z .10", "sai")
G.k(2.80, "copa.z .10")
G.k(2.95, "copa.z 0", "vai")
G.k(2.50, "copa.bojo 0")
G.k(2.62, "copa.bojo .20")
G.k(2.80, "copa.bojo 0")
G.k(2.60, "corpo.estica .02 corpo.z .08 estrela.sq 0 corpo.treme 0")
G.k(2.79, "corpo.z .09 corpo.y .92 corpo.estica .03 corpo.tomba 11 corpo.gira -6 boca.sorri -1.1 boca.desdem 1 boca.abre -.03 cauda.ponta 42 estrela.x .30 estrela.z .16 estrela.y .68 estrela.pop .20 estrela.gira 352")
G.k(3.0, "corpo.z 0 corpo.y 0 corpo.estica 0 corpo.tomba 0 corpo.gira 0 corpo.vira 0 boca.sorri 0 boca.desdem 0 boca.abre 0 copa.inclina 0 cauda.raiz 0 cauda.meio 0 cauda.ponta 0", "vai")
G.k(2.95, "estrela.x .04 estrela.z .03 estrela.y .05 estrela.pop 0 estrela.bracos 0 estrela.gira 363", "vai")
G.k(3.0, "estrela.x 0 estrela.z 0 estrela.y 0 estrela.gira 360")
# para o Motion Lens: a queda, o quique e as duas cutucadas
G.declara = {"contatos": [.66, .85, 1.18, 1.71]}
