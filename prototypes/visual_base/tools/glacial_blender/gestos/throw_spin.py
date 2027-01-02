"""Giro, beisebol: as quatro pedras viram dois punhos, arrancam o nariz pela ponta fina e fazem dele um bastao. Balanca, provoca, se torce e recua para o fundo com o bastao atras da cabeca; a carta salta da mao,
ele da o passo para a frente e varre a volta inteira: por tras, pela esquerda, rente a quem ve (e ali bate na carta), pela direita, e acaba enrolado atras da cabeca. Joga o bastao para cima e ele cai de volta como nariz.
O bastao anda em 3D, num circulo deitado visto de cima; o rastro do arco e o smear rasgado do Motion Lens (rastro.py)."""
BATE, SAI, LARGA, CAI, DUR = .967, 1.0, 1.40, 1.72, 2.05
G = Gesto(DUR, solta=SAI, forca=.35, diz=dict(acao=True, contatos=[BATE, CAI]))
G.rastro = dict(quadros="56, 62", estilo="span=1.6, reach=2.0, gap=.12, crescent=.09, long=.55, slits=4", semente=3)
G.solto = {"Nariz": 0, "Carvao1": 0, "Carvao2": 0, "Carvao3": 0, "Carvao4": 0}
RAD, COMP, CABO, VISTA = math.pi / 180, 1.24, .28, 40 * math.pi / 180     # CABO: da ponta fina ate o meio dos punhos; VISTA: de quanto acima se ve o circulo
curvas = lambda tab: [liso({t: p[i] for t, p in tab.items()}) for i in range(len(next(iter(tab.values()))))]
passo = lambda t, a, b: (lambda u: u * u * (3 - 2 * u))(min(max((t - a) / (b - a), 0), 1))
# o rosto no desenho (y para baixo): {t: (x, y, gira, perto, vira)}
ROSTO = curvas({0: (0, 0, 0, 0, 0), .08: (0, .12, 0, 0, 0), .28: (.30, -.12, 5, -.2, 0), .36: (.34, .00, 1, -.1, 0), .44: (.30, -.08, 6, -.2, 0), .52: (.32, .04, 2, 0, 0), .66: (-.05, -.42, -8, -1.8, 14), .78: (-.28, -.20, -17, -3.0, 24), .867: (-.34, -.12, -20, -3.3, 26),
                BATE: (.0, .02, 7, 1.8, 0), SAI: (-.02, .06, 9, 1.9, -4), 1.05: (-.14, .04, 11, 1.7, -8), 1.17: (-.14, .0, 13, 1.6, -14), LARGA: (-.14, .04, 9, 1.5, -12), 1.58: (-.05, -.10, -5, .2, 0), CAI: (0, .02, 1, 0, 0), 1.78: (0, .11, 0, 0, 0), 1.92: (0, -.02, 0, 0, 0), DUR: (0, 0, 0, 0, 0)})
def rosto(t):
    return [f(t) for f in ROSTO]
def fora(t, x, y):
    bx, by, a, *_ = rosto(t)
    c, s = math.cos(a * RAD), math.sin(a * RAD)
    return np.array((bx + x * c - y * s, by + x * s + y * c))
G.k(0, PARADO)
for c, f in (("x", lambda t: rosto(t)[0] * C.K), ("z", lambda t: -rosto(t)[1] * C.K), ("gira", lambda t: rosto(t)[2]), ("y", lambda t: rosto(t)[3]), ("vira", lambda t: rosto(t)[4])):
    G.amostra("corpo." + c, 0, DUR, f)
