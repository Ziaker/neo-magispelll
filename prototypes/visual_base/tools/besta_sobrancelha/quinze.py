"""Os 15 gestos em video de 60 fps (a montagem e a mesma de besta_blender/video.py, com as poses e o enquadramento deste corpo).

  python quinze.py <pasta dos quadros> <saida> [gesto ...]   |   --junta: todos.mp4 e folha.jpg   |   --folha: so a folha"""
import functools
import os
import sys

import cv2
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "besta_blender"))
import video as V  # noqa: E402

POSE = {"idle": 233, "look": 149, "throw_low": 25, "throw_spin": 29, "throw_high": 25, "react": 25, "attack": 39, "damage": 57, "laugh": 110, "hurt": 113,
        "magic_j": 106, "magic_q": 88, "magic_k": 58, "monster": 109, "numeral": 85}
INTEIRO = ("numeral", "magic_k")                     # a acao desce ate a sua mao: a vista de perto mostra o quadro todo
V.NOMES = {k: (r, POSE[k]) for k, (r, _) in V.NOMES.items()}
_le = V.le
FOLGA, LINHAS = (160, 240), 1520                     # como em anima.py: parte dos quadros foi gravada mais alta, para nada sair cortado
CIMA = 24                                            # de perto, quanto da folga de cima aparece
V.ACIMA += FOLGA[0]


@functools.lru_cache(maxsize=1)
def le(pasta, nome, i):
    cor, a = _le(pasta, nome, i)
    if len(cor) == LINHAS:
        cor, a = (np.pad(v, (FOLGA, (0, 0), (0, 0))) for v in (cor, a))
    return cor, a


def perto(cor, a, inteiro):
    de, n = (FOLGA[0], LINHAS) if inteiro else (FOLGA[0] - CIMA, V.ALTO)
    p = cor[de:de + n] + V.FUNDO * (1 - a[de:de + n])
    if inteiro:
        g = cv2.resize(p, (int(round(V.GRANDE * V.ALTO / n)), V.ALTO), interpolation=cv2.INTER_AREA)
        x = (V.GRANDE - g.shape[1]) // 2
        p = np.empty((V.ALTO, V.GRANDE, 3), np.float32)
        p[:] = V.FUNDO
        p[:, x:x + g.shape[1]] = g
    return p.clip(0, 255).astype(np.uint8)


@functools.lru_cache(maxsize=1)
def em_duas(gesto):
    t = np.zeros((V.ALTO, V.GRANDE, 3), np.uint8)
    for n, parte in enumerate(V.NOMES[gesto][0].split(" · ")):
        V.escreve(t, (36, 26 + 58 * n), parte, 54)
    return t


def quadro(pasta, nome, i, fundo, titulo):
    if quadro.gesto == "magic_j":                    # la em cima a sobrancelha passaria sobre o titulo
        titulo = np.roll(titulo, V.ALTO - 110, 0)
    if quadro.gesto in ("monster", "numeral"):       # numa linha so, a carta e a sobrancelha encostam no fim dele
        titulo = em_duas(quadro.gesto)
    cor, a = le(pasta, nome, i)
    k = V.PX / 200                                   # a partida, igual a video.py
    t = (int(round(V.GRANDE * k)), int(round(len(cor) * k)))
    c, m = (cv2.resize(v, t, interpolation=cv2.INTER_AREA) for v in (cor, a))
    x, y = int(round(V.ROSTO[0] - t[0] / 2)), int(round(V.ROSTO[1] - V.ACIMA * k))
    j = fundo.copy()
    v = j[y:y + t[1], x:x + t[0]]
    v[:] = (v * (1 - m[..., None]) + c).clip(0, 255).astype(np.uint8)
    im = np.hstack([np.maximum(perto(cor, a, quadro.gesto in INTEIRO), titulo), j])   # INTEIRO vale tambem na respirada do fim
    im[:, V.GRANDE - 1:V.GRANDE + 1] = (52, 46, 42)
    return im


def folha(pasta, saida):
    """A pose principal de cada gesto, com o quadro inteiro na largura: nada da sobrancelha nem da carta fica cortado."""
    c, h = 420, 370
    im = np.empty((3 * h + 20, 5 * c, 3), np.uint8)
    im[:] = V.FUNDO
    for q, (nome, (rotulo, i)) in enumerate(V.NOMES.items()):
        cor, a = le(pasta, nome, i)
        ys = np.nonzero(a[..., 0].max(1) > .1)[0]
        p = (cor + V.FUNDO * (1 - a))[FOLGA[0] - CIMA:][:1000]
        if ys[0] < FOLGA[0] - CIMA or ys[-1] >= FOLGA[0] - CIMA + 1000:
            print("CORTADO", nome, ys[0], ys[-1])
        p = cv2.resize(p, (396, 302), interpolation=cv2.INTER_AREA)
        y, x = (q // 5) * h, (q % 5) * c + 12
        im[y + 14:y + 316, x:x + 396] = p.clip(0, 255).astype(np.uint8)
        V.escreve(im, (x + 198, y + h - 16), rotulo, 27, (214, 231, 239), "ms")
    cv2.imwrite(os.path.join(saida, "folha.jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 92])


V.quadro, V.le = quadro, le
if __name__ == "__main__":
    pasta, saida, *quais = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    if quais == ["--junta"]:
        V.junta(pasta, os.path.abspath(saida))
        folha(pasta, saida)
    elif quais == ["--folha"]:
        folha(pasta, saida)
    else:
        f = V.mesa()
        for n in quais or V.NOMES:
            quadro.gesto = n
            V.video(pasta, saida, n, f)
