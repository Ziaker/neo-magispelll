"""Gera o atlas das cartas em rabisco (52 faces, 2 versos e o Coringa) e a mascara de rasura.

Uso: python build_cards.py <pasta visual_base>

Canais do atlas: R = traco, G = ordem em que o traco e desenhado (0 a 1). A cor do lado
entra no shader. Sao 9 colunas x 7 linhas: naipe * 13 + valor, os versos nas casas 52 e 53 e o Coringa na 54.
"""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = sys.argv[1]
W, H = 336, 480
K = W / 224  # as medidas abaixo foram desenhadas para uma carta de 224 x 320
S = 3 * K    # superamostragem
COLS, ROWS = 9, 7
RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
SUITS = "HDCS"
FONT = f"{ROOT}/assets/fonts/barlow.ttf"
CW, CH = 224, 320
SIZE = (int(CW * S), int(CH * S))


class Ink:
    """Duas camadas iguais: o traco e o momento em que ele aparece."""

    def __init__(self):
        self.mark = Image.new("L", SIZE, 0)
        self.order = Image.new("L", SIZE, 0)

    def line(self, pts, width, t0, t1):
        """Traco continuo cuja ordem cresce do comeco ao fim."""
        m, o = ImageDraw.Draw(self.mark), ImageDraw.Draw(self.order)
        w = max(1, int(width * S))
        m.line(pts, fill=255, width=w, joint="curve")
        n = max(1, len(pts) - 1)
        for i in range(n):
            o.line(pts[i:i + 2], fill=tone(t0 + (t1 - t0) * i / n), width=w + int(3 * S), joint="curve")

    def stamp(self, mask, t):
        self.mark.paste(255, (0, 0), mask)
        self.order.paste(tone(t), (0, 0), mask.filter(ImageFilter.MaxFilter(5)))

    def cell(self):
        # A ordem transborda o traco para a borda dele nao aparecer antes do miolo.
        order = ImageChops.lighter(self.order, self.order.filter(ImageFilter.MaxFilter(7)))
        size = (W, H)
        return Image.merge("RGB", (self.mark.resize(size, Image.LANCZOS), order.resize(size, Image.BILINEAR), Image.new("L", size, 0)))


def tone(t):
    return max(1, min(255, int(t * 254) + 1))


def suit_points(suit, cx, cy, r, n=48):
    """Contornos (lista de poligonos) de cada naipe."""
    if suit == "D":
        return [[(cx, cy - r), (cx + r * 0.74, cy), (cx, cy + r), (cx - r * 0.74, cy)]]
    heart = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        heart.append((cx + x / 17 * r, cy + (y + 2) / 17 * r))
    if suit == "H":
        return [heart]
    stem = [(cx - r * 0.09, cy + r * 0.1), (cx + r * 0.09, cy + r * 0.1), (cx + r * 0.32, cy + r), (cx - r * 0.32, cy + r)]
    if suit == "S":
        return [[(x, 2 * cy - y - r * 0.12) for x, y in heart], stem]

    def circ(ox, oy, q):
        return [(ox + math.cos(2 * math.pi * i / n) * q, oy + math.sin(2 * math.pi * i / n) * q) for i in range(n)]
    return [circ(cx, cy - r * 0.45, r * 0.44), circ(cx - r * 0.47, cy + r * 0.22, r * 0.44), circ(cx + r * 0.47, cy + r * 0.22, r * 0.44),
            circ(cx, cy, r * 0.3), stem]


def suit_mask(suit, cx, cy, r):
    mask = Image.new("L", SIZE, 0)
    d = ImageDraw.Draw(mask)
    for poly in suit_points(suit, cx, cy, r):
        d.polygon(poly, fill=255)
    return mask


def star(cx, cy, r, inner=0.28, n=4, rot=0.0):
    return [(cx + math.sin(rot + math.pi * i / n) * (r if i % 2 == 0 else r * inner),
             cy - math.cos(rot + math.pi * i / n) * (r if i % 2 == 0 else r * inner)) for i in range(2 * n)]


def rough(ink, pts, rng, width, jitter, passes, t0, t1):
    """Traco tremido que passa varias vezes pelo mesmo caminho."""
    for p in range(passes):
        out = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            steps = max(2, int(math.hypot(x1 - x0, y1 - y0) / (14 * S)))
            for i in range(steps):
                t = i / steps
                out.append((x0 + (x1 - x0) * t + rng.uniform(-jitter, jitter) * S, y0 + (y1 - y0) * t + rng.uniform(-jitter, jitter) * S))
        out.append((pts[-1][0] + rng.uniform(-jitter, jitter) * S, pts[-1][1] + rng.uniform(-jitter, jitter) * S))
        span = (t1 - t0) / passes
        ink.line(out, width, t0 + span * p, t0 + span * (p + 1))


