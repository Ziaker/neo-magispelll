"""Desenha a Besta com a lingua a partir de movimento_*.json, no giz do jogo."""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lingua import AQUI, LINGUAS, RED  # noqa: E402
from giz import BEAST, Canvas, Piece  # noqa: E402

K, LONGE = .95, 15.0                                  # tamanho do icone no modelo e distancia da camera, como no jogo


def tela(M, p):
    """Do plano do icone para a tela: leva a peca pelo osso e projeta. Unidades do icone, centro no rosto."""
    M = np.asarray(M)
    q = np.c_[p[:, 0] * K, np.full(len(p), -1.05), 1.95 - p[:, 1] * K, np.ones(len(p))] @ M.T
    f = LONGE / (LONGE + q[:, 1] + 1.05)
    return np.c_[q[:, 0] / K * f, (1.95 - q[:, 2]) / K * f]


def fita(p, d, comp):
    """Dobra o contorno esticado sobre as juntas, que ja vem no plano da boca."""
    J, a = np.array(d["J"]), np.array(d["ang"])
    n = len(a)
    aj = np.r_[a[0], (a[1:] + a[:-1]) / 2, a[-1]]
    f = np.clip(p[:, 1] / comp * n, -.5, n + .5)
    i = np.clip(f.astype(int), 0, n - 1)
    u = np.clip(f - i, 0, 1)
    seg = np.hypot(*(J[1:] - J[:-1]).T)[i][:, None]
    dirs = np.c_[np.sin(aj), np.cos(aj)]
    U = u[:, None]
    c = (J[i] * (2 * U ** 3 - 3 * U ** 2 + 1) + dirs[i] * seg * (U ** 3 - 2 * U ** 2 + U) + J[i + 1] * (3 * U ** 2 - 2 * U ** 3) + dirs[i + 1] * seg * (U ** 3 - U ** 2))
    g = aj[i] * (1 - u) + aj[i + 1] * u
    return c + np.c_[np.cos(g), -np.sin(g)] * p[:, :1] * d["larga"]


class Besta:
    def __init__(self, L):
        self.mov = json.load(open(os.path.join(AQUI, "movimento_%s.json" % L.nome.replace(" ", "_"))))
        self.q, self.L = 0, L
        ref = lambda osso: (lambda p, t: tela(self.mov[self.q][osso], p))
        olhos = [Piece(BEAST[i].poly, ref(o), seed=i + 1) for i, o in enumerate(("EyeR", "EyeL"))]
        ling = Piece(L.forma, lambda p, t: tela(self.mov[self.q]["plano"], fita(p, self.mov[self.q], L.comp)), seed=40, solid=True, soft=.6, width=.75, margin=.035)
        self.ling, self.pecas = ling, olhos + [ling, Piece(BEAST[2].poly, ref("Mouth"), seed=3)]

    def __call__(self, t):
        return self.pecas

    def caixa(self):
        p = np.vstack([x.at(x.poly, 0) for x in self.pecas])
        return p.min(0), p.max(0)


def folha(L, quadros, saida, cel=230, col=12, u=62):
    import cv2
    B, out = Besta(L), []
    cv = Canvas(cel, cel, u, ink=RED, center=(cel / 2, cel * .42))
    for q in quadros:
        B.q = q
        cv.clear()
        cv.icon(B, 0, int(q / 60 * 7) % 3)
        im = cv.out()
        cv2.putText(im, str(q), (4, cel - 6), 0, .42, (160, 160, 160), 1, cv2.LINE_AA)
        out.append(im)
    while len(out) % col:
        out.append(out[0] * 0)
    cv2.imwrite(saida, np.vstack([np.hstack(out[i:i + col]) for i in range(0, len(out), col)]))


if __name__ == "__main__":
    passo = int(sys.argv[2])
    for i, L in enumerate(LINGUAS):
        if len(sys.argv) < 4 or str(i) in sys.argv[3]:
            folha(L, range(0, 541, passo), sys.argv[1] % i)
