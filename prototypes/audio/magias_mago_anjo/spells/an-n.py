"""Bênção Eterna (Eterna do Anjo). O coro de vozes.
Quadros vistos: 146, 149 e 151 os três 3 encostam (um som só, três batidas); 164 batem na mesa e ela incha; 172 a luz estoura;
212, 228 e 248 cada anel toca uma carta; 258 os anéis viram o sol e os raios giram até 276; 283 o sol cai na mão; 286 o +1."""
from kit import *
NAMES = {"b": "Coro de vozes"}


# ---------------------------------------------------------------- comum
def st(n): return np.zeros((n_of(n), 2))


def put(dst, x, at, g=1., pan=0.):
    """Soma um som mono num lugar do palco (-1 esquerda, 1 direita)."""
    a = (pan * .6 + 1) * np.pi / 4
    i = int(round(at * SR)); k = min(len(x), len(dst) - i)
    if k > 0:
        dst[i:i + k, 0] += x[:k] * g * np.cos(a) * 1.414; dst[i:i + k, 1] += x[:k] * g * np.sin(a) * 1.414


def sala(r, x, wet=.1, tau=.1): return np.stack([room(r, x[:, 0], wet, tau), room(r, x[:, 1], wet, tau)], 1)


def cauda(x, s=.09):
    """Um respiro no fim, para a sala morrer sozinha."""
    return np.concatenate([x, st(s)])


def junta(partes, sec):
    """As três cartas que encostam quase juntas são um gesto só, com três batidas diferentes."""
    o = st(sec)
    for y, at, g in partes: k = int(at * SR); m = min(len(y), len(o) - k); o[k:k + m] += g * y[:m] / (np.sqrt((y ** 2).mean(1).max()) + 1e-9)
    return o


def fim(x, at, d, k=.22):
    """A mão cala o som: some suave a partir de "at"."""
    t = np.arange(len(x)) / SR
    return x * (np.exp(-np.maximum(t - at, 0) / (d * k)) * (.5 + .5 * np.cos(np.pi * np.clip((t - at) / d, 0, 1))))[:, None]


# ---------------------------------------------------------------- b: vozes
#        ressonâncias da boca: (Hz, largura, força em dB)
VOG = {"a": [(740, 95, 0), (1180, 110, -4), (2650, 170, -6), (3300, 200, -7), (4300, 320, -18)],
       "o": [(460, 80, 0), (880, 110, -3), (2500, 170, -12), (3200, 200, -12), (4200, 320, -24)],
       "e": [(580, 95, 0), (1760, 140, -4), (2500, 180, -7), (3350, 220, -9), (4400, 320, -19)],
       "u": [(360, 85, 0), (760, 110, -5), (2300, 180, -18), (3100, 220, -19), (4200, 320, -32)],
       "m": [(260, 75, 0), (1000, 170, -11), (2150, 240, -16), (3000, 300, -22), (4200, 400, -42)]}
CR = 96


def boca(path, tc):
    """Da sequência [(instante, vogal)] para as ressonâncias no tempo."""
    ts = [p[0] for p in path]; V = np.array([VOG[p[1]] for p in path], float)
    return np.stack([np.stack([smooth(tc, list(zip(ts, V[:, i, j]))) if len(ts) > 1 else np.full(len(tc), V[0, i, j]) for j in range(3)]) for i in range(5)])


def ganho(B, f, tam):
    g = 0.
    for F, W, A in B: g = g + 10 ** (A / 20) / np.sqrt(1 + ((f - F * tam) / (W * tam * .5)) ** 2)
    return g


