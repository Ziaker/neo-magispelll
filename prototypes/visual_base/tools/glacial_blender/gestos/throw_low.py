"""Rasante, prancha: pula em cima da carta, desce nela como numa ladeira de gelo ate a cara de quem joga, e salta de costas; a carta segue sozinha, rente a mesa."""
G = Gesto(1.6, solta=.733, forca=.7, diz=dict(acao=True, contatos=[.283]))
G.k(0, PARADO)
G.solto = {"Carvao2": 0, "Carvao3": 0}                          # os pes nao escorregam da prancha
RAD = math.pi / 180
# o rosto: {t: (x, z, y, gira)}
CAMINHO = {0: (0, 0, 0, 0), .07: (0, -.16, 0, 0), .17: (-.10, .62, -.2, -9), .283: (-.22, -.42, .1, 5), .35: (-.34, -.40, -.1, 2), .45: (-.78, .34, -1.2, -24), .50: (-.72, .33, -1.15, -22),
           .58: (-.38, .02, -.2, 4), .667: (.18, -.72, 1.35, 21), .733: (.52, -1.10, 2.35, 24), .80: (.66, -.52, 2.2, -28), .92: (.55, .80, 1.1, -170), 1.04: (.22, .78, .2, -290), 1.16: (0, -.02, 0, -360), 1.6: (0, 0, 0, -360)}
X, Z, Y, A = (liso({t: p[i] for t, p in CAMINHO.items()}) for i in range(4))
X, A = (lambda t, f=X: f(t - .035)), (lambda t, f=A: f(t - .02))          # o lado e a inclinacao chegam depois da altura: o caminho faz curva em vez de ir e voltar na mesma reta
for c, f in (("x", X), ("z", Z), ("y", Y), ("gira", A)):
    G.amostra("corpo." + c, 0, 1.25, f)
G.k(1.267, "corpo.gira 0", "lin"); G.k(1.267, "corpo.x 0", "lin")
# pousa no fim do mortal, e assenta
G.k(1.18, "corpo.sz 1 corpo.sx 1"); G.k(1.20, "corpo.sz .84 corpo.sx 1.13", "lin"); G.k(1.31, "corpo.sz 1.06 corpo.sx .97 corpo.z .09", "vai"); G.k(1.43, "corpo.sz .99 corpo.sx 1 corpo.z -.02", "vai"); G.k(1.6, PARADO)
G.bate(.283, "contato", .80)
# duas pedras viram os pes na prancha; as outras abrem como bracos
PES = {2: (.20, -.74), 3: (-.16, -.78)}
for i, (x, z) in PES.items():
    G.k(.08, "carvao%d.x 0 carvao%d.z 0" % (i, i)); G.k(.25, "carvao%d.x %g carvao%d.z %g" % (i, x, i, z), "vai"); G.k(.75, "carvao%d.x %g carvao%d.z %g" % (i, x, i, z)); G.k(.90, "carvao%d.x 0 carvao%d.z 0" % (i, i), "vai")
G.k(.20, "carvao1.x 0 carvao1.z 0 carvao4.x 0 carvao4.z 0"); G.k(.42, "carvao1.x -.16 carvao1.z .30 carvao4.x .18 carvao4.z .10", "vai"); G.k(.72, "carvao1.x -.26 carvao1.z .40 carvao4.x .34 carvao4.z .30", "vai"); G.k(.95, "carvao1.x 0 carvao1.z 0 carvao4.x 0 carvao4.z 0", "vai")
# o nariz encolhe para caber em cima da prancha
G.k(.12, "nariz.sz 1"); G.k(.28, "nariz.sz .78", "vai"); G.k(.733, "nariz.sz .78"); G.k(.85, "nariz.sz 1.08", "sai"); G.k(1.05, "nariz.sz 1", "vai")
# a cara: mira, aperta contra o vento, arregala no mortal e volta ao tedio
G.k(.07, "olhos.z -.05 olhos.arregala 0 olhos.bravo 0 olhos.fecha 0", "vai"); G.k(.17, "olhos.z 0 olhos.arregala .5", "sai"); G.k(.30, "olhos.arregala 0 olhos.bravo .5", "vai"); G.k(.48, "olhos.bravo 1", "vai"); G.k(.72, "olhos.bravo 1 olhos.arregala 0")
G.k(.84, "olhos.bravo 0 olhos.arregala .6", "sai"); G.k(1.10, "olhos.arregala .5 olhos.fecha 0"); G.k(1.20, "olhos.arregala 0 olhos.fecha 1", "vai"); G.k(1.28, "olhos.fecha 1"); G.k(1.46, "olhos.fecha 0", "vai")
# a carta: sobe da mao, deita, e vira a prancha debaixo dos pes
SOLTA, FIM, QUADROS = .733, 1.083, 21
def prancha(t):
    a, k = A(t) * RAD, -1.25 * C.K
    return np.array((X(t) + k * math.sin(a), Z(t) + k * math.cos(a), Y(t), 90 + A(t), .36 + .05 * max(Y(t), 0), 1.15))
def carta(t):
    if t <= .283:                                                 # vai ao encontro dele
        u = t / .283
        e = u * u * (3 - 2 * u)
        return np.array((0, -2.30, .2, 0, 1.1, 1.1)) * (1 - e) + prancha(.283) * e
    if t <= SOLTA:
        return prancha(t)
    u = min((t - SOLTA) / (FIM - SOLTA), 1)
    p0, v0, p1 = prancha(SOLTA), (prancha(SOLTA) - prancha(SOLTA - 1 / 60)) * 60 * (FIM - SOLTA), np.array((1.016, -3.315, 3.2, 180, 1.29, .774))
    v0[3:] = 0
    v0[:3] *= .5
    return p0 * (2 * u ** 3 - 3 * u * u + 1) + v0 * (u ** 3 - 2 * u * u + u) + p1 * (3 * u * u - 2 * u ** 3)
for j, c in enumerate("x z y gira s sz".split()):
    G.amostra("carta1." + c, 0, 1.10, lambda s, j=j: carta(s)[j])
G.folga = liso({0: .6, .25: 1, .80: 1, 1.0: .6, 1.2: 1, 1.6: 1})
