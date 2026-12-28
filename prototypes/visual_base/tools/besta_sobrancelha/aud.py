"""python aud.py <pasta de quadros> <saida.png> de ate passo colunas escala: folha para olhar quadro a quadro."""
import sys, cv2, numpy as np
p, s, a, b, k, col, e = sys.argv[1], sys.argv[2], *map(int, sys.argv[3:7]), float(sys.argv[7])
c = []
for i in range(a, b + 1, k):
    r = cv2.imread(f"{p}/{i:04d}.png", -1).astype(np.float32)
    al = r[..., 3:] / 255
    im = (r[..., :3] * al + np.array([11, 9, 8]) * (1 - al))[40:800, 60:660].astype(np.uint8)
    im = cv2.resize(im, None, fx=e, fy=e, interpolation=cv2.INTER_AREA)
    cv2.putText(im, str(i), (4, 16), 0, .5, (200, 230, 200), 1, cv2.LINE_AA)
    im[:, -1] = 50; im[-1] = 50
    c.append(im)
while len(c) % col: c.append(c[0] * 0)
cv2.imwrite(s, np.vstack([np.hstack(c[i:i + col]) for i in range(0, len(c), col)]))
