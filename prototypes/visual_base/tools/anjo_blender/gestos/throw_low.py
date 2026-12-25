"""Lancar 1, o mordomo: ergue a carta como uma bandeja, de nariz empinado, serve num arco largo e termina em reverencia."""
G = Gesto(dur=1.15, solta=.433).carta("E", .07, alvo=0)
COSTAS = "asaD.sobe -48 asaD.fora -.34 asaD.y -.7 asaD.fecha 40"

# abaixa um pouco para pegar a bandeja
G.k(.08, "corpo.z -.08 corpo.x .06 corpo.gira 5 corpo.sz .94 corpo.sx 1.03 asaE.sobe -20 asaE.z -.06", "vai")
# empina: corpo para tras, olho fechado, carta no alto; a outra asa vai para as costas
G.k(.23, "corpo.z .10 corpo.x .10 corpo.gira -11 corpo.sz 1.07 corpo.sx .96", "sai")
G.k(.25, "asaE.sobe 30 asaE.z .20 asaE.fora -.04 asaE.p1b -10 asaE.p2 10 asaE.p3 12", "sai")
G.k(.26, COSTAS + " cabeca.gira -7 cabeca.z .07 aureola.tomba -15 aureola.sorriso .30 traco.abre -8", "vai")
G.k(.32, "corpo.z .12 corpo.x .11 corpo.gira -12.5 asaE.sobe 33 asaE.z .22 asaE.y 0")
G.k(.38, "asaE.fora -.34 asaE.y .6")          # o cotovelo entra, para o arco caber na tela
# serve: o braco desce por fora e varre para a frente
G.k(.45, "asaE.sobe -112 asaE.z .06 asaE.fora -.44 asaE.y .9 asaE.p1b 6 asaE.p2 0 asaE.p3 0", "vai")
G.k(.46, "corpo.gira 9 corpo.x .05 corpo.z -.10 corpo.sz 1 corpo.sx 1", "vai")
# reverencia: o braco termina cruzado na frente da cintura
G.k(.57, "asaE.sobe -168 asaE.fora -.36 asaE.z -.20 asaE.p1b 12", "sai")
G.k(.60, "corpo.gira 13 corpo.x -.01 corpo.z -.24 corpo.tomba 14 cabeca.z -.04 cabeca.gira 2 aureola.tomba -17 aureola.sorriso .42 traco.abre 6", "sai")
G.k(.74, "corpo.gira 14 corpo.z -.26 asaE.sobe -172")
G.h(.78, "asaD cabeca aureola traco")
# levanta e abre as asas
G.k(.96, "corpo.gira -3 corpo.x .02 corpo.z .05 corpo.tomba 0", "vai")
G.k(.98, "asaE.sobe 9 asaE.fora .05 asaE.z .03 asaE.y 0 asaE.p1b 0 asaD.sobe 8 asaD.fora .04 asaD.y 0 asaD.fecha 0", "vai")
G.k(1.02, "cabeca.gira 0 cabeca.z .03 aureola.tomba 4 aureola.sorriso .1 traco.abre 0", "vai")
G.k(1.15, "corpo.z 0 corpo.x 0 corpo.gira 0 asaE.sobe 0 asaE.fora 0 asaE.z 0 asaD.sobe 0 asaD.fora 0 cabeca.z 0 aureola.tomba 0 aureola.sorriso 0")
