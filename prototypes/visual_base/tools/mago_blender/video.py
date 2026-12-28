"""Monta os videos de revisao com os quadros que o Blender gravou: a esquerda o Mago grande, a direita a partida
em tamanho real (1 pixel = 1 pixel da tela de 1080).

  python video.py <quadros> <saida> gesto [...]        um mp4 por gesto e a capa (gesto:quadro escolhe a capa)
  python video.py <quadros> <saida> --junta            todos em sequencia e a folha de fotos
MAGO_JOGO aponta para q####.jpg: o pedaco da partida (540x960), com o Mago de oponente e gravada sem o rosto dele."""
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

cv2.setNumThreads(2)
AQUI = os.path.dirname(os.path.abspath(__file__))
FONTE = os.path.join(AQUI, "../../../../assets/fonts/Giz.ttf")
FUNDO, AZUL = np.array([11, 9, 8], np.float32), (255, 182, 107)
X, Y, W, H = 270, 90, 540, 960                      # pedaco da partida
ROSTO, ESCALA, VOLTA = (540, 501), 85.7 / 188, 480
NOMES = {"idle": "Parado", "look": "Pensando", "throw_low": "Lançar 1", "throw_spin": "Lançar 2", "throw_high": "Lançar 3", "react": "Susto",
         "attack": "Atacar", "damage": "Receber dano", "laugh": "Venceu", "hurt": "Perdeu", "magic_j": "J · Revelação Forçada", "magic_q": "Q · Substituição Arcana",
         "magic_k": "K · Destruição de Reforço", "monster": "Monstro · Ilusão Arcana", "numeral": "Numeral · Visão Arcana"}

POUSO, NA_MESA = {"throw_low": 81, "throw_spin": 83, "throw_high": 85}, {}      # quadro em que a carta ja pousou


def escreve(im, xy, texto, tam, cor=AZUL):
    f = ImageFont.truetype(FONTE, tam)
    x0, y0, x1, y1 = f.getbbox(texto)
    m = Image.new("L", (x1 + 4, y1 + 4))
    ImageDraw.Draw(m).text((0, 0), texto, font=f, fill=255)
    a = np.asarray(m, np.float32)[..., None] / 255
    r = im[xy[1]:xy[1] + a.shape[0], xy[0]:xy[0] + a.shape[1]]
    a = a[:r.shape[0], :r.shape[1]]
    r[:] = (r * (1 - a) + np.array(cor, np.float32) * a).astype(np.uint8)


def leque(jogo):
    """Silhueta das cartas na mao do oponente."""
    m = np.zeros(jogo.shape[:2], np.uint8)
    m[545:700, 120:420] = (jogo[545:700, 120:420].max(-1) > 70) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    cs = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]
    out = np.zeros_like(m)
    cv2.drawContours(out, [max(cs, key=cv2.contourArea)], -1, 255, -1)
    return out > 0


