"""Os sons do fim da partida, feitos por codigo: tres pares, vitoria e derrota do mesmo instrumento, duracao e volume.
A batida principal de cada um (vitoria .50 .44 .36, derrota .58 .58 .54 s) cai quando a mesa trava (Ending.LANDS).
Uso: python3 gera.py PASTA   ->  1-sinos-vitoria.wav, 1-sinos-derrota.wav, ..."""
import re
import subprocess
import sys
import wave
import numpy as np

SR = 44100
DUR = 2.6
VOLUME = -17.0
N = int(SR * DUR)
rng = np.random.default_rng(3)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def put(mix, at, sound, gain=1.0, pan=0.0):
    a = int(at * SR)
    n = min(len(sound), N - a)
    for ch, g in enumerate((1 - max(pan, 0), 1 + min(pan, 0))):
        mix[ch, a:a + n] += sound[:n] * gain * g


def time(d):
    return np.arange(int(d * SR)) / SR


def bell(midi, d=2.4, dark=0.0, toll=False):
    """Sino: parciais inarmonicos, cada um com a sua queda. "toll": o dobre grave, que ja nasce no maximo e leva a pancada do badalo."""
    t, f, out = time(d), hz(midi), 0
    for ratio, amp, fall in ((0.5, .35, 1.1), (1, 1, 1.5), (1.19, .45, 2.2), (1.5, .30, 2.6), (2, .55, 2.6), (2.74, .30, 4), (4.07, .18, 7), (5.4, .10, 10)):
        out = out + amp * (1 - dark * min(ratio / 6, .9)) * np.sin(2 * np.pi * f * ratio * t + (np.pi / 2 if toll else ratio)) * np.exp(-t * fall)
    hit = rng.normal(size=len(t)) * np.exp(-t * 180) * .12
    if toll:
        hit = hit + 1.5 * np.sin(2 * np.pi * 92 * t + 1) * np.exp(-t * 26)
    return (out + hit) * np.minimum(t / .002, 1)


def lute(midi, d=1.8, soft=.5, slide=0.0):
    """Corda dedilhada (Karplus-Strong); "slide" desafina a corda para baixo enquanto soa, em semitons."""
    f = hz(midi)
    size = int(SR / f)
    line = rng.uniform(-1, 1, size)
    for _ in range(int(2 + soft * 6)):
        line = (line + np.roll(line, 1)) / 2
    line -= line.mean()
    tune = f * (size - .5) / SR  # o periodo e inteiro; a diferenca e corrigida na leitura
    count = int(d * SR * max(tune, 1)) + 2
    out = np.empty(count + size)
    out[:size] = line / np.abs(line).max()
    for i in range(size, count + size, size - 1):  # em blocos de um periodo
        b = min(size - 1, count + size - i)
        prev = out[i - size:i - size + b]
        near = out[i - size + 1:i - size + 1 + b]
        out[i:i + b] = .9965 * .5 * (prev + near)
    t = time(d)
    out = np.interp(np.cumsum(tune * 2 ** (-slide * t / d / 12)), np.arange(count), out[:count])
    return out * np.minimum(time(d)[::-1] / .05, 1)


def drum(d=.7, low=58, snap=.25):
    t = time(d)
    body = np.sin(2 * np.pi * (low * t + 26 * (1 - np.exp(-t * 24)) / 24 * 2.2)) * np.exp(-t * 7)
    skin = np.convolve(rng.normal(size=len(t)), np.ones(14) / 14, "same") * np.exp(-t * 38) * snap * 4
    return (body + skin) * np.minimum(t / .002, 1)


def horn(midi, d, attack=.05, fall=0.0, bright=1.0):
    """Trompa: harmonicos que abrem com o sopro; "fall" deixa a nota cair, em semitons."""
    t = time(d)
    env = np.minimum(t / attack, 1) * np.minimum((d - t) / min(.35, d * .5), 1)
    bend = -fall * np.clip((t - d * .35) / (d * .65), 0, 1) ** 1.5 - .5 * np.exp(-t * 30)
    out = 0
    for detune in (-.06, .05):
        phase = 2 * np.pi * np.cumsum(hz(midi + detune + bend + .06 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t * 3 - .6, 0, 1))) / SR
        for k in range(1, 13):
            if hz(midi) * k < 9000:
                out = out + np.sin(k * phase + k * detune) * np.exp(-(k - 1) * (.62 - .30 * bright * env)) * env
    return out / 2


