"""As quatro gravacoes de carta pousando, prontas para o jogo: card-place0..3.ogg em assets/sfx.

Fonte: Casino Audio, da Kenney (CC0, https://kenney.nl/assets/casino-audio), card-place-1.ogg a card-place-4.ogg.
Uso: python prototypes/audio/prepara_cartas_reais.py PASTA_DO_PACOTE   (na raiz do projeto; pede numpy, scipy e soundfile)
Tira o ronco de manuseio abaixo de 130 Hz e o silencio do comeco, e deixa as quatro com a mesma intensidade percebida."""
import sys

import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000
ALVO = 0.033   # os picos cabem na folga; o ganho de cada evento fica em fx.gd (TAKES)


def forca(x):
    """Intensidade com o peso A."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1)
    a = 12194**2 * f**4 / ((f**2 + 20.6**2) * np.sqrt((f**2 + 107.7**2) * (f**2 + 737.9**2)) * (f**2 + 12194**2)) * 1.26
    return np.sqrt(np.mean(np.fft.irfft(np.fft.rfft(x) * a, len(x)) ** 2))


for i in range(4):
    x, r = sf.read(f"{sys.argv[1]}/card-place-{i + 1}.ogg", always_2d=True)
    x = signal.resample_poly(x.mean(1), SR, r)
    x = signal.sosfilt(signal.butter(3, 130 / (SR / 2), btype="high", output="sos"), x)
    x = x[max(0, np.argmax(np.abs(x) > 0.02 * np.abs(x).max()) - 120):]
    x[-960:] *= np.linspace(1, 0, 960)
    x *= ALVO / forca(x[: int(0.35 * SR)])
    sf.write(f"assets/sfx/card-place{i}.ogg", x, SR, format="OGG", subtype="VORBIS")
    print(i, "pico %.2f" % np.abs(x).max(), "%.2f s" % (len(x) / SR))
