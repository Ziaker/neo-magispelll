"""python folhas.py <pasta de quadros pequenos> <saida> passo colunas gesto ...: folha numerada, recortada no que importa."""
import os, sys, cv2, numpy as np
p, s, passo, col, *gs = sys.argv[1:]
passo, col = int(passo), int(col)
os.makedirs(s, exist_ok=True)
for g in gs:
    n = len(os.listdir(os.path.join(p, g))); c = []
    for i in range(1, n + 1, passo):
        r = cv2.imread(os.path.join(p, g, "%04d.png" % i), -1).astype(np.float32); a = r[..., 3:] / 255
        im = (r[..., :3] * a + np.array([11, 9, 8]) * (1 - a)).astype(np.uint8)
        im = im[:int(len(im) * .80)].copy()
        cv2.putText(im, str(i), (4, 16), 0, .5, (200, 230, 200), 1, cv2.LINE_AA)
        im[:, -1] = 60; im[-1] = 60
        c.append(im)
    while len(c) % col: c.append(c[0] * 0)
    v = np.vstack([np.hstack(c[i:i + col]) for i in range(0, len(c), col)])
    cv2.imwrite(os.path.join(s, g + ".png"), v); print(g, n, v.shape)
