"""Folha de quadros de um vídeo, para conferir com os olhos.
Uso: python3 tools/nuvem/folha.py VIDEO SAIDA.jpg [quantos=24] [inicio] [fim]   (inicio e fim em quadros)"""
import sys
import cv2
import numpy as np

video, saida = sys.argv[1:3]
n = int(sys.argv[3]) if len(sys.argv) > 3 else 24
c = cv2.VideoCapture(video)
total = int(c.get(cv2.CAP_PROP_FRAME_COUNT))
a = int(sys.argv[4]) if len(sys.argv) > 4 else 0
b = min(int(sys.argv[5]) if len(sys.argv) > 5 else total - 1, total - 1)
quer = {round(a + (b - a) * i / max(n - 1, 1)) for i in range(n)}
quadros, i = [], 0
while i <= b:
    ok, m = c.read()
    if not ok:
        break
    if i in quer:
        m = cv2.resize(m, (200, round(200 * m.shape[0] / m.shape[1])), interpolation=cv2.INTER_AREA)
        cv2.putText(m, str(i), (4, 14), 0, .45, (0, 255, 255), 1)
        quadros.append(m)
    i += 1
while len(quadros) % 8:
    quadros.append(np.zeros_like(quadros[0]))
cv2.imwrite(saida, np.vstack([np.hstack(quadros[j:j + 8]) for j in range(0, len(quadros), 8)]), [1, 88])
print(f"{saida}: {len(quer)} quadros de {total}")
