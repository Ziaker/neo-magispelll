"""Parado, patinador: entediado, ele patina com o rosto inteiro numa curva larga, passa perto de quem joga, e fecha numa pirueta.
Para de estalo, de bracos abertos, com a mesma cara de tedio."""
G = Gesto(6.0, laco=True, diz=dict(ciclo=True), segue={"x": 3, "gira": 4})
G.k(0, PARADO)
# pega impulso: abaixa para um lado e empurra
G.k(.30, "corpo.x 0 corpo.z 0 corpo.y 0 corpo.gira 0")
G.k(.62, "corpo.x -.20 corpo.z -.20 corpo.y .10 corpo.gira -13 corpo.sz .90 corpo.sx 1.06 olhos.fecha .35", "vai")
# sai deslizando para o fundo, deitado na curva
G.k(1.05, "corpo.x .80 corpo.z .18 corpo.y -2.0 corpo.gira 26 corpo.sz 1.06 corpo.sx .97 olhos.fecha .15", "sai")
G.k(1.38, "corpo.x 1.30 corpo.z .12 corpo.y -1.6 corpo.gira 4 corpo.sz 1 corpo.sx 1")
# volta pela frente, grande, de lado
G.k(1.92, "corpo.x .10 corpo.z -.34 corpo.y 2.6 corpo.gira -28 olhos.fecha .40")
G.k(2.32, "corpo.x -1.10 corpo.z -.06 corpo.y 1.5 corpo.gira -14")
G.k(2.66, "corpo.x -.85 corpo.z .16 corpo.y 0 corpo.gira 20 olhos.fecha .2")
# entra na pirueta: encolhe, sobe girando e recolhe as pedras, que e o que faz girar mais rapido
G.k(2.92, "corpo.x -.14 corpo.z -.22 corpo.y .1 corpo.gira 7 corpo.sz .90 corpo.sx 1.06", "vai")
G.k(3.25, "corpo.x 0 corpo.z .30 corpo.y 1.0 corpo.gira 0 corpo.sz 1.10 corpo.sx .95", "sai"); G.k(4.05, "corpo.x 0 corpo.z .34 corpo.y 1.3 corpo.gira 0 corpo.sz 1.12 corpo.sx .94 olhos.fecha 1")
# o rosto vira de lado nas curvas e roda na pirueta; as pecas ficam de frente e os olhos estreitam, como numa moeda girando
VOLTAS = liso({0: 0, .62: 0, 1.05: 34, 1.38: 0, 1.92: -40, 2.32: -20, 2.66: 0, 2.92: -38, 3.20: 120, 3.50: 450, 3.95: 985, 4.20: 1080})
for c, sinal in (("corpo.vira", 1), ("nariz.vira", -1), ("carvoes.vira", -1), ("olhos.vira", -1)):
    G.amostra(c, 0, 4.20, lambda s, k=sinal: k * VOLTAS(s)); G.k(4.217, c + " 0", "lin")
G.amostra("olhos.sx", 0, 4.217, lambda s: max(.10, abs(math.cos(VOLTAS(s) * math.pi / 180))))
RECOLHE = ((1, .50, .22), (2, .26, .10), (3, -.24, .14), (4, -.52, .22))
for i, x, z in RECOLHE:
    G.k(2.92, "carvao%d.x 0 carvao%d.z 0" % (i, i)); G.k(3.34, "carvao%d.x %g carvao%d.z %g" % (i, x, i, z), "vai"); G.k(3.98, "carvao%d.x %g carvao%d.z %g" % (i, x, i, z))
# trava de estalo, tudo aberto para fora: ta-da, sem nenhuma vontade
ABRE = ((1, -.34, .52), (2, -.34, .20), (3, .34, .20), (4, .34, .52))
for i, x, z in ABRE:
    G.k(4.22, "carvao%d.x %g carvao%d.z %g" % (i, x, i, z), "entra"); G.k(4.74, "carvao%d.x %g carvao%d.z %g" % (i, x * .92, i, z * .94))
G.k(4.20, "olhos.fecha 1"); G.k(4.24, "corpo.z .12 corpo.y 2.0 corpo.sz .88 corpo.sx 1.09", "entra"); G.k(4.36, "corpo.z .09 corpo.y 1.8 corpo.sz 1.03 corpo.sx .99 olhos.fecha 1", "vai")
G.k(4.52, "olhos.fecha .15", "vai"); G.k(4.74, "corpo.z .08 corpo.y 1.75 corpo.gira 0 corpo.sz 1 corpo.sx 1 olhos.fecha .15")
# os bracos caem, um de cada vez, e ele escorrega de volta ao lugar
for (i, *_), t in zip((ABRE[2], ABRE[1], ABRE[3], ABRE[0]), (4.92, 5.00, 5.08, 5.14)):
    G.k(t, "carvao%d.x 0 carvao%d.z 0" % (i, i), "cai")
G.k(4.98, "corpo.x .10 corpo.z -.10 corpo.y .25 corpo.gira 6", "vai"); G.k(5.35, "corpo.x -.07 corpo.z .03 corpo.y 0 corpo.gira -4 olhos.fecha .1", "vai"); G.k(5.70, "corpo.x 0 corpo.z 0 corpo.gira 0 olhos.fecha 0", "vai")
G.folga = liso({0: 1, 2.60: 1, 2.85: 0, 4.22: 0, 4.40: .8, 6.0: 1})
