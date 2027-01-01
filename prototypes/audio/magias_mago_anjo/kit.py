"""Instrumentos para os sons das magias, 48 kHz. Besta = sons aprovados neste jogo; Egistone = sons aprovados no outro jogo do criador."""
import numpy as np
from scipy import signal
from scipy.interpolate import PchipInterpolator
SR = 48000
rng = np.random.default_rng(1)


def seed(k):
    """Chame no começo de cada som: o mesmo número dá sempre o mesmo som."""
    global rng
    rng = np.random.default_rng(k)
    return rng


# ======== do Neo (aprovados na Besta). Usam o rng global; whoosh/pull/slap/thud_at/grind/voice
def T(d): return np.arange(int(d * SR)) / SR


def noise(n): return rng.standard_normal(n)


def sos(x, kind, f, o=2): return signal.sosfilt(signal.butter(o, f, kind, fs=SR, output="sos"), x)


def smooth(t, pts):
    a = np.array(pts, float)
    return PchipInterpolator(a[:, 0], a[:, 1])(np.clip(t, a[0, 0], a[-1, 0]))


def pink(n):
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = f[1]
    x = np.fft.irfft(np.fft.rfft(noise(n)) / np.sqrt(np.maximum(f, 40)), n)
    return x / x.std()


def glide(x, fc, q):
    """Passa-faixa que desliza sem degrau: filtro de estado, amostra a amostra."""
    g = np.tan(np.pi * np.clip(fc, 30, 16000) / SR)
    k = 1 / np.broadcast_to(q, len(x))
    y = np.empty(len(x))
    a = b = 0.
    for i in range(len(x)):
        gi, ki = g[i], k[i]
        v = gi * (x[i] - (ki + gi) * a - b) / (1 + gi * (gi + ki))
        bp = v + a
        a = bp + v
        v = gi * bp
        lp = v + b
        b = lp + v
        y[i] = bp * ki
    return y


def alive(n, f=14, depth=.25):
    """A mão nunca é igual: o volume respira devagar."""
    x = sos(noise(n + SR), "low", f)[SR:]
    return 1 + depth * np.clip(x / x.std(), -2, 2) / 2


def body(t, f, kick, fall, dec, att=.004):
    return np.sin(2 * np.pi * np.cumsum(f + kick * np.exp(-t / fall)) / SR) * (1 - np.exp(-t / att)) * np.exp(-t / dec)


def even(x): return x / (np.sqrt(np.convolve(x ** 2, np.ones(1200) / 1200, "same").max()) + 1e-9)


def whoosh(t, f0, f1, pk, q=1.6):
    """Uma lâmina corta o ar: sobe até "pk" e passa."""
    m = len(t)
    d = t[-1]
    e = smooth(t, [(0, 0), (pk * .6, .35), (pk, 1), (pk + (d - pk) * .4, .35), (d, 0)])
    f = smooth(t, [(0, f0), (pk, f1), (d, f0 * .8)])
    return (glide(pink(m), f, q) + .5 * glide(pink(m), f * 1.9, 2.) + .35 * glide(pink(m), f * .5, 1.2)) * e * alive(m, 10, .2)


def four(d, f0, f1, pk, gap, q=1.8):
    """As quatro garras passam quase juntas."""
    t = T(d)
    x = np.zeros(len(t) + int(4 * gap * SR))
    for i in range(4):
        w = whoosh(t, f0 * (1 + .12 * i), f1 * (1 + .16 * i), pk, q) * (1 - .12 * i)
        k = int(i * gap * SR)
        x[k:k + len(w)] += w
    return even(x)


def thud_at(x, at, f, kick, fall, dec):
    """O corpo grave que chega com a garra, no instante "at"."""
    t = np.arange(len(x)) / SR
    return np.roll(body(t, f, kick, fall, dec), int(at * SR)) * (t >= at)


def grind(t, f0, f1, env, q=.9, rough=.6):
    """Pedra raspando em pedra: grave, densa, áspera sem degrau."""
    m = len(t)
    f = smooth(t, [(0, f0), (t[-1], f1)])
    e = smooth(t, env)
    return even((glide(pink(m), f, q) + .55 * glide(pink(m), f * 2.7, 1.3) + .25 * glide(pink(m), f * 6, 1.5)) * alive(m, 38, rough) * np.maximum(e, 0))


