"""Fase 4 de sons, magias da Besta. Tudo é sintetizado aqui, sem pacote de sons.

  j   Recuperação Selvagem (Rasgo), no timbre Fita Mordida: rasga, cova, corre, sobe, fecha. Aprovado em 29/12/2026.
  q   Troca Predatória, no timbre Garras no Ar. Pele: garrada, corta, engole, dentro0 a 2, solta, bate.
      Emboscada e Briga: q_outros. Aprovados em 29/12/2026.
  k   Roubo Brutal (Naco), no timbre Pedra: risca, agarra, puxa0 e 1, arranca, gira, crava. Aprovado em 29/12/2026.
  monstro  Fúria Selvagem. Cisão, no timbre Tendão: racha, parte0 e 1, separa, cresce, junta, marca. Rugido, no timbre
      Garganta: pulso0 e 1, ruge, morde. Aprovados em 30/12/2026.
  numeral  Fúria Sanguinária, no timbre Fera. Serra: seis0 a 2, disco, ida0 e 1, volta0 e 1, leva0 a 2, fatia0 a 3, acende,
      pousa0 e 1. Rasga: unha0 e 1, tiras0 a 2. Aprovados em 30/12/2026.

python gera_magias_besta.py PASTA   ->  PASTA/<momento>.wav, em 48 kHz estéreo
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal
from scipy.interpolate import PchipInterpolator

SR = 48000
rng = np.random.default_rng(1)


def T(d): return np.arange(int(d * SR)) / SR
def noise(n): return rng.standard_normal(n)
def norm(x): return x / (np.abs(x).max() + 1e-9)
def sos(x, kind, f, o=2): return signal.sosfilt(signal.butter(o, f, kind, fs=SR, output="sos"), x)
def curve(t, pts):
    """Envelope por pontos (instante, valor)."""
    a = np.array(pts, float)
    return np.interp(t, a[:, 0], a[:, 1])


def hit(t, dec, att=0.001): return np.minimum(t / att, 1) * np.exp(-np.maximum(t - att, 0) / dec)


def shape(x, peaks):
    """Filtro que muda no tempo. peaks: lista de (freq(t), largura(t), ganho), com freq e largura do tamanho de x."""
    n = 1024
    f, tt, z = signal.stft(x, SR, nperseg=n, noverlap=n * 3 // 4)
    at = np.clip((tt * SR).astype(int), 0, len(x) - 1)
    h = np.zeros((len(f), len(tt)))
    for fr, bw, g in peaks:
        fr = np.broadcast_to(fr, len(x))[at]
        bw = np.broadcast_to(bw, len(x))[at]
        h += g / (1 + ((f[:, None] - fr) / (bw / 2)) ** 2)
    return signal.istft(z * h, SR, nperseg=n, noverlap=n * 3 // 4)[1][:len(x)]


def rip(t, speed, tone=1.0, rough=0.7):
    """Papel rasgando: fibras que arrebentam uma a uma. "speed" (0 a 1) é a velocidade da garra: mais rápida, mais densa e mais aguda."""
    n = len(t)
    snap = (rng.random(n) < 2600 * speed / SR) * rng.lognormal(0, 0.9, n) * rng.choice([-1, 1], n)
    gt = T(0.004)
    fibre = sum(np.convolve(snap, noise(len(gt)) * np.exp(-gt / 0.0009))[:n] for _ in range(2))
    lump = np.interp(t, np.arange(0, t[-1] + 0.05, 0.016), rng.uniform(1 - rough, 1, len(np.arange(0, t[-1] + 0.05, 0.016))))
    body = shape(fibre, [((900 + 1700 * speed) * tone, 1500 * tone, 1.0), ((2600 + 2400 * speed) * tone, 2600 * tone, 0.7), (380 * tone, 420, 0.8)])
    return norm(body * lump * np.sqrt(speed))


def tape(x, wow=1.0, sat=2.4):
    """A cor da fita do combate: velocidade que oscila, saturação e agudo cortado."""
    n = len(x)
    t = np.arange(n) / SR
    at = np.arange(n) - (0.0011 + 0.0011 * np.sin(2 * np.pi * 5.1 * t) + 0.0003 * np.sin(2 * np.pi * 23 * t)) * wow * SR
    y = np.interp(at, np.arange(n), x, left=0)
    return sos(sos(np.tanh(sat * norm(y)), "lowpass", 5200), "highpass", 45)


def play_at(x, rate):
    """Toca x com a velocidade "rate" (uma curva do tamanho do resultado)."""
    return np.interp(np.cumsum(rate), np.arange(len(x)), x, right=0)


def finish(x, db, wet=0.12, fade=0.03):
    """Estéreo leve, sala curta e o volume do momento (dB do trecho mais forte de 50 ms)."""
    d = int(0.05 * SR)
    x = x * np.minimum((len(x) - 1 - np.arange(len(x))) / (0.04 * SR), 1)  # sem isto o corte estala
    x = np.concatenate([x, np.zeros(d)])
    out = []
    for ch in range(2):
        ir = noise(int(.16 * SR)) * np.exp(-np.arange(int(.16 * SR)) / SR / .035)
        room = signal.fftconvolve(x, sos(ir, "lowpass", 3200))[:len(x)]
        out.append(x + wet * room / (room.std() + 1e-9) * x.std())
    y = sos(np.array(out), "highpass", 38)
    # o volume é medido sem o grave, que o alto-falante do celular não toca
    heard = sos(y, "highpass", 220)
    loud = np.sqrt(signal.fftconvolve((heard ** 2).mean(0), np.ones(d) / d).max())
    y = y / loud * 10 ** (db / 20)
    y = 0.86 * np.tanh(y / 0.86)
    k = int(fade * SR)
    y[:, -k:] *= np.linspace(1, 0, k)
    y[:, :48] *= np.linspace(0, 1, 48)
    return y.T


def j():
    t = T(.62)
    boom = np.sin(2 * np.pi * np.cumsum(44 + 120 * np.exp(-t / .05)) / SR) * hit(t, .16, .003)
    chew = play_at(np.concatenate([rip(t, np.full(len(t), .8), .75, .3)] * 2), curve(t, [(0, 1.7), (.12, .9), (.40, .35), (.62, .12)]))
    gate = .45 + .55 * (np.sin(2 * np.pi * np.cumsum(curve(t, [(0, 34), (.62, 9)])) / SR) > -.2)
    yield "rasga", tape(.42 * boom + 1.5 * chew * sos(gate, "lowpass", 180) * curve(t, [(0, 0), (.004, 1), (.25, .7), (.62, 0)]), 1.6), -14, .14
    t = T(.22)
    blip = np.sin(2 * np.pi * np.cumsum(curve(t, [(0, 620), (.05, 300), (.22, 120)])) / SR) * hit(t, .06, .003)
    yield "cova", tape(blip + .7 * sos(noise(len(t)), "bandpass", [500, 2600]) * hit(t, .03), 1), -19, .10
    t = T(.32)
    up = curve(t, [(0, 0), (.27, 1), (.295, .9), (.32, 0)]) ** 2.2
    suck = shape(noise(len(t)), [(curve(t, [(0, 260), (.32, 2300)]), curve(t, [(0, 200), (.32, 900)]), 1)])
    yield "corre", tape(norm(suck) * up + .35 * np.sin(2 * np.pi * np.cumsum(curve(t, [(0, 55), (.32, 170)])) / SR) * up, 1.5), -19, .10
    t = T(.24)
    f = curve(t, [(0, 190), (.10, 520), (.24, 610)])
    rew = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR, .3) * (.6 + .4 * np.sin(2 * np.pi * 47 * t))
    yield "sobe", tape((.6 * rew + .8 * sos(noise(len(t)), "bandpass", [900, 3600])) * curve(t, [(0, 0), (.006, 1), (.08, .6), (.24, 0)]), 2), -17, .10
    t = T(.24)
    stop = signal.sawtooth(2 * np.pi * np.cumsum(curve(t, [(0, 230), (.10, 60), (.24, 30)])) / SR, .5) * curve(t, [(0, 1), (.10, .5), (.17, 0), (.24, 0)])
    yield "fecha", tape(.8 * stop + .5 * np.sin(2 * np.pi * np.cumsum(58 + 110 * np.exp(-t / .02)) / SR) * hit(t, .07, .002) + 1.1 * norm(sos(noise(len(t)), "bandpass", [600, 3000]) * hit(t, .014)), 1), -15, .10


# ------------------------------------------------- Troca Predatória, "Garras no Ar"
# Ruído denso num filtro que desliza amostra a amostra, mais um corpo grave em senoide. Sem dente de serra, sem portão,
# sem mudar a velocidade de áudio pronto e sem estalo solto: foi isso que soou "pixelizado" e foi recusado.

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


def thud(x, at, f, kick, fall, dec):
    """O corpo grave que chega com a garra, no instante "at"."""
    t = np.arange(len(x)) / SR
    return np.roll(body(t, f, kick, fall, dec), int(at * SR)) * (t >= at)


def air(x, lead, db, wet=.35, tail=.25, most=9.):
    """Sala, volume e o avanço: devolve o som e quantos segundos ele começa antes da batida (no máximo "most")."""
    k = int(.035 * SR)
    x = x.copy()
    x[-k:] *= .5 + .5 * np.cos(np.linspace(0, np.pi, k))  # sem isto o corte estala
    x = np.concatenate([x, np.zeros(int(tail * SR))])
    o = []
    for _ in range(2):
        m = int(.08 * 6 * SR)
        ir = noise(m) * np.exp(-np.arange(m) / SR / .08)
        ir[:int(.004 * SR)] = 0
        r = signal.fftconvolve(x, sos(ir, "low", 6500))[:len(x)]
        o.append(x + wet * r / (r.std() + 1e-9) * x.std())
    y = sos(np.array(o), "high", 42)
    h = sos(y, "high", 220)
    y = y / np.sqrt(signal.fftconvolve((h ** 2).mean(0), np.ones(2400) / 2400).max()) * 10 ** (db / 20)
    y = .9 * np.tanh(y / .9)
    k = int(.06 * SR)
    y[:, -k:] *= .5 + .5 * np.cos(np.linspace(0, np.pi, k))
    late = np.convolve((y ** 2).mean(0), np.ones(480) / 480, "same").argmax() / SR - lead
    lead += np.clip(late - .02, 0, .06)
    if lead > most:
        y = y[:, int((lead - most) * SR):]
        lead = most
    y[:, :96] *= np.linspace(0, 1, 96)
    return y.T, lead


def q():
    # Pele
    x = four(.34, 500, 2600, .12, .018)
    yield "garrada", *air(x + .35 * thud(x, .12, 80, 50, .03, .08), .12, -15, most=.12)  # a batida é em 0,12 s: não há antes
    yield "corta", *air(even(whoosh(T(.24), 900, 4200, .08, 2.2)), .08, -18)
    t = T(.42)
    yield "engole", *air(even(glide(pink(len(t)), smooth(t, [(0, 350), (.20, 2100), (.42, 300)]), 2.4) * smooth(t, [(0, 0), (.14, .5), (.21, 1), (.27, .35), (.42, 0)])), .21, -18)
    for i in range(3):
        x = even(whoosh(T(.22), 420 + 120 * i, 1700 + 600 * i, .07, 1.8))
        yield f"dentro{i}", *air(x + .3 * thud(x, .07, 92 + 10 * i, 40, .02, .05), .07, -18 + i)
    x = four(.56, 380, 3300, .16, .028, 1.3)
    yield "solta", *air(x + .5 * thud(x, .16, 60, 70, .03, .13), .16, -13, .4, .3)
    t = T(.18)
    yield "bate", *air(even(sos(pink(len(t)), "band", [250, 3200])) * np.exp(-t / .022) + .6 * body(t, 84, 60, .015, .045, .002), 0, -16, .2, .1)


def q_outros():
    # Emboscada (o salto usa "corta"; a batida, "bate")
    x = even(whoosh(T(.40), 2600, 520, .12, 1.7))
    yield "mergulha", *air(x + .45 * thud(x, .12, 70, 60, .03, .09), .12, -16)
    x = np.zeros(len(T(.80)) + int(.2 * SR))  # as garras correm por baixo da mesa, cada vez mais perto
    for i, at in enumerate([0, .17, .32, .45, .56]):
        w = whoosh(T(.24 + .02 * i), 240 + 70 * i, 700 + 330 * i, .09, 1.5) * (.34 + .165 * i)
        k = int(at * SR)
        x[k:k + len(w)] += w
    yield "cava", air(even(x), 0, -19)[0], 0  # começa junto com a corrida
    x = four(.46, 360, 2900, .13, .022, 1.4)
    yield "abre", *air(x + .5 * thud(x, .13, 62, 70, .03, .11), .13, -14)
    x = four(.26, 2600, 620, .07, .008, 1.7)
    yield "prende", *air(x + .55 * thud(x, .07, 84, 70, .02, .06), .07, -15)
    x = even(whoosh(T(.40), 420, 3400, .13, 1.7))
    yield "salta", *air(x + .4 * thud(x, .13, 78, 50, .03, .08), .13, -15)
    yield "cospe", *air(even(whoosh(T(.24), 700, 2600, .08, 2.)), .08, -21)
    # Briga (abre com "garrada" e "corta"; as duas saltam com "cospe"; acaba com "solta" e "bate")
    x = four(.42, 420, 2900, .12, .01, 1.4)
    yield "choque", *air(x + .7 * thud(x, .12, 58, 80, .03, .12), .12, -13.5)
    for i, (a, b) in enumerate([(700, 2700), (520, 2000), (900, 3500), (600, 2300), (800, 3000), (480, 2500)]):
        x = even(whoosh(T(.19), a, b, .06, 1.9))
        yield f"golpe{i}", *air(x + .25 * thud(x, .06, 90 + 6 * i, 40, .02, .04), .06, -17.5 + .4 * i, .3, .14)


# ------------------------------------------------- Roubo Brutal (Naco), "Pedra"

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


def k():
    # abre com "garrada"
    t = T(.50)
    x = grind(t, 260, 520, [(0, 0), (.05, .6), (.30, .8), (.40, 1), (.50, 0)]) + .5 * even(whoosh(t, 700, 2600, .36, 1.5))
    yield "risca", air(even(x), 0, -18)[0], 0  # começa junto com o corte
    x = four(.24, 1500, 700, .07, .008, 1.6)
    yield "agarra", *air(x + .6 * thud(x, .07, 90, 50, .02, .05), .07, -19)
    for i in (0, 1):
        t = T(.24)
        yield f"puxa{i}", *air(grind(t, 220 + 60 * i, 420 + 130 * i, [(0, 0), (.05, 1), (.12, .5), (.24, 0)]) + .8 * thud(t, .05, 70 + 8 * i, 50, .02, .07), .05, -19 + 2 * i)
    t = T(.80)
    x = four(.70, 320, 2600, .15, .02, 1.3)
    x = np.concatenate([x, np.zeros(max(0, len(t) - len(x)))])[:len(t)]
    x = x + 1.1 * grind(t, 520, 150, [(0, 0), (.12, .5), (.16, 1), (.34, .5), (.80, 0)]) + .8 * thud(t, .15, 46, 90, .04, .18)
    yield "arranca", *air(x, .15, -14.5, .4, .3)
    t = T(.56)
    yield "gira", *air(even(whoosh(t, 260, 1300, .20, 1.3)) + .35 * grind(t, 180, 240, [(0, 0), (.2, 1), (.56, 0)]), .20, -19)
    t = T(.75)
    x = 1.2 * debris(t, .02, .035, 180, 3000) + 1.1 * thud(t, .02, 48, 120, .025, .17) + .8 * grind(t, 380, 130, [(0, 0), (.02, 1), (.18, .45), (.75, 0)])
    yield "crava", *air(x, .02, -10, .35, .3)


# ------------------------------------------------- Fúria Selvagem: Cisão, "Tendão"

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


def cisao():
    # sobe com "cospe" e volta ao slot com "bate"
    t = T(.36)
    x = 1.1 * slap(t, .06, 260, 1900, .035) + .8 * thud(t, .06, 74, 70, .02, .08) + .6 * fit(four(.24, 600, 2300, .06, .010, 1.6), len(t))
    yield "racha", *air(x, .06, -14, .3, .2)
    for i in (0, 1):
        t = T(.22)
        yield f"parte{i}", *air(pull(t, 260 + 90 * i, 520 + 260 * i, [(0, 0), (.07, 1), (.13, .6), (.22, 0)]) + .35 * thud(t, .05, 86 + 10 * i, 40, .02, .05), .06, -18.5 + 1.5 * i, .3, .14)
    t = T(.52)
    x = .8 * pull(t, 420, 1500, [(0, 0), (.10, .7), (.155, 1), (.185, .12), (.30, .04), (.52, 0)], 6.) + 1.1 * slap(t, .16, 380, 3400, .04) + .8 * fit(np.concatenate([np.zeros(int(.09 * SR)), four(.34, 700, 2400, .07, .012, 1.5)]), len(t)) + .5 * thud(t, .16, 64, 80, .025, .10)
    yield "separa", *air(x, .16, -13.5, .35, .2)
    t = T(.40)
    x = pull(t, 200, 900, [(0, 0), (.08, .4), (.25, 1), (.30, .5), (.40, 0)], 5., .3) + .7 * slap(t, .28, 300, 2000, .03)
    yield "cresce", air(x, .28, -18, .3, .14)[0], .28
    t = T(.50)
    x = 1.3 * slap(t, .12, 220, 2300, .055) + 1.0 * thud(t, .12, 60, 90, .03, .13) + .5 * fit(even(whoosh(T(.26), 420, 1900, .11, 1.5)), len(t)) + .35 * slap(t, .145, 700, 3000, .03)
    yield "junta", *air(x, .12, -11.5, .35, .22)
    t = T(.30)
    x = sum(late(even(whoosh(T(.11), a, b, .035, 2.)) * v, at, len(t)) for at, a, b, v in [(0, 700, 2300, 1), (.075, 650, 2000, .9), (.15, 600, 2700, 1)])
    yield "marca", air(x, 0, -20.5, .2, .1)[0], .0


# ------------------------------------------------- Fúria Selvagem: Rugido, "Garganta"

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


IN = .20     # puxa o ar por 0,20 s, ruge até a mordida
RENV = [(0, 0), (.03, .8), (.09, 1), (.30, .92), (.45, .7), (.53, .12), (.58, 0)]


def inhale(n, f0, f1, v):
    t = T(IN + .03); return late(even(glide(pink(len(t)), smooth(t, [(0, f0), (IN, f1), (IN + .03, f1)]), 1.8) * smooth(t, [(0, 0), (IN * .7, .5), (IN, 1), (IN + .03, 0)])) * v, 0, n)


def rugido():
    # abre com "garrada", sobe com "cospe" e volta ao slot com "bate"
    for i in (0, 1):
        t = T(.24)
        x = voice(t, [(0, 58 + 8 * i), (.24, 46)], [(0, .05), (.06, .25 + .2 * i), (.24, 0)], [(0, 0), (.05, 1), (.12, .4), (.24, 0)]) + .8 * thud(t, .03, 58 + 4 * i, 40, .02, .08)
        yield f"pulso{i}", *air(x, .05, -18.5 + 2 * i, .3, .16)
    t = T(.58)
    r = voice(t, [(0, 78), (.10, 128), (.30, 112), (.58, 66)], [(0, .2), (.08, 1), (.40, .85), (.58, .1)], RENV)
    n = int((IN + .58) * SR)
    x = inhale(n, 500, 1500, .22) + late(r + .35 * thud(t, .02, 52, 60, .04, .22), IN, n)
    yield "ruge", air(x, IN, -11.5, .4, .22)[0], IN
    t = T(.26)
    x = 1.1 * slap(t, .04, 420, 3000, .022) + .8 * thud(t, .04, 86, 70, .015, .06) + .4 * voice(t, [(0, 80), (.26, 50)], [(0, .6), (.05, 0), (.26, 0)], [(0, 0), (.03, .7), (.10, .4), (.26, 0)])
    yield "morde", *air(x, .04, -14, .3, .16)


# ------------------------------------------------- Fúria Sanguinária: Serra e Rasga, "Fera"

# quão perto da câmera a serra está, no tempo de cada som. 0: você usa; 1: ela usa (a ida começa em 0,78 s; a volta, em 3,35 s)
PERTO = {"ida0": (2.06, [(0, 0), (.10, .55), (.35, .5), (.72, .9), (.85, .85), (1.57, .35), (1.90, .22), (2.06, 0)]),
         "ida1": (2.10, [(0, 0), (.10, .55), (.35, .5), (.72, .3), (.85, .3), (1.57, .8), (1.76, 1), (1.92, .35), (2.10, 0)]),
         "volta0": (1.20, [(0, 0), (.15, .3), (.30, .4), (.70, .85), (.90, 1), (1.05, .35), (1.20, 0)]),
         "volta1": (1.20, [(0, 0), (.08, .8), (.22, .9), (.70, .4), (1.0, .18), (1.20, 0)])}


def leve():
    """A carta puxada ou que chega, e a que pousa."""
    for i in range(3):
        yield f"leva{i}", *air(even(whoosh(T(.15), 700 + 130 * i, 2300 + 500 * i, .05, 1.7)), .05, -25, .3, .12)
    for i in range(2):
        t = T(.10); yield f"pousa{i}", *air(even(sos(pink(len(t)), "band", [350 + 80 * i, 2600])) * np.exp(-t / .016) * (1 - np.exp(-t / .002)) + .4 * body(t, 110 + 12 * i, 40, .015, .03, .002), 0, -23, .2, .09)


def serra():
    """A serra rosna com a garganta do Rugido; os cortes são mordidas em couro. A Rasga usa "cospe", unha, tiras e pousa."""
    for i in range(3):
        t = T(.26); yield f"seis{i}", *air(pull(t, 280 + 80 * i, 700 + 180 * i, [(0, 0), (.06, 1), (.12, .4), (.26, 0)]) + .4 * thud(t, .05, 84 + 8 * i, 40, .02, .05), .06, -19 + i, .3, .16)
    t = T(.50); yield "disco", *air(1.2 * slap(t, .08, 240, 2300, .05) + .9 * thud(t, .08, 58, 90, .03, .12) + .5 * voice(t, [(0, 70), (.12, 105), (.50, 60)], [(0, .2), (.12, .8), (.50, .1)], [(0, 0), (.08, .8), (.20, .7), (.50, 0)]), .08, -13.5, .35, .2)
    for n, (d, c) in PERTO.items():
        t = T(d); k = np.maximum(smooth(t, c), 0)
        f = [(p[0], 58 + 52 * p[1]) for p in c]; o = [(p[0], .08 + .85 * p[1]) for p in c]
        yield n, air(voice(t, f, o, [(p[0], p[1] ** 1.2) for p in c], 1.) * (1 + .18 * np.sin(2 * np.pi * 9 * t)), 0, -19, .35, .15)[0], 0
    for i in range(4):
        t = T(.24); yield f"fatia{i}", *air(1.1 * slap(t, .05, 340 + 60 * i, 3200, .024) + .5 * thud(t, .05, 86 + 7 * i, 60, .015, .05) + .5 * pull(t, 700 + 90 * i, 1500, [(0, 0), (.045, 1), (.08, .1), (.24, 0)], 5.), .05, -17, .3, .15, most=.02)
    t = T(.44); yield "acende", *air(voice(t, [(0, 64), (.16, 96), (.44, 60)], [(0, .1), (.16, .6), (.44, 0)], [(0, 0), (.10, .8), (.18, 1), (.28, .5), (.44, 0)]), .14, -18, .35, .2)
    for i in range(2):
        t = T(.20); yield f"unha{i}", *air(slap(t, .03, 420, 2600, .02) + .5 * thud(t, .03, 92 + 8 * i, 50, .015, .045), .03, -19, .25, .12)
    for i in range(3):
        t = T(.36); yield f"tiras{i}", *air(.8 * pull(t, 520 + 70 * i, 1700, [(0, 0), (.05, 1), (.075, .15), (.36, 0)], 5.) + 1. * slap(t, .06, 420, 3600, .035) + .7 * fit(four(.30, 800, 2500, .07, .016, 1.5), len(t)), .06, -15.5, .35, .18)


def main():
    global rng
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(20261229)
    for part, x, db, wet in j():
        sf.write(out / f"{part}.wav", finish(x, db, wet), SR, subtype="PCM_16")
    for seed, spell in [(20261229, q), (41, q_outros), (29, k), (62, cisao), (64, rugido), (80, leve), (82, serra)]:
        rng = np.random.default_rng(seed)
        for part, y, lead in spell():
            sf.write(out / f"{part}.wav", y, SR, subtype="PCM_16")
            print(f'"{part}": {lead:.3f},')  # Swap.LEAD


if __name__ == "__main__":
    main()
