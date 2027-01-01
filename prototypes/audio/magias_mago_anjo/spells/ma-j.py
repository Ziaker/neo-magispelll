"""Revelação Forçada (Mago, J). a = pedra, b = vidro, c = sussurro. Sete acontecimentos:
181-187 a carta desce e cresce | 189 parte em lascas | 191-204 quatro runas abrem a roda, sobem e fecham no alvo
206 estrela e círculo | 208-213 a carta sai da mão e vira | 229-237 volta encolhendo | 238 encaixa virada para cima"""
from kit import *
import kit

NAMES = {"a": "Pedra rúnica", "b": "Vidro", "c": "Sussurro"}
CRESCE, QUEBRA, RUNAS, ESTOURA, REVELA, VOLTA, POUSA = 181, 189, 191, 206, 213, 229, 238


# ---------------------------------------------------------------- comum
def T(d): return np.arange(n_of(d)) / SR
def S(d): return np.zeros(n_of(d))


def unit(x): return x / (np.sqrt((x ** 2).sum()) + 1e-12)


def conv(x, ir): return signal.fftconvolve(x, ir)[:len(x)]


def small_room(r, x, wet=.10, tau=.045, hi=5200., pan=0., tail=.10):
    """Sala pequena e seca, um eco diferente em cada ouvido. x mono ou estéreo."""
    x = x if x.ndim == 2 else np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)], 1) * 2 ** .5
    x = np.concatenate([x, np.zeros((n_of(tail), 2))]); o = x.copy(); m = x.mean(1); n = n_of(tau * 6)
    for c in (0, 1):
        ir = r.standard_normal(n) * np.exp(-np.arange(n) / SR / tau); ir[:n_of(.003)] = 0
        o[:, c] += wet * conv(m, unit(lp(hp(ir, 250.), hi)))
    return fade2(o)


