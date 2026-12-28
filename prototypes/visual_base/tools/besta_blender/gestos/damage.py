"""Receber dano: a pancada joga o rosto para tras, a lingua voa e volta grudando no proprio olho; ela sacode a cabeca ate desgrudar e rosna."""
G = Gesto(dur=1.45, batida=.05)
G.k(.05, "corpo.sz .78 corpo.sx 1.14 corpo.z .02 olhos.fecha 1 boca.abre .3", "vai")
G.k(.19, "corpo.z .30 corpo.x .32 corpo.y -2.0 corpo.gira -26 corpo.vira 34 corpo.sz 1.07 corpo.sx .96", "sai")
G.k(.05, "lingua.ang 0 lingua.comp 1 lingua.s 1 boca.triste 0")
G.k(.17, "boca.abre .75 boca.triste .4", "sai")
G.k(.20, "lingua.ang -74 lingua.c1 -20 lingua.c2 -10 lingua.comp 2.1 lingua.s 0 lingua.garfo 12", "sai")
G.k(.28, "corpo.z .32 corpo.x .34 corpo.y -2.05 corpo.gira -28 corpo.vira 36")
# volta para a frente e a lingua estala no olho
G.k(.46, "corpo.z -.12 corpo.x -.05 corpo.y .2 corpo.gira 7 corpo.vira -10 corpo.sz .92 corpo.sx 1.05", "vai")
G.k(.40, "boca.abre .7 boca.triste .4 lingua.frente 0")
G.k(.30, "lingua.ang -80 lingua.c1 -24 lingua.c2 -14 lingua.comp 2.0")
G.alcanca(.46, -.60, .40, c1=-54, c2=-30, abre=.45, garfo=16, chega="entra")
G.k(.48, "boca.abre .45 boca.triste .5 lingua.frente 1", "vai")
G.k(.46, "olhos.fecha 1")
G.k(.55, "olhoD.fecha 0 olhoD.arregala .8 olhoE.fecha 1", "vai")
# sacode ate desgrudar
G.k(.58, "corpo.z .02 corpo.x 0 corpo.y 0 corpo.gira 0 corpo.vira 0 corpo.sz 1 corpo.sx 1", "vai")
G.k(.62, "olhoD.arregala .8")
G.k(.68, "olhoD.arregala 0 olhoD.fecha 1", "vai")
for i, (t, s) in enumerate(((.68, -1), (.76, 1), (.84, -1), (.92, 1), (.99, -1))):
    q = (.7, 1, 1, .8, .4)[i]
    G.k(t, "corpo.gira %.1f corpo.vira %.1f corpo.x %.3f" % (-13 * s * q, 26 * s * q, .10 * s * q), "vai")
G.alcanca(.76, -.62, .36, c1=-54, c2=-30, abre=.45, garfo=16, chega="")
G.k(.88, "lingua.ang 0 lingua.c1 0 lingua.c2 0 lingua.comp 1.6 lingua.garfo 8 lingua.s 0 boca.abre .3 boca.triste .2", "vai")
G.k(.84, "lingua.frente 1")
G.k(.90, "lingua.frente 0")
G.k(1.02, "lingua.comp .30 lingua.garfo 0 olhos.fecha 1 boca.abre 0 boca.triste 0 boca.largo .3", "vai")
# rosna
G.k(1.10, "corpo.gira 0 corpo.vira 0 corpo.x 0 corpo.z -.05 olhos.fecha 0 olhos.bravo 1 lingua.comp .30", "vai")
G.treme(1.10, 1.26, "boca.x", .018, .027)
G.k(1.26, "olhos.bravo 1 boca.largo .3 lingua.comp .30 corpo.z -.05")
G.k(1.45, VOLTA + "olhos.bravo 0 boca.largo 0 corpo.z 0", "vai")
