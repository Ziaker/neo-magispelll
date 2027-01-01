"""Ilusão Arcana, a Marionete (Coringa do Mago). Tempos em quadros (30 por segundo) vistos na gravação.

  abre 169       a barra estica do meio para os lados (167 a 169) e trava
  fios 173       dois fios caem da barra até as cartas (173 a 178)
  ergue 178      os fios fisgam as duas cartas e puxam para cima (179 a 184)
  balanca 185    as cartas balançam: extremos em 190, 196,5 (barra pende à direita) e 203 (à esquerda), nivela em 208
  torce 210      os fios se torcem (210 a 215), as cartas giram (216 a 228), os fios soltam a torção (229 a 232)
  iguala 233     clarão: a segunda carta mostra o mesmo número
  arrebenta 243  a barra some e os dois fios arrebentam
  queda 250      a carta vermelha pousa em 248; a azul bate em 250 e a onda varre a mesa até 258
"""
from kit import *
import kit
NAMES = {"a": "Marionete de madeira", "b": "Caixinha de música", "c": "Violão"}
F = 1 / 30


# ---------------------------------------------------------------- ferramentas
def lv(x, w=1.):
    """Nível igual para todas as camadas (trecho mais forte de 15 ms) vezes o peso."""
    k = np.ones(720) / 720
    return w * x / (np.sqrt(signal.fftconvolve(x ** 2, k, "same").clip(0).max()) + 1e-12)


def reson(exc, fs, taus, amps):
    """Corpo: cada modo é um ressoador que morre no seu próprio tempo."""
    y = np.zeros(len(exc))
    for f, tau, a in zip(fs, taus, amps):
        if f < SR * .42:
            w = 2 * np.pi * f / SR; q = np.exp(-1 / (tau * SR))
            y += signal.lfilter([a * np.sin(w)], [1, -2 * q * np.cos(w), q * q], exc)
    return y


def pulse(ms):
    n = max(3, int(ms * SR / 1000)); return np.sin(np.pi * np.arange(1, n) / n) ** 2


def blow(r, n, hits, ms=.45, grit=.25):
    """Contatos: (instante, força). Contato curto soa duro, longo soa macio; "grit" é a aspereza da superfície."""
    e = np.zeros(n)
    for at, v in hits:
        p = pulse(ms * r.uniform(.85, 1.2)); add_at(e, p / p.sum() * v, at)
        g = r.standard_normal(int(.005 * SR)) * np.exp(-np.arange(int(.005 * SR)) / SR / .0011); add_at(e, g * .12 * v * grit, at)
    return e


def slips(r, t, rate, amp, jit=.13, spread=.4, ms=.3):
    """Gruda e solta: o atrito escapa muitas vezes por segundo, nunca em intervalos iguais."""
    ph = np.cumsum(np.broadcast_to(rate, len(t))) / SR; e = np.zeros(len(t))
    ks = np.arange(1, int(ph[-1])) ; i = np.searchsorted(ph, ks + r.normal(0, jit, len(ks))).clip(0, len(t) - 1)
    np.add.at(e, i, amp[i] * r.lognormal(0, spread, len(i)) * (r.random(len(i)) > .06))
    return np.convolve(e, pulse(ms), "same")


def space(r, x, wet=.10, tau=.05, lo=250, hi=5000):
    """Sala pequena e seca, um pouco diferente em cada ouvido."""
    x = x if x.ndim == 2 else np.stack([x, x], 1); m = n_of(tau * 5); o = []
    for c in range(2):
        ir = r.standard_normal(m) * np.exp(-np.arange(m) / SR / tau); ir[:int(.005 * SR)] = 0; ir = lp(hp(ir, lo), hi)
        o.append(x[:, c] + wet * signal.fftconvolve(x[:, c], ir / np.sqrt((ir ** 2).sum()))[:len(x)])
    return np.stack(o, 1)


def pan(x, p):
    """p: -1 esquerda, 1 direita."""
    return np.stack([x * np.sqrt((1 - p) / 2 + 1e-9), x * np.sqrt((1 + p) / 2 + 1e-9)], 1) * 1.414


# ---------------------------------------------------------------- a) madeira e barbante
STICK = np.array([1., 1.83, 2.76, 3.9, 5.4, 7.3, 8.9])


def wood(r, f, hits, sec=.3, eta=.016, ms=.45, grit=.35, hollow=0.):
    """Madeira batendo em madeira: modos de uma vareta, perda grande (o agudo morre primeiro), e o oco atrás."""
    n = n_of(sec); e = blow(r, n, hits, ms, grit); fs = f * STICK * r.uniform(.96, 1.04, len(STICK))
    x = reson(e, fs, 1 / (np.pi * fs * eta) + .0008, 1 / (1 + .55 * np.arange(len(fs))))
    if hollow:
        h = f * np.array([.42, .61, .93]); x = lv(x) + hollow * lv(reson(e, h, 7 / (np.pi * h), [1, .7, .5]))
    return fade_out(x, sec * .4)


def bodywood(x, k=1.):
    """O corpo de madeira em volta do atrito: ressonâncias fixas, como numa porta que range."""
    fs = np.array([310, 540, 830, 1270, 1850, 2600, 3700]) * k
    return reson(x, fs, 16 / (np.pi * fs), [.8, 1, 1, .9, .7, .5, .3])


