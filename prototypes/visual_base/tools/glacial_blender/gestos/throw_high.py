"""Lancamento 2, sinuca: o nariz pula do rosto e vira taco. Uma pedra passa giz na ponta, duas fazem o apoio, uma segura o cabo e a outra e a bola branca.
Ele deita a cara na linha do taco, fecha um olho, vaivem, puxa e taca: a pedra bate na quina da carta, a carta sai girando com efeito e a pedra volta sozinha para o sorriso."""
TACA, TOCA, DUR = .967, 1.017, 1.85
G = Gesto(DUR, solta=TOCA, forca=.45, diz=dict(acao=True, contatos=[TACA, TOCA]))
G.solto = {"Nariz": 0, "Carvao1": .25, "Carvao2": .25, "Carvao3": 0, "Carvao4": 0}
RAD, COMP, R = math.pi / 180, 1.24, C.RAIO
curvas = lambda tab: [liso({t: p[i] for t, p in tab.items()}) for i in range(len(next(iter(tab.values()))))]
# o rosto no desenho (y para baixo): {t: (x, y, gira, perto)}
ROSTO = curvas({0: (0, 0, 0, 0), .08: (0, .12, 0, 0), .22: (-.18, -.25, -7, -.1), .36: (-.38, -.04, -11, -.2), .50: (-.38, -.02, -9, -.2), .65: (-.82, .10, 33, .55), .78: (-.83, .10, 33, .55), .90: (-1.02, -.02, 33, .1), .917: (-1.03, -.02, 33, .08),
                TACA: (-.74, .15, 33, .65), 1.05: (-.50, .29, 37, 1.3), 1.20: (-.47, .30, 36, 1.25), 1.42: (.07, -.16, -7, .1), 1.58: (0, .04, 2, 0), 1.75: (0, 0, 0, 0), DUR: (0, 0, 0, 0)})
def rosto(t):
    return [f(t) for f in ROSTO]
def fora(t, x, y):
    """do rosto para a tela"""
    bx, by, a, _ = rosto(t)
    c, s = math.cos(a * RAD), math.sin(a * RAD)
    return np.array((bx + x * c - y * s, by + x * s + y * c))
def dentro(t, p):
    """da tela para o rosto"""
    bx, by, a, _ = rosto(t)
    c, s = math.cos(a * RAD), math.sin(a * RAD)
    x, y = p[0] - bx, p[1] - by
    return x * c + y * s, -x * s + y * c
G.k(0, PARADO)
for c, f in (("x", lambda t: rosto(t)[0] * C.K), ("z", lambda t: -rosto(t)[1] * C.K), ("gira", lambda t: rosto(t)[2]), ("y", lambda t: rosto(t)[3])):
    G.amostra("corpo." + c, 0, DUR, f)
# ---- a mesa: bola e carta
MIRA = np.array((math.cos(33 * RAD), math.sin(33 * RAD)))
BOLA = np.array((.36, .46))
CARTA = BOLA + MIRA * 1.18
PERTO = .65
BATE = CARTA - MIRA * (.34 + R)                                   # onde a bola para na quina da carta
# ---- o taco, pelo meio, no rosto: {t: (x, y, gira, comprimento, grossura)}
LINHA = -.33
def meio(ponta, comp):                                             # meio do taco que poe a ponta neste x
    return ponta - COMP * comp / 2
na_bola = dentro(TACA, BOLA - MIRA * (R + .03))
T = {0: (0, .22, 0, 1, 1), .08: (0, .26, 0, .90, 1.06), .23: (.06, -1.30, 150, 1.15, .9), .37: (meio(.84, 1.5), LINHA, 270, 1.5, .68), .60: (meio(.84, 1.5), LINHA, 270, 1.5, .68),
     .66: (meio(.92, 1.5), LINHA, 270, 1.5, .68), .72: (meio(.64, 1.5), LINHA, 270, 1.5, .68), .78: (meio(.92, 1.5), LINHA, 270, 1.5, .68), .90: (meio(.40, 1.5), LINHA, 270, 1.5, .68), .917: (meio(.39, 1.5), LINHA, 270, 1.5, .68),
     TACA: (meio(na_bola[0], 1.5), na_bola[1], 270, 1.5, .66), 1.033: (meio(1.02, 1.5), LINHA, 270, 1.5, .66), 1.20: (meio(.99, 1.5), LINHA, 270, 1.5, .68),
     1.33: (.10, -1.15, 120, 1.12, .9), 1.46: (0, .22, 0, 1, 1), 1.52: (0, .25, 0, .94, 1.04), 1.62: (0, .22, 0, 1, 1), DUR: (0, .22, 0, 1, 1)}
TACO = curvas(T)
def taco(t):
    mx, my, g, comp, w = (f(t) for f in TACO)
    return mx + math.sin(g * RAD) * COMP * comp / 2, my - math.cos(g * RAD) * COMP * comp / 2, g, comp, w     # a base, que e por onde o osso gira
G.trilha("nariz", 0, DUR, lambda t: taco(t)[:3])
G.amostra("nariz.y", 0, DUR, liso({0: 0, .08: 0, .14: -.35, .24: -.35, .32: 0, DUR: 0}))      # roda por tras dos olhos
G.amostra("nariz.sz", 0, DUR, lambda t: taco(t)[3]); G.amostra("nariz.sx", 0, DUR, lambda t: taco(t)[4])
# ---- as pedras
CASA = {i: np.array(C.CASA["Carvao%d" % i]) for i in (1, 2, 3, 4)}
passo = lambda t, a, b: (lambda u: u * u * (3 - 2 * u))(min(max((t - a) / (b - a), 0), 1))
def cabo(t):                                                       # segura o cabo e anda com ele
    w = passo(t, .22, .38) * (1 - passo(t, 1.20, 1.40))
    q = np.array((taco(t)[0] + .24, LINHA + .30))
    return (*(CASA[1] * (1 - w) + q * w), 0)
