"""Revisao do segundo ensaio (dose.py): a esquerda o Mago, a direita um gesto aprovado do Anjo.
python video_dose.py <pasta de saida> <parte ...>   cada parte vira um mp4; "junta" emenda todas e faz a folha"""
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

cv2.setNumThreads(2)
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "../../../..")
Q = os.path.join(os.environ["TEMP"], "mago_volume", "q2")
SAI = sys.argv[1]
ANJO = os.path.join(RAIZ, "docs/art-previews/anjo-fluido-2026-12-25")
FUNDO = np.array([11, 9, 8], np.float32)
PARTES = [("pula", 0, 3.2, "Pula", "throw_low", 73), ("ri", 3.2, 6.2, "Gargalha", "laugh", 237), ("susto", 6.2, 9.0, "Susto", "react", 417), ("olho", 9.0, 12.0, "Vira olho", "magic_q", 619),
          ("serpente", 12.0, 15.0, "Vira serpente", "magic_k", 805), ("poca", 15.0, 18.0, "Derrete em poça", "hurt", 1013), ("golpe", 18.0, 21.4, "Golpe", "attack", 1178)]


def texto(t, tam, cor):
    f = ImageFont.truetype(os.path.join(RAIZ, "assets/fonts/Giz.ttf"), tam)
    x0, y0, x1, y1 = f.getbbox(t)
    m = Image.new("L", (x1 + 4, y1 + 4))
    ImageDraw.Draw(m).text((0, 0), t, font=f, fill=255)
    return np.asarray(m, np.float32)[..., None] / 255, np.array(cor, np.float32)


def poe(im, xy, t):
    a, cor = t
    r = im[xy[1]:xy[1] + a.shape[0], xy[0]:xy[0] + a.shape[1]]
    r[:] = (r * (1 - a) + cor * a).astype(np.uint8)


def mago(i):
    r = cv2.imread(os.path.join(Q, "%04d.png" % i), -1).astype(np.float32)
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


def abre(p):
    return subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "1920x960", "-r", "60", "-i", "-", "-c:v", "libx264", "-crf", "17", "-preset", "veryfast",
                             "-pix_fmt", "yuv420p", "-movflags", "+faststart", p], stdin=subprocess.PIPE)


for nome, a, b, titulo, par, capa in PARTES:
    if nome not in sys.argv[2:]:
        continue
    v, fs, t = abre(os.path.join(SAI, nome + ".mp4")), anjo(par)[26:], texto(titulo, 46, (255, 182, 107))
    i0, i1 = int(round(a * 60)) + 1, int(round(b * 60))
    for i in range(i0, i1 + 1):
        im = np.hstack([mago(i), fs[(i - i0) % len(fs)]])
        im[40:920, 959:961] = (56, 48, 43)
        poe(im, (36, 26), t)
        v.stdin.write(im.tobytes())
        if i == capa:
            cv2.imwrite(os.path.join(SAI, nome + ".jpg"), im, [1, 92])
    v.stdin.close()
    v.wait()
if "junta" in sys.argv:
    lista = os.path.join(Q, "lista.txt")
    open(lista, "w").write("".join("file '%s'\n" % os.path.abspath(os.path.join(SAI, p[0] + ".mp4")).replace("\\", "/") for p in PARTES))
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", "-movflags", "+faststart", os.path.join(SAI, "ensaio.mp4")], check=True)
    n = [1, 73, 105, 237, 787, 803, 417, 619, 667, 981, 1013, 1037, 1145, 1161, 1173, 1178, 1201, 1213]
    cel = [cv2.resize(mago(i), (480, 480), interpolation=cv2.INTER_AREA) for i in n]
    cv2.imwrite(os.path.join(SAI, "poses.jpg"), np.vstack([np.hstack(cel[k:k + 6]) for k in range(0, 18, 6)]), [1, 90])
