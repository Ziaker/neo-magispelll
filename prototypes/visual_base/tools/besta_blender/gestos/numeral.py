"""Numeral, Furia Sanguinaria: abre a bocarra, suga a sua mao e devora carta por carta em tres mordidas; mastiga, engole e lambe os dentes."""
G = Gesto(dur=2.9)
# abre a bocarra e puxa o ar
G.k(.10, "corpo.z -.08 olhos.bravo 1 lingua.comp .2 boca.fecha .5", "vai")
G.k(.14, "lingua.comp 0")
G.k(.36, "corpo.y 1.0 corpo.z .30 corpo.s 1.18 corpo.tomba 10 boca.fecha 0 boca.abre 1.15 olhos.z .18", "vai")
G.k(.30, "corpo.x 0 corpo.gira 0")
G.treme(.38, .62, "boca.x", .02, .03, cai=False)
# tres cartas da sua mao, tres mordidas
X = (-.95, .95, 0)
for i, t in enumerate((.66, .98, 1.28)):
    c = "carta%d" % (i + 1)
    G.k(max(.02, t - .36), "%s.s 0 %s.x %.2f %s.z -2.05 %s.y 4.2 %s.gira %.0f %s.tomba 0" % (c, c, X[i], c, c, c, -14 * np.sign(X[i]), c))
    G.k(t - .26, "%s.s .9" % c, "sai")
    G.k(t - .24, "%s.x %.2f %s.z -1.95 %s.y 4.0" % (c, X[i] * .98, c, c))
    G.k(t, "%s.x 0 %s.z -.34 %s.y 1.7 %s.gira %.0f" % (c, c, c, c, 70 * (np.sign(X[i]) or 1)), "entra")
    G.k(t - .03, "%s.s .62" % c)
    G.k(t + 1 / 60, "%s.s 0" % c, "entra")
    G.k(t - .02, "boca.abre 1.15 corpo.z .30 olhos.z .18")
    G.k(t + .035, "boca.abre 0 corpo.z .10 olhos.z .04 corpo.sz 1.08 corpo.sx 1.24", "entra")
    G.k(t + .035, "corpo.gira %d corpo.x %.2f" % ((9, -9, 0)[i], (-.08, .08, 0)[i]), "vai")
    if i < 2:
        G.k(t + .09, "boca.abre 0 corpo.sz 1.10 corpo.sx 1.22")
        G.k(t + .21, "boca.abre 1.15 corpo.z .30 olhos.z .18 corpo.sz 1.18 corpo.sx 1.18", "vai")
G.k(1.40, "boca.abre 0 boca.cheia 0 corpo.y 1.0 corpo.tomba 10")
# mastiga de boca cheia
G.k(1.50, "boca.cheia 1 corpo.y .3 corpo.tomba 0 corpo.s 1.08 olhos.bravo .3 corpo.z .04 olhos.z .06", "vai")
for i, t in enumerate((1.56, 1.72, 1.88)):
    s = 1 if i % 2 else -1
    G.k(t, "boca.x 0 boca.sz 1.2 boca.sx 1.08 boca.gira 0")
    G.k(t + .08, "boca.x %.2f boca.sz .88 boca.gira %d" % (.09 * s, 6 * s), "vai")
G.k(2.04, "boca.x 0 boca.sz 1.2 boca.sx 1.08 boca.gira 0 boca.cheia 1 olhos.bravo .3 olhos.fecha 0 corpo.z .04 corpo.s 1.08", "vai")
# engole
G.k(2.14, "corpo.z .16 corpo.s 1.08 olhos.fecha 1 boca.cheia .9", "vai")
G.k(2.24, "corpo.z -.12 corpo.y 0 corpo.s 1 boca.cheia 0 boca.sz 1 boca.sx 1 boca.fecha .6 olhos.z 0 olhos.bravo 0", "entra")
G.k(2.36, "corpo.z .02 olhos.fecha 1", "vai")
# lambe de presa a presa
G.k(2.26, "lingua.comp 0 lingua.s 0")
G.lambe(2.28, .50)
G.k(2.46, "olhos.fecha 0 olhos.feliz .95 boca.fecha 0 boca.largo .8", "vai")
G.k(2.72, "olhos.feliz .95 boca.largo .7")
G.k(2.9, VOLTA + "olhos.feliz 0 boca.largo 0 corpo.z 0 corpo.gira 0 corpo.x 0 corpo.tomba 0")
