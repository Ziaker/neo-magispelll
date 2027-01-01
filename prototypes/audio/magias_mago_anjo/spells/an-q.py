"""Visão Celestial (Q do Anjo). 205 anel; 208 a 214 sobe e encaixa na auréola; 218 o feixe acende e se estreita até 230; 231 a 237 a carta se ergue;
241 duas auréolas a apertam (mais forte) até 253; 256 viram um anel só; 260 a 266 volta à mão; 272 cadeado e 275 olho."""
from celeste import *
NAMES = {"b": "Ópera", "c": "Asas e coro"}


def b():
    r = seed(2201); d = .3; x = st(.5); mais(x, solo(r, d, [(0, D4 * .94), (.05, D4), (d, D4)], [(0, "O"), (.12, "A"), (d, "O")], [(0, 0), (.04, 1), (.15, .5), (d, 0)], .99, 0., .6), 0)   # o tenor chama
    yield 205, "anel", nave(r, x), .03, -20
    r = seed(2202); h = .2; d = .5; x = st(.7); mais(x, solo(r, d, [(0, A4), (.04, A4), (h, A5), (d, A5)], [(0, "U"), (h, "I"), (d, "I")], [(0, 0), (.05, .4), (h, 1), (.3, .5), (d, 0)], 1.18, .2, 1.3), 0)
    yield 214, "sobe", nave(r, x), h, -19
    r = seed(2203); d = .62; x = st(.8)                                   # o coro inteiro se abre com a luz e se estreita até uma voz só
    G = lambda f: [(0, f), (.2, f), (.42, D5 if f > 300 else D4), (d, D5 if f > 300 else D4)]
    mais(x, coro(r, d, [(G(A4), 1.13, -.8, 1.), (G(D5), 1.16, .8, .9), (G(Fs5), 1.2, -.3, .8), (G(A5), 1.22, .4, .6)], [(0, "E"), (.2, "I"), (.42, "I"), (d, "U")], [(0, 0), (.03, .9), (.2, 1), (.42, .7), (d, 0)], .1, 1.5, .005), 0)
    yield 218, "feixe", nave(r, x), .025, -16.5
    r = seed(2204); h = .2; d = .8; x = st(1.)                            # a soprano salta de nota em nota, cada uma solta da outra, e a última fica
    for at, n, k in ((0, D5, .085), (.1, Fs5, .085)): mais(x, solo(r, k, [(0, n), (k, n)], [(0, "A"), (k, "A")], [(0, 0), (.012, 1), (.05, .5), (k, 0)], 1.2, 0., 0.), at, .7)
    mais(x, solo(r, d - h, [(0, B5), (d - h, B5)], [(0, "A"), (d - h, "A")], [(0, 0), (.02, 1), (.25, .5), (d - h, 0)], 1.2, 0., 2.2), h, 1.)
    yield 237, "ergue", nave(r, x), h + .01, -16
    r = seed(2205); d = .75; x = st(1.1)                                  # coro em peso e tímpano
    put(x, timpano(.5, 73.4), 0, .9); mais(x, coro(r, d, [(D2 * 2, .9, -.6, 1.), (D3, .94, .5, 1.), (A3, .97, -.3, 1.), (D4, 1., .3, 1.), (Fs4, 1.1, -.8, .9), (A4, 1.14, .8, .9), (D5, 1.19, 0, .8)], [(0, "A"), (.4, "A"), (d, "O")], [(0, 0), (.014, 1), (.12, .7), (.4, .4), (d, 0)], .12, 1.2, .003), 0, .5)
    yield 241, "aperta", nave(r, x, .2, .18), .012, -12.5
    r = seed(2206); h = .1; d = .24; x = st(.42)
    mais(x, solo(r, d, [(0, E5), (h, G4), (d, G4)], [(0, "E"), (h, "m"), (d, "m")], [(0, 0), (.03, .6), (h, 1), (d, 0)], 1.18, .7, 0.), 0, .7); mais(x, solo(r, d, [(0, B3), (h, G4), (d, G4)], [(0, "O"), (h, "m"), (d, "m")], [(0, 0), (.03, .6), (h, 1), (d, 0)], .98, -.7, 0.), 0, .8)
    yield 256, "fecha", nave(r, x, .1, .08), h, -19
    r = seed(2207); d = .42; x = st(.6); put(x, sopro(r, .3, [(0, 0), (.06, 1), (.3, 0)]), 0, .5, -.4); mais(x, solo(r, d, [(0, A4), (.08, A4), (.3, D4), (d, D4)], [(0, "A"), (.2, "O"), (d, "U")], [(0, 0), (.06, 1), (.2, .5), (d, 0)], 1.08, -.4, .6, .3), 0, .3)
    yield 265, "volta", nave(r, x), .06, -23
    r = seed(2208); x = st(.5); mais(x, solo(r, .11, [(0, D3 * 1.15), (.05, D3), (.11, D3)], [(0, "O"), (.05, "m"), (.11, "m")], [(0, 0), (.01, 1), (.05, .5), (.11, 0)], .92, 0., 0.), 0, 1.)
    put(x, timpano(.2, 110.), 0, .5); mais(x, solo(r, .22, [(0, D5), (.22, D5)], [(0, "m"), (.05, "I"), (.22, "m")], [(0, 0), (.03, 1), (.22, 0)], 1.16, .2, 0.), 3 * F, .5)
    yield 272, "selo", nave(r, x, .1, .08), .01, -18