def creak(r, t, rate, env, fs, jit=.05, spread=.28, ms=.35, wander=.07, q=14):
    """Rangido: quase afinado, mas a mão treme; passa pelas ressonâncias fixas da peça."""
    w = sos(r.standard_normal(len(t) + SR), "low", 11)[SR:]; w = 1 + wander * w / w.std()
    fs = np.array(fs, float); x = reson(slips(r, t, rate * w, np.maximum(env, 0), jit, spread, ms), fs, q / (np.pi * fs), np.linspace(1, .45, len(fs)))
    return hp(x, .55 * fs[0], 3)


def twine(r, t, rate, amp, lo=900, hi=5200):
    """Barbante correndo: cada volta do fio raspa na madeira; o tom segue a velocidade."""
    g = slips(r, t, rate, amp, .03, .3, .2); k = np.exp(-np.arange(150) / SR / .0005) * (np.sin(2 * np.pi * 2700 * np.arange(150) / SR) + .5 * r.standard_normal(150))
    x = lv(bp(np.convolve(g, k)[:len(t)], lo, hi)) + .10 * lv(bp(r.standard_normal(len(t)), lo, hi) * amp)
    u = (np.cumsum(rate * .115 * (1 + .25 * (alive(len(t), 30, 1.) - 1))) / SR) % 1; no = np.exp(-u / .16) * (1 - np.exp(-u / .02)); return x * (.30 + 1.5 * no)   # os nos do barbante batem no furo, cada vez mais depressa


