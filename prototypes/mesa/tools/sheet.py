"""Junta imagens lado a lado. Uso: python sheet.py saida.png largura img1 img2 ..."""
import sys
from PIL import Image

out, width, paths = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
ims = [Image.open(p).convert("RGB") for p in paths]
ims = [i.resize((width, round(i.height * width / i.width)), Image.LANCZOS) for i in ims]
sheet = Image.new("RGB", (width * len(ims), max(i.height for i in ims)))
for k, i in enumerate(ims):
    sheet.paste(i, (k * width, 0))
sheet.save(out)
