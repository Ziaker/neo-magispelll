"""Visão Arcana, o Olho. a = pálpebra viva, b = taça tibetana, c = astrolábio de latão."""
from kit import *
import kit
NAMES = {"a": "Pálpebra", "b": "Taça tibetana", "c": "Astrolábio"}
# quadros em que cada uma das oito cartas da mão é vista
VISTAS = [158, 160, 161.7, 163.6, 165.5, 167.4, 169.5, 172]
OLHAR = [(156.5, 0), (158, .03), (161, .18), (164, .42), (167, .68), (169, .86), (171, 1), (182, 1)]


# ---------------- base
def q(f, f0): return (f - f0) / 30.
def res(exc, fs, taus, amps):
    """Corpo ressonante: a excitação passa por modos que morrem cada um no seu tempo."""
    y = np.zeros(len(exc))
    for f, tau, a in zip(fs, taus, amps):
        if f > 17000: continue
        w = 2 * np.pi * f / SR; p = np.exp(-1 / (tau * SR))
        y += a * np.sqrt(1 - p) * signal.lfilter([.5, 0, -.5], [1, -2 * p * np.cos(w), p * p], exc)
    return y
def faixa(x, f, k): return glide(glide(x, f, k), f, k)
def jit(n, f): x = alive(n, f, 1.) - 1; return x
def st(x, p=0.):
    a = (np.clip(p, -1, 1) + 1) * np.pi / 4; return np.stack([x * np.cos(a), x * np.sin(a)], 1) * 2 ** .5
def sala(x, wet=.1, tau=.035, cut=4200):
    """Sala curta, diferente em cada ouvido."""
    x = x if x.ndim == 2 else np.stack([x, x], 1); m = int(tau * 6 * SR); o = []
    for c in range(2):
        ir = lp(hp(noise(m) * np.exp(-np.arange(m) / SR / tau), 300), cut); ir[:int(.003 * SR)] = 0
        o.append(x[:, c] + wet * signal.fftconvolve(x[:, c], ir / np.sqrt((ir ** 2).sum()))[:len(x)])
    return np.stack(o, 1)
def fim(x, s=.06):
    n = int(s * SR); x = x.copy(); w = .5 + .5 * np.cos(np.linspace(0, np.pi, n)); x[-n:] *= w[:, None] if x.ndim == 2 else w; return x
def pulsos(n, ts, amps, w=.0006):
    """Contatos macios: meio seno curto, nunca um estalo de uma amostra."""
    x = np.zeros(n); m = max(3, int(w * SR)); h = np.sin(np.linspace(0, np.pi, m))
    for at, a in zip(ts, amps):
        k = int(at * SR)
        if 0 <= k < n - m: x[k:k + m] += a * h
    return x
def marcha(t, rate, soltura=.12):
    """Instantes em que os dentes passam, para uma curva de dentes por segundo."""
    ph = np.cumsum(np.maximum(rate, 0)) / SR; ks = np.arange(1, int(ph[-1]) + 1); at = np.interp(ks, ph, t)
    return at + kit.rng.normal(0, soltura, len(at)) / np.maximum(np.interp(at, t, rate), 5)


# ---------------- a: pálpebra
def pele(t, f, env, rough=.5, ar=.25):
    """Pele macia deslizando em pele: fricção abafada que agarra e solta devagar, sem chiado."""
    n = len(t); f = np.broadcast_to(f, n)
    x = faixa(pink(n), f, 1.4) + .55 * faixa(pink(n), f * 2.3, 2.) + ar * faixa(pink(n), np.minimum(f * 4.6, 6000), 2.)
    return even(x * (1 + rough * jit(n, 45)).clip(.05) * (1 + .3 * jit(n, 9)).clip(.1)) * np.maximum(smooth(t, env), 0)
def umido(t, rate, f0, spread=.35, tau=(.0025, .008), sobe=.5):
    """Umidade: a película de lágrima se parte em bolhas minúsculas, cada uma subindo de tom ao se fechar."""
    n = len(t); x = np.zeros(n); r = kit.rng; f0 = np.broadcast_to(f0, n)
    lam = np.maximum(np.broadcast_to(rate, n), 0) / SR; ks = np.nonzero(r.random(n) < lam)[0]
    for k in ks:
        ta = r.uniform(*tau); m = min(int(ta * 7 * SR), n - k)
        if m < 40: continue
        u = np.arange(m) / SR; f = f0[k] * np.exp(r.normal(0, spread)) * (1 + sobe * r.uniform(.3, 1.3) * np.minimum(u / ta / 3, 1))
        x[k:k + m] += r.lognormal(-.6, .6) * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-u / ta) * (1 - np.exp(-u / .0005))
    return x