def a():
    # a barra corre dentro dela mesma e trava: raspada curta, duas pontas, a cruzeta oca
    r = seed(301); t = T(.5); at = .075
    sl = bodywood(slips(r, t, smooth(t, [(0, 140), (.07, 420), (.5, 420)]), smooth(t, [(0, 0), (.05, .8), (.07, 1), (.078, 0), (.5, 0)]), .25), 1.15)
    x = lv(sl, .38) + late(lv(wood(r, 760, [(0, 1), (.013, .75), (.052, .22), (.078, .1)], .4, hollow=.8)), at, len(t)) + late(lv(wood(r, 1290, [(.004, .8), (.017, .5)], .3, .018), .55), at, len(t))
    yield 169, "abre", space(r, x), at, -17

    # os fios caem: barbante correndo nos furos, cada vez mais rápido, e a ponta bate na mesa
    r = seed(302); t = T(.24); x = 0
    for i, d in enumerate((0, .02)):
        v = smooth(t, [(0, .1), (d + .02, .25), (.165, 1), (.19, .05), (.24, 0)]); e = smooth(t, [(0, 0), (d + .015, .25), (.15, 1), (.172, .5), (.19, 0), (.24, 0)])
        w = twine(r, t, 210 + 760 * v * (1 - .16 * i), e, 1000 + 300 * i, 5600); x = x + pan(lv(w) + .5 * lv(bodywood(w, 1.3 - .2 * i)), -.5 + i) * (1 - .55 * i)
    yield 173, "fios", space(r, x), 0., -21

    # fisga e puxa: dois pinos prendem, o barbante estica gemendo para cima, e os membros do boneco chacoalham ao sair da mesa
    r = seed(303); t = T(.55); n = len(t)
    hook = wood(r, 1120, [(0, 1), (.031, .8)], .2, .02)
    ten = creak(r, t, smooth(t, [(0, 120), (.05, 170), (.16, 430), (.24, 360), (.55, 200)]), smooth(t, [(0, 0), (.02, .3), (.10, 1), (.17, .7), (.25, .08), (.55, 0)]), [900, 1420, 2150, 3100, 4300], .016, .2, .25, .04)
    x = lv(late(hook, 0, n), 1.05) + lv(ten, .5)
    limbs = np.zeros(n)
    for f, d, v in ((1180, .085, .7), (1420, .112, 1.), (960, .147, .9), (1650, .166, .6), (1240, .205, .5)): add_at(limbs, lv(wood(r, f, [(0, 1), (.009, .4)], .16, .022, hollow=.45), v), d)
    yield 178, "ergue", space(r, hp(x + .95 * limbs, 480)), .0, -16.5

    # pendura e balança: o barbante range na barra a cada virada; as juntas batem de leve quando a carta para no extremo
    r = seed(304); t = T(.95); n = len(t); x = np.zeros((n, 2)); q = lambda f: (f - 185) * F
    for (f0, f1, r0, r1, v, k, p) in ((185.5, 190.5, 150, 95, .5, 1.0, 0), (192.3, 197.6, 88, 205, 1., 1.16, -.45), (199.0, 204.2, 190, 92, .95, .82, .45), (205.8, 209.6, 84, 58, .45, .95, 0)):
        u = (t - q(f0)) / (q(f1) - q(f0)); e = np.where((u > 0) & (u < 1), np.sin(np.pi * u.clip(0, 1)) ** .8, 0) * v
        c = creak(r, t, r0 * (r1 / r0) ** u.clip(0, 1), e, np.array([520, 830, 1310, 1990, 2850]) * k, .025, .25, .38, .06); x += pan(c, p)
    x = x / (np.abs(x).max() + 1e-9); x *= 1 / np.sqrt((x ** 2).mean(1).max()) * 2.2
    for f, d, v, p in ((470, 190.2, .5, -.3), (560, 196.6, .95, -.5), (760, 197.5, .45, -.4), (410, 203.2, .95, .5), (640, 204.3, .4, .4), (500, 208.3, .35, 0)):
        h = np.zeros(n); add_at(h, lv(wood(r, f, [(0, 1)], .16, .024, .8, hollow=1.1), v), q(d)); x += pan(h, p) * .9
    yield 185, "balanca", space(r, np.stack([hp(x[:, 0], 330), hp(x[:, 1], 330)], 1)), 0., -20

    # torce e gira: o barbante aperta (range cada vez mais agudo), os braços de pau abrem e matracam com o giro, e a torção solta
    r = seed(305); t = T(.86); q = lambda f: (f - 210) * F
    tight = smooth(t, [(0, 70), (q(215), 170), (q(222), 320), (q(227), 470), (q(229), 350), (q(232.5), 120), (.86, 90)])
    e = smooth(t, [(0, 0), (q(212), .35), (q(216), .6), (q(223), .85), (q(227), 1), (q(230), .5), (q(233), .06), (.86, 0)])
    c = slips(r, t, tight * (1 + .018 * np.sin(2 * np.pi * 6.1 * t) + .012 * np.sin(2 * np.pi * 9.7 * t + 1)), e * alive(len(t), 40, .45), .020, .24, .22)
    c = .8 * reson(c, [980, 1750, 2700, 3800], [.003, .0026, .002, .0014], [.8, 1, .8, .5]); x = hp(lv(c) + .9 * lv(glide(c, smooth(t, [(0, 1500), (q(216), 2000), (q(227), 3900), (q(230), 2700), (.86, 1500)]), 4.)), 300)
    clat = np.zeros(len(t)); ed = [215.2, 217.0, 218.4, 219.6, 220.6, 221.5, 222.4, 223.2, 224.1, 225.0, 226.0, 227.1, 228.5, 230.2]
    for i, f in enumerate(ed): add_at(clat, lv(wood(r, [610, 860, 700, 1010][i % 4] * (1 + .018 * min(i, 10)), [(0, 1), (r.uniform(.008, .014), .5)], .12, .026, hollow=.6), (.35 + .05 * min(i, 10)) * (1 if i < 12 else .6) * r.uniform(.75, 1.1)), q(f) + r.normal(0, .002))
    air_ = glide(pink(len(t)), 500 + 900 * e, 1.4) * e * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(smooth(t, [(0, 4), (q(216), 8), (q(222), 21), (q(227), 18), (.86, 4)])) / SR) ** 2)
    yield 210, "torce", space(r, hp(lv(x, .9) + 1.15 * clat + lv(air_, .12), 420)), 0., -18

    # iguala: dois paus iguais batem juntos, limpos, no mesmo tom (claves na mão em concha)
    r = seed(306); n = n_of(.55); e = blow(r, n, [(0, 1)], .3, .5); e2 = blow(r, n, [(.0, .9), (.055, .12)], .3, .4); x = 0
    for ex, f, p in ((e, 1180, -.35), (e2, 1182.5, .35)):
        fs = f * np.array([1, 2.71, 5.15, 7.9]); k = reson(ex, fs, [.052, .020, .009, .005], [1, .55, .35, .2]); h = np.array([393, 590, 800]) * f / 1180
        x = x + pan(lv(k) + .75 * lv(reson(ex, h, [.065, .042, .026], [1, .8, .5])), p)
    yield 233, "iguala", space(r, x, .16, .07), 0., -15.5

    # arrebenta: as fibras cedem, o barbante estala e a ponta chicoteia; o segundo fio logo depois
    r = seed(307); t = T(.42); n = len(t); x = np.zeros((n, 2)); at = .035
    for i, (d, v, p) in enumerate(((0, 1., -.5), (.041, .8, .5))):
        y = np.zeros(n); pre = (r.random(n) < 900 / SR) * r.lognormal(0, .6, n) * smooth(t, [(0, 0), (.02, .3), (at, 1), (at + .001, 0), (.42, 0)])
        y += lv(bp(pre, 1200, 7000), .35)
        k = np.arange(n_of(.05)) / SR; s = bp(r.standard_normal(len(k)) * np.exp(-k / .0035), 700, 6500); add_at(y, lv(s, 1.), at)
        add_at(y, lv(wood(r, 1450 - 330 * i, [(0, 1)], .1, .03), .6), at)
        w = T(.13); wh = glide(pink(len(w)), smooth(w, [(0, 3600 - 700 * i), (.13, 900)]), 2.6) * smooth(w, [(0, 0), (.02, 1), (.05, .35), (.075, .55), (.13, 0)]); add_at(y, lv(wh, .32), at + .004)
        for d2, v2 in ((.062, .45), (.108, .22)): add_at(y, lv(wood(r, 1250 - 280 * i, [(0, 1)], .09, .03, .3, .8), v2), at + d2 + .009 * i)
        z = np.zeros(n); add_at(z, y, d); x += pan(z * v, p)
    yield 243, "arrebenta", space(r, x), at, -16.5

    # desaba: o boneco da outra mesa cai antes, leve; o nosso bate inteiro na tábua e os membros se espalham com a onda
    r = seed(308); t = T(.72); n = len(t); at = 2 * F; x = np.zeros((n, 2)); y = np.zeros(n)
    add_at(y, lv(wood(r, 690, [(0, 1), (.016, .4)], .2, .022, hollow=.9), .5), 0.); x += pan(y, -.5)
    big = np.zeros(n); ex = blow(r, n_of(.5), [(0, 1), (.007, .5)], 1.5, 1.2); fs = np.array([118, 205, 330, 515, 790, 1180, 1720])
    add_at(big, lv(reson(ex, fs, 9 / (np.pi * fs), [.5, .8, 1, 1, .9, .7, .5]), 1.25), at); add_at(big, lv(wood(r, 480, [(0, 1), (.011, .8), (.024, .4)], .3, .018, .4, .6, hollow=.8), 1.15), at)
    k = T(.05); add_at(big, lv(bp(r.standard_normal(len(k)) * np.exp(-k / .005), 1300, 6000), .55), at)
    x += pan(big, 0)
    for f, d, v, p in ((720, .060, .55, .4), (950, .092, .48, -.3), (610, .135, .42, .2), (1080, .170, .3, -.5), (790, .225, .24, .5), (890, .262, .14, .3), (700, .330, .09, -.2)):
        h = np.zeros(n); add_at(h, lv(wood(r, f * 1.2, [(0, 1), (.012, .35)], .14, .026, hollow=.6), 1.25 * v), at + d); x += pan(h, p)
    yield 250, "queda", space(r, x, .14), at, -12.5


