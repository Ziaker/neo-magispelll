"""Destruição de Reforço (K do Mago). Três materiais: pólvora, enxame, arco e flecha.
Quadros conferidos: 245-251 o K é riscado e vira bola; 252 estoura em estrela; 255-266 a espiral abre e gira em roda de sete;
266-277 saem um a um; 275, 277, 279, 281, 283, 285 batem (um a cada 2 quadros); 287 o último, estrela grande; 290-308 três pedaços sobem, giram e se desfazem."""
from kit import *
NAMES = {"a": "Pavio e pólvora", "b": "Enxame", "c": "Cordas de arco"}
F = 1 / 30
SAI = [266.3, 268.4, 270.0, 271.8, 273.6, 275.2, 276.6]     # quadro em que cada míssil larga a roda
BATE = [275, 277, 279, 281, 283, 285, 287]                  # quadro em que cada um chega
LADO = [-.35, .35, .15, .3, -.35, .35, .2]


# ---------------------------------------------------------------- comum
def sala(r, x, wet=.16, tau=.05, rabo=.12):
    """Cômodo pequeno: poucas reflexões cedo e um rabo curto, diferentes em cada ouvido."""
    x = x if x.ndim == 2 else np.stack([x, x], 1); n = n_of(rabo); x = np.concatenate([x, np.zeros((n, 2))]); y = x.copy()
    for c in (0, 1):
        m = n_of(tau * 5); ir = bp(r.standard_normal(m), 260, 5200) * np.exp(-np.arange(m) / SR / tau) * .05
        for _ in range(7):
            k = n_of(r.uniform(.003, .024)); ir[k] += r.uniform(.3, .8) * r.choice([-1, 1]) * np.exp(-k / SR / .016)
        ir /= np.sqrt((ir ** 2).sum()); y[:, c] += wet * signal.fftconvolve(x[:, c], ir)[:len(x)]
    return y


def lado(x, p):
    """p de -1 (esquerda) a 1 (direita), pode ser curva."""
    a = (np.clip(p, -1, 1) + 1) * np.pi / 4; return np.stack([x * np.cos(a), x * np.sin(a)], 1) * 1.3


def poe(y, x, at):
    """Soma x (mono ou estéreo) em y a partir de at segundos."""
    k = n_of(max(at, 0)); m = min(len(x), len(y) - k)
    if m > 0: y[k:k + m] += x[:m]


def lento(r, n, f):
    """Ruído lento com desvio 1: nada na mão é constante."""
    x = lp(r.standard_normal(n + SR // 2), f)[SR // 2:]; return x / (x.std() + 1e-9)


def estalos(r, sec, taxa, freqs, tau, aspereza=.5, peso=1.6, rabo=.05, teto=5.):
    """Fraturas soltas: chegam em horas irregulares (taxa por segundo, curva), de tamanhos muito desiguais,
    e cada uma faz soar um pedaço diferente do material (freqs, com queda tau)."""
    base = freqs[0]; freqs = [f * r.uniform(.82, 1.22) for f in freqs for _ in range(4)]              # nenhum pedaço é igual ao outro
    n = n_of(sec + rabo); t = np.arange(n) / SR; lam = np.maximum(smooth(t, taxa), 0) * (t < sec)
    ev = np.flatnonzero(r.random(n) < lam / SR); cl = r.integers(0, len(freqs), len(ev)); am = np.minimum(r.pareto(peso, len(ev)) + .15, teto)
    y = np.zeros(n)
    for i, f in enumerate(freqs):
        q = tau * (base / f) ** .5; m = n_of(q * 7); g = np.arange(m) / SR
        grao = ((1 - aspereza) * np.sin(2 * np.pi * f * g + r.uniform(0, 6.28)) + aspereza * 1.3 * bp(r.standard_normal(m), f * .6, f * 1.7)) * np.exp(-g / q) * (1 - np.exp(-g / .00012))
        imp = np.zeros(n); e = ev[cl == i]; np.add.at(imp, e, am[cl == i] * r.choice([-1, 1], len(e))); y += signal.fftconvolve(imp, grao)[:n]
    return y


def camadas(r, sec, faixas):
    """Estouro: cada faixa morre no seu tempo, os agudos primeiro. faixas: (lo, hi, tau, peso)."""
    n = n_of(sec); return sum(p * bp(r.standard_normal(n), lo, hi) / np.sqrt((hi - lo) / 12000) * env_ad(n, .0004, tau) for lo, hi, tau, p in faixas)


def segura(x, k=.55):
    """Apara as pontas: as batidas pequenas nunca passam da grande."""
    m = k * np.abs(x).max(); return m * np.tanh(x / m)


def golpe(f0, f1, tau, sec):
    t = np.arange(n_of(sec)) / SR
    return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t / (tau * .35))) / SR) * np.exp(-t / tau) * (1 - np.exp(-t / .0012))


