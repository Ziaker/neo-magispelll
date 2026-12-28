"""Tiro Certeiro: a Bala que volta. A maquina de animar, medir e exportar e a de magias.py, lida sem alterar.
O tiro dele cai em 1.58 s, o do gesto magic_k; do seu lado a espera e mais curta ("_seu"). Aqui sao tres passagens;
no jogo, Sniper repete ou corta as do meio, uma por carta contada.
J a magia fazendo de arma; B a bala (z = ponto do caminho); T o alvo (x = tranco, y = salto, r = giro no plano dele);
N o numero que fica na carta (sx = tamanho)."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))
f = lambda v: "%.3f" % v


def arma(p, t):
    return "0 y 0 r 0 sx 1 | %s y -.05 sx .98 | %s y -.02 sx 1.05 | %s y -.14 sx .96 | %s y -.10 r 0 sx .97 | %s y -1.05 r 13 sx 1.06 sai | %s y 0 r 0 sx 1" % (
        p(.40), p(1.42), p(1.54), f(t), f(t + .06), f(t + .55))


def bala(t, passos):
    out = "0 z 0 sx 0 | %s sx 0 | %s z 0 sx 1 lin" % (f(t - .01), f(t))
    for i, a in enumerate(passos):
        out += " | %s z %d lin" % (f(t + a), i + 1)
    return out + " | %s sx 1 lin | %s sx 0 lin" % (f(t + passos[-1] + .01), f(t + passos[-1] + .02))


def baque(horas, forca, giro):
    """O alvo leva o tiro: recua, pula um pouco e assenta."""
    out = "0 x 0 y 0 r 0 sx 1"
    for i, h in enumerate(horas):
        s = 1 if i % 2 == 0 else -1
        k = forca * (1 if i == len(horas) - 1 else .6)
        out += " | %s x 0 y 0 r 0 sx 1 | %s x %.3f r %.1f sx %.3f sai | %s y %.3f sai" % (f(h), f(h + .05), k, giro * s * k * 2, 1 - .12 * k * 2, f(h + .07), k * .55)
    h = horas[-1]
    return out + " | %s y 0 cai | %s x -.04 r %.1f sx 1.03 | %s x 0 r 0 sx 1" % (f(h + .22), f(h + .24), -giro * .2, f(h + .40))


def tres(horas):
    """O numero e riscado de novo, maior, a cada acerto."""
    out = "0 sx 0 sy 0"
    for i, h in enumerate(horas):
        out += " | %s sx %d sy %d | %s sx 1.35 sy 1 sai | %s sx 1 vai" % (f(h), i > 0, i > 0, f(h + .05), f(h + (.17 if i == len(horas) - 1 else .10)))
    return out


def plano(t, gesto):
    p = lambda v: f(v / 1.58 * t)
    volta = [t + .06 + .22 * i for i in range(3)]
    return {
        # Uma bala so, que volta: atravessa a carta uma vez por carta contada, quicando nas beiradas da mesa.
        "volta": (t + 1.30, gesto, {"J": arma(p, t), "B": bala(t, (.06, .17, .28, .39, .50)), "T": baque(volta, .46, 9), "N": tres(volta)}),
    }


FEITICOS = {**{n: v for n, v in plano(1.58, 0).items()}, **{n + "_seu": v for n, v in plano(1.15, -1).items()}}
MEDIR = {n: "T N" for n in FEITICOS}


def roda(medir=True):
    s = importlib.util.spec_from_file_location("magias_base_certeiro", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "scripts", "debug", "tiros", "certeiro.json")
    return m.tudo(medir)
