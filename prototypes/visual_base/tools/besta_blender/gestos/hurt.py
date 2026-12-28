"""Perdeu: a lingua desaba e puxa o rosto para baixo; ela tenta engolir tres vezes, a lingua escorrega de volta, ate sugar tudo e fazer bico."""
G = Gesto(dur=3.2, mole=1.2)
G.k(.10, "olhos.arregala 1 corpo.z .10 corpo.sz 1.04 lingua.s .2", "sai")
G.k(.30, "olhos.arregala .9 corpo.z .08 corpo.sz 1.02")
G.k(.26, "boca.triste 0 olhos.triste 0")
G.k(.50, "olhos.arregala 0 olhos.triste 1 boca.triste 1", "vai")
# desaba
G.k(.42, "lingua.comp 1 lingua.s .2")
G.k(.66, "lingua.comp 1.6 lingua.s 0 lingua.garfo 6", "entra")
G.k(.60, "corpo.z .06 corpo.gira 0")
G.k(.74, "corpo.z -.24 corpo.sz 1.07 corpo.sx .96 boca.z -.10 corpo.gira 4 olhos.fecha .4", "sai")
G.k(.76, "lingua.comp 1.72", "")
G.k(.88, "corpo.z -.18 corpo.sz .97 corpo.sx 1.02 boca.z -.04 lingua.comp 1.5", "vai")
G.k(1.00, "corpo.z -.22 corpo.sz 1 corpo.sx 1 boca.z -.05 lingua.comp 1.6 olhos.fecha .3")
# tres puxoes: ela sobe, escorrega
for i, (t, sobe) in enumerate(((1.12, 1.1), (1.50, .9), (1.86, .65))):
    s = -1 if i % 2 else 1
    G.k(t, "corpo.z -.22 boca.bico 0 boca.triste 1 lingua.comp 1.6 olhos.fecha .3 corpo.gira %.1f" % (4 if i == 0 else 3 * s))
    G.k(t + .13, "corpo.z %.2f boca.bico .45 boca.triste .5 lingua.comp %.2f olhos.fecha .9 corpo.gira %.1f lingua.ang %.0f" % (-.06 + .03 * i, sobe, -5 * s, 10 * s), "vai")
    G.k(t + .19, "lingua.comp %.2f olhos.fecha .9" % (sobe - .03))
    G.k(t + .30, "corpo.z -.24 boca.bico 0 boca.triste 1 lingua.comp 1.66 olhos.fecha .3 lingua.ang 0", "entra")
# respira fundo e suga
G.k(2.24, "corpo.z -.26 corpo.sz .94 corpo.sx 1.04 lingua.comp 1.6 olhos.triste 1 corpo.gira 0 olhos.fecha .3 boca.bico 0 boca.triste 1", "vai")
G.k(2.30, "lingua.comp 1.6 lingua.garfo 6")
G.k(2.40, "corpo.z .08 corpo.sz 1.06 corpo.sx .97 boca.bico .36 boca.triste .66 olhos.fecha 1 boca.z .04", "sai")
G.k(2.46, "lingua.comp 0 lingua.garfo -20", "entra")
G.k(2.52, "corpo.z .06 boca.bico .34 boca.triste .68 olhos.fecha 1 olhos.triste .6")
# faz bico: o labio treme
G.k(2.66, "corpo.z -.06 corpo.sz 1 corpo.sx 1 boca.bico 0 boca.triste .9 boca.z 0 olhos.fecha .15 olhos.triste 1", "vai")
G.treme(2.68, 2.88, "boca.z", .022, .033)
G.k(2.90, "corpo.z -.06 boca.triste .9 olhos.triste 1 olhos.fecha .15 lingua.comp 0")
G.k(3.12, "boca.triste 0 olhos.triste 0 olhos.fecha 0", "vai")
G.k(3.2, VOLTA + "corpo.z 0")
