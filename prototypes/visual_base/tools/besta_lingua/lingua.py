"""A lingua da Besta, a terceira figura do icone dela (olhos, boca e lingua). Cada desenho e uma fita: o contorno e feito esticado,
x = lado e y = ao longo (0 na raiz, 1 na ponta), e depois dobrado sobre a linha do meio, que vem dos ossos animados no Blender.

  python lingua.py saida.png     as opcoes em repouso, grande e no tamanho do jogo"""
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "anjo_icone"))
from giz import BEAST, RED, Canvas, Piece  # noqa: E402


def curva(pts, n=64):
    """Catmull-Rom centripeta por fora dos pontos, em n amostras igualmente espacadas no comprimento."""
    p = np.asarray(pts, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for a, b, c, d in zip(p[:-3], p[1:-2], p[2:-1], p[3:]):
        u = np.linspace(0, 1, 16, endpoint=False)[:, None]
        out.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3))
    out = np.vstack(out + [p[-2:-1]])
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(out, axis=0).T))]
    k = np.linspace(0, s[-1], n)
    return np.c_[np.interp(k, s, out[:, 0]), np.interp(k, s, out[:, 1])]


def dobra(p, meio, comp, larga=1.0):
    """Leva o contorno esticado (comprimento comp) para cima da linha do meio."""
    n = len(meio)
    d = np.gradient(meio, axis=0)
    d /= np.maximum(1e-9, np.hypot(*d.T))[:, None]
    f = np.clip(p[:, 1] / comp, -.2, 1.2) * (n - 1)
    i = np.clip(f.astype(int), 0, n - 2)
    u = (f - i)[:, None]
    c, t = meio[i] * (1 - u) + meio[i + 1] * u, d[i] * (1 - np.clip(u, 0, 1)) + d[i + 1] * np.clip(u, 0, 1)
    return c + np.c_[t[:, 1], -t[:, 0]] * p[:, :1] * larga


def fita(comp, larg):
    """Contorno de uma fita: larg(s) = meia largura. Comeca na raiz, desce por um lado e volta pelo outro, com pontos a cada .035."""
    s = np.linspace(0, 1, 600)
    a = np.c_[[larg(x) for x in s], s * comp]
    if a[-1, 0] > 1e-6:
        a = np.vstack([a, [0, comp]])
    t = np.r_[0, np.cumsum(np.hypot(*np.diff(a, axis=0).T))]
    k = np.linspace(0, t[-1], int(t[-1] / .035) + 1)
    a = np.c_[np.interp(k, t, a[:, 0]), np.interp(k, t, a[:, 1])]
    return np.vstack([a, (a * [-1, 1])[::-1][1:]])


def redonda(w0, w1, fim):
    """Vai de w0 a w1 e fecha em arco no trecho final."""
    return lambda s: (w0 + (w1 - w0) * np.sin(np.pi / 2 * min(1, s / (1 - fim)))) * (1 if s < 1 - fim else np.sqrt(max(0, 1 - ((s - 1 + fim) / fim) ** 2)))


def bifurca(comp, w, racha, abre):
    s = np.linspace(0, 1 - racha, 16)
    lado = np.c_[np.interp(s, [0, .5, 1], [w * 1.25, w, w]), s * comp]
    u = np.linspace(0, 1, 9)[1:]
    fora = np.c_[w + (abre - w) * u ** 1.3, (1 - racha + racha * u) * comp]
    dentro = np.c_[(abre * u ** 1.5)[::-1][1:], (1 - racha * .74 + racha * .74 * u[::-1][1:]) * comp]
    meia = np.vstack([lado, fora, dentro])
    return np.vstack([meia, [[0, (1 - racha * .80) * comp]], (meia * [-1, 1])[::-1]])


class Lingua:
    """raiz e meio: a linha do meio em repouso, no espaco do icone."""
    def __init__(self, nome, forma, comp, meio, seed=40, **op):
        self.nome, self.comp, self.meio, self.forma = nome, comp, np.array(meio, float), forma
        self.agora, self.larga = curva(self.meio), 1.0
        self.peca = Piece(forma, lambda p, t: dobra(p, self.agora, self.comp, self.larga), seed=seed, **{**dict(soft=.6, width=.9, margin=.035), **op})


LINGUAS = [
    Lingua("De lado", fita(.74, redonda(.125, .205, .36)), .74, [(.17, .46), (.19, .62), (.235, .80), (.30, .97), (.37, 1.15)]),
    Lingua("Bifurcada", bifurca(1.02, .056, .30, .19), 1.02, [(0, .50), (.01, .66), (-.075, .82), (-.06, .99), (.05, 1.13), (.10, 1.28), (.13, 1.42)]),
    Lingua("Comprida", fita(1.62, lambda s: .165 * (1 + .12 * np.sin(np.pi * min(1, s * 2))) * (1 - s ** 1.9) ** .9), 1.62,
           [(-.12, .46), (-.16, .70), (-.13, .95), (.04, 1.17), (.33, 1.27), (.62, 1.18), (.76, .99)]),
]

if __name__ == "__main__":
    import cv2
    linhas = []
    for u, c in ((210, 560), (86, 240)):
        cel = []
        for cheia in (False, True):
            for L in LINGUAS:
                L.peca.solid = cheia
                cv = Canvas(c, int(c * 1.15), u, ink=RED, center=(c / 2, c * .42))
                pecas = BEAST[:2] + [L.peca, BEAST[2]]
                cv.icon(lambda t: pecas, 0, 0)
                cel.append(cv.out())
        linhas.append(np.hstack(cel))
    w = max(x.shape[1] for x in linhas)
    cv2.imwrite(sys.argv[1], np.vstack([cv2.copyMakeBorder(x, 0, 0, 0, w - x.shape[1], cv2.BORDER_CONSTANT) for x in linhas]))
