"""Lancar 3, o saque: arma a carta la em cima, estica inteiro, pula e corta para baixo; amortece com as asas e sorri de canto."""
G = Gesto(dur=1.2, solta=.50).carta("E", .08, alvo=0, volta=360)

# agacha e puxa a carta de baixo
G.k(.10, "corpo.z -.20 corpo.x .18 corpo.sz .80 corpo.sx 1.10 corpo.gira 5 aureola.tomba 12 asaE.sobe -8 asaE.z -.02 asaD.sobe -22 traco.sai -.03", "vai")
# estica: a asa vai la no alto e atras, a outra aponta o alvo, o olho segue a carta
G.k(.30, "corpo.z .42 corpo.x .15 corpo.sz 1.20 corpo.sx .92 corpo.gira -15", "vai")
G.k(.32, "asaE.sobe 34 asaE.z .30 asaE.fora .02 asaE.p1b 0 asaD.sobe -34 asaD.fora .08 asaD.y .4", "vai")
G.k(.31, "aureola.tomba 34 cabeca.gira -6 traco.sai .07", "vai")
# suspenso no ar
G.k(.41, "corpo.z .46 corpo.x .13 corpo.gira -17 corpo.sz 1.16 corpo.sx .94 asaE.sobe 40 asaE.z .34 aureola.tomba 30 asaE.y 0")
# corta
G.k(.45, "asaE.fora -.10")
G.k(.53, "asaE.sobe -88 asaE.z .10 asaE.fora -.42 asaE.y 1.1 asaE.p1b -6", "entra")
G.k(.50, "corpo.gira 13 corpo.x .13 corpo.z .16 corpo.sz 1.02 corpo.sx 1 aureola.tomba -12 cabeca.gira 6 traco.sai -.03", "entra")
G.k(.62, "asaE.sobe -136 asaE.fora -.40", "sai")
# cai e as duas asas amortecem
G.k(.60, "corpo.z -.30 corpo.gira 7 corpo.sz .78 corpo.sx 1.12 corpo.x .02", "vai")
G.k(.62, "asaD.sobe 32 asaD.fora .10 asaD.y .2 cabeca.gira 0", "vai")
G.k(.76, "corpo.z .06 corpo.sz 1.05 corpo.sx .98 corpo.gira -3 corpo.x .03", "vai")
G.k(.78, "asaE.sobe -14 asaE.fora .06 asaE.z 0 asaE.y 0 asaE.p1b 0 asaD.sobe -18 asaD.y 0 traco.sai .05", "vai")
# sorriso de canto, muito satisfeito
G.k(.82, "aureola.tomba -7 aureola.sorriso .60 cabeca.gira 11 cabeca.z .04", "vai")
G.k(.90, "corpo.z -.02 corpo.sz 1 corpo.sx 1 corpo.gira 0 corpo.x 0 asaE.sobe 6 asaD.sobe 6 traco.sai 0", "vai")
G.k(1.00, "cabeca.gira 12 aureola.sorriso .60 aureola.tomba -7 cabeca.z .04")
G.k(1.2, "cabeca.gira 0 cabeca.z 0 aureola.tomba 0 aureola.sorriso 0 asa.sobe 0 asa.fora 0 corpo.z 0", "vai")
