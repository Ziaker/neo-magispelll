"""Atacar 3, o Pinoquio: cara de inocente, olhando para o lado. O nariz aponta para quem joga e cresce: cada pedra da boca pula para tras dele e o empurra mais um passo. Ele finge que nao e com ele.
Na quarta pedra a cara fecha: encolhe tudo como mola, la no fundo, e espeta de uma vez. Volta como trena, e o nariz estala na cara. Inocente de novo."""
T = (.50, .68, .86, 1.04)                                          # cada pedra entra
BATE, ENROLA, DUR = 1.60, 1.90, 2.55
G = Gesto(DUR, batida=BATE, forca=0, diz=dict(acao=True, contatos=[BATE, 2.0]))
G.rastro = dict(quadros="95, 96", estilo="span=1.3, reach=1.6, gap=.12, crescent=.06, long=.5, slits=4", semente=6)
G.k(0, PARADO)
corpo = ROSTO = vetor({0: (0, 0, 0, 0, 0, 0), .12: (0, -.06, 0, 2, 0, 0), .30: (.14, .14, .5, -4, 0, 0), .48: (.20, .18, .8, -4, 0, 0), .68: (.26, .24, .8, -6, 0, 0), .86: (.32, .30, .8, -7, 0, 0), 1.04: (.38, .36, .8, -8, 0, 0), 1.16: (.42, .40, .8, -9, 0, 0),
                       1.30: (.36, .36, .6, -3, 0, 0), 1.46: (.06, .50, -3.0, 5, 0, -10), 1.53: (.05, .52, -3.3, 6, 0, -10), BATE: (.02, .34, 2.3, -3, 0, 12), 1.65: (.0, .24, 2.7, -4, 0, 14), 1.78: (.02, .28, 2.4, -3, 0, 12), ENROLA: (.02, .22, .6, 0, 0, 0),
                       2.0: (.06, .10, -.2, 0, 0, 0), 2.06: (0, .24, -1.5, 5, 0, -18), 2.20: (0, -.05, .1, -2, 0, 3), 2.34: (0, .02, 0, 0, 0, 0), DUR: (0, 0, 0, 0, 0, 0)})
L = Lanca(G, corpo)
def entra(t, a):                                                   # passa do ponto e volta: o empurrao
    u = (t - a) / .09
    return 0.0 if u <= 0 else 1 - math.exp(-3.2 * u) * math.cos(2.4 * u)
JUNTO = liso({0: 1.15, 1.18: 1.15, 1.30: 1.15, 1.46: .30, 1.53: .28, BATE: 1.95, 1.65: 1.5, 1.78: 1.65, ENROLA: .5, 2.0: .2, DUR: .2})
LONGO = liso({0: 1, .16: .94, .32: 1.04, 1.18: 1, 1.46: .62, 1.53: .58, BATE: 2.45, 1.65: 2.1, 1.78: 2.25, ENROLA: 1.15, 2.0: 1.0, 2.05: .74, 2.14: 1.10, 2.24: 1, DUR: 1})
RUMO = vetor({0: (-.42, -.58, .70), .40: (-.42, -.58, .70), 1.16: (-.50, -.56, .66), 1.30: (-.45, -.58, .68), 1.50: (-.05, -.55, .83), BATE: (-.02, -.52, .86), 1.78: (-.02, -.52, .86), 2.0: (0, -.75, .65), DUR: (0, -.75, .65)})
GRANDE = liso({0: 1, 1.53: 1, BATE: 1.3, 1.80: 1.3, 1.96: 1, DUR: 1})
rumo = lambda t: RUMO(t) / np.linalg.norm(RUMO(t))
fora = lambda t: sum(entra(t, a) for a in T) * PASSO * JUNTO(t) * (1 - passo(t, ENROLA - .08, 1.99))
def ponta(t):
    baixa = passo(t, .14, .36) * (1 - passo(t, 1.90, 2.0))            # sai um pouco mais baixo, para nao cobrir os olhos
    return L.casa("Nariz", t) + L.base(t)[1] @ np.array((0, -.20, .10)) * baixa + rumo(t) * (COMP * LONGO(t) + fora(t))