def gota(sec, f0, f1, tau, att=.004, agua=.5):
    """Uma cavidade molhada que se abre (ou se fecha): o tom anda enquanto a boca da bolha muda de tamanho."""
    t = T(sec); f = f1 + (f0 - f1) * np.exp(-t / (tau * .8)); ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + .3 * np.sin(2.02 * ph) + .12 * np.sin(3.1 * ph) + agua * glide(pink(len(t)), f * 1.9, 6)) * (1 - np.exp(-t / att)) * np.exp(-t / tau)
def sopro(t, boca, env, chiado=.5, grave=.5):
    """Ar puxado por uma garganta estreita: ruído turbulento em quatro formantes que se abrem com a boca."""
    n = len(t); o = np.broadcast_to(boca, n); s = pink(n) * (1 + .3 * jit(n, 70)).clip(.1)
    x = grave * faixa(s, 430 + 380 * o, 4) + faixa(s, 1250 + 750 * o, 4) + 1.1 * faixa(s, 2500 + 600 * o, 4.5) + chiado * faixa(s, 4200 + 900 * o, 3.)
    return even(x) * np.maximum(smooth(t, env), 0)
def rola(t, f, env, q_=6, agita=.5):
    """O globo rolando na órbita molhada: uma cavidade estreita que muda de tamanho com a posição, e escorrega aos solavancos macios."""
    n = len(t); x = faixa(pink(n), f, q_) + .55 * faixa(pink(n), f * 1.63, q_) + .3 * faixa(pink(n), f * 2.9, q_)
    return even(x * (1 + agita * jit(n, 22)).clip(.08)) * np.maximum(smooth(t, env), 0)
def cilios(n, ts, f=2450):
    """Fios finos roçando: cada cílio solta um toque mínimo e seco."""
    return even(res(pulsos(n, ts, kit.rng.lognormal(-.4, .55, len(ts)) * kit.rng.choice([-1, 1], len(ts)), .00032), [f, f * 1.39, f * 1.94, f * 2.7], [.0024, .0018, .0013, .001], [1, 1, .8, .5]))
def rangido(t, f, env):
    """Dedo molhado que escorrega em coisa lisa: agarra e solta centenas de vezes por segundo, irregular, com ar por dentro."""
    n = len(t); f = np.broadcast_to(f, n) * (1 + .085 * jit(n, 120) + .05 * jit(n, 30)); ph = 2 * np.pi * np.cumsum(f) / SR
    p = np.exp(2.2 * (np.cos(ph) - 1)); p = (p - p.mean()) * (1 + .5 * jit(n, 60)).clip(.1)
    x = even(glide(p, f * 1.9, 3) + .8 * glide(p, 2700 + .4 * f, 4)) + .7 * even(faixa(pink(n) * (.3 + p.clip(0)), f * 2.4, 3))
    return even(x) * np.maximum(smooth(t, env), 0)


