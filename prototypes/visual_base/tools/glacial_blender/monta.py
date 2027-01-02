"""Junta os quadros do Blender em videos de 60 fps: a esquerda a personagem de perto, a direita a partida.

  python monta.py <pasta> <saida> [gesto ...]   |   --prova passo colunas gesto ...   |   --beiras   |   --tres"""
import functools
import os
import subprocess
import sys

import cv2
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "besta_blender"))
import video as V  # noqa: E402

ALTO, GRANDE, LADO = V.ALTO, V.GRANDE, V.LADO
GESTOS = ("idle", "look", "throw_low", "throw_high", "throw_spin", "attack_justa", "attack_dardo", "attack_nariz")
TITULO = dict(idle="Parado: patinador", look="Pensando: cabeça pesada", throw_low="Lançamento 1: prancha", throw_high="Lançamento 2: sinuca", throw_spin="Lançamento 3: beisebol",
              attack_justa="Ataque A: justa", attack_dardo="Ataque B: dardo", attack_nariz="Ataque C: Pinóquio")
TAM = {"rosto": (1280, 640), "lanca": (1920, 680), "ataque": (2600, 680)}                       # altura do quadro e linha do rosto
tipo = lambda g: "ataque" if g.startswith("attack") else "lanca" if g.startswith("throw") else "rosto"
POSE = dict(idle=117, look=188, throw_low=42, throw_high=56, throw_spin=63, attack_justa=92, attack_dardo=100, attack_nariz=106)
INK = (255, 242, 127)
FIM = 30                                                                 # quadros de descanso no fim do lancamento


@functools.lru_cache(maxsize=None)
def mesa_glacial():
    im = cv2.imread(os.path.join(V.RAIZ, "prototypes/visual_base/tools/besta_blender/mesa.png")).astype(np.float32)
    yy = np.arange(im.shape[0])[:, None]
    # usa a cor exata do fundo de mesa.png para nao deixar emenda visivel ao redor do icone
    bg_col = np.median(im[160:200, 40:140].reshape(-1, 3), axis=0)
    # apaga o icone antigo da Besta, o botao Opcoes e o selo Pronta
    im[210:425, 220:500] = bg_col
    im[55:125, 515:715] = bg_col
    im[470:540, 500:670] = bg_col
    # tinge os pixels vermelhos do lado de cima (borda, maos, cartas, placar)
    b, g, r = im[..., 0], im[..., 1], im[..., 2]
    m_red = np.clip((r - b - 4.0) / 26.0, 0.0, 1.0) * (yy < 672)
    lum = np.clip(r / 255.0, 0.0, 1.0)
    target = lum[..., None] * np.array(INK, np.float32)
    out = im * (1.0 - m_red[..., None]) + target * m_red[..., None]
    # apaga a palavra 'BESTA' e escreve 'GLACIAL'
    out[14:52, 16:128] = bg_col
    out_u8 = np.clip(out, 0, 255).astype(np.uint8)
    V.escreve(out_u8, (20, 32), "GLACIAL", 26, INK, "lm")
    return out_u8


@functools.lru_cache(maxsize=None)
def fundo():
    return cv2.resize(mesa_glacial(), (LADO, ALTO), interpolation=cv2.INTER_AREA)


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
    V.escreve(t, (36, 26), TITULO[gesto], 54, INK)
    return t


def quadro(pasta, gesto, i, de=None):
    cor, a = le(pasta, de or gesto, i)
    ataque = gesto.startswith("attack")
    if de and not ataque:                                           # no respiro do fim, a carta que ela jogou continua na mesa
        fim = le(pasta, gesto, conta(pasta, gesto))
        cor, a = (np.vstack([np.pad(v, ((40, 0), (0, 0), (0, 0))), u[1320:]]) for v, u in zip((cor, a), fim))
    liso = np.empty((ALTO, GRANDE, 3), np.uint8)
    liso[:] = V.FUNDO.astype(np.uint8)
    quem = de if de and ataque else gesto
    p = cola(liso, cor, a, *((92, (GRANDE / 2, 290)) if ataque else (200, (GRANDE / 2, 544))), quem)      # de perto, o ataque precisa caber ate a ponta
    j = cola(fundo(), cor, a, V.PX, V.ROSTO, quem)
    im = np.hstack([np.maximum(p, titulo(gesto)), j])
    im[:, GRANDE - 1:GRANDE + 1] = (52, 46, 42)
    return im


