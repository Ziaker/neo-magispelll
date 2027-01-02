"""Pensando, cabeca pesada: inclina a cabeca para um lado, para o outro, e pensa tanto que o rosto inteiro tomba e desaba em pecas.
Os olhos, em cima do monte, tem a ideia; tudo salta, gira e se monta de novo na cara de quem joga."""
G = Gesto(4.0, laco=True, diz=dict(ciclo=True))
G.k(0, PARADO)
RAD = math.pi / 180
CASA = C.CASA
# o rosto inclina inteiro: {t: graus}, e acompanha com o corpo todo
TOMBA = liso({0: 0, .10: 0, .48: -19, .66: -17, 1.06: 27, 1.24: 25, 1.50: 52, 1.667: 92})
LADO, DESCE, FRENTE = liso({0: 0, .10: 0, .48: -.34, .66: -.32, 1.06: .40, 1.24: .40, 1.667: .62}), liso({0: 0, .10: 0, .28: .10, .48: -.04, .66: -.02, .86: .14, 1.06: -.08, 1.24: -.08, 1.667: .12}), liso({0: 0, .10: 0, .48: .55, .66: .6, 1.06: 1.1, 1.667: .9})
def rigido(peca, t):
    a, (x, y) = TOMBA(t) * RAD, CASA[peca]
    return LADO(t) + x * math.cos(a) - y * math.sin(a), DESCE(t) + x * math.sin(a) + y * math.cos(a), TOMBA(t), FRENTE(t)
# o monte no chao: (x, y, giro), quando cada um solta, e o pulinho ao bater
CHAO = 1.12
MONTE = {"Carvao4": (1.06, CHAO, 200, .22), "Carvao3": (.66, CHAO + .01, 170, .16), "Nariz": (.24, CHAO - .08, 83, .10), "Carvao2": (-.80, CHAO - .15, 30, .24), "Carvao1": (-.42, CHAO - .26, 20, .20),
         "OlhoD": (.92, CHAO - .30, 5, .24), "OlhoE": (.27, CHAO - .49, -8, .34)}
SOLTA = {"Carvao4": 1.55, "Carvao3": 1.57, "Nariz": 1.62, "Carvao2": 1.60, "Carvao1": 1.667, "OlhoD": 1.65, "OlhoE": 1.667}
GRAV, SALTA, MONTA = 15.0, 2.65, 3.05
def queda(peca, t):
    x0, y0, g0, p0 = rigido(peca, SOLTA[peca])
    x1, y1, g1, alto = MONTE[peca]
    T = math.sqrt(max(y1 - y0, .05) * 2 / GRAV)
    s, Q = t - SOLTA[peca], math.sqrt(8 * alto * .6 / GRAV)
    if s < T:
        u = s / T
        return x0 + (x1 - x0) * u * .88, y0 + (y1 - y0) * u * u, g0 + (g1 - g0) * u * .85, p0 * (1 - u) + .3 * u
    u = min((s - T) / Q, 1)                                        # quica uma vez e assenta
    return x0 + (x1 - x0) * (.88 + .12 * u), y1 - 4 * alto * .6 * u * (1 - u), g0 + (g1 - g0) * (.85 + .15 * u), .3
ORDEM = {"Nariz": 0, "Carvao2": .02, "Carvao3": .03, "Carvao1": .05, "Carvao4": .06, "OlhoE": .03, "OlhoD": .045}
def volta(peca, t):
    """Do monte para o rosto: agacha, salta girando em volta do meio, e crava."""
    x0, y0, g0, _ = MONTE[peca]
    hx, hy = CASA[peca]
    u = min(max((t - SALTA - ORDEM[peca]) / (MONTA - SALTA - ORDEM[peca]), 0), 1)
    e = 1 - (1 - u) ** 1.6
    alto = (.45 if peca == "Nariz" else 1.25) * math.sin(u * math.pi) * (1 - u * .35)
    giro = math.sin(u * math.pi) * .42
    gira_ate = 0 if abs(g0) < 60 else 360
    if peca == "Nariz":
        gira_ate = 360
    return x0 + (hx - x0) * e + giro * (-1 if peca == "Nariz" or hy > .1 else 1), y0 + (hy - y0) * e - alto, g0 + (gira_ate - g0) * e, .3 + 2.0 * e