def recolhe(y, resto=.45):
    """O voo manda até a primeira batida; depois fica por baixo, abre espaço em cada batida e some antes da última."""
    t = np.arange(len(y)) / SR; h = [(b - SAI[0]) * F for b in BATE]
    g = smooth(t, [(0, 1), (h[0] - .07, 1), (h[0], resto), (h[5], resto * .8), (h[6] - .045, .25), (h[6] - .012, 0), (len(y) / SR, 0)])
    for b in h[:6]: g = g * (1 - .6 * np.exp(-((t - b - .012) / .016) ** 2))
    return y * np.maximum(g, 0)[:, None]


# ---------------------------------------------------------------- a: pólvora
def chiado(r, t, fc, env, cuspe=.6):
    """Pólvora queimando: jato de ar áspero que cospe; a queima falha e volta muitas vezes por segundo."""
    n = len(t); fc = np.broadcast_to(fc, n)
    jato = .8 * glide(pink(n), fc, 1.1) + .6 * glide(noise(n), fc * 2.1, 1.3) + .5 * glide(pink(n), fc * .42, 1.2)
    falha = np.exp(cuspe * .55 * lento(r, n, 90)) * (1 + .3 * np.clip(lento(r, n, 15), -2, 2))
    return jato / jato.std() * falha * np.maximum(smooth(t, env), 0)


def traque(r, w=1., tubo=900., sec=.16):
    """Bombinha: onda de choque (sobe e afunda em menos de 1 ms), canudo de papel e o chão logo embaixo."""
    n = n_of(sec); t = np.arange(n) / SR; T0 = .00042 * w
    x = 2.6 * (1 - t / T0) * np.exp(-t / T0) + camadas(r, sec, [(2600, 9500, .004 * w, 1.), (900, 3200, .010 * w, 1.1), (320, 1100, .017 * w, .9)])
    x += .8 * modal(tubo, [1., 2.1, 3.3], .012 * w, sec=sec) + .3 * golpe(380 / w, 220 / w, .012 * w, sec)
    k = n_of(.0021 * w); y = x.copy(); y[k:] -= .45 * lp(x, 3000)[:-k]; return np.tanh(y * 1.1)