def a():
    # as três cartas se encostam como dobras de pele: cada uma vem de um lado e as três se apertam juntas
    seed(21); t = T(.40); z = q(107, 101.5); n = len(t); x = np.zeros((n, 2))
    for p, f, c, v in ((-.55, 980, 102.2, .62), (.55, 1260, 104.6, .72), (0, 1560, 107, .55)):  # três toques que descolam um pouco, cada vez mais juntos
        at = q(c, 101.5); x += st(v * (1.1 * late(gota(.10, f * 1.35, f * .8, .013, .004, .7), at - .004, n) + .7 * pele(t, f * 1.1, [(0, 0), (max(at - .05, .001), 0), (at, 1), (at + .03, .15), (at + .07, 0), (.40, 0)], .5, .2)), p)
    d = .8 * lp(hp(slap(t, z - .004, 800, 3000, .018), 600), 4200) + .9 * umido(t, smooth(t, [(0, 0), (z - .02, 0), (z + .012, 520), (z + .05, 160), (z + .09, 0), (.40, 0)]), smooth(t, [(0, 2300), (z, 2300), (z + .09, 1400), (.40, 1300)]), .3, (.002, .006), -.3) + .7 * late(gota(.16, 1500, 760, .022, .004, .6), z, n)
    yield 107, "junta", sala(x + st(d), .08), z, -18
    # a dobra se alonga do centro para as pontas: cílios passando por um dedo
    seed(22); t = T(.26); e = [(0, 0), (.02, .5), (.075, 1), (.105, .35), (.16, .05), (.26, 0)]; L = []
    for s_ in (-1, 1):
        k = np.sort(kit.rng.uniform(.004, .115, 46)); fios = pulsos(len(t), k, kit.rng.lognormal(-.4, .55, 46) * kit.rng.choice([-1, 1], 46), .00032)
        L.append(st(even(res(fios, [2450 + 150 * s_, 3400, 4750, 6600], [.0024, .0018, .0013, .001], [1, 1, .8, .5])) * smooth(t, e), s_ * smooth(t, [(0, 0), (.11, .7), (.26, .7)])))
    yield 111, "linha", sala(L[0] + L[1], .08, .03, 7000), .055, -21
    # o olho se abre: a película descola, a pálpebra sobe, a cavidade úmida se solta e um fio de ar entra
    seed(23); t = T(.95); z = q(118, 115.7); n = len(t)
    cola = umido(t, smooth(t, [(0, 0), (.02, 90), (z - .012, 430), (z + .05, 260), (z + .12, 60), (z + .17, 0), (.95, 0)]), smooth(t, [(0, 1000), (z, 2100), (z + .2, 2500), (.95, 2200)]), .38, (.002, .006), .35)
    sobe = pele(t, smooth(t, [(0, 300), (z, 700), (z + .12, 950), (.95, 600)]), [(0, 0), (.03, .3), (z - .01, 1), (z + .05, .4), (z + .16, .03), (.5, 0), (.95, 0)], .8, .12)
    g = late(gota(.46, 230, 610, .085, .008, .45), z - .028, n) + .8 * late(gota(.36, 410, 1040, .058, .008, .45), z + .006, n) + .55 * late(gota(.26, 740, 1690, .036, .006, .4), z + .034, n)
    ar = sopro(t, smooth(t, [(0, .1), (z, .3), (z + .35, .9), (.95, .6)]), [(0, 0), (z + .03, 0), (z + .14, .22), (z + .27, .17), (z + .5, .03), (z + .65, 0), (.95, 0)], .3, .2)
    yield 118, "abre", sala(1.5 * cola + .6 * sobe + 1.35 * g + ar, .1), z, -12.5
    # o globo gira e fixa o campo: um rolar curto e molhado, que sobe e assenta
    seed(24); t = T(.32); n = len(t); f = smooth(t, [(0, 300), (.09, 560), (.2, 410), (.32, 380)])
    x = .8 * rola(t, f, [(0, 0), (.04, .7), (.09, 1), (.15, .4), (.22, .06), (.32, 0)], 7, .3) + .8 * late(gota(.16, 340, 620, .024, .008, .6), .055, n) + .45 * late(gota(.14, 820, 580, .018, .006, .6), .125, n)
    yield 130, "olha", sala(st(lp(x, 1900), smooth(t, [(0, 0), (.15, -.3), (.32, -.3)])), .08), .085, -20.5
    # inspira devagar: três goles de ar, um para cada leva de cartas, cada um mais aberto
    seed(25); t = T(.70); n = len(t)
    e = [(0, 0), (.04, .25), (.11, .72), (.165, .22), (.215, .22), (.285, .86), (.335, .30), (.36, .34), (.415, 1), (.47, .42), (.54, .07), (.62, 0), (.70, 0)]
    b = smooth(t, [(0, 0), (.11, .25), (.20, .08), (.285, .6), (.345, .35), (.415, 1), (.54, .8), (.70, .5)])
    x = hp(sopro(t, b, e, .75, .0), 850)
    yield 135.5, "recolhe", sala(st(x, smooth(t, [(0, -.45), (.2, -.2), (.4, .2), (.70, .4)])), .08, .03, 7000), .11, -18.5
    # vira depressa para a mão: escorrega molhado, rangendo, de uma ponta à outra
    seed(26); t = T(.30); n = len(t)
    ev = [(0, 0), (.03, .6), (.065, 1), (.11, .6), (.145, .08), (.18, 0), (.30, 0)]; x = .42 * rangido(t, smooth(t, [(0, 820), (.045, 1180), (.13, 610), (.30, 560)]), ev) + .85 * pele(t, smooth(t, [(0, 1100), (.05, 1700), (.14, 800), (.30, 700)]), ev, .9, .3) + .45 * umido(t, smooth(t, [(0, 0), (.06, 260), (.14, 60), (.16, 0), (.30, 0)]), 1900, .25, (.002, .005), -.3)   # pele molhada na frente, o rangido só por trás
    x = hp(x, 600) + .5 * late(gota(.14, 760, 430, .022, .005, .4), .125, n)
    yield 152, "vira", sala(st(x, smooth(t, [(0, .35), (.06, .2), (.15, -.5), (.30, -.5)])), .08), .07, -18.5
    # percorre a mão: o globo rola sem parar, da esquerda para a direita, e a cada carta vista a lágrima cede um pouco
    seed(27); t = T(.86); n = len(t); z0 = 156.5; u = smooth(t, [(q(f, z0), v) for f, v in OLHAR])
    x = .62 * rola(t, 420 * 2 ** (1.15 * u), [(0, 0), (.05, .5), (.15, .7), (.30, .9), (.44, 1), (.52, .5), (.62, .2), (.72, .03), (.8, 0), (.86, 0)], 5, .55)
    ef = smooth(t, [(0, 0), (.05, .5), (.30, .9), (.44, 1), (.54, .35), (.66, 0), (.86, 0)]); x += .75 * umido(t, 420 * ef, 2500 * 2 ** (.70 * u), .30, (.0010, .0026), .2)  # a película de lágrima correndo junto
    for i, c in enumerate(VISTAS):
        at = q(c, z0); k = np.array([1., 1.24, .9, 1.38, 1.1, 1.55, 1.3, 1.8])[i]
        add_at(x, gota(.15, 480 * k, 860 * k, .015 + .004 * (i % 3) + (.012 if i == 7 else 0), .007, .7), at - .006, .46 + .05 * (i % 4) + (.16 if i == 7 else 0))
    yield 157, "varre", sala(st(x, .6 * (2 * u - 1)), .08), q(157, z0), -17
    # a pálpebra desce, encosta macia, e o resto do ar sai pelo nariz
    seed(28); t = T(.56); z = q(189, 184.3); n = len(t)
    x = .6 * pele(t, smooth(t, [(0, 760), (z, 330), (.56, 250)]), [(0, 0), (.05, .25), (z - .03, .9), (z, .5), (z + .04, .05), (.3, 0), (.56, 0)], .5, .1)
    x += lp(1.4 * slap(t, z - .004, 170, 900, .032), 1500) + .8 * thud_at(t, z - .004, 128, 70, .02, .055) + .5 * late(gota(.1, 760, 420, .016), z + .020, n) + .3 * late(gota(.08, 1150, 700, .010), z + .052, n)
    x += .34 * cilios(n, np.concatenate([np.sort(kit.rng.uniform(.03, z, 22)), z + np.sort(kit.rng.exponential(.014, 26))])) * smooth(t, [(0, .2), (z - .02, .5), (z + .008, 1), (z + .07, .2), (z + .12, 0), (.56, 0)])
    n_ = lp(hp(pink(n), 350), 1100, 3); x += .30 * even(glide(n_, smooth(t, [(0, 900), (z + .1, 850), (.56, 520)]), 2.5)) * smooth(t, [(0, 0), (z + .04, 0), (z + .11, 1), (z + .20, .4), (z + .32, 0), (.56, 0)])
    yield 189, "fecha", sala(x, .07), z, -16


