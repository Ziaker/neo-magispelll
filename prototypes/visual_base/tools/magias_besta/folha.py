"""Desenha as opcoes da aba Magia da Roda, no mesmo traco das do Golpe: assets/cards/magias.png.

Uso: python prototypes/visual_base/tools/magias_besta/folha.py (na raiz do projeto). A ordem e a de Swap.OWN, e no fim a de Gear.RAGES."""
import math
import sys

from PIL import Image

sys.path.insert(0, "prototypes/visual_base/tools/golpes_blender")
from folha import Carta, S, W, H, oval, rng  # noqa: E402


def gira(pts, x, y, a, t=1.0):
    return [(x + (u * math.cos(a) - v * math.sin(a)) * t, y + (u * math.sin(a) + v * math.cos(a)) * t) for u, v in pts]


def cheia(c, pts, cor=0):
    c.d.polygon([(x * S, y * S) for x, y in pts], fill=cor)


def cartinha(c, x, y, a, t=1.0, w=4.6):
    q = gira([(-40, -58), (40, -58), (40, 58), (-40, 58), (-40, -58)], x, y, a, t)
    cheia(c, q)
    c.risco(q, w)


def unha(c, raiz, ponta, curva, larga):
    """Garra curva, cheia, com um fio de vazio em volta para se soltar do que esta atras."""
    (x0, y0), (x1, y1) = raiz, ponta
    L = math.hypot(x1 - x0, y1 - y0)
    nx, ny = (y0 - y1) / L, (x1 - x0) / L
    for sobra, cor in ((9, 0), (0, 255)):
        e, d = [], []
        for i in range(21):
            u = i / 20
            k = 4 * curva * u * (1 - u)
            m = larga / 2 * (1 - u) ** 0.75 + sobra / 2
            x, y = x0 + (x1 - x0) * u + nx * k, y0 + (y1 - y0) * u + ny * k
            e.append((x + nx * m, y + ny * m))
            d.append((x - nx * m, y - ny * m))
        cheia(c, e + d[::-1], cor)


def lente(a, b, w):
    (x0, y0), (x1, y1) = a, b
    L = math.hypot(x1 - x0, y1 - y0)
    nx, ny = (y0 - y1) / L, (x1 - x0) / L
    lado = lambda s: [(x0 + (x1 - x0) * i / 12 + nx * s * w / 2 * math.sin(math.pi * i / 12) ** 0.8, y0 + (y1 - y0) * i / 12 + ny * s * w / 2 * math.sin(math.pi * i / 12) ** 0.8) for i in range(13)]
    return lado(1) + lado(-1)[::-1]


def pele(c):
    """A carta aberta por um corte, e as garras saindo dele."""
    q = gira([(-60, -88), (60, -88), (60, 88), (-60, 88), (-60, -88)], 104, 142, -0.07)
    c.risco(q, 5.0)
    a, b = (62, 212), (134, 70)
    f = lente(a, b, 50)
    cheia(c, f)
    c.risco(f + [f[0]], 5.0, 0.5)
    for u, alto in ((0.24, 74), (0.48, 90), (0.72, 74)):
        x, y = a[0] + (b[0] - a[0]) * u - 4, a[1] + (b[1] - a[1]) * u - 4
        unha(c, (x, y), (x + alto, y + alto * 0.42), -15, 22)
    for dy in (-30, 8):  # dois talhos ja riscados do outro lado
        c.lamina((56, 130 + dy), (78, 92 + dy), 8, 0.05)


def emboscada(c):
    """O buraco na mesa, e as garras que saem dele se fechando sobre a carta."""
    borda = []
    for i, (x, y) in enumerate(oval(112, 210, 84, 26)[:-1]):
        k = 1.0 if i % 2 else 0.84
        borda.append((112 + (x - 112) * k, 210 + (y - 210) * k))
    for x0, y0, x1, y1 in ((198, 198, 206, 186), (26, 198, 18, 186), (62, 234, 52, 248), (162, 234, 172, 248)):
        c.risco([(x0, y0), (x1, y1)], 3.0, 0.4)
    c.risco(borda + [borda[0]], 4.4, 0.5)
    q = gira([(-37, -54), (37, -54), (37, 54), (-37, 54), (-37, -54)], 112, 118, 0.12)
    cheia(c, q)
    c.risco(q, 4.6)
    for x, px, py, curva, larga in ((52, 96, 74, -34, 26), (172, 128, 74, 34, 26), (90, 100, 138, -14, 22), (134, 124, 138, 14, 22)):
        unha(c, (x, 214), (px, py), curva, larga)


def briga(c):
    """A nuvem de garradas, com as duas cartas dentro."""
    cartinha(c, 72, 92, -0.42, 0.74)
    cartinha(c, 152, 190, -0.42, 0.74)
    pontas = []
    for i in range(20):
        a = 2 * math.pi * i / 20
        r = (70 if i % 2 else 50) * rng.uniform(0.92, 1.10)
        pontas.append((112 + math.cos(a) * r, 140 + math.sin(a) * r * 0.92))
    cheia(c, pontas)
    c.risco(pontas + [pontas[0]], 4.6, 0.4)
    for x, y, rx, ry, a, de, ate in ((104, 136, 30, 22, 0.5, 10, 250), (122, 146, 30, 20, -0.6, 190, 440), (112, 140, 17, 24, 0.2, 60, 330), (118, 132, 12, 8, 0.0, 120, 420)):  # o novelo
        c.risco(oval(x, y, rx, ry, a, de, ate), 3.2, 0.7)
    for x, y in ((-14, -10), (0, 0), (14, 10)):  # as garradas que saem dela
        c.lamina((182 + x, 58 + y), (138 + x, 104 + y), 10, 0.06)
        c.lamina((86 + x, 176 + y), (42 + x, 222 + y), 10, 0.06)