def a():
    r = seed(101); t = T(.34)                                                # papel amassado na mão: dobra, estala, aperta
    x = .9 * even(estalos(r, .27, [(0, 60), (.08, 260), (.18, 900), (.215, 200), (.27, 20)], [880, 1400, 2150, 3200, 4500, 6000], .0045, .55, 1.5, .07))
    x += .42 * fit(even(glide(pink(len(t)), smooth(t, [(0, 1400), (.2, 3600), (.34, 2400)]), 1.) * alive(len(t), 45, .9) * smooth(t, [(0, 0), (.06, .35), (.16, 1), (.215, .3), (.34, 0)])), len(x))
    poe(x, .28 * golpe(240, 160, .02, .12), .165); yield 245, "amassa", sala(r, x, .12, .03, .06), .02, -18.5

    r = seed(102); n = n_of(.5); t = np.arange(n) / SR                       # a pólvora solta pega fogo: fuuum e faíscas
    x = (camadas(r, .5, [(420, 1500, .042, 1.), (1300, 4200, .034, 1.1)]) + .8 * glide(pink(n), smooth(t, [(0, 3200), (.12, 900), (.5, 500)]), 1.2) * np.exp(-t / .045)) * (1 - np.exp(-t / .009)) + .35 * golpe(300, 140, .035, .5)
    x = even(x) + .5 * fit(even(estalos(r, .36, [(0, 0), (.01, 420), (.08, 240), (.2, 60), (.36, 0)], [2100, 3100, 4400, 6000], .0022, .7, 1.7, teto=1.2)), n) * np.exp(-t / .05)
    yield 252, "estoura", sala(r, x, .16, .045), 0, -16.5

    r = seed(103); d = .80; t = T(d); n = len(t)                             # a roda de fogo: sete jatos passam um depois do outro
    giro = smooth(t, [(0, 5), (.16, 15), (.34, 11.5), (d, 8.)]); ph = np.cumsum(giro) / SR
    alt = np.array([1., .62, .9, .5, .8, .58, .72]); k = np.floor(ph).astype(int) % 7; u = ph % 1
    passa = .20 + np.interp(u, [0, .35, 1], [0, 1, 0]) ** 2 * alt[k]
    x = chiado(r, t, 1900 * smooth(t, [(0, .55), (.2, 1.2), (d, .9)]) * (.72 + .6 * passa), [(0, 0), (.05, .5), (.2, 1), (.36, .9), (.46, .3), (.6, .06), (d, 0)], .6) * passa
    x = lp(hp(x, 850), 9000, 1) + .16 * fit(estalos(r, d - .1, [(0, 30), (.2, 130), (.4, 60), (.55, 0), (d, 0)], [2300, 3200, 4500, 6200], .002, .7, 1.8, teto=2.), n)
    yield 255, "roda", sala(r, lado(even(x), .25 + .35 * np.sin(2 * np.pi * ph / 7)), .1, .04, .08), .04, -18.5

    r = seed(104); t0 = SAI[0]; y = np.zeros((n_of(.78), 2))                 # sete foguetinhos: cospem na saída e assobiam rachado até o alvo
    for i, (s, b) in enumerate(zip(SAI, BATE)):
        d = (b - s) * F + .015; t = T(d); n = len(t); f = 1500 * [1., 1.32, .86, 1.5, 1.14, 1.72, 1.02][i]
        sobe = smooth(t, [(0, .55), (.06, 1.25), (d * .6, 1.08), (d, .8)]); ronco = 1 + .055 * lento(r, n, 85) + .025 * lento(r, n, 11)
        p = 2 * np.pi * np.cumsum(f * sobe * ronco) / SR; e = [(0, 0), (.006, 1), (.05, .5), (.10, .85), (d * .6, .4), (d, 0)]
        apito = (np.sin(p) + .5 * np.sin(2 * p + 1) + .22 * np.sin(3 * p)) * smooth(t, e) * np.exp(.45 * lento(r, n, 120))
        x = .60 * apito + .42 * chiado(r, t, f * 1.5 * sobe, e, .8); poe(x, 1.5 * camadas(r, .06, [(500, 3200, .012, 1.)]), 0.)
        poe(y, lado(x, LADO[i] * np.linspace(1, .1, n)) * (.75 + .06 * i), (s - t0) * F)
    yield 266, "voam", sala(r, recolhe(y), .12, .04, .08), 0, -19.

    r = seed(105); y = np.zeros((n_of(.60), 2))                              # a fieira de bombinhas, cada uma de um tamanho
    for i in range(6): poe(y, lado(traque(r, [.72, 1.05, .82, 1.25, .9, 1.4][i], [1250, 820, 1080, 700, 960, 610][i]), LADO[i] * .6) * [.62, .74, .7, .86, .8, 1.][i], (BATE[i] - 275) * F + r.uniform(-.006, .006) + .006)
    yield 275, "rajada", sala(r, segura(y), .16, .04), .006, -17.

    r = seed(106); n = n_of(.95); t = np.arange(n) / SR                      # o bombão: pancada, rasgo de ar, faíscas que apagam
    x = 3. * (1 - t / .0011) * np.exp(-t / .0011) + camadas(r, .95, [(2800, 9000, .014, .9), (900, 3200, .042, 1.5), (280, 1000, .080, 1.3), (110, 320, .07, .5)]) + 1.2 * golpe(200, 74, .065, .95)
    for at, g in ((.013, .5), (.031, .36), (.052, .24)): k = n_of(at); x[k:] += g * lp(x, 2400)[:-k]
    x = np.tanh(even(x) * 1.5) + .13 * fit(even(estalos(r, .62, [(0, 0), (.08, 420), (.25, 300), (.45, 120), (.62, 30)], [1900, 2900, 4300, 6200], .0024, .7, 1.7, teto=1.1)), n) * smooth(t, [(0, 0), (.1, 1), (.62, .25), (.95, 0)])
    yield 287, "explode", sala(r, x, .2, .06, .1), 0, -12.5

    r = seed(107); y = np.zeros((n_of(.66), 2)); t = T(.52); n = len(t)      # três pedaços de papel tremulam no ar e se desfazem no chão
    for i, (v, f, p) in enumerate([(13, 900, -.5), (19, 1600, 0), (16, 1200, .5)]):
        ph = np.cumsum(v * smooth(t, [(0, 1.5), (.25, .9), (.52, 1.2)])) / SR + .3 * i
        bate = np.abs(np.sin(np.pi * ph)) ** 3 * np.exp(.3 * lento(r, n, 12))
        x = glide(pink(n), f * (.7 + .8 * bate), 1.3) * bate * smooth(t, [(0, 0), (.06, 1), (.25, .6), (.40, .7), (.52, 0)]); poe(y, lado(x, p), .0 + .012 * i)
    c = estalos(r, .52, [(0, 160), (.08, 70), (.28, 60), (.40, 420), (.52, 60)], [700, 1100, 1700, 2500], .005, .6, 1.5, teto=1.8)
    poe(y, lado(.6 * c / np.abs(c).max(), .1), 0.); y = lp(hp(y.T, 480, 1), 3600, 1).T; yield 291, "pedacos", sala(r, y, .1, .03, .05), .02, -20.