G.trilha("carvao1", 0, DUR, cabo)
c2 = curvas({0: tuple(CASA[2]), .24: tuple(CASA[2]), .40: (-.10, -.08), 1.20: (-.10, -.08), 1.42: tuple(CASA[2]), DUR: tuple(CASA[2])})
G.trilha("carvao2", 0, DUR, lambda t: (c2[0](t), c2[1](t), 0))
# o giz: esfrega a ponta do taco, e depois vem ser o apoio da frente
c3 = curvas({0: tuple(CASA[3]), .24: tuple(CASA[3]), .36: (1.00, -.52), .42: (.96, -.12), .48: (1.00, -.54), .54: (.94, -.14), .63: (.22, -.115), 1.20: (.22, -.115), 1.42: tuple(CASA[3]), DUR: tuple(CASA[3])})
g3 = liso({0: 0, .36: 0, .42: 70, .48: 0, .54: 70, .63: 0, DUR: 0})
G.trilha("carvao3", 0, DUR, lambda t: (c3[0](t), c3[1](t), g3(t)))
def bola(t):
    """(x, y, giro, perto) na tela"""
    if t <= .13:
        return (*fora(t, *CASA[4]), 0, rosto(t)[3])
    if t <= .34:                                                   # pula para a mesa
        u = (t - .13) / .21
        p = fora(.13, *CASA[4]) * (1 - u) + BOLA * u
        return p[0] + 4 * .22 * u * (1 - u), p[1] - 4 * .42 * u * (1 - u), 200 * u, PERTO * u
    if t <= TACA:                                                  # quica de leve e espera
        u = min((t - .34) / .12, 1)
        return BOLA[0], BOLA[1] - 4 * .08 * u * (1 - u), 200, PERTO
    if t <= TOCA:
        u = (t - TACA) / (TOCA - TACA)
        return (*(BOLA * (1 - u) + BATE * u), 200 + 120 * u, PERTO + .2 * u)
    u = min((t - TOCA) / .46, 1)                                    # da batida salta por cima do taco e volta para o sorriso
    e = u * u * (3 - 2 * u)
    p = BATE * (1 - e) + fora(t, *CASA[4]) * e
    return p[0] + 4 * .16 * u * (1 - u), p[1] - 4 * .80 * u * (1 - u), 320 + 400 * e, (PERTO + .2) * (1 - e) + rosto(t)[3] * e
def bola_dentro(t):
    x, y, g, _ = bola(t)
    return (*dentro(t, (x, y)), g if t < TOCA + .46 else 0)
G.trilha("carvao4", 0, DUR, bola_dentro)
G.amostra("carvao4.y", 0, DUR, lambda t: bola(t)[3] - rosto(t)[3])
# ---- a cara: acompanha o taco no ar, confere a ponta, fecha um olho e mira
G.k(.08, "olhos.z -.05 olhos.fecha .3 olhos.arregala 0 olhos.bravo 0", "vai"); G.k(.20, "olhos.z .05 olhos.fecha 0 olhos.arregala .8", "sai"); G.k(.36, "olhos.arregala .1 olhos.z 0 olhos.x .07 olhos.bravo .3", "vai"); G.k(.52, "olhos.x .08 olhos.bravo .3 olhos.arregala .1 olhos.fecha 0")
G.k(.64, "olhoE.fecha 1 olhoE.bravo 0 olhoE.arregala 0 olhoD.fecha 0 olhoD.arregala .15 olhoD.bravo .8 olhos.x .04", "vai"); G.k(.95, "olhoE.fecha 1 olhoD.bravo 1 olhoD.arregala .15 olhos.x .04")
G.k(1.05, "olhoE.fecha 0 olhoD.fecha 0 olhos.bravo 0 olhos.arregala .4 olhos.x .08 olhos.z .08", "sai"); G.k(1.20, "olhos.arregala .3 olhos.fecha 0 olhos.x .08 olhos.z .08"); G.k(1.44, "olhos.arregala 0 olhos.x 0 olhos.z 0 olhos.fecha 1", "vai"); G.k(1.56, "olhos.fecha 1"); G.k(1.74, "olhos.fecha 0", "vai")
# ---- a carta: sai da mao, deita na mesa e espera; a batida na quina faz ela rodar
ESPERA = np.array((CARTA[0] * C.K, -CARTA[1] * C.K, PERTO + .2, 24, 1.0, .74))
FIM = np.array((1.016, -3.315, 3.2, 720, 1.29, .774))
def carta(t):
    if t <= .42:
        u = min(max((t - .06) / .36, 0), 1)
        e = u * u * (3 - 2 * u)
        v = np.array((0, -2.30, .2, 0, 1.1, 1.1)) * (1 - e) + ESPERA * e
        v[1] += 4 * .35 * u * (1 - u)
        return v
    if t <= TOCA:
        return ESPERA
    u = min((t - TOCA) / .40, 1)
    e = 1 - (1 - u) ** 1.7
    v = ESPERA * (1 - e) + FIM * e
    v[0] += .34 * math.sin(math.pi * u)               # a curva do efeito
    v[3] = ESPERA[3] + (FIM[3] - ESPERA[3]) * (1 - (1 - u) ** 1.7)
    return v
for j, c in enumerate("x z y gira s sz".split()):
    G.amostra("carta1." + c, 0, DUR, lambda t, j=j: carta(t)[j])
G.folga = liso({0: .6, .25: 1, .55: 1, .70: .35, 1.0: .35, 1.2: .8, 1.5: 1, DUR: 1})