# ---------------------------------------------------------------- b) caixinha de música
def tine(r, f, v=1., tau=.38, sec=None, wobble=.9, tick=1.):
    """Dente do pente de aço: o pino encosta (zunidinho), solta; a viga vibra em 1 e 6,27; a caixinha de madeira responde."""
    sec = sec or min(tau * 4, 1.6); n = n_of(sec + .012); t = np.arange(n) / SR; x = np.zeros(n); on = .010; k = np.maximum(t - on, 0); g = (t >= on) * (1 - np.exp(-k / .0006))
    for q, a, d in ((1, 1, 1), (1.0021, .45, .7), (2.0, .16, .45), (3.01, .09, .3), (6.267, .42, .16), (6.31, .2, .12), (17.55, .12, .03)):
        if f * q < 17000: x += a * np.sin(2 * np.pi * f * q * k + r.uniform(0, 1)) * np.exp(-k / (tau * d)) * g
    buzz = bp(r.standard_normal(n), 2500, 9000) * np.exp(-((t - on) / .0035) ** 2) * (t < on) * .5
    e = blow(r, n, [(on, 1)], .25, .8); box = np.array([430, 690, 1040, 1580, 2450]); x += tick * .55 * np.abs(x).max() * normalize(reson(e, box, 7 / (np.pi * box), [1, .9, .7, .5, .4]))
    return fade_out(normalize(x + buzz * tick * .5, v), sec * .45)


def pawl(r, v=1., k=1.):
    """Um dente da catraca: linguetinha de aço caindo, dentro da caixa."""
    n = n_of(.06); e = blow(r, n, [(0, 1), (.0021, .45)], .18, .8); fs = np.array([1750, 2640, 3900, 5600]) * k * r.uniform(.97, 1.03, 4)
    box = np.array([520, 830, 1210]) ; return normalize(normalize(reson(e, fs, [.006, .0045, .003, .002], [1, .9, .7, .5])) + .8 * normalize(reson(e, box, 6 / (np.pi * box), [1, .8, .7])), v)


def lid(r, f=210, sec=.35, v=1.):
    """Tampa de caixinha: tábua fina e ar preso."""
    e = blow(r, n_of(sec), [(0, 1), (.009, .45)], .9, 1.); fs = f * np.array([1, 1.62, 2.37, 3.5, 4.9, 6.8]); return lv(reson(e, fs, 8 / (np.pi * fs), [.8, 1, .9, .7, .5, .35]), v)


D5, E5, F5, G5, A5, C6, D6, E6, F6, G6, A6, D7 = 587.3, 659.3, 698.5, 784., 880., 1046.5, 1174.7, 1318.5, 1396.9, 1568., 1760., 2349.3


