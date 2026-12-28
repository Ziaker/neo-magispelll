"""Desenha as opcoes da aba Descarte da Roda, no mesmo traco das do Golpe e das da Magia: assets/cards/descartes.png.

Uso: python prototypes/visual_base/tools/descarte/folha.py [saida] (na raiz do projeto). A ordem e a de Gear.CATS."""
import math
import sys

from PIL import Image

sys.path.insert(0, "prototypes/visual_base/tools/golpes_blender")
from folha import Carta, S, W, H, oval, rng  # noqa: E402


def cheia(c, pts, cor=0):
    c.d.polygon([(x * S, y * S) for x, y in pts], fill=cor)


def bolinha(c):
    """Uma bola de papel amassado que quica."""
    x0, y0, R = 118, 118, 58
    borda = [(x0 + math.cos(a) * r, y0 + math.sin(a) * r) for a, r in ((2 * math.pi * i / 11, R * rng.uniform(0.88, 1.10)) for i in range(11))]
    dentro = [(x0 - 20, y0 - 16), (x0 + 22, y0 - 20), (x0 + 6, y0 + 8), (x0 - 24, y0 + 22), (x0 + 28, y0 + 24)]
    cheia(c, borda)
    c.risco(borda + [borda[0]], 5.4)
    for i, p in enumerate(borda):
        q = min(dentro, key=lambda d: (d[0] - p[0]) ** 2 + (d[1] - p[1]) ** 2)
        c.risco([p, q], 3.0, 0.5)
    for a, b in ((0, 1), (0, 2), (1, 2), (2, 3), (2, 4), (0, 3), (1, 4)):
        c.risco([dentro[a], dentro[b]], 3.0, 0.5)
    for x, y, r in ((40, 226, 26), (76, 214, 20)):  # os pulos
        c.risco(oval(x, y, r, r * 1.0, 0, 185, 355), 3.4, 0.4)
    c.risco([(24, 238), (200, 238)], 4.0, 0.8)
    for x, y, X, Y in ((112, 206, 112, 190), (92, 212, 84, 198), (132, 212, 140, 198)):
        c.risco([(x, y), (X, Y)], 3.4, 0.3)


def aviaozinho(c):
    """O aviao de papel e o tracejado com uma volta."""
    bico, asa1, asa2, meio, quilha = (196, 58), (72, 92), (150, 158), (112, 116), (118, 146)
    cheia(c, [bico, asa1, meio])
    cheia(c, [bico, meio, quilha])
    cheia(c, [bico, quilha, asa2])
    c.risco([bico, asa1, meio, bico], 5.0)
    c.risco([bico, quilha, meio], 4.4)
    c.risco([bico, asa2, (128, 128)], 5.0)
    cam = [(96 - 10 * u + 6 * math.sin(u * 5), 142 + 14 * u) for u in (0, .3, .6)]
    laco = [(78 + 24 * math.cos(a), 188 + 22 * math.sin(a)) for a in [math.radians(g) for g in range(-60, 270, 12)]]
    fim = [(66 - 9 * k, 214 + 5 * k + 0.6 * k * k) for k in range(0, 5)]
    linha = cam + laco + fim
    passo, acc, liga, pedaco = 11.0, 0.0, True, [linha[0]]
    for a, b in zip(linha, linha[1:]):
        acc += math.dist(a, b)
        if liga:
            pedaco.append(b)
        if acc > passo:
            if liga and len(pedaco) > 1:
                c.risco(pedaco, 4.0, 0.3)
            liga, acc, pedaco = not liga, 0.0, [b]


def apagador(c):
    """O apagador de lousa passando pela carta, e o po."""
    q = [(40, 60), (128, 60), (128, 190), (40, 190), (40, 60)]
    c.risco(q, 4.8)
    c.d.polygon([(x * S, y * S) for x, y in ((92, 40), (150, 40), (150, 210), (92, 210))], fill=0)
    f, t = [(104, 62), (152, 48), (182, 178), (134, 192)], [(152, 48), (178, 58), (208, 186), (182, 178)]
    cheia(c, f, 0)
    cheia(c, t, 0)
    for i in range(14):  # o feltro
        u = (i + .5) / 14
        a = (152 + (182 - 152) * u, 48 + (178 - 48) * u)
        b = (178 + (208 - 178) * u, 58 + (186 - 58) * u)
        c.risco([a, b], 3.2, 0.4)
    for u in (.28, .52, .76):  # os veios
        a, b = (104 + 48 * u, 62 - 14 * u), (134 + 48 * u, 192 - 14 * u)
        c.risco([a, b], 2.6, 0.7)
    c.risco(f + [f[0]], 5.0)
    c.risco(t + [t[0]], 5.0)
    for y in (84, 112, 140, 168):  # a mancha
        c.lamina((52, y + 4), (100, y - 2), 6, 0.04)
    for _ in range(26):
        x, y = rng.uniform(56, 190), rng.uniform(206, 248)
        r = rng.uniform(1.0, 3.0)
        c.d.ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), fill=255)


def arremesso(c):
    """A carta no ar, inclinada, em cima do monte."""
    for k in range(3):  # o monte, visto de cima e de lado
        y = 232 - 9 * k
        q = [(38, y), (78, y - 34), (186, y - 34), (150, y), (38, y)]
        cheia(c, q)
        c.risco(q, 4.4, 0.6 if k < 2 else 0.1)
    q = [(92, 42), (166, 58), (140, 164), (66, 148)]  # a carta
    cheia(c, q)
    c.risco(q + [q[0]], 5.4)
    m = [(116, 80), (134, 100), (116, 126), (98, 106)]  # o losango dela
    c.risco(m + [m[0]], 3.6, 0.3)
    for a, b in (((40, 60), (72, 72)), ((28, 92), (62, 102)), ((24, 126), (52, 134))):  # de onde ela vem
        c.risco([a, b], 3.8, 0.3)


NOMES = ["Bolinha", "Aviãozinho", "Apagador", "Arremesso"]
folha = Image.new("RGB", (W * len(NOMES), H))
for i, (nome, desenho) in enumerate(zip(NOMES, (bolinha, aviaozinho, apagador, arremesso))):
    carta = Carta(nome)
    desenho(carta)
    um = carta.img.resize((W, H), Image.LANCZOS)
    folha.paste(Image.merge("RGB", (um, um, um)), (i * W, 0))
folha.save(sys.argv[1] if len(sys.argv) > 1 else "assets/cards/descartes.png")
print(folha.size)
