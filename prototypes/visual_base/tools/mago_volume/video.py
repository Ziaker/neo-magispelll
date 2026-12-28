"""Monta a revisao do corpo: a esquerda o Mago, a direita um gesto aprovado do Anjo que usa o mesmo recurso.
python video.py <pasta de saida>"""
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

cv2.setNumThreads(2)
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "../../../..")
Q = os.path.join(os.environ["TEMP"], "mago_volume", "q")
SAI = sys.argv[1]
ANJO = os.path.join(RAIZ, "docs/art-previews/anjo-fluido-2026-12-25")
FUNDO = np.array([11, 9, 8], np.float32)
PARTES = [("gira", 0, 3.3, "Gira", "throw_spin"), ("tomba", 3.3, 6.9, "Tomba", "attack"), ("separa", 6.9, 10.3, "Se separa", "damage"),
          ("olho", 10.3, 13.1, "Vira olho", "magic_q"), ("serpente", 13.1, 15.9, "Vira serpente", "magic_k"), ("poca", 15.9, 18.8, "Derrete em poça", "hurt")]
CAPA = {"gira": 91, "tomba": 351, "separa": 513, "olho": 721, "serpente": 846, "poca": 1066}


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


tudo = abre(os.path.join(SAI, "ensaio.mp4"))
for nome, a, b, titulo, par in PARTES:
    v, fs, t = abre(os.path.join(SAI, nome + ".mp4")), anjo(par)[26:], texto(titulo, 46, (255, 182, 107))
    i0, i1 = int(round(a * 60)) + 1, int(round(b * 60))
    for i in range(i0, i1 + 1):
        im = np.hstack([mago(i), fs[(i - i0) % len(fs)]])
        im[40:920, 959:961] = (56, 48, 43)
        poe(im, (36, 26), t)
        v.stdin.write(im.tobytes())
        tudo.stdin.write(im.tobytes())
        if i == CAPA[nome]:
            cv2.imwrite(os.path.join(SAI, nome + ".jpg"), im, [1, 92])
    v.stdin.close()
    v.wait()
tudo.stdin.close()
tudo.wait()
# parado: o icone de antes e o corpo novo
c = cv2.VideoCapture(os.path.join(RAIZ, "docs/art-previews/mago-quinze-gestos-2026-12-25/idle.mp4"))
velho = np.full((960, 960, 3), FUNDO, np.uint8)
velho[:, 24:936] = c.read()[1][:, :912]
par = np.hstack([velho, mago(1)])[180:900]
poe(par, (36, 20), texto("Antes", 40, (214, 231, 239)))
poe(par, (996, 20), texto("Corpo novo", 40, (214, 231, 239)))
cv2.imwrite(os.path.join(SAI, "parado.jpg"), par, [1, 92])
# folha de angulos
n = [1, 41, 86, 106, 246, 286, 316, 351, 495, 512, 536, 672, 688, 836, 868, 1019, 1068, 1088]
cel = [cv2.resize(mago(i), (480, 480), interpolation=cv2.INTER_AREA) for i in n]
cv2.imwrite(os.path.join(SAI, "angulos.jpg"), np.vstack([np.hstack(cel[k:k + 6]) for k in range(0, 18, 6)]), [1, 90])
