"""Uma pata com boca: gulosa e impaciente. Os dedos falam por ela: tamborilam, arrepiam, dao tapa."""
G = Gesto(9.0)
TUDO = "corpo.x 0 corpo.z 0 corpo.y 0 corpo.gira 0 corpo.vira 0 corpo.tomba 0 corpo.sx 1 corpo.sz 1 dedos.gira 0 dedos.x 0 dedos.z 0 dedos.s 1 boca.x 0 boca.z 0 boca.sx 1 boca.sz 1 boca.abre 0 boca.fecha 0 boca.bico 0 boca.torta 0 boca.triste 0 "
G.k(0, TUDO)
# respira e tamborila os quatro dedos
G.k(.40, "corpo.z .04"); G.k(1.10, "corpo.z 0")
for i in range(4):
    d, t = "dedo%d" % (i + 1), .40 + .09 * i
    G.k(t, d + ".z 0 " + d + ".sz 1"); G.k(t + .08, d + ".z .11 " + d + ".sz 1.10", "vai"); G.k(t + .17, d + ".z -.05 " + d + ".sz .90", "vai"); G.k(t + .27, d + ".z 0 " + d + ".sz 1")
G.h(1.16)
# desconfia: entorta a boca e bate um dedo, esperando
G.k(1.40, "corpo.gira 8 corpo.vira 14 boca.torta 1 boca.x .03 dedo1.gira 12 dedo2.gira 5", "sai"); G.h(1.60)
for i in range(3):
    t = 1.60 + .28 * i
    G.k(t, "dedo4.gira 0 dedo4.sz 1"); G.k(t + .10, "dedo4.gira -20 dedo4.sz 1.04", "vai"); G.k(t + .18, "dedo4.gira 8 dedo4.sz .92", "entra"); G.k(t + .27, "dedo4.gira 0 dedo4.sz 1")
G.h(2.60)
# brava: fecha o punho e mostra as garras
G.k(2.84, "corpo.gira 0 corpo.vira 0 boca.torta 0 boca.x 0 boca.fecha 1 dedos.gira -12 dedos.z -.10 dedos.s .86 corpo.z .06 corpo.sz .95", "vai")
G.k(2.98, "boca.fecha 0 boca.triste 1 boca.sx 1.12 dedos.gira 15 dedos.z .07 dedos.sx 1.04 dedos.sz 1.34 corpo.z -.08 corpo.sz 1 corpo.tomba 10", "entra")
G.h(3.14); G.treme(3.14, 3.74, "corpo.x", .013); G.h(3.80)
# patada: arma no alto e rasga em diagonal
G.k(4.08, "corpo.x .52 corpo.z .30 corpo.gira 30 corpo.y -.9 corpo.tomba -6", "vai"); G.k(4.14, "corpo.x .54 corpo.z .31 corpo.gira 31")
G.k(4.27, "corpo.x -.12 corpo.z -.30 corpo.gira -30 corpo.y 1.5 corpo.tomba 14", "entra"); G.k(4.18, "dedos.gira 15 dedos.sz 1.34"); G.k(4.30, "dedos.gira -6 dedos.sz 1.18", "vai")
G.k(4.42, "corpo.x -.16 corpo.z -.34 corpo.gira -33 corpo.y 1.3")
G.k(4.82, "corpo.x 0 corpo.z 0 corpo.gira 0 corpo.y 0 corpo.tomba 0 dedos.gira 0 dedos.z 0 dedos.s 1 boca.triste 0 boca.sx 1", "vai"); G.h(5.02)
# susto: os dedos arrepiam
G.k(5.12, "corpo.sz .94 corpo.sx 1.03 dedos.gira -6 boca.fecha .6", "vai")
G.k(5.25, "corpo.sz 1.05 corpo.sx .97 corpo.z .10 corpo.y -.7 boca.fecha 0 boca.bico 1 dedos.gira 17 dedos.z .17 dedos.sx .90 dedos.sz 1.20", "sai")
G.h(5.38); G.treme(5.38, 5.92, "dedos.x", .020); G.treme(5.38, 5.92, "corpo.x", .008); G.h(5.96)
G.k(6.26, "corpo.sz 1 corpo.sx 1 corpo.z 0 corpo.y 0 boca.bico 0 dedos.gira 0 dedos.z 0 dedos.s 1", "vai"); G.h(6.42)
# ri: escancara a boca e os dedos fazem onda
G.k(6.62, "boca.abre 1 corpo.z .10 corpo.gira -5 dedos.gira 6", "sai")
for i in range(6):
    f = 1 - i * .10
    G.k(6.72 + .20 * i, "corpo.z %.3f boca.abre %.3f corpo.sz .97" % (-.02 * f, 1 - .30 * f), "vai")
    G.k(6.82 + .20 * i, "corpo.z %.3f boca.abre 1 corpo.sz 1.02 corpo.gira %.2f" % (.10 * f, (5 if i % 2 == 0 else -5) * f), "vai")
for i in range(4):
    d = "dedo%d" % (i + 1)
    G.k(6.60 + .05 * i, d + ".z 0")
    for j in range(3):
        G.k(6.70 + .05 * i + .40 * j, d + ".z .10", "vai"); G.k(6.90 + .05 * i + .40 * j, d + ".z -.03", "vai")
G.h(7.94); G.k(8.26, TUDO, "vai"); G.k(8.40, TUDO)