def marionete(c):
    """A cruzeta no alto e uma carta pendurada pelos fios."""
    barra = gira([(-82, -8), (82, -8), (82, 8), (-82, 8), (-82, -8)], 112, 42, -0.13)
    cx, cy, a = 118, 186, 0.10
    canto = [gira([(s * 45, -62)], cx, cy, a)[0] for s in (-1, 1)]
    for (x, y), s in zip(canto, (-1, 1)):
        px, py = gira([(s * 74, 0)], 112, 42, -0.13)[0]
        c.risco([(px, py), (x, y)], 3.4, 0.4)
    c.risco([(112, 18), (112, 34)], 4.0, 0.3)
    cheia(c, barra, 255)
    q = gira([(-45, -62), (45, -62), (45, 62), (-45, 62), (-45, -62)], cx, cy, a)
    cheia(c, q)
    c.risco(q, 5.0)
    e = gira([(0, -30), (8, -8), (24, 0), (8, 8), (0, 30), (-8, 8), (-24, 0), (-8, -8)], cx, cy, a)
    cheia(c, e, 255)
    for x, y, r, de, ate in ((50, 178, 26, 130, 230), (184, 196, 26, -50, 50)):  # o balanco
        c.risco(oval(x, y, r * 0.55, r * 1.3, 0.1, de, ate), 3.4, 0.5)


def espelho(c):
    """O espelho oval, de pe, com o reflexo de uma carta."""
    c.risco(oval(112, 126, 72, 94), 6.4, 0.5)
    c.risco(oval(112, 126, 58, 79), 3.2, 0.4)
    c.risco([(112, 222), (112, 246)], 7.0, 0.3)
    c.risco(oval(112, 256, 50, 14, 0, 180, 360), 6.0, 0.4)
    q = gira([(-26, -38), (26, -38), (26, 38), (-26, 38), (-26, -38)], 116, 134, 0.10)
    c.risco(q, 4.4)
    cheia(c, gira([(0, -22), (6, -6), (17, 0), (6, 6), (0, 22), (-6, 6), (-17, 0), (-6, -6)], 116, 134, 0.10), 255)
    for x, y, L in ((72, 108, 26), (72, 128, 14)):  # o brilho do vidro
        c.risco([(x, y), (x + L * 0.8, y - L)], 3.6, 0.3)


def cisao(c):
    """A carta rachada ao meio, com as fibras que ainda prendem uma metade na outra."""
    racha = [(0, -76), (9, -50), (-8, -26), (9, 0), (-8, 26), (9, 52), (0, 76)]
    metades = []
    for lado in (-1, 1):
        metades.append(gira([(lado * 58, -76)] + racha + [(lado * 58, 76), (lado * 58, -76)], 112 + lado * 20, 140, lado * 0.13))
    for k in range(1, 8):  # as fibras
        (x0, y0), (x1, y1) = metades[0][k], metades[1][k]
        c.risco([(x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2 + 4), (x1, y1)], 2.8, 0.4)
    for q in metades:
        c.risco(q, 5.2, 0.5)
    for lado in (-1, 1):  # um traco de cada lado: elas estao sendo puxadas
        for y in (112, 142, 172):
            c.lamina((112 + lado * 30, y), (112 + lado * 66, y + 7), 9, 0.05 * lado)


def rugido(c):
    """A carta que virou uma boca, com os dentes."""
    q = gira([(-66, -92), (66, -92), (66, 92), (-66, 92), (-66, -92)], 112, 142, 0.05)
    c.risco(q, 5.0)
    cima = [(112 + 58 * math.cos(math.radians(g)), 142 - 52 * math.sin(math.radians(g)) ** 0.8) for g in range(180, -1, -5)]
    baixo = [(x, 284 - y) for x, y in cima]
    for linha, s in ((cima, 1), (baixo, -1)):
        for i, alto in ((5, 20), (10, 40), (15, 24), (21, 24), (26, 40), (31, 20)):
            (x0, y0), (x1, y1) = linha[i - 2], linha[i + 2]
            cheia(c, [(x0, y0), linha[i], (x1, y1), ((x0 + x1) / 2, (y0 + y1) / 2 + s * alto)], 255)
        c.risco(linha, 6.0, 0.4)


NOMES = ["Marionete", "Espelho", "Pele", "Emboscada", "Briga", "Cisão", "Rugido"]
folha = Image.new("RGB", (W * len(NOMES), H))
for i, (nome, desenho) in enumerate(zip(NOMES, (marionete, espelho, pele, emboscada, briga, cisao, rugido))):
    carta = Carta(nome)
    desenho(carta)
    um = carta.img.resize((W, H), Image.LANCZOS)
    folha.paste(Image.merge("RGB", (um, um, um)), (i * W, 0))
folha.save("assets/cards/magias.png")
print(folha.size)
