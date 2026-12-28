"""Rajada Reveladora, tres ideias. A maquina de animar, medir e exportar e a de magias.py, lida sem alterar.
J a magia fazendo de arma; B1 a B3 as balas (z = ponto do caminho); C1 a C3 as descartadas; T1 a T3 os alvos (r = giro em
volta do eixo em pe, y = salto, x = tranco); H1 a H3 o furo que se abre (sx). Os tiros caem nos do gesto dele."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))
TIROS = (.45, .72, .99)
f = lambda v: "%.3f" % v


def coice():
    out = "0 y 0 r 0 sx 1 | .16 y -.06 sx .97"
    for a in TIROS:
        out += " | %s y .05 r -4 sx 1 | %s y -.55 r 11 sx 1.04 sai" % (f(a), f(a + .05))
    return out + " | 1.30 y 0 r 0 sx 1"


def bala(a, passos):
    out = "0 z 0 sx 0 | %s sx 0 | %s z 0 sx 1 lin" % (f(a - .01), f(a))
    for i, p in enumerate(passos):
        out += " | %s z %d lin" % (f(a + p), i + 1)
    return out + " | %s sx 1 lin | %s sx 0 lin" % (f(a + passos[-1] + .01), f(a + passos[-1] + .02))


def queda(h, d):
    return "0 z 0 y 0 r 0 sx 1 | %s z 0 y 0 r 0 | %s z .04 y .16 r 40 sai | %s y .92 sai | %s z 1 vai | %s y 0 cai | %s r 360 sai" % (
        f(h), f(h + .05), f(h + d * .46), f(h + d), f(h + d), f(h + d))


def gira(h, d, graus, alto, tranco):
    """O alvo salta, gira solto e assenta com um passo a mais."""
    return "0 y 0 x 0 r 0 sx 1 | %s y 0 x 0 r 0 sx 1 | %s x %.2f sai | %s y %.2f sai | %s sx 1.10 sai | %s y 0 cai | %s x 0 vai | %s r %d sai | %s sx 1 | %s r %d | %s sx .96 sai | %s sx 1" % (
        f(h), f(h + .06), tranco, f(h + d * .42), alto, f(h + d * .42), f(h + d), f(h + d), f(h + d), graus + 8, f(h + d), f(h + d + .14), graus, f(h + d + .05), f(h + d + .16))


def carta_bala(a):
    s = a - .30
    return "0 z 0 y 0 r 0 sx 1 | %s z 0 sx 1 | %s z -.05 sx 1.06 | %s z 1 sx .62 vai | %s z .94 sai | %s z 2 lin | %s sx .62 lin | %s z 3 vai | %s y 0 | %s y 1 sai | %s y 0 cai | %s r 0 | %s r 360 sai | %s sx 1" % (
        f(s), f(s + .06), f(a - .06), f(a), f(a + .12), f(a + .12), f(a + .70), f(a + .12), f(a + .38), f(a + .70), f(a + .12), f(a + .70), f(a + .70))


def cartucho(i, a):
    s = .02 + i * .10
    return "0 z 0 y 0 r 0 sx 1 | %s z 0 sx 1 | %s z -.04 sx 1.05 | %s z 1 sx .16 entra | %s z 1 sx .16 y 0 r 0 | %s z 2 vai | %s y .9 sai | %s y 0 cai | %s r 540 sai | %s sx .5 sai | %s sx 1" % (
        f(s), f(s + .05), f(s + .26), f(a + .02), f(a + .66), f(a + .28), f(a + .66), f(a + .66), f(a + .20), f(a + .66))


def furo(h):
    return "0 sx 0 | %s sx 0 | %s sx .13 sai | %s sx .15 lin | %s sx 1.15 vai" % (f(h), f(h + .04), f(h + .16), f(h + .56))


def tranco(h):
    """So o baque: a carta cede e volta."""
    return "0 y 0 x 0 r 0 sx 1 | %s r 0 | %s r 180 vai | %s y 0 x 0 sx 1 | %s x .30 sx .93 sai | %s x -.06 sx 1.03 | %s x 0 sx 1" % (
        f(max(h - .32, .02)), f(h - .04), f(h), f(h + .04), f(h + .20), f(h + .34))


FEITICOS = {
    # A bala atravessa a carta descartada, ricocheteia e pega o alvo pela beirada: ele gira como alvo de feira e para mostrando a face.
    "alvos": (2.20, 0, {"J": coice(),
        **{"B%d" % (i + 1): bala(a, (.05, .13)) for i, a in enumerate(TIROS)},
        **{"C%d" % (i + 1): queda(a + .05, .60) for i, a in enumerate(TIROS)},
        **{"T%d" % (i + 1): gira(a + .13, .62, 720, .80, .22) for i, a in enumerate(TIROS)}}),
    # As proprias cartas descartadas sao a municao: entram na boca da arma, voam de ponta, viram o alvo no baque e quicam para o Cemiterio.
    "municao": (2.20, 0, {"J": coice(),
        **{"C%d" % (i + 1): carta_bala(a) for i, a in enumerate(TIROS)},
        **{"T%d" % (i + 1): gira(a + .12, .40, 360, .55, .55) for i, a in enumerate(TIROS)}}),
    # As descartadas viram cartuchos; cada bala fura o verso e o furo se abre ate sobrar so a face.
    "furo": (2.20, 0, {"J": coice(),
        **{"B%d" % (i + 1): bala(a, (.07,)) for i, a in enumerate(TIROS)},
        **{"C%d" % (i + 1): cartucho(i, a) for i, a in enumerate(TIROS)},
        **{"T%d" % (i + 1): tranco(a + .07) for i, a in enumerate(TIROS)},
        **{"H%d" % (i + 1): furo(a + .07) for i, a in enumerate(TIROS)}}),
}
MEDIR = {"alvos": "J C1 T1", "municao": "C1 T1", "furo": "C1 T1"}


def roda(medir=True):
    s = importlib.util.spec_from_file_location("magias_base_rajada", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "scripts", "debug", "tiros", "rajada.json")
    return m.tudo(medir)
