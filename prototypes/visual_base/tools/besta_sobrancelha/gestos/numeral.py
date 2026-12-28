"""Numeral, Furia Sanguinaria: suas cartas sobem e ela da tres bocadas, uma para cada 6: a da esquerda, a da direita e a ultima avancando; mastiga, engasga e cospe tudo no Cemiterio."""
G = Gesto(dur=4.60, batida=1.42, mesa=True, azul=(1, 2, 3))
for i in (1, 2, 3):
    G.carta(0, i, "mao%d" % i, gira=(8, 0, -8)[i - 1], s=.05)
    G.carta(.10, i, "mao%d" % i, gira=(8, 0, -8)[i - 1], s=.05)
    G.carta(.22, i, "mao%d" % i, "sai", gira=(8, 0, -8)[i - 1])
ESPERA = ((-1.55, -1.35, 1.0), (1.55, -1.25, 1.0), (0, -2.10, 2.4))
for i, (x, z, y) in enumerate(ESPERA, 1):
    c, t = "carta%d." % i, (.24, .56, .92)[i - 1]
    G.carta(t, i, "mao%d" % i, gira=(8, 0, -8)[i - 1])
    G.k(t + .40, "%sx %.2f %sz %.2f %sy %.2f %sgira %d %ss 1 %ssz 1" % (c, x, c, z, c, y, c, (14, -14, 0)[i - 1], c, c), "vai")
    b = (.76, 1.10, 1.50)[i - 1]                     # hora da bocada
    G.k(b - .02, "%sx %.2f %sz %.2f %sy %.2f %ss 1 %ssz 1" % (c, x, c, z + .04, c, y, c, c))
    G.k(b + .05, "%ss 0 %ssz 0 %sx %.2f %sz %.2f" % (c, c, c, x, c, z + .10), "entra")
G.k(.03, "corpo.x 0 corpo.y 0 corpo.z 0 corpo.gira 0 boca.abre 0")
G.k(.30, "corpo.y -.8 corpo.z .10 corpo.tomba -6 olhos.bravo 1 boca.fecha .6 sob.alta -.05 sob.tilt .07", "vai")
# bocada 1, a esquerda
G.k(.52, "corpo.x -.10 corpo.y -.8 corpo.z .10 corpo.gira 0 boca.fecha .6")
G.k(.58, "boca.fecha 0 boca.abre 0")
G.k(.70, "boca.abre .72", "sai")
G.k(.76, "corpo.x -1.30 corpo.y 1.0 corpo.z -.62 corpo.gira 14 corpo.tomba 4", "entra")
G.k(.75, "boca.abre .72")
G.k(.80, "boca.abre 0 boca.cheia .35", "entra")
# bocada 2, a direita
G.k(.86, "corpo.x -1.26 corpo.z -.60 corpo.gira 13 corpo.y 1.0")
G.k(.92, "boca.abre 0 boca.cheia .35")
G.k(1.03, "boca.abre .90 boca.cheia 0", "sai")
G.k(1.10, "corpo.x 1.30 corpo.z -.54 corpo.gira -15", "vai")
G.k(1.09, "boca.abre .90")
G.k(1.15, "boca.abre 0 boca.cheia .70", "entra")
G.k(1.20, "corpo.x 1.26 corpo.z -.52 corpo.gira -14 corpo.y 1.0 corpo.tomba 4")
# bocada 3, avancando
G.k(1.36, "corpo.x 0 corpo.y -1.2 corpo.z .22 corpo.gira 0 corpo.tomba -8", "vai")
G.k(1.30, "boca.abre 0 boca.cheia .70")
G.k(1.45, "boca.abre 1.18 boca.cheia 0 sob.alta .08", "sai")
G.k(1.51, "corpo.y 2.6 corpo.z -1.30 corpo.tomba 8 boca.abre 1.18", "entra")
G.k(1.56, "boca.abre 0 boca.cheia 1.1 sob.alta -.05", "entra")
G.k(1.64, "corpo.y 2.6 corpo.z -1.28 corpo.tomba 8 olhos.bravo 1 sob.tilt .07 olhos.feliz 0")
# mastiga com calma
G.k(1.92, "corpo.y .5 corpo.z 0 corpo.tomba 0 olhos.bravo 0 olhos.feliz 1 sob.tilt 0 sob.alta .05 boca.sz 1 boca.sx 1 boca.x 0", "vai")
for i in range(2):
    s = 1 if i else -1
    G.k(2.10 + .36 * i, "boca.sz .82 boca.sx 1.07 boca.x %.2f corpo.z -.04" % (.09 * s), "vai")
    G.k(2.28 + .36 * i, "boca.sz 1.08 boca.sx .98 boca.x 0 corpo.z .03", "vai")
# engasga
G.k(2.74, "boca.sz 1.08 boca.sx .98 boca.x 0 boca.cheia 1.1 olhos.feliz 1 olhos.arregala 0 corpo.z .03 sob.alta .05 corpo.y .5")
G.k(2.84, "olhos.feliz 0 olhos.arregala 1.15 sob.alta .24 corpo.z .16 corpo.sz 1.06 boca.sz 1 boca.sx 1", "sai")
G.k(3.10, "olhos.arregala 1.15 sob.alta .24 corpo.z .15 corpo.sz 1.06 boca.cheia 1.15 boca.abre 0 corpo.vira 0 corpo.gira 0 corpo.x 0 corpo.tomba 0")
G.k(3.18, "corpo.x -.12 corpo.vira -8 corpo.gira 5 corpo.tomba -8", "vai")
# cospe as tres no Cemiterio
G.k(3.28, "boca.cheia 0 boca.abre .9 olhos.arregala 0 olhos.fecha .85 corpo.x .20 corpo.vira 22 corpo.gira -13 corpo.tomba 12 corpo.z -.06 corpo.sz 1 sob.alta -.02", "sai")
for i in (1, 2, 3):
    c, t = "carta%d." % i, 3.20 + .06 * i
    G.k(t - .03, "%sx .25 %sz -.62 %sy .9 %sgira %d %ss 0 %ssz 0 %sfrente 0" % (c, c, c, c, 40 * i, c, c, c))
    G.k(t - .01, "%sfrente 1" % c, "salto")
    G.k(t + .04, "%ss .9 %ssz .9" % (c, c), "sai")
    G.carta(t + .30, i, "cemiterio", "vai", gira=360 + (12, -10, 3)[i - 1], dx=(-.10, .10, 0)[i - 1], dz=(.03, -.06, 0)[i - 1])
G.k(3.52, "boca.abre .85 olhos.fecha .85 corpo.x .20 corpo.vira 22 corpo.gira -13 corpo.tomba 12 corpo.z -.05 sob.alta 0")
G.k(3.76, "boca.abre 0 boca.largo 1 olhos.fecha 0 olhos.feliz 1 corpo.x 0 corpo.vira 0 corpo.gira 0 corpo.tomba -5 corpo.z .05 corpo.y 0 sob.alta .05", "vai")
G.k(4.20, "boca.largo 1 olhos.feliz 1 corpo.z .03 corpo.tomba -5 sob.alta .05")
G.k(4.60, VOLTA + "boca.largo 0 olhos.feliz 0 corpo.z 0 corpo.tomba 0", "vai")
