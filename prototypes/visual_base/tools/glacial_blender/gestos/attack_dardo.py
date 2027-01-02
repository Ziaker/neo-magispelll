"""Atacar 2, o dardo: as pedras e o nariz se alinham deitados embaixo dos olhos; ele ergue a lanca deitada acima da cabeca, fecha um olho, mede duas vezes, se torce para tras e arremessa.
A lanca voa rodando, crava em quem joga e fica vibrando como uma regua. La no fundo ele comemora, da falta do nariz e puxa tudo de volta: as pedras uma a uma e, por fim, o nariz, que sai como rolha e bate na cara."""
SOLTA, BATE, SACA, CHEGA_, DUR = 1.233, 1.45, 2.15, 2.367, 2.80
G = Gesto(DUR, batida=BATE, forca=0, diz=dict(acao=True, contatos=[BATE, CHEGA_]))
G.rastro = dict(quadros="83, 86", estilo="span=1.3, reach=1.6, gap=.12, crescent=.06, long=.5, slits=4", semente=5)
G.k(0, PARADO)
corpo = ROSTO = vetor({0: (0, 0, 0, 0, 0, 0), .10: (0, -.12, 0, 0, 0, 0), .26: (0, .14, 0, -3, 0, 0), .44: (0, .04, 0, 0, 0, 0), .60: (.05, -.34, 0, 4, 0, 0), .72: (.16, -.30, -.3, 7, -6, 0), .80: (-.02, -.36, .3, -3, 4, 0), .90: (.20, -.28, -.5, 9, -8, 0),
                       1.08: (.62, -.20, -2.0, 22, -26, -8), 1.15: (.66, -.18, -2.2, 25, -28, -8), SOLTA: (.95, -.24, 1.5, -14, 14, 12), 1.32: (1.02, -.36, 1.7, -19, 16, 14), 1.48: (.95, .0, .3, -6, 4, 0), 1.56: (.92, .44, 0, 4, 0, 0), 1.66: (.90, -.02, 0, -3, 0, 0), 1.74: (.88, .32, 0, -4, 0, 0),
                       1.84: (.86, .0, 0, 0, 0, 0), 1.96: (.84, -.02, .3, 0, 0, 10), 2.10: (.92, .10, -1.1, 5, 0, -10), SACA: (.96, .12, -1.3, 7, 0, -12), 2.25: (.98, .16, -1.5, 7, 0, -12), CHEGA_: (.55, .0, -.5, 0, 0, 0), 2.43: (.50, .22, -1.5, 6, 0, -18), 2.60: (.04, -.04, .1, -2, 0, 3), 2.72: (0, 0, 0, 0, 0, 0), DUR: (0, 0, 0, 0, 0, 0)})
L = Lanca(G, corpo)
LONGO = liso({0: 1, 1.15: 1.05, SOLTA: 1.4, 1.30: 1.8, 1.43: 2.2, BATE: 1.75, 1.50: 2.0, 1.60: 1.92, 2.05: 1.92, SACA: 2.3, 2.20: 1.8, CHEGA_: 1.0, 2.42: .80, 2.52: 1.06, 2.62: 1, DUR: 1})
JUNTO = liso({0: 1, 1.15: 1, SOLTA: 1.1, 1.32: 1.4, BATE: 1.7, 1.483: 1.2, 1.56: 1.38, DUR: 1.38})
inteira = lambda t: COMP * LONGO(t) + .10 + PASSO * 3 * JUNTO(t)
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)
# na mao: {t: (meio da lanca visto do rosto: direita, cima, perto)} e o rumo
MEIO = vetor({0: (.04, .02, .15), .44: (.04, .02, .15), .53: (1.50, .60, .2), .62: (-.05, 1.42, .1), .72: (.16, 1.40, .0), .80: (-.28, 1.38, .3), .90: (.22, 1.42, -.1), 1.10: (.42, 1.42, -.2), 1.15: (.46, 1.42, -.2), 1.19: (-.25, 1.62, .4), SOLTA: (-1.15, .95, 1.0), DUR: (-1.15, .95, 1.0)})
MIRA = vetor({0: (1, .02, .05), .44: (1, .04, .1), .53: (.25, 1.0, .2), .62: (-.90, .16, .40), .90: (-.90, .18, .38), 1.10: (-.84, .46, .28), 1.15: (-.84, .48, .26), SOLTA: (-.45, .12, .88), DUR: (-.45, .12, .88)})
ALVO = np.array((-.10, -1.72, 6.9))
CRAVA = unit((.26, -.66, .70))
GRANDE = liso({0: 1, SOLTA: 1, BATE: 1.32, 2.15: 1.32, CHEGA_: 1, DUR: 1})
def na_mao(t):
    p, R = L.base(t)
    d = unit(MIRA(t))
    return p + R @ MEIO(t) + d * inteira(t) / 2, d
P0, D0 = na_mao(SOLTA)
def rumo(t):
    if t <= SOLTA:
        return na_mao(t)[1]
    u = passo(t, SOLTA, BATE)
    d = unit(D0 * (1 - u) + CRAVA * u)
    if t > BATE:                                                  # a regua vibrando: o cabo balanca em volta da ponta cravada
        w = .24 * math.exp(-5.0 * (t - BATE)) * math.sin(2 * math.pi * 11 * (t - BATE)) * (t < SACA)
        puxa = passo(t, 1.95, SACA) * .10
        d = unit(d + np.array((w, .55 * w + puxa, 0)))
    return d
def ponta(t):
    if t <= SOLTA:
        return na_mao(t)[0]
    u = min((t - SOLTA) / (BATE - SOLTA), 1)
    return P0 * (1 - u) + ALVO * u + np.array((-.45, .9, 0)) * 4 * u * (1 - u)