def b():
    # a tampa abre: três dentes de catraca depressa e o trinco, com o pente acordando baixinho
    r = seed(321); t = T(.62); n = len(t); at = .085; x = np.zeros(n)
    for d, v, k in ((0, .4, .9), (.030, .55, 1.), (.055, .7, 1.08)): add_at(x, pawl(r, 1, k) * v, d)
    add_at(x, normalize(pawl(r, 1, .8)) * .6, at); add_at(x, normalize(lid(r, 430, .25)) * 1.1, at)
    for f, v in ((D5, .16), (A5, .13), (D6, .07)): add_at(x, tine(r, f, v, .16, tick=0), at - .008)
    yield 169, "abre", space(r, hp(x, 520), .12), at, -17.5

    # os fios caem: a unha corre pelos dentes do agudo ao grave, acelerando
    r = seed(322); x = np.zeros((n_of(.55), 2)); ns = (D7, A6, F6, D6, A5, F5, D5); d = np.array([0, .038, .072, .101, .125, .145, .162])   # so notas do acorde: soando juntas nao brigam
    for i, (f, a_) in enumerate(zip(ns, d)):
        y = np.zeros(len(x)); add_at(y, tine(r, f, .42 + .07 * i, .075, .34), a_ - .010 if i else 0); x += pan(y, -.5 if i % 2 else .5)
    yield 173, "fios", space(r, x, .1), .010, -21.5

    # fisga e puxa: dois dentes graves beliscados, e a manivela dá um tranco que levanta tudo
    r = seed(323); t = T(.8); n = len(t); x = np.zeros(n); at = .010
    add_at(x, tine(r, D5 / 2, .9, .13), 0); add_at(x, tine(r, A5 / 2, .85, .12), .031)
    for i, d_ in enumerate((.050, .078, .102, .124, .145, .165)): add_at(x, pawl(r, 1, .72 + .06 * i) * (.5 + .06 * i), at + d_)
    for f, d_, v in ((D5, .070, .55), (A5, .112, .65), (D6, .152, .8)): add_at(x, tine(r, f, v, .12), d_)
    sp = bp(slips(r, t, smooth(t, [(0, 90), (.17, 260), (.8, 260)]), smooth(t, [(0, 0), (.05, .5), (.16, 1), (.19, 0), (.8, 0)]), .1, .3, .25), 500, 4200)
    yield 178, "ergue", space(r, x + .4 * normalize(sp), .1), at, -16.5

    # balança: a melodia pende para um lado e para o outro, com o mecanismo girando devagar embaixo
    r = seed(324); t = T(1.25); n = len(t); q = lambda f: (f - 185) * F; x = np.zeros((n, 2))
    for f, d_, v, p, tau in ((A5, 186.2, .55, 0, .17), (D5, 190.2, .6, -.2, .2), (F5, 193.4, .45, -.3, .17), (C6, 196.5, .85, -.6, .22), (A5, 199.8, .5, 0, .17), (F5, 203.1, .85, .6, .22), (A5, 205.7, .4, .3, .15), (D5, 208.4, .5, 0, .14)):
        y = np.zeros(n); add_at(y, tine(r, f, v, tau), q(d_) - .010); x += pan(y, p)
    mec = np.zeros(n); u = 0.
    while u < q(209):  # o regulador: roda dentada irregular, baixinha
        add_at(mec, pawl(r, r.uniform(.5, 1), r.uniform(.5, .62)), u); u += .058 * (1 + .3 * np.sin(2 * np.pi * (u - .2) / .43)) * r.uniform(.85, 1.15)
    x = (x + pan(mec, 0) * .24) * smooth(t, [(0, 1), (.84, 1), (1.08, 0), (1.25, 0)])[:, None]
    yield 185, "balanca", space(r, x[:n_of(1.1)], .12), 0., -19.5

    # dá corda: a catraca dispara até virar um ronco de dentes, a mola geme subindo, e o regulador freia
    r = seed(325); t = T(.9); n = len(t); q = lambda f: (f - 210) * F; x = np.zeros(n)
    rate = smooth(t, [(0, 13), (q(215), 24), (q(220), 46), (q(226.5), 72), (q(229), 42), (q(232.5), 12), (.9, 8)]); vol = smooth(t, [(0, .5), (q(216), .65), (q(226), 1), (q(230), .6), (q(232.6), .25), (q(233.2), 0), (.9, 0)])
    ph = np.cumsum(rate) / SR; kk = 0
    while True:
        i = int(np.searchsorted(ph, kk + r.normal(0, .07)))
        if i >= n: break
        add_at(x, pawl(r, 1, .8 + .55 * ph[i] / ph[-1]) * vol[i] * r.uniform(.75, 1.1), max(i, 0) / SR); kk += 1
    f = smooth(t, [(0, 150), (q(215), 210), (q(227), 560), (q(229), 470), (q(233), 210), (.9, 190)]); e = smooth(t, [(0, 0), (q(213), .3), (q(226), 1), (q(229), .6), (q(233), 0), (.9, 0)])
    st = slips(r, t, f, np.ones(n), .035, .25, .35); gro = sum(a_ * glide(st, np.clip(f * k, 60, 9000), 9.) for k, a_ in ((2.0, 1.), (3.17, .9), (5.3, .8), (8.1, .5))) * e * alive(n, 22, .4)
    run = np.zeros(n)
    for i, (f_, d_) in enumerate(zip((D5, F5, A5, C6, D6, F6, D6, F6, A6, F6, A6), (213, 215.5, 217.6, 219.3, 220.8, 222.1, 223.3, 224.4, 225.4, 226.4, 227.4))): add_at(run, tine(r, f_, .4 + .05 * i, .07, .3, tick=.5), q(d_) - .01)
    yield 210, "torce", space(r, lv(x, 1.) + lv(gro, .55) + lv(run, .65), .1), 0., -18

    # iguala: a mesma nota nos dois dentes, um de cada lado, num toque só: as duas cartas ficaram iguais
    r = seed(326); x = np.zeros((n_of(1.25), 2))
    for d_, v in ((0, 1.),):
        for f, p, u in ((D6, -.45, 0.), (D6 * 1.0005, .45, .004)):
            y = np.zeros(len(x)); add_at(y, tine(r, f, v, .27, 1.05), d_ + u); add_at(y, tine(r, f / 2, v * .55, .2, .8), d_ + u); add_at(y, tine(r, f * 2, v * .22, .14, .5, tick=0), d_ + u); x += pan(y, p)
    x = x[:len(T(.50))] * smooth(T(.50), [(0, 1), (.27, 1), (.50, 0)])[:, None]  # o dente cala quando a tampa fecha
    yield 233, "iguala", space(r, x, .14, .07), .010, -15

    # a mola escapa: estalo, a espiral vibra (o agudo corre na frente do grave) e a corda desenrola perdendo força
    r = seed(327); t = T(.6); n = len(t); x = np.zeros(n); y = np.zeros(n)
    add_at(x, pawl(r, 1, .7) * 1.2, 0); add_at(x, pawl(r, 1, 1.1), .004)
    wob = np.cumsum(smooth(t, [(0, 30), (.25, 16), (.6, 9)])) / SR; bend = np.cumsum(1 + .22 * np.exp(-t / .045) + .035 * np.sin(2 * np.pi * wob) * np.exp(-t / .2)) / SR
    for m in range(3, 40):  # espiral de aço solta: modos que não casam, todos escorregando e balançando juntos
        f = 52 * m ** 1.40 * r.uniform(.992, 1.008)
        if f < 8500: y += np.sin(2 * np.pi * f * bend + r.uniform(0, 1.5)) * np.exp(-t / (.15 / (1 + (f / 1700) ** 1.1))) / (1 + (f / 1800) ** 1.4) * (1 - .5 * np.cos(2 * np.pi * wob + f / 3000))
    y *= 1 - np.exp(-t / .0008)
    u = .02; z = np.zeros(n); g = .016
    while u < .34: add_at(z, pawl(r, r.uniform(.7, 1) * np.exp(-u / .17), 1.15 - u), u); u += g * r.uniform(.8, 1.2); g *= 1.11
    yield 243, "arrebenta", space(r, lv(x, .5) + lv(hp(y, 260), 1.) + lv(z, .2), .1), 0., -16.5

    # a tampa fecha: a outra carta encosta antes; a caixa bate, o trinco pega e o pente inteiro estremece
    r = seed(328); t = T(.85); n = len(t); at = 2 * F; x = np.zeros(n)
    add_at(x, pawl(r, 1, .6) * .5, 0); add_at(x, tine(r, A5, .28, .05, .2), 0)
    add_at(x, .75 * lid(r, 128, .45, 1.) + fit(lid(r, 265, .3, 1.), n_of(.45)), at); jan = np.zeros(n)
    for f in (D5 / 2, A5 / 2, D5, F5, A5, C6, E6, G6): add_at(jan, tine(r, f * r.uniform(.997, 1.003), r.uniform(.6, 1), .085, .4, tick=.3), at + r.uniform(0, .014) - .009)
    lat = np.zeros(n); add_at(lat, pawl(r, 1, .85), at + .062); add_at(lat, pawl(r, .5, 1.05), at + .081)
    yield 250, "queda", space(r, x + lv(jan, .95) + lv(lat, .5), .13), at, -12.5


