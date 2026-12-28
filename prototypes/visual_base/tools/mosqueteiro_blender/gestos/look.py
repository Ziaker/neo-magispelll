"""Pensando: coca a aba com o cano, de olho apertado; tem uma ideia, o chapeu salta... e nao era nada."""
G = Gesto(dur=4.0, laco=True)
COCA = "cano.x .56 cano.z -.62 cano.gira 12 cano.mira 10"
G.k(0, COCA + " chapeu.gira 5 chapeu.z 0 olhos.x -.09 olhos.z .04 olhoD.fecha .55 corpo.z 0 corpo.gira -2")
for t, z in ((1.0, .05), (2.0, 0)):
    G.k(t, "corpo.z %.2f" % z)
# coca: tres vezes, e o chapeu vai junto
for t in (.30, .52, .74, 1.40, 1.60):
    G.k(t, "cano.gira 12 chapeu.gira 5")
    G.k(t + .10, "cano.gira 19 chapeu.gira 8")
    G.k(t + .20, "cano.gira 12 chapeu.gira 5")
G.k(1.00, "olhos.x -.09")
G.k(1.20, "olhos.x .09", "vai")
G.k(1.98, "olhos.x .09 olhos.z .04 olhoD.fecha .55 olhoE.fecha 0")
# a ideia
G.k(2.05, "chapeu.z 0 chapeu.gira 5 corpo.sz 1 corpo.sx 1 olhos.arregala 0 " + COCA)
G.k(2.14, "chapeu.z -.05 corpo.sz .92 corpo.sx 1.04", "vai")
G.k(2.27, "chapeu.z .24 chapeu.gira -6 corpo.sz 1.05 corpo.sx .98 corpo.z .10 corpo.gira 0", "sai")
G.k(2.20, "olhos.x 0 olhoD.fecha 0 olhos.arregala .9 olhos.z .05", "sai")
G.k(2.32, "cano.x .44 cano.z -.34 cano.gira -14 cano.mira 0", "sai")
G.k(2.70, "chapeu.z .20 chapeu.gira -5 corpo.sz 1 corpo.sx 1 olhos.arregala .8 cano.gira -12 corpo.z .09")
# nao era
G.k(2.95, "chapeu.z -.08 chapeu.gira 3 corpo.z -.08 olhos.arregala 0 olhos.fecha .75 olhos.z -.02", "vai")
G.k(3.02, "cano.x .46 cano.z -.72 cano.gira 20 cano.mira 6 cano.curva 0", "vai")
G.k(3.12, "olhos.x 0")
G.k(3.24, "olhos.x -.06 corpo.gira 2", "vai")
G.k(3.38, "olhos.x .06 corpo.gira -2", "vai")
G.k(3.45, "olhos.fecha .75")
G.k(3.70, "olhos.x -.05 olhoE.fecha 0", "vai")
