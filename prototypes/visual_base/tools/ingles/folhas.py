"""As palavras desenhadas nas cartas, em ingles. Uso: python prototypes/visual_base/tools/ingles/folhas.py (na raiz do projeto).

- golpes_en, magias_en, descartes_en e contagem_en: as folhas da Roda com o nome de baixo trocado.
- lancamentos_en: as opcoes que em portugues moram em cards.png (casas 55 a 66), numa fileira so.
- cards*.png: as casas 69 e 70, que estavam vazias, recebem as duas cartas do titulo. Rodar de novo da o mesmo resultado.
Os nomes sao os de scripts/ui/lang.gd."""
import re

from PIL import Image, ImageDraw, ImageFont

W, H, K = 336, 480, 1.5
S = 3                     # superamostragem da letra
GIZ = "assets/fonts/Giz.ttf"
EN = dict(re.findall(r'"([^"]+)": "([^"]+)"', open("scripts/ui/lang.gd", encoding="utf-8").read()))


def escreve(casa, texto, y, tamanho, largura, cor, peso=0.0):
    """A palavra no meio da casa, na altura y (a carta mede 224 x 320)."""
    f = ImageFont.truetype(GIZ, 100)
    fs = min(tamanho, largura / f.getlength(texto) * 100)
    m = Image.new("L", (W * S, H * S), 0)
    ImageDraw.Draw(m).text((W * S / 2, y * K * S), texto, font=ImageFont.truetype(GIZ, int(fs * K * S)), fill=255, anchor="mm", stroke_width=int(peso * K * S))
    casa.paste(cor, (0, 0), m.resize((W, H), Image.LANCZOS))


def apaga(casa, x0, y0, x1, y1):
    ImageDraw.Draw(casa).rectangle((x0 * K, y0 * K, x1 * K, y1 * K), fill=(0, 0, 0))


def rotulo(casa, nome):
    apaga(casa, 18, 254, 206, 305)
    escreve(casa, EN[nome], 283, 38, 172, (255, 255, 255))
    return casa


def folha(casas, nomes, saida):
    out = Image.new("RGB", (W * len(casas), H))
    for i, (c, n) in enumerate(zip(casas, nomes)):
        out.paste(rotulo(c, n) if n in EN else c, (i * W, 0))
    out.save(f"assets/cards/{saida}_en.png")


def tiras(nome, nomes):
    im = Image.open(f"assets/cards/{nome}.png").convert("RGB")
    folha([im.crop((i * W, 0, i * W + W, H)) for i in range(len(nomes))], nomes, nome)


tiras("golpes", ["Garra", "Auréola", "Coluna de luz", "Penas", "Círculo arcano", "Estrela", "Raio", "Chumbo", "Corrente", "Picote"])
tiras("magias", ["Marionete", "Espelho", "Pele", "Emboscada", "Briga", "Cisão", "Rugido"])
tiras("descartes", ["Bolinha", "Aviãozinho", "Apagador", "Arremesso"])
tiras("contagem", ["Número", "Fichas", "Vela"])


def da_folha(im, i):
    return im.crop((i % 9 * W, i // 9 * H, i % 9 * W + W, i // 9 * H + H))


cartas = Image.open("assets/cards/cards.png").convert("RGB")
so_traco = [da_folha(cartas, i) for i in range(55, 67)]
so_traco = [Image.merge("RGB", (c.getchannel("R"),) * 3) for c in so_traco]
folha(so_traco, ["Rasante", "Giro", "Cometa", "Cravar", "Onda", "Redesenho", "Guilhotina", "Por baixo", "Giz", "Barlow", "Fredoka", "Playfair"], "lancamentos")

for nome in ["cards", "cards_barlow", "cards_fredoka", "cards_playfair"]:
    im = Image.open(f"assets/cards/{nome}.png").convert("RGB")
    for i, palavras in enumerate([("New", "Game"), ("Quick", "Match")]):
        c = da_folha(im, 67 + i)
        apaga(c, 18, 18, 206, 141 if i == 0 else 134)
        apaga(c, *((118, 18, 146, 144) if i == 0 else (86, 18, 110, 150)))  # a perna do g e a do p descem ate o desenho
        for k, p in enumerate(palavras):
            escreve(c, p, 52 + 54 * k, 62, 156, (255, 62 + 48 * k, 0), 1.6)
        im.paste(c, ((69 + i) % 9 * W, (69 + i) // 9 * H))
    im.save(f"assets/cards/{nome}.png")