def conta(pasta, gesto):
    return max(int(f[:4]) for f in os.listdir(os.path.join(pasta, gesto)) if f.endswith(".png"))


def video(pasta, saida, gesto):
    n = conta(pasta, gesto)
    s = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (GRANDE + LADO, ALTO), "-r", "60", "-i", "-", "-c:v", "libx264", "-preset", "fast",
                          "-crf", "18", "-pix_fmt", "yuv420p", "-threads", "3", "-movflags", "+faststart", os.path.join(saida, gesto + ".mp4")], stdin=subprocess.PIPE)
    laco = gesto in ("idle", "look")
    for volta in range(2 if laco else 1):
        for i in range(1, n - 1 if laco else n + 1):      # o ultimo quadro repete o primeiro, e o traco trocaria de desenho so nos dois finais
            im = quadro(pasta, gesto, i)
            if not volta and i == POSE[gesto]:
                cv2.imwrite(os.path.join(saida, gesto + ".jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 88])
            s.stdin.write(im.tobytes())
    if not laco:
        for i in range(1, FIM + 1):
            s.stdin.write(quadro(pasta, gesto, i, "idle").tobytes())
    s.stdin.close()
    assert s.wait() == 0
    print(gesto, n, flush=True)


def tres(saida):
    lista = os.path.join(saida, "_lista.txt")
    with open(lista, "w") as h:
        h.writelines("file '%s.mp4'\n" % n for n in GESTOS)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", "-movflags", "+faststart", os.path.join(saida, "tres.mp4")], check=True)
    os.remove(lista)


def beiras(pasta, *gestos):
    """Nada pode tocar a beira do quadro gravado, nem o topo do video."""
    for g in gestos or GESTOS:
        r, v = [], []
        for i in range(1, conta(pasta, g) + 1):
            a = le(pasta, g, i)[1][..., 0]
            if a[:3].max() > .1 or a[:, :3].max() > .1 or a[:, -3:].max() > .1 or (tipo(g) == "rosto" and a[-3:].max() > .1):
                r.append(i)
            acima = TAM[tipo(g)][1]
            if tipo(g) == "ataque":
                continue
            ys = np.flatnonzero(a[:acima + 536].max(1) > .1)
            if len(ys) and ys[0] < acima - 542:
                v.append(i)
        print(g, conta(pasta, g), "beira do quadro:", r[:6] or "nada", "| topo do video:", v[:6] or "nada", flush=True)


def prova(pasta, saida, passo, col, *gestos):
    os.makedirs(saida, exist_ok=True)
    for g in gestos:
        fs = sorted(int(f[:4]) for f in os.listdir(os.path.join(pasta, g)) if f.endswith(".png"))
        L = []
        for i in [f for f in fs if (f - 1) % int(passo) == 0]:
            q = quadro(pasta, g, i)
            p = cv2.resize(q[:, :GRANDE], (328, 270), interpolation=cv2.INTER_AREA)
            m = cv2.resize(q[150:700, GRANDE + 90:GRANDE + 560], (231, 270), interpolation=cv2.INTER_AREA)
            c = np.hstack([p, m])
            cv2.putText(c, str(i), (4, 264), 0, .5, (200, 230, 200), 1, cv2.LINE_AA)
            c[:, -1] = c[-1] = 70
            L.append(c)
        while len(L) % int(col):
            L.append(L[0] * 0)
        cv2.imwrite(os.path.join(saida, g + ".png"), np.vstack([np.hstack(L[k:k + int(col)]) for k in range(0, len(L), int(col))]))
        print(g, len(fs), flush=True)


if __name__ == "__main__":
    pasta, saida, *quais = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    if quais[:1] == ["--prova"]:
        prova(pasta, saida, *quais[1:])
    elif quais[:1] == ["--beiras"]:
        beiras(pasta, *quais[1:])
    elif quais[:1] == ["--tres"]:
        tres(saida)
    else:
        for g in quais or GESTOS:
            video(pasta, saida, g)