def hatch(ink, mask, rng, gap, angle, width, t0, t1):
    """Preenche a mascara com riscos paralelos, em ziguezague de quem rabisca."""
    layer = Ink()
    diag = int(math.hypot(*SIZE))
    ca, sa = math.cos(angle), math.sin(angle)
    cx, cy = SIZE[0] / 2, SIZE[1] / 2
    rows = []
    o = -diag / 2
    while o < diag / 2:
        rows.append(o)
        o += gap * S * rng.uniform(0.7, 1.3)
    for i, o in enumerate(rows):
        a = (cx + ca * -diag / 2 - sa * o, cy + sa * -diag / 2 + ca * o)
        b = (cx + ca * diag / 2 - sa * (o + rng.uniform(-3, 3) * S), cy + sa * diag / 2 + ca * (o + rng.uniform(-3, 3) * S))
        t = t0 + (t1 - t0) * i / len(rows)
        ink_line = [a, b] if i % 2 == 0 else [b, a]
        layer.line(ink_line, width, t, t + (t1 - t0) / len(rows))
    black = Image.new("L", SIZE, 0)
    ink.mark.paste(255, (0, 0), Image.composite(layer.mark, black, mask))
    ink.order = ImageChops.lighter(ink.order, Image.composite(layer.order, black, mask))


def frame(ink, rng, width, t1):
    m = 11
    box = [(m * S, m * S), ((CW - m) * S, m * S), ((CW - m) * S, (CH - m) * S), (m * S, (CH - m) * S), (m * S, m * S)]
    rough(ink, box, rng, width, 2.6, 3, 0.0, t1)


def face(rank, suit):
    rng = random.Random(hash((RANKS.index(rank), SUITS.index(suit))) & 0xFFFF)
    ink = Ink()
    frame(ink, rng, 3.2, 0.34)
    ten = rank == "10"
    f = ImageFont.truetype(FONT, int((92 if ten else 104) * S))
    layer = Image.new("L", SIZE, 0)
    q = ImageDraw.Draw(layer)
    for _ in range(3):
        q.text(((68 if ten else 62) * S + rng.uniform(-1.0, 1.0) * S, 62 * S + rng.uniform(-1.0, 1.0) * S), rank, font=f, fill=255, anchor="mm")
    ink.stamp(layer, 0.42)
    ink.stamp(suit_mask(suit, 58 * S, 138 * S, 18 * S), 0.48)
    # Naipe grande: preenchido por rabisco (vermelhos com uma hachura, pretos com duas).
    mask = suit_mask(suit, 134 * S, 218 * S, 64 * S)
    ring = Image.composite(Image.new("L", SIZE, 0), mask.filter(ImageFilter.MaxFilter(13)), mask.filter(ImageFilter.MinFilter(13)))
    ink.stamp(ring, 0.56)
    hatch(ink, mask, rng, 9, 0.8, 3.0, 0.60, 0.84)
    if suit in "CS":
        hatch(ink, mask, rng, 9, -0.7, 3.0, 0.80, 0.98)
    if rank in "JQK":
        full = Image.new("L", SIZE, 0)
        ImageDraw.Draw(full).rectangle((14 * S, 14 * S, (CW - 14) * S, (CH - 14) * S), fill=70)
        clear = Image.composite(Image.new("L", SIZE, 0), full, ink.mark.filter(ImageFilter.MaxFilter(21)))
        hatch(ink, clear, rng, 13, 0.8, 1.6, 0.70, 1.0)
    return ink.cell()


RUNES = ["R", "O", "H", "M"]
RUNE_LINES = {
    "R": [[(-.5, 1), (-.5, -1), (.5, -.5), (-.5, 0), (.6, 1)]],
    "O": [[(-.6, 1), (.55, -.25), (0, -1), (-.55, -.25), (.6, 1)]],
    "H": [[(-.5, 1), (-.5, -1)], [(.5, 1), (.5, -1)], [(-.5, -.35), (.5, .35)]],
    "M": [[(-.6, 1), (-.6, -1), (.6, 0)], [(.6, 1), (.6, -1), (-.6, 0)]],
}


def back(who):
    """Verso do original: estrela no centro e uma runa em cada canto."""
    rng = random.Random(5 if who == "mago" else 6)
    ink = Ink()
    pos = [(46, 52), (CW - 46, 52), (46, CH - 52), (CW - 46, CH - 52)]
    full = Image.new("L", SIZE, 0)
    fd = ImageDraw.Draw(full)
    fd.rectangle((16 * S, 16 * S, (CW - 16) * S, (CH - 16) * S), fill=255)
    fd.polygon(star(CW * S / 2, CH * S / 2, 92 * S), fill=0)
    for x, y in pos:
        fd.ellipse(((x - 26) * S, (y - 28) * S, (x + 26) * S, (y + 28) * S), fill=0)
    frame(ink, rng, 3.4, 0.32)
    st = star(CW * S / 2, CH * S / 2, 74 * S)
    rough(ink, st + st[:1], rng, 3.4, 2.4, 3, 0.32, 0.56)
    for i, (k, (x, y)) in enumerate(zip(RUNES, pos)):
        for line in RUNE_LINES[k]:
            ink.line([(x * S + px * 17 * S, y * S + py * 17 * S) for px, py in line], 4, 0.56 + i * 0.03, 0.59 + i * 0.03)
    hatch(ink, full, rng, 10, 0.75, 2.4, 0.62, 0.86)
    hatch(ink, full, rng, 15, -0.8, 2.0, 0.82, 1.0)
    return ink.cell()


