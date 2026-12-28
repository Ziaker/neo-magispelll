"""Desenha as opcoes da aba Golpe da Roda, no mesmo traco da folha de cartas: assets/cards/golpes.png.

Uso: python folha.py (na raiz do projeto). A ordem e a de Strikes.TITLE."""
import math
import random

from PIL import Image, ImageDraw, ImageFont

W, H = 336, 480
S = 4.5  # as medidas foram pensadas para uma carta de 224 x 320
CW, CH = 224, 320
NOMES = ["Garra", "Auréola", "Coluna de luz", "Penas", "Círculo arcano", "Estrela", "Raio", "Chumbo", "Corrente", "Picote"]
rng = random.Random(12)


class Carta:
    def __init__(self, nome):
        self.img = Image.new("L", (int(CW * S), int(CH * S)), 0)
        self.d = ImageDraw.Draw(self.img)
        m = 11
        for _ in range(3):
            self.risco([(m, m), (CW - m, m), (CW - m, CH - m), (m, CH - m), (m, m)], 3.2, 2.6)
        f = ImageFont.truetype("assets/fonts/Giz.ttf", int(min(38.0, 172 / ImageFont.truetype("assets/fonts/Giz.ttf", 100).getlength(nome) * 100) * S))
        self.d.text((CW / 2 * S, 283 * S), nome, font=f, fill=255, anchor="mm")

    def risco(self, pts, w=4.4, treme=0.7, cor=255):
        """Traco de giz: tremido de leve, com as pontas redondas."""
        out = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) / 13))
            out += [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n)]
        out.append(pts[-1])
        out = [((x + rng.uniform(-treme, treme)) * S, (y + rng.uniform(-treme, treme)) * S) for x, y in out]
        self.d.line(out, fill=cor, width=int(w * S), joint="curve")
        for x, y in (out[0], out[-1]):
            r = w * S / 2
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=cor)

    def lamina(self, a, b, w, curva=0.0):
        """Corte que afina nas duas pontas."""
        nx, ny = a[1] - b[1], b[0] - a[0]
        L = math.hypot(nx, ny)
        e, d = [], []
        for i in range(25):
            t = i / 24
            k = 4 * curva * t * (1 - t)
            x, y = a[0] + (b[0] - a[0]) * t + nx * k, a[1] + (b[1] - a[1]) * t + ny * k
            m = w / 2 * math.sin(math.pi * t) ** 0.7
            e.append(((x + nx / L * m) * S, (y + ny / L * m) * S))
            d.append(((x - nx / L * m) * S, (y - ny / L * m) * S))
        self.d.polygon(e + d[::-1], fill=255)

    def forma(self, pts, w=4.4, passo=9.0, ang=0.8):
        """Contorno com hachura por dentro."""
        self.d.polygon([(x * S, y * S) for x, y in pts], fill=0)
        mask = Image.new("L", self.img.size, 0)
        ImageDraw.Draw(mask).polygon([(x * S, y * S) for x, y in pts], fill=255)
        capa = Image.new("L", self.img.size, 0)
        q = ImageDraw.Draw(capa)
        ca, sa = math.cos(ang), math.sin(ang)
        o = -260.0
        while o < 260:
            q.line([((CW / 2 + ca * k - sa * o) * S, (CH / 2 + sa * k + ca * o) * S) for k in (-300, 300)], fill=255, width=int(2.8 * S))
            o += passo * rng.uniform(0.85, 1.15)
        self.img.paste(255, (0, 0), Image.composite(capa, Image.new("L", self.img.size, 0), mask))
        self.risco(list(pts) + [pts[0]], w)


def oval(x, y, rx, ry, a=0.0, de=0.0, ate=360.0):
    n = max(6, int((ate - de) / 9))
    out = []
    for i in range(n + 1):
        t = math.radians(de + (ate - de) * i / n)
        px, py = rx * math.cos(t), ry * math.sin(t)
        out.append((x + px * math.cos(a) - py * math.sin(a), y + px * math.sin(a) + py * math.cos(a)))
    return out


def estrela(x, y, r, dentro=0.30, gira=0.0):
    return [(x + math.sin(gira + math.pi * i / 4) * (r if i % 2 == 0 else r * dentro), y - math.cos(gira + math.pi * i / 4) * (r if i % 2 == 0 else r * dentro)) for i in range(8)]


def garra(c):
    for i in range(4):
        k = i - 1.5
        alto = 1 - 0.13 * abs(k)
        x, y = 112 + k * 30, 140 + k * 10
        c.lamina((x + 26 * alto, y - 80 * alto), (x - 26 * alto, y + 80 * alto), 17, 0.07)