# ---------------------------------------------------------------- b: enxame
def asa(r, t, f0, env, sopro=1., corpo=1., q=5.5):
    """Inseto voando: cada batida de asa (ida e volta desiguais) solta um tufo de ar áspero; o corpo ronca junto.
    A batida nunca é exata e cada parcial do ronco vive por conta própria, por isso não vira zumbido de máquina."""
    n = len(t); f = np.broadcast_to(f0, n) * (1 + .028 * np.clip(lento(r, n, 14), -2, 2) + .022 * np.clip(lento(r, n, 75), -2, 2))
    p = 2 * np.pi * np.cumsum(f) / SR; gate = np.exp(q * (np.cos(p) - 1)) + .55 * np.exp(q * 1.4 * (np.cos(p + 2.6) - 1))
    gate *= np.exp(.35 * lento(r, n, 110)); ar = bp(r.standard_normal(n), 900, 7500); ar = ar / ar.std() * gate
    tufo = bp(r.standard_normal(n), 350, 1500); tufo = tufo / tufo.std() * gate
    m = float(np.mean(f)); y = np.zeros(n)
    for h in range(1, int(5200 / m) + 1):
        g = 1 / (1 + ((h * m - 520) / 420) ** 2) + .55 / (1 + ((h * m - 1500) / 500) ** 2) + .25 / (1 + ((h * m - 2800) / 700) ** 2)
        y += g * np.sin(h * p + r.uniform(0, 6.28)) * np.exp(.4 * lento(r, n, 22))
    return (.55 * sopro * ar + .6 * sopro * tufo + .5 * corpo * y) * np.maximum(smooth(t, env), 0)


CASCA = [1., 1.83, 2.71, 4.4]
def casca(r, f, tau, sec=.12, duro=.5):
    """Casca de inseto: placa oca e seca, quase sem soar, com o estalo na frente."""
    n = n_of(sec); return normalize(modal(f, CASCA, tau, [1, .8, .6, .4], sec=sec, damp=.5, hit=.0002)) + duro * camadas(r, sec, [(1800, 7000, .003, 1.), (600, 1800, .006, .8)])[:n]


