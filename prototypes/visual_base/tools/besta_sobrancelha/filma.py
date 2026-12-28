"""python filma.py juntas|1|2|3|folha <pasta dos quadros> <saida>.  Em cima a Besta de perto; embaixo ela na tela da partida, no tamanho do jogo."""
import os
import subprocess
import sys

import cv2
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "besta_blender"))
from video import FUNDO, RAIZ, RUBRO, escreve  # noqa: E402

OPCOES = [("Monocelha", "Monocelha"), ("Par", "Par"), ("Umaso", "Uma só")]
UNID, ACIMA, PX, CX, CY, N = 200, 500, 57.1, 360, 334, 499
CREME, LINHA = (214, 231, 239), (52, 46, 42)


def mesa():
    im = cv2.imread(os.path.join(RAIZ, "prototypes/visual_base/tools/besta_blender/mesa.png"))
    im[255:415, 270:460] = im[240, 360]              # apaga o rosto antigo
    return im


def le(p):
    r = cv2.imread(p, -1).astype(np.float32)
    a = r[..., 3:] / 255
    return r[..., :3] * a, a


def poe(im, cor, a, u, cx, cy):
    """O rosto (centro em cx, cy) com u pixels por unidade."""
    k = u / UNID
    t = int(round(cor.shape[1] * k)), int(round(cor.shape[0] * k))
    c, m = cv2.resize(cor, t, interpolation=cv2.INTER_AREA), cv2.resize(a, t, interpolation=cv2.INTER_AREA)[..., None]
    x, y = int(round(cx - t[0] / 2)), int(round(cy - ACIMA * k))
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + t[0], im.shape[1]), min(y + t[1], im.shape[0])
    v, c, m = im[y0:y1, x0:x1], c[y0 - y:y1 - y, x0 - x:x1 - x], m[y0 - y:y1 - y, x0 - x:x1 - x]
    v[:] = (v * (1 - m) + c).clip(0, 255).astype(np.uint8)


def coluna(n, i, pasta, fundo, larga, alto, baixo, u, corte):
    """alto = altura do quadro de perto; baixo = altura da partida; corte = primeira linha dela que aparece."""
    arq, nome = OPCOES[n]
    cor, a = le(os.path.join(pasta, arq, "mostra", "%04d.png" % i))
    g = np.empty((alto, larga, 3), np.uint8)
    g[:] = FUNDO
    poe(g, cor, a, u, larga / 2, alto * .62)
    escreve(g, (22, 14), str(n + 1), 50, RUBRO)
    escreve(g, (66, 30), nome, 32, CREME)
    x = (720 - larga) // 2
    j = fundo[corte:corte + baixo].copy()
    poe(j, cor, a, PX, CX, CY - corte)
    im = np.vstack([g, j[:, x:x + larga]])
    im[alto - 1:alto + 1] = LINHA
    return im


def grava(arq, quadros, w, h, capa):
    p = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (w, h), "-r", "60", "-i", "-", "-an", "-c:v", "libx264", "-preset", "fast",
                          "-threads", "2", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", arq + ".mp4"], stdin=subprocess.PIPE)
    for i, im in quadros:
        if i == capa:
            cv2.imwrite(arq + ".jpg", im, [cv2.IMWRITE_JPEG_QUALITY, 90])
        p.stdin.write(im.tobytes())
    p.stdin.close()
    assert p.wait() == 0
    print(arq, flush=True)


def juntas(pasta, saida):
    f = mesa()

    def quadros():
        for i in range(1, N + 1):
            im = np.hstack([coluna(n, i, pasta, f, 640, 600, 480, 132, 90) for n in range(3)])
            for x in (640, 1280):
                im[:, x - 1:x + 1] = LINHA
            yield i, im
    grava(os.path.join(saida, "sobrancelhas"), quadros(), 1920, 1080, 95)


def uma(n, pasta, saida):
    f = mesa()
    grava(os.path.join(saida, "sobrancelha-%d" % (n + 1)), ((i, coluna(n, i, pasta, f, 720, 640, 960, 146, 0)) for i in range(1, N + 1)), 720, 1600, (95, 205, 285)[n])


def folha(pasta, saida):
    """Em cima as figuras de hoje; embaixo as tres opcoes: cheia, riscada e no tamanho da partida."""
    sys.path[:0] = [os.path.join(AQUI, "..", "besta_lingua"), os.path.join(AQUI, "..", "anjo_icone")]
    from desenha import Canvas
    from giz import BEAST, BLUE, GOLD, hat
    import icone
    im = np.empty((1560, 1800, 3), np.uint8)
    im[:] = FUNDO
    anjo = icone.FINAIS[2][1]()
    for k, (d, cor, nome, dy) in enumerate([(lambda t: BEAST, RUBRO, "Besta hoje", 0), (hat, BLUE, "Mago", 12), (lambda t: anjo, GOLD, "Anjo", -20)]):
        c = Canvas(480, 480, 150, ink=cor)
        c.icon(d, 0, 0)
        x, y = 300 + 600 * k, 225 + dy
        o = c.out()[max(0, 240 - y):]
        a = im[max(0, y - 240):y + 240, x - 240:x + 240]
        a[:] = np.maximum(a, o)
        escreve(im, (x, 455), nome, 30, CREME, "ms")
    im[488:490, 60:-60] = LINHA
    for n, (arq, nome) in enumerate(OPCOES):
        x = 300 + 600 * n
        escreve(im, (30 + 600 * n, 512), str(n + 1), 56, RUBRO)
        escreve(im, (82 + 600 * n, 532), nome, 34, CREME)
        for k, (modo, y) in enumerate((("cheia", 850), ("riscada", 1330))):
            cor, a = le(os.path.join(pasta, arq, modo, "0001.png"))
            poe(im, cor, a, 175 if k == 0 else 120, x - (0 if k == 0 else 90), y)
            escreve(im, (x - (0 if k == 0 else 90), y + (215 if k == 0 else 165)), modo, 26, (150, 145, 140), "ms")
        for k, (modo, y) in enumerate((("cheia", 1250), ("riscada", 1430))):
            cor, a = le(os.path.join(pasta, arq, modo, "0001.png"))
            poe(im, cor, a, 57.1, x + 170, y)
        escreve(im, (x + 170, 1530), "na partida", 22, (150, 145, 140), "ms")
    cv2.imwrite(os.path.join(saida, "folha.png"), im)


if __name__ == "__main__":
    o, pasta, saida = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    {"juntas": juntas, "folha": folha}.get(o, lambda p, s: uma(int(o) - 1, p, s))(pasta, saida)