def debris(t, at, dec, lo, hi):
    """O estouro da batida, no instante "at"."""
    k = np.maximum(t - at, 0)
    return even(sos(pink(len(t)), "band", [lo, hi]) * np.exp(-k / dec) * (t >= at) * (1 - np.exp(-k / .002)))


def fit(x, n): return np.concatenate([x, np.zeros(max(0, n - len(x)))])[:n]


def late(x, at, n):
    y = np.zeros(n); k = int(at * SR); m = min(len(x), n - k); y[k:k + m] = x[:m]; return y


def pull(t, f0, f1, env, q=7., creak=.45):
    """Tendão esticando: ruído em ressonâncias estreitas que sobem juntas, com um ranger lento."""
    m = len(t); f = smooth(t, [(0, f0), (t[-1] * .75, f1), (t[-1], f1 * .8)])
    x = sum(a * glide(pink(m), f * k, q * (1 + .2 * i)) for i, (k, a) in enumerate([(1, 1), (1.52, .8), (2.31, .7), (3.4, .5)]))
    return even(x * alive(m, 24, creak) * np.maximum(smooth(t, env), 0))


def slap(t, at, lo, hi, dec):
    """Couro batendo: corpo macio, sem estalo."""
    k = np.maximum(t - at, 0)
    return even(sos(pink(len(t)), "band", [lo, hi]) * np.exp(-k / dec) * (t >= at) * (1 - np.exp(-k / .004)))


def voice(t, f0, mouth, env, dirt=.8):
    """Garganta: pulsos macios e irregulares, mais sopro que pulsa junto, pela boca que se abre."""
    m = len(t)
    f = smooth(t, f0) * (1 + .07 * (alive(m, 18, 1.) - 1) + .05 * (alive(m, 55, 1.) - 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    puls = np.exp(1.1 * (np.cos(ph) - 1)); sub = .72 + .28 * np.cos(ph / 2 + .6 * alive(m, 9, 1.))
    # a voz só passa pela ressonância grave; do médio para cima é sopro, senão os pulsos viram zumbido
    breath = dirt * pink(m) * (.35 + .9 * puls * sub)
    src = sos((puls - puls.mean()) * sub * 1.6, "low", 700) + breath
    o = smooth(t, mouth)
    x = glide(src, 260 + 480 * o, 2.2) + .9 * glide(src, 780 + 620 * o, 2.6) + .7 * glide(breath, 2100 + 700 * o, 2.) + .3 * glide(breath, 3600 + 0 * o, 1.6)
    return even(np.tanh(1.6 * even(x) * 2) * np.maximum(smooth(t, env), 0) * alive(m, 16, .25))


# ======== do Egistone. Recebem rng (ou seed) como argumento
def normalize(x, peak=1.0):
    m = float(np.max(np.abs(x)))
    return x * (peak / m) if m > 1e-12 else x


def bp(x, lo, hi, order=2):
    hi = min(SR * 0.45, hi)
    return signal.sosfilt(signal.butter(order, [max(20.0, lo), hi], btype="bandpass", fs=SR, output="sos"), x)


def lp(x, fc, order=2):
    return signal.sosfilt(signal.butter(order, fc, btype="lowpass", fs=SR, output="sos"), x)


def hp(x, fc, order=2):
    return signal.sosfilt(signal.butter(order, fc, btype="highpass", fs=SR, output="sos"), x)


def sat(x, drive=1.25):
    m = float(np.max(np.abs(x)))
    if m < 1e-12:
        return x
    y = np.tanh(x / m * drive) / np.tanh(drive)
    return y * m


def env_ad(n, attack_s, tau_s, hold_s=0.0):
    t = np.arange(n) / SR
    a = 1.0 - np.exp(-t / max(attack_s, 1e-4))
    d = np.exp(-np.maximum(0.0, t - hold_s) / max(tau_s, 1e-4))
    return a * d


def fade_edges(x, fin=0.0015, fout=0.03):
    x = x.copy()
    ni = min(len(x), max(1, int(fin * SR)))
    no = min(len(x), max(1, int(fout * SR)))
    x[:ni] *= 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, ni))
    x[-no:] *= 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, no))
    return x


