"""Bênção Divina (J do Anjo). 180 argola inteira; 181 parte em duas; 187 encostam; 191 a 200 o Ás sobe; 210 a argola some;
202 a 222 a carta desce balançando (204 direita, 210 esquerda, 217 direita); 222 as asas a amparam; 240 a 251 entra na mão."""
from celeste import *
NAMES = {"b": "Ópera"}
VAI = [(.07, .6), (.27, -.6), (.50, .6)]


def b():
    r = seed(1201); h = .33; d = .8                                       # a mezzo acorda de boca fechada e abre no aro
    yield 180, "argola", nave(r, solo(r, d, [(0, D4), (.12, D4), (h, A4), (d, A4)], [(0, "m"), (.15, "U"), (h, "O"), (.55, "O"), (d, "U")], [(0, 0), (.08, .2), (h, 1), (.5, .45), (d, 0)], 1.1)), h, -18
    r = seed(1202); d = .62; x = st(.8)                                   # soprano para cima, baixo para baixo
    mais(x, solo(r, d, [(0, A4), (.03, A4), (.2, D5 * 1.0), (d, D5)], [(0, "A"), (.2, "E"), (d, "E")], [(0, 0), (.03, 1), (.25, .6), (d, 0)], 1.18, .8), 0, .8)
    mais(x, solo(r, d, [(0, A3), (.03, A3), (.2, D3), (d, D3)], [(0, "A"), (.2, "O"), (d, "U")], [(0, 0), (.03, 1), (.25, .7), (d, 0)], .93, -.8), 0, 1.)
    yield 181, "separa", nave(r, x), .01, -17.5
    r = seed(1203); d = .2; x = st(.34); mais(x, solo(r, d, [(0, A2 * 1.1), (.05, A2), (d, A2)], [(0, "m"), (.03, "O"), (.1, "m"), (d, "m")], [(0, 0), (.025, 1), (.09, .3), (d, 0)], .92, -.6, 0.), 0)
    yield 187, "pousa", nave(r, x, .08, .07), .02, -21
    r = seed(1204); h = .30; d = 1.25; x = st(1.45)                       # a soprano sobe a escala de um fôlego e segura a nota alta; o coro abre embaixo
    esc = [(0, D5), (.05, E5), (.10, Fs5), (.15, G5), (.20, A5), (.245, B5), (.285, D6)]
    mais(x, solo(r, d, notas(esc, d, .018), [(0, "A"), (d, "A")], [(0, 0), (.03, .5), (.25, .7), (h + .03, 1), (.7, .7), (d, 0)], 1.2, .1, 2.2), 0, 1.)
    mais(x, coro(r, d - h, [(D3, .93, -.5, 1.), (A3, .97, .5, 1.), (D4, 1., -.2, .9), (Fs4, 1.1, .6, .8)], [(0, "O"), (.08, "A"), (d - h, "O")], [(0, 0), (.03, 1), (.3, .55), (d - h, 0)], .08, 1.2, .005), h - .02, .7)
    yield 200, "sobe", nave(r, x, .2, .2), h, -13
    r = seed(1205); d = .95                                               # desce de nota em nota, balançando
    yield 202, "desce", nave(r, solo(r, d, notas([(0, B5), (.17, A5), (.37, Fs5), (.60, D5)], d, .07), [(0, "I"), (.3, "E"), (.6, "O"), (d, "U")], [(0, 0), (.07, .9), (.17, .3), (.27, .5), (.38, .2), (.5, .32), (.65, .14), (d, 0)], 1.18, 0., 1.4)), 0., -21
    r = seed(1206); d = .13; x = st(.26); mais(x, solo(r, d, [(0, Fs5), (d, A5)], [(0, "A"), (.05, "I"), (d, "m")], [(0, 0), (.012, 1), (.06, .5), (d, 0)], 1.2, -.6, 0., .2), 0)
    yield 210, "fecha", nave(r, x, .08, .06), .01, -22
    r = seed(1207); d = .85                                               # tenor e baixo recebem o peso
    yield 222, "ampara", nave(r, coro(r, d, [([(0, D3 * 1.03), (.08, D3), (d, D3)], .92, -.4, 1.), ([(0, A3 * 1.03), (.1, A3), (d, B3 * .0 + A3)], .99, .4, .9)], [(0, "U"), (.1, "O"), (.3, "A"), (d, "U")], [(0, 0), (.04, 1), (.13, .6), (.28, .85), (d, 0)], .07, 1.6, .004)), .03, -18
    r = seed(1208); h = .37; d = .8                                       # a mezzo fecha a boca quando a carta entra na mão
    yield 251, "guarda", nave(r, solo(r, d, notas([(0, Fs4), (.18, E4), (h - .04, D4)], d, .05), [(0, "O"), (.2, "U"), (h, "m"), (d, "m")], [(0, 0), (.08, .25), (.3, .4), (h, 1), (.5, .4), (d, 0)], 1.06, .1, 1.2)), h, -18
