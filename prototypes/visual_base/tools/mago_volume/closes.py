"""python closes.py nome n colunas [x0 y0 x1 y1]"""
import sys, os, cv2, numpy as np
os.chdir(os.path.join(os.environ["TEMP"], "mago_volume"))
nome, n, col = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
x0, y0, x1, y1 = map(int, sys.argv[4:8]) if len(sys.argv) > 4 else (0, 0, 9999, 9999)
q = []
for i in range(n):
    f = cv2.imread("_%s_%02d.png" % (nome, i), -1)
    a = f[..., 3:] / 255.0
    q.append(np.pad((f[..., :3] * a + np.array([11, 9, 8]) * (1 - a)).astype(np.uint8)[y0:y1, x0:x1], ((1, 1), (1, 1), (0, 0)), constant_values=50))
while len(q) % col:
    q.append(np.zeros_like(q[0]))
cv2.imwrite(nome + ".png", np.vstack([np.hstack(q[i:i + col]) for i in range(0, len(q), col)]))