# ---- os punhos no rosto: {t: (x, y, perto)}
PUNHOS = curvas({0: (0, .56, 0), .12: (0, .62, 0), .16: (-.34, .74, .1), .21: (-.95, .50, .1), .30: (-1.30, .20, .1), .52: (-1.30, .18, .1), .78: (-1.46, .02, -.2), .867: (-1.50, .02, -.2), .91: (-.95, .22, 0), BATE: (.0, .22, .2), SAI: (.16, .20, .2), 1.033: (.48, .16, .1), 1.067: (.84, .08, 0), 1.11: (1.22, .0, -.1), 1.17: (1.56, -.04, -.2), 1.28: (1.50, .04, -.2), DUR: (1.52, .02, -.2)})
# ---- para onde o bastao aponta: {t: (volta, altura, comprimento)}; volta 0 = direita, 90 = para quem ve, 180 = esquerda, 270 = para o fundo
VOLTA = curvas({0: (270, 50, 1), .12: (270, 50, .95), .16: (256, 48, 1.05), .21: (236, 48, 1.15), .30: (232, 52, 1.25), .37: (258, 42, 1.25), .44: (230, 52, 1.25), .52: (256, 46, 1.25), .64: (278, 36, 1.35), .78: (298, 18, 1.45), .867: (304, 14, 1.45), .90: (262, 10, 1.55), .933: (182, 4, 1.75),
                BATE: (102, 0, 1.95), SAI: (88, 0, 1.95), 1.033: (22, 2, 1.5), 1.067: (-16, 14, 1.38), 1.11: (-44, 30, 1.35), 1.17: (-62, 42, 1.35), 1.28: (-54, 46, 1.35), LARGA: (-58, 44, 1.35), DUR: (-58, 44, 1.35)})
def rumo(t):
    """(direita, para baixo, para quem ve) do cabo para a ponta grossa"""
    v, e = VOLTA[0](t) * RAD, VOLTA[1](t) * RAD
    frente, alto = math.sin(v) * math.cos(e), math.sin(e)
    return np.array((math.cos(v) * math.cos(e), frente * math.sin(VISTA) - alto * math.cos(VISTA), frente * math.cos(VISTA) + alto * math.sin(VISTA)))
TAB = np.unwrap([math.atan2(rumo(i / 600)[0], -rumo(i / 600)[1]) for i in range(int(DUR * 600) + 2)]) / RAD
angulo = lambda t: float(np.interp(t * 600, np.arange(len(TAB)), TAB))
def preso(t):
    """punho (x, y, perto), rumo, angulo na tela, comprimento"""
    return np.array([f(t) for f in PUNHOS]), rumo(t), angulo(t), VOLTA[2](t)
def ponto(p, d, ao):
    """a esta distancia do punho, ao longo do bastao: x, y no desenho e perto na cena"""
    return np.array((p[0] + d[0] * ao, p[1] + d[1] * ao, p[2] + d[2] * ao * C.K))
def taco(t):
    """(base x, base y, giro, tomba, comprimento, grossura, perto)"""
    p, d, a, comp = preso(min(t, LARGA))
    b = ponto(p, d, COMP * comp - CABO)
    tomba = math.asin(max(-1, min(1, d[2]))) / RAD
    w = 1 + .25 * (comp - 1)
    if t <= LARGA:
        return b[0], b[1], a, tomba, comp, w, b[2]
    u = min((t - LARGA) / (CAI - LARGA), 1)                         # jogado para cima: roda pelo meio e cai no lugar
    fim = 360 * math.floor((a - 300) / 360)
    m = ponto(p, d, COMP * comp / 2 - CABO) * (1 - u) + np.array((0, .22, 0)) * u
    m += np.array((0, -4 * 1.5 * u * (1 - u), -.42 * min(1, 8 * u * (1 - u))))     # por tras dos olhos
    a, comp = a + (fim - a) * u, comp * (1 - u) + u
    q = m[:2] + np.array((math.sin(a * RAD), -math.cos(a * RAD))) * COMP * comp / 2
    k = math.sin(math.pi * min(max((t - CAI) / .10, 0), 1)) * .10    # assenta
    return q[0], q[1] + k * .6, a if t < CAI else 0, tomba * (1 - passo(u, 0, .3)), comp - k, w * (1 - u) + u + k * .5, m[2]
