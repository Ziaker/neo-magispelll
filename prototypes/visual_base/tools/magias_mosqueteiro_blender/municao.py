"""Municao Infinita, a Magia Numeral do Mosqueteiro, em tres ideias. A maquina de animar, medir e exportar e a de magias.py, lida sem alterar.
Os oito tiros sao os do gesto "numeral", que comeca 0,40 s antes do efeito; do seu lado quem atira sao os tres 9, mais depressa ("_seu").
Q1 a Q3 os 9 (y pulo, sx tamanho, sy brilho); A1 a A8 as balas (z = caminho); V uma vaga na mao e P o "+N", contados do instante em que abrem."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))
f = lambda v: "%.3f" % v
TIROS = [.04, .28, .49, .67, .83, .98, 1.13, 1.28]


def plano(k, seu):
    p = lambda v: f(v * k)
    s = [v * k for v in TIROS]

    def nove(i):  # do seu lado cada 9 recua quando atira; do lado dele so acendem
        out = "0 y 0 sx 1 sy 0 | %s sy .5" % f(.02)
        for n, t in enumerate(s):
            if seu and n % 3 == i:
                out += " | %s y 0 sx 1 | %s y -.10 sx .95 sai | %s y 0 sx 1" % (f(t + .021), f(t + .06), f(t + .17))
        return out + " | %s sy .5 | %s sy 1" % (p(1.44), p(1.62))
    noves = {"Q%d" % (i + 1): nove(i) for i in range(3)}
    vaga = {"V": "0 sx .3 sy 0 | .08 sx 1.16 sy 1 sai | .20 sx .96 | .30 sx 1", "P": "0 sx .6 | .07 sx 1.28 sai | .19 sx .95 | .28 sx 1"}

    def volta(i):  # entra pelo meio e corre no laco; em 1.70 as oito estao a mesma distancia uma da outra
        a, b = s[i], s[i] + .13
        fim = 1 + 1.15 - i / 8
        return "0 z 0 sx 0 | %s sx 0 z 0 | %s sx 1 lin | %s z 1 lin | %s z %.3f lin | %s z %.3f lin | %s sx 1 | %s sx 0 lin" % (
            f(a), f(a + .01), f(b), p(1.70), fim, p(2.95), fim + 1.5, p(2.62 + .03 * i), p(2.70 + .03 * i))

    def bala(i, fora=.12):  # da boca ao alvo e do alvo para fora da tela
        a = s[i]
        return "0 z 0 sx 0 | %s z 0 sx 0 | %s sx 1 lin | %s z 1 lin | %s z 2 lin | %s sx 0 lin" % (f(a), f(a + .005), f(a + .055), f(a + .055 + fora), f(a + .065 + fora))
    balas = {"A%d" % (i + 1): bala(i) for i in range(8)}

    tambor = "0 z 0 sx 0 r -60 y 0 | %s sx 1.10 r 0 sai | %s sx 1 | %s r 0" % (f(.10 * k), f(.17 * k), f(s[0] + .10))
    for i, t in enumerate(s):
        ini = max(t + .055, .105 * k)
        tambor += " | %s r %d y 0 | %s r %d y .05 sai | %s r %d y 0" % (f(ini), 40 * i, f(ini + .055), 40 * i + 46, f(ini + .095), 40 * i + 40)
    tambor += " | %s r 320 sx 1 | %s r 300 sx .94 | %s r 1400 sx 1.02 vai | %s sx 1.14 sai | %s sx 1 | %s z 0 r 1400" % (p(1.45), p(1.54), p(1.98), p(2.03), p(2.13), p(2.16))
    tambor += " | %s z 1 sx .34 r 1580 cai | %s sx .37 sai | %s sx .34 | %s z 1 r 1580 | %s z 2 r 2300 vai | %s sx .34 | %s sx 0 r 2340 entra" % (
        p(2.48), p(2.53), p(2.60), p(2.60), p(3.16), p(3.16), p(3.26))

    de_pe = lambda i: "0 z 0 y 0 sx 1 r 0 | %s z 0 sx 1 | %s z .08 sx .95 | %s z 1.05 sx 1.05 sai | %s z 1 sx 1 | %s r 0" % (
        f(s[0] + .055), f(s[0] + .08 + .02 * i), f(s[0] + .22 * k + .02 * i), f(s[0] + .29 * k + .02 * i), p(1.27))
    golpe = lambda i: " | %s r 0 y 0 | %s r %d y .10 sai | %s r %d y .04" % (f(s[7] + .055 + .035 * i), f(s[7] + .13 + .035 * i), (-9, 7, -8)[i], f(s[7] + .32 + .035 * i), (-5, 4, -5)[i])
    return {
        "laco": (3.75 * k, -1, {
            **noves, **vaga, **{"B%d" % (i + 1): volta(i) for i in range(8)},
            "L": "0 sy 0 sx 1 z 0 | %s sy 0 | %s sy 1 lin | %s sx 1 | %s sx 1.09 sai | %s sx 1 | %s z 0 sx 1 | %s z 1 sx .90 vai" % (f(s[0] + .13), p(1.46), p(1.46), p(1.54), p(1.68), p(2.64), p(2.98)),
            "M": "0 z 0 sx 0 r 0 | .02 sx 1 | .30 z 1 r 400 cai | .31 sx 0 lin"}),
        "tambor": (3.95 * k, -1, {
            **noves, **vaga, **balas, "D": tambor,
            "C": "0 z 0 sx .5 r 0 | .05 sx 1 sai | .26 z 1 sx 1 r 1 cai"}),
        "contagem": (3.75 * k, -1, {
            **vaga, **balas, "A8": "0 z 0 sx 0 | %s z 0 sx 0 | %s sx 1 lin | %s z 1 lin | %s z 3 lin | %s z 4 lin | %s sx 0 lin" % (f(s[7]), f(s[7] + .005), f(s[7] + .055), f(s[7] + .125), f(s[7] + .20), f(s[7] + .21)),
            **{"T%d" % (i + 1): de_pe(i) + golpe(i) for i in range(3)},
            "N": "0 sx 0 z 0 y 0 | %s sx 0 | %s sx 1.15 sai | %s sx 1 | %s z 0 | %s z -.07 | %s z 1 entra" % (p(1.58), p(1.68), p(1.77), p(1.88), p(1.94), p(2.08)),
            "S": "0 z 0 sx 0 y 0 | %s sx .7 z 0 | %s sx 1.30 sai | %s sx .95 | %s sx 1 | %s z 0 y 0 | %s y .12 sx 1.06 | %s z 1 y 0 sx .6 cai" % (p(2.08), p(2.15), p(2.26), p(2.36), p(2.44), p(2.55), p(2.80))}),
    }


FEITICOS = {**plano(1.0, False), **{n + "_seu": v for n, v in plano(.85, True).items()}}
MEDIR = {"laco": "B1 B8 M", "tambor": "D C", "contagem": "T1 S N"}
MEDIR = {**MEDIR, **{n + "_seu": v for n, v in MEDIR.items()}}


def roda(medir=True):
    s = importlib.util.spec_from_file_location("magias_base_municao", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "scripts", "debug", "tiros", "nove.json")
    return m.tudo(medir)
