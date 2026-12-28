"""Venceu: gargalhada de bocarra com a lingua batendo solta; no fim, uma lambida enorme do queixo ate por cima do olho e o sorriso de quem jantou."""
G = Gesto(dur=3.0, mole=1.25)
# segura o riso
G.k(.14, "corpo.z -.06 olhos.bravo .6 boca.fecha .8 lingua.comp .3", "vai")
G.k(.18, "lingua.comp .2")
for i, t in enumerate((.20, .33)):
    G.k(t, "corpo.z -.06 corpo.sz 1")
    G.k(t + .05, "corpo.z %.2f corpo.sz 1.05" % (.04 + .04 * i), "sai")
G.k(.50, "corpo.z -.16 corpo.sz .86 corpo.sx 1.08 boca.fecha .9 olhos.bravo .8 lingua.comp .2 corpo.tomba 0", "vai")
# estoura
G.k(.53, "boca.abre 0")
G.k(.565, "boca.fecha 0", "lin")
G.k(.64, "corpo.z .24 corpo.sz 1.08 corpo.sx .97 corpo.tomba -20 corpo.gira 6 boca.abre 1.1 olhos.bravo 0 olhos.feliz 1 olhos.z .17", "sai")
G.k(.68, "lingua.comp 1.6 lingua.s 0 lingua.ang -16 lingua.garfo 6", "sai")
for j, (baixo, alto, lado) in enumerate([(.80, .92, -1), (1.05, 1.17, 1), (1.29, 1.40, -1), (1.51, 1.61, 1)]):
    q = 1 - j * .19
    G.k(baixo, "corpo.z %.2f corpo.sz %.2f corpo.sx %.2f corpo.tomba %.0f boca.abre .42 olhos.z .05 lingua.comp 1.15" % (-.10 * q, 1 - .11 * q, 1 + .06 * q, 6 * q), "vai")
    G.k(alto, "corpo.z %.2f corpo.sz %.2f corpo.sx %.2f corpo.tomba %.0f corpo.gira %.0f boca.abre %.2f olhos.z .16 lingua.comp %.2f" % (.20 * q, 1 + .06 * q, 1 - .03 * q, -18 * q, 9 * lado * q, .7 + .35 * q, 1.7 - .1 * j), "vai")
    G.k((baixo + alto) / 2, "corpo.x %.2f" % (.12 * lado * q))
    G.k(alto + .04, "lingua.ang %.0f lingua.c2 %.0f" % (-26 * lado * q, -40 * lado * q), "vai")
# respira
G.k(1.76, "corpo.z -.04 corpo.sz .97 corpo.sx 1.02 corpo.tomba 0 corpo.gira 0 corpo.x 0 boca.abre .5 lingua.comp .8 lingua.ang 0 lingua.c2 0 lingua.garfo 0 olhos.z .06", "vai")
G.k(1.84, "olhos.feliz 1 olhos.bravo 0 lingua.frente 0")
# a lambida: do canto de baixo ate por cima do olho direito
G.k(1.98, "olhos.feliz 0 boca.abre .42 corpo.gira 7 corpo.x -.08 corpo.sz 1 corpo.sx 1", "vai")
G.alcanca(2.00, -.55, -1.02, c1=-20, c2=-20, abre=.42, garfo=-10, mais="lingua.larga 1.3 lingua.frente 1")
G.alcanca(2.16, .42, -1.12, c1=20, c2=26, abre=.42, garfo=-10, chega="", mais="lingua.larga 1.5")
G.alcanca(2.32, 1.08, -.28, c1=40, c2=40, abre=.42, garfo=-10, chega="", mais="lingua.larga 1.6")
G.k(2.28, "corpo.gira 7 olhoD.fecha 0")
G.k(2.38, "olhoD.fecha 1", "vai")
G.alcanca(2.48, .74, .70, c1=60, c2=52, abre=.42, garfo=-10, chega="", mais="lingua.larga 1.4")
G.k(2.50, "corpo.gira -9 corpo.x .08 corpo.z .06 boca.abre .42", "vai")
G.k(2.62, "lingua.comp .35 lingua.larga 1 lingua.c1 40 lingua.c2 30 lingua.frente 1", "entra")
G.k(2.64, "lingua.frente 0 boca.abre 0", "vai")
G.k(2.60, "olhoD.fecha 1 boca.largo 0 olhos.bravo 0")
G.k(2.72, "boca.largo 1 olhoD.fecha 0 olhos.bravo .9 corpo.gira 0 corpo.x 0 corpo.z -.03 olhos.z 0", "vai")
G.k(2.70, "lingua.comp .30 lingua.ang 0 lingua.c1 0 lingua.c2 0 lingua.garfo 0")
G.k(2.82, "boca.largo .9 olhos.bravo .9")
G.k(3.0, VOLTA + "boca.largo 0 olhos.bravo 0 corpo.z 0")
