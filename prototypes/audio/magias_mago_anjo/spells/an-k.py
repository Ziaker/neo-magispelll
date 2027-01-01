"""Reforço Angelical (K do Anjo). Quadros: 195 asas abertas e +1 | 201 batida que decola | 207/214/221 três pulos | 225-231 plana | 231 pousa | 240 recolhe as asas."""
from kit import *
import kit
NAMES = {"a": "Asas de pássaro"}
F = 1 / 30.


def room(r, x, wet, tau):
    """A mesma sala do kit, com um respiro no fim para ela morrer sozinha."""
    return kit.room(r, np.concatenate([fade_edges(x, .0003, .02), silence(.09)]), wet, tau)


# ------------------------------------------------- a: asas de um pássaro pequeno
def barbs(r, t, env, lo, hi, rate=2600.):
    """As barbas das penas se soltando umas das outras: milhares de estalinhos moles, nunca regulares."""
    e = np.maximum(smooth(t, env), 0); n = len(t)
    x = (r.random(n) < rate * e / SR) * r.standard_normal(n) * np.exp(.7 * r.standard_normal(n))
    return normalize(bp(x, lo, hi) + .5 * bp(x, lo * 1.9, min(hi * 1.5, 11000), 1)) * (.3 + .7 * e)


def quill(r, f):
    """O cálamo (a haste oca da pena) encostando na vizinha."""
    return modal(f * r.uniform(.96, 1.04), [1., 2.3, 3.9], .007, [1., .6, .3], sec=.05, hit=.0005)


def beat(r, d, pk, f, edge=.35, rustle=.35, low=.5, lowf=140, clap=0., q=1.5, lo=2300, hi=7000):
    """Uma batida de asa: o bolsão de ar empurrado (oco, macio), a borda das penas tremendo, as barbas roçando, o corpo da asa."""
    t = T(d); n = len(t)
    e = smooth(t, [(0, 0), (pk * .55, .2), (pk, 1), (pk + (d - pk) * .2, .46), (pk + (d - pk) * .5, .14), (d, 0)])
    fc = f * smooth(t, [(0, .5), (pk, 1), (d, .45)])
    tremor = 1 + edge * np.sin(2 * np.pi * np.cumsum(74 * (1 + .25 * (alive(n, 20, 1.) - 1)) * smooth(t, [(0, .7), (pk, 1.15), (d, .6)])) / SR) * alive(n, 30, .6)
    x = (even(glide(pink(n), fc, q)) * tremor + .3 * even(glide(pink(n), fc * 2.4, 2.)) * tremor ** 2) * e
    x += rustle * barbs(r, t, [(0, 0), (pk * .7, .35), (pk + .008, 1), (pk + (d - pk) * .5, .35), (d, 0)], lo, hi) * e ** .5
    k = np.maximum(t - pk + .012, 0)
    x += low * .8 * np.sin(2 * np.pi * np.cumsum(lowf * (1 + 1.1 * np.exp(-k / .02))) / SR) * k / .012 * np.exp(1 - k / .012)
    if clap: add_at(x, noise_burst(r, .06, 650, 2900, .010, attack=.0018, amp=clap), pk - .004)   # as pontas das asas se tocam em cima
    return x


