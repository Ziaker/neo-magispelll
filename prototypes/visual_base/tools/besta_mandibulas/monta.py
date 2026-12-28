"""Junta os quadros do Blender em videos de 60 fps: a esquerda a Besta de perto (nas magias, a mesa de perto), a direita a partida.

  python monta.py <quadros> <saida> [gesto ...]   |   --junta: todos.mp4 e folha.jpg   |   --prova passo colunas gesto ...: folhas de conferencia"""
import functools
import os
import subprocess
import sys

import cv2
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "besta_blender"))
import video as V  # noqa: E402

ALTO, GRANDE, LADO, E = V.ALTO, V.GRANDE, V.LADO, V.E
NOMES = {k: r for k, (r, _) in V.NOMES.items()}
TITULO = {**NOMES, "throw_low": "Rasante: bote", "throw_high": "Cometa: estilingue"}
MESA = ("magic_j", "magic_q", "magic_k", "monster", "numeral")
TAM = {"rosto": (1280, 640), "lanca": (1920, 680), "mesa": (3900, 560)}         # altura do quadro e linha do rosto, como em anima.QUADROS
tipo = lambda g: "mesa" if g in MESA else "lanca" if g.startswith("throw") else "rosto"
POSE = dict(idle=290, look=20, throw_low=44, throw_spin=42, throw_high=42, react=20, attack=30, damage=54, laugh=66, hurt=92, magic_j=128, magic_q=52, magic_k=94, monster=92, numeral=61)
TIRA = {"magic_q": "F", "magic_k": "FM", "monster": "F"}                       # cartas da foto da partida que aqui sao de verdade
ZOOM, TOPO = GRANDE / LADO, 166                                               # vista de perto da mesa
FIM = 30                                                                       # quadros de descanso no fim


@functools.lru_cache(maxsize=None)
def partida(gesto, some=0):
    """A foto da partida em 720 x 1280, sem o rosto antigo; some 0..1 apaga a sua mao."""
    im = cv2.imread(os.path.join(V.RAIZ, "prototypes/visual_base/tools/besta_blender/mesa.png"))
    im[280:420, 290:440] = im[240, 360]
    r = lambda x0, y0, x1, y1: (slice(int(y0 / E), int(y1 / E)), slice(int(x0 / E), int(x1 / E)))
    for q in TIRA.get(gesto, ""):
        a = r(273, 503.5, 337, 555) if q == "F" else r(265.5, 569.5, 345, 643)
        im[a] = (8, 3, 4) if q == "F" else np.median(im[a[0], int(375 / E):int(415 / E)], axis=1).astype(np.uint8)[:, None]     # o fundo da vaga vazia ao lado
    for s, x0, x1, cx in zip(some or (), ((-9, -9), (246, 254), (415, 407)), ((246, 254), (415, 407), (999, 999)), (170, 332, 524)):   # cada gole leva um par de cartas: ele se estreita ate sumir
        if s:
            y0, y1 = int(872 / E), int(1080 / E)
            m = np.zeros(im.shape[:2], np.uint8)
            cv2.fillPoly(m, [np.array([(x0[0], y0), (x1[0], y0), (x1[1], y1), (x0[1], y1)])], 255)
            par, fundo_ = im.copy(), im[240, 360].copy()
            par[m == 0] = fundo_
            im[m > 0] = fundo_
            if s < .95:
                par = cv2.warpAffine(par, np.float32([[1 - s, 0, cx * s], [0, 1, 0]]), (im.shape[1], im.shape[0]), flags=cv2.INTER_AREA, borderMode=cv2.BORDER_CONSTANT, borderValue=[int(v) for v in fundo_])
                im[y0:y1] = np.maximum(im[y0:y1], par[y0:y1])
    return im


@functools.lru_cache(maxsize=None)
def fundo(gesto, perto, some=0):
    im = partida(gesto, some)
    if not perto:
        return cv2.resize(im, (LADO, ALTO), interpolation=cv2.INTER_AREA)
    y0, y1 = TOPO / E, (TOPO + ALTO / ZOOM) / E
    return cv2.resize(im[int(round(y0)):int(round(y1))], (GRANDE, ALTO), interpolation=cv2.INTER_CUBIC)


