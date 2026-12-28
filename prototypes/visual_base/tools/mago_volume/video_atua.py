"""Revisao das atuacoes (cenas.py): a esquerda o Mago, a direita o gesto do Anjo que faz par. O mais curto segura o ultimo quadro.
python video_atua.py <pasta de saida> <cena ...>   cada cena vira um mp4; "junta" emenda as citadas (ou as sete) e faz a folha de poses"""
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

cv2.setNumThreads(1)
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../..")
Q = os.path.join(os.environ["TEMP"], "mago_volume")
SAI = sys.argv[1]
ANJO = os.path.join(RAIZ, "docs/art-previews/anjo-fluido-2026-12-25")
FUNDO = np.array([11, 9, 8], np.float32)
CENAS = {"pula": ("Pula", "throw_low", 72), "ri": ("Gargalha", "laugh", 37), "susto": ("Susto", "react", 110), "olho": ("Vira olho", "magic_q", 128),
         "serpente": ("Vira serpente", "magic_k", 145), "poca": ("Derrete", "hurt", 183), "golpe": ("Golpe", "attack", 64),
         "golpe_lanca": ("1. Lança", "attack", 43), "golpe_chicote": ("2. Chicote", "attack", 55), "golpe_estrela": ("3. Estrela", "attack", 73),
         "parado": ("Parado", "idle", 63), "pensando": ("Pensando", "look", 62), "lancar1": ("Lançar 1", "throw_low", 66), "lancar2": ("Lançar 2", "throw_spin", 60),
         "lancar3": ("Lançar 3", "throw_high", 70), "dano": ("Receber dano", "damage", 26), "j": ("J · Revelação Forçada", "magic_j", 120),
         "q": ("Q · Substituição Arcana", "magic_q", 150), "canhao": ("K · Destruição de Reforço", "magic_k", 92), "monstro": ("Monstro · Ilusão Arcana", "monster", 98)}
if os.environ.get("QUINZE"):                      # na folha dos 15, os aprovados levam o nome do gesto
    CENAS.update({"susto": ("Susto", "react", 28), "golpe_estrela": ("Atacar", "attack", 73), "ri": ("Venceu", "laugh", 51), "poca": ("Perdeu", "hurt", 118), "olho": ("Numeral · Visão Arcana", "numeral", 48)})


def texto(im, t):
    f = ImageFont.truetype(os.path.join(RAIZ, "assets/fonts/Giz.ttf"), 46)
    p = Image.fromarray(im[..., ::-1])
    ImageDraw.Draw(p).text((36, 26), t, font=f, fill=(107, 182, 255))
    return np.asarray(p)[..., ::-1]


def mago(n, i):
    r = cv2.imread(os.path.join(Q, "mv_" + n, "%04d.png" % i), -1).astype(np.float32)
    a = r[..., 3:] / 255
    return (r[..., :3] * a + FUNDO * (1 - a)).astype(np.uint8)


def anjo(nome):
    c, fs = cv2.VideoCapture(os.path.join(ANJO, nome + ".mp4")), []
    while True:
        ok, f = c.read()
        if not ok:
            return fs
        q = np.full((960, 960, 3), FUNDO, np.uint8)
        q[:, 24:936] = f[:, :912]
        fs.append(q)


QUAIS = [a for a in sys.argv[2:] if a != "junta"]
for n in QUAIS:
    titulo, par, capa = CENAS[n]
    fs, N = anjo(par), len(os.listdir(os.path.join(Q, "mv_" + n)))
    v = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "1920x960", "-r", "60", "-i", "-", "-c:v", "libx264", "-threads", "2", "-crf", "17", "-preset",
                          "veryfast", "-pix_fmt", "yuv420p", "-movflags", "+faststart", os.path.join(SAI, n + ".mp4")], stdin=subprocess.PIPE)
    rotulo = None
    for i in range(1, max(N, len(fs)) + 13):
        if i <= N:
            m = mago(n, i)
            if rotulo is None:
                rotulo = texto(m, titulo)[:90, :700]
            m[:90, :700] = np.maximum(m[:90, :700], np.where(rotulo.max(2, keepdims=True) > 14, rotulo, 0))
            m = m if i > 1 else texto(mago(n, 1), titulo)
        im = np.hstack([m, fs[min(i, len(fs)) - 1]])
        im[40:920, 959:961] = (56, 48, 43)
        v.stdin.write(im.tobytes())
        if i == capa:
            cv2.imwrite(os.path.join(SAI, n + ".jpg"), im, [1, 92])
    v.stdin.close()
    v.wait()
if "junta" in sys.argv:
    QUAIS = QUAIS or list(CENAS)[:7]
    lista = os.path.join(Q, "lista.txt")
    open(lista, "w").write("".join("file '%s'\n" % os.path.abspath(os.path.join(SAI, p + ".mp4")).replace("\\", "/") for p in QUAIS))
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", "-movflags", "+faststart", os.path.join(SAI, "atuacao.mp4")], check=True)
    # tres poses de cada atuacao, uma coluna por gesto
    P = {"pula": (40, 72, 98), "ri": (37, 51, 80), "susto": (28, 72, 110), "olho": (48, 88, 126), "serpente": (60, 145, 160), "poca": (48, 118, 184), "golpe": (48, 64, 98), "golpe_lanca": (30, 43, 66), "golpe_chicote": (45, 55, 70), "golpe_estrela": (48, 57, 73)}
    cel = [[cv2.resize(mago(n, P[n][k]), (400, 400), interpolation=cv2.INTER_AREA) for n in QUAIS] for k in range(3)]
    cv2.imwrite(os.path.join(SAI, "poses.jpg"), np.vstack([np.hstack(c) for c in cel]), [1, 90])