def frente(t):
    return liso({MONTA: 2.3, 3.12: 2.5, 3.34: 2.3, 3.74: -.3, 3.92: 0, 4.0: 0})(t)
ESTICA = liso({0: 0, 2.37: 0, 2.45: .15, 2.52: .12, 2.65: .10, 4.0: 0})       # com a ideia, os olhos se erguem do monte
AGACHA = liso({0: 0, 2.48: 0, 2.61: 1, 2.65: 1, 2.72: 0, 4.0: 0})
for peca in CASA:
    canal = peca[0].lower() + peca[1:]
    def onde(s, peca=peca):
        if s < SOLTA[peca]:
            return rigido(peca, s)
        if s < SALTA:
            x, y, g, p = queda(peca, s)
            y -= ESTICA(s) if "Olho" in peca else 0
            return x * (1 + .10 * AGACHA(s)), CHAO + .14 - (CHAO + .14 - y) * (1 - .30 * AGACHA(s)), g, p
        if s < MONTA:
            return volta(peca, s)
        return (*CASA[peca], 0, frente(s))
    G.trilha(canal, 0, 4.0, lambda s: onde(s)[:3])
    G.amostra(canal + ".y", 0, 4.0, lambda s: onde(s)[3])
# a cara: desconfia de um lado, do outro, e vai fechando de tanto pensar
G.k(.10, "olhoE.fecha 0 olhoD.fecha 0 olhos.bravo 0 olhos.arregala 0"); G.k(.45, "olhoE.fecha .55 olhoD.arregala .25 olhos.bravo .2", "vai"); G.k(.70, "olhoE.fecha .55 olhoD.arregala .25")
G.k(1.02, "olhoE.fecha 0 olhoE.arregala .25 olhoD.fecha .55 olhoD.arregala 0", "vai"); G.k(1.26, "olhoE.fecha 0 olhoE.arregala .25 olhoD.fecha .55 olhos.bravo .2")
G.k(1.48, "olhoE.arregala 0 olhos.fecha .8 olhos.bravo 0", "vai"); G.k(1.60, "olhos.fecha .8 olhos.arregala 0"); G.k(1.68, "olhos.fecha 0 olhos.arregala .6", "sai"); G.k(1.98, "olhos.arregala .6 olhos.fecha 0")
# caidos, um pisca e o outro olha; e vem a ideia
G.k(2.10, "olhos.arregala 0 olhos.fecha .25", "vai"); G.k(2.16, "olhoE.fecha .25 olhoD.fecha .25"); G.k(2.21, "olhoE.fecha 1", "vai"); G.k(2.27, "olhoE.fecha 1"); G.k(2.32, "olhoE.fecha .25 olhoD.fecha .25"); G.k(2.37, "olhos.fecha .25 olhos.arregala 0")
G.k(2.43, "olhos.fecha 0 olhos.arregala .6", "sai"); G.k(2.65, "olhos.arregala .55")
G.k(2.88, "olhos.arregala 0 olhos.bravo 0", "vai"); G.k(3.06, "olhos.bravo .9", "entra"); G.k(3.36, "olhos.bravo .9"); G.k(3.68, "olhos.bravo 0", "vai")
# crava: o rosto todo amassa e volta
G.k(3.03, "corpo.sz 1 corpo.sx 1 corpo.z 0 corpo.gira 0"); G.k(3.08, "corpo.sz .84 corpo.sx 1.13 corpo.z -.16", "entra"); G.k(3.20, "corpo.sz 1.07 corpo.sx .96 corpo.z .08 corpo.gira -7", "vai"); G.k(3.36, "corpo.sz 1 corpo.sx 1 corpo.z 0 corpo.gira 6", "vai"); G.k(3.66, "corpo.z .14 corpo.gira -5", "vai"); G.k(3.90, "corpo.z 0 corpo.gira 0", "vai")
G.folga = liso({0: 1, 1.35: 1, 1.52: 0, 3.02: 0, 3.10: 1, 4.0: 1})