def b():
    r = seed(201); t = T(.36); n = len(t)                                    # a casa de marimbondo apertada: seca, oca, e lá dentro alguém acorda
    x = even(estalos(r, .25, [(0, 60), (.1, 300), (.17, 700), (.215, 120), (.25, 0)], [1300, 1900, 2800, 3900, 5200], .005, .35, 1.35, .11, teto=3.))
    x += .35 * fit(even(estalos(r, .22, [(0, 30), (.15, 260), (.22, 0)], [480, 720], .012, .2, 1.5, .1)), len(x))
    dentro = asa(r, t, 265 * smooth(t, [(0, .55), (.19, 1.3), (.36, 1.3)]), [(0, 0), (.08, .2), (.17, 1), (.22, .3), (.36, 0)])
    yield 245, "amassa", sala(r, x + .32 * fit(lp(even(dentro), 1600), len(x)), .1, .03, .05), .02, -18.5

    r = seed(202); n = n_of(.48); t = np.arange(n) / SR                      # a casa racha e o enxame sai de uma vez
    x = np.zeros(n); [poe(x, casca(r, f, .010) * g, at) for at, f, g in ((0, 980, 1.1), (.012, 1450, .8), (.026, 1180, .6), (.045, 1720, .4))]
    sai = sum(asa(r, t, f * smooth(t, [(0, .7), (.04, 1.35), (.48, .9)]), [(0, 0), (.03, 1), (.08, .4), (.16, .08), (.48, 0)], 1.) for f in (205, 268))
    yield 252, "estoura", sala(r, 1.3 * x + .25 * golpe(330, 210, .018, .48) + .42 * even(hp(sai, 380)), .14, .04), 0, -16.5

    r = seed(203); d = .82; t = T(d); n = len(t); y = np.zeros((n, 2))       # sete insetos rodando: cada um passa perto e se afasta
    volta = np.cumsum(smooth(t, [(0, .9), (.16, 2.3), (.34, 1.75), (d, 1.3)])) / SR
    for i, f in enumerate([118, 139, 126, 158, 133, 171, 110]):
        a_ = 2 * np.pi * (volta + i / 7); perto = .5 + .5 * np.cos(a_); fim = .34 + .048 * i
        x = asa(r, t, f * (1 - .07 * np.sin(a_)) * smooth(t, [(0, .75), (.2, 1.1), (d, 1.)]), [(0, 0), (.08, .6), (.22, 1), (fim, .9), (min(fim + .09, d), 0)] + ([(d, 0)] if fim + .09 < d else []), .32 + .2 * (i % 2), 1.4, 3.)
        poe(y, lado(x * (.05 + perto ** 7) * [1., .5, .75, .45, .95, .6, .5][i], .2 + .5 * np.sin(a_)), 0)
    yield 255, "roda", sala(r, lp(y.T, 3200, 1).T * smooth(t, [(0, 1), (.36, 1), (.50, .6), (d, .2)])[:, None], .08, .04, .06), .04, -19.5

    r = seed(204); y = np.zeros((n_of(.78), 2))                              # sete mergulhos: a asa acelera na largada e o som cai ao passar
    for i, (s, b_) in enumerate(zip(SAI, BATE)):
        d = (b_ - s) * F + .012; t = T(d); n = len(t); f = 400 * [1., 1.2, .86, 1.34, 1.1, 1.5, .8][i]
        x = asa(r, t, f * smooth(t, [(0, .7), (.07, 1.3), (.13, .95), (d, .62)]), [(0, 0), (.02, .3), (.075, 1), (.13, .35), (d * .8, .12), (d, 0)], .8, 1.2, 4.)
        poe(y, lado(x + .5 * x.std() * even(glide(pink(n), smooth(t, [(0, 700), (.08, 2600), (d, 1000)]), 1.6)) * smooth(t, [(0, 0), (.08, .7), (.15, .2), (d, 0)]), LADO[i] * np.linspace(1.4, .2, n)) * (.8 + .05 * i), (s - SAI[0]) * F)
    yield 266, "voam", sala(r, recolhe(y), .1, .04, .06), 0, -19.

    r = seed(205); y = np.zeros((n_of(.58), 2))                              # ferroadas: entra a ponta, a asa trava
    for i in range(6):
        n = n_of(.15); t = np.arange(n) / SR; f = [2250, 1800, 2600, 1560, 2080, 1380][i]
        x = .9 * normalize(modal(f, [1., 2.32, 3.9], .007, sec=.15, hit=.0002)) + .8 * camadas(r, .15, [(2500, 8000, .004, 1.3), (900, 2600, .010, 1.)]) + .6 * golpe(.2 * f, .11 * f, .014, .15)
        x += .28 * asa(r, t, .2 * f * np.exp(-t / .05) + 90, [(0, 0), (.008, 1), (.03, .6), (.075, 0), (.15, 0)], 1.2)
        poe(y, lado(x, LADO[i] * .6) * [.66, .78, .72, .88, .84, 1.][i], (BATE[i] - 275) * F + r.uniform(-.006, .006) + .006)
    yield 275, "rajada", sala(r, segura(y), .13, .035), .006, -17.5

    r = seed(206); n = n_of(.85); t = np.arange(n) / SR; x = np.zeros(n)     # a casca grande quebra: um estalo fundo, a rachadura corre, o enxame espirra
    for at, f, g, q in ((0, 480, 1.5, .026), (.007, 860, 1.1, .018), (.019, 640, .9, .020), (.033, 1250, .8, .012), (.058, 1020, .6, .012), (.088, 1650, .5, .009), (.125, 1380, .34, .009)): poe(x, casca(r, f, q, .22, .8) * g, at)
    x += .9 * golpe(220, 92, .045, .85) + .6 * fit(even(estalos(r, .24, [(0, 0), (.02, 700), (.1, 260), (.24, 20)], [1400, 2200, 3200, 4600], .004, .4, 1.4, teto=3.)), n)
    foge = sum(asa(r, t, f * smooth(t, [(0, .8), (.1, 1.3), (.85, .95)]), [(0, 0), (.05, .9), (.16, .6), (.42, .2), (.7, 0), (.85, 0)], 1.3) for f in (142, 176, 231))
    yield 287, "explode", sala(r, np.tanh(x * .9) + .07 * even(foge), .17, .05, .1), 0, -12.5

    r = seed(207); y = np.zeros((n_of(.62), 2)); t = T(.56); n = len(t)      # três lascas de casca giram no ar (asa dura, seca) e se esfarelam antes de cair
    for i, (v, f, p) in enumerate([(34, 760, -.5), (47, 1150, 0), (40, 930, .5)]):
        ph = 2 * np.pi * np.cumsum(v * smooth(t, [(0, 1.5), (.3, .85), (.56, .7)]) * (1 + .12 * lento(r, n, 15))) / SR; g = (.12 + np.exp(2.6 * (np.cos(ph) - 1))) * np.exp(.35 * lento(r, n, 60))
        q = bp(r.standard_normal(n), f, f * 3.2); poe(y, lado(q / q.std() * g * smooth(t, [(0, 0), (.05, 1), (.2, .6), (.36, .25), (.46, 0), (.56, 0)]), p), .01 * i)
    c = estalos(r, .55, [(0, 20), (.28, 40), (.37, 260), (.45, 800), (.50, 420), (.55, 0)], [1250, 1750, 2500, 3600], .005, .3, 1.5, teto=2.2); poe(y, lado(.85 * even(c), .1), 0.)   # a casca seca vira farelo (301 a 307)
    yield 291, "pedacos", sala(r, y, .1, .03, .05), .02, -20.