def n_of(sec):
    return int(round(SR * sec))


def add_at(dst, src, at_s, gain=1.0):
    i0 = int(round(at_s * SR))
    if i0 >= len(dst):
        return
    n = min(len(src), len(dst) - i0)
    dst[i0:i0 + n] += src[:n] * gain


def thud(sec, f0, f1, tau, amp=1.0, attack=0.002):
    """Pitch-dropping low thump (sine sweep f0 -> f1 with exponential decay)."""
    t = np.arange(n_of(sec)) / SR
    f = f1 + (f0 - f1) * np.exp(-t / max(0.01, tau * 0.8))
    ph = 2.0 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * amp * env_ad(len(t), attack, tau)


def noise_burst(rng, sec, lo, hi, tau, attack=0.001, hold=0.0, amp=1.0):
    n = n_of(sec)
    x = rng.standard_normal(n)
    x = bp(x, lo, hi)
    return normalize(x, 1.0) * amp * env_ad(n, attack, tau, hold)


def partials(rng, sec, freqs, decays, amps, attack=0.001):
    n = n_of(sec)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f, d, a in zip(freqs, decays, amps):
        ph = rng.uniform(0.0, 2.0 * np.pi)
        det = f * (1.0 + rng.uniform(-0.012, 0.012))
        out += a * np.sin(2.0 * np.pi * det * t + ph) * env_ad(n, attack, d)
    return out


def grains(rng, total_s, count, t0, t1, lo, hi, decay_ms=(4.0, 12.0), amp_pow=1.6, boost_tail=0.0):
    """Scatter `count` short filtered ticks between t0 and t1 (rubble / crumbs)."""
    n = n_of(total_s)
    out = np.zeros(n)
    for i in range(count):
        u = rng.uniform(0.0, 1.0) ** (1.0 + boost_tail)
        at = t0 + (t1 - t0) * u
        g = rng.uniform(lo, hi)
        tau = rng.uniform(decay_ms[0], decay_ms[1]) / 1000.0
        ln = min(n_of(tau * 6.0), n_of(0.09))
        e = env_ad(ln, rng.uniform(0.0004, 0.0012), tau)
        x = rng.standard_normal(ln)
        lo_b = max(120.0, g * 0.55)
        hi_b = min(SR * 0.45, g * 1.8)
        x = bp(x, lo_b, hi_b, order=2)
        a = (1.0 - u) ** amp_pow * rng.uniform(0.55, 1.0)
        add_at(out, normalize(x, 1.0) * e * a, at, 1.0)
    return out


BAR = [1.0, 2.756, 5.404, 8.933]


COIN = [1.0, 1.483, 2.127, 2.894, 3.871]


SKIN = [1.0, 1.594, 2.136, 2.296, 2.653, 2.918]


def modal(f, ratios, tau, amps=None, sec=None, damp=0.6, hit=0.0006):
    """A struck body: each partial dies sooner the higher it is."""
    sec = sec or min(tau * 6.0, 2.4)
    t = np.arange(n_of(sec)) / SR
    x = np.zeros(len(t))
    for i, r in enumerate(ratios):
        if f * r < SR * 0.42:
            a = amps[i] if amps else 1.0 / (1.0 + 0.9 * i)
            x += a * np.sin(2.0 * np.pi * f * r * t + 0.7 * i) * np.exp(-t / (tau / (1.0 + damp * (r - 1.0))))
    return x * (1.0 - np.exp(-t / hit))


def gold(f, tau, amp=1.0):
    """Struck gold: a bar with a slow beat between two close tones."""
    sec = min(tau * 6.0, 2.4)
    return normalize(modal(f, BAR, tau, sec=sec) + 0.45 * modal(f * 1.004, BAR[:2], tau * 0.9, sec=sec), amp)


