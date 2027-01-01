"""Fase 4 de sons, magias do Mosqueteiro.

  Tiro de Cobertura (J), "Assobio na frente", aprovado pelo criador em 31/12/2026.
  O tiro é o mosqueteiro-j.ogg do Magispelll original (CC0, "Black Powder" de Iwan Gabovitch). Cada quique soma a
  síntese que imita o ricochete do original (fontes/sintese-*.wav, sem amostra dele) com, mais baixo (0,35), um
  ricochete gravado de cedarstudios (CC0, freesound.org/s/148840 e /s/148827, versão pública em MP3).

  Rajada Reveladora (Q), "Disparo gravado", aprovado em 31/12/2026: cada bala é um disparo com ricochete do
  148827, como foi gravado ao ar livre.

  Tiro Certeiro (K), "Disparo gravado, longo", aprovado em 31/12/2026: um disparo inteiro com o eco e dois
  ricochetes do 148827, como foram gravados.

  Recarga Rápida (Monstro) e Munição Extra (Magia Numeral), "Som do jogo original", aprovado em 31/12/2026:
  o monster-mosqueteiro.ogg ("shotguncock.wav") e o numeral-mosqueteiro.ogg ("gunreload1.wav") do Magispelll
  original (CC0), cortados e afinados para cada momento, com o volume da mistura que o criador ouviu.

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


def original(path, beats):
    """Os pedaços do som original para cada batida, no volume que a mistura inteira tinha no vídeo aprovado."""
    def env(x, a, r):
        x = x.copy()
        a, r = min(int(a * SR), len(x)), min(int(r * SR), len(x))
        x[:a] *= np.linspace(0, 1, a)[:, None]
        x[len(x) - r:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, r)))[:, None]
        return x
    o = load(path)
    o = env(o * .9 / np.abs(o).max(), .002, .08)
    o = o[max(0, np.flatnonzero(np.abs(o).max(1) > .08)[0] - 100):]
    speed = lambda k: signal.resample_poly(o, 100, int(round(100 * k)), axis=0)
    cut = lambda x, d, r=None: env(x[:int(d * SR)], .003, r or d * .6)
    low = lambda x: signal.sosfilt(signal.butter(4, 2600, "low", fs=SR, output="sos"), x, axis=0)
    roles = {"abre": lambda i: .5 * cut(speed(.82), .45),
             "vai": lambda i: .28 * cut(low(speed(.7 + .05 * (i % 3))), .4),
             "bate": lambda i: cut(o, min(len(o) / SR, 1.2), .5),
             "conta": lambda i: .45 * cut(speed(2 ** (min(i, 9) / 12)), .16),
             "pousa": lambda i: .6 * cut(speed(.68), .35),
             "sobe": lambda i: .5 * env(speed(.9)[:int(.6 * SR)][::-1], .05, .04)}
    seen, parts = {}, []
    for item in beats.split():
        frame, role = item.split(":")
        i = seen[role] = seen.get(role, -1) + 1
        parts.append((int(frame), role, i, roles[role](i)))
    start = parts[0][0]
    bus = np.zeros((max(int((f - start) / 30 * SR) + len(x) for f, _, _, x in parts), 2))
    for f, _, _, x in parts:
        at = int((f - start) / 30 * SR)
        bus[at:at + len(x)] += x
    w = SR // 10
    scale = .22 / max(np.sqrt((bus[j:j + w] ** 2).mean()) for j in range(0, len(bus) - w, w // 2))
    out = {}
    for _, role, i, x in parts:
        y = x * scale
        over = np.abs(y) > .6  # teto macio, só nos picos
        y[over] = np.sign(y[over]) * (.6 + .3 * np.tanh((np.abs(y[over]) - .6) / .3))
        out[role if role in ("abre", "bate", "sobe", "pousa") else f"{role}{i}"] = y
    return out


ORIGINAL = {
    "recarga": ("monster-mosqueteiro", "104:abre 126:vai 142:conta 149:conta 155:conta 161:conta 166:conta 172:conta 176:bate"),
    "extra": ("numeral-mosqueteiro", "150:vai 156:vai 162:vai 175:bate 185:sobe 207:conta 214:conta 220:conta 226:conta "
              "230:conta 235:conta 239:conta 244:conta 252:vai 265:pousa 288:conta 292:conta 298:conta"),
}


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
    for spell, (rec, beats) in ORIGINAL.items():
        for name, y in original(src / f"{rec}.ogg", beats).items():
            if name not in ("vai3", "conta10", "conta11", "conta12"):  # repetem vai0 e conta9
                sf.write(out / f"mosqueteiro-{spell}-{name}.ogg", y, SR)
    for name, (rec, near) in CUTS.items():
        r, s = real(load(src / f"{rec}.mp3"), near), load(src / f"sintese-{name}.wav")
        k = max(len(r), len(s))
        r, s = (np.pad(v, ((0, k - len(v)), (0, 0))) for v in (r, s))
        y = .35 * loud(r) + loud(s)
        sf.write(out / f"mosqueteiro-{name}.ogg", y * .5 / np.abs(y).max(), SR)


if __name__ == "__main__":
    main()