VEM = {o: (a - .13, a + .01) for o, a in zip(FILA, T)}
VOLTA = {"Carvao4": (1.84, 2.02), "Carvao1": (1.87, 2.06), "Carvao3": (1.90, 2.10), "Carvao2": (1.93, 2.14)}
def preso(o, t):
    if o == "Nariz":
        return passo(t, .14, .36) * (1 - passo(t, 1.90, 2.0))
    return passo(t, *VEM[o]) * (1 - passo(t, *VOLTA[o]))
LADO_ = {"Carvao1": -.55, "Carvao2": -.35, "Carvao3": .35, "Carvao4": .55}
def desvio(o, t):
    if o == "Nariz":
        return np.zeros(3)
    v, w = passo(t, *VEM[o]), passo(t, *VOLTA[o])
    return np.array((LADO_[o] * 4 * w * (1 - w), -.42 * 4 * v * (1 - v) - .25 * 4 * w * (1 - w), .25 * 4 * v * (1 - v)))
L.poe(ponta, rumo, preso, grosso=GRANDE, tam=lambda o, t: GRANDE(t), longo=LONGO, junto=JUNTO, desvio=desvio)
# ---- os olhos: fogem para o lado; a cada pedra espiam a ponta e fogem de novo
E_, D_ = [(.12, 0, -.02, 0, 1, 1, "base", 0), (.30, .16, .10, -4, 1, 1.05, "arregala", .5), (.44, .18, .11, -4, 1, 1.05, "arregala", .5)], [(.12, 0, -.02, 0, 1, 1, "base", 0), (.31, .18, .12, 4, 1, 1.05, "arregala", .6), (.44, .20, .13, 4, 1, 1.05, "arregala", .6)]
for i, a in enumerate(T):
    q = .55 + .14 * i
    E_ += [(a + .03, -.05, -.03, 3, 1, 1.05, "arregala", q + .2), (a + .12, .16, .11, -4, 1, 1.05, "arregala", q)]
    D_ += [(a + .04, -.07, -.02, -3, 1, 1.05, "arregala", q + .3), (a + .13, .18, .13, 4, 1, 1.05, "arregala", q + .1)]
E_ += [(1.24, .08, .04, 0, 1.05, .95, "fecha", .9), (1.34, .0, .0, 9, 1.1, .85, "bravo", 1.3), (1.53, .04, -.03, 13, 1.1, .8, "bravo", 1.5), (BATE, .02, .10, 8, 1.15, .95, "bravo", 1.6), (1.78, .02, .08, 8, 1.1, .9, "bravo", 1.4),
       (1.90, 0, .05, 0, 1, 1.2, "arregala", 1), (2.0, .05, .0, 4, 1, 1.25, "arregala", 1.1), (2.06, -.06, .06, -8, 1.15, .9, "fecha", 1), (2.17, 0, -.02, 0, 1.05, 1, "fecha", 1), (2.28, .10, .08, -3, 1, 1.05, "feliz", .9), (2.42, .08, .06, -2, 1, 1.05, "feliz", .8), (DUR, 0, 0, 0, 1, 1, "base", 0)]
D_ += [(1.25, .08, .04, 0, 1.05, .95, "fecha", .9), (1.35, .0, .0, -9, 1.1, .85, "bravo", 1.3), (1.53, -.04, -.03, -13, 1.1, .8, "bravo", 1.5), (BATE, -.02, .12, -8, 1.15, .95, "bravo", 1.6), (1.78, -.02, .10, -8, 1.1, .9, "bravo", 1.4),
       (1.91, 0, .06, 0, 1, 1.25, "arregala", 1.1), (2.0, -.05, .0, -4, 1, 1.3, "arregala", 1.2), (2.06, .06, .06, 8, 1.15, .9, "fecha", 1), (2.19, 0, -.02, 0, 1.05, 1, "fecha", 1), (2.30, .12, .09, 3, 1, 1.05, "feliz", .9), (2.42, .10, .07, 2, 1, 1.05, "feliz", .8), (DUR, 0, 0, 0, 1, 1, "base", 0)]
sobe = lambda ks: [(t, x, z + .10 * passo(t, .2, .4) * (1 - passo(t, 1.9, 2.0)), *r) for t, x, z, *r in ks]
olhos(G, {"olhoE": sobe(E_), "olhoD": sobe(D_)})
G.treme(1.467, 1.533, "olhos.x", .03, passo=.0167, cai=False)
