"""Fase 4 de sons, magias do Mago e do Anjo. Tudo aqui é sintetizado: nenhuma gravação.

Cada efeito foi visto quadro a quadro antes: um som para cada coisa que acontece na tela. Escolhidos pelo criador em 01/01/2027:
Mago: Vidro (J), Tinta (Q), Enxame (K), Marionete de madeira (Monstro) e Pálpebra (Magia Numeral); os outros dois de cada são extras.
Anjo: Ópera (J), Ópera (Q, com Asas e coro de extra), Asas de pássaro (K), Sinos de igreja (Monstro) e Coro de vozes (Magia Numeral).

python gera.py [an-j an-q ...]  ->  assets/sfx/magias/<magia>-<estilo>-<som>.ogg e assets/spells/sons.json (quando cada um toca, em segundos do efeito)
"""
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

H = Path(__file__).resolve().parent
ROOT = H.parents[2]
sys.path.insert(0, str(H))
SR = 48000
# magia: (quadro em que o efeito começa na gravação a 30 por segundo, [(opção, nome do arquivo)], a escolhida primeiro)
SPELLS = {"ma-j": ("mago-j", 178, [("b", "vidro"), ("a", "pedra"), ("c", "sussurro")]),
          "ma-q": ("mago-q", 205, [("b", "tinta"), ("a", "giz"), ("c", "arco")]),
          "ma-k": ("mago-k", 239, [("b", "enxame"), ("a", "polvora"), ("c", "cordas")]),
          "ma-m": ("mago-monstro", 162, [("a", "madeira"), ("b", "caixinha"), ("c", "violao")]),
          "ma-n": ("mago-numeral", 99, [("a", "palpebra"), ("b", "taca"), ("c", "astrolabio")]),
          "an-j": ("anjo-j", 172, [("b", "opera")]),
          "an-q": ("anjo-q", 199, [("b", "opera"), ("c", "asas")]),
          "an-m": ("anjo-monstro", 200, [("a", "sinos")]),
          "an-k": ("anjo-k", 186, [("a", "asas")]),
          "an-n": ("anjo-numeral", 195, [("b", "coro")])}


def hp(x, f): return signal.sosfilt(signal.butter(2, f, "high", fs=SR, output="sos"), x, axis=0)


def loudest(x):
    k = int(.05 * SR)
    return np.sqrt(signal.fftconvolve((x ** 2).mean(1), np.ones(k) / k, "same").clip(0).max())


def finish(x, db):
    """O volume da mistura que o criador ouviu, medido acima de 220 Hz, o que um celular toca."""
    x = np.asarray(x, float)
    x = hp(x if x.ndim == 2 else np.stack([x, x], 1), 42)
    x = x * 10 ** (db / 20) / max(loudest(hp(x, 220)), 1e-9)
    x = .9 * np.tanh(x / .9)
    n = min(len(x) // 4, int(.03 * SR))
    x[:96] *= np.linspace(0, 1, 96)[:, None]
    x[-n:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, n)))[:, None]
    return x


def main():
    out = ROOT / "assets/sfx/magias"
    out.mkdir(exist_ok=True)
    path = ROOT / "assets/spells/sons.json"
    times = json.loads(path.read_text("utf8"))
    for src, (spell, start, styles) in SPELLS.items():
        if sys.argv[1:] and src not in sys.argv[1:]:
            continue
        spec = importlib.util.spec_from_file_location("spell", H / "spells" / f"{src}.py")
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        times[spell] = {}
        for op, style in styles:
            cues = times[spell][style] = {}
            for frame, name, x, lead, db in getattr(mod, op)():
                sf.write(out / f"{spell}-{style}-{name}.ogg", finish(x, db), SR)
                cues[name] = round((frame - start) / 30 - lead, 3)
    path.write_text(json.dumps(times, ensure_ascii=False, indent="\t") + "\n", "utf8")


if __name__ == "__main__":
    main()
