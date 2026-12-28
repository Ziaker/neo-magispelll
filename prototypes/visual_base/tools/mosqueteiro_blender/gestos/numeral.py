"""Numeral, Municao Infinita: o cano roda em circulo na frente do rosto e atira cada vez mais depressa; o chapeu levita com os trancos."""
import math
G = Gesto(dur=2.6)
G.k(.12, "corpo.z -.08 corpo.sz .95 olhos.fecha .5", "vai")
G.k(.34, "cano.x -.36 cano.z -.18 cano.gira 180 cano.mira 80 corpo.z 0 corpo.sz 1 olhos.fecha 0 olhos.arregala .6", "vai")
ts = [.44, .68, .89, 1.07, 1.23, 1.38, 1.53, 1.68]
G.k(.40, "cano.x -.36 cano.z -.18 cano.gira 180 cano.boca 1")
for i, t in enumerate(ts):
    a = math.radians(90 + i * 72)
    G.k(t, "cano.x %.3f cano.z %.3f cano.boca .95 corpo.gira %.1f" % (-.36 - .20 * math.cos(a), -.24 + .10 * math.sin(a), 3 * math.cos(a)))
    G.tiro(t)
    G.k(t + .045, "cano.boca %.2f" % (1.35 + .05 * i), "sai")
    G.k(t, "corpo.y %.2f" % (-.12 * i))
    G.k(t + .05, "corpo.y %.2f corpo.z %.3f" % (-.12 * i - .35, .04 + .02 * i), "sai")
    G.k(t + .06, "chapeu.z %.2f chapeu.gira %d" % (.10 + .055 * i, 7 if i % 2 else -7), "vai")
G.k(1.78, "cano.boca 1 corpo.y -.9 chapeu.z .52 chapeu.gira 0")
# acabou? o chapeu cai, ele olha para a boca do cano e comemora
G.k(1.80, "olhos.arregala .6 corpo.z .18 corpo.gira 0")
G.k(1.98, "corpo.y 0 corpo.z -.08 corpo.sz .92 corpo.sx 1.05", "vai")
G.k(1.96, "chapeu.z -.09 chapeu.gira 0", "entra")
G.k(2.08, "chapeu.z .03 corpo.z .04 corpo.sz 1.02 corpo.sx 1", "vai")
G.k(1.84, "cano.x -.36 cano.z -.20 cano.gira 180 cano.mira 80")
G.k(2.10, "cano.x .04 cano.z -.74 cano.gira 18 cano.mira 6", "vai")
G.k(1.98, "olhos.feliz 0")
G.k(2.10, "olhos.arregala 0 olhos.feliz 1", "vai")
G.k(2.28, "olhos.feliz 1 cano.gira 16 cano.x .04 cano.z -.72 cano.mira 6")
G.k(2.42, "olhos.feliz 0", "vai")
G.k(2.6, "cano.x 0 cano.z 0 cano.gira 152 cano.mira 63 corpo.z 0 corpo.sz 1 chapeu.z 0", "vai")
