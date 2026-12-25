"""Lancar 2, a pirueta: torce para armar, gira o corpo inteiro, tira a carta de tras das costas e a estala no fim da volta."""
G = Gesto(dur=1.15, solta=.467).carta("D", .33, alvo=0, volta=720)

# arma: torce para o lado contrario e encolhe
G.k(.13, "corpo.vira 38 corpo.z -.13 corpo.x -.06 corpo.sz .86 corpo.sx 1.05 corpo.gira 4 aureola.tomba -13 asa.sobe -16 asa.fora -.06 traco.abre -8", "vai")
# gira na ponta do pe; as asas abrem com a forca da volta
G.k(.24, "corpo.z .10 corpo.sz 1.13 corpo.sx .95 corpo.gira -4", "vai")
G.k(.47, "corpo.vira -372", "vai")
G.k(.28, "asa.sobe 14 asa.fora .06 aureola.tomba 8 traco.abre 22", "vai")
G.k(.40, "asaD.sobe 30 asaD.fora -.12 asaE.sobe -4 corpo.x .04 corpo.z .14")
# estala a carta para fora e para a frente
G.k(.50, "asaD.sobe -34 asaD.fora -.30 asaD.y .7 asaD.p1b -14 asaE.sobe 24", "entra")
G.k(.56, "corpo.vira -408 corpo.gira -9 corpo.x -.06 corpo.z -.12 corpo.sz .92 corpo.sx 1.03", "sai")
G.k(.60, "asaD.sobe -52 asaD.p1b -4 asaE.sobe 34 traco.abre -14", "sai")
# sobra de giro: passa do ponto, balanca e acha o equilibrio
G.k(.76, "corpo.vira -346 corpo.gira 7 corpo.x .07 corpo.z .04 corpo.sz 1.03 corpo.sx .99", "vai")
G.k(.76, "aureola.tomba 24 cabeca.gira 8 asaD.sobe 26 asaD.fora .04 asaD.y .1 asaD.p1b 0 asaE.sobe -22", "vai")
G.k(.92, "corpo.vira -364 corpo.gira -4 corpo.x -.03 corpo.z 0 corpo.sz 1 corpo.sx 1 traco.abre 6", "vai")
G.k(.94, "aureola.tomba -5 aureola.sorriso .4 cabeca.gira -6 asaD.sobe -10 asaE.sobe 12", "vai")
G.k(1.05, "corpo.vira -360 corpo.gira 1", "vai")
G.k(1.05 + 1 / 60, "corpo.vira 0", "salto")
G.k(1.15, "corpo.gira 0 corpo.x 0 corpo.z 0 aureola.tomba 0 aureola.sorriso 0 cabeca.gira 0 asa.sobe 0 asa.fora 0 asaD.y 0 traco.abre 0")