def aureola(c):
    """O anel que acerta a tela, com os tres tracos, e o rastro de onde veio."""
    for r, x, y in ((15, 46, 232), (30, 70, 206)):
        c.risco(oval(x, y, r, r * 0.86, -0.25), 2.8, 0.3)
    c.d.ellipse((66 * S, 100 * S, 182 * S, 200 * S), fill=0)
    c.risco(oval(124, 150, 58, 50, -0.25), 6.5)
    for a in (-0.62, 0.0, 0.62):
        a += 0.18
        c.risco([(124 + math.sin(a) * 68, 150 - math.cos(a) * 62), (124 + math.sin(a) * 94, 150 - math.cos(a) * 90)], 5.5)


def coluna(c):
    for x, w, y0 in ((-34, 3.0, 34), (-21, 5.0, 26), (0, 13.0, 22), (21, 5.0, 26), (34, 3.0, 34)):
        c.risco([(112 + x, y0), (112 + x, 216 + 9 * math.sqrt(1 - (x / 42) ** 2))], w)
    c.risco(oval(112, 220, 74, 20, 0, 152, 388), 4.4)
    c.risco(oval(112, 220, 74, 20, 0, 28, 152), 4.4)


def pena(c, x, y, a, t=1.0, vira=1):
    """A ponta do cabo crava em (x, y). A pena e curva, larga perto do alto, e tem duas falhas."""
    def p(u, v):
        u = (u + 16 * (max(0.0, -v - 20) / 100) ** 2) * vira
        return (x + (u * math.cos(a) - v * math.sin(a)) * t, y + (u * math.sin(a) + v * math.cos(a)) * t)

    def largo(k):
        return 21 * math.sin(math.pi * min(1.0, k ** 1.25 * 0.90 + 0.02)) ** 0.62

    lados = []
    for s, falhas in ((-1, (0.42,)), (1, (0.64,))):
        pts = []
        for i in range(21):
            k = i / 20
            pts.append(p(s * largo(k), -30 - 92 * k))
            if any(abs(k - f) < 0.026 for f in falhas):
                pts.append(p(s * largo(k) * 0.38, -26 - 92 * k))
                pts.append(p(s * largo(k) * 0.98, -37 - 92 * k))
        lados.append(pts)
    e, d = lados
    topo = p(0, -126)
    c.d.polygon([(q[0] * S, q[1] * S) for q in e + [topo] + d[::-1]], fill=0)
    for i in range(3, 19, 2):
        for s in (-1, 1):
            k = i / 20
            c.risco([p(0, -20 - 92 * k), p(s * largo(k) * 0.80, -31 - 92 * k)], 2.0, 0.2)
    c.risco(e + [topo] + d[::-1], 3.8, 0.3)
    c.risco([p(0, -122 * i / 8) for i in range(9)], 4.2, 0.2)


def penas(c):
    """Cravadas como dardos, com a tela trincada em volta da ponta."""
    for x, y, a, t, v in ((82, 172, -0.36, 0.86, -1), (150, 186, 0.36, 0.86, 1), (112, 240, 0.04, 1.06, 1)):
        for i in range(5):
            g = 0.25 + i * 0.66
            c.risco([(x + math.cos(g) * 7, y + math.sin(g) * 7), (x + math.cos(g) * (22 if i % 2 else 16), y + math.sin(g) * (18 if i % 2 else 13))], 2.8, 0.3)
        pena(c, x, y, a, t, v)


def circulo(c):
    x, y = 112, 138
    c.risco(oval(x, y, 82, 82), 5.0)
    c.risco(oval(x, y, 72, 72), 2.6)
    for g in (0.0, math.pi / 4):
        q = [(x + math.sin(g + math.pi / 2 * i) * 71, y - math.cos(g + math.pi / 2 * i) * 71) for i in range(5)]
        c.risco(q, 3.6)
    c.d.ellipse(((x - 31) * S, (y - 31) * S, (x + 31) * S, (y + 31) * S), fill=0)
    c.risco(oval(x, y, 31, 31), 4.0)
    c.forma(estrela(x, y, 21, 0.34), 3.2, 7)


def estrelas(c):
    """A estrela grande estoura em cinco pequenas."""
    c.forma(estrela(112, 142, 72, 0.30), 4.8)
    for x, y, r in ((52, 82, 17), (174, 86, 20), (50, 204, 21), (172, 200, 16), (112, 236, 13)):
        c.forma(estrela(x, y, r, 0.36), 3.4, 7)


