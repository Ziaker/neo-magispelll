"""python filma.py video <0|1|2> <pasta> | folha <pasta>.  Em cima a Besta grande; embaixo ela na tela da partida, no tamanho do jogo."""
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import desenha
from desenha import Besta, Canvas, LINGUAS, RED
from giz import BLUE, CREAM, GOLD, BEAST, Piece, hat

sys.path.insert(0, os.path.join(desenha.AQUI, "..", "anjo_icone"))
import icone

RAIZ = os.path.abspath(os.path.join(desenha.AQUI, "..", "..", "..", ".."))
FONTE = os.path.join(RAIZ, "assets", "fonts", "Giz.ttf")
W, ALTO, BAIXO, N = 720, 600, 960, 540
UNID, CX, CY = 57.1, 360, 334                              # o rosto na tela de 720 x 1280
SALA = (208 / 1.5, (float(os.environ.get("FOE_Y", 700)) - 75) / 1.5)   # Enemy.room


def escreve(im, xy, txt, tam, cor, anc="la"):
    p = Image.fromarray(im[..., ::-1])
    ImageDraw.Draw(p).text(xy, txt, font=ImageFont.truetype(FONTE, tam), fill=tuple(cor[::-1]), anchor=anc)
    im[:] = np.asarray(p)[..., ::-1]


def mesa():
    im = cv2.imread(os.path.join(RAIZ, "prototypes/visual_base/tools/besta_blender/mesa.png"))
    im[255:415, 270:460] = im[240, 360]
    return im[:BAIXO]


class Sala:
    """Enemy._keep_in_room: o rosto encolhe e anda para caber entre o painel e o leque."""
    def __init__(self):
        self.fit, self.push = 1.0, 0.0

    def __call__(self, B):
        a, b = B.caixa()
        fica = np.exp(-11 / 60)
        fit = min(1.0, (SALA[1] - SALA[0]) / ((b[1] - a[1]) * UNID))
        self.fit = min(fit, 1 + (self.fit - 1) * fica)
        y0, y1 = CY + a[1] * UNID * self.fit, CY + b[1] * UNID * self.fit
        self.push = float(np.clip(self.push * fica, SALA[0] - y0, SALA[1] - y1))
        return self.fit, self.push


def video(i, pasta):
    L = LINGUAS[i]
    B, S, fundo = Besta(L), Sala(), mesa()
    big = Canvas(W, ALTO, 146, ink=RED, center=(360, 296))
    x0, x1, y0, y1 = 180, 540, 80, 430
    vao = cv2.resize(fundo[y0:y1, x0:x1], None, fx=2, fy=2, interpolation=cv2.INTER_LINEAR)
    mini = Canvas(x1 - x0, y1 - y0, UNID)
    tit = np.zeros((90, W, 3), np.uint8)
    escreve(tit, (24, 12), str(i + 1), 56, RED)
    escreve(tit, (74, 30), L.nome, 34, CREAM)
    arq = os.path.join(pasta, "lingua-%d.mp4" % (i + 1))
    p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (W, ALTO + BAIXO), "-r", "60", "-i", "-", "-an",
                          "-c:v", "libx264", "-threads", "2", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", arq], stdin=subprocess.PIPE)
    menor, sobe = 1.0, 0.0
    for q in range(N):
        B.q, boil = q, int(q / 60 * 7) % 3
        big.clear()
        big.icon(B, 0, boil)
        f, d = S(B)
        menor, sobe = min(menor, f), min(sobe, d)
        mini.im = vao.copy()
        mini.place(CX - x0, CY - y0 + d, UNID * f, RED).icon(B, 0, boil)
        a, g = big.out(), fundo.copy()
        a[:90] = np.maximum(a[:90], tit)
        g[y0:y1, x0:x1] = mini.out()
        im = np.vstack([a, g])
        im[ALTO - 1:ALTO + 1] = (52, 46, 42)
        p.stdin.write(im.tobytes())
    p.stdin.close()
    assert p.wait() == 0
    print(L.nome, "menor tamanho na partida %.2f, sobe ate %.0f px" % (menor, -sobe))


def folha(pasta):
    im = np.empty((1330, 1800, 3), np.uint8)
    im[:] = (11, 9, 8)

    def poe(d, cx, cy, cor, u, r=290):
        c = Canvas(2 * r, 2 * r, u, ink=cor)
        c.icon(d, 0, 0)
        y = max(0, cy - r)
        a = im[y:cy + r, cx - r:cx + r]
        a[:] = np.maximum(a, c.out()[y - cy + r:][:len(a)])
    anjo = icone.FINAIS[2][1]()
    for n, (d, cor, nome, dy) in enumerate([(lambda t: BEAST, RED, "Besta hoje: 2 figuras", 0), (hat, BLUE, "Mago", 12), (lambda t: anjo, GOLD, "Anjo", -20)]):
        poe(d, 300 + 600 * n, 225 + dy, cor, 150, 240)
        escreve(im, (300 + 600 * n, 455), nome, 30, CREAM, "ms")
    im[488:490, 60:-60] = (52, 46, 42)
    for n, L in enumerate(LINGUAS):
        x = 300 + 600 * n
        B = Besta(L)
        poe(B, x, 735, RED, 186)
        escreve(im, (30 + 600 * n, 512), str(n + 1), 56, RED)
        escreve(im, (x, 1075), L.nome, 32, CREAM, "ms")
        for k, solid in enumerate((True, False)):           # no tamanho do jogo: cheia e riscada
            B.ling.solid = solid
            poe(B, x - 110 + 220 * k, 1170, RED, 57.1 * 1.5 * .8, 109)
            escreve(im, (x - 110 + 220 * k, 1305), ("cheia", "riscada")[k], 22, (150, 145, 140), "ms")
    cv2.imwrite(os.path.join(pasta, "folha.png"), im)


if __name__ == "__main__":
    video(int(sys.argv[2]), sys.argv[3]) if sys.argv[1] == "video" else folha(sys.argv[2])