@functools.lru_cache(maxsize=2)
def le(pasta, nome, i):
    r = cv2.imread(os.path.join(pasta, nome, "%04d.png" % i), -1).astype(np.float32)
    a = r[..., 3:] / 255
    return r[..., :3] * a, a


def cola(base, cor, a, px, centro, gesto):
    """Poe o quadro sobre a base: px pixels por unidade, centro do rosto em centro."""
    alto, acima = TAM[tipo(gesto)]
    w = alto * cor.shape[1] / len(cor)
    k = px * w / 200 / cor.shape[1]
    y0 = centro[1] - acima * px / 200
    n = min(len(cor), int((len(base) - y0) / k) + 2)
    M = np.float32([[k, 0, centro[0] - cor.shape[1] * k / 2], [0, k, y0]])
    if k < .7:                                       # encolhe com media antes de encaixar
        t = (max(1, round(cor.shape[1] * k)), max(1, round(n * k)))
        cor, a = (cv2.resize(v[:n], t, interpolation=cv2.INTER_AREA).reshape(t[1], t[0], -1) for v in (cor, a))
        M[0, 0] = M[1, 1] = 1
    else:
        cor, a = cor[:n], a[:n]
    t = (base.shape[1], len(base))
    c = cv2.warpAffine(cor, M, t, flags=cv2.INTER_LINEAR)
    m = cv2.warpAffine(a, M, t, flags=cv2.INTER_LINEAR)[..., None]
    return (base * (1 - m) + c).clip(0, 255).astype(np.uint8)


@functools.lru_cache(maxsize=4)
def titulo(gesto):
    t = np.zeros((ALTO, GRANDE, 3), np.uint8)
    for n, parte in enumerate(TITULO[gesto].split(" · ")):
        V.escreve(t, (36, 26 + 58 * n), parte, 44 if gesto in MESA else 54)
    return t


def quadro(pasta, gesto, i, de=None):
    cor, a = le(pasta, de or gesto, i)
    if de:                                           # no respiro do fim, a carta que ela jogou continua na mesa
        if tipo(gesto) == "lanca":
            fim = le(pasta, gesto, conta(pasta, gesto))
            cor, a = (np.vstack([np.pad(v, ((40, 0), (0, 0), (0, 0))), u[1320:]]) for v, u in zip((cor, a), fim))
    some = tuple(round(float(np.clip((i - f) / 5, 0, 1)), 2) for f in (21, 37, 50)) if gesto == "numeral" else 0
    if gesto in MESA:
        p = cola(fundo(gesto, True, some), cor, a, V.PX * ZOOM, (V.ROSTO[0] * ZOOM, (V.ROSTO[1] - TOPO) * ZOOM), gesto)
    else:
        liso = np.empty((ALTO, GRANDE, 3), np.uint8)
        liso[:] = V.FUNDO.astype(np.uint8)
        p = cola(liso, cor, a, 200, (GRANDE / 2, 544), gesto)
    j = cola(fundo(gesto, False, some), cor, a, V.PX, V.ROSTO, gesto)
    im = np.hstack([np.maximum(p, titulo(gesto)), j])
    im[:, GRANDE - 1:GRANDE + 1] = (52, 46, 42)
    return im


def conta(pasta, gesto):
    return max(int(f[:4]) for f in os.listdir(os.path.join(pasta, gesto)))


