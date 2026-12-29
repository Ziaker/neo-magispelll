"""Fase 4 de sons, magias da Besta, no timbre Fita Mordida, irmão do combate: fita mastigada, sucção ao contrário, rebobinar e parar.
Tudo é sintetizado aqui, sem pacote de sons.

  j   Recuperação Selvagem (Rasgo): rasga, cova, corre, sobe, fecha. Aprovado em 29/12/2026.
  q   Troca Predatória (Pele, Emboscada e Briga)

python gera_magias_besta.py PASTA   ->  PASTA/<momento>.wav, em 48 kHz estéreo
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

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


def low(t, f, kick, fall, dec):
    """Pancada grave que desce até "f"."""
    return np.sin(2 * np.pi * np.cumsum(f + kick * np.exp(-t / fall)) / SR) * hit(t, dec, .002)


def chew(t, rate, tone=.8, speed=.8):
    """Rasgo tocado por uma fita cuja velocidade muda ("rate")."""
    return play_at(np.concatenate([rip(t, np.full(len(t), speed), tone, .3)] * 3), curve(t, rate))


def zipper(t, f, tremor=47, duty=.3):
    """Fita rebobinando: a nota corre pela curva "f"."""
    return signal.sawtooth(2 * np.pi * np.cumsum(curve(t, f)) / SR, duty) * (.6 + .4 * np.sin(2 * np.pi * tremor * t))


def q():
    # Pele
    t = T(.22)
    yield "corta", tape(1.2 * chew(t, [(0, 2.2), (.22, .8)], 1.15) * curve(t, [(0, 0), (.004, 1), (.09, .6), (.22, 0)]) + .35 * zipper(t, [(0, 900), (.12, 260), (.22, 200)]) * hit(t, .05), 1.4), -17, .10
    t = T(.40)                                                     # puxa por 0,14 s e engole
    up = curve(t, [(0, 0), (.135, 1), (.145, 0), (.40, 0)]) ** 2
    suck = norm(shape(noise(len(t)), [(curve(t, [(0, 400), (.14, 2600)]), 600, 1)])) * up
    k = np.maximum(t - .14, 0)
    gulp = np.sin(2 * np.pi * np.cumsum(170 + 480 * np.exp(-k / .035)) / SR) * hit(k, .055, .004) * (.65 + .35 * np.sin(2 * np.pi * 31 * k)) * (t >= .14)
    yield "engole", tape(.8 * suck + gulp + .5 * sos(noise(len(t)), "bandpass", [300, 1500]) * hit(k, .03) * (t >= .14), 1.2), -17, .10
    t = T(.20)
    yield "dentro", tape(.25 * low(t, 70, 130, .02, .05) + 1.3 * chew(t, [(0, 1.5), (.20, .5)], .7) * curve(t, [(0, 0), (.02, .5), (.045, 1), (.20, 0)]), 1.6), -17, .10
    t = T(.56)
    flap = sos(.35 + .65 * (np.sin(2 * np.pi * np.cumsum(curve(t, [(0, 42), (.56, 14)])) / SR) > -.1), "lowpass", 200)
    yield "solta", tape(.20 * low(t, 42, 150, .05, .17) + 1.6 * chew(t, [(0, 2.3), (.10, 1.3), (.35, .5), (.56, .2)], .9, 1) * flap * curve(t, [(0, 0), (.003, 1), (.20, .65), (.56, 0)]), 1.9), -13, .14
    t = T(.26)                                                     # a carta bate no slot; serve às três
    yield "bate", tape(.45 * low(t, 56, 120, .018, .065) + 1.2 * norm(sos(noise(len(t)), "bandpass", [450, 2600]) * hit(t, .017)) + .35 * zipper(t, [(0, 300), (.08, 70), (.26, 40)], 20, .5) * hit(t, .05), 1), -14, .10

    # Emboscada
    t = T(.30)
    yield "mergulha", tape(.7 * zipper(t, [(0, 640), (.10, 300), (.30, 75)]) * curve(t, [(0, 0), (.006, 1), (.14, .5), (.30, 0)]) + 1.1 * chew(t, [(0, 1.8), (.30, .4)], .8) * hit(t, .08), 1.6), -16, .10
    t = T(.76)                                                     # as garras por baixo da mesa: cada vez mais rápidas e perto
    ph = np.cumsum(curve(t, [(0, 9), (.70, 27), (.76, 27)])) / SR
    dig = np.exp(-(ph % 1) * 3.2)
    near = curve(t, [(0, .15), (.10, .35), (.70, 1), (.73, .8), (.76, 0)])
    earth = shape(noise(len(t)), [(curve(t, [(0, 330), (.76, 1500)]), curve(t, [(0, 260), (.76, 1100)]), 1)])
    yield "cava", tape((1.1 * norm(earth) + .5 * chew(t, [(0, .5), (.76, 1.6)], .7)) * sos(dig, "lowpass", 400) * near + .25 * np.sin(2 * np.pi * np.cumsum(curve(t, [(0, 48), (.76, 120)])) / SR) * near, 1.5), -18, .10
    t = T(.34)
    yield "agarra", tape(.18 * low(t, 46, 140, .04, .11) + 1.5 * chew(t, [(0, 2.0), (.12, 1.0), (.34, .3)], .75, 1) * curve(t, [(0, 0), (.003, 1), (.12, .6), (.34, 0)]), 1.7), -14, .12
    t = T(.34)
    yield "salta", tape(.4 * low(t, 60, 110, .03, .07) + .65 * zipper(t, [(0, 130), (.12, 420), (.34, 760)]) * curve(t, [(0, 0), (.006, 1), (.15, .55), (.34, 0)]) + 1.0 * chew(t, [(0, .8), (.34, 2.0)], .95) * curve(t, [(0, 0), (.004, 1), (.12, .4), (.34, 0)]), 1.8), -15, .10

    # Briga
    t = T(.36)
    yield "choque", tape(.5 * low(t, 50, 170, .035, .11) + 1.3 * norm(sos(noise(len(t)), "bandpass", [500, 3200]) * hit(t, .022)) + .8 * chew(t, [(0, 1.9), (.36, .5)], .85, 1) * curve(t, [(0, 1), (.10, .5), (.36, 0)]), 1.5), -13, .12
    t = T(.86)                                                     # a nuvem gira: a fita vai e volta
    turn = 1 + .75 * np.sin(2 * np.pi * 5.5 * t)
    mess = play_at(np.concatenate([rip(t, np.full(len(t), .7), .75, .5)] * 3), .35 + .75 * turn)
    whirl = zipper(t, [(0, 150), (.86, 210)], 15, .5) * (.4 + .3 * np.sin(2 * np.pi * 5.5 * t))
    yield "novelo", tape((1.2 * mess + .35 * whirl) * curve(t, [(0, 0), (.05, .8), (.70, 1), (.82, .8), (.86, 0)]), 2.2), -21, .10
    t = T(.13)
    yield "garra", tape(1.4 * chew(t, [(0, 2.4), (.13, 1.0)], 1.05, 1) * curve(t, [(0, 0), (.02, .7), (.04, 1), (.13, 0)]) + .12 * low(t, 90, 120, .012, .03), 1), -17, .08


def main():
    global rng
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for spell in [j, q]:
        rng = np.random.default_rng(20261229)
        for part, x, db, wet in spell():
            sf.write(out / f"{part}.wav", finish(x, db, wet), SR, subtype="PCM_16")


if __name__ == "__main__":
    main()