def cantor(r, sec, f0, path, env, tam=1., ar=.1, vib=1.):
    """Uma pessoa: pregas vocais (harmônicos que tremem) mais sopro, pela mesma boca."""
    n = n_of(sec); t = np.arange(n) / SR; tc = np.arange(0, n + CR, CR) / SR; m = len(tc)
    wob = lambda f: (lambda x: x / x.std())(signal.sosfiltfilt(signal.butter(2, f, "low", fs=SR / CR, output="sos"), r.standard_normal(m + 400))[200:200 + m])
    e = np.maximum(smooth(tc, env), 0)
    cents = vib * 32 * np.sin(2 * np.pi * np.cumsum(r.uniform(4.9, 6.) * (1 + .06 * wob(2.))) * CR / SR + r.uniform(0, 6.28)) * sstep((tc - .12) / .35) + 7 * wob(3.) + 4 * wob(25.) + r.normal(0, 6)
    fc = smooth(tc, f0) * 2 ** (cents / 1200); f = np.interp(t, tc, fc); ph = 2 * np.pi * np.cumsum(f) / SR + r.uniform(0, 6.28)
    B = boca(path, tc); shim = 1 + .07 * wob(20.); x = np.zeros(n)
    for k in range(1, int(6500 / fc.min()) + 1):
        fk = fc * k; a = ganho(B, fk, tam) * k ** -(.78 + .55 * (1 - e / max(e.max(), 1e-9))) * (fk < 7500)
        x += np.interp(t, tc, a * e * shim) * np.sin(k * ph + .35 * k ** .5)
    x /= np.sqrt((x ** 2).mean()) + 1e-9
    fr, tt, z = signal.stft(r.standard_normal(n), SR, nperseg=1024, noverlap=768); at = np.clip((tt * SR / CR).astype(int), 0, m - 1)
    G = np.stack([ganho(B[:, :, j], fr, tam) for j in at], 1) * (fr[:, None] / 1000 + .15) ** .35 / (1 + (fr[:, None] / 7500) ** 6)
    b = signal.istft(z * G, SR, nperseg=1024, noverlap=768)[1]; b = fit(b, n) * np.interp(t, tc, e) * (.65 + .35 * np.cos(ph))
    return x + ar * b / (b.std() + 1e-9)


def coro(r, sec, vozes, path, env, ar=.1, vib=1., frouxo=.02):
    """vozes: (curva da nota, tamanho da boca, lugar, força). Cada pessoa entra um pouco fora e canta um pouco fora."""
    x = st(sec)
    for f0, tam, pan, g in vozes:
        d = abs(r.normal(0, frouxo)); tt = tam * r.uniform(.97, 1.03)
        put(x, fade_edges(cantor(r, sec - d, f0 if isinstance(f0, list) else [(0, f0), (sec, f0)], path, env, tt, ar, vib), .004, .04), d, g, pan)
    return x


def sopro(r, sec, env, lo=500, hi=5200):
    """Ar saindo da boca aberta: o h antes do a."""
    t = T(sec); x = np.zeros(len(t))
    for F, W, a in ((800, 300, 1.), (1300, 350, .8), (2700, 600, .55), (4200, 1200, .3)): x += a * normalize(bp(r.standard_normal(len(t)), F - W / 2, F + W / 2, 1))
    return normalize(x * np.maximum(smooth(t, env), 0))


D3, A3, D4, Fs4, A4, D5_, = 146.8, 220., 293.7, 370., 440., 587.3


