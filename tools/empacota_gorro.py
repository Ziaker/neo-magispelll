"""Recorta o gorro do Coringa de assets/cards/cards.png em assets/cards/gorro.tres, para as telas de Regras: branco, com o traco
no alfa. O recorte e igual nas quatro folhas de cartas. Rodar de novo se o desenho do Coringa mudar.
    python tools/empacota_gorro.py"""
import base64
import os

import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "cards")
LARGO, ALTO = 280, 334
X, Y = 54 % 9 * 336 + 28, 54 // 9 * 480 + 42


def traco(folha):
    return np.asarray(Image.open(os.path.join(RAIZ, folha + ".png")).convert("RGB"))[Y:Y + ALTO, X:X + LARGO, 0]


tinta = traco("cards")
for outra in ("cards_barlow", "cards_fredoka", "cards_playfair"):
    assert (traco(outra) == tinta).all(), "o gorro de %s e outro" % outra
# A mesma conta que o jogo fazia ponto a ponto: a cor guarda 32 bits, e o byte corta a fracao.
alfa = np.minimum(np.float32(tinta / 255.0).astype(np.float64) * 1.15, 1.0).astype(np.float32).astype(np.float64)
la = np.full((ALTO, LARGO, 2), 255, np.uint8)
la[..., 1] = (alfa * 255.0).astype(np.uint8)
with open(os.path.join(RAIZ, "gorro.tres"), "w", encoding="ascii", newline="\n") as f:
    f.write('[gd_resource type="Image" format=4]\n\n[resource]\ndata = {\n"data": PackedByteArray("%s"),\n"format": "LumAlpha8",\n"height": %d,\n"mipmaps": false,\n"width": %d\n}\n'
            % (base64.b64encode(la.tobytes()).decode(), ALTO, LARGO))