def raio(c):
    """O tronco afina ate o chao; os galhos acabam em ponta."""
    def fita(pts, w0, w1):
        n = len(pts) - 1
        fora = []
        for (qx, qy), (rx, ry) in zip(pts, pts[1:]):
            L = math.hypot(rx - qx, ry - qy)
            fora.append(((qy - ry) / L, (rx - qx) / L))
        e, d = [], []
        for i, (x, y) in enumerate(pts):  # na quina, a bissetriz com o comprimento que mantem a largura
            (ax, ay), (bx, by) = fora[max(i - 1, 0)], fora[min(i, n - 1)]
            k = (w0 + (w1 - w0) * i / n) / (1 + ax * bx + ay * by)
            nx, ny = (ax + bx) * k / 2, (ay + by) * k / 2
            e.append(((x + nx) * S, (y + ny) * S))
            d.append(((x - nx) * S, (y - ny) * S))
        c.d.polygon(e + d[::-1], fill=255)
    p = [(140, 22), (92, 92), (134, 104), (82, 170), (118, 182), (88, 238)]
    for a, b, d in ((1, (62, 116), (58, 148)), (2, (166, 122), (170, 158)), (3, (52, 188), (50, 216)), (4, (150, 200), (150, 228))):
        fita([p[a], b, d], 7, 1)
    fita(p, 15, 6)
    for a in (0.15, 0.9, 1.57, 2.25, 3.0):
        c.risco([(88 + math.cos(a) * 9, 242 + math.sin(a) * 6), (88 + math.cos(a) * 24, 242 + math.sin(a) * 14)], 3.0, 0.3)


def chumbo(c):
    """A bala achatada no meio do amassado, com o que escorreu."""
    for i in range(10):
        a = math.tau * i / 10
        c.risco(oval(112, 128, 88, 84, 0, math.degrees(a), math.degrees(a) + 22), 4.0, 0.3)
    for x, y in ((74, 236), (98, 250), (124, 242), (148, 252)):
        c.risco([(x, 176), (x + 1, y)], 3.4, 0.4)
    borda = []
    for i in range(72):
        a = math.tau * i / 72
        k = 1 + 0.085 * math.sin(a * 7 + 1) + 0.07 * math.sin(a * 4 + 2.2) + 0.05 * math.sin(a * 2 + 0.7)
        borda.append((112 + math.cos(a) * 64 * k, 134 + math.sin(a) * 60 * k))
    c.forma(borda, 5.4, 11, -0.8)


def corrente(c):
    """Tres voltas de corrente e as duas balas encostadas na frente."""
    for y, b in ((88, 6), (140, 8), (192, 12)):
        for i in range(9):
            t = (i - 4) / 4
            x, yy = 112 + t * 78, y + b * (1 - t * t)
            if i % 2:
                c.risco([(x - 11, yy), (x + 11, yy)], 5.0, 0.3)
            else:
                c.risco(oval(x, yy, 13, 7.5), 3.6, 0.2)
    for x in (80, 144):
        c.forma(oval(x, 146, 30, 30), 5.0, 9, 0.35 if x < 112 else -0.35)


def picote(c):
    """A carta picotada pelos furos, tombando de dentro do contorno."""
    x0, y0, x1, y1 = 48, 44, 176, 226
    furos = [(x0 + (x1 - x0) * i / 3, y) for y in (y0, y1) for i in range(4)] + [(x, y0 + (y1 - y0) * i / 4) for x in (x0, x1) for i in range(1, 4)]
    c.risco([(x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0)], 2.4, 0.4)
    c.forma([(66, 96), (158, 96), (170, 222), (54, 222)], 4.6, 11, -0.8)
    coracao = [(112 + 1.75 * 16 * math.sin(t) ** 3, 160 - 1.6 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in (math.tau * i / 40 for i in range(41))]
    c.d.polygon([(x * S, y * S) for x, y in coracao], fill=0)
    c.risco(coracao, 5.0, 0.2)
    for x, y in furos:
        for i in range(7):
            a = math.tau * i / 7 + x
            c.lamina((x + math.cos(a) * 5, y + math.sin(a) * 5), (x + math.cos(a) * 15, y + math.sin(a) * 15), 3.6)
        c.d.ellipse(((x - 5.5) * S, (y - 5.5) * S, (x + 5.5) * S, (y + 5.5) * S), fill=0)
        c.risco(oval(x, y, 6, 6), 2.6, 0.5)


if __name__ == "__main__":
    folha = Image.new("RGB", (W * len(NOMES), H))
    for i, (nome, desenho) in enumerate(zip(NOMES, (garra, aureola, coluna, penas, circulo, estrelas, raio, chumbo, corrente, picote))):
        carta = Carta(nome)
        desenho(carta)
        um = carta.img.resize((W, H), Image.LANCZOS)
        folha.paste(Image.merge("RGB", (um, um, um)), (i * W, 0))
    folha.save("assets/cards/golpes.png")
    print(folha.size)