# ---------------- b: taça tibetana
TACA = [1., 2.77, 5.18, 8.16, 11.66]
def batida(t, f, dec, brilho=1., beat=1.6, baqueta=1., abre=0.):
    """Taça batida com baqueta forrada: cada modo é um par que ondula, o agudo morre antes, e o couro encosta no metal."""
    n = len(t); f = np.broadcast_to(f, n); x = np.zeros(n); r = kit.rng
    for i, m in enumerate(TACA):
        a = [.75, 1, .7, .38, .17][i] * brilho ** i; d = dec / (1 + .55 * (m - 1)); k = np.maximum(t - abre * i, 0)
        fase = r.uniform(0, 6)  # o par nasce junto na batida e só depois ondula
        for s, w in ((-1, .68), (1, .32)):
            b = beat * (1 + .7 * i) * s / 2; x += a * w * np.sin(2 * np.pi * np.cumsum(f * m * (1 + r.normal(0, .0005)) + b) / SR + fase) * np.exp(-k / d) * (1 - np.exp(-k / (.0022 if not abre else .02)))
    c = pink(n) * np.exp(-t / .007) * (1 - np.exp(-t / .0008)); return x + baqueta * (.35 * bp(c, 300, 2600) + .25 * body(t, 190, 60, .01, .02, .002))
def borda(t, f, env, atrito=.3, giro=6.):
    """Baqueta de couro rodando na borda: o metal canta por agarrar e soltar, com harmônicos, o volume gira e o couro raspa."""
    n = len(t); f = np.broadcast_to(f, n) * (1 + .0012 * jit(n, 8)); ph = 2 * np.pi * np.cumsum(f) / SR; x = np.zeros(n)
    for h, a in ((1, 1), (2, .5), (3, .34), (4, .2), (5, .13), (6, .08), (8, .05)): x += a * np.sin(h * ph + 1.3 * h) * (1 + .35 * jit(n, 5 + h)).clip(.1)
    par = np.sin(2 * np.pi * np.cumsum(f * 2.77 + 2.3) / SR) + np.sin(2 * np.pi * np.cumsum(f * 2.77 - 2.3) / SR)
    x = x / 1.3 + .16 * par; w = 1 + .22 * np.cos(2 * np.pi * np.cumsum(np.broadcast_to(giro, n)) / SR)
    c = even((glide(pink(n), f * 2.77, 9) + .8 * glide(pink(n), f * 5.18, 6) + .22 * bp(pink(n), 1400, 3800)) * (1 + .7 * jit(n, 38)).clip(.05)); c = lp(c, 5500)
    return (x * w + atrito * 1.6 * c) * np.maximum(smooth(t, env), 0)


