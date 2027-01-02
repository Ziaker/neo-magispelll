"""Os sons das cartas: uma gravacao de verdade para cada acao, com varias tomadas. assets/sfx/card-ACAO0..N.ogg

Fontes em prototypes/audio/fontes/cartas/NUMERO.ogg, todas CC0, de https://freesound.org/s/NUMERO
Uso: python prototypes/audio/prepara_cartas.py   (na raiz do projeto; pede numpy, scipy e soundfile)
Tira o ronco abaixo de 110 Hz e o silencio do comeco (o som cai no instante da batida) e iguala a forca das tomadas de cada acao."""
import sys

import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000
## acao: (forca em dB com peso A, duracao maxima, tomadas). Tomada = (fonte, instante em que ela comeca)
ACOES = {
    "deal": (-30, 0.30, [(817575, 0.06), (817576, 0.03), (817577, 0.02), (817578, 0.03), (817579, 0.02)]),   # corre para fora do baralho
    "flip": (-30, 0.34, [(196575, 20.57), (196575, 21.47), (196575, 22.62), (196575, 23.54)]),               # o papel vira
    "throw": (-28, 0.18, [(108394, 1.80), (108394, 4.28), (108394, 6.91), (108394, 11.67)]),                 # o estalo do dedo que solta a carta
    "land-light": (-28, 0.14, [(817540, 0.04), (817541, 0.02), (817542, 0.03), (817543, 0.03), (817544, 0.04)]),   # solta na mesa
    "land-heavy": (-24, 0.26, [(466789, 0.39), (466789, 0.65), (466789, 0.92)]),                             # batida com forca na mesa
    "discard": (-28, 0.30, [(336353, 0.66), (336353, 2.00), (336353, 5.25), (336353, 7.44)]),                # atirada no monte
    "return": (-31, 0.22, [(423769, 0.90), (423769, 1.99), (423769, 2.55), (423769, 6.37)]),                 # de volta para a mao
}


def peso(x):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
    a = 12194**2 * f**4 / ((f**2 + 20.6**2) * np.sqrt((f**2 + 107.7**2) * (f**2 + 737.9**2)) * (f**2 + 12194**2)) * 1.26
    return np.fft.irfft(np.fft.rfft(x) * a, len(x))


def forca(x):
    """O trecho de 50 ms mais forte, com o peso A, em dB."""
    y = peso(np.pad(x, (0, 2400))) ** 2
    return 10 * np.log10(np.convolve(y, np.ones(2400) / 2400, "valid").max() + 1e-12)


if __name__ == "__main__":
    fora = sys.argv[1] if len(sys.argv) > 1 else "assets/sfx"
    for acao, (alvo, dura, vezes) in ACOES.items():
        for i, (fonte, t) in enumerate(vezes):
            x, r = sf.read(f"prototypes/audio/fontes/cartas/{fonte}.ogg", always_2d=True)
            x = signal.resample_poly(x.mean(1), SR, r)
            x = signal.sosfiltfilt(signal.butter(2, 110 / (SR / 2), btype="high", output="sos"), x)
            y = x[int(max(t - 0.03, 0) * SR): int((t + dura) * SR)].copy()
            y = y[max(0, np.argmax(np.abs(y) > 0.06 * np.abs(y).max()) - 96):]
            y[:48] *= np.linspace(0, 1, 48)
            fim = int(0.35 * len(y))
            y[-fim:] *= np.cos(np.linspace(0, np.pi / 2, fim)) ** 2
            y *= 10 ** ((alvo - forca(y)) / 20)
            pico = np.abs(y).max()
            sf.write(f"{fora}/card-{acao}{i}.ogg", y, SR, format="OGG", subtype="VORBIS")
            print(f"{acao}{i}  {len(y) / SR:.2f} s  pico {pico:.2f}  forca {forca(y):.1f}" + ("  ESTOURA" if pico > 0.98 else ""))