def horn(d, p0, p1, p2, r0, r1):
    """Ponta do chapeu: engrossa na base e afina ate o guizo, por uma curva."""
    for i in range(121):
        t = i / 120
        x, y = ((1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for a, b, c in zip(p0, p1, p2))
        r = (r0 + (r1 - r0) * t) * S
        d.ellipse((x * S - r, y * S - r, x * S + r, y * S + r), fill=255)


def joker():
    """Coringa: o chapeu de tres pontas caidas, com guizos, no lugar do numero e do naipe."""
    rng = random.Random(9)
    ink = Ink()
    frame(ink, rng, 3.2, 0.30)
    cx, base = CW / 2, 222
    for k, (start, bend, tip) in enumerate((((cx - 26, base - 16), (cx - 66, 96), (cx - 74, 190)), ((cx + 26, base - 16), (cx + 66, 96), (cx + 74, 190)),
                                            ((cx, base - 22), (cx - 14, 92), (cx + 14, 62)))):
        part = Image.new("L", SIZE, 0)
        horn(ImageDraw.Draw(part), start, bend, tip, 30, 7)
        ring = Image.composite(Image.new("L", SIZE, 0), part.filter(ImageFilter.MaxFilter(11)), part.filter(ImageFilter.MinFilter(13)))
        ink.mark.paste(0, (0, 0), part)
        ink.stamp(ring, 0.34 + 0.08 * k)
        hatch(ink, part, rng, 9, 0.8 if k == 0 else -0.8 if k == 1 else 1.5, 3.0, 0.55 + 0.08 * k, 0.70 + 0.08 * k)
        x, y = tip
        y += 14 if k < 2 else -14
        bell = Image.new("L", SIZE, 0)
        ImageDraw.Draw(bell).ellipse(((x - 13) * S, (y - 13) * S, (x + 13) * S, (y + 13) * S), fill=255)
        ink.mark.paste(0, (0, 0), bell)
        rough(ink, [((x + math.cos(a * math.pi / 8) * 12) * S, (y + math.sin(a * math.pi / 8) * 12) * S) for a in range(17)], rng, 4.0, 1.0, 2, 0.84, 0.90)
    band = Image.new("L", SIZE, 0)
    ImageDraw.Draw(band).rectangle(((cx - 60) * S, (base - 2) * S, (cx + 60) * S, (base + 22) * S), fill=255)
    ink.mark.paste(0, (0, 0), band)
    box = [((cx + x) * S, (base + y) * S) for x, y in ((-60, -2), (60, -2), (60, 22), (-60, 22), (-60, -2))]
    rough(ink, box, rng, 4.0, 1.6, 3, 0.88, 1.0)
    return ink.cell()


atlas = Image.new("RGB", (W * COLS, H * ROWS))
cells = [face(r, s) for s in SUITS for r in RANKS] + [back("mago"), back("besta"), joker()]
for i, img in enumerate(cells):
    atlas.paste(img, (i % COLS * W, i // COLS * H))
atlas.save(f"{ROOT}/assets/cards/cards.png")
print("atlas", atlas.size)

# Rasura: rabisco nervoso; o tom de cinza guarda a ordem do traco para a animacao.
rng = random.Random(2)
w, h = 717, 1024
img = Image.new("LA", (w, h), (0, 0))
d = ImageDraw.Draw(img)


def scrawl(points, t0, t1, width):
    for i, (a, b) in enumerate(zip(points, points[1:])):
        d.line([a, b], fill=(int((t0 + (t1 - t0) * i / len(points)) * 254) + 1, 255), width=width, joint="curve")


turns = 9
line = []
for i in range(turns * 10):
    t = i / (turns * 10 - 1)
    side = math.sin(t * math.pi * turns) * (0.80 + 0.20 * math.sin(i * 1.7))
    line.append((w * (0.5 + side * 0.41) + rng.uniform(-10, 10), h * (0.20 + 0.60 * t - side * 0.17) + rng.uniform(-10, 10)))
scrawl(line, 0.0, 0.62, 15)
for (x0, y0, x1, y1), t0 in (((0.10, 0.07, 0.90, 0.93), 0.64), ((0.91, 0.08, 0.09, 0.92), 0.82)):
    for shift in (0, 1):
        line = [(w * (x0 + (x1 - x0) * k / 14) + rng.uniform(-9, 9) + shift * 13, h * (y0 + (y1 - y0) * k / 14) + rng.uniform(-9, 9)) for k in range(15)]
        scrawl(line, t0, t0 + 0.17, 24)
img.resize((w // 2, h // 2), Image.LANCZOS).convert("RGBA").save(f"{ROOT}/assets/cards/scratch.png")