# ---------------------------------------------------------------- c: arco e flecha
def range_(r, sec, ritmo, env, corpo=(255, 450, 760, 1210, 1900, 2900), rouco=.25):
    """Madeira vergando: gruda e solta, gruda e solta; cada soltura bate no corpo da madeira. ritmo em solturas por segundo."""
    n = n_of(sec + .06); t = np.arange(n) / SR; ts = []; u = 0.
    while u < sec: ts.append(u); u += r.lognormal(0, rouco) / max(float(np.interp(u, *zip(*ritmo))), 8)
    imp = np.zeros(n); [imp.__setitem__(n_of(a) % n, r.uniform(.45, 1.)) for a in ts]
    m = n_of(.06); g = np.arange(m) / SR; ir = sum(np.sin(2 * np.pi * f * g + .9 * i) * np.exp(-g / (.011 * (corpo[0] / f) ** .45)) * (1. / (1 + .35 * i)) for i, f in enumerate(corpo))
    seco = lp(imp, 5200); atrito = bp(r.standard_normal(n), 900, 5000) * np.minimum(lp(imp, 90) / (np.abs(lp(imp, 90)).max() + 1e-9), 1)
    return (normalize(signal.fftconvolve(seco, ir)[:n]) + .5 * normalize(atrito)) * np.maximum(smooth(t, env), 0)