def coin(rng, f, tau, amp=1.0):
    f *= rng.uniform(0.985, 1.015)
    return normalize(modal(f, COIN, tau, damp=0.35, hit=0.0003), amp)


def paper(rng, sec, lo, hi, amp=1.0, rough=0.7, up=0.0):
    """Tearing: fibres snap one after the other, thousands a second, and the pitch of the tear follows its speed."""
    n = n_of(sec)
    u = np.arange(n) / n
    snaps = (rng.random(n) < (900.0 + 2600.0 * u) / SR) * rng.standard_normal(n)
    x = rough * normalize(bp(snaps, lo, hi)) + (1.0 - rough) * normalize(bp(rng.standard_normal(n), lo, hi))
    if up > 0.0:
        x = x * (1.0 - u) + normalize(bp(snaps, lo * (1.0 + up), hi * (1.0 + up))) * u
    return normalize(x, amp)


def skin(rng, f, tau, amp=1.0, slap=0.3, bend=0.25):
    """A drum: the membrane's own modes, the pitch falls as the skin relaxes, the hand on top."""
    n = n_of(min(tau * 6.0, 1.2))
    t = np.arange(n) / SR
    x = np.zeros(n)
    for i, r in enumerate(SKIN):
        fr = f * r * (1.0 + bend * np.exp(-t / 0.018))
        x += np.sin(2.0 * np.pi * np.cumsum(fr) / SR + i) * np.exp(-t / (tau / (1.0 + 0.8 * i))) / (1.0 + 1.1 * i)
    x = normalize(x * (1.0 - np.exp(-t / 0.0009)))
    add_at(x, noise_burst(rng, 0.05, 900.0, 5200.0, 0.007, attack=0.0004, amp=slap), 0.0)
    return normalize(x, amp)


def zill(rng, f, tau, amp=1.0):
    """A pair of finger cymbals, never quite in tune with each other."""
    r = [1.0, 1.52, 2.03, 2.71, 3.35]
    n = n_of(min(tau * 5.0, 1.6))
    return normalize(modal(f, r, tau, sec=n / SR, damp=0.25) + 0.9 * modal(f * 1.013, r, tau * 0.9, sec=n / SR, damp=0.25), amp)


def sistrum(rng, sec, env, amp=1.0, rate=46.0):
    """Loose discs on the rods of a rattle: many tiny clinks, bunched by the shake."""
    x = np.zeros(n_of(sec + 0.15))
    t = 0.0
    while t < sec:
        g = env(t)
        if g > 0.02:
            add_at(x, modal(rng.uniform(2900.0, 5600.0), [1.0, 1.41, 1.93], rng.uniform(0.012, 0.032), sec=0.14, damp=0.2) * rng.uniform(0.35, 1.0), t, g)
        t += rng.exponential(1.0 / (rate * 2.6))
    return normalize(x, amp)


def harp(rng, f, sec=1.0, bright=0.5, damp=0.0, amp=1.0):
    """Karplus-Strong, the same string as the matches. damp > 0: the hand rests on it."""
    n = int(SR / f - 0.2)
    m = min(0.8, SR / f - n)                            # the rest of the period, so that high strings stay in tune
    b = lp(np.tile(rng.uniform(-1, 1, n), 3), 1800.0 + 6000.0 * bright)[n:2 * n]
    exc = np.zeros(n_of(sec))
    exc[:n] = b - b.mean()
    a = np.zeros(n + 2)
    a[0] = 1.0
    a[n], a[n + 1] = -0.9965 * (1.0 - m), -0.9965 * m
    x = signal.lfilter([1.0], a, exc)
    t = np.arange(len(x)) / SR
    if damp > 0.0:
        x *= np.exp(-t / damp)
    x += 0.12 * np.sin(2.0 * np.pi * 180.0 * t) * np.exp(-t / 0.04) * np.max(np.abs(x))
    return normalize(x, amp)