# ---------------------------------------------------------------- c) violão de nylon
GB = np.array([103, 198, 236, 385, 515, 690, 905, 1180, 1620, 2300])


def gbody(x, w=.9):
    """Caixa do violão: ar, tampo e fundo."""
    y = reson(x, GB, 14 / (np.pi * GB), np.array([.7, 1, .8, .9, .8, .7, .55, .45, .35, .25])); return lv(x) + w * lv(y)


def nylon(r, f, sec, tau=.5, p=.18, bright=1., nail=.5, v=1.):
    """Corda de nylon beliscada. f pode ser curva (a mão escorrega ou a tarraxa gira). Harmônicos altos morrem primeiro; duas polarizações."""
    n = n_of(sec); t = np.arange(n) / SR; f = np.broadcast_to(f, n) if np.ndim(f) == 0 else fit(f, n) + (np.arange(n) >= len(f)) * f[-1]
    ph = 2 * np.pi * np.cumsum(f) / SR; x = np.zeros(n); fm = f.max()
    for h in range(1, int(min(34, 8500 / fm)) + 1):
        a_ = np.abs(np.sin(h * np.pi * p)) / h ** (1.55 - .45 * bright) / (1 + (h * fm / (3600 * bright)) ** 2); d = tau / (1 + .10 * h + (h * fm / 1500) ** 1.5 * .5)
        s = h * np.sqrt(1 + 6e-5 * h * h); q = r.uniform(-.35, .35)
        x += a_ * (np.cos(s * ph + q) * np.exp(-t / d) + .4 * np.cos(s * ph * 1.0011 + q + 1) * np.exp(-t / (1.7 * d)))
    x *= 1 - np.exp(-t / .0009); k = np.exp(-t / .004); fl = bp(r.standard_normal(n), 900, 5200) * k
    return fade_out(v * gbody(normalize(x) + nail * .5 * normalize(fl)), sec * .4)


