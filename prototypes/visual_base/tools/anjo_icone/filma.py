"""Filme e folha do icone do Anjo (icone.py).

  python filma.py quadro <i> saida.png       um quadro do filme
  python filma.py video <a> <b> parte.mkv    trecho do filme, 60 fps (480 quadros no total)
  python filma.py junta saida.mp4 parte...   junta os trechos
  python filma.py folha saida.png            as opcoes ao lado da Besta e do Chapeu, na mesma escala

Em cima, o icone grande; embaixo, montagem na tela do jogo. ANJO_TELA aponta para a pasta com q/q####.jpg, quadros
do jogo em 1080x1920 gravados sem o icone do oponente. O icone so flutua: sobe e desce 9 px na tela do jogo,
em laco de 8 s. Nao ha animacao propria."""
import math
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import icone
from giz import BLUE, CREAM, GOLD, RED, VOID, Canvas, beast, hat

AQUI = os.path.dirname(os.path.abspath(__file__))
TELA = os.environ.get("ANJO_TELA", os.path.join(AQUI, "jogo"))
FONTE = os.environ.get("ANJO_FONTE", os.path.join(AQUI, "../../../../assets/fonts/Giz.ttf"))
FFMPEG = os.environ.get("FFMPEG", "ffmpeg")
FPS, QUADROS, PRIMEIRO = 60, 480, 176
COL, ALTO, TH, UNID = 600, 520, 1066, 185             # coluna, icone grande, tela do jogo, pixels por unidade no icone grande
W, H = COL * 3, ALTO + TH
X0, X1, Y0, Y1 = 270, 810, 270, 639                   # recorte da tela onde o icone flutua, em multiplos de 9 (escala 5/9)
LINHA = (52, 46, 42)


def escreve(im, xy, texto, tam, cor, ancora="la"):
    """Texto com a fonte do jogo, direto na imagem BGR."""
    f = ImageFont.truetype(FONTE, tam)
    b = f.getbbox(texto, anchor=ancora)
    x0, y0 = max(0, int(xy[0] + b[0]) - 2), max(0, int(xy[1] + b[1]) - 2)
    x1, y1 = min(im.shape[1], int(xy[0] + b[2]) + 3), min(im.shape[0], int(xy[1] + b[3]) + 3)
    m = Image.new("L", (x1 - x0, y1 - y0))
    ImageDraw.Draw(m).text((xy[0] - x0, xy[1] - y0), texto, font=f, fill=255, anchor=ancora)
    a = np.asarray(m, np.float32)[..., None] / 255
    im[y0:y1, x0:x1] = (im[y0:y1, x0:x1] * (1 - a) + np.array(cor, np.float32) * a).astype(np.uint8)


def saida(arq, *cod):
    return subprocess.Popen([FFMPEG, "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (W, H), "-r", str(FPS), "-i", "-",
                             "-an", "-c:v", "libx264", "-threads", "2", *cod, "-pix_fmt", "yuv420p", arq], stdin=subprocess.PIPE)


class Filme:
    def __init__(self):
        self.pecas = [(nome, mk()) for nome, mk in icone.FINAIS]
        self.big = Canvas(COL, ALTO, UNID)
        self.mini = Canvas(X1 - X0, Y1 - Y0, 85.7)

    def quadro(self, i):
        i %= QUADROS
        a, boil = math.tau * i / QUADROS, int(i / FPS * 7) % 3
        sobe = 9 * math.sin(2 * a)
        jogo = cv2.imread(os.path.join(TELA, "q", "q%04d.jpg" % (PRIMEIRO + i)))
        fundo, vao = cv2.resize(jogo, (COL, TH), interpolation=cv2.INTER_AREA), jogo[Y0:Y1, X0:X1]
        im = np.empty((H, W, 3), np.uint8)
        for n, (nome, ps) in enumerate(self.pecas):
            b, m, d = self.big, self.mini, lambda t: ps
            b.clear()
            b.place(COL / 2, ALTO / 2 + 26 + sobe * UNID / 85.7, UNID, GOLD).icon(d, 0, boil)
            m.im = cv2.resize(vao, None, fx=m.ss, fy=m.ss, interpolation=cv2.INTER_LINEAR)
            m.place(540 - X0, 501 + sobe - Y0, 85.7, GOLD).icon(d, 0, boil)
            g_, t = b.out(), fundo.copy()
            escreve(g_, (24, 14), "%d" % (n + 1), 56, GOLD)
            escreve(g_, (74, 32), nome, 34, CREAM)
            t[Y0 * 5 // 9:Y1 * 5 // 9, X0 * 5 // 9:X1 * 5 // 9] = cv2.resize(m.out(), ((X1 - X0) * 5 // 9, (Y1 - Y0) * 5 // 9), interpolation=cv2.INTER_AREA)
            im[:ALTO, n * COL:(n + 1) * COL], im[ALTO:, n * COL:(n + 1) * COL] = g_, t
            if n:
                im[:, n * COL - 1:n * COL + 1] = LINHA
        im[ALTO - 1:ALTO + 1] = LINHA
        return im


def folha(arq):
    im = np.empty((1120, 1800, 3), np.uint8)
    im[:] = VOID

    def poe(d, cx, cy, cor):
        c = Canvas(520, 480, 190, ink=cor)
        c.icon(d, 0, 0)
        x, y = cx - 260, cy - 240
        im[y:y + 480, x:x + 520] = np.maximum(im[y:y + 480, x:x + 520], c.out())
    poe(beast, 500, 250, RED)
    poe(hat, 1300, 265, BLUE)
    escreve(im, (500, 520), "Besta, já no jogo", 30, CREAM, "ms")
    escreve(im, (1300, 520), "Mago, já escolhido", 30, CREAM, "ms")
    im[548:550, 60:-60] = LINHA
    for n, (nome, mk) in enumerate(icone.FINAIS):
        ps, cx = mk(), 300 + 600 * n
        poe(lambda t: ps, cx, 835, GOLD)
        escreve(im, (cx - 276, 572), "%d" % (n + 1), 56, GOLD)
        escreve(im, (cx, 1100), nome, 32, CREAM, "ms")
    cv2.imwrite(arq, im)


if __name__ == "__main__":
    op, *a = sys.argv[1:]
    if op == "quadro":
        cv2.imwrite(a[1], Filme().quadro(int(a[0])))
    elif op == "video":
        f, p = Filme(), saida(a[2], "-preset", "ultrafast", "-crf", "8")
        for i in range(int(a[0]), int(a[1])):
            p.stdin.write(f.quadro(i).tobytes())
        p.stdin.close()
        assert p.wait() == 0
    elif op == "junta":
        lista = a[0] + ".txt"
        open(lista, "w").write("".join("file '%s'\n" % os.path.abspath(x).replace("\\", "/") for x in a[1:]))
        subprocess.check_call([FFMPEG, "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", lista, "-an", "-c:v", "libx264", "-threads", "6",
                               "-preset", "medium", "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart", a[0]])
    elif op == "folha":
        folha(a[0])