def a():
    r = seed(101); x = silence(.42)            # as penas abrem uma a uma, cada vez mais depressa, até a asa armar
    for i, k in enumerate((0., .046, .084, .113, .137, .156, .170)):
        d = .075 - .004 * i; t = T(d); f = 1250 * 1.17 ** i
        s = even(glide(pink(len(t)), f * smooth(t, [(0, .8), (d, 1.4)]), 4.)) * smooth(t, [(0, 0), (d * .25, 1), (d * .6, .35), (d, 0)])
        s += .6 * barbs(r, t, [(0, .3), (d * .3, 1), (d, 0)], 2200 + 320 * i, 7500, 3600)
        add_at(x, s, k, .42 + .085 * i); add_at(x, quill(r, 1500 + 210 * i), k + .012, .26)
    add_at(x, beat(r, .17, .035, 1500, .3, .5, .35, 210), .155, .8)
    yield 195, "brota", room(r, x, .06, .06), .186, -18

    r = seed(102); x = silence(.62)            # encolhe (puxa o ar), a batida grande, e mais duas curtas indo embora
    t = T(.20); add_at(x, even(glide(pink(len(t)), smooth(t, [(0, 380), (.2, 900)]), 1.8)) * smooth(t, [(0, 0), (.15, .8), (.2, 0)]) * alive(len(t), 30, .4), 0., .15)
    add_at(x, beat(r, .23, .075, 1000, .45, .8, .62, 150, 1.35, 1.0), .095, 1.)
    add_at(x, beat(r, .12, .032, 1150, .35, .6, .5, 190, .5), .250, .50)
    add_at(x, beat(r, .10, .028, 1600, .3, .6, .3, 230, .4), .328, .30)
    yield 201, "decola", room(r, x, .09, .09), .170, -13

    r = seed(103)                              # redonda e oca, quase só ar
    yield 207, "pulo1", room(r, beat(r, .26, .07, 410, .3, .05, .8, 150, 0., 2.8), .06, .07), .07, -18.5
    r = seed(104); x = silence(.28)            # asa dupla: fecha curto, abre cheio
    add_at(x, beat(r, .09, .028, 1900, .1, .7, .1, 200, 0., 2.5), 0., .42); add_at(x, beat(r, .20, .045, 1180, .55, .25, .2, 240, 0., 3.2), .065)
    yield 214, "pulo2", room(r, x, .06, .07), .110, -17.5
    r = seed(105); x = silence(.28)            # a mais leve: as pontas se tocam e três penas estalam
    add_at(x, beat(r, .20, .05, 3000, .25, 1.1, .12, 260, .5, 1.6, 3200, 9000), 0.)
    for i, k in enumerate((.078, .103, .136)): add_at(x, quill(r, 1900 + 360 * i), k, .42 - .08 * i)
    yield 221, "pulo3", room(r, x, .06, .07), .05, -17.5

    r = seed(106); t = T(.34); n = len(t)      # asas paradas: o ar canta fino entre as penas e desce
    e = smooth(t, [(0, 0), (.06, .5), (.13, 1), (.21, .6), (.34, 0)])
    f = smooth(t, [(0, 1650), (.12, 1980), (.34, 960)]) * (1 + .02 * (alive(n, 22, 1.) - 1))
    x = 1.2 * even(glide(glide(pink(n), f, 16.), f, 9.)) + .6 * even(glide(pink(n), f * 1.47, 20.)) + .22 * even(glide(pink(n), f * .42, 1.5)) + .08 * even(barbs(r, t, [(0, .6), (.34, .6)], 3000, 7500))
    yield 228, "plana", room(r, x * e * alive(n, 24, .3), .07, .08), .125, -20.5

    r = seed(107); x = silence(.40)            # freia com um sopro, as garras pegam a borda, o peso assenta
    add_at(x, beat(r, .15, .04, 560, .3, .2, .1), 0., .22)
    for k, f, g in ((.062, 1180, 1.), (.081, 1540, .55), (.117, 1010, .7), (.141, 1820, .32)):
        add_at(x, modal(f, [1., 1.83, 2.9, 4.4], .013, [1., .7, .5, .3], sec=.12, hit=.0008), k, .6 * g)
        add_at(x, noise_burst(r, .05, 1800, 6500, .010, attack=.0015), k + .002, .5 * g)
    add_at(x, hollow_knock(330, .2, .028), .062, .8)
    t = T(.14); add_at(x, barbs(r, t, [(0, .2), (.04, 1), (.14, 0)], 1700, 5000) * smooth(t, [(0, 0), (.04, 1), (.14, 0)]), .17, .28)
    yield 231, "pousa", room(r, x, .08, .07), .068, -16.5

    r = seed(108); x = silence(.40)            # uma asa fecha, depois a outra, e o corpo fofo assenta
    for k, g, f in ((0., .6, 3300), (.062, .8, 2500)):
        t = T(.095); s = even(glide(pink(len(t)), f * smooth(t, [(0, 1), (.095, .3)]), 3.5)) * smooth(t, [(0, 0), (.02, 1), (.055, .35), (.095, 0)])
        add_at(x, s + .8 * barbs(r, t, [(0, .8), (.03, 1), (.095, .1)], 2000, 6500, 3600) * smooth(t, [(0, 0), (.02, 1), (.095, 0)]), k, g)
    add_at(x, beat(r, .14, .025, 400, .1, .10, .5, 230, 0., 3.), .112, 1.15)
    t = T(.11); add_at(x, barbs(r, t, [(0, .1), (.03, 1), (.11, 0)], 1500, 4600, 1500) * smooth(t, [(0, 0), (.03, 1), (.11, 0)]), .215, .25)
    yield 240, "recolhe", room(r, x, .06, .06), .113, -18.5
