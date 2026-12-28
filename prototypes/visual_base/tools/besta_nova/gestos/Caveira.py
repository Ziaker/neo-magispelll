"""Cranio de touro: teimoso, avanca de cabeca. O queixo estala, os chifres mandam."""
G = Gesto(9.0)
TUDO = "corpo.x 0 corpo.z 0 corpo.y 0 corpo.gira 0 corpo.vira 0 corpo.tomba 0 corpo.s 1 olhos.fecha 0 olhos.bravo 0 olhos.arregala 0 olhos.feliz 0 olhos.x 0 queixo.x 0 queixo.z 0 queixo.gira 0 chifres.gira 0 chifres.s 1 pontas.gira 0 "
G.k(0, TUDO)
# respira e pisca
G.k(.50, "corpo.z .05 queixo.z -.05")
G.k(.62, "olhos.fecha 0"); G.k(.70, "olhos.fecha 1", "vai"); G.k(.82, "olhos.fecha 0", "vai")
G.k(1.10, "corpo.z 0 queixo.z 0"); G.h(1.10)
# desconfia: vira o rosto, aperta um olho e mastiga de lado
G.k(1.40, "corpo.gira 6 corpo.vira 16 corpo.z -.02 olhoE.bravo .95 olhoD.arregala .45 queixo.x .09 queixo.gira -5 chifreD.gira -7", "sai")
G.h(1.70); G.k(1.84, "queixo.x -.09 queixo.gira 5 queixo.z -.05", "vai"); G.k(1.98, "queixo.x .09 queixo.gira -5 queixo.z 0", "vai")
G.k(2.12, "queixo.x -.09 queixo.gira 5 queixo.z -.05", "vai"); G.k(2.28, "queixo.x 0 queixo.gira 0 queixo.z 0", "vai"); G.h(2.60)
# brava: sobe e baixa a testa, chifres para a frente
G.k(2.86, "corpo.z .14 corpo.gira 0 corpo.vira 0 corpo.tomba -10 olhos.bravo 0 olhos.arregala .3 queixo.z -.10 chifres.gira 8 pontas.gira 6", "vai")
G.k(3.00, "corpo.z -.10 corpo.tomba 16 corpo.y .3 olhos.bravo 1 olhos.arregala 0 queixo.z .09 chifres.gira -9 pontas.gira -16 chifres.s 1.08", "entra")
G.h(3.14); G.treme(3.14, 3.74, "corpo.x", .013); G.h(3.80)
# marrada: recua, abaixa a cabeca e vem
G.k(4.08, "corpo.y -1.5 corpo.z .10 corpo.tomba 24 corpo.gira -7", "vai"); G.k(4.14, "corpo.y -1.55")
G.k(4.27, "corpo.y 2.9 corpo.z -.22 corpo.tomba 34 corpo.gira 4", "entra")
G.k(4.40, "corpo.y 2.55 corpo.z -.16 corpo.tomba 28 corpo.gira 2")
G.k(4.82, "corpo.y 0 corpo.z 0 corpo.tomba 0 corpo.gira 0 olhos.bravo 0 queixo.z 0 chifres.gira 0 pontas.gira 0 chifres.s 1", "vai"); G.h(5.02)
# susto: o queixo cai e os chifres abrem
G.k(5.12, "corpo.z -.07 olhos.fecha .5", "vai")
G.k(5.25, "corpo.z .16 corpo.tomba -9 corpo.y -.8 olhos.fecha 0 olhos.arregala 1 queixo.z -.27 chifres.gira 24 pontas.gira 26 chifres.s .86", "sai")
G.h(5.38); G.treme(5.38, 5.92, "corpo.x", .011); G.h(5.96)
G.k(6.06, "olhos.arregala 0 olhos.fecha 1", "vai")
G.k(6.24, "corpo.z 0 corpo.tomba 0 corpo.y 0 queixo.z 0 olhos.fecha 1 chifres.gira 0 pontas.gira 0 chifres.s 1", "vai"); G.k(6.34, "olhos.fecha 0", "vai"); G.h(6.44)
# ri: estala o queixo
G.k(6.62, "olhos.feliz 1 corpo.z .10 corpo.tomba -7 corpo.gira -5 queixo.z -.34", "sai")
for i in range(6):
    f = 1 - i * .10
    G.k(6.72 + .20 * i, "corpo.z %.3f queixo.z .05" % (-.02 * f), "vai")
    G.k(6.82 + .20 * i, "corpo.z %.3f queixo.z %.3f corpo.gira %.2f" % (.10 * f, -.34 * f, (5 if i % 2 == 0 else -5) * f), "vai")
G.h(7.90); G.k(8.24, TUDO, "vai"); G.k(8.40, TUDO)