G.trilha("nariz", 0, DUR, lambda t: taco(t)[:3])
for c, j in (("tomba", 3), ("sz", 4), ("sx", 5), ("y", 6)):
    G.amostra("nariz." + c, 0, DUR, lambda t, j=j: taco(t)[j])
# ---- as pedras: duas em cada punho, uma na frente do cabo e outra atras
PUNHO = {1: (.20, -.12, -.10), 2: (.22, .09, .10), 3: (-.09, .09, .10), 4: (-.07, -.11, -.10)}     # ao longo do cabo, de lado, perto
SAIDA = {1: .02, 2: .0, 3: .02, 4: .05}
for i, (ao, lado, perto) in PUNHO.items():
    casa = np.array(C.CASA["Carvao%d" % i])
    def pedra(t, casa=casa, ao=ao, lado=lado, perto=perto, i=i):
        p, d, a, _ = preso(min(t, LARGA))
        q = ponto(p, d, ao) + np.array((math.cos(a * RAD), math.sin(a * RAD), 0)) * lado
        v = passo(t, SAIDA[i], .14 + SAIDA[i])
        if t > LARGA:
            v = 1 - passo(t, LARGA + .02 * i, LARGA + .25 + .02 * i)
        r = casa * (1 - v) + q[:2] * v
        return r[0], r[1] - (.9 * v * (1 - v) if t > LARGA else 0), a * v, (q[2] + perto) * v
    G.trilha("carvao%d" % i, 0, DUR, lambda t, f=pedra: f(t)[:3])
    G.amostra("carvao%d.y" % i, 0, DUR, lambda t, f=pedra: f(t)[3])
# ---- os olhos, cada um por si: {t: (x, z, gira, sx, sz, forma e quanto)}; E = esquerdo, D = direito
OLHOS = {
    # no comeco so tres caras, com tempo de ler: olha o puxao, se assusta e desvia do bastao, e encara; no balanco a forma nao muda, so o lugar e a inclinacao
    "olhoE": [(.09, 0, -.07, 0, 1.04, .95, "fecha", .15), (.23, .17, .08, -3, .97, 1.05, "arregala", .42), (.27, .17, .08, -3, .97, 1.05, "arregala", .42), (.40, .05, -.02, 4, 1, 1, "bravo", .75), (.47, .01, .03, 7, 1, 1, "bravo", .75), (.54, .05, -.03, 4, 1, 1, "bravo", .75),
              (.74, .12, .10, -4, .95, 1.2, "arregala", .9), (.80, .14, -.10, 12, 1.05, .8, "bravo", 1.3), (.867, .17, -.13, 14, 1.0, .7, "bravo", 1.5), (.93, -.26, .04, 4, 1.45, .7, "bravo", 1.5),
              (.967, -.10, .06, 6, 1.25, .8, "bravo", 1.6), (1.0, -.04, .08, 8, 1.2, .85, "bravo", 1.6), (1.07, .06, .20, -10, 1.0, 1.35, "arregala", 1.2), (1.16, .16, -.10, -4, 1.05, 1.05, "arregala", 1), (1.25, .18, -.16, 0, 1, .95, "arregala", .7), (1.33, .02, .12, -6, 1.1, 1.1, "feliz", 1), (1.40, .02, .0, 4, 1.1, 1, "feliz", 1),
              (1.50, .0, -.06, -6, .95, 1.25, "arregala", .9), (1.64, .02, -.04, 0, .95, 1.2, "arregala", .9), (1.74, 0, -.10, 0, 1.2, .8, "fecha", 1), (1.84, 0, .05, 0, 1, 1.05, "feliz", .8), (2.05, 0, 0, 0, 1, 1, "base", 0)],
    "olhoD": [(.09, 0, -.07, 0, 1.04, .95, "fecha", .15), (.24, .13, .10, 3, .97, 1.05, "arregala", .48), (.29, .13, .10, 3, .97, 1.05, "arregala", .48), (.42, .03, -.02, -4, 1, 1, "bravo", .75), (.48, -.01, .05, -7, 1, 1, "bravo", .75), (.55, .03, -.03, -4, 1, 1, "bravo", .75),
              (.74, .0, .16, 6, .95, 1.2, "arregala", 1), (.80, -.10, -.06, -12, 1.05, .8, "bravo", 1.3), (.867, -.13, -.10, -14, 1.0, .7, "bravo", 1.5), (.93, -.34, .0, -6, 1.5, .7, "bravo", 1.5),
              (.967, -.14, .02, -6, 1.25, .8, "bravo", 1.6), (1.0, -.06, .05, -8, 1.2, .85, "bravo", 1.6), (1.07, -.02, .24, 10, 1.0, 1.4, "arregala", 1.3), (1.16, .02, -.06, 6, 1.05, 1.1, "arregala", 1.1), (1.25, .02, -.12, 2, 1, 1, "arregala", .8), (1.36, -.02, .14, 6, 1.1, 1.1, "feliz", 1), (1.43, -.02, .02, -4, 1.1, 1, "feliz", 1),
              (1.52, -.06, -.04, 6, .95, 1.3, "arregala", 1), (1.64, -.04, -.04, 0, .95, 1.2, "arregala", .9), (1.76, 0, -.10, 0, 1.2, .8, "fecha", 1), (1.86, 0, .05, 0, 1, 1.05, "feliz", .8), (2.05, 0, 0, 0, 1, 1, "base", 0)]}
