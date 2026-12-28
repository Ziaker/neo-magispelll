"""Um olho dentro de uma boca: as arcadas sao as palpebras. Pisca mordendo, espia pela fresta, engole o que ve."""
G = Gesto(9.0)
TUDO = "corpo.x 0 corpo.z 0 corpo.y 0 corpo.gira 0 corpo.vira 0 corpo.tomba 0 corpo.sx 1 corpo.sz 1 cima.fecha 0 baixo.fecha 0 bocas.abre 0 cima.bravo 0 baixo.bravo 0 bocas.ri 0 olho.x 0 olho.z 0 olho.sx 1 olho.sz 1 olho.bravo 0 olho.feliz 0 pupila.x 0 pupila.z 0 pupila.s 1 pupila.abre 0 pupila.ponto 0 pupila.bravo 0 "
G.k(0, TUDO)
# respira e pisca (com os dentes)
G.k(.48, "bocas.abre .35 corpo.z .04 pupila.abre .4")
G.k(.62, "bocas.abre .1 cima.fecha 0 baixo.fecha 0"); G.k(.71, "bocas.abre 0 cima.fecha 1 baixo.fecha 1 corpo.sz .95 corpo.sx 1.03", "entra")
G.k(.78, "cima.fecha 1 baixo.fecha 1"); G.k(.92, "cima.fecha 0 baixo.fecha 0 corpo.sz 1 corpo.sx 1 pupila.abre 0", "sai"); G.k(1.12, "corpo.z 0"); G.h(1.16)
# desconfia: fresta, e o olho vai de um lado para o outro
G.k(1.40, "cima.fecha .40 baixo.fecha .34 corpo.gira 5 olho.x -.30 pupila.x -.10", "sai"); G.h(1.82)
G.k(1.98, "olho.x .32 pupila.x .10 corpo.gira -4", "vai"); G.h(2.60)
# brava: a arcada de cima vira testa franzida
G.k(2.84, "cima.fecha 0 baixo.fecha 0 bocas.abre .8 olho.x 0 pupila.x 0 corpo.gira 0 corpo.z .12 corpo.tomba -8", "vai")
G.k(2.98, "bocas.abre 0 cima.bravo 1 bocas.abre 0 baixo.fecha 0 olho.z -.05 pupila.sx .8 corpo.z -.08 corpo.tomba 10 corpo.y .3", "entra")
G.h(3.14); G.treme(3.14, 3.74, "corpo.x", .013); G.h(3.80)
# bote: escancara e fecha em cima de voce, mastiga duas vezes
G.k(4.06, "cima.bravo .3 baixo.fecha 0 bocas.abre 1.35 olho.z 0 pupila.sx 1 pupila.abre .8 corpo.y -1.3 corpo.tomba 0 corpo.z .06", "vai"); G.k(4.12, "corpo.y -1.35 bocas.abre 1.35")
G.k(4.24, "corpo.y 2.5 corpo.z -.12", "entra"); G.k(4.18, "cima.bravo .3"); G.k(4.20, "bocas.abre 1.35 cima.fecha 0 baixo.fecha 0")
G.k(4.27, "bocas.abre 0 cima.bravo 0 cima.fecha 1.06 baixo.fecha 1.06 corpo.sz .90 corpo.sx 1.06", "entra")
G.k(4.40, "corpo.sz 1 corpo.sx 1 corpo.y 2.2"); G.k(4.62, "corpo.y 0 corpo.z 0", "vai")
for t in (4.62, 4.80):
    G.k(t, "cima.fecha 1.04 baixo.fecha 1.04 corpo.sz 1"); G.k(t + .08, "cima.fecha .80 baixo.fecha .84 corpo.sz 1.03", "vai"); G.k(t + .16, "cima.fecha 1.04 baixo.fecha 1.04 corpo.sz .97", "vai")
G.k(4.99, "corpo.sz 1 pupila.abre 0"); G.h(5.02); G.k(5.12, "cima.fecha .9 baixo.fecha .9")
# susto
G.k(5.25, "cima.fecha 0 baixo.fecha 0 bocas.abre 1.25 corpo.z .14 corpo.y -.7 pupila.ponto 1 olho.sx 1.10 olho.sz 1.10", "sai")
G.h(5.38); G.treme(5.38, 5.92, "olho.x", .016); G.treme(5.38, 5.92, "corpo.x", .008); G.h(5.96)
G.k(6.08, "bocas.abre 0 cima.fecha 1 baixo.fecha 1 olho.sx 1 olho.sz 1", "vai"); G.k(6.16, "cima.fecha 1 baixo.fecha 1 pupila.ponto 0")
G.k(6.30, "cima.fecha 0 baixo.fecha 0 corpo.z 0 corpo.y 0", "vai"); G.h(6.42)
# ri: as arcadas viram um sorriso
G.k(6.44, "pupila.s 1"); G.k(6.56, "pupila.s .4", "vai")
G.k(6.62, "bocas.ri 1 olho.feliz 1 olho.z .02 corpo.z .10 corpo.gira -5", "sai")
for i in range(6):
    f = 1 - i * .10
    G.k(6.72 + .20 * i, "corpo.z %.3f cima.fecha %.3f baixo.fecha %.3f" % (-.02 * f, .42 * f, .42 * f), "vai")
    G.k(6.82 + .20 * i, "corpo.z %.3f cima.fecha 0 baixo.fecha 0 corpo.gira %.2f" % (.10 * f, (5 if i % 2 == 0 else -5) * f), "vai")
G.h(7.90); G.k(7.96, "olho.feliz 1 pupila.s .4"); G.k(8.14, "olho.feliz 0 pupila.s 1", "vai"); G.k(8.24, TUDO, "vai"); G.k(8.40, TUDO)