def c():
    r = seed(2301); x = st(.45); t = T(.22); put(x, even(glide(pink(len(t)), smooth(t, [(0, 1300), (.06, 2600), (.22, 1200)]), 2.5)) * smooth(t, [(0, 0), (.05, 1), (.22, 0)]), 0, .6)
    for i in range(4): put(x, quill(r, 1500 + 260 * i), .02 + .028 * i, .5, -.6 + .4 * i)
    yield 205, "anel", nave(r, x, .1, .08), .05, -21
    r = seed(2302); h = .2; x = st(.5)                                    # voa para cima em batidas curtas, cada vez mais rápidas
    for at, f, g in ((0, 700, .4), (.075, 950, .55), (.135, 1250, .7), (.18, 1700, 1.)): put(x, beat(r, .10, .025, f, .35, .6, .4, 200 + 40 * at), at, g, .3 * at / .18)
    yield 214, "sobe", nave(r, x, .08, .07), h, -19
    r = seed(2303); d = .64; x = st(.85); G = lambda f: [(0, f), (.2, f), (.42, A4), (d, A4)]
    mais(x, coro(r, d, [(G(Fs4), 1.12, -.7, .8), (G(A4), 1.15, .6, 1.), (G(D5), 1.18, -.2, 1.), (G(Fs5), 1.2, .8, .7)], [(0, "e"), (.2, "e"), (.42, "u"), (d, "u")], [(0, 0), (.03, .9), (.2, 1), (.42, .65), (d, 0)], .2, .6, .006), 0, 1.); put(x, sopro(r, .3, [(0, 0), (.02, 1), (.3, 0)]), 0, 1.)
    yield 218, "feixe", nave(r, x), .025, -17
    r = seed(2304); h = .2; x = st(.75); put(x, beat(r, .2, .09, 380, .2, .3, .8, 120), 0, .6); put(x, beat(r, .42, .07, 900, .6, 1., .6, 160, 1., 1.), h - .07, 1.)   # a asa grande a levanta
    yield 237, "ergue", nave(r, x), h, -16
    r = seed(2305); x = st(1.1)                                           # as duas asas batem palma em volta da carta, e o coro
    put(x, beat(r, .24, .07, 1000, .4, .7, 1., 110, 1.4, 1.), 0, 1., -.7); put(x, beat(r, .24, .07, 1250, .4, .7, 1., 120, 1.4, 1.), 0, 1., .7); put(x, body(T(.35), 120, 90, .02, .09, .002), .066, 1.2)
    mais(x, coro(r, .8, [(D3, .93, -.5, 1.), (A3, .97, .5, 1.), (D4, 1., -.2, 1.), (E4, 1.06, .3, .8), (A4, 1.15, .7, .8), (D5, 1.18, -.7, .7)], [(0, "a"), (.35, "o"), (.8, "u")], [(0, 0), (.015, 1), (.15, .6), (.8, 0)], .14, .6, .003), .062, .42)
    yield 241, "aperta", nave(r, x, .16, .16), .07, -12.5
    r = seed(2306); h = .1; x = st(.35)
    for s in (-1, 1): put(x, barbs(r, T(.12), [(0, .2), (.09, 1), (.12, 0)], 1900 + 500 * s, 6000, 4200), 0, .6, .7 * s)
    put(x, hollow_knock(520, .1, .015), h, 1.); yield 256, "fecha", nave(r, x, .07, .05), h, -19.5
    r = seed(2307); d = .36; t = T(d); n = len(t); f = smooth(t, [(0, 1700), (d, 700)]); x = st(.5); put(x, even(glide(glide(pink(n), f, 13.), f, 8.)) * smooth(t, [(0, 0), (.1, 1), (d, 0)]), 0, 1., -.4)
    yield 265, "volta", nave(r, x), .1, -23.5
    r = seed(2308); x = st(.5); put(x, hollow_knock(700, .12, .014), 0, 1.); put(x, quill(r, 2100), .015, .8)
    mais(x, coro(r, .3, [(A4, 1.14, -.2, 1.), (D5, 1.18, .3, .8)], [(0, "m"), (.05, "e"), (.3, "m")], [(0, 0), (.035, 1), (.3, 0)], .14, .2, .003), 3 * F, .18)
    yield 272, "selo", nave(r, x, .1, .08), 0., -18.5
