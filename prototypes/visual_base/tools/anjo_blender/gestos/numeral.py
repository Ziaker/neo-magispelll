"""Bencao Eterna, tres 3: nasce como um sol em tres pulsos, cada um maior que o outro, com os tres tracos saltando como raios; no terceiro abre as asas inteiras e os raios tocam em roda tres vezes."""
G = Gesto(dur=3.6, batida=1.98)

# recolhe: a aureola vira a linha do horizonte e as asas a cobrem
G.k(.14, "corpo.z .06 asa.sobe 14 asa.fora .04", "vai")
G.k(.44, "corpo.z -.52 corpo.sz .90 corpo.sx 1.03 aureola.tomba -21 aureola.s .86 traco.sai -.13 traco.estica .5 traco.z -.06 cabeca.z -.04", "vai4")
G.k(.46, "asa.sobe 52 asa.fora -.44 asa.z -.02 asa.y .8 asa.p1 4 asa.p2 10 asa.p3 18 asa.s 1", "vai4")
G.k(.60, "corpo.z -.56 corpo.sz .84 corpo.sx 1.06")
G.h(.62, "asa aureola traco cabeca")
# pulsos: (encolhe em, estoura em, altura, abertura, tamanho, asa sobe, asa fora, asa tamanho, raio, comprimento)
for i, (a, b, z, tomba, s, sobe, fora, ts, raio, comp) in enumerate([
        (.62, .78, -.26, 14, 1.00, -30, -.02, 1.00, .13, 1.3),
        (1.18, 1.34, .02, 42, 1.20, 2, .08, 1.14, .24, 1.6),
        (1.78, 1.98, .34, 73, 1.38, 24, .47, 1.32, .38, 1.9)]):
    if i:                                            # toma folego antes de cada estouro
        G.k(a, "corpo.z %.2f corpo.sz .86 corpo.sx 1.07 aureola.s %.2f aureola.tomba %.0f traco.sai -.05 traco.estica .7" % (z - .36, s * .80, tomba * .25), "vai")
        G.k(a + .02, "asa.sobe %.0f asa.fora %.2f asa.s %.2f" % (sobe - 44, min(.10, fora - .12), ts * .88), "vai")
    G.k(b, "corpo.z %.2f corpo.sz 1.06 corpo.sx .98 aureola.s %.2f aureola.tomba %.0f" % (z + .04, s * 1.06, tomba), "sai")
    for l, d in (("E", 0), ("M", .02), ("D", .05)):
        G.k(b + d, "traco%s.sai %.2f traco%s.estica %.2f" % (l, raio * 1.25, l, comp * 1.15), "sai")
        G.k(b + d + .14, "traco%s.sai %.2f traco%s.estica %.2f" % (l, raio, l, comp))
    G.k(b + .05, "asa.sobe %.0f asa.fora %.2f asa.z %.2f asa.y .1 asa.s %.2f asa.p1 %d asa.p2 0 asa.p3 %d" % (sobe + 7, fora, .04 * i, ts * 1.05, 4 * i, -6 * i), "sai")
    G.k(b + .18, "corpo.z %.2f corpo.sz 1 corpo.sx 1 aureola.s %.2f asa.sobe %.0f asa.s %.2f" % (z, s, sobe, ts), "vai")
G.k(.78, "traco.z 0 cabeca.z 0", "vai")
# de asas abertas, os tres raios tocam em roda tres vezes: esquerdo, meio, direito
for j in range(3):
    for l, d in (("E", 0), ("M", .075), ("D", .15)):
        t = 2.20 + j * .225 + d
        G.k(t, "traco%s.sai .38 traco%s.estica 1.9" % (l, l))
        G.k(t + .075, "traco%s.sai %.2f traco%s.estica 2.25" % (l, .50, l), "vai")
        G.k(t + .20, "traco%s.sai .38 traco%s.estica 1.9" % (l, l))
# majestoso: respira de asas abertas
G.k(2.40, "corpo.z .39 asa.sobe 29 asa.fora .48 aureola.s 1.42")
G.k(2.76, "corpo.z .35 asa.sobe 25 asa.fora .47 aureola.s 1.38 aureola.tomba 73 aureola.cuia 0 aureola.sorriso 0 asa.s 1.32 asa.p1 8 asa.p3 -12 asa.z .08")
G.k(3.04, "traco.sai .38 traco.estica 1.9")
# recolhe devagar, satisfeito
G.k(3.08, "aureola.tomba 40 aureola.cuia .55 aureola.sorriso .25 aureola.s 1.12 corpo.z .10", "vai")
G.k(3.14, "asa.sobe -10 asa.fora .06 asa.z 0 asa.s 1.05 asa.y 0 asa.p1 0 asa.p3 0", "vai")
G.k(3.24, "traco.sai .06 traco.estica 1.1", "vai")
G.k(3.30, "corpo.z -.03 aureola.s 1")
G.k(3.34, "asa.sobe 5 asa.s 1 ")
G.k(3.42, "traco.estica 1 traco.sai -.01")
G.k(3.6, "corpo.z 0 aureola.tomba 0 aureola.cuia 0 aureola.sorriso 0 asa.sobe 0 asa.fora 0 traco.sai 0")