def corda(r, f, tau, sec, tap=.7, ar=.5):
    """Corda de arco solta: pancada na madeira, corda grossa e abafada que afrouxa, e um sopro."""
    n = n_of(sec); t = np.arange(n) / SR; fr = f * (1 + .06 * np.exp(-t / .03)); p = 2 * np.pi * np.cumsum(fr) / SR
    x = sum(np.sin(h * p * (1 + .0007 * h * h) + r.uniform(0, 6.28)) * np.sin(np.pi * h * .23) / h ** .42 * np.exp(-t / (tau / (1 + .22 * h))) for h in range(1, 22) if h * f < 9000)
    return normalize(x * (1 - np.exp(-t / .0008))) + tap * fit(normalize(modal(f * 3.4 + 260, [1., 2.57, 4.3], .014, sec=min(sec, .12))), n) + ar * camadas(r, sec, [(700, 4200, .018, 1.)])


def crava(r, f, w=1., sec=.2):
    """Flecha entrando na tábua: toque seco da ponta, a tábua responde, a haste treme e para."""
    n = n_of(sec); t = np.arange(n) / SR
    tabua = normalize(modal(f, [1., 1.71, 2.57, 3.9, 5.2], .024 * w, [1., .7, .6, .35, .2], sec=sec, damp=.5, hit=.0005))
    haste = np.sin(2 * np.pi * f * 1.9 * t) * (.5 + .5 * np.cos(2 * np.pi * 58 / w * t)) * np.exp(-t / .035)
    return tabua + .7 * camadas(r, sec, [(1500, 6500, .0035, 1.), (400, 1500, .010, .9)]) + .28 * haste * (1 - np.exp(-t / .006)) + .5 * golpe(260 / w, 150 / w, .018 * w, sec)


