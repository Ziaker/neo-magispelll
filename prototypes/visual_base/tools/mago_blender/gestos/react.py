"""Susto: a carta bate na mesa, ele encolhe e pula, a copa salta da aba e o tentaculo fica em pe, tremendo;
a estrela mergulha atras do chapeu, espia pelo outro lado e volta de fininho, como se nada fosse."""
G = Gesto(dur=1.1, ondas=1)

# a batida: encolhe em tres quadros
G.k(.05, "corpo.z -.12 corpo.estica -.25 boca.sorri -.4 boca.abre -.12", "sai")
G.k(.065, "cauda.meio 8 cauda.ponta 22 abas.sobe -6", "sai")
# o pulo: a aba vai junto, a copa vai mais longe, a cauda fica em pe por ultimo
G.k(.15, "corpo.z .26 corpo.estica .22 corpo.gira -4 corpo.x -.05 corpo.y -.3 corpo.tomba -8", "sai")
G.k(.17, "copa.z .34 boca.abre .46 boca.sorri -.15 abas.sobe 16", "sai")
G.k(.10, "cauda.dura 0")
G.k(.21, "cauda.raiz -20 cauda.meio -62 cauda.ponta -46 cauda.estira .16 cauda.dura 1 cauda.onda 0", "sai")
# pendurado no ar, tremendo
G.k(.16, "corpo.treme 0")
G.k(.20, "corpo.treme 1.1")
G.k(.33, "corpo.treme .7 corpo.z .23 corpo.estica .15 copa.z .27 corpo.gira -3")
G.k(.38, "corpo.treme 0 cauda.dura .8 boca.abre .42 abas.sobe 12")
G.k(.36, "cauda.raiz -18 cauda.meio -58 cauda.ponta -40 cauda.estira .14")
# cai: a copa encaixa de volta e achata
G.k(.46, "corpo.z -.07 copa.z 0 corpo.y 0 corpo.x 0 corpo.tomba 0 corpo.gira 2", "entra")
G.k(.47, "boca.abre -.06 boca.sorri -.5 abas.sobe 0", "entra")
G.k(.50, "corpo.z -.10 corpo.estica -.17", "sai")
G.k(.60, "corpo.z .03 corpo.estica .05 corpo.gira -1 cauda.dura 0 boca.abre .06")
# a ponta desaba por ultimo
G.k(.62, "cauda.raiz 2 cauda.meio 2 cauda.ponta 26 cauda.estira .02 cauda.onda .5", "vai")
# desconfia: olha para onde ela sumiu
G.k(.76, "corpo.z 0 corpo.estica 0 corpo.gira -4 copa.inclina -4 cauda.meio -24 cauda.ponta 8 boca.torta -4 boca.abre 0 boca.sorri -.45")
G.k(.92, "corpo.gira -1 copa.inclina -1 boca.torta 0 boca.sorri 0 cauda.meio -6")
# a estrela: achata, espirra para o alto e mergulha atras
G.k(.05, "estrela.z -.14 estrela.x .04 estrela.sq -.28 estrela.bracos -14 estrela.gira -5", "sai")
G.k(.14, "estrela.sq .26 estrela.pop .18 estrela.bracos 20", "sai")
G.k(.18, "estrela.z 1.30 estrela.x .16 estrela.gira 12", "sai")
G.k(.20, "estrela.y 0")
G.k(.26, "estrela.x -.10 estrela.z 1.22 estrela.y -.6 estrela.gira -20 estrela.sq 0 estrela.pop .05")
G.k(.36, "estrela.x -.98 estrela.z .10 estrela.y -.75 estrela.gira -60 estrela.bracos 0 estrela.pop 0")
# espia do outro lado: so meia estrela; sobe para ver melhor
G.k(.47, "estrela.x -1.60 estrela.z -.22 estrela.gira -80", "sai")
G.k(.55, "estrela.x -1.63 estrela.z -.19 estrela.gira -72")
G.k(.65, "estrela.x -1.80 estrela.z .18 estrela.gira -112 estrela.sq .14 estrela.bracos 6", "vai")
G.k(.75, "estrela.x -1.77 estrela.z .15 estrela.gira -104 estrela.sq .06")
# volta por tras, de fininho
G.k(.82, "estrela.x -1.36 estrela.z -.16 estrela.gira -78 estrela.sq -.12 estrela.y -.7 estrela.bracos 0", "vai")
G.k(.91, "estrela.x -.66 estrela.z -.22 estrela.y -.7 estrela.gira -36 estrela.sq .04")
G.k(1.01, "estrela.x .07 estrela.z .05 estrela.y -.1 estrela.gira 7 estrela.sq 0")
G.k(1.1, "estrela.x 0 estrela.z 0 estrela.y 0 estrela.gira 0 cauda.raiz 0 cauda.meio 0 cauda.ponta 0 cauda.estira 0 cauda.onda 1 corpo.gira 0 copa.inclina 0")
G.declara = {"contatos": [.47]}                         # a copa encaixa de volta na aba
