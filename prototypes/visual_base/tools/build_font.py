"""Gera a fonte do rabisco: Gochi Hand com um "5" de canto vivo, que nao se confunde com "S".

Uso: python build_font.py <GochiHand.ttf> <pasta visual_base>

A licenca OFL pede outro nome para versoes modificadas, por isso a fonte se chama Giz.
"""
import math
import sys

from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

font = TTFont(sys.argv[1])
glyphs = font["glyf"]
name = font.getBestCmap()[ord("5")]
old = glyphs[name]
x0, y0, x1, y1 = old.xMin, old.yMin, old.xMax, old.yMax
w, h = x1 - x0, y1 - y0
half = h * 0.082  # meia espessura do traco, igual a dos outros numeros


def curve(points, steps=14):
    """Catmull-Rom pelos pontos (0 a 1 dentro da caixa do numero)."""
    pts = [(x0 + half + u * (w - 2 * half), y0 + half + v * (h - 2 * half)) for u, v in points]
    pts = [pts[0]] + pts + [pts[-1]]
    out = []
    for a, b, c, d in zip(pts, pts[1:], pts[2:], pts[3:]):
        for i in range(steps):
            t = i / steps
            out.append(tuple(0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    out.append(pts[-1])
    return out


def outline(line):
    """Contorno de um traco grosso com pontas redondas."""
    def normal(i):
        ax, ay = line[max(i - 1, 0)]
        bx, by = line[min(i + 1, len(line) - 1)]
        n = math.hypot(bx - ax, by - ay) or 1.0
        return -(by - ay) / n, (bx - ax) / n
    left, right = [], []
    for i, (x, y) in enumerate(line):
        nx, ny = normal(i)
        left.append((x + nx * half, y + ny * half))
        right.append((x - nx * half, y - ny * half))

    def cap(i, start):
        nx, ny = normal(i)
        a = math.atan2(ny, nx) + (0 if start else math.pi)
        return [(line[i][0] + math.cos(a + math.pi * k / 8) * half, line[i][1] + math.sin(a + math.pi * k / 8) * half) for k in range(1, 8)]
    return left[::-1] + cap(0, True) + right + cap(len(line) - 1, False)


pen = TTGlyphPen(None)
strokes = [
    [(0.10, 0.97), (0.55, 0.98), (0.98, 1.00)],                                                       # barra de cima
    [(0.10, 0.97), (0.07, 0.75), (0.04, 0.53)],                                                       # haste reta
    [(0.04, 0.53), (0.42, 0.63), (0.84, 0.50), (0.96, 0.27), (0.70, 0.04), (0.32, 0.00), (0.00, 0.13)],  # barriga
]
for s in strokes:
    pts = outline(curve(s))
    pen.moveTo(pts[0])
    for p in pts[1:]:
        pen.lineTo(p)
    pen.closePath()
glyphs[name] = pen.glyph()
glyphs[name].recalcBounds(glyphs)
for rec in font["name"].names:
    if rec.nameID in (1, 3, 4, 6, 16):
        rec.string = "Giz" if rec.nameID != 6 else "Giz-Regular"
font.save(f"{sys.argv[2]}/assets/fonts/Giz.ttf")
print("Giz.ttf", name, (x0, y0, x1, y1))