def quadro(pasta, nome, i):
    r = cv2.imread(os.path.join(pasta, nome, "%04d.png" % i), -1).astype(np.float32)
    a = r[..., 3:] / 255
    cor = r[..., :3] * a                                                 # pre-multiplicada, para encolher sem halo
    grande = (cor + FUNDO * (1 - a))[:960].astype(np.uint8)
    t, alt = int(round(960 * ESCALA)), int(round(len(r) * ESCALA))
    mini, ma = cv2.resize(cor, (t, alt), interpolation=cv2.INTER_AREA), cv2.resize(a, (t, alt), interpolation=cv2.INTER_AREA)[..., None]
    if nome in POUSO:                                                    # a carta fica na mesa ate o fim do video
        if i >= POUSO[nome]:
            NA_MESA.setdefault(nome, []).append((mini[460:].copy(), ma[460:].copy())) if i < POUSO[nome] + 18 else None
            mini[460:], ma[460:] = NA_MESA[nome][(i - POUSO[nome]) // 9 % 2 * 9]
    jogo = cv2.imread(os.path.join(os.environ["MAGO_JOGO"], "q%04d.jpg" % (1 + (i - 1) % VOLTA)))
    if os.path.isdir(os.path.join(pasta, nome + "_tela")):               # a tela inteira do celular, na metade do tamanho: o J vai ate a mao do jogador
        jogo = cv2.imread(os.path.join(os.environ["MAGO_JOGO"] + "_tela", "q%04d.jpg" % i))
        r = cv2.imread(os.path.join(pasta, nome + "_tela", "%04d.png" % i), -1).astype(np.float32)
        r[..., :3] *= r[..., 3:] / 255
        r = cv2.resize(r, (W, H), interpolation=cv2.INTER_AREA)
        novo = (jogo * (1 - r[..., 3:] / 255) + r[..., :3]).clip(0, 255).astype(np.uint8)
        escreve(grande, (30, 20), NOMES[nome], 46)
        im = np.hstack([grande, novo])
        im[:, 959:961] = (52, 46, 42)
        return im
    if os.path.isdir(os.path.join(pasta, nome + "_jogo")):               # filmado no lugar da partida: sai do quadro grande sem corte
        r = cv2.imread(os.path.join(pasta, nome + "_jogo", "%04d.png" % i), -1).astype(np.float32)
        a = r[..., 3:] / 255
        novo = (jogo * (1 - a) + r[..., :3] * a).clip(0, 255).astype(np.uint8)
        if nome == "magic_q":                                            # a carta entra e sai por tras do leque dele
            m = leque(jogo)
            novo[m] = jogo[m]
        escreve(grande, (30, 20), NOMES[nome], 46)
        im = np.hstack([grande, novo])
        im[:, 959:961] = (52, 46, 42)
        return im
    x, y = int(round(ROSTO[0] - X - 480 * ESCALA)), int(round(ROSTO[1] - Y - (480 + 130) * ESCALA))
    alvo = jogo[y:y + alt, x:x + t]
    alvo[:] = (alvo * (1 - ma[:len(alvo)]) + mini[:len(alvo)]).clip(0, 255).astype(np.uint8)
    escreve(grande, (30, 20), NOMES[nome], 46)
    im = np.hstack([grande, jogo])
    im[:, 959:961] = (52, 46, 42)
    return im


def ffmpeg(saida):
    return subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (960 + W, H), "-r", "60", "-i", "-", "-c:v", "libx264", "-preset", "medium",
                             "-crf", "17", "-pix_fmt", "yuv420p", "-threads", "4", "-movflags", "+faststart", saida], stdin=subprocess.PIPE)


if __name__ == "__main__":
    pasta, saida, *gestos = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    if gestos == ["--junta"]:
        nomes = [n for n in NOMES if os.path.exists(os.path.join(saida, n + ".mp4"))]
        lista = os.path.join(os.environ["TEMP"], "mago_lista.txt")
        with open(lista, "w") as h:
            h.write("".join("file '%s'\n" % os.path.abspath(os.path.join(saida, n + ".mp4")).replace("\\", "/") for n in nomes))
        subprocess.check_call(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", "-movflags", "+faststart", os.path.join(saida, "todos.mp4")])
        fotos = [cv2.resize(cv2.imread(os.path.join(saida, n + ".jpg"))[:, :958], (480, 480), interpolation=cv2.INTER_AREA) for n in nomes]
        fotos += [np.zeros_like(fotos[0]) + np.uint8(FUNDO)] * (-len(fotos) % 5)
        cv2.imwrite(os.path.join(saida, "fotos.jpg"), np.vstack([np.hstack(fotos[i:i + 5]) for i in range(0, len(fotos), 5)]), [cv2.IMWRITE_JPEG_QUALITY, 90])
        print("JUNTO", len(nomes))
        sys.exit()
    for g in gestos:
        nome, _, capa = g.partition(":")
        n = len([f for f in os.listdir(os.path.join(pasta, nome)) if f.endswith(".png")])
        ff = ffmpeg(os.path.join(saida, nome + ".mp4"))
        for i in range(1, n + 1):
            ff.stdin.write(quadro(pasta, nome, i).tobytes())
        ff.stdin.close()
        assert ff.wait() == 0
        cv2.imwrite(os.path.join(saida, nome + ".jpg"), quadro(pasta, nome, int(capa or n // 2)), [cv2.IMWRITE_JPEG_QUALITY, 92])
        print("VIDEO", nome, n, "quadros", flush=True)
