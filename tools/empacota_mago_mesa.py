"""Junta os quadros do Mago na mesa (debug/out/mago_mesa, feitos por prototypes/visual_base/tools/mago_volume/quadros_mesa.py)
em debug/out/mago_mesa/pacote: um webp sem perda por quadro (tinta azul em R, corpo em G, tinta creme em B) e o indice.
    python tools/empacota_mago_mesa.py
    godot --headless --path . --script res://tools/empacota_mago_mesa.gd"""
import json
import os
from multiprocessing import Pool

import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DE = os.path.join(RAIZ, "debug/out/mago_mesa")
PARA = os.path.join(DE, "pacote")
# nome no jogo -> pastas do Blender; a primeira fica por cima
CLIPES = {"idle": ["parado"], "look": ["pensando"], "throw_low": ["lancar1"], "throw_spin": ["lancar2"], "throw_high": ["lancar3"],
          "attack": ["golpe_estrela"], "damage": ["dano"], "hurt": ["poca"], "magic_j": ["j"], "magic_q": ["q"], "magic_k": ["canhao"],
          "monster": ["monstro_a", "monstro_b"], "numeral": ["olho"]}
GRANDE = ("hurt",)                # cresce na tela do fim; os outros vao a dois tercos, ainda maiores que na mesa
LADO, UNID, DIST, ALTO = 1080, 141.0, 9.0, 130 / 188


def le(pasta, q):
    p = np.asarray(Image.open(os.path.join(DE, pasta, "%04d.png" % q)).convert("RGBA"), np.float32)
    r, b, corpo = p[..., 0] - 8, p[..., 2] - 11, p[..., 3] / 255
    azul = np.clip((r * 203 - b * 231) / -36267, 0, 1) * corpo         # as duas tintas, sobre o vazio
    creme = np.clip((99 * b - 244 * r) / -36267, 0, 1) * corpo
    return np.stack([azul, corpo, creme], 2)


def quadro(a):
    clipe, q = a
    im = None
    for pasta in reversed(CLIPES[clipe]):
        de = le(pasta, q)
        im = de if im is None else de + im * (1 - de[..., 1:2])
    if clipe not in GRANDE:
        im = np.stack([np.asarray(Image.fromarray(im[..., k]).resize((LADO * 2 // 3,) * 2, Image.LANCZOS)) for k in range(3)], 2)
    im = np.floor(np.clip(im, 0, 1) * 15 + .5).astype(np.uint8) * 17
    ys, xs = np.nonzero(im[..., 1])
    np.save(os.path.join(PARA, "%s_%04d.npy" % (clipe, q)), im)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def grava(a):
    clipe, q, (x0, y0, x1, y1) = a
    de = os.path.join(PARA, "%s_%04d.npy" % (clipe, q))
    Image.fromarray(np.load(de)[y0:y1, x0:x1]).save(de[:-4] + ".webp", lossless=True, quality=60, method=3)
    os.remove(de)
    return os.path.getsize(de[:-4] + ".webp")


def carta(ms):
    """Por quadro: lugar na tela em pixels a partir do meio do quadro (y para baixo), tamanho e giro."""
    out = []
    for m in np.array(ms):
        x, y, z = m[:3, 3]
        e = DIST / (DIST + y)
        up = m[:3, 1]
        out.append([round(float(v), 4) for v in (x * e * UNID, (ALTO - z) * e * UNID, np.linalg.norm(up) * e, np.arctan2(up[2], up[0]) - np.pi / 2 if np.linalg.norm(up) > .01 else 0)])
    return out


def pecas():
    """Copa, aba e estrela paradas, para o Estilhaco: pixels a partir do meio do quadro, y para baixo."""
    f = np.load(os.path.join(RAIZ, "prototypes/visual_base/tools/mago_volume/forma.npz"))
    copa, aba, est = f["copa_fundo"].reshape(49, 7, 2), f["aba_fundo"].reshape(49, 3, 2), f["estrela_linha"]
    junta = lambda a, b: np.vstack([a, b[::-1]])
    px = lambda p: [[round(float(x) * UNID, 1), round((ALTO - float(z)) * UNID, 1)] for x, z in p]
    return [px(junta(copa[::3, 0], copa[::3, -1])), px(junta(aba[::4, 0], aba[::4, 2])), px(est[::max(1, len(est) // 24)])]


if __name__ == "__main__":
    os.makedirs(PARA, exist_ok=True)
    tr, indice = json.load(open(os.path.join(DE, "carta.json"))), {"clipes": {}, "pecas": pecas()}
    with Pool(3) as p:
        for c, pastas in CLIPES.items():
            n = len(tr[pastas[0]])
            cx = np.array(p.map(quadro, [(c, q) for q in range(1, n + 1)], 8))
            r = [int(v) for v in (*cx[:, :2].min(0), *cx[:, 2:].max(0))]
            peso = sum(p.map(grava, [(c, q, r) for q in range(1, n + 1)], 8))
            k = 1 if c in GRANDE else 2 / 3
            indice["clipes"][c] = {"n": n, "de": [r[0] / k - LADO / 2, r[1] / k - LADO / 2], "escala": k}
            if c.startswith("throw"):
                indice["clipes"][c]["carta"] = carta(tr[pastas[0]])
            print(c, n, "quadros", r, "%.1f MB" % (peso / 1e6), "ENCOSTA NA BORDA" if min(r[:2]) <= 0 or max(r[2:]) >= LADO * k else "", flush=True)
    json.dump(indice, open(os.path.join(PARA, "indice.json"), "w"))