VEM = {"Nariz": (.12, .30), "Carvao2": (.20, .36), "Carvao3": (.24, .40), "Carvao1": (.28, .44), "Carvao4": (.32, .48)}
VOLTA = {"Carvao4": (1.94, 2.10), "Carvao1": (1.99, 2.15), "Carvao3": (2.04, 2.20), "Carvao2": (2.09, 2.25), "Nariz": (SACA, CHEGA_)}
def preso(o, t):
    a, b = VOLTA[o]
    u = min(max((t - a) / (b - a), 0), 1)
    return passo(t, *VEM[o]) * (1 - (u * u if o == "Nariz" else u * u * (3 - 2 * u)))
LADO_ = {"Carvao1": -.5, "Carvao2": -.25, "Carvao3": .3, "Carvao4": .55, "Nariz": 0}
def desvio(o, t):
    v, w = passo(t, *VEM[o]), passo(t, *VOLTA[o])
    q = np.array((LADO_[o] * 4 * w * (1 - w), (-.35 if o != "Nariz" else .1) * 4 * v * (1 - v) - .55 * 4 * w * (1 - w) * (o in ("Carvao3", "Carvao4")) + .1 * 4 * w * (1 - w), .3 * 4 * v * (1 - v) * (o != "Nariz")))
    if SOLTA < t < BATE and o != "Nariz":                         # no voo as pedras rodam em volta do eixo
        u = (t - SOLTA) / (BATE - SOLTA)
        a = 2 * math.pi * (1.5 * u + FILA.index(o) * .25)
        q = q + np.array((math.cos(a), math.sin(a), 0)) * .13 * math.sin(math.pi * u)
    if t > CHEGA_:                                                # a pancada do nariz sacode as pedras do sorriso
        x = t - CHEGA_
        q = q + np.array((LADO_[o] * .5, .1, 0)) * math.exp(-9 * x) * math.sin(2 * math.pi * 4 * x) * (1 - passo(t, 2.55, 2.75))
    return q
L.poe(ponta, rumo, preso, grosso=GRANDE, tam=lambda o, t: 1 + (GRANDE(t) - 1) * (1 - passo(t, *VOLTA[o])), longo=LONGO, junto=JUNTO, desvio=desvio)
olhos(G, {
    "olhoE": [(.10, 0, -.06, 0, 1.05, .9, "fecha", .2), (.24, .05, -.04, 0, 1, 1.05, "arregala", .6), (.44, .07, -.04, 0, 1, 1.05, "arregala", .6), (.62, .06, 0, 4, 1.05, .95, "fecha", 1), (1.00, .06, 0, 6, 1.05, .95, "fecha", 1),
              (1.13, .08, .03, 8, 1.1, .9, "bravo", 1.2), (1.24, .08, 0, 8, 1.15, .9, "bravo", 1.5), (1.36, .04, .06, 2, 1, 1.2, "arregala", 1), (1.47, 0, .06, 0, 1, 1.2, "arregala", 1), (1.56, 0, .05, 0, 1.1, 1.1, "feliz", 1.1), (1.76, 0, .03, 0, 1.1, 1.1, "feliz", 1.1),
              (1.86, .10, -.06, 8, .95, 1.2, "arregala", 1), (1.95, .10, -.06, 8, .95, 1.2, "arregala", 1), (2.08, .04, -.02, 8, 1.1, .8, "bravo", 1.2), (2.25, .04, 0, 10, 1.15, .75, "bravo", 1.4), (2.333, .08, .02, 0, 1, 1.35, "arregala", 1.2), (2.42, -.08, .08, -10, 1.15, .9, "fecha", 1),
              (2.56, 0, -.02, 0, 1.05, 1, "fecha", 1), (2.68, 0, .03, 0, 1, 1, "feliz", .5), (2.80, 0, 0, 0, 1, 1, "base", 0)],
    "olhoD": [(.10, 0, -.06, 0, 1.05, .9, "fecha", .2), (.25, .05, -.04, 0, 1, 1.05, "arregala", .7), (.44, .09, -.04, 0, 1, 1.05, "arregala", .7), (.63, .05, .02, -4, 1, 1, "bravo", .6), (1.00, .04, .0, -6, 1, 1, "bravo", .8),
              (1.13, .02, .03, -8, 1.1, .9, "bravo", 1.2), (1.24, .0, 0, -8, 1.15, .9, "bravo", 1.5), (1.37, 0, .10, -2, 1, 1.25, "arregala", 1.1), (1.47, 0, .08, 0, 1, 1.25, "arregala", 1.1), (1.57, 0, .05, 0, 1.1, 1.1, "feliz", 1.1), (1.76, 0, .03, 0, 1.1, 1.1, "feliz", 1.1),
              (1.87, -.10, -.06, -8, .95, 1.25, "arregala", 1.1), (1.95, -.10, -.06, -8, .95, 1.25, "arregala", 1.1), (2.08, -.04, -.02, -8, 1.1, .8, "bravo", 1.2), (2.25, -.04, 0, -10, 1.15, .75, "bravo", 1.4), (2.333, -.08, .02, 0, 1, 1.4, "arregala", 1.3), (2.42, .08, .08, 10, 1.15, .9, "fecha", 1),
              (2.58, 0, -.02, 0, 1.05, 1, "fecha", 1), (2.70, 0, .03, 0, 1, 1, "feliz", .5), (2.80, 0, 0, 0, 1, 1, "base", 0)]})
G.treme(2.067, 2.15, "olhos.x", .025, passo=.0167)
