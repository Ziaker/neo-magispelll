"""Junta os quadros do Blender em videos de 60 fps: a esquerda a Besta grande, a direita ela na tela da partida, no tamanho do jogo.

  python video.py <pasta dos quadros> <saida> [gesto ...]      um mp4 e uma capa por gesto
  python video.py <pasta dos quadros> <saida> --junta          todos.mp4 e folha.jpg"""
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "../../../.."))
FONTE = os.path.join(RAIZ, "assets", "fonts", "Giz.ttf")
FUNDO, RUBRO = np.array([11, 9, 8], np.float32), (107, 107, 255)
GRANDE, ACIMA, ALTO, LADO = 1312, 520, 1080, 608     # quadro do Blender (200 px por unidade), linha do rosto nele, video
E = LADO / 720                                       # a partida foi gravada em 720 x 1280
ROSTO, PX = (360 * E, 334 * E), 57.1 * E
NOMES = {"idle": ("Parado", 187), "look": ("Pensando", 28), "throw_low": ("Lançar 1", 19), "throw_spin": ("Lançar 2", 19), "throw_high": ("Lançar 3", 35),
         "react": ("Susto", 14), "attack": ("Atacar", 31), "damage": ("Receber dano", 35), "laugh": ("Venceu", 56), "hurt": ("Perdeu", 88),
         "magic_j": ("J · Recuperação Selvagem", 61), "magic_q": ("Q · Troca Predatória", 70), "magic_k": ("K · Roubo Brutal", 43),
         "monster": ("Monstro · Fúria Selvagem", 80), "numeral": ("Numeral · Fúria Sanguinária", 55)}


def escreve(im, xy, txt, tam, cor=RUBRO, anc="la"):
    p = Image.fromarray(im[..., ::-1])
    ImageDraw.Draw(p).text(xy, txt, font=ImageFont.truetype(FONTE, tam), fill=tuple(cor[::-1]), anchor=anc)
    im[:] = np.asarray(p)[..., ::-1]


def mesa():
    im = cv2.imread(os.path.join(RAIZ, "prototypes/visual_base/tools/besta_blender/mesa.png"))
    im[280:420, 290:440] = im[240, 360]              # apaga o rosto antigo
    return cv2.resize(im, (LADO, ALTO), interpolation=cv2.INTER_AREA)


def le(pasta, nome, i):
    r = cv2.imread(os.path.join(pasta, nome, "%04d.png" % i), -1).astype(np.float32)
    a = r[..., 3:] / 255
    return r[..., :3] * a, a


def quadro(pasta, nome, i, fundo, titulo):
    cor, a = le(pasta, nome, i)
    g = (cor + FUNDO * (1 - a))[:ALTO].clip(0, 255).astype(np.uint8)
    g = np.maximum(g, titulo)
    k = PX / 200
    t = (int(round(GRANDE * k)), int(round(len(cor) * k)))
    c, m = cv2.resize(cor, t, interpolation=cv2.INTER_AREA), cv2.resize(a, t, interpolation=cv2.INTER_AREA)[..., None]
    x, y = int(round(ROSTO[0] - t[0] / 2)), int(round(ROSTO[1] - ACIMA * k))
    j = fundo.copy()
    v = j[y:y + t[1], x:x + t[0]]
    v[:] = (v * (1 - m) + c).clip(0, 255).astype(np.uint8)
    im = np.hstack([g, j])
    im[:, GRANDE - 1:GRANDE + 1] = (52, 46, 42)
    return im


def video(pasta, saida, nome, fundo):
    tit = np.zeros((ALTO, GRANDE, 3), np.uint8)
    escreve(tit, (36, 26), NOMES[nome][0], 54)
    n = len([f for f in os.listdir(os.path.join(pasta, nome)) if f.endswith(".png")])
    s = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (GRANDE + LADO, ALTO), "-r", "60", "-i", "-", "-c:v", "libx264", "-preset", "fast",
                          "-crf", "18", "-pix_fmt", "yuv420p", "-threads", "3", "-movflags", "+faststart", os.path.join(saida, nome + ".mp4")], stdin=subprocess.PIPE)
    for i in range(1, n + 1):
        im = quadro(pasta, nome, i, fundo, tit)
        if i == NOMES[nome][1]:
            cv2.imwrite(os.path.join(saida, nome + ".jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 88])
        s.stdin.write(im.tobytes())
    if nome != "idle":                               # respira meio segundo no repouso antes de repetir
        for i in range(2, 32):
            s.stdin.write(quadro(pasta, "idle", i, fundo, tit).tobytes())
    s.stdin.close()
    assert s.wait() == 0
    print(nome, n, flush=True)


def junta(pasta, saida):
    lista = os.path.join(pasta, "_lista.txt")
    with open(lista, "w") as h:
        h.writelines("file '%s'\n" % os.path.join(saida, n + ".mp4").replace("\\", "/") for n in NOMES)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", "-movflags", "+faststart", os.path.join(saida, "todos.mp4")], check=True)
    os.remove(lista)
    c, h = 420, 440
    im = np.empty((3 * h + 20, 5 * c, 3), np.uint8)
    im[:] = FUNDO
    for q, (nome, (rotulo, i)) in enumerate(NOMES.items()):
        cor, a = le(pasta, nome, i)
        p = (cor + FUNDO * (1 - a))[130:1115, 156:1156]
        p = cv2.resize(p, (396, 390), interpolation=cv2.INTER_AREA)
        y, x = (q // 5) * h, (q % 5) * c + 12
        im[y:y + len(p), x:x + 396] = p.clip(0, 255).astype(np.uint8)
        escreve(im, (x + 198, y + h - 16), rotulo, 27, (214, 231, 239), "ms")
    cv2.imwrite(os.path.join(saida, "folha.jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 92])


if __name__ == "__main__":
    pasta, saida, *quais = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    if quais == ["--junta"]:
        junta(pasta, saida)
    else:
        f = mesa()
        for n in quais or NOMES:
            video(pasta, saida, n, f)
