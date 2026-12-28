"""A folha dos 15: a pose principal de cada gesto do Mago ao lado da do Anjo, e quanto cada silhueta se afasta do icone parado.
python folha.py <pasta de saida>   (antes: QUINZE=1 python video_atua.py <pasta> <cenas>)"""
import os
import subprocess
import sys

os.environ["QUINZE"] = "1"
SAI = sys.argv[1]
sys.argv = [sys.argv[0], SAI]
import cv2
import numpy as np

import video_atua as V

ORDEM = ["parado", "pensando", "lancar1", "lancar2", "lancar3", "susto", "golpe_estrela", "dano", "ri", "poca", "j", "q", "canhao", "monstro", "olho"]
FOTOS = cv2.imread(os.path.join(V.ANJO, "fotos.jpg"))


def cheio(im):
    """Silhueta: o traco engrossado e preenchido."""
    m = cv2.morphologyEx((cv2.resize(im, (480, 480), interpolation=cv2.INTER_AREA).max(2) > 60).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9)))
    c, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    return cv2.drawContours(np.zeros_like(m), c, -1, 1, -1) > 0


longe = lambda a, b: 1 - (a & b).sum() / (a | b).sum()
cels, parado, parado_a = [], cheio(V.mago("parado", 1)), None
for i, n in enumerate(ORDEM):
    titulo, par, q = V.CENAS[n]
    m, a = V.mago(n, q), FOTOS[i // 5 * 480:i // 5 * 480 + 480, i % 5 * 480:i % 5 * 480 + 480].copy()
    limpo = a.copy()
    limpo[:40] = V.FUNDO
    a0 = V.anjo(par)[0].copy()
    a0[:90] = V.FUNDO
    print("%-14s silhueta fora do parado: Mago %.2f  Anjo %.2f" % (n, longe(cheio(m), parado), longe(cheio(limpo), cheio(a0))))
    m = cv2.resize(V.texto(m, titulo), (400, 400), interpolation=cv2.INTER_AREA)
    c = np.hstack([m, cv2.resize(a, (400, 400), interpolation=cv2.INTER_AREA)])
    cels.append(cv2.copyMakeBorder(c, 6, 6, 6, 6, cv2.BORDER_CONSTANT, value=(56, 48, 43)))
cv2.imwrite(os.path.join(SAI, "poses.jpg"), np.vstack([np.hstack(cels[k:k + 3]) for k in range(0, 15, 3)]), [1, 92])
lista = os.path.join(V.Q, "lista15.txt")
open(lista, "w").write("".join("file '%s'\n" % os.path.abspath(os.path.join(SAI, n + ".mp4")).replace("\\", "/") for n in ORDEM))
subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", "-movflags", "+faststart", os.path.join(SAI, "todos.mp4")], check=True)
