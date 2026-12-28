"""Desenha as opcoes da aba Coringa da Roda, no mesmo traco das outras: assets/cards/contagem.png.

Uso: python prototypes/visual_base/tools/descarte/contagem.py (na raiz do projeto). A ordem e a de Gear.CATS e de Uses."""
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, "prototypes/visual_base/tools/golpes_blender")
from folha import Carta, S, W, H, oval  # noqa: E402


def cheia(c, pts, cor=0):
    c.d.polygon([(x * S, y * S) for x, y in pts], fill=cor)


def numero(c):
    """O 3 grande, e a seta que desce."""
    f = ImageFont.truetype("assets/fonts/Giz.ttf", int(190 * S))
    c.d.text((96 * S, 138 * S), "3", font=f, fill=255, anchor="mm")
    c.risco([(176, 84), (176, 190)], 6.0, 0.6)
    c.risco([(156, 166), (176, 192), (196, 166)], 6.0, 0.6)


def fichas(c):
    """Tres fichas, uma em cima da outra."""
    for k in range(3):
        x, y = 112 + (0, 5, -4)[k], 206 - 44 * k
        rx, ry, alto = 72, 25, 36
        lado = oval(x, y, rx, ry, 0, 0, 180) + oval(x, y - alto, rx, ry, 0, 180, 360)
        cheia(c, lado)
        for a, b in ((14, 38), (74, 106), (142, 166)):  # os blocos da borda
            baixo = oval(x, y, rx, ry, 0, a, b)
            cheia(c, baixo + [(u, v - alto) for u, v in baixo][::-1], 255)
        c.risco(oval(x, y, rx, ry, 0, 0, 180), 4.4, 0.4)
        c.risco([(x - rx, y), (x - rx, y - alto)], 4.4, 0.4)
        c.risco([(x + rx, y), (x + rx, y - alto)], 4.4, 0.4)
        cheia(c, oval(x, y - alto, rx, ry))
        c.risco(oval(x, y - alto, rx, ry), 4.4, 0.4)
    x, y = 108, 82
    c.risco(oval(x, y, 46, 15), 3.2, 0.3)
    cheia(c, [(x, y - 11), (x + 8, y - 3), (x + 28, y), (x + 8, y + 3), (x, y + 11), (x - 8, y + 3), (x - 28, y), (x - 8, y - 3)], 255)


def vela(c):
    """A vela no prato, acesa, com a cera escorrendo."""
    c.risco(oval(112, 226, 74, 18), 4.6, 0.4)
    corpo = [(80, 124), (144, 124), (144, 222), (80, 222)]
    cheia(c, corpo)
    c.risco([(80, 124), (80, 220)], 4.8, 0.5)
    c.risco([(144, 124), (144, 220)], 4.8, 0.5)
    c.risco(oval(112, 222, 32, 8, 0, 0, 180), 4.4, 0.3)
    c.risco(oval(112, 124, 32, 9), 4.4, 0.3)
    c.risco([(81, 140), (88, 158), (95, 146), (103, 176), (112, 148), (121, 164), (130, 146), (143, 154)], 3.6, 0.5)
    c.risco([(112, 122), (112, 106)], 4.0, 0.3)
    chama = [(112, 38), (124, 62), (130, 82), (124, 100), (112, 108), (100, 100), (94, 82), (100, 62)]
    c.risco(chama + [chama[0]], 4.8, 0.4)
    cheia(c, oval(112, 88, 8, 13), 255)


NOMES = ["Número", "Fichas", "Vela"]
folha = Image.new("RGB", (W * len(NOMES), H))
for i, (nome, desenho) in enumerate(zip(NOMES, (numero, fichas, vela))):
    carta = Carta(nome)
    desenho(carta)
    um = carta.img.resize((W, H), Image.LANCZOS)
    folha.paste(Image.merge("RGB", (um, um, um)), (i * W, 0))
folha.save("assets/cards/contagem.png")
print(folha.size)