def b():
    P = []
    for i, (q, f, tam, p) in enumerate([(146, D3, .95, -.6), (149, A3, 1.0, 0), (151, D4, 1.12, .6)]):   # três pessoas, uma sílaba curta cada: mo, má, mé
        r = seed(200 + i); d = [.24, .26, .46][i]; v = "oae"[i]
        x = coro(r, d, [([(0, f * .93), (.05, f), (d, f * .98)], tam, p, 1.), ([(0, f * .94), (.055, f), (d, f * .975)], tam * 1.06, p * .5, .55)], [(0, "m"), (.035, "m"), (.07, v), (.13, v), (.21 if i < 2 else .3, "m"), (d, "m")], [(0, 0), (.03, .3), (.075, 1), (.13, .6), (d * .7, .22), (d, 0)], .14, .2, .004)
        P.append((sala(r, cauda(x), .08, .07), (q - 146) / 30, [.85, .95, 1.][i]))
    yield 146, "tres", junta(P, .74), .07, -19.5
    r = seed(210); h = 8 / 30; d = 1.4
    V = [(D3, .93, -.5, 1.), (D3, .96, .3, .7), (A3, .96, .4, 1.), (D4, 1., -.2, 1.), (D4, 1.03, .6, .8), (Fs4, 1.12, -.7, .8), (A4, 1.16, .2, .7), (A4, 1.14, .8, .5)]
    V = [([(0, f * .84), (.12, f * .86), (h - .01, f), (h + .45, f), (d, f * .84)], *w) for f, *w in V]
    x = coro(r, d, V, [(0, "m"), (h - .09, "m"), (h, "a"), (h + .3, "a"), (h + .65, "o"), (d, "u")], [(0, 0), (.02, .3), (.1, .14), (h - .08, .22), (h + .015, 1), (h + .13, .78), (h + .4, .3), (h + .75, .08), (d, 0)], .13, .8, .006)
    put(x, sopro(r, .7, [(0, 0), (.1, 1), (.17, .5), (.4, .2), (.7, 0)]), h - .1, 3.2)
    yield 172, "clarao", sala(r, x, .1, .1), h, -13
    P = [([(D3, .94, -.5, 1.), (D4, 1., -.2, 1.), (D4, 1.05, -.7, .8)], "u", "o"), ([(Fs4 / 2, .96, -.4, 1.), (Fs4, 1.1, .1, 1.), (Fs4, 1.14, -.3, .8)], "u", "e"), ([(A3, .97, 0, .9), (A4, 1.15, .5, 1.), (A4, 1.18, .8, .8)], "o", "a")]
    for i, (q, pre) in enumerate(((212, 5), (228, 4), (248, 5))):                      # a cada anel entra mais uma voz, a boca abre com o anel
        r = seed(220 + i); h = pre / 30; d = 1.; v, o, c = P[i]
        x = coro(r, d, [([(0, f * .94), (.09, f), (d, f)], *w) for f, *w in v], [(0, "m"), (h * .5, o), (h + .03, c), (.5, c), (d, o)], [(0, 0), (.05, .22), (h - .03, .55), (h + .015, 1), (h + .12, .66), (h + .32, .3), (d, 0)], .12, .7, .006)
        put(x, sopro(r, .2, [(0, 0), (.05, 1), (.2, 0)]), h - .04, 1.4, [-.5, 0, .5][i])
        yield q, f"pulso{i}", sala(r, x, .09, .09), h, -18 + .7 * i
    r = seed(230); h = 4 / 30; d = .95
    V = [(D4, 1., -.7, .8), (A3, .97, .5, .8), (D3, .94, -.1, .6), (Fs4, 1.1, .2, .9), (Fs4, 1.13, -.2, .6), (A4, 1.15, .7, 1.), (A4, 1.17, -.5, .7), (D5_, 1.2, 0, .9), (D5_, 1.17, -.8, .6)]
    x = coro(r, d, V, [(0, "o"), (h, "a"), (.25, "e"), (.38, "a"), (.5, "e"), (.62, "a"), (.74, "o"), (d, "u")], [(0, 0), (h * .6, .6), (h + .02, 1), (.28, .78), (.6, .66), (.74, .34), (d, 0)], .1, 1.1, .008)   # a boca gira: a, é, a, é
    yield 258, "sol", sala(r, cauda(x), .1, .1), h, -15.5
    r = seed(240); h = 7 / 30; d = .53                                                # o acorde vira uma pessoa só, desce e fecha a boca na mão; +1 é um "hm" que sobe
    G = lambda k: [(0, Fs4 * k), (.05, Fs4 * k * .98), (h, A3 * k), (.3, A3 * k * .985), (.335, D4 * k * .96), (.37, D4 * k * 1.005), (d, D4 * k)]
    x = coro(r, d, [(G(1.), 1.1, .1, 1.), (G(.997), 1.02, .4, .7)], [(0, "a"), (.12, "u"), (h - .02, "u"), (h + .03, "m"), (.31, "m"), (.35, "e"), (.43, "m"), (d, "m")],
             [(0, 0), (.04, .3), (.15, .5), (h + .005, 1), (.27, .5), (.315, .04), (.35, .5), (.42, .24), (d, 0)], .14, .15, .003)
    yield 283, "mao", sala(r, cauda(x), .07, .06), h, -19.5