for o, chaves in OLHOS.items():
    for t, x, z, gira, sx, sz, forma, quanto in chaves:
        G.k(t, "%s.x %g %s.z %g %s.gira %g %s.sx %g %s.sz %g " % (o, x, o, z, o, gira, o, sx, o, sz) + " ".join("%s.%s %g" % (o, f, quanto if f == forma else 0) for f in ("fecha", "arregala", "bravo", "feliz")), "vai")
G.treme(.80, .867, "olhos.x", .03, passo=.0167, cai=False)               # a tensao antes de soltar
# ---- a carta: salta da mao para perto de quem ve, para no alto e leva a tacada; cede um instante no bastao e sai girando direto para o campo
p, d, a, comp = preso(BATE)
onde = ponto(p, d, 1.72)
xy = fora(BATE, *onde[:2])
ALTO = np.array((xy[0] * C.K + .34, -xy[1] * C.K, rosto(BATE)[3] + onde[2] - .2, -8, 1.0, 1.0))
FIM = np.array((1.016, -3.315, 3.2, 1080, 1.29, .774))
MAO = np.array((0, -2.30, .2, 0, 1.1, 1.1))
SOBE = .58
def carta(t):
    if t <= SOBE:
        k = math.sin(math.pi * min(max((t - SOBE + .12) / .12, 0), 1))      # se encolhe antes de saltar
        return MAO + np.array((0, -.05 * k, 0, 0, .03 * k, -.22 * k))
    if t <= BATE:
        u = (t - SOBE) / (BATE - SOBE)
        e = 1 - (1 - u) ** 2
        v = MAO * (1 - e) + ALTO * e
        v[1] += .25 * math.sin(math.pi * u)
        return v
    if t <= SAI:                                                    # amassada no bastao
        u = (t - BATE) / (SAI - BATE)
        return ALTO + np.array((.14 * u, -.05 * u, .1 * u, 20 * u, -.18 * math.sin(math.pi * (.25 + .5 * u)), .12))
    u = min((t - SAI) / .40, 1)
    e = 1 - (1 - u) ** 1.8
    v0 = ALTO + np.array((.14, -.05, .1, 20, 0, 0))
    v = v0 * (1 - e) + FIM * e
    v[3] = v0[3] + (FIM[3] - v0[3]) * (1 - (1 - u) ** 1.35)
    return v
for j, c in enumerate("x z y gira s sz".split()):
    G.amostra("carta1." + c, 0, DUR, lambda t, j=j: carta(t)[j])
