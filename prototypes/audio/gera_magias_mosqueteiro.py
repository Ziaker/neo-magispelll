"""Fase 4 de sons, magias do Mosqueteiro.

  Tiro de Cobertura (J), "Assobio na frente", aprovado pelo criador em 31/12/2026.
  O tiro é o mosqueteiro-j.ogg do Magispelll original (CC0, "Black Powder" de Iwan Gabovitch). Cada quique soma a
  síntese que imita o ricochete do original (fontes/sintese-*.wav, sem amostra dele) com, mais baixo (0,35), um
  ricochete gravado de cedarstudios (CC0, freesound.org/s/148840 e /s/148827, versão pública em MP3).

  Rajada Reveladora (Q), "Disparo gravado", aprovado em 31/12/2026: cada bala é um disparo com ricochete do
  148827, como foi gravado ao ar livre.

  Tiro Certeiro (K), "Disparo gravado, longo", aprovado em 31/12/2026: um disparo inteiro com o eco e dois
  ricochetes do 148827, como foram gravados.

python gera_magias_mosqueteiro.py   ->  assets/sfx/mosqueteiro-<momento>.ogg
"""
import subprocess
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000

# momento: (gravação, instante aproximado da batida do ricochete, em s)
CUTS = {"quique0": ("148840", 0.037), "quique1": ("148840", 0.465), "quique2": ("148840", 0.890), "quique3": ("148840", 1.455),
        "fura": ("148827", 0.45), "vaga0": ("148827", 1.95), "vaga1": ("148827", 3.05)}


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)


def onset(x, near):
    """Onde o ricochete bate: o primeiro salto do agudo perto do instante dado (o grave de antes é o disparo, ao longe)."""
    a = max(0, int((near - .04) * SR))
    high = np.abs(signal.sosfilt(signal.butter(4, 4000, "high", fs=SR, output="sos"), x.mean(1)))[a:a + int(.09 * SR)]
    return a + int(np.argmax(high > .3 * high.max()))


def real(x, near):
    a = onset(x, near) - int(.003 * SR)
    y = x[a:a + int(.32 * SR)].copy()
    y[:96] *= np.linspace(0, 1, 96)[:, None]
    k = int(.12 * SR)
    y[-k:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, k)))[:, None]
    return y


def volley(rec, near):
    """Um disparo inteiro, com o ricochete: 0,55 s a partir do estampido ao longe."""
    a = int((near - .03) * SR)
    low = np.abs(rec[a:a + int(.12 * SR)]).max(1)
    a += int(np.argmax(low > .25 * low.max())) - int(.003 * SR)
    y = rec[a:a + int(.55 * SR)].copy()
    y[:96] *= np.linspace(0, 1, 96)[:, None]
    k = int(.2 * SR)
    y[-k:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, k)))[:, None]
    return y


def long_shot(rec):
    """1,2 s a partir do disparo dos 4 s, com o eco sumindo na última metade de segundo."""
    a = int(4.05 * SR) - int(.14 * SR)
    y = rec[a:a + int(1.2 * SR)].copy()
    y[:96] *= np.linspace(0, 1, 96)[:, None]
    k = int(.5 * SR)
    y[-k:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, k)))[:, None]
    return y


def loud(x): return x / np.sqrt((x[:int(.15 * SR)] ** 2).mean())


def main():
    src = Path(__file__).parent / "fontes"
    out = Path(__file__).parents[2] / "assets" / "sfx"
    shot = load(src / "mosqueteiro-j.ogg")
    sf.write(out / "mosqueteiro-tiro.ogg", shot * .84 / np.abs(shot).max(), SR)
    take = load(src / "148827.mp3")
    for i, near in enumerate([0.335, 1.86, 2.94]):
        y = volley(take, near)
        sf.write(out / f"mosqueteiro-rajada{i}.ogg", y * .84 / np.abs(y).max(), SR)
    for name, y, peak in [("certeiro", long_shot(take), .84), ("certeiro-bate", real(take, 3.05), .6), ("certeiro-quina", real(take, 5.37), .3)]:
        sf.write(out / f"mosqueteiro-{name}.ogg", y * peak / np.abs(y).max(), SR)
    for name, (rec, near) in CUTS.items():
        r, s = real(load(src / f"{rec}.mp3"), near), load(src / f"sintese-{name}.wav")
        k = max(len(r), len(s))
        r, s = (np.pad(v, ((0, k - len(v)), (0, 0))) for v in (r, s))
        y = .35 * loud(r) + loud(s)
        sf.write(out / f"mosqueteiro-{name}.ogg", y * .5 / np.abs(y).max(), SR)


if __name__ == "__main__":
    main()
