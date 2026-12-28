"""Parado, em laco de 6 s: respira; a estrela cutuca o tentaculo e foge por tras do chapeu; ele procura, ela acena do outro lado;
a boca tenta morde-la, ela pula por cima, e o tentaculo a fisga no ar e a poe de volta no lugar."""
G = Gesto(dur=6.0, laco=True, ondas=5)

# respira: o corpo sobe e a boca solta o ar um pouco depois
G.k(0, "corpo.z 0 corpo.x 0 corpo.gira 0 corpo.estica 0 boca.abre 0 boca.sorri .12 cauda.raiz 0 cauda.meio 0 cauda.ponta 0 estrela.z 0 estrela.x 0 estrela.gira 0")
G.k(.55, "corpo.z .07 corpo.estica .045")
G.k(.62, "cauda.meio -7 cauda.ponta 8 copa.inclina 1.5")
G.k(.75, "estrela.z .08 estrela.gira 8 boca.abre .05")
G.k(1.15, "corpo.z -.02 corpo.estica -.035")
G.k(1.25, "cauda.meio 3 cauda.ponta -3 copa.inclina 0 boca.abre 0")
# a estrela toma impulso e cutuca a ponta
G.k(1.18, "estrela.x .16 estrela.z -.10 estrela.gira 20 estrela.sq -.16 estrela.bracos -8")
G.k(1.32, "estrela.x .05 estrela.z .22 estrela.gira -14 estrela.sq .20 estrela.bracos 12", "entra")
G.k(1.50, "estrela.x .30 estrela.z .06 estrela.gira 12 estrela.sq 0 estrela.bracos 0", "sai")
# a ponta encolhe, contrariada
G.k(1.32, "cauda.raiz 0 cauda.meio 2 cauda.ponta -2 boca.sorri .12 corpo.gira 0 cauda.estira 0")
G.k(1.46, "cauda.raiz -4 cauda.meio -34 cauda.ponta 52 boca.sorri -.4 corpo.gira -3 corpo.estica .04 corpo.z .03", "sai")
# ela escapa por tras
G.k(1.74, "estrela.x .34 estrela.z .40 estrela.y -.10 estrela.gira 6")
G.k(2.02, "estrela.x -.30 estrela.z .06 estrela.y -.70 estrela.gira -70", "vai")
G.k(2.45, "estrela.x -1.85 estrela.z -.12 estrela.y -.50 estrela.gira -168")
# ele estica o pescoco e procura: direita, alto, esquerda
G.k(1.80, "cauda.raiz 8 cauda.meio -62 cauda.ponta 44 cauda.estira .13 cauda.onda .5 corpo.gira 5 corpo.x .06 corpo.vira 8 corpo.estica .07 copa.inclina 5", "vai")
G.k(2.10, "cauda.raiz 13 cauda.meio -54 cauda.ponta 62 corpo.gira 6")
G.k(2.44, "cauda.raiz -12 cauda.meio -70 cauda.ponta 20 cauda.estira .16 corpo.gira 0 corpo.x 0 corpo.vira -4 copa.inclina -3", "vai")
# ela aparece do outro lado e acena
G.k(2.62, "estrela.x -2.36 estrela.z -.06 estrela.y -.12 estrela.gira -190 estrela.pop .08", "sai")
G.k(2.76, "estrela.z .10 estrela.gira -164")
G.k(2.90, "estrela.z -.04 estrela.gira -204")
G.k(3.04, "estrela.z .10 estrela.gira -164 estrela.pop .08")
# ele percebe: vira devagar, com o sorriso crescendo
G.k(2.92, "corpo.gira -8 corpo.x -.06 corpo.vira -12 cauda.raiz -16 cauda.meio -72 cauda.ponta -14 boca.sorri .45 boca.abre .10 corpo.z .02 corpo.y 0")
G.k(3.06, "corpo.gira -7 boca.abre .12 boca.sorri .55 cauda.estira .12")
# bocada: recua, escancara e fecha onde ela estava
G.k(3.26, "corpo.x .16 corpo.gira 9 corpo.z .07 corpo.estica .08 corpo.vira -4 corpo.y -.15 boca.abre .80 boca.sorri .35 cauda.raiz -4 cauda.meio -60 cauda.ponta 50", "vai")
G.k(3.43, "boca.abre -.10", "entra")
G.k(3.46, "corpo.x -.40 corpo.gira -14 corpo.z -.08 corpo.y .35 corpo.vira -14 boca.sorri .2", "vai")
G.k(3.50, "cauda.raiz -12 cauda.meio -38 cauda.ponta 32", "vai")
G.k(3.40, "corpo.estica .06")
G.k(3.48, "corpo.estica -.15", "sai")
G.k(3.62, "corpo.estica .04 corpo.x -.34 corpo.z -.02 corpo.gira -11")
# mastiga o vazio duas vezes e estranha
G.k(3.43 + 5 / 60, "boca.abre -.08")
G.k(3.61, "boca.abre .30 boca.torta 5", "vai")
G.k(3.70, "boca.abre -.08 boca.torta 0")
G.k(3.82, "boca.abre .22 boca.torta -5")
G.k(3.92, "boca.abre -.04 boca.torta 0 boca.sorri -.45")
G.k(3.94, "corpo.x -.22 corpo.gira -5 corpo.y .1 corpo.z 0 corpo.estica 0 corpo.vira -5")
# ela pulou por cima e ri la do alto
G.k(3.20, "estrela.z -.10 estrela.gira -186 estrela.sq -.24 estrela.pop 0 estrela.y 0")
G.k(3.42, "estrela.x -2.30 estrela.z 1.10 estrela.gira -180 estrela.sq .22", "sai")
G.k(3.78, "estrela.x -1.30 estrela.z 1.92 estrela.gira -96 estrela.sq 0")
G.k(4.18, "estrela.x .10 estrela.z 1.66 estrela.gira -10 estrela.bracos 10", "vai")
G.k(4.34, "estrela.x .26 estrela.z 1.44 estrela.gira 12 estrela.bracos -6")
# o tentaculo se ergue por tras dela e a fisga
G.k(4.12, "cauda.raiz 2 cauda.meio -66 cauda.ponta 24 cauda.estira .20 corpo.x 0 corpo.gira 3 corpo.vira 0 corpo.estica .06 corpo.z .04 copa.inclina 3 boca.sorri -.2", "vai")
G.k(4.24, "cauda.pega 0 cauda.px -.17 cauda.pz .02")
G.k(4.42, "cauda.pega 1 boca.sorri .35 corpo.gira 6 corpo.estica .09", "vai")
# cabo de guerra: um puxao para cada lado, e ela se entrega
G.k(4.52, "estrela.x .44 estrela.z 1.62 estrela.gira 34 estrela.sq .14 corpo.x .06 corpo.z .07 corpo.gira 8", "vai")
G.k(4.72, "estrela.x .14 estrela.z .92 estrela.gira -18 estrela.sq -.08 corpo.x -.03 corpo.z -.05 corpo.gira -3 corpo.estica -.07", "vai")
G.k(4.90, "estrela.x .26 estrela.z 1.04 estrela.gira 16 estrela.sq .06 estrela.bracos 6 corpo.x .02 corpo.z .01 corpo.gira 3 corpo.estica .02")
G.k(5.20, "estrela.x .06 estrela.z .16 estrela.gira -8 estrela.sq 0 corpo.x 0 corpo.z -.03 corpo.gira 1 corpo.estica -.04", "vai")
G.k(5.08, "cauda.pega 1 boca.sorri .55")
G.k(5.34, "cauda.raiz 0 cauda.meio -10 cauda.ponta 10 cauda.estira .02")
G.k(5.44, "cauda.pega 0 cauda.onda 1 copa.inclina 0 estrela.z .07 estrela.gira 6 estrela.bracos 0")
# ajeita-se, satisfeito
G.k(5.52, "corpo.z .03 corpo.estica .03 corpo.gira 0 boca.sorri .5")
