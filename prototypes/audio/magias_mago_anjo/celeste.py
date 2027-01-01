"""O que os sons do Anjo têm em comum: as vozes da Bênção Eterna e as asas do Reforço Angelical (as duas escolhidas pelo criador), e sinos de igreja."""
import importlib.util
from pathlib import Path
from kit import *
import kit
def _load(n):
    s = importlib.util.spec_from_file_location("cel_" + n[3:], Path(__file__).parent / "spells" / f"{n}.py"); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); return m
V, W = _load("an-n"), _load("an-k")
st, put, sala, fim, coro, sopro = V.st, V.put, V.sala, V.fim, V.coro, V.sopro
beat, barbs, quill = W.beat, W.barbs, W.quill
F = 1 / 30


SINO = [(.5, .34, 1.), (1., .55, .62), (1.19, .62, .55), (1.5, .2, .34), (2., 1., .42), (2.52, .24, .2), (2.66, .3, .2), (3.01, .5, .26),
        (4.17, .42, .17), (5.43, .3, .12), (6.79, .2, .085), (8.21, .13, .06), (9.7, .08, .045)]


def sino(r, nominal, tau, forca=1., sec=None, abafa=None):
    """nominal: a nota que se ouve. forca: badalada forte acende os parciais altos. abafa: a mão segura o bronze nesse instante."""
    f = nominal / 2; sec = sec or min(tau * 3.2, 2.6); t = T(sec); x = np.zeros(len(t))
    for i, (k, a, d) in enumerate(SINO):
        if f * k > 15000: continue
        a = a * (1 if k <= 2 else forca ** (.35 * k ** .7)) * r.uniform(.85, 1.15); q = tau * d
        sp = f * k * r.uniform(.0008, .0022) + .25                      # nenhum sino é redondo: cada parcial são dois, que batem
        x += a * np.exp(-t / q) * (np.sin(2 * np.pi * (f * k - sp / 2) * t + r.uniform(0, 6.28)) + .55 * np.sin(2 * np.pi * (f * k + sp / 2) * t + r.uniform(0, 6.28)))
    for fk in r.uniform(3.2, 13., 14) * max(f, 260):                    # o ferro do badalo no bronze
        if fk < 12500: x += .17 * forca * np.sin(2 * np.pi * fk * t + r.uniform(0, 6.28)) * np.exp(-t / r.uniform(.008, .03))
    x *= 1 - np.exp(-t / .0007)
    c = bp(r.standard_normal(n_of(.05)), 700, 5200) * env_ad(n_of(.05), .0006, .006); add_at(x, normalize(c) * .5 * forca, 0)
    if abafa is not None: x *= np.where(t > abafa, np.exp(-(t - abafa) / .035), 1)
    return fade_edges(normalize(x), .0002, .08)


# boca de ópera: garganta aberta e o brilho de cantor perto de 3000 Hz, que passa por cima da orquestra
V.VOG.update({"A": [(800, 130, 0), (1250, 140, -3), (2750, 200, -2), (3150, 210, -2), (3900, 320, -11)],
              "O": [(520, 110, 0), (930, 130, -3), (2650, 200, -5), (3050, 210, -4), (3900, 320, -15)],
              "E": [(600, 120, 0), (1800, 170, -4), (2700, 200, -3), (3150, 220, -3), (3900, 320, -12)],
              "I": [(380, 100, 0), (2250, 190, -5), (2850, 200, -2), (3300, 220, -3), (4000, 320, -11)],
              "U": [(420, 110, 0), (800, 130, -4), (2600, 200, -11), (3050, 220, -9), (3900, 320, -20)]})
N = lambda m: 440 * 2 ** ((m - 69) / 12)
D2, A2, D3, Fs3, A3, B3, D4, E4, Fs4, G4, A4, B4, Cs5, D5, E5, Fs5, G5, A5, B5, D6, Fs6, A6 = [N(m) for m in (38, 45, 50, 54, 57, 59, 62, 64, 66, 67, 69, 71, 73, 74, 76, 78, 79, 81, 83, 86, 90, 93)]


def mais(dst, y, at, g=1.):
    """Soma um som já em estéreo, medido pela sua parte mais forte."""
    k = int(round(at * SR)); m = min(len(y), len(dst) - k)
    dst[k:k + m] += g * y[:m] / (np.sqrt(signal.fftconvolve((y ** 2).mean(1), np.ones(2400) / 2400, "same").max()) + 1e-9)


def solo(r, d, notas, path, env, tam=1.12, pan=0., vib=2., ar=.05):
    """Um cantor de ópera: a nota desliza de uma para outra e o vibrato é largo. notas: [(s, Hz)]."""
    return coro(r, d, [(notas, tam, pan, 1.)], path, env, ar, vib, .0005)


def notas(seq, d, liga=.035):
    """[(quando, nota)] -> curva que liga uma nota na outra."""
    o = [(0, seq[0][1])]
    for (_, a), (t, b) in zip(seq, seq[1:]): o += [(t, a), (t + liga, b)]
    return o + [(d, seq[-1][1])]


def nave(r, x, wet=.16, tau=.16): return sala(r, x, wet, tau)


def sineta(r, d, f, env, n=26):
    """Sineta de altar: quatro copinhas na mesma mão, sacudidas; nunca batem juntas."""
    x = np.zeros(n_of(d)); at = np.sort(r.uniform(0, d * .8, n)); e = smooth(at, env)
    for a, g in zip(at, e):
        if g > .02: add_at(x, modal(f * r.choice([1., 1.19, 1.5, 1.78]) * r.uniform(.997, 1.003), [1, 2.63, 5.1], .09, [1, .45, .16], sec=.35), a, g * r.uniform(.4, 1.))
    return x


def tubo(f, tau=.5, sec=1.2):
    """Sino tubular de igreja: comprido, limpo, de ataque macio."""
    return modal(f, [.5, 1., 1.5, 2.02, 2.74, 3.6], tau, [.25, 1., .5, .55, .28, .16], sec=sec, damp=.5, hit=.0015)


def timpano(d, f):
    t = T(d); return normalize(body(t, f * 1.5, f * .5, .02, .16, .002) + .5 * body(t, f * 2.3, f, .015, .08, .002) + .25 * bp(noise(len(t)), 200, 1800) * np.exp(-t / .012))