def b():
    # três taças batidas uma após a outra, uma para cada carta: as notas se somam num acorde só, que a taça grande responde ao abrir
    seed(31); t = T(.62); z = q(107, 101.5); x = np.zeros((len(t), 2)); n = len(t)
    for p, f, c, v in ((-.5, 330, 102, .55), (.5, 415, 104.5, .7), (0, 494, 107, 1.)):
        at = q(c, 101.5); k = T(.62 - at); g = f * smooth(k, [(0, 1.012), (.05, 1), (.63, 1)])
        x += st(late(batida(k, g, .17, .9, 3.) * v, at, n), p)
    yield 107, "junta", sala(fim(x, .1)), z, -18
    # dedo molhado passa na borda fina
    seed(32); t = T(.34); x = borda(t, smooth(t, [(0, 830), (.09, 988), (.34, 988)]), [(0, 0), (.03, .5), (.085, 1), (.13, .4), (.24, .08), (.34, 0)], .75, 11)
    yield 111, "linha", sala(x), .06, -22
    # a borda cresce e a taça grande se abre: os modos entram do grave ao agudo
    seed(33); t = T(.98); z = q(118, 114.5); n = len(t); k = T(.98 - z + .012)
    x = .6 * borda(t, smooth(t, [(0, 318), (z, 330), (.98, 330)]), [(0, 0), (z * .5, .25), (z, 1), (z + .07, .6), (z + .25, .15), (z + .45, 0), (.98, 0)], .35, 7)
    x += late(1.25 * batida(k, 330., .27, 1.45, 2.2, 1.6, .011), z - .012, n)
    yield 118, "abre", sala(fim(x, .35), .12), z, -12.5
    # água no fundo da taça: inclina e a nota escorrega
    seed(34); t = T(.50); f = 660 * smooth(t, [(0, 1), (.03, 1), (.11, .86), (.19, 1.03), (.27, .97), (.5, 1)])
    x = batida(t, f, .15, .75, 4, .7) + .18 * umido(t, smooth(t, [(0, 0), (.05, 90), (.2, 30), (.3, 0), (.5, 0)]), 1500, .25)
    yield 129, "olha", sala(st(fim(x, .12), smooth(t, [(0, 0), (.15, -.3), (.5, -.3)]))), .0, -21
    # três taças enchem de som e a mão as cala quando a leva de cartas chega: crescem sem ataque, o agudo por último, cada uma mais alta
    seed(35); t = T(.86); x = np.zeros((len(t), 2))
    for f, c, p, v, l in ((415, .273, -.45, .75, .26), (554, .39, 0, .88, .20), (659, .54, .4, 1., .22)):   # chegam à mão nos quadros 141, 144,5 e 149
        y = np.zeros(len(t)); k = t - c; sobe = smooth(t, [(0, 0), (c - l, 0), (c - .5 * l, .45), (c - .04, .7), (c, 1), (.86, 1)])
        for i, m in enumerate(TACA):
            e = sobe * np.where(k < 0, np.exp(k / (.5 * l / (1 + .5 * i))), np.exp(-k / (.055 / (1 + .3 * i)))); b_ = 5 + 3 * i
            y += [.6, 1, .9, .6, .3][i] * e * (np.sin(2 * np.pi * (f * m - b_ / 2) * t + i) + .6 * np.sin(2 * np.pi * (f * m + b_ / 2) * t + 2 * i)) * (1 + .3 * jit(len(t), 18))
        couro = bp(pink(len(t)), 350, 2600) * np.where(k < 0, .10 * sobe * np.exp(np.minimum(k, 0) / .05), np.exp(-np.maximum(k, 0) / .012))   # a palma que cala a taca
        x += st(v * (y + .9 * couro), p)
    yield 135.5, "recolhe", sala(x), .09, -18.5
    # o cabo de madeira corre de volta pela borda e para
    seed(36); t = T(.42); n = len(t); rate = smooth(t, [(0, 70), (.05, 210), (.11, 150), (.135, 30), (.14, 0), (.42, 0)]); ts = marcha(t, rate, .2)
    ex = pulsos(n, ts, kit.rng.lognormal(-.2, .35, len(ts)), .0009) + .10 * bp(pink(n), 700, 5000) * smooth(t, [(0, 0), (.05, 1), (.12, .6), (.145, 0), (.42, 0)])
    add_at(ex, pulsos(480, [.001], [2.2], .0014), .135)
    m = [f * 494 for f in TACA]; x = even(res(ex, m + [900, 1450, 2350], [.09, .07, .045, .025, .012, .004, .003, .002], [.6, 1, 1, .8, .5, .5, 1.2, 1.1])); x = hp(x, 480)
    yield 152, "vira", sala(st(fim(x, .12), smooth(t, [(0, .4), (.06, .2), (.14, -.5), (.42, -.5)]))), .07, -18
    # a taça canta junto com o olhar: a nota sobe com ele, e cada carta vista dá um brilho próprio
    seed(37); t = T(1.0); n = len(t); z0 = 156.5; u = smooth(t, [(q(f, z0), v) for f, v in OLHAR]); f = 494 * 2 ** (u * 7 / 12)
    w = np.ones(n) * .72
    for c in VISTAS: k = t - q(c, z0) - .012; w += .38 * np.exp(-(k / .016) ** 2)
    x = borda(t, f, [(0, 0), (.05, .5), (.16, .75), (.44, 1), (.52, .8), (.64, .36), (.80, .08), (.95, 0), (1., 0)], .42, 3) * w
    for i, c in enumerate(VISTAS):
        k = T(.16); g = 494 * 2 ** (np.interp(q(c, z0), t, u) * 7 / 12) * [2.77, 5.18, 4.1, 2.77, 5.18, 3.3, 4.1, 5.18][i]
        add_at(x, (np.sin(2 * np.pi * g * k) + .5 * np.sin(2 * np.pi * g * 1.006 * k + 1)) * np.exp(-k / .035) * (1 - np.exp(-k / .004)), q(c, z0), .3)
    yield 157, "varre", sala(st(x, .6 * (2 * u - 1))), q(157, z0), -17
    # a mão fecha em volta da taça: a nota se abafa, zumbe nos dedos e morre na palma
    seed(38); t = T(.66); z = q(189, 184); n = len(t); f = 370 * smooth(t, [(0, 1), (z, .975), (.66, .95)])
    x = borda(t, f, [(0, 0), (.06, .55), (z - .05, .8), (z, .55), (z + .03, .12), (z + .12, .03), (.3, 0), (.66, 0)], .25, 6)
    zum = np.sin(2 * np.pi * np.cumsum(f) / SR); zum = bp(np.maximum(zum, .55) * (1 + .5 * jit(n, 60)), 700, 3800) * smooth(t, [(0, 0), (z - .06, 0), (z - .015, 1), (z + .03, .3), (z + .07, 0), (.66, 0)])
    x += .5 * even(zum) + 1.0 * slap(t, z - .004, 220, 1500, .022) + late(.8 * batida(T(.45), 277.5, .075, .8, 2, .8), z - .004, n)
    yield 189, "fecha", sala(fim(x, .15)), z, -15.5


