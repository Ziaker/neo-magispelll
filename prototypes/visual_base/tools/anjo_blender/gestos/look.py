"""Pensando: queixo na ponta da asa e boca torta, os tracos tamborilam; o do meio tem uma ideia, a aureola se anima... e murcha."""
G = Gesto(dur=4.0, laco=True, mola_traco=.7)
QUEIXO = "asaD.fora -.40 asaD.z -.86 asaD.y .7 asaD.sobe 50 asaD.p1b 6 asaD.p2 -6 asaD.p3 -10"

G.k(0, QUEIXO + " asaE.sobe -26 asaE.fora -.06 asaE.z -.08 cabeca.gira 8 cabeca.x -.05 cabeca.z .05 aureola.tomba -9 aureola.sorriso -.38 corpo.z 0")
# respira
for t, z in ((.9, .05), (1.8, 0), (2.5, .03)):
    G.k(t, "corpo.z %.2f asaE.sobe %.0f" % (z, -26 + z * 120))
# hmm: a cabeca troca de lado devagar, coca o queixo
G.k(.55, "cabeca.gira 9 cabeca.x -.06 aureola.sorriso -.38 aureola.tomba -9")
G.k(.95, "cabeca.gira -9 cabeca.x .06 cabeca.z .07 aureola.sorriso -.30 aureola.tomba -6", "vai4")
G.k(1.55, "cabeca.gira -10 cabeca.x .07 cabeca.z .06 aureola.tomba -7")
G.k(1.95, "cabeca.gira 5 cabeca.x -.02 cabeca.z .05 aureola.sorriso -.42 aureola.tomba -10", "vai4")
for t in (.98, 1.18, 1.38):
    G.k(t, "asaD.sobe 50 asaD.p1b 6")
    G.k(t + .10, "asaD.sobe 46 asaD.p1b -10")
G.k(1.58, "asaD.sobe 50 asaD.p1b 6")
# os tracos tamborilam como dedos na mesa
for t in (.12, .52, 1.32, 1.72):
    for l, a in (("E", 0), ("M", .085), ("D", .19)):
        G.k(t + a, "traco%s.sai 0" % l)
        G.k(t + a + .07, "traco%s.sai .085" % l, "vai")
        G.k(t + a + .16, "traco%s.sai -.02" % l, "vai")
        G.k(t + a + .22, "traco%s.sai 0" % l)
# a ideia: o do meio encolhe, salta e a aureola arregala
G.k(2.25, "tracoM.z 0 tracoM.estica 1 tracoE.gira 0 tracoD.gira 0 tracoM.curva 0 cabeca.z .05 cabeca.gira 5 aureola.tomba -10 aureola.sorriso -.42")
G.k(2.36, "tracoM.z -.05 tracoM.estica .65 cabeca.z .02", "vai")
G.k(2.48, "tracoM.z .24 tracoM.estica 1.55", "sai")
G.k(2.52, "cabeca.z .20 cabeca.gira 0 cabeca.x 0 aureola.tomba 44 aureola.sorriso 0 corpo.z .10", "sai")
G.k(2.36, "tracoE.sai 0 tracoD.sai 0")
G.k(2.50, "tracoE.sai .20 tracoD.sai .20", "sai")
G.k(2.54, "tracoE.gira -16 tracoD.gira 16", "vai")
G.k(2.44, QUEIXO)
G.k(2.60, "asaD.fora -.05 asaD.z -.12 asaD.y .4 asaD.sobe 34 asaD.p1b 0 asaD.p2 0 asaD.p3 0 asaE.sobe 14 asaE.z 0", "vai")
G.k(2.86, "tracoM.z .22 tracoM.estica 1.35 cabeca.z .19 aureola.tomba 40 aureola.sorriso 0 tracoE.sai .17 tracoD.sai .17 corpo.z .09 asaD.sobe 38 asaE.sobe 17")
# ... nao era: o traco murcha, a boca despenca, as asas caem
G.k(3.06, "tracoM.z .04 tracoM.estica 1.05 tracoM.curva 24", "vai")
G.k(3.24, "tracoM.z -.02 tracoM.estica .92 tracoM.curva 74 tracoE.gira 10 tracoD.gira -10 tracoE.sai 0 tracoD.sai 0", "vai")
G.k(3.26, "cabeca.z -.04 cabeca.gira -5 aureola.tomba -12 aureola.sorriso -.55 corpo.z -.08", "vai")
G.k(3.32, "asaD.sobe -30 asaD.z -.12 asaD.fora 0 asaD.y .2 asaE.sobe -38 asaE.z -.12", "vai")
G.k(3.50, "tracoM.curva 66 cabeca.z -.05 corpo.z -.09 cabeca.gira -6")
# suspira e volta a pensar
G.k(3.78, "tracoM.z 0 tracoM.estica 1 tracoM.curva 0 tracoE.gira 0 tracoD.gira 0", "vai")