def room(mix, wet, size=1.0):
    """Sala curta: uma cauda de ruido filtrado."""
    t = time(1.3)
    out = mix.copy()
    for ch in range(2):
        tail = np.convolve(rng.normal(size=len(t)), np.ones(5) / 5, "same") * np.exp(-t * 4.6 / size) * np.minimum(t / .015, 1)
        n = 2 ** int(np.ceil(np.log2(N + len(t))))
        out[ch] += wet * np.fft.irfft(np.fft.rfft(mix[ch], n) * np.fft.rfft(tail / np.sqrt((tail ** 2).sum()), n), n)[:N]
    return out


def sinos(won):
    m = np.zeros((2, N))
    if won:  # tres sinos sobem e o acorde maior fica
        for i, k in enumerate((67, 72, 76)):
            put(m, i * .15, bell(k), .55, (-.3, 0, .3)[i])
        for k, p in ((60, 0), (67, -.3), (72, .2), (79, .35)):
            put(m, .50, bell(k), .62, p)
    else:  # os mesmos descem, em menor, e um dobre grave fecha
        for i, k in enumerate((72, 67, 63)):
            put(m, i * .18, bell(k, dark=.5), .42, (.3, 0, -.3)[i])
        put(m, .58, bell(48, dark=.45, toll=True), 1.0)
        put(m, .58, bell(51, dark=.6, toll=True), .30, -.2)
    return room(m, .30)


def alaude(won):
    m = np.zeros((2, N))
    if won:  # corrida para cima, tambor e acorde aberto
        for i, k in enumerate((62, 66, 69, 74)):
            put(m, i * .10, lute(k), .55, -.3 + i * .2)
        put(m, .44, drum(), .95)
        for i, k in enumerate((50, 57, 62, 66, 69, 74)):
            put(m, .44 + i * .014, lute(k, 2.1, .3), .55, -.4 + i * .16)
        put(m, .98, drum(.5, 62), .40)
    else:  # a mesma corrida, para baixo e mais lenta; o tambor cai e as cordas afrouxam
        for i, k in enumerate((74, 69, 65, 62)):
            put(m, i * .13, lute(k, soft=.8), .55, .3 - i * .2)
        put(m, .58, drum(.9, 46, .15), 1.0)
        for i, k in enumerate((38, 45, 50, 53)):
            put(m, .58 + i * .030, lute(k, 1.9, .9, 1.6), .62, -.3 + i * .2)
    return room(m, .20, .8)


def trompas(won):
    m = np.zeros((2, N))
    if won:  # ta-ta-taa
        for at, d, chord in ((0, .15, (58, 62, 65)), (.17, .15, (58, 62, 65)), (.36, 1.75, (58, 65, 70, 74))):
            for i, k in enumerate(chord):
                put(m, at, horn(k, d, .025), .34, (-.35, 0, .35, .1)[i])
        put(m, .36, drum(.8, 55), .8)
    else:  # as mesmas tres entradas; a ultima perde o folego e cai
        for at, d, chord in ((0, .22, (58, 61, 65)), (.26, .22, (56, 60, 63)), (.54, 1.75, (46, 53, 58, 61))):
            for i, k in enumerate(chord):
                put(m, at, horn(k, d, .05, 1.6 if d > 1 else 0, .55), .38, (-.35, 0, .35, .1)[i])
        put(m, .54, drum(1.0, 42, .12), .95)
    return room(m, .26)


def lufs(m):
    """Volume percebido, medido pelo ffmpeg."""
    raw = m.T.astype("<f4").tobytes()
    said = subprocess.run(["ffmpeg", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", "ebur128", "-f", "null", "-"], input=raw, capture_output=True).stderr.decode()
    return float(re.findall(r"I:\s+(-[\d.]+) LUFS", said)[-1])


def level(m):
    """Mesmo volume para todos, com folga no pico."""
    fade = np.minimum((N - np.arange(N)) / (SR * .45), 1)
    m = m * fade
    m = m / np.abs(m).max() * .8
    return m * 10 ** ((VOLUME - lufs(m)) / 20)


if __name__ == "__main__":
    out = sys.argv[1]
    for i, make in enumerate((sinos, alaude, trompas), 1):
        for won in (True, False):
            m = level(make(won))
            name = f"{out}/{i}-{make.__name__}-{'vitoria' if won else 'derrota'}.wav"
            with wave.open(name, "wb") as w:
                w.setnchannels(2)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((np.clip(m, -1, 1).T * 32767).astype("<i2").tobytes())