def fade2(x, d=.06):
    n = min(n_of(d), len(x) // 3); x = x.copy(); x[-n:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, n)))[:, None]; return x


def pulse(tc):
    """Força do contato: quanto mais duro e leve, mais curto e mais brilhante."""
    n = max(3, int(tc * SR)); return np.sin(np.pi * np.arange(n) / n) ** 1.5 / n * 24


def train(r, n, rate, amp, spread=.8):
    """Microbatidas irregulares: a quantidade por segundo e a força seguem o movimento."""
    return (r.random(n) < np.broadcast_to(rate, n) / SR) * r.lognormal(0, spread, n) * r.choice([-1, 1], n) * amp


def wobble(r, n, f, d):
    """Irregularidade lenta, sem repetição."""
    x = lp(r.standard_normal(n + SR), f)[SR:]; return 1 + d * np.clip(x / x.std(), -2.2, 2.2) / 2.2


# ---------------------------------------------------------------- pedra
def rock(r, f, tau, n=16, span=7., sec=None):
    """Um bloco de pedra: muitos modos desafinados e apertados, que morrem depressa, os agudos antes."""
    t = np.arange(n_of(sec or tau * 7)) / SR; x = np.zeros(len(t))
    ra = np.concatenate([[1.], np.sort(np.exp(r.uniform(np.log(1.25), np.log(span), n - 1)))])
    for k in ra:
        if f * k < 15000: x += r.uniform(.5, 1.) * k ** -.35 * np.sin(2 * np.pi * f * k * t + r.uniform(0, 6.28)) * np.exp(-t * k ** .75 / tau)
    return unit(x)


def knock(r, d, f, tau, tc=.0005, again=((.011, .3), (.019, .16)), grit=.35):
    """Pedra batendo em pedra: o contato, dois retoques que a mão não controla e o pó esmagado no meio."""
    x = S(d); e = S(d); add_at(e, pulse(tc), 0.)
    for at, g in again: add_at(e, pulse(tc * .7), at * r.uniform(.8, 1.25), g)
    x = conv(e, rock(r, f, tau)) + .5 * conv(e, rock(r, f * 1.9, tau * .5))
    k = S(d); m = n_of(.05); k[:m] = train(r, m, 5000, np.exp(-np.arange(m) / SR / .012), .9)
    g = conv(k, rock(r, 1700, .004, 12, 5.)); return normalize(x) + grit * normalize(g)


def scrape(r, t, rate, amp, size, stick=.5, slow=22., rocks=((240, .030), (420, .020), (760, .012), (1450, .007), (2700, .004)), bed=.5):
    """Pedra arrastando em pedra: grãos presos entre as duas faces acordam o corpo delas. size 0 = bloco grande, 1 = seixo."""
    n = len(t); k = np.linspace(0, 1, len(rocks)); e = train(r, n, rate, np.maximum(amp, 0), .9)
    grip = np.maximum(wobble(r, n, slow, stick * 1.4), .05) * wobble(r, n, 90, stick)
    x = np.zeros(n)
    for (f, tau), c in zip(rocks, k):
        w = .16 + np.exp(-((np.broadcast_to(size, n) - c) / .24) ** 2)
        dust = bp(r.standard_normal(n), f * .8, f * 2.4); dust *= .22 * np.maximum(amp, 0) / dust.std()
        x += conv((e * 7 + dust * bed) * grip * w, rock(r, f, tau, 12, 4.5))
    return normalize(x)


def chunks(r, d, hits, tc=.0004):
    """Cacos caindo: cada um tem o seu tamanho, quica uma vez e para. hits: (instante, tom, força)."""
    x = S(d)
    for at, f, g in hits:
        y = conv(np.concatenate([pulse(tc * (900 / f) ** .4), np.zeros(n_of(.09))]), rock(r, f, .020 * (900 / f) ** .5, 12, 5.))
        add_at(x, normalize(y), at, g); add_at(x, normalize(y), at + r.uniform(.028, .05), g * .28)
    return x


def a():
    r = seed(101); d = .36; t = T(d)          # laje arrastada para perto: acelera e trava
    v = smooth(t, [(0, .0), (.06, .35), (.15, .75), (.205, 1.), (.235, .12), (.30, .03), (d, 0)])
    x = scrape(r, t, 500 + 2600 * v, v, smooth(t, [(0, .42), (.2, .12), (d, .1)]), .55, 26) * .8
    x += .5 * np.roll(knock(r, d, 300, .022, .0011, grit=.2), n_of(.212)) * (t > .21)
    yield CRESCE, "cresce", small_room(r, x), 0., -19

    r = seed(102); d = .78                      # a laje racha: estalo seco, corpo que cede, cacos cada vez menores
    x = .9 * knock(r, d, 520, .034, .00035, ((.009, .6), (.022, .45), (.041, .3)), .9)
    t = T(d); x += .8 * body(t, 105, 120, .012, .05, .001)
    k = train(r, len(t), 2600 * np.exp(-t / .05), np.exp(-t / .045), 1.); x += .75 * normalize(conv(k, rock(r, 1250, .007, 14, 6.)))
    hits = [(.065, 620, .5), (.098, 940, .42), (.128, 760, .40), (.172, 1250, .33), (.205, 1000, .26), (.262, 1600, .24), (.318, 1350, .17), (.395, 2100, .14), (.47, 1800, .08)]
    x += chunks(r, d, hits); yield QUEBRA, "quebra", small_room(r, x), .004, -15.5

    r = seed(32103); d = .56; t = T(d)          # quatro rodas de pedra girando uma na outra; a roda fecha, gira mais rápido e encaixa
    x = np.zeros(len(t)); turn = 2 * np.pi * np.cumsum(smooth(t, [(0, 4.), (.25, 6.5), (.42, 15.), (d, 15.)])) / SR
    v = smooth(t, [(0, 0), (.05, .7), (.20, .85), (.35, 1.), (.392, .30), (.42, 0), (d, 0)])
    for i in range(4):                          # cada pedra passa por perto na sua vez
        near = .12 + .88 * (.5 + .5 * np.cos(turn - i * np.pi / 2)) ** 2
        x += scrape(r, t, 110 + 420 * v, v * near ** 1.5, .15 + .07 * i + .25 * v, .16, 40, ((270 + 55 * i, .046), (500 + 85 * i, .032), (900 + 130 * i, .018), (1700, .007)), .12) * .72
    for i, at in enumerate((.392, .412, .429, .444)):
        add_at(x, knock(r, .14, (640, 830, 730, 1010)[i], .024, .0005, ((.009, .15),), .15), at, (.85, .95, 1.05, 1.25)[i])
    p = np.stack([1 - .25 * smooth(t, [(0, 0), (.4, 1), (d, 1)]), np.ones(len(t))], 1)
    yield RUNAS, "runas", small_room(r, x[:, None] * p), 0., -17.5

    r = seed(104); d = .95; t = T(d)          # o selo bate: golpe pesado, e a rachadura corre para fora com o círculo
    x = 1.0 * knock(r, d, 330, .050, .0006, ((.014, .4), (.027, .25)), .7) + .42 * body(t, 105, 150, .016, .05, .001)
    x += .75 * knock(r, d, 690, .040, .0004, ((.006, .5),), .3)
    run = np.exp(-t / .085) * np.minimum(t / .004, 1) + .35 * smooth(t, [(0, 0), (.05, 1), (.17, .8), (.30, .0), (d, 0)])
    x += 1.1 * normalize(sum(conv(train(r, len(t), 1300 * run, run * np.exp(-((t - c) / .075) ** 2) + .03 * run, 1.1), rock(r, f, .008, 14, 5.)) for c, f in ((.02, 1000), (.10, 1700), (.19, 2700))))
    x += chunks(r, d, [(.25, 900, .16), (.33, 1400, .12), (.45, 1900, .07)])
    yield ESTOURA, "estoura", small_room(r, x, .13, .06, pan=.15), .003, -12.5

    r = seed(105); d = .86; L = .165; t = T(d)  # a porta de pedra cede: geme, desliza, topa; escorre areia
    v = smooth(t, [(0, 0), (.05, .45), (.12, 1), (L, .9), (L + .03, .08), (.30, 0), (d, 0)])
    x = scrape(r, t, 180 + 800 * v, v, .1 + .15 * v, .9, 30, ((150, .045), (265, .034), (470, .022), (900, .010), (1900, .005)))
    slip = train(r, len(t), 1, 0.); ph = np.floor(np.cumsum(smooth(t, [(0, 38), (.08, 85), (L, 120), (d, 60)]) * wobble(r, len(t), 30, .5)) / SR)   # o gemido: presa, solta, presa
    k = np.diff(ph, prepend=0) > 0; slip[k] = r.uniform(.5, 1., k.sum()); slip *= v
    groan = sum(normalize(glide(conv(slip, rock(r, f, .012, 12, 6.)), smooth(t, [(0, a), (L, b), (d, b)]), 5.)) * g for f, a, b, g in ((420, 380, 780, 1.), (900, 950, 1700, .6)))
    x = .75 * x + .9 * groan
    hit = knock(r, d - L, 470, .038, .0009, ((.045, .4), (.085, .12)), .35) + .3 * body(T(d - L), 130, 60, .02, .05, .002); add_at(x, hit, L, 1.15)
    sand = smooth(t, [(0, 0), (L + .02, 0), (L + .09, 1), (.45, .45), (.72, 0), (d, 0)])
    x += .24 * normalize(conv(train(r, len(t), 1100 * sand, sand, .8), rock(r, 2300, .0025, 10, 3.)))
    yield REVELA, "revela", small_room(r, x, .14, .06), L, -16.5

    r = seed(14106); d = .36; t = T(d)          # a pedra, agora pequena, desliza de volta
    v = smooth(t, [(0, 0), (.06, .5), (.15, 1), (.24, .6), (.295, .25), (d, 0)])
    x = scrape(r, t, 260 + 700 * v, v, smooth(t, [(0, .05), (.3, .7), (d, .8)]), .3, 14, ((980, .012), (1450, .010), (2150, .007), (3200, .004)), .2)
    yield VOLTA, "volta", small_room(r, np.tanh(3. * x), pan=.1), 0., -22   # nenhum grão solto salta do arrasto

    r = seed(107); d = .34                      # encaixa no lugar: a quina, depois a face inteira
    x = S(d); add_at(x, knock(r, .2, 1500, .012, .0004, ((.01, .1),), .2), 0., .6); add_at(x, knock(r, .28, 640, .028, .0008, ((.05, .07),), .3), .036, 1.)
    add_at(x, body(T(.2), 190, 60, .01, .025, .001), .036, .3)
    yield POUSA, "pousa", small_room(r, x, .12, .05, pan=.1), .03, -17


# ---------------------------------------------------------------- vidro
def glass(r, f, tau, n=9, span=6., pair=1., sec=None):
    """Um pedaço de vidro: poucos modos limpos e desafinados, o agudo dura quase tanto quanto o grave; cada modo é um par que bate."""
    t = np.arange(n_of(sec or min(tau * 7, 1.))) / SR; x = np.zeros(len(t))
    ra = np.concatenate([[1.], np.sort(np.exp(r.uniform(np.log(1.35), np.log(span), n - 1)))])
    for k in ra:
        for g, df in ((1., 0.), (.6, r.uniform(2, 9) * pair)):
            if f * k < 15500: x += g * r.uniform(.45, 1.) * k ** -.5 * np.sin(2 * np.pi * (f * k + df) * t + r.uniform(0, 6.28)) * np.exp(-t * k ** .45 / tau)
    return unit(x)


GOBLET = [1., 2.32, 4.25, 6.63, 9.38]           # taça de cristal


def clink(r, d, f, tau, tc=.00018, again=(.007, .3)):
    e = S(d); add_at(e, pulse(tc), 0.); add_at(e, pulse(tc), again[0], again[1]); return normalize(conv(e, glass(r, f, tau)))


def sing(r, t, f, env, rough=.35, skin=.25):
    """Borda de vidro cantando: o dedo prende e solta a cada volta, então o tom treme, sopra e nunca fica liso."""
    n = len(t); f = np.broadcast_to(f, n) * (1 + .006 * (wobble(r, n, 9, 1.) - 1) + .004 * (wobble(r, n, 60, 1.) - 1)); ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(a * np.sin(k * ph + 1.3 * k) * wobble(r, n, 25, rough) for k, a in ((1, 1.), (1.007, .6), (2.32, .55), (2.335, .3), (4.25, .22), (6.63, .08)))
    b = glide(pink(n), f * 2.32, 14.) + .6 * glide(pink(n), f * 4.25, 10.) + .25 * bp(r.standard_normal(n), 3500, 9000)
    return (x / 1.1 + skin * b / b.std()) * np.maximum(env, 0)


def squeak(r, t, f, env, grip=.5):
    """Dedo molhado no vidro: prende e solta centenas de vezes por segundo, com falhas, e a placa inteira responde."""
    n = len(t); f = f * (1 + .030 * (wobble(r, n, 22, 1.) - 1) + .008 * (wobble(r, n, 160, 1.) - 1)); ph = np.cumsum(f) / SR
    k = np.diff(np.floor(ph), prepend=0) > 0; e = np.zeros(n); e[k] = r.uniform(.55, 1., k.sum())
    e = lp(e, 5200, 1) * np.maximum(wobble(r, n, 45, grip * 1.5), 0) + .012 * r.standard_normal(n)
    x = .4 * conv(e, glass(r, 870, .006, 14, 7.)) + .55 * bp(e, 700, 3600, 1) + .2 * conv(e, glass(r, 1900, .012, 10, 4.))
    return normalize(x * np.maximum(env, 0))


def shards(r, d, hits):
    x = S(d)
    for at, f, tau, g in hits: add_at(x, clink(r, min(.35, tau * 7), f, tau, .00015, (r.uniform(.02, .045), .3)), at, g)
    return x


def b():
    r = seed(201); d = .36; t = T(d)          # a vidraça verga: range fino que sobe, com estalinhos de trinca
    v = smooth(t, [(0, 0), (.05, .35), (.15, .7), (.215, 1.), (.25, .1), (d, 0)])
    k = r.random(len(t)) < smooth(t, [(0, 70), (.1, 130), (.215, 330), (d, 300)]) * wobble(r, len(t), 50, .55) / SR   # trincas em horas e tamanhos desiguais
    e = S(d); e[k] = r.lognormal(0, .6, k.sum()); e = conv(e * v, pulse(.00022))
    x = normalize(conv(e, glass(r, 1180, .016, 10, 4.))) + .6 * normalize(conv(e, glass(r, 2350, .012, 10, 3.))) + .3 * normalize(conv(e, glass(r, 560, .010, 6, 2.5)))
    x += .05 * normalize(bp(r.standard_normal(len(t)), 1500, 6000)) * v
    yield CRESCE, "cresce", small_room(r, x), 0., -21

    r = seed(202); d = .80; t = T(d)          # a vidraça quebra: pancada na placa, estilhaço, cacos que tilintam até parar
    k = train(r, len(t), 6500 * np.exp(-t / .045), np.exp(-t / .05), 1.)
    x = 1.0 * normalize(conv(k, glass(r, 2100, .012, 16, 6.))) + .7 * normalize(conv(k, glass(r, 980, .020, 12, 5.)))
    e = S(d); add_at(e, pulse(.0006), 0.); x += .8 * normalize(conv(e, glass(r, 430, .035, 14, 9.))) + .4 * body(t, 170, 120, .01, .03, .001)
    at = .04 + np.cumsum(r.exponential(1., 14) * np.linspace(.018, .060, 14)); f = r.uniform(1500, 4400, 14) * np.linspace(.8, 1.3, 14)
    x = normalize(x) + shards(r, d, [(q, w, r.uniform(.020, .050), .62 * np.exp(-q / .30) * r.uniform(.45, 1.)) for q, w in zip(at, f) if q < .52])
    yield QUEBRA, "quebra", small_room(r, x), .004, -16

    r = seed(203); d = .58; t = T(d)          # quatro discos de vidro cantam, um depois do outro, e a roda aperta
    turn = 2 * np.pi * np.cumsum(smooth(t, [(0, 4.), (.25, 6.5), (.42, 15.), (d, 15.)])) / SR; up = smooth(t, [(0, .944), (.2, 1.), (.42, 1.189), (d, 1.189)])
    v = smooth(t, [(0, 0), (.08, .5), (.22, .6), (.38, 1.), (.43, .25), (.50, .0), (d, 0)]); x = np.zeros((len(t), 2))
    for i, f in enumerate((587, 740, 880, 1175)):   # afinados entre si; a roda aperta e sobe até a nota do cristal
        near = .22 + .78 * (.5 + .5 * np.cos(turn - i * np.pi / 2)) ** 2; side = .5 + .28 * np.sin(turn - i * np.pi / 2)
        y = sing(r, t, f * up, v * near, .45, .15) * (1.1 - .15 * i); x += np.stack([y * (1 - side), y * side], 1)
    x = x / np.abs(x).max() * .8
    for i, q in enumerate((.392, .412, .429, .444)):
        y = S(d); add_at(y, clink(r, .13, (1710, 2140, 1930, 2620)[i], .022, .0002, (.01, .12)), q, (.45, .5, .55, .65)[i]); x += y[:, None] * [.85, 1.]
    yield RUNAS, "runas", small_room(r, x), 0., -18.5

    r = seed(204); d = 1.05; t = T(d)         # cristal batido com força: o anel se abre com o círculo
    e = S(d); add_at(e, pulse(.0003), 0.); add_at(e, pulse(.0002), .009, .35)
    x = np.zeros(len(t))
    for f, g, tau in ((587, 1., .145), (1.187 * 587, .5, .11)):
        for i, k in enumerate(GOBLET):
            for df, q in ((0, 1.), (5.3 + 2 * i, .7)): x += g * q * (.75, 1., .7, .45, .22)[i] * np.sin(2 * np.pi * (f * k + df) * t + i) * np.exp(-t / tau * (1 + .22 * i))
    x = normalize(x * (1 - np.exp(-t / .0004))) + .8 * normalize(conv(e, glass(r, 1350, .040, 18, 7.))) + .55 * body(t, 150, 190, .012, .05, .001)
    ray = np.exp(-t / .03) + .30 * smooth(t, [(0, 0), (.05, 1), (.17, .7), (.3, 0), (d, 0)])
    x += .6 * normalize(conv(train(r, len(t), 3500 * ray, ray, 1.), glass(r, 2500, .010, 14, 5.)))
    yield ESTOURA, "estoura", small_room(r, x, .12, .06, 7000., .15), .003, -13

    r = seed(205); d = .74; L = .165; t = T(d)  # a mão limpa o vidro embaçado: um guincho de dedo e, no fim, o toque limpo
    v = smooth(t, [(0, 0), (.03, .6), (.07, .45), (.12, 1), (L - .01, .8), (L + .012, 0), (d, 0)])
    x = 1.0 * squeak(r, t, smooth(t, [(0, 480), (.06, 760), (.085, 640), (L, 1180), (d, 1180)]), v, .45)
    x += .10 * normalize(bp(r.standard_normal(len(t)), 1500, 7000) * v)
    m = fade_out(modal(939, [1., 2.32], .07, [.6, .5], sec=.5, damp=.25), .25); add_at(x, normalize(fade_out(modal(932, [1., 2.32, 4.25], .075, [1., .8, .45], sec=d - L, damp=.25), .3) + .7 * fit(m, n_of(d - L))), L + .004, .85)
    add_at(x, clink(r, .25, 1500, .030, .0004), L + .004, .75)
    yield REVELA, "revela", small_room(r, x, .12, .05), L, -17

    r = seed(206); d = .36; t = T(d)          # uma bola de vidro rola de volta, cada vez mais longe
    v = smooth(t, [(0, 0), (.05, .7), (.13, 1), (.25, .5), (d, 0)]); rot = 1 + .62 * np.sin(2 * np.pi * np.cumsum(smooth(t, [(0, 11), (.2, 24), (d, 20)])) / SR)
    k = train(r, len(t), 1900, v * rot, .7); far = smooth(t, [(0, 0), (.3, 1), (d, 1)])
    x = conv(k * (1 - far), glass(r, 720, .010, 12, 6.)) + conv(k * (.25 + far), glass(r, 1480, .008, 12, 4.)) + .5 * conv(k, glass(r, 330, .012, 8, 3.))
    yield VOLTA, "volta", small_room(r, x, pan=.1), 0., -23

    r = seed(207); d = .36                      # copo pousado na mesa: fundo grosso, curto, e a borda responde
    e = S(d); add_at(e, pulse(.0009), 0.); add_at(e, pulse(.0007), .034, .45); t = T(d)
    x = normalize(conv(e, glass(r, 690, .020, 12, 5.))) + .55 * body(t, 210, 120, .008, .03, .001)
    add_at(x, normalize(modal(2210, GOBLET[:3], .035, sec=.3)), .002, .15)
    yield POUSA, "pousa", small_room(r, x, .1, .04, pan=.1), .003, -18


# ---------------------------------------------------------------- sussurro
VOG = dict(a=(880, 1420, 2700, 3900), E=(700, 1900, 2750, 3900), i=(420, 2350, 3100, 4000), o=(560, 980, 2650, 3700), u=(430, 820, 2500, 3600), x=(620, 1500, 2600, 3700), l=(430, 1250, 2800, 3900))


def mouth(r, t, path, env, size=1., breathy=.16, tight=1.):
    """Voz sem corda vocal: sopro turbulento que passa pela boca. path: (instante, vogal). size < 1 = boca menor."""
    n = len(t); src = r.standard_normal(n); src = src + .9 * lp(src, 900); g = (1., .95, .55, .34); w = (150, 190, 300, 420); x = np.zeros(n)
    for k in range(4):
        f = smooth(t, [(a, VOG[v][k] / size) for a, v in path]) * (1 + .012 * (wobble(r, n, 14, 1.) - 1))
        y = glide(src, f, f / w[k] / size * .9 * tight); y = glide(y, f, f / w[k] * .6) if k < 2 else y; x += (-1) ** k * g[k] * y / (y.std() + 1e-9)
    x += breathy * hp(src, 2500) / src.std()
    return x * np.maximum(env, 0) * wobble(r, n, 32, .28)


def teeth(r, t, f0, f1, env, q=1.5):
    """S, CH, F: o ar raspando nos dentes ou nos lábios."""
    n = len(t); f = np.interp(t, [0, t[-1]], [f0, f1]); x = glide(r.standard_normal(n), f, q * 1.4) + .5 * glide(r.standard_normal(n), f * 1.75, 2.)
    return x / x.std() * np.maximum(env, 0) * wobble(r, n, 45, .3)


def pop(r, d, at, lo, hi, dec=.006, puff=0.):
    """P, T, K: a boca fechada solta o ar de uma vez."""
    x = S(d); m = n_of(.06); k = np.arange(m) / SR; y = bp(r.standard_normal(m), lo, hi); y = y / y.std() * np.exp(-k / dec) * (1 - np.exp(-k / .0006))
    if puff: z = lp(r.standard_normal(m), 420); y += puff * z / z.std() * np.exp(-k / .018) * (1 - np.exp(-k / .003))
    add_at(x, y, at); return x


def blip(t, a, pk, b): return smooth(t, [(min(0, a - .01), 0), (a, 0), (pk, 1), (b, 0), (max(t[-1], b + .01), 0)])


def c():
    r = seed(301); d = .36; t = T(d)          # puxa o ar entre os dentes
    v = smooth(t, [(0, 0), (.06, .25), (.15, .6), (.225, 1), (.25, .25), (.275, 0), (d, 0)])
    x = mouth(r, t, [(0, "u"), (.12, "x"), (.23, "i"), (d, "i")], v, 1., .1, 1.3) + .55 * teeth(r, t, 2600, 4600, v ** 1.5, 1.2)
    yield CRESCE, "cresce", small_room(r, x, .06, .03), 0., -21

    r = seed(302); d = .56; t = T(d)          # "KTCHA": a palavra estoura e se espalha em pedacinhos
    x = 3.6 * pop(r, d, .0, 1200, 3600, .012, .6) + 2.4 * pop(r, d, .024, 2800, 7500, .006)
    x += 1.5 * teeth(r, t, 3500, 2500, blip(t, .018, .034, .13)) + .62 * mouth(r, t, [(0, "E"), (.1, "a"), (d, "x")], blip(t, .06, .085, .21))
    for at, lo, hi, vog, g in ((.175, 2400, 6000, "i", .75), (.245, 1200, 3000, "a", .55), (.325, 2600, 6500, "u", .34)):   # tchi, ka, tu: restos da palavra
        x += g * (1.3 * pop(r, d, at, lo, hi, .009) + .9 * mouth(r, t, [(0, vog), (d, vog)], blip(t, at + .004, at + .024, at + .075), .85, .25))
    yield QUEBRA, "quebra", small_room(r, x, .08, .035), .003, -16

    r = seed(303); d = .56; t = T(d); x = np.zeros((len(t), 2))   # quatro bocas em roda cochicham, cada vez mais juntas e mais perto
    turn = 2 * np.pi * np.cumsum(smooth(t, [(0, 4.), (.25, 6.5), (.42, 15.), (d, 15.)])) / SR
    v = smooth(t, [(0, .0), (.03, .6), (.22, .7), (.40, 1), (.46, .8), (.50, 0), (d, 0)])
    ditas = [(0., 0, "s", "i"), (.082, 1, "t", "a"), (.160, 2, "x", "o"), (.228, 3, "k", "E"), (.288, 0, "s", "u"), (.338, 1, "t", "i"), (.382, 2, "x", "a"), (.418, 3, "k", "i")]
    for j, (at, i, con, vog) in enumerate(ditas):
        e = .125 - .008 * j; y = np.zeros(len(t))
        if con in "sx": y += 1.0 * teeth(r, t, *((5400, 4900) if con == "s" else (3000, 2600)), blip(t, at, at + e * .2, at + e * .55)); o = at + e * .35
        else: y += 2.6 * pop(r, d, at, *((2600, 6500) if con == "t" else (1300, 3200)), .007); o = at + .010
        y += 1.0 * mouth(r, t, [(0, "x"), (o, "x"), (o + e * .3, vog), (d, vog)], blip(t, o, o + e * .28, at + e), (1.12, .90, 1.02, .82)[i], .08, 1.15)
        side = .5 + .38 * np.sin(turn - i * np.pi / 2); x += (y * v)[:, None] * np.stack([1 - side, side], 1)
    yield RUNAS, "runas", small_room(r, x, .07, .03), 0., -18

    r = seed(304); d = .72; t = T(d)          # "PÁH!": todo o ar de uma vez, de boca aberta
    v = smooth(t, [(0, 0), (.006, .7), (.03, 1), (.08, .8), (.15, .36), (.26, .10), (.42, 0), (d, 0)])
    x = 1.9 * mouth(r, t, [(0, "o"), (.035, "a"), (.18, "a"), (d, "x")], v, .95, .2) + .7 * mouth(r, t, [(0, "a"), (d, "o")], np.roll(v, 480) * (t > .01), 1.18, .1)
    x += 2.6 * pop(r, d, 0., 500, 2600, .009, 1.6); x += .5 * teeth(r, t, 2400, 1500, blip(t, .0, .02, .2), .8)
    yield ESTOURA, "estoura", small_room(r, x, .12, .05, pan=.1), .012, -12.5

    r = seed(305); d = .70; L = .165; t = T(d)  # "re-VE-la", dito no ouvido
    x = .85 * mouth(r, t, [(0, "x"), (.05, "E"), (d, "E")], blip(t, 0, .05, .125), 1., .12)
    x += .30 * teeth(r, t, 3400, 3800, blip(t, .09, .135, .175), .7)
    x += 1.45 * mouth(r, t, [(0, "E"), (L - .01, "x"), (L + .03, "E"), (L + .11, "E"), (L + .165, "l"), (L + .20, "l"), (L + .245, "a"), (d, "a")],
                     smooth(t, [(0, 0), (L - .02, 0), (L + .025, 1), (L + .10, .8), (L + .165, .22), (L + .20, .22), (L + .25, .58), (L + .31, .3), (L + .42, 0), (d, 0)]), 1., .10)
    yield REVELA, "revela", small_room(r, x, .05, .025), L, -16

    r = seed(306); d = .38; t = T(d)          # sopra a carta de volta, lábios em bico
    v = smooth(t, [(0, 0), (.05, .6), (.13, 1), (.24, .55), (.30, .2), (d, 0)])
    x = .6 * lp(teeth(r, t, 1500, 3000, v, .8), 5500.); w = glide(r.standard_normal(len(t)), smooth(t, [(0, 950), (.13, 1250), (d, 2100)]), 14.); x += 1.15 * w / w.std() * v * wobble(r, len(t), 40, .4)
    yield VOLTA, "volta", small_room(r, x, .08, .04, pan=.1), 0., -22

    r = seed(307); d = .46; t = T(d)          # solta o ar, aliviado: "ahh"
    v = smooth(t, [(0, 0), (.02, .8), (.05, 1), (.11, .5), (.18, .12), (.28, 0), (d, 0)])   # acaba antes do som do proprio jogo, no 244
    x = mouth(r, t, [(0, "a"), (.05, "a"), (.18, "o"), (d, "u")], v, 1.25, .05, .8)
    yield POUSA, "pousa", small_room(r, x, .07, .035), .025, -18.5
