"""Gera o atlas dos numeros de campo: valores grandes, naipes e as duas marcas do Spotlight.

Uso: python build_field.py <pasta mesa>

5 colunas x 5 linhas: A a K nas casas 0 a 12, naipes H D C S de 13 a 16, x3 na 17, =1 na 18 e a estrela do
verso na 19 e o chapeu do Coringa na 20. Da 21 em diante sao vazias.
"""
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = sys.argv[1]
W, H, S = 192, 288, 4
COLS, ROWS = 5, 5
RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
FONT = ImageFont.truetype(f"{ROOT}/assets/fonts/barlow.ttf", 184 * S)


def glyph(text):
    """O texto na proporcao da fonte, com o meio dos algarismos no meio da casa."""
    big = Image.new("L", (W * S, H * S), 0)
    _, top, _, foot = FONT.getbbox("8")
    left, _, right, _ = FONT.getbbox(text)
    ImageDraw.Draw(big).text(((W * S - left - right) / 2, (H * S - top - foot) / 2), text, font=FONT, fill=255)
    return big.resize((W, H), Image.LANCZOS)


def star():
    big = Image.new("L", (W * S, H * S), 0)
    r, pts = 88 * S, [(0, -1.3), (0.28, -0.28), (1, 0), (0.28, 0.28), (0, 1.3), (-0.28, 0.28), (-1, 0), (-0.28, -0.28)]
    ImageDraw.Draw(big).polygon([(W * S / 2 + x * r, H * S / 2 + y * r) for x, y in pts], fill=255)
    return big.resize((W, H), Image.LANCZOS)


def suit(name):
    """O naipe pequeno sai do canto das cartas que ja existem."""
    cards = Image.open(f"{ROOT}/assets/cards/cards.png").getchannel("R")
    i = "HDCS".index(name) * 13 + 1
    x, y, k = i % 9 * 336, i // 9 * 480, 336 / 224
    ink = cards.crop((int(x + 36 * k), int(y + 114 * k), int(x + 80 * k), int(y + 162 * k)))
    ink = ink.crop(ink.point(lambda v: 255 if v > 90 else 0).getbbox())
    size = (W - 14, round(ink.height * (W - 14) / ink.width))
    cell = Image.new("L", (W, H), 0)
    cell.paste(ink.resize(size, Image.LANCZOS), (7, (H - size[1]) // 2))
    return cell


def hat():
    """O chapeu do Coringa: tres pontas caidas com guizos soltos, cheio para se ler pequeno."""
    big = Image.new("L", (W * S, H * S), 0)
    d = ImageDraw.Draw(big)

    def dot(x, y, r, tone=255):
        d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=tone)

    for start, bend, tip in (((78, 168), (40, 60), (20, 150)), ((114, 168), (152, 60), (172, 150)), ((96, 170), (84, 70), (112, 66))):
        for i in range(161):
            t = i / 160
            x, y = ((1 - t) ** 2 * p + 2 * t * (1 - t) * q + t * t * r for p, q, r in zip(start, bend, tip))
            dot(x, y, 24 - 18 * t)
        down = -16 if tip[0] == 112 else 17
        dot(tip[0], tip[1] + down, 13, 0)
        dot(tip[0], tip[1] + down, 10)
    d.rectangle([50 * S, 186 * S, 142 * S, 193 * S], fill=0)
    d.rounded_rectangle([44 * S, 194 * S, 148 * S, 216 * S], 8 * S, fill=255)
    return big.resize((W, H), Image.LANCZOS)


atlas = Image.new("L", (W * COLS, H * ROWS), 0)
for i, cell in enumerate([glyph(r) for r in RANKS] + [suit(s) for s in "HDCS"] + [glyph("\u00d73"), glyph("=1"), star(), hat()]):
    atlas.paste(cell, (i % COLS * W, i // COLS * H))
atlas.save(f"{ROOT}/assets/cards/field.png")
print("campo", atlas.size)