def ney(rng, f, sec, amp=1.0, attack=0.05):
    """A reed flute: breath first, then the tone with a slow tremble."""
    n = n_of(sec)
    t = np.arange(n) / SR
    ph = 2.0 * np.pi * np.cumsum(f * (1.0 + 0.004 * np.sin(2.0 * np.pi * 5.2 * t) * np.minimum(1.0, t / 0.3) - 0.03 * np.exp(-t / 0.03))) / SR
    e = np.minimum(1.0, t / attack) * np.minimum(1.0, (sec - t) / (sec * 0.45))
    x = np.sin(ph) + 0.32 * np.sin(2 * ph) + 0.16 * np.sin(3 * ph)
    air = normalize(bp(rng.standard_normal(n), f * 0.9, f * 5.0)) * (0.22 + 0.5 * np.exp(-t / 0.05))
    return normalize((x * 0.8 + air) * e, amp)


def bell(f, tau, amp=1.0):
    return normalize(modal(f, [1.0, 2.01, 3.0, 4.17, 5.43], tau), amp)


def room(rng, x, wet=0.12, tau=0.16):
    """A small stone room round it."""
    ir = lp(hp(rng.standard_normal(n_of(tau * 4.0)) * np.exp(-np.arange(n_of(tau * 4.0)) / SR / tau), 250.0), 5200.0)
    ir /= np.sqrt(np.sum(ir ** 2))
    return x + wet * signal.fftconvolve(x, ir)[:len(x)]


def silence(sec):
    return np.zeros(n_of(sec))


def bump(t, c, a, b):
    return np.where(t < c, np.exp(-((t - c) / a) ** 2), np.exp(-(t - c) / b))


def bubble(f0, tau, rise=1.0, amp=1.0):
    n = n_of(min(tau * 7.0, 0.45))
    t = np.arange(n) / SR
    f = f0 * (1.0 + rise * t / tau * 0.30)
    return amp * np.sin(2.0 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau) * np.minimum(1.0, t / 0.0015)


def pen_stroke(rng, dur, f_lo, f_hi, amp=1.0):
    n = n_of(dur)
    t = np.arange(n) / SR
    env = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 0.7
    grain = 0.7 + 0.3 * np.sin(2.0 * np.pi * rng.uniform(22.0, 48.0) * t + rng.uniform(0, 6.28))
    return bp(rng.standard_normal(n), f_lo, f_hi) * env * grain * amp


def tone(freq, dur, tau, harmonics=((1.0, 1.0),), amp=1.0, attack=0.006, glide=0.0):
    n = n_of(dur)
    t = np.arange(n) / SR
    f = freq * (1.0 + glide * np.exp(-t / max(0.015, dur * 0.12)))
    ph = 2.0 * np.pi * np.cumsum(f) / SR
    y = np.zeros(n)
    for ratio, w in harmonics:
        y += w * np.sin(ratio * ph) * np.exp(-t / (tau / np.sqrt(ratio)))
    return y * np.minimum(1.0, t / attack) * amp


def grain_cloud(rng, sec, count, t_fn, lo, hi, dur_lo=0.006, dur_hi=0.022, amp=1.0):
    x = np.zeros(n_of(sec + 0.2))
    for _ in range(count):
        at = t_fn(rng) * sec
        d = rng.uniform(dur_lo, dur_hi)
        g = bp(rng.standard_normal(n_of(d)), lo, hi) * env_ad(n_of(d), d * 0.15, d * 0.65)
        add_at(x, g * rng.uniform(0.25, 1.0), at)
    return normalize(x, 1.0)[:n_of(sec)] * amp


def t_axis(sec):
    return np.arange(int(round(SR * sec))) / SR


def sstep(x):
    u = np.clip(x, 0.0, 1.0)
    return u * u * (3.0 - 2.0 * u)


def lowpass(x, cutoff, order=2):
    return signal.sosfilt(signal.butter(order, min(cutoff, SR * 0.45), btype="lowpass", fs=SR, output="sos"), x)


def bandpass(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [max(20.0, lo), min(SR * 0.45, hi)], btype="bandpass", fs=SR, output="sos"), x)


def soft_attack(x, sec):
    n = min(len(x), max(1, int(round(sec * SR))))
    r = 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, n))
    x = x.copy()
    x[:n] *= r
    return x