def video(pasta, saida, gesto):
    n = conta(pasta, gesto)
    s = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (GRANDE + LADO, ALTO), "-r", "60", "-i", "-", "-c:v", "libx264", "-preset", "fast",
                          "-crf", "18", "-pix_fmt", "yuv420p", "-threads", "3", "-movflags", "+faststart", os.path.join(saida, gesto + ".mp4")], stdin=subprocess.PIPE)
    for i in range(1, n + 1):
        im = quadro(pasta, gesto, i)
        if i == POSE[gesto]:
            cv2.imwrite(os.path.join(saida, gesto + ".jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 88])
        s.stdin.write(im.tobytes())
    for i in range(2, 2 + FIM) if gesto not in ("idle", "look") else ():
        s.stdin.write((im if gesto in MESA else quadro(pasta, gesto, i, "idle")).tobytes())
    s.stdin.close()
    assert s.wait() == 0
    print(gesto, n, flush=True)


def junta(pasta, saida):
    lista = os.path.join(saida, "_lista.txt")
    with open(lista, "w") as h:
        h.writelines("file '%s.mp4'\n" % n for n in NOMES)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", "-movflags", "+faststart", os.path.join(saida, "todos.mp4")], check=True)
    os.remove(lista)
    c, h = 420, 400
    im = np.empty((3 * h + 20, 5 * c, 3), np.uint8)
    im[:] = V.FUNDO
    for q, n in enumerate(NOMES):
        p = cv2.resize(quadro(pasta, n, POSE[n])[:, :GRANDE - 1], (408, 336), interpolation=cv2.INTER_AREA)
        if n not in MESA:
            p[:27, :160] = V.FUNDO
        y, x = (q // 5) * h, (q % 5) * c + 6
        im[y + 8:y + 344, x:x + 408] = p
        V.escreve(im, (x + 204, y + h - 18), NOMES[n], 27, (214, 231, 239), "ms")
    cv2.imwrite(os.path.join(saida, "folha.jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 92])


def beiras(pasta, *gestos):
    """Nada pode tocar a beira do quadro gravado, nem a do video (a sua mao entra por baixo no Numeral)."""
    for g in gestos or NOMES:
        r, v = [], []
        for i in range(1, conta(pasta, g) + 1):
            a = le(pasta, g, i)[1][..., 0]
            if a[:3].max() > .1 or a[:, :3].max() > .1 or a[:, -3:].max() > .1 or a[-3:].max() > .1:
                r.append(i)
            if g not in MESA:
                acima = TAM[tipo(g)][1]
                ys = np.flatnonzero(a[:acima + 536].max(1) > .1)
                if ys[0] < acima - 542:
                    v.append(i)
        print(g, conta(pasta, g), "beira do quadro:", r[:6] or "nada", "| topo do video:", v[:6] or "nada", flush=True)


def prova(pasta, saida, passo, col, *gestos):
    os.makedirs(saida, exist_ok=True)
    for g in gestos:
        fs = sorted(int(f[:4]) for f in os.listdir(os.path.join(pasta, g)))
        L = []
        for i in [f for f in fs if (f - 1) % int(passo) == 0]:
            q = quadro(pasta, g, i)
            q = np.hstack([q[:, :GRANDE], q[100:730, GRANDE:].copy()]) if False else q
            p = cv2.resize(q[:, :GRANDE], (328, 270), interpolation=cv2.INTER_AREA)
            m = cv2.resize(q[150:700, GRANDE + 90:GRANDE + 560], (231, 270), interpolation=cv2.INTER_AREA)
            c = np.hstack([p, m])
            cv2.putText(c, str(i), (4, 264), 0, .5, (200, 230, 200), 1, cv2.LINE_AA)
            c[:, -1] = c[-1] = 70
            L.append(c)
        while len(L) % int(col):
            L.append(L[0] * 0)
        cv2.imwrite(os.path.join(saida, g + ".png"), np.vstack([np.hstack(L[k:k + int(col)]) for k in range(0, len(L), int(col))]))
        print(g, len(fs))


if __name__ == "__main__":
    pasta, saida, *quais = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    if quais[:1] == ["--junta"]:
        junta(pasta, saida)
    elif quais[:1] == ["--beiras"]:
        beiras(pasta, *quais[1:])
    elif quais[:1] == ["--prova"]:
        prova(pasta, saida, *quais[1:])
    else:
        for g in quais or NOMES:
            video(pasta, saida, g)