# ---------------- c: astrolábio de latão
CAIXA = ([430, 690, 1080], [.016, .012, .008], [1., .9, .7])
def latao(f, tau, a=1.): return ([f * r for r in (1, 1.53, 2.18, 2.94, 4.07, 5.3)], [tau / (1 + .35 * i) for i in range(6)], [a * v for v in (1, .9, .8, .6, .4, .25)])
def trava(sec, f, peso=1., folga=.011, tau=.03, caixa=CAIXA):
    """Lingueta de latão: escorrega, bate, ricocheteia na folga e a caixa responde."""
    t = T(sec); n = len(t); r = kit.rng; at = .03
    ex = pulsos(n, [at, at + folga, at + folga * 2.2], [1, -.55, .22], .0007 / peso ** .3) + .05 * noise(n) * np.exp(-np.maximum(t - at, 0) / .006) * (t >= at)
    ex += .012 * bp(noise(n), 1500, 7000) * np.exp(-((t - at + .008) / .010) ** 2)
    return fim(even(res(ex, *latao(f, tau))) * .9 + peso * .8 * even(res(ex, *caixa)) + .5 * max(peso - .45, 0) * 1.5 * np.roll(body(t, 175, 90, .012, .028, .0015), int(at * SR)) * (t >= at), .05)
def raspa(t, f, env, rough=.6):
    """Latão correndo em latão: atrito fino que acorda os modos da chapa."""
    n = len(t); ex = noise(n) * (1 + rough * jit(n, 55)).clip(.03) * np.maximum(smooth(t, env), 0)
    return even(res(ex, *latao(f, .006)) + .5 * res(ex, [f * .41, f * .63], [.005, .004], [1, 1])) * np.maximum(smooth(t, env), 0) ** .5
