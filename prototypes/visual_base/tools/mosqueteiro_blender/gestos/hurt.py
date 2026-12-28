"""Perdeu: o cano murcha, os olhos caem e o chapeu desce sobre o rosto; solucos; o cano tenta se erguer e murcha de novo."""
G = Gesto(dur=3.2)
G.k(.10, "olhos.arregala 1.1 corpo.z .10 chapeu.z .12 corpo.sz 1.04", "sai")
G.k(.26, "olhos.arregala 1 corpo.z .08 chapeu.z .10")
# ergue o mosquete de lado e ele murcha
G.k(.10, "cano.gira 152 cano.mira 63 cano.curva 0")
G.k(.40, "cano.x -.12 cano.z -.24 cano.gira 88 cano.mira 0", "vai")
G.k(.46, "cano.curva 0")
G.k(.80, "cano.curva 122 cano.gira 80", "vai")
G.k(.96, "cano.curva 104", "vai")
G.k(1.10, "cano.curva 112")
G.k(.50, "olhos.arregala .9 olhos.triste 0 olhos.fecha 0")
G.k(.80, "olhos.arregala 0 olhos.triste 1 olhos.fecha .15", "vai")
G.k(.50, "corpo.z .06 corpo.sz 1.03 corpo.gira 0 chapeu.z .08 chapeu.gira 0")
G.k(.98, "corpo.z -.14 corpo.sz .96 corpo.gira 4", "vai")
G.k(1.12, "chapeu.z -.14 chapeu.gira 5 chapeu.curva -24", "vai")
# o chapeu desce de vez
G.k(1.30, "chapeu.z -.14")
G.k(1.52, "chapeu.z -.32 chapeu.gira 0", "vai")
G.k(1.46, "olhos.fecha .15 olhos.triste 1")
G.k(1.54, "olhos.fecha 1 olhos.triste .3", "vai")
# solucos
for i, t in enumerate((1.62, 1.84, 2.06)):
    q = 1 - .18 * i
    G.k(t, "corpo.z -.14 corpo.sz .96 chapeu.z -.32 cano.curva 112")
    G.k(t + .06, "corpo.z %.3f corpo.sz %.3f chapeu.z %.2f cano.curva %.0f corpo.gira %.1f" % (-.14 + .12 * q, .96 + .06 * q, -.32 + .05 * q, 112 - 22 * q, (4, -3, 3)[i]), "sai")
G.k(2.26, "corpo.z -.14 corpo.sz .97 corpo.gira 0 chapeu.z -.32 cano.curva 112")
# espia, e o cano tenta se erguer
G.k(2.36, "chapeu.z -.32 chapeu.curva -24 chapeu.gira 0 olhos.fecha 1 olhos.triste .3")
G.k(2.52, "chapeu.z -.04 chapeu.gira -5 chapeu.curva 0 olhos.fecha 0 olhos.triste .8 corpo.z -.06", "vai")
G.k(2.30, "cano.curva 112 cano.gira 80")
G.k(2.60, "cano.curva 22 cano.gira 88", "vai")
G.k(2.70, "cano.curva 24")
G.k(2.84, "cano.curva 74", "entra")
G.k(2.72, "olhos.x 0 olhos.triste .8 chapeu.z -.04 chapeu.gira -5")
G.k(2.84, "olhos.x -.06 olhos.fecha .6 olhos.triste 0", "vai")
# se sacode e volta
G.k(2.90, "cano.curva 74 cano.gira 88 cano.mira 0 cano.x -.12 cano.z -.24 corpo.z -.06 corpo.sz .97")
G.k(3.06, "olhos.fecha 0 olhos.x 0 corpo.z .03 corpo.sz 1.01 chapeu.z .03 chapeu.gira 1", "vai")
G.k(3.20, "cano.curva 0 cano.gira 152 cano.mira 63 cano.x 0 cano.z 0 corpo.z 0 corpo.sz 1 chapeu.z 0 chapeu.gira 0", "vai")
