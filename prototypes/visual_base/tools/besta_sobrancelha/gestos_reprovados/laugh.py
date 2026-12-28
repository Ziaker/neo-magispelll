"""Venceu: a gargalhada joga a sobrancelha para o alto como cama elastica, cada vez mais, ate a cambalhota; no fim, ela dança de deboche."""
G = Gesto(dur=3.60, mole=.7)
# segura o riso
G.k(.24, "corpo.z -.12 corpo.sz .93 corpo.sx 1.04 boca.fecha .9 olhos.bravo .5 sob.alta -.08", "vai")
G.k(.34, "corpo.z -.10")
G.k(.40, "boca.fecha .5 boca.abre 0")
G.k(.50, "corpo.z .12 corpo.sz 1.04 corpo.sx .98 boca.fecha 0 boca.abre 1 olhos.bravo 0 olhos.feliz 1 olhos.z .10 corpo.tomba -10", "sai")
# cada gargalhada a joga mais alto; na terceira ela da a cambalhota
sobe = (.34, .58, .74)
t = .50
G.k(.42, "sob.z 0 sob.gira 0 sob.y 0 sob.alta -.08")
for i, h in enumerate(sobe):
    d = (.40, .46, .84)[i]
    s = 1 if i % 2 else -1
    G.k(t + d * .46, "sob.z %.2f sob.tilt %.2f sob.alta 0" % (h, -.22 - .08 * i), "sai")
    G.k(t + d, "sob.z 0 sob.tilt .10", "entra")
    G.k(t + d * .45, "corpo.z -.02 boca.abre .62 corpo.gira %.1f" % (3 * s), "vai")
    G.k(t + d + .03, "corpo.z -.12 corpo.sz .93 corpo.sx 1.05 boca.abre .55 sob.grossa 1.2", "vai")
    if i < 2:
        G.k(t + d + .13, "corpo.z .12 corpo.sz 1.04 corpo.sx .98 boca.abre 1.05 corpo.gira %.1f sob.grossa 1" % (-6 * s), "sai")
    t += d + (.05 if i < 2 else 0)
G.k(1.50, "sob.gira 0")
G.k(2.16, "sob.gira -360", "lento")
fim = t
G.k(fim + .18, "corpo.z .02 corpo.sz 1 corpo.sx 1 boca.abre .25 corpo.gira 0 corpo.tomba 0 sob.grossa 1 sob.tilt 0 olhos.z .02", "vai")
# deboche: um lado, o outro, o um
G.k(fim + .14, "olhos.feliz 1 boca.largo 0")
G.k(fim + .34, "olhos.feliz 0 olhos.bravo .75 boca.abre 0 boca.largo 1 corpo.z 0", "vai")
p = fim + .36
G.k(p, "sob.alta 0")
for i in range(3):
    a, b = ("D", "E") if i % 2 == 0 else ("E", "D")
    G.k(p + .20 + .25 * i, "sob%s.alta .40 sob%s.alta -.10 corpo.gira %.1f" % (a, b, (-6 if a == "D" else 6)), "vai")
    G.k(p + .29 + .25 * i, "sob%s.alta .40 sob%s.alta -.10 corpo.gira %.1f" % (a, b, (-6 if a == "D" else 6)))
G.k(p + .80, "olhos.bravo .75 boca.largo 1")
G.k(3.60 - 1 / 60, "sob.gira -360")
G.k(3.60, "sob.gira 0", "salto")
G.k(3.60, VOLTA + "olhos.z 0 olhos.bravo 0 boca.largo 0 corpo.gira 0", "vai")