def fade_out(x, sec):
    n = min(len(x), max(1, int(round(sec * SR))))
    r = 0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, n))
    x = x.copy()
    x[-n:] *= r
    return x


def noise_swish(rng, dur, lo, hi, atk, peak_t, tau_rel, start=0.0, order=2):
    n = int(round(SR * dur))
    t = np.arange(n) / SR
    x = bandpass(rng.standard_normal(n), lo, hi, order=order)
    env = sstep((t - start) / max(atk, 1e-4))
    env *= np.where(t > peak_t, np.exp(-(t - peak_t) / max(tau_rel, 1e-4)), 1.0)
    tail = min(0.06, dur * 0.4)
    env *= 1.0 - sstep((t - (dur - tail)) / tail)
    return normalize(x * env, 1.0)


def hoo(freq, dur, atk=0.08, tau=0.30, hold=0.15, vib_rate=4.6, vib_depth=0.006, breath=0.22, second=0.32, seed=0):
    rng = np.random.default_rng(seed)
    t = t_axis(dur)
    vib = 1.0 + vib_depth * np.sin((2 * np.pi) * vib_rate * t + rng.uniform(0.0, (2 * np.pi)))
    ph = (2 * np.pi) * np.cumsum(freq * vib) / SR
    env = sstep(t / max(atk, 1e-4))
    env *= np.where(t > hold, np.exp(-(t - hold) / tau), 1.0)
    env *= (1.0 - sstep((t - (dur - 0.05)) / 0.05))
    tone = np.sin(ph) + second * np.sin(2.0 * ph + 0.4) + 0.10 * np.sin(3.0 * ph + 0.9)
    br = bandpass(rng.standard_normal(len(t)), freq * 1.6, min(2400.0, freq * 6.0), order=2)
    x = (tone + normalize(br, 1.0) * breath) * env
    return normalize(x, 1.0)


def hollow_knock(f1, sec=.3, tau=.045):
    """Batida em madeira ou osso oco."""
    return normalize(modal(f1, [1., 2.57, 4.95], tau, [1., .45, .2], sec=sec, damp=.45, hit=.0006))




# ======== extras
def flap(d=.2, f=900., weight=.5):
    """Uma batida de asa: ar empurrado, macio, com as penas roçando. O centro da batida cai em d*.4."""
    t = T(d); u = t / d
    e = smooth(u, [(0, 0), (.4, 1), (.62, .28), (1, 0)])
    x = glide(pink(len(t)), f * smooth(u, [(0, .55), (.4, 1.), (1, .5)]), 1.1) + .35 * glide(pink(len(t)), 3.1 * f * smooth(u, [(0, .7), (.4, 1), (1, .7)]), 1.5) * alive(len(t), 60, .6)
    return even(x * e) + weight * body(t, 95, 60, .05, .07, .02) * e


def bowl(f, sec=2., beat=.8, amp=1.):
    """Taça tibetana: parciais que batem devagar umas nas outras, sem ataque metálico."""
    t = T(sec); x = np.zeros(len(t))
    for r, a, k in ((1., 1., 1.), (2.71, .5, .6), (5.1, .2, .35), (8.2, .07, .2)):
        for d in (-beat / 2, beat / 2): x += a * np.sin(2 * np.pi * (f * r + d * r ** .5) * t) * np.exp(-t / (sec * .33 * k))
    return normalize(x * (1 - np.exp(-t / .006)), amp)


def rubbed(f, t, env, breath=.15):
    """Corpo de vidro ou taça esfregado: o tom cresce sem ataque. env: pontos (s, 0..1). f pode ser curva do tamanho de t."""
    f = np.broadcast_to(f, len(t)); ph = 2 * np.pi * np.cumsum(f * (1 + .0015 * np.sin(2 * np.pi * 4.3 * t))) / SR
    x = np.sin(ph) + .28 * np.sin(2.003 * ph) + .12 * np.sin(3.01 * ph) + breath * even(glide(pink(len(t)), f * 2.2, 6.))
    return x * np.maximum(smooth(t, env), 0) * alive(len(t), 7, .18)
