"""Atacar 1, a justa: o nariz roda para cima e as pedras batem uma a uma embaixo dele: lanca de torneio em pe ao lado do rosto. Ele saúda, recua ate o fundo, galopa tres saltos baixando a lanca e espeta quem joga.
A ponta crava, ele ainda vem atras e amassa o cabo; arranca a lanca, empina e as pecas caem de volta no lugar."""
BATE, DUR = 1.50, 2.55
G = Gesto(DUR, batida=BATE, forca=0, diz=dict(acao=True, contatos=[BATE, 2.30], pausas=[[BATE, 1.62]]))
G.rastro = dict(quadros="86, 88", estilo="span=1.3, reach=1.6, gap=.12, crescent=.06, long=.5, slits=4", semente=4)
G.k(0, PARADO)
# {t: (direita, cima, perto, gira, vira, tomba)}; o galope e a mesma curva do salto: sobe solto e bate seco
ROSTO = vetor({0: (0, 0, 0, 0, 0, 0), .10: (0, -.13, 0, 0, 0, 0), .28: (-.38, .10, 0, -7, 0, 0), .44: (-.34, .0, 0, -3, 0, 0), .56: (-.34, .10, .1, -4, 0, 0), .66: (-.34, -.20, .3, 7, 0, 14), .78: (-.34, .04, 0, -3, 0, 0),
               .96: (-.46, .50, -3.3, -6, 0, -8), 1.04: (-.48, .45, -3.6, -8, 0, -8), 1.14: (-.46, .45, -3.1, -6, 0, 0), BATE: (-.42, .20, 2.9, 9, 0, 10), 1.55: (-.40, .16, 3.3, 11, 0, 12), 1.64: (-.40, .18, 3.1, 9, 0, 10),
               1.80: (-.30, .42, .2, -14, 0, -18), 1.94: (-.16, .38, -.3, -9, 0, -10), 2.16: (0, -.04, .05, 2, 0, 3), 2.30: (0, -.09, 0, 0, 0, 0), 2.42: (0, .02, 0, 0, 0, 0), DUR: (0, 0, 0, 0, 0, 0)})
def salto(t):
    if not 1.10 < t < 1.46:
        return 0.0, 0.0
    u = (t - 1.10) / .12
    return abs(math.sin(math.pi * u)), math.sin(math.pi * 2 * u / 2)
def corpo(t):
    v = ROSTO(t)
    a, b = salto(t)
    v[1] += .62 * a * (1 if t < 1.34 else .6)
    v[3] += 8 * b
    return v
L = Lanca(G, corpo)
# a mao que nao existe: ponta da lanca a partir do rosto {t: (direita, cima, perto)} e rumo {t: (volta para quem ve, altura)}; altura 90 = em pe
MAO = vetor({0: (1.28, -.55, .1), .44: (1.34, -.62, .1), .56: (1.34, -.50, .1), .66: (1.34, -.66, .1), .96: (1.36, -.60, 0), 1.10: (1.36, -.55, 0), 1.34: (1.20, -.62, .3), BATE: (1.05, -.62, .55), 1.64: (1.05, -.62, .55), 1.80: (1.55, -.35, .2), 1.94: (1.45, -.35, .1), DUR: (1.2, -.5, 0)})
ERGUE = liso({0: 86, .50: 86, .66: 74, .78: 88, 1.0: 88, 1.12: 86, 1.24: 56, 1.38: 0, BATE: -27, 1.66: -27, 1.80: 40, 1.94: 80, DUR: 80})
LADO = liso({0: 90, .28: 90, .50: 0, 1.1: 0, 1.38: -18, BATE: -24, 1.66: -24, 1.80: 0, 1.94: 90, DUR: 90})
LONGO = liso({0: 1, .28: 1.05, .40: 1.0, 1.1: 1, 1.40: 1.3, 1.467: 2.0, BATE: 2.25, 1.533: 1.85, 1.64: 1.95, 1.72: 1.9, 1.82: 1, DUR: 1})
JUNTO = liso({0: 1, .9: 1, 1.1: 1.05, 1.40: 1.25, 1.483: 1.8, BATE: 1.75, 1.55: 1.12, 1.60: 1.35, 1.64: 1.28, 1.72: 1.6, 1.82: 1, DUR: 1})
GRANDE = liso({0: 1, 1.30: 1, 1.467: 1.3, 1.68: 1.3, 1.84: 1, DUR: 1})
def rumo(t):
    a, l = ERGUE(t) * RAD, LADO(t) * RAD
    return np.array((math.sin(l) * math.cos(a), math.sin(a), math.cos(a) * math.cos(l)))