def dentes(t, rate, f, env, tau=.007, corpo=.6, solt=.13, w=.0005, caixa=CAIXA):
    """Engrenagem fina: dente contra dente, nenhum igual ao outro, com a roda um pouco excêntrica."""
    n = len(t); r = kit.rng; ts = marcha(t, rate, solt); e = np.interp(ts, t, np.maximum(smooth(t, env), 0))
    am = e * (1 + .3 * np.cos(2 * np.pi * np.arange(len(ts)) / 7.3)) * r.lognormal(0, .28, len(ts)) * np.where(np.arange(len(ts)) % 2, .72, 1)
    ex = pulsos(n, ts, am, w); add = pulsos(n, ts + .0022, -.4 * am, w)
    at = .012 * noise(n) * np.maximum(smooth(t, env), 0)
    return res(ex + add + at, *latao(f, tau)) + corpo * res(ex, *caixa)
def caixa(f, tau=.014): return ([f, f * 1.62, f * 2.5], [tau, tau * .75, tau * .5], [1., .9, .7])


def c():
    # três linguetas se travam, cada uma maior, e a terceira prende tudo
    seed(41); t = T(.50); z = q(107, 101.3); n = len(t); x = np.zeros((n, 2))
    for p, f, c_, v, pe, fo, ta in ((-.5, 2150, 102, .55, .5, .008, .02), (.5, 1720, 104.5, .7, .8, .010, .026), (0, 1240, 107, 1., 1.3, .014, .042)):
        x += st(late(trava(.27, f, pe, fo, ta) * v, max(0, q(c_, 101.3) - .03), n), p)
    x += st(.13 * raspa(t, 1500, [(0, 0), (.05, .6), (z - .02, 1), (z + .01, 0), (.5, 0)]))
    yield 107, "junta", sala(fim(x)), z, -17.5
    # a régua corre para os lados e encosta no fim
    seed(42); t = T(.32); n = len(t); x = .8 * raspa(t, smooth(t, [(0, 1), (.32, 1)])[0] * 1480, [(0, 0), (.03, .6), (.085, 1), (.1, .25), (.13, 0), (.32, 0)], .5)
    x += .5 * late(trava(.2, 2300, .15, .006, .016, caixa(1300, .006)), .066, n); x = lp(hp(x, 900), 7000)
    yield 111, "linha", sala(fim(x)), .06, -21.5
    # a íris abre: as lâminas correm uma sobre a outra em leque, o anel gira e para, e o latão fica soando um instante
    seed(43); t = T(.85); z = q(119, 116.3); n = len(t); N = 18
    ts = .02 + (z + .012 - .02) * (np.arange(N) / (N - 1)) ** .8 + kit.rng.normal(0, .0012, N); x = np.zeros((n, 2))
    for i, at in enumerate(ts):
        g = np.zeros(int(.12 * SR)); g += pulsos(len(g), [.001], [1], .0005) + .03 * noise(len(g)) * np.exp(-T(.12) / .010)
        x += st(late(even(res(g, *latao(1150 * (1 + .07 * i), .011 + .0006 * i))) * (.35 + .55 * np.sin(np.pi * (i + 2) / (N + 2))), at, n), .7 * (-1) ** i * i / N)
    f = raspa(t, 1750, [(0, 0), (.03, .4), (z, 1), (z + .045, .45), (z + .08, .05), (.25, 0), (.85, 0)], .5)
    anel = np.zeros(n); ex = pulsos(n, [z + .002, z + .016, z + .027], [1, -.5, .2], .0009) + .02 * noise(n) * np.exp(-np.maximum(t - z, 0) / .008) * (t > z)
    anel = even(res(ex, [610, 934, 1412, 2105, 2870, 3960], [.10, .12, .10, .075, .05, .03], [.8, 1, 1, .7, .5, .3])) + .8 * even(res(ex, *CAIXA)) + .7 * thud_at(t, z, 150, 90, .015, .045)
    yield 119, "abre", sala(fim(x + st(.5 * f + 1.15 * anel), .2), .12), z, -13
    # engrenagem miúda gira a lente para o campo e assenta
    seed(44); t = T(.36); rate = smooth(t, [(0, 25), (.08, 105), (.16, 70), (.23, 14), (.24, 0), (.36, 0)])
    eo = [(0, .3), (.07, 1), (.16, .7), (.23, .5), (.36, .0)]; x = even(dentes(t, rate, 2600, eo, .005, .7, .24, caixa=caixa(1050, .007))) + .34 * raspa(t, 1250, [(0, 0), (.07, 1), (.16, .6), (.235, .1), (.25, 0), (.36, 0)], .7)   # a roda desliza no eixo enquanto os dentes passam
    yield 130, "olha", sala(st(fim(x), smooth(t, [(0, 0), (.15, -.3), (.36, -.3)]))), .08, -21
    # dá corda três vezes: a catraca corre, a mola estica mais a cada volta
    seed(45); t = T(.80); n = len(t); x = np.zeros((n, 2)); r = kit.rng
    for c_, d, f, p, v in ((.02, .15, 1020, -.45, .78), (.205, .13, 1290, 0, .9), (.345, .15, 1610, .4, 1.)):
        k = T(d + .16); ra = smooth(k, [(0, 42), (d * .55, 88), (d, 52), (d + .004, 0), (d + .16, 0)])
        g = dentes(k, ra, f, [(0, .45), (d * .6, 1), (d, .9), (d + .16, .0)], .010, 1.3, .08, .0011, caixa(f * .44, .012))
        mola = even(glide(noise(len(k)) * (1 + .6 * jit(len(k), 50)).clip(.05), f * .36 * smooth(k, [(0, .85), (d, 1.25), (d + .16, 1.2)]), 16) + .7 * glide(noise(len(k)), f * .98 * smooth(k, [(0, .85), (d, 1.25), (d + .16, 1.2)]), 18)) * smooth(k, [(0, 0), (d * .6, .8), (d, 1), (d + .03, .2), (d + .1, 0), (d + .16, 0)])
        x += st(late(lp(v * (even(g) + .75 * mola), 5200), c_, n), p)
    yield 135.5, "recolhe", sala(fim(x)), .11, -18
    # a lente gira solta para o outro lado e encosta no batente
    seed(46); t = T(.36); n = len(t); rate = smooth(t, [(0, 90), (.05, 330), (.10, 210), (.13, 80), (.134, 0), (.36, 0)])
    x = even(dentes(t, rate, 1850, [(0, .3), (.05, 1), (.13, .6), (.36, 0)], .003, .25, .07, .0007, caixa(980, .004))) * .8 + .25 * raspa(t, 2600, [(0, 0), (.05, 1), (.12, .5), (.14, 0), (.36, 0)], .4) + .95 * late(trava(.2, 1480, .7, .009, .022, caixa(560, .012)), .104, n)
    yield 152, "vira", sala(st(fim(x), smooth(t, [(0, .4), (.06, .2), (.14, -.5), (.36, -.5)]))), .07, -18
    # a lente corre no trilho da esquerda para a direita, com oito encaixes pequenos, todos diferentes
    seed(47); t = T(.88); n = len(t); z0 = 156.5; u = smooth(t, [(q(f, z0), v) for f, v in OLHAR])
    e = smooth(t, [(0, 0), (.04, .5), (.15, .8), (.30, 1), (.44, .9), (.49, .4), (.54, .12), (.7, 0), (.88, 0)])
    ex = noise(n) * (1 + .6 * jit(n, 40)).clip(.05) * e; f = 520 + 420 * u
    rol = even(faixa(ex, f, 6) + .8 * faixa(ex, f * 2.3, 9) + .5 * faixa(ex, f * 4.4, 9) + .2 * faixa(ex, f * 7.9, 6))
    x = .6 * rol * e ** .5
    for i, cc in enumerate(VISTAS):
        g = trava(.16, [1320, 1710, 1490, 1950, 1610, 2240, 1830, 2480][i], [.5, .35, .6, .4, .5, .35, .5, .8][i], .006 + .0012 * (i % 3), .014 + .002 * (i % 4) + (.02 if i == 7 else 0), caixa([610, 820, 700, 930, 760, 1050, 880, 640][i], .009))
        add_at(x, g, q(cc, z0) - .03, [.4, .34, .45, .4, .46, .4, .5, .8][i])
    yield 157, "varre", sala(st(fim(x), .6 * (2 * u - 1))), q(157, z0), -17.5
    # a íris se fecha de fora para dentro e a trava final cai
    seed(48); t = T(.60); z = q(189, 184.3); n = len(t); N = 14; x = np.zeros((n, 2))
    ts = .015 + (z - .03) * (np.arange(N) / (N - 1)) ** .75
    for i, at in enumerate(ts):
        g = pulsos(int(.1 * SR), [.001], [1], .0006) + .03 * noise(int(.1 * SR)) * np.exp(-T(.1) / .009)
        x += st(late(even(res(g, *latao(2150 * (1 - .038 * i), .009))) * (.22 + .3 * i / N), at, n), .7 * (-1) ** i * (1 - i / N))
    x += st(.35 * raspa(t, 1150, [(0, 0), (.06, .5), (z - .02, 1), (z + .005, 0), (.6, 0)], .5) + late(1.3 * trava(.4, 860, 1.7, .016, .05, caixa(395, .020)), z - .03, n))
    yield 189, "fecha", sala(fim(x, .12)), z, -15.5
