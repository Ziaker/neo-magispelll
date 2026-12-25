"""Videos de revisao: a esquerda o Anjo grande, a direita o recorte da partida em tamanho real (1 pixel = 1 pixel da tela de 1080).

  python filma.py video <pasta> <gesto> [...]     <pasta>/<gesto>.mp4, cada um comeca e termina no mesmo instante do parado
  python filma.py junta <pasta> <saida.mp4>       todos em sequencia, sem emenda
  python filma.py foto <pasta> <gesto> <quadro>   <pasta>/<gesto>.jpg, a capa do video
ANJO_TELA aponta para a pasta com q####.jpg: quadros do jogo em 1080x1920 gravados sem o rosto do oponente."""
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
import corpo as C
import tela as V
from giz import CREAM, GOLD

TELA = os.environ.get("ANJO_TELA", "jogo")
FONTE = os.path.join(V.HERE, "../../../../assets/fonts/Giz.ttf")
X, Y, W, H, ROSTO, ESCALA, PRIMEIRO, VOLTA = 270, 90, 540, 960, (540, 501), 85.7, 176, 480
NOMES = {"idle": "Parado", "look": "Pensando", "throw_low": "Lançar 1", "throw_spin": "Lançar 2", "throw_high": "Lançar 3", "react": "Susto",
         "attack": "Atacar", "damage": "Receber dano", "laugh": "Venceu", "hurt": "Perdeu", "magic_j": "J · Benção Divina", "magic_q": "Q · Visão Celestial",
         "magic_k": "K · Reforço Angelical", "monster": "Monstro · Proteção Divina", "numeral": "Numeral · Benção Eterna"}


def escreve(im, xy, texto, tam, cor):
    f = ImageFont.truetype(FONTE, tam)
    x0, y0, x1, y1 = f.getbbox(texto)
    m = Image.new("L", (x1 + 4, y1 + 4))
    ImageDraw.Draw(m).text((0, 0), texto, font=f, fill=255)
    a = np.asarray(m, np.float32)[..., None] / 255
    r = im[xy[1]:xy[1] + a.shape[0], xy[0]:xy[0] + a.shape[1]]
    r[:] = (r * (1 - a) + np.array(cor, np.float32) * a).astype(np.uint8)


class Filme:
    def __init__(self):
        self.big, self.mini = V.tela(), V.Tela(W, H, ESCALA, 2, center=(ROSTO[0] - X, ROSTO[1] - Y))

    def quadro(self, e, f, nome):
        boil, pose = int(f / C.FPS * 7) % 3, V.pose_of(e)
        a = self.big.frame(pose, 0, boil, e[5])
        escreve(a, (30, 20), NOMES[nome], 46, GOLD)
        jogo = cv2.imread(os.path.join(TELA, "q%04d.jpg" % (PRIMEIRO + f % VOLTA)))[Y:Y + H, X:X + W]
        self.mini.im = cv2.resize(jogo, None, fx=2, fy=2, interpolation=cv2.INTER_LINEAR)
        b = self.mini.frame(pose, 0, boil, e[5], clear=False)
        im = np.hstack([a, b])
        im[:, V.SIZE - 1:V.SIZE + 1] = (52, 46, 42)
        return im


def seq_of(clips, nome):
    if nome == "idle":                                   # a volta inteira, comecando onde os outros comecam
        s, n = clips["idle"], clips["idle"]["N"] - 1
        first = n - int(.55 * C.FPS)
        return [(s, (first + i) % n, None, 0, 0, None) for i in range(n)]
    return V.timeline(clips, [nome])


if __name__ == "__main__":
    op, pasta, *rest = sys.argv[1:]
    os.makedirs(pasta, exist_ok=True)
    if op == "junta":
        nomes = [n for n in V.ORDER if os.path.exists(os.path.join(pasta, n + ".mp4"))]
        lista = os.path.join(os.environ.get("TEMP", pasta), "anjo_lista.txt")
        with open(lista, "w") as h:
            h.write("".join("file '%s'\n" % os.path.abspath(os.path.join(pasta, n + ".mp4")).replace("\\", "/") for n in nomes))
        subprocess.check_call(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", "-movflags", "+faststart", rest[0]])
        print("JUNTO", nomes)
    else:
        filme = Filme()
        nomes = rest[:1] if op == "foto" else rest
        clips = {n: C.solve(V.load(n)) for n in {*nomes, "idle"}}
        for n in nomes:
            if op == "foto":
                i = int(rest[1])
                im = filme.quadro((clips[n], i, None, 0, 0, V.card_at(clips[n], i)), i, n)
                cv2.imwrite(os.path.join(pasta, n + ".jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 90])
                continue
            seq = seq_of(clips, n)
            ff = V.ffmpeg(os.path.join(pasta, n + ".mp4"), V.SIZE + W, H, 18)
            for f, e in enumerate(seq):
                ff.stdin.write(filme.quadro(e, f, n).tobytes())
            ff.stdin.close()
            assert ff.wait() == 0
            print("VIDEO", n, len(seq), flush=True)
