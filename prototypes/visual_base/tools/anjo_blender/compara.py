"""Repouso no Blender por cima do icone aprovado: vermelho so no icone, verde so no Blender, amarelo nos dois.
  python compara.py quadro.png saida.png"""
import os
import sys

import cv2
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../anjo_icone"))
from giz import GOLD, Canvas
from icone import FINAIS

c = Canvas(960, 960, 226, ink=GOLD, center=(480, 480 + .27 * 226))
pecas = FINAIS[2][1]()
c.icon(lambda t: pecas, 0, 0)
a = c.out()
r = cv2.imread(sys.argv[1], -1)
al = r[..., 3:] / 255.
b = (r[..., :3] * al + np.array([11, 9, 8]) * (1 - al)).astype(np.uint8)
d = np.zeros_like(a)
d[..., 2], d[..., 1] = a[..., 1], b[..., 1]
x, y = a[..., 1] > 100, b[..., 1] > 100
print("tinta no icone %d, no Blender %d, em comum %d" % (x.sum(), y.sum(), (x & y).sum()))
f = lambda m: m[360:680, 150:810]
cv2.imwrite(sys.argv[2], np.vstack([f(a), f(b), f(d)]))
