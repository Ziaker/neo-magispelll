"""Substituição Arcana. 217 o Q estoura | 218-226 duas pinceladas saem para as duas cartas | 224-230 apagam o desenho |
231-239 as pinceladas trocam de lugar | 240-244 o número novo | 245-248 o naipe novo | 249 a carta bate no slot."""
from kit import *
import kit
import numba as nb

NAMES = {"a": "Giz e apagador", "b": "Tinta", "c": "Arco"}


# ------------------------------------------------- ferramentas
@nb.njit(cache=False)
def _svf(x, g, k):
    y = np.empty(len(x)); a = b = 0.
    for i in range(len(x)):
        v = g[i] * (x[i] - (k + g[i]) * a - b) / (1 + g[i] * (g[i] + k)); p = v + a; a = p + v
        v = g[i] * p; b = v + b + v; y[i] = p * k
    return y


def res(x, f, q):
    """Ressonância (passa-faixa) cujo centro pode deslizar."""
    return _svf(np.asarray(x, float), np.tan(np.pi * np.clip(np.broadcast_to(f, len(x)).astype(float), 30, 16000) / SR), 1. / q)


def rough(r, n, f, p=1.):
    """Aspereza: volume aleatório, lento (f em Hz), sempre positivo, média 1."""
    x = lp(r.standard_normal(n + SR // 4), f)[SR // 4:]; x = np.exp(p * x / x.std()); return x / x.mean()


def pan(x, p):
    """-1 esquerda, 1 direita; número ou curva. Discreto: o som é para perto."""
    a = (np.broadcast_to(p, len(x)) * .45 + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * 1.414


def put(y, x, at, g=1.):
    """Soma x em y (os dois estéreo ou mono) no instante at."""
    x = np.asarray(x); x = x if x.ndim == y.ndim else np.stack([x, x], 1)
    k = int(at * SR); m = min(len(x), len(y) - k)
    if m > 0: y[k:k + m] += g * x[:m]


def st(d): return np.zeros((int(d * SR), 2))


def sala(r, x, wet=.07, tau=.06):
    x = x if x.ndim == 2 else np.stack([x, x], 1)
    return np.stack([room(r, x[:, 0], wet, tau), room(r, x[:, 1], wet, tau)], 1)


# ------------------------------------------------- A: giz
LOUSA = [(118, .9, .060), (187, 1., .050), (264, .8, .042), (371, .7, .034), (512, .5, .026), (745, .35, .018), (1120, .2, .012)]


def lousa(r, d=.4, hard=1.):
    """O quadro de madeira responde quando alguma coisa encosta nele."""
    t = T(d); x = np.zeros(len(t))
    for f, a, k in LOUSA: x += a * np.sin(2 * np.pi * f * r.uniform(.98, 1.02) * t + r.uniform(0, 6)) * np.exp(-t / k) * (1 - np.exp(-t / (.0016 / hard)))
    return x / np.abs(x).max()


def toque(r, f=2400., hard=1., tau=.007):
    """A ponta do giz encosta: pedrinha seca e oca, com um punhado de pó."""
    d = .12; x = modal(f * r.uniform(.97, 1.03), [1., 1.63, 2.71, 3.9], tau, [1., .8, .5, .25], sec=d, damp=.5, hit=.0003)
    g = noise_burst(r, d, 1400, 9000, .0035, attack=.0002); return .55 * x + .75 * g + .34 * hard * fit(hp(lousa(r, d, 2.), 170), len(x))


def risco(r, d, env, f, dens=2600., side=0., chat=None, board=.5, grit=1.):
    """Giz arrastado: milhares de grãos quebram na lousa, mais quanto mais rápida a mão. side 0 = ponta, 1 = deitado (largo e grave).
    chat = (Hz inicial, Hz final, força): o giz trepida e pula."""
    t = T(d); n = len(t); v = np.maximum(smooth(t, env), 0); fc = smooth(t, f) * (.75 + .25 * v)
    hit = (r.random(n) < 2.2 * (120 + dens * v) / SR) * np.exp(.5 * r.standard_normal(n)) * r.choice([-1., 1.], n)
    src = hit + .018 * r.standard_normal(n)
    x = res(src, fc, 2.2) + .8 * res(src, fc * 1.72, 3.) + (.55 - .3 * side) * res(src, fc * 2.9, 2.2) + .9 * side * res(src, fc * .48, 1.6)
    b = sum(a * res(src, ff, 7.) for ff, a, _ in LOUSA[1:6])
    x = x / x.std() + board * b / b.std()
    x *= rough(r, n, 95, .55 * grit) * rough(r, n, 17, .22)
    if chat is not None:
        ph = np.cumsum(smooth(t, [(0, chat[0]), (d, chat[1])]) * (1 + .22 * (rough(r, n, 30, .4) - 1))) / SR
        u = ph % 1.; p = np.exp(-u / .22) * (1 - np.exp(-u / .03)); x *= (1 - chat[2]) + chat[2] * p / p.mean()
    return fade_edges(lp(x * v ** .8, 6800, 2), .002, .025)   # giz seco, sem chiado agudo


def segura(x, k=2.2):
    """Apara so as pontas soltas, para nenhum grao passar da batida principal."""
    m = k * np.sqrt((x ** 2).mean(0).max()) * 1.6; return m * np.tanh(x / m)


def feltro(r, d, f, press=1.):
    """Uma passada do apagador: feltro macio com pó, abafado, e o bloco de madeira por trás."""
    t = T(d); u = t / d; v = smooth(u, [(0, 0), (.16, .9), (.5, 1), (.8, .55), (1, 0)])
    x = pink(len(t)); x = res(x, f * (.7 + .5 * v), .8) + .5 * res(x, f * 2.6, 1.) + .22 * res(x, 230, 3.)
    return even(x * v * rough(r, len(t), 60, .38)) * press


def a():
    r = seed(101)                                                   # o bastão de giz quebra em dois, e os cacos caem na calha
    y = st(.46)
    put(y, pan(risco(r, .05, [(0, 0), (.035, 1), (.05, .2)], [(0, 1500), (.05, 2600)], 3500), 0), .0, .10)
    for at, f, g in ((.045, 1750, 1.), (.053, 2950, .7)):
        put(y, toque(r, f, 1.5, .011), at, g); put(y, noise_burst(r, .08, 700, 7000, .010, .0002), at, .8 * g)
    put(y, hp(lousa(r, .25, 1.5), 240), .045, .40)
    for i, at in enumerate((.088, .117, .139, .182, .214, .262)):
        put(y, pan(toque(r, (2100, 3300, 2500, 3900, 2900, 3500)[i], .4, .006), (-.8, .7, -.3, .9, -.7, .4)[i]), at, .42 * .80 ** i * r.uniform(.85, 1.1))
    yield 217, "quebra", sala(r, y), .047, -16.5

    r = seed(102)                                                   # o giz deitado: dois traços largos saem do meio, um para cada lado
    y = st(.34); e = [(0, 0), (.025, .45), (.10, 1), (.16, .6), (.21, .2), (.27, 0)]
    put(y, pan(risco(r, .27, e, [(0, 900), (.10, 1500), (.27, 700)], 2400, 1., board=.3), -.7), 0)
    put(y, pan(risco(r, .25, e[:-1] + [(.25, 0)], [(0, 1300), (.10, 2200), (.25, 1700)], 2600, .7, board=.2), .7), .022, .7)
    put(y, toque(r, 1500, .6), 0, .9)
    yield 222, "risca", sala(r, y), .125, -18

    r = seed(103)                                                   # o apagador encosta e esfrega: vai, volta
    y = st(.30); put(y, hp(lousa(r, .2, .5), 230), .004, .35)
    for at, d, f, p, q in ((.0, .115, 640, .8, -.5), (.095, .125, 900, 1., .5)): put(y, pan(hp(lp(feltro(r, d, f, p), 3000), 260), q), at)
    yield 227, "apaga", sala(r, y), .125, -17

    r = seed(104)                                                   # o giz em pé atravessa a lousa aos pulinhos e deixa uma linha pontilhada: um traço vai subindo, o outro descendo
    y = st(.38); d = .28; e = np.array([(0, .15), (.05, .45), (.12, 1), (.19, .75), (.25, .3), (d, .15)])
    for lado, f0, f1, at in ((-1, 1250, 2700, .0), (1, 2500, 1050, .017)):
        while at < d:
            v = np.interp(at, e[:, 0], e[:, 1]); u = at / d; f = f0 * (f1 / f0) ** u * r.uniform(.95, 1.05); p = lado * (.9 - 1.6 * u)
            put(y, pan(toque(r, f, 1.1, .009), p), at, 1.5 * v * r.uniform(.8, 1.15)); put(y, pan(risco(r, .016, [(0, .3), (.006, 1), (.016, 0)], [(0, f), (.016, f * 1.25)], 3000, board=.6), p), at, .30 * v)
            put(y, hp(lousa(r, .1, 1.2), 200), at, .30 * v); at += r.uniform(.90, 1.10) / (21 + 22 * v)
    yield 235, "troca", sala(r, segura(y)), .120, -17

    r = seed(105)                                                   # escreve o número: toca e curva, toca e risca
    y = st(.20)
    put(y, toque(r, 2100, 1.5, .009), .0, 3.3); put(y, risco(r, .065, [(0, .2), (.025, 1), (.065, 0)], [(0, 1800), (.065, 2900)], 3000, board=.8), .008, .45)
    put(y, toque(r, 2650, 1.3, .009), .080, 2.1); put(y, risco(r, .055, [(0, .2), (.02, 1), (.055, 0)], [(0, 3000), (.055, 1900)], 3000, board=.8), .088, .45)
    yield 241, "numero", sala(r, y), .006, -18

    r = seed(106)                                                   # preenche o naipe: vaivém apertado da ponta do giz, sem levantar
    d = .125; t = T(d); w = .22 + .78 * np.abs(np.sin(np.pi * t / .031 + .25)) ** 1.1
    x = lp(risco(r, d, [(0, .3), (.025, .9), (.08, 1), (d, 0)], [(0, 2400), (d, 3500)], 3600, board=.12, grit=.5), 7000) * w
    y = st(.16); put(y, pan(x, .15), 0); yield 246, "naipe", sala(r, y), .045, -19.5

    r = seed(107)                                                   # a carta bate na lousa de mão cheia; o giz da calha pula uma vez
    y = st(.75); put(y, lousa(r, .5, 1.3), .0, 1.25); put(y, body(T(.4), 92, 70, .012, .07, .002), 0, .7)
    put(y, slap(T(.25), .0, 420, 5600, .019), 0, 1.05); put(y, noise_burst(r, .05, 1500, 7000, .004, .0003), 0, .6); put(y, noise_burst(r, .4, 900, 5000, .07, .01), .01, .09)
    for i, (at, f) in enumerate(((.096, 2300), (.131, 3100), (.188, 2600), (.222, 3400), (.30, 2800))): put(y, pan(toque(r, f, .5, .007), (.6, -.5, .8, .1, -.4)[i]), at, .26 * .72 ** i)
    yield 249, "bate", sala(r, y, .10, .08), .004, -12.5


# ------------------------------------------------- B: tinta
def gota(r, f, tau=.016, rise=1.6):
    """Gota que entra no líquido: a bolha presa canta subindo."""
    f = f * r.uniform(.94, 1.06); t = T(tau * 9); ph = 2 * np.pi * np.cumsum(f * (1 + .15 * rise * (1 - np.exp(-t / (1.3 * tau))))) / SR   # sobe pouco e para, como bolha de verdade
    x = (np.sin(ph) + .22 * np.sin(1.83 * ph + 1) * np.exp(-t / tau)) * np.exp(-t / tau) * (1 - np.exp(-t / .0006))
    s = bp(r.standard_normal(len(t)), .8 * f, min(5 * f, 7000)); return fade_edges(x + .38 * s / s.std() * np.exp(-t / (.45 * tau)) * (1 - np.exp(-t / .0008)), .0003, .004) * r.uniform(.8, 1.)
def bolha(f, tau, rise):
    t = T(tau * 8); return fade_edges(np.sin(2 * np.pi * np.cumsum(f * (1 + .14 * rise * (1 - np.exp(-t / tau)))) / SR) * np.exp(-t / tau) * np.minimum(1, t / .0012), .0003, .003)


def borbulha(r, d, env, f, rate, spread=.45, tau=(.004, .013), rise=1.5):
    """Líquido mexido: muitas bolhas, tamanhos e horas irregulares, seguindo o movimento."""
    x = np.zeros(int(d * SR) + SR // 4); at = 0.; e = np.array(env, float); F = np.array(f, float)
    ev = lambda t, p: float(np.interp(t, p[:, 0], p[:, 1]))
    while at < d:
        v = ev(at, e)
        if v > .04: add_at(x, bolha(ev(at, F) * np.exp(spread * r.standard_normal()), r.uniform(*tau), rise * r.uniform(.3, 1.4)), at, v * np.exp(.5 * r.standard_normal()) * r.choice([-1, 1]))
        at += r.exponential(1. / (rate * (.25 + .75 * max(v, .05))))
    return x[:int(d * SR)]


def pincel(r, d, env, f, wet=.5, hair=1.):
    """Pincel gordo encharcado: cerdas macias no papel e a tinta que se solta por baixo."""
    t = T(d); n = len(t); v = np.maximum(smooth(t, env), 0); fc = smooth(t, f); s = pink(n)
    x = res(s, fc, 1.1) + .5 * res(s, fc * 2.3, 1.4) + .22 * hair * res(s, fc * 4.2, 1.2) + .5 * res(s, fc * .42, 1.5)
    x = even(x * v * rough(r, n, 42, .30))
    b = borbulha(r, d, np.c_[t[::200], v[::200]], np.c_[t[::200], fc[::200] * .8], 230.); return x + wet * even(b)


def molhado(r, lo, hi, dec, d=.25):
    """Pano encharcado: o tapa abre com atraso e fecha com um chupão curto."""
    t = T(d); s = r.standard_normal(len(t)); e = (1 - np.exp(-t / .0015)) * np.exp(-t / dec) + .32 * np.exp(-((t - .030) / .011) ** 2) + .16 * np.exp(-((t - .058) / .014) ** 2)
    f = smooth(t, [(0, 2100), (.03, 1000), (d, 520)]); return even((res(s, f, 1.) + .5 * res(s, f * 2.4, 1.5) + .6 * bp(s, lo, hi)) * e)


def suga(r, d, env, f):
    """A tinta é chupada de volta: boca estreita que fecha, com bolhas presas; sobe de tom até estalar."""
    t = T(d); n = len(t); v = np.maximum(smooth(t, env), 0); fc = smooth(t, f); s = pink(n)
    ph = np.cumsum(smooth(t, [(0, 26), (d, 58)]) * rough(r, n, 20, .25)) / SR; g = .25 + .75 * (.5 + .5 * np.cos(2 * np.pi * ph)) ** 1.6
    x = res(s, fc, 4.5) + .75 * res(s, fc * 2.15, 5.) + .35 * res(s, fc * 3.6, 4.)
    return even(x * v * g) + .5 * even(borbulha(r, d, np.c_[t[::200], v[::200]], np.c_[t[::200], fc[::200]], 170., .25, (.005, .012), 2.5))


def b():
    r = seed(201)                                                   # a carta estoura em tinta: um "ploc" grosso e os respingos
    y = st(.50); put(y, molhado(r, 400, 5000, .018, .2), .03, .8); put(y, gota(r, 330, .034, 2.2), .034, 1.5); put(y, gota(r, 610, .020, 2.), .043, .9)
    for i, at in enumerate((.095, .122, .150, .171, .207, .25, .30)):
        put(y, pan(gota(r, (1250, 900, 1700, 1150, 2100, 1450, 1900)[i], .010, 1.8), (-.8, .7, .2, -.5, .9, -.2, .5)[i]), at, .62 * .80 ** i)
    yield 217, "quebra", sala(r, y), .036, -16.5

    r = seed(202)                                                   # duas pinceladas correm, uma para baixo e uma para cima: cerdas largas, quase sem bolha
    y = st(.34); e = [(0, 0), (.025, .35), (.105, 1), (.16, .55), (.21, .18), (.28, 0)]
    put(y, pan(pincel(r, .28, e, [(0, 1100), (.105, 2300), (.28, 900)], .12, 1.8), -.7), 0); put(y, pan(pincel(r, .26, e[:-1] + [(.26, 0)], [(0, 1500), (.105, 3100), (.26, 2400)], .08, 1.8), .7), .022, .7)
    y = lp(hp(y.T, 700), 9000, 1).T; put(y, gota(r, 620, .012, 1.2), .0, .5)
    yield 222, "risca", sala(r, y), .125, -18

    r = seed(203)                                                   # o desenho velho é sugado para dentro do pincel e estala
    y = st(.30); x = lp(suga(r, .20, [(0, 0), (.04, .45), (.13, 1), (.185, .8), (.20, 0)], [(0, 300), (.10, 470), (.20, 1250)]), 3600)
    put(y, pan(x, -.2), 0); put(y, gota(r, 820, .008, 1.1), .194, 1.5); put(y, gota(r, 1270, .006, 1.), .197, .8); put(y, noise_burst(r, .04, 1000, 5000, .005, .0006), .194, .55)
    yield 227, "apaga", sala(r, y), .125, -17

    r = seed(204)                                                   # dois fios de tinta se cruzam no ar: um jorro sobe e o outro desce
    y = st(.36); d = .31; e = [(0, 0), (.04, .35), (.12, 1), (.19, .8), (.25, .28), (d, 0)]; t = T(d)
    for f0, f1, p, g in ((560, 2100, -1, .9), (2300, 520, 1, 1.)):
        v = np.maximum(smooth(t, e), 0); f = f0 * (f1 / f0) ** sstep(t / d)
        x = 1.2 * even(borbulha(r, d, np.c_[t[::200], v[::200]], np.c_[t[::200], f[::200]], 420., .13, (.005, .013), .8)) + .30 * even(hp(res(pink(len(t)), f * 1.5, 1.3), 700) * v * rough(r, len(t), 30, .3))
        put(y, pan(x, p * np.linspace(.9, -.7, len(t))), 0, g)
    yield 235, "troca", sala(r, y), .125, -16

    r = seed(205)                                                   # o pincel encosta cheio e desenha o número numa curva só
    y = st(.20); put(y, molhado(r, 900, 3600, .008, .07), 0, .45); put(y, gota(r, 700, .010, 1.2), .004, .6)
    put(y, lp(pincel(r, .13, [(0, .25), (.030, .9), (.065, .5), (.095, 1), (.13, 0)], [(0, 1100), (.035, 2400), (.065, 1500), (.10, 2700), (.13, 1900)], .30, 1.3), 6500), .006, 1.5); y = hp(y.T, 262).T
    yield 241, "numero", sala(r, y), .008, -18

    r = seed(206)                                                   # a tinta enche o naipe: três gotas, cada uma mais aguda, como um copo enchendo
    y = st(.18)
    for i, (at, f) in enumerate(((.0, 1180), (.031, 1620), (.068, 2140))):                                # cada gota são três bolhas juntas e um respingo, nunca um tom sozinho
        for k, g in ((1., 1.), (1.37, .6), (2.13, .4)): put(y, pan(gota(r, f * k, .0065 / k ** .5, .7), (-.3, .3, 0)[i]), at + .003 * r.random(), g * (.75, .9, 1.)[i])
        put(y, noise_burst(r, .03, 900, 5000, .0045, .0008), at, .30)
    put(y, pincel(r, .115, [(0, .1), (.06, 1), (.115, 0)], [(0, 2600), (.115, 4600)], .12), .0, .34); y = hp(y.T, 900, 3).T; yield 246, "naipe", sala(r, y), .055, -19.5

    r = seed(207)                                                   # o papel encharcado cai chapado na mesa; respinga e acaba
    y = st(.75); put(y, molhado(r, 300, 5200, .026, .3), 0, 1.25); put(y, body(T(.35), 88, 80, .014, .06, .002), 0, .9); put(y, gota(r, 250, .030, 1.4), .010, .8)
    for i, at in enumerate((.085, .112, .148, .176, .232, .31)): put(y, pan(gota(r, (1500, 1050, 1900, 1300, 1650, 980)[i], .009, 1.7), (.8, -.7, .3, -.9, .6, -.1)[i]), at, .32 * .76 ** i)
    yield 249, "bate", sala(r, y, .10, .08), .004, -12.5


# ------------------------------------------------- C: arco
@nb.njit(cache=False)
def _bow(f, vb, pr, pole, beta, loss):
    """Corda friccionada: duas ondas na corda, o arco gruda e solta (guia de onda)."""
    N = 4096; nut = np.zeros(N); bri = np.zeros(N); n = len(f); y = np.empty(n); lpz = 0.; w = 0
    def_ = 0.
    for i in range(n):
        D = SR / f[i] - pole / (1 - pole) ; d1 = D * beta[i]; d2 = D - d1
        p = w - d1; k = int(np.floor(p)); a = p - k; b0 = bri[k % N] * (1 - a) + bri[(k + 1) % N] * a
        p = w - d2; k = int(np.floor(p)); a = p - k; n0 = nut[k % N] * (1 - a) + nut[(k + 1) % N] * a
        lpz = (1 - pole) * b0 + pole * lpz; br = -loss[i] * lpz; nr = -n0
        dv = vb[i] - (br + nr); q = (abs(dv * (5. - 4. * pr[i])) + .75) ** -4
        if q > 1.: q = 1.
        if pr[i] <= 0.: q = 0.
        nv = dv * q; nut[w % N] = br + nv; bri[w % N] = nr + nv; y[i] = b0; w += 1
    return y


CELLO = [(98, 9, .9), (172, 11, 1.), (221, 12, .8), (305, 10, .7), (436, 9, .8), (590, 8, .7), (815, 7, .65), (1150, 6, .6), (1750, 4, .75), (2450, 3.5, .7), (3300, 3, .35)]


def caixa(x, dry=.30, k=1.):
    """O corpo de madeira do violoncelo; k maior, caixa menor (1,7 = viola)."""
    return dry * x + sum(a * res(x, f * k, q) for f, q, a in CELLO)


def arco(r, d, f, env, press=.55, beta=.12, tail=.07, pole=.42, hair=.10, vib=0., k=1.):
    """f = curva de Hz; env = velocidade do arco. Depois de d o arco sai e a corda abafa."""
    t = T(d + tail); n = len(t); on = t < d
    v0 = np.maximum(smooth(t, env), 0); v = v0 * on; fc = smooth(t, f) * (1 + vib * np.sin(2 * np.pi * 5.6 * t) + .0025 * (rough(r, n, 12, .5) - 1))
    z = bp(r.standard_normal(n), 300, 9000); z /= z.std()
    y = _bow(fc, .03 * (v > 0) + .22 * v * (1 + .05 * z), np.where(on, press * (.72 + .28 * v), 0.), pole, np.full(n, beta), np.where(on, .985, .90))
    y = caixa(y - y.mean(), .3, k); h = res(r.standard_normal(n), 3000, .9); h = h / h.std() * v
    y = y / (np.sqrt((y ** 2).mean()) + 1e-9); y = y * np.clip((d + tail - t) / .03, 0, 1)
    return y * (.32 + .68 * v0) + hair * h


def madeira(r, f=900., tau=.012):
    """A vara do arco bate na corda e no tampo."""
    return caixa(modal(f, [1., 2.3, 3.7, 5.2], tau, [1., .7, .45, .2], sec=.14, damp=.3, hit=.0005) + .5 * noise_burst(r, .14, 900, 6000, .004, .0003))


def pizz(r, f, sec, bright, damp): return caixa(harp(r, f, sec, bright, damp), .4)


def c():
    n_ = dict(D2=73.42, A2=110., D3=146.83, F3=174.61, A3=220., Cs4=277.18, D4=293.66, E4=329.63, F4=349.23, A4=440.)
    r = seed(301)                                                   # o arco morde a corda com força demais e a vara racha em cima
    y = st(.40); x = arco(r, .085, [(0, 262), (.03, 233), (.085, 208)], [(0, .9), (.02, 1), (.06, .5), (.085, 0)], .97, .08, .05, .15, .7, k=1.5)
    put(y, x / np.abs(x).max(), .006, .8); x = arco(r, .06, [(0, 415), (.06, 330)], [(0, .9), (.02, 1), (.06, 0)], .97, .08, .05, .15, .7, k=1.5); put(y, x / np.abs(x).max(), .01, .55)
    for i, (at, f) in enumerate(((.0, 760), (.098, 1250), (.128, 1620), (.176, 1400), (.235, 1850))):
        x = madeira(r, f); put(y, pan(x / np.abs(x).max(), (0, -.7, .7, -.4, .6)[i]), at, (1., .42, .36, .24, .15)[i])
    yield 217, "quebra", sala(r, y), .012, -16.5

    r = seed(302)                                                   # na viola, leve: duas cordas saem da mesma nota e se abrem, uma desce e a outra sobe
    y = st(.38); e = [(0, .3), (.035, .6), (.10, 1), (.16, .65), (.25, .1)]
    put(y, pan(arco(r, .25, [(0, 440), (.05, 425), (.18, n_["D4"]), (.25, n_["D4"])], e, .55, .09, .06, .35, .30, k=1.7), -.7), 0)
    put(y, pan(arco(r, .24, [(0, 440), (.04, 455), (.17, 659.3), (.24, 659.3)], e[:-1] + [(.24, .1)], .55, .09, .06, .35, .30, k=1.7), .7), .010, .8)
    yield 222, "risca", sala(r, y), .125, -18.5

    r = seed(303)                                                   # o arco esfrega a corda abafada: quase só crina e madeira, vai e volta
    y = st(.30)
    for i, (at, d, p) in enumerate(((.0, .11, -.4), (.092, .12, .4))):
        t = T(d); v = smooth(t / d, [(0, 0), (.25, 1), (.7, .7), (1, 0)]); s = r.standard_normal(len(t)); ph = np.cumsum((196., 174.6)[i] * (1 + .012 * (rough(r, len(t), 60, .5) - 1))) / SR
        h = res(s, 1500 + 500 * v, .9); g = caixa(s * (.15 + 1.2 * np.exp(-(ph % 1.) * 6)), .15)          # a crina gruda e solta: o sopro pulsa na nota da corda morta
        put(y, pan(lp(even(h * v) * .30 + even(g * v) * 1.1, 4200) * rough(r, len(t), 45, .25) * (.78, 1.)[i], p), at)
    yield 227, "apaga", sala(r, segura(y)), .125, -17.5

    r = seed(304)                                                   # no violoncelo, com peso: uma corda sobe uma oitava, a outra desce, e elas se cruzam no meio
    y = st(.42); d = .30; e = [(0, .2), (.04, .5), (.12, 1), (.20, .8), (d, .10)]
    put(y, pan(arco(r, d, [(0, n_["D3"]), (.03, 150), (.23, n_["D4"]), (d, n_["D4"])], e, .68, .10, hair=.10), np.linspace(-.9, .7, len(T(d + .07)))), 0)
    put(y, pan(arco(r, d, [(0, n_["F4"]), (.03, 342), (.23, n_["D3"]), (d, n_["D3"])], e, .68, .09, hair=.10), np.linspace(.9, -.7, len(T(d + .07)))), .006, .9)
    yield 235, "troca", sala(r, y, .09, .08), .125, -15.5

    r = seed(305)                                                   # duas mordidas curtas de arco, a segunda mais alta: o número
    y = st(.24)
    for at, f, g in ((.0, n_["E4"], 1.), (.078, n_["A4"], .85)): put(y, arco(r, .048, [(0, f * 1.02), (.012, f), (.048, f)], [(0, 1), (.018, .9), (.048, 0)], .78, .10, .055, .3, .3), at, g)
    yield 241, "numero", sala(r, y), .02, -18

    r = seed(306)                                                   # trêmulo apertado que puxa para a nota final: o naipe
    y = st(.19); d = .112
    x = arco(r, d, [(0, n_["Cs4"]), (d, n_["Cs4"])], [(0, .5), (.014, 1), (.030, .15), (.046, 1), (.062, .15), (.080, 1), (.096, .4), (d, 0)], .7, .07, .035, .2, .45, k=1.35); put(y, x, 0)
    yield 246, "naipe", sala(r, y), .047, -19.5

    r = seed(307)                                                   # pizzicato cheio, a corda estala no braço e a caixa de madeira responde
    y = st(.50)                                                     # a mao abafa as cordas logo depois: nada fica soando sozinho
    for at, f, g, dm in ((.0, n_["D2"], .9, .085), (.004, n_["D3"], 1., .080), (.009, n_["A3"], .7, .065), (.013, n_["D4"], .5, .055)): x = pizz(r, f, .45, .75, dm); put(y, fade_out(x / np.abs(x).max(), .2), at, g)
    x = madeira(r, 620, .010); put(y, x / np.abs(x).max(), .001, .8); put(y, body(T(.3), 98, 40, .01, .06, .002), 0, .5)
    yield 249, "bate", sala(r, y, .11, .09), .010, -12.5