def c():
    r = seed(301); x = range_(r, .28, [(0, 38), (.12, 70), (.2, 165), (.28, 200)], [(0, 0), (.03, .45), (.12, .7), (.19, 1), (.222, .15), (.34, 0)])   # o arco verga e range, cada vez mais depressa
    t = np.arange(len(x)) / SR; x += .35 * even(pull(t, 260, 620, [(0, 0), (.1, .4), (.19, 1), (.222, .1), (t[-1], 0)], 9., .5))
    yield 245, "amassa", sala(r, x, .1, .03, .05), .02, -18.5

    r = seed(302); x = fade_out(corda(r, 131, .070, .5, 1.5, .9) + .6 * fit(fade_out(corda(r, 197, .05, .3, .5, 0), .12), n_of(.5)) + .4 * golpe(210, 120, .035, .5), .25)                                       # a corda grande solta
    yield 252, "estoura", sala(r, x, .15, .045), 0, -16.

    r = seed(303); d = .80; t = T(d); n = len(t)                             # sete flechas em roda: as penas zunem, as varas se tocam
    ph = np.cumsum(smooth(t, [(0, 5), (.16, 15), (.34, 11.5), (d, 8.)])) / SR; u = ph % 1; passa = .28 + .9 * np.sin(np.pi * u) ** 2 * np.array([1., .7, .9, .6, .85, .65, .78])[np.floor(ph).astype(int) % 7]
    e = smooth(t, [(0, 0), (.06, .6), (.2, 1), (.36, .9), (.46, .4), (.6, .15), (d, 0)]); pena = .6 + .4 * np.sin(2 * np.pi * np.cumsum(62 * (1 + .1 * lento(r, n, 10))) / SR)
    x = even(glide(pink(n), 900 * (.7 + .7 * passa), 2.2) + 1.1 * glide(pink(n), 2600 * (.7 + .5 * passa), 1.6) * pena) * passa ** 1.5 * e * .5; y = lado(x, .2 + .35 * np.sin(2 * np.pi * ph / 7))
    for k in range(1, int(ph[-1])):                                          # cada passagem toca a vizinha, às vezes duas vezes
        at = np.searchsorted(ph, k) / SR
        for j in range(r.integers(1, 4)):
            f = [1380, 1720, 1540, 2050, 1450, 1880, 1630][k % 7] * r.uniform(.96, 1.04); g = e[min(n - 1, n_of(at))] * r.uniform(.3, .85) * .62 ** j
            poe(y, lado(normalize(modal(f, [1., 2.72, 5.1], .013, [1., .5, .25], sec=.09, hit=.0004)) * g * 2.2, r.uniform(-.2, .6)), at + j * r.uniform(.011, .024) + r.uniform(0, .01))
    yield 255, "roda", sala(r, y, .1, .035, .06), .04, -19.5

    r = seed(304); y = np.zeros((n_of(.80), 2))                              # sete solturas, cada arco de um tamanho, e a flecha rasga o ar com a pena tremendo
    for i, (s, b_) in enumerate(zip(SAI, BATE)):
        d = (b_ - s) * F + .01; t = T(d); n = len(t); f = [147, 196, 165, 220, 185, 247, 131][i]; giro = .5 + .5 * np.sin(2 * np.pi * np.cumsum(smooth(t, [(0, 95), (d, 48)])) / SR)
        voo = glide(pink(n), 2100 * [1., 1.25, .85, 1.4, 1.1, 1.55, .8][i] * smooth(t, [(0, .5), (d * .4, 1.2), (d, .7)]), 2.) * (.45 + .75 * giro)
        x = .42 * even(voo) * smooth(t, [(0, 0), (.02, .5), (.09, 1), (.17, .45), (d, 0)]); poe(x, corda(r, f, .05, min(.2, d), .7, .5) * 1.5, 0.)
        poe(y, lado(x, LADO[i] * np.linspace(1.4, .2, n)) * (.8 + .04 * i), (s - SAI[0]) * F)
    yield 266, "voam", sala(r, recolhe(y), .12, .035, .06), 0, -18.5

    r = seed(305); y = np.zeros((n_of(.62), 2))                              # cravam na tábua, cada vez mais fundo
    for i in range(6): poe(y, lado(crava(r, [520, 410, 470, 350, 430, 300][i], [.8, 1., .9, 1.15, 1., 1.3][i]), LADO[i] * .6) * [.66, .78, .74, .88, .84, 1.][i], (BATE[i] - 275) * F + r.uniform(-.006, .006) + .006)
    yield 275, "rajada", sala(r, segura(y), .14, .035), .006, -17.

    r = seed(306); n = n_of(.9); x = np.zeros(n); t = np.arange(n) / SR      # a tábua racha ao meio: pancada, fibras estourando, o rasgo corre
    poe(x, crava(r, 205, 1.7, .4) * 1.5, 0); x += .8 * golpe(190, 78, .045, .9)
    for at, f, g in ((.004, 640, 1.3), (.026, 480, 1.1), (.055, 830, 1.), (.090, 590, .85), (.140, 720, .7), (.205, 950, .5)): poe(x, (normalize(modal(f, [1., 1.47, 2.2, 3.6, 5.3], .016, [1, .9, .8, .6, .4], sec=.12, damp=.35, hit=.0002)) + .9 * camadas(r, .12, [(1400, 7500, .007, 1.)])) * g, at)
    x += .8 * fit(even(estalos(r, .42, [(0, 0), (.015, 900), (.14, 420), (.3, 120), (.42, 10)], [560, 880, 1350, 2100, 3300, 4900], .0065, .35, 1.35)), n) * smooth(t, [(0, 1), (.2, .6), (.42, .2), (.9, 0)])
    yield 287, "explode", sala(r, np.tanh(x * .8), .18, .05, .1), 0, -12.5

    r = seed(307); y = np.zeros((n_of(.68), 2)); t = T(.54); n = len(t)      # três lascas de madeira zunem girando no ar e as fibras se desmancham antes de cair
    for i, (v, f, p) in enumerate([(15, 1150, -.5), (22, 1900, 0), (18, 1500, .5)]):
        g = np.abs(np.sin(np.pi * np.cumsum(v * smooth(t, [(0, 1.5), (.36, .8), (.54, .7)])) / SR + i)) ** 2.5; poe(y, lado(even(glide(pink(n), f * (.8 + .6 * g), 2.6) * g * smooth(t, [(0, 0), (.06, 1), (.2, .7), (.36, .35), (.46, 0), (.54, 0)])) * .5, p), 0)
    c = range_(r, .50, [(0, 30), (.28, 45), (.40, 150), (.50, 260)], [(0, 0), (.26, .15), (.34, .6), (.44, 1), (.50, .3), (.56, 0)], (520, 840, 1290, 1950, 2900), .55); poe(y, lado(.9 * even(c), .1), 0.)   # fibra por fibra (301 a 307)
    yield 291, "pedacos", sala(r, y, .1, .03, .05), .02, -20.5