def ponta(t):
    """a mao segura a ultima pedra: a ponta fica onde o comprimento da lanca manda"""
    p, R = L.base(t)
    return p + R @ MAO(t) + rumo(t) * (COMP * LONGO(t) + .10 + PASSO * 2.5 * JUNTO(t))
VEM = {"Nariz": (.10, .30), "Carvao2": (.24, .38), "Carvao3": (.30, .44), "Carvao1": (.36, .50), "Carvao4": (.42, .56)}
VOLTA = {"Nariz": (1.96, 2.28), "Carvao2": (1.88, 2.14), "Carvao3": (1.91, 2.18), "Carvao1": (1.94, 2.22), "Carvao4": (1.97, 2.26)}
preso = lambda o, t: passo(t, *VEM[o]) * (1 - passo(t, *VOLTA[o]))
def desvio(o, t):
    v, w = passo(t, *VEM[o]), passo(t, *VOLTA[o])
    alto = .30 if o == "Nariz" else .55
    return np.array((0, alto * 4 * (v * (1 - v) * (0 if o == "Nariz" else -.45) + w * (1 - w) * (.8 if o == "Nariz" else -.3)), (-.5 if o == "Nariz" else .35) * 4 * v * (1 - v) - .45 * 4 * w * (1 - w)))
L.poe(ponta, rumo, preso, grosso=GRANDE, tam=lambda o, t: GRANDE(t), longo=LONGO, junto=JUNTO, desvio=desvio)
olhos(G, {
    "olhoE": [(.10, 0, -.06, 0, 1.05, .9, "fecha", .2), (.26, .12, .12, -4, 1, 1.1, "arregala", .7), (.46, .14, .06, -2, 1, 1.05, "arregala", .5), (.56, .08, .02, 2, 1.05, .9, "feliz", .8), (.68, .08, -.04, 2, 1.05, .9, "feliz", .8),
              (.82, .05, -.02, 8, 1.05, .9, "bravo", 1.1), (1.10, .06, -.05, 12, 1.1, .8, "bravo", 1.4), (1.40, .10, -.02, 12, 1.1, .8, "bravo", 1.5), (1.517, .06, .10, 6, 1.1, 1.1, "bravo", 1.6), (1.64, .06, .06, 6, 1.05, 1.0, "bravo", 1.3),
              (1.80, 0, .08, -8, 1, 1.3, "arregala", 1), (1.98, .06, .12, -4, 1, 1.15, "arregala", .8), (2.20, 0, -.05, 0, 1.15, .9, "feliz", .9), (2.38, 0, .03, 0, 1, 1, "feliz", .7), (2.55, 0, 0, 0, 1, 1, "base", 0)],
    "olhoD": [(.10, 0, -.06, 0, 1.05, .9, "fecha", .2), (.27, .14, .14, 4, 1, 1.1, "arregala", .8), (.46, .14, .08, 2, 1, 1.05, "arregala", .6), (.57, .08, .04, -2, 1.05, .9, "feliz", .8), (.69, .08, -.02, -2, 1.05, .9, "feliz", .8),
              (.83, .0, -.02, -8, 1.05, .9, "bravo", 1.1), (1.12, .0, -.05, -12, 1.1, .8, "bravo", 1.4), (1.40, -.02, -.02, -12, 1.1, .8, "bravo", 1.5), (1.517, .0, .12, -6, 1.1, 1.1, "bravo", 1.6), (1.64, .0, .08, -6, 1.05, 1.0, "bravo", 1.3),
              (1.81, .02, .12, 8, 1, 1.35, "arregala", 1.1), (1.98, .04, .14, 4, 1, 1.15, "arregala", .9), (2.22, 0, -.05, 0, 1.15, .9, "feliz", .9), (2.40, 0, .03, 0, 1, 1, "feliz", .7), (2.55, 0, 0, 0, 1, 1, "base", 0)]})
G.treme(1.533, 1.633, "olhos.x", .03, passo=.0167)
