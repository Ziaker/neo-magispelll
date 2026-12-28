"""Junta os quadros que o Blender gravou em videos curtos: a esquerda o Mosqueteiro grande, a direita a partida
em tamanho real (1 pixel = 1 pixel da tela de 1080), com o oponente em prata.

  python video.py <quadros> <partida> <saida> [grupo ...]"""
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
FONTE = os.path.join(AQUI, "../../../../assets/fonts/Giz.ttf")
FUNDO, PRATA = np.array([11, 9, 8], np.float32), np.array([209, 201, 195], np.float32)
X, Y, W, H, ROSTO, ESCALA = 270, 90, 540, 960, (540, 501), 85.7 / 200
NOMES = {"idle": "Parado", "look": "Pensando", "throw_low": "Lançar 1", "throw_spin": "Lançar 2", "throw_high": "Lançar 3", "react": "Susto",
         "attack": "Atacar", "damage": "Receber dano", "laugh": "Venceu", "hurt": "Perdeu", "magic_j": "J · Tiro de Cobertura", "magic_q": "Q · Rajada Reveladora",
         "magic_k": "K · Tiro Certeiro", "monster": "Monstro · Recarga Rápida", "numeral": "Numeral · Munição Infinita"}
GRUPOS = {"1-parado": ["idle"], "2-lancamentos": ["throw_low", "throw_spin", "throw_high"], "3-reacoes": ["look", "react"],
          "4-combate": ["attack", "damage"], "5-fim-de-jogo": ["laugh", "hurt"], "6-magias": ["magic_j", "magic_q", "magic_k"], "7-monstro-e-numeral": ["monster", "numeral"]}
POUSO, NA_MESA = {"throw_low": 59, "throw_spin": 61, "throw_high": 63}, {}


def escreve(im, xy, texto, tam):
    f = ImageFont.truetype(FONTE, tam)
    _, _, x1, y1 = f.getbbox(texto)
    m = Image.new("L", (x1 + 4, y1 + 4))
    ImageDraw.Draw(m).text((0, 0), texto, font=f, fill=255)
    a = np.asarray(m, np.float32)[..., None] / 255
    r = im[xy[1]:xy[1] + a.shape[0], xy[0]:xy[0] + a.shape[1]]
    a = a[:r.shape[0], :r.shape[1]]
    r[:] = (r * (1 - a) + PRATA * a).astype(np.uint8)


def prateia(im):
    """A partida foi gravada com o oponente azul: o azul vira prata."""
    f = im.astype(np.float32)
    b, g, r = f[..., 0], f[..., 1], f[..., 2]
    q = np.clip((b - r - 12) / 30, 0, 1)[..., None]
    return f * (1 - q) + PRATA * (b / 255)[..., None] * q


def leque(jogo):
    m = np.zeros(jogo.shape[:2], np.uint8)
    m[545:700, 120:420] = (jogo[545:700, 120:420].max(-1) > 70) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    cs = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]
    out = np.zeros_like(m)
    cv2.drawContours(out, [max(cs, key=cv2.contourArea)], -1, 255, -1)
    return out > 0


def quadro(pasta, partida, nome, i, n, geral):
    r = cv2.imread(os.path.join(pasta, nome, "%04d.png" % i), -1).astype(np.float32)
    a = r[..., 3:] / 255
    cor = r[..., :3] * a
    grande = (cor + FUNDO * (1 - a))[:960].astype(np.uint8)
    t, alt = int(round(960 * ESCALA)), int(round(len(r) * ESCALA))
    mini, ma = cv2.resize(cor, (t, alt), interpolation=cv2.INTER_AREA), cv2.resize(a, (t, alt), interpolation=cv2.INTER_AREA)[..., None]
    p = POUSO.get(nome)
    if p and i >= p:                                                    # a carta fica na mesa e some no fim do trecho
        if i < p + 18:
            NA_MESA.setdefault(nome, []).append((mini[460:].copy(), ma[460:].copy()))
        c, m = NA_MESA[nome][(i - p) // 9 % 2 * 9]
        some = min(1, (n - i) / 10)
        mini[460:], ma[460:] = c * some, m * some
    jogo = prateia(cv2.imread(os.path.join(partida, "q%04d.jpg" % (1 + geral % 480)))).astype(np.uint8)
    antes = jogo.copy()
    x, y = int(round(ROSTO[0] - X - 480 * ESCALA)), int(round(ROSTO[1] - Y - 480 * ESCALA))
    alvo = jogo[y:y + alt, x:x + t]
    alvo[:] = (alvo * (1 - ma[:len(alvo)]) + mini[:len(alvo)]).clip(0, 255).astype(np.uint8)
    if not p:                                                           # o leque dele fica na frente do mosquete
        m = leque(antes)
        jogo[m] = antes[m]
    escreve(grande, (30, 20), NOMES[nome], 46)
    im = np.hstack([grande, jogo])
    im[:, 959:961] = (52, 46, 42)
    return im


if __name__ == "__main__":
    pasta, partida, saida, *quais = sys.argv[1:]
    for g in quais or GRUPOS:
        s = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (960 + W, H), "-r", "60", "-i", "-", "-c:v", "libx264", "-preset", "fast",
                              "-crf", "18", "-pix_fmt", "yuv420p", "-threads", "3", "-movflags", "+faststart", os.path.join(saida, "mosqueteiro-%s.mp4" % g)], stdin=subprocess.PIPE)
        geral = 0
        for nome in GRUPOS[g]:
            n = len([f for f in os.listdir(os.path.join(pasta, nome)) if f.endswith(".png")])
            for i in range(1, n + 1):
                s.stdin.write(quadro(pasta, partida, nome, i, n, geral).tobytes())
                geral += 1
        s.stdin.close()
        assert s.wait() == 0
        print(g, geral, "quadros, %.1f s" % (geral / 60), flush=True)