def squeak(r, t, speed, env):
    """Dedo correndo no bordão: as voltas do fio assobiam conforme a velocidade."""
    f = 500 + 2100 * speed; x = slips(r, t, f * (1 + .10 * (alive(len(t), 60, 1.) - 1)), np.ones(len(t)), .20, .5, .15) ; x = glide(x, f, 3.) + .6 * glide(x, f * 2.02, 3.) + 1.5 * lv(glide(pink(len(t)), f * 1.4, 1.3)) * x.std()
    return x * np.maximum(env, 0) * alive(len(t), 45, .5)


def golpe(r, f=1., sec=.35, ms=1.2, v=1., hard=.6):
    """Mão ou nó do dedo no tampo."""
    e = blow(r, n_of(sec), [(0, 1)], ms, 1.5 * hard); fs = GB * f; return lv(reson(e, fs, 8 / (np.pi * fs), [.6, 1, 1, 1, .9, .8, .7, .6, .45, .35]), v) * np.linspace(1, 0, n_of(sec)) ** .5


d3, a3, d4, f4, g4, a4, c5, d5 = 146.8, 220., 293.7, 349.2, 392., 440., 523.3, 587.3


def c():
    # abre: a mão corre e dá um rasgueado seco, com o nó do dedo no tampo
    r = seed(341); t = T(.6); n = len(t); at = .075; x = np.zeros(n)
    x += lv(squeak(r, t, smooth(t, [(0, .1), (.06, .9), (.6, .9)]), smooth(t, [(0, 0), (.05, 1), (.07, .6), (.08, 0), (.6, 0)])), .35)
    for i, f in enumerate((d4, f4, a4, d5, 698.5)): add_at(x, nylon(r, f, .4, .070, .06, 1.6, 1.8, .45 + .1 * i), at + .007 * i - .014)
    add_at(x, golpe(r, 2.3, .2, .5, .7, 1.2), at)
    yield 169, "abre", space(r, hp(x, 330), .08), at, -17

    # os fios caem: o dedo escorrega pelo bordão abaixo, a nota desce junto
    r = seed(342); t = T(.36); n = len(t); g = smooth(t, [(0, 0), (.05, .12), (.165, 1), (.36, 1)]); f = 392 * 2 ** (-14 * g / 12)
    sp = smooth(t, [(0, .15), (.05, .35), (.14, 1), (.175, .2), (.36, .1)]); x = lv(nylon(r, f, .36, .22, .13, 1.25, .5) * smooth(t, [(0, .8), (.15, 1), (.18, .5), (.30, 0), (.36, 0)]), .75)
    x += lv(squeak(r, t, sp, smooth(t, [(0, 0), (.03, .4), (.14, 1), (.175, .1), (.2, 0), (.36, 0)])), .7)
    yield 173, "fios", space(r, x, .08), 0., -21

    # fisga e puxa: duas cordas arrancadas com força, batem no braço, e a mão sobe martelando
    r = seed(343); t = T(.75); n = len(t); x = np.zeros((n, 2)); up = lambda s, k, a_: s * 2 ** (a_ * smooth(T(k), [(0, 0), (.045, .04), (.15, 1), (.17, 1.02), (.19, 1), (k, 1)]) / 12)
    for s, d, p, v, a_ in ((d3, 0, -.45, 1., 7), (a3, .031, .45, .95, 5)): y = np.zeros(n); add_at(y, hp(nylon(r, up(s, .6, a_), .6, .17, .07, 1.5, 2.2, v), 170), d); add_at(y, golpe(r, 3.0, .1, .25, .8, 2.), d + .005); x += pan(y, p)   # ré-lá sobe para lá-ré
    x = np.stack([hp(x[:, 0], 290), hp(x[:, 1], 290)], 1); h = np.zeros(n); add_at(h, golpe(r, 2.4, .12, .4, .5), .158); add_at(h, nylon(r, d4, .45, .15, .2, 1.1, .3, .6), .158); x += pan(hp(h, 300), 0)
    yield 178, "ergue", space(r, x, .08), 0., -16.5

    # balança: notas beliscadas no meio da corda, redondas e ocas, que se respondem de um lado e do outro; a afinação pende com a barra
    r = seed(344); t = T(1.2); n = len(t); q = lambda f: (f - 185) * F; x = np.zeros((n, 2))
    for f, d, p, v, b_, s in ((a4, 185.8, 0, .55, -.25, .26), (f4, 190.2, -.2, .65, .2, .28), (c5, 195.4, -.55, 1., .7, .36), (g4, 202.0, .55, 1., -.7, .36), (d5, 207.2, 0, .5, 0., .22)):
        y = np.zeros(n); k = T(s + .05); w = f * 2 ** (b_ * smooth(k, [(0, 0), (.09, 1), (.22, .1), (k[-1], 0)]) / 12); add_at(y, nylon(r, w, s + .05, .30, .5, 1.0, .25, v) * smooth(k, [(0, 1), (s - .09, .9), (s, 0), (k[-1], 0)]), q(d)); add_at(y, nylon(r, w * 2, s, .12, .5, .9, .6, v * .42), q(d) + .012); x += pan(y, p)
    yield 185, "balanca", space(r, x, .10), 0., -19.5

    # torce: a tarraxa gira rangendo e a corda sobe, repicada cada vez mais depressa, até folgar na nota certa
    r = seed(345); t = T(.86); n = len(t); q = lambda f: (f - 210) * F
    st = smooth(t, [(0, 0), (q(213), .8), (q(216), 3.), (q(222), 9), (q(227.3), 15), (q(228.5), 15), (q(232), 12), (.86, 12)]); f = 293.7 * 2 ** (st / 12)
    at_ = [210, 212.9, 215.3, 217.3, 219.0, 220.5, 221.8, 223.0, 224.1, 225.2, 226.2, 227.2, 228.3, 229.8]; x = np.zeros(n)
    for i, d in enumerate(at_):
        i0 = int(q(d) * SR); i1 = int(q(at_[i + 1]) * SR) if i + 1 < len(at_) else n; m = min(n - i0, i1 - i0 + 240); y = nylon(r, f[i0:i0 + m], m / SR, .16, .12 + .05 * (i % 2), 1.05 + .02 * i, .7, (.45 + .05 * min(i, 11)) * r.uniform(.9, 1.08))[:m]; y[-240:] *= np.linspace(1, 0, 240) if i + 1 < len(at_) else 1
        if i + 1 == len(at_): y *= smooth(np.arange(m) / SR, [(0, .7), (.07, .25), (.1, 0), (1, 0)])
        x[i0:i0 + m] += y
    e = smooth(t, [(0, 0), (q(211), .8), (q(216), .6), (q(227), 1), (q(229), .3), (q(232), 0), (.86, 0)]); cr = slips(r, t, smooth(t, [(0, 38), (q(216), 62), (q(227), 130), (.86, 60)]), e, .12, .4, .35); fs = np.array([720, 1150, 1780, 2650, 3900])
    yield 210, "torce", space(r, hp(lv(x), 720) + lv(reson(cr, fs, 9 / (np.pi * fs), [.7, 1, 1, .9, .7]), 1.05), .08), 0., -18

    # iguala: duas cordas na mesma nota, juntas, com o harmônico abrindo por cima
    r = seed(346); n = n_of(1.0); x = np.zeros((n, 2))
    for f, p, d in ((d5, -.5, 0), (d5 * 1.0006, .5, .006)):
        y = np.zeros(n); add_at(y, nylon(r, f, .95, .26, .11, 1.5, 1.), d); add_at(y, nylon(r, f / 2, .9, .24, .5, 1.1, .4, .6), d); add_at(y, lv(modal(f * 2, [1., 2.002, 3.005], .22, [1, .35, .15], .8), .32), d + .004); x += pan(y, p)
    x = x[:len(T(.55))] * smooth(T(.55), [(0, 1), (.33, 1), (.55, 0)])[:, None]  # a mão cala a corda antes da palmada
    yield 233, "iguala", space(r, x, .13, .07), .003, -15

    # a corda arrebenta: estalo seco, a nota despenca frouxa e a ponta chicoteia a caixa; a segunda logo depois
    r = seed(347); t = T(.5); n = len(t); x = np.zeros((n, 2))
    for s, d, p, v in ((d5, 0, -.45, 1.), (a4, .045, .45, .55)):
        y = np.zeros(n); k = T(.34); f = s * (.30 + .85 * np.exp(-k / .030)); cl = T(.05); add_at(y, lv(bp(r.standard_normal(len(cl)) * np.exp(-cl / .0022), 1100, 7500), 1.1), 0)
        add_at(y, nylon(r, f, .34, .10, .06, 1.6, 1.) * (1 - .5 * np.sin(2 * np.pi * 27 * k) ** 2), 0); add_at(y, golpe(r, 3.6, .12, .25, .45, 1.8), .052); add_at(y, golpe(r, 4.3, .1, .25, .25, 1.8), .110); y = hp(y, 430)
        z = np.zeros(n); add_at(z, y * v, d); x += pan(z, p)
    yield 243, "arrebenta", space(r, x, .08), 0., -16.5

    # a mão aberta cai no tampo: antes, a ponta do dedo (a outra carta); depois a palma, e as cordas abafadas tremem
    r = seed(348); t = T(.75); n = len(t); at = 2 * F; x = np.zeros(n); add_at(x, golpe(r, 2.0, .15, .6, .5), 0)
    add_at(x, golpe(r, .95, .5, 2.2, 1.3, 1.6), at); add_at(x, golpe(r, 1.45, .3, .8, .8, 1.5), at + .004); k = T(.06); add_at(x, lv(bp(r.standard_normal(len(k)) * np.exp(-k / .010), 600, 3200), 1.), at)
    for i, f in enumerate((d3 / 1.335, d3, a3, d4, f4, a4)): add_at(x, hp(nylon(r, f, .5, .080, .35, 1.3, .5, .55), 200), at + .002 * i)
    yield 250, "queda", space(r, x, .13), at, -12.5
