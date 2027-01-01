"""Proteção Divina (Coringa do Anjo). 203 a 211 a auréola nasce e voa da direita ao centro; 219 as asas fecham como portões; 222, 224 e 226 os três
traços encostam; 235 o brasão tomba e bate (mais forte); 245 a 251 encolhe até o canto e vira o selo."""
from celeste import *
NAMES = {"a": "Sinos de igreja"}


def vem(x, d, ate=.27):
    """Chega da direita para o centro."""
    p = .8 * np.clip(1 - np.arange(len(x)) / SR / ate, 0, 1); m = x.mean(1); o = x.copy(); k = p[:, None]
    return o * (1 - k) + np.stack([m * np.sqrt(.5 - .5 * p), m * np.sqrt(.5 + .5 * p)], 1) * 1.414 * k


def a():
    r = seed(3101); h = .27; x = st(.9); put(x, sineta(r, .36, 1760., [(0, .15), (h, 1), (.36, 0)], 20), 0, .55); put(x, sino(r, A5, .35, .7, .6), h, .9)
    yield 211, "aureola", fim(vem(nave(r, x), .9), .36, .5), h, -19
    r = seed(3102); h = .19; x = st(.75)                                  # dois sinos graves se aproximam até baterem juntos, e a mão os cala
    for i, at in enumerate((0, .075, .135)): put(x, sino(r, (A3, B3, A3)[i], .2, .4, .25, .05), at, .3 + .12 * i, (-.8, .8, -.5)[i])
    put(x, sino(r, D4, .4, .6, .5), h, 1., -.3); put(x, hollow_knock(260, .2, .03), h, .8); yield 219, "asas", fim(nave(r, x), .33, .35), h, -17
    for i, (q, n) in enumerate(((222, D5), (224, Fs5), (226, A5))):       # cada traço é um sino diferente
        r = seed(3110 + i); x = st(.55); put(x, [hollow_knock(n, .2, .03) + .5 * sino(r, n, .2, .5, .2, .04)[:n_of(.2)], tubo(n, .18, .4), sino(r, n, .3, 1., .45)][i], 0, 1., (-.6, 0, .6)[i])
        yield q, f"traco{i}", fim(nave(r, x), [.06, .1, .2][i], [.15, .2, .3][i]), 0., -18.5
    r = seed(3103); x = st(1.45); put(x, timpano(.5, 65.), 0, .7)         # o sino da catedral
    for n, g, p in ((D2, .8, 0), (D3, 1., -.3), (A3, .8, .4), (D4, .7, -.6), (Fs4, .5, .6)): put(x, sino(r, n * 2 if n == D2 else n, 1.5, 1.3, 1.3), 0, g, p)
    yield 235, "bate", fim(nave(r, x, .22, .22), .5, .9), .006, -12.5  # o criador tirou os sininhos do brasão que encolhe: fica só o selo do jogo
