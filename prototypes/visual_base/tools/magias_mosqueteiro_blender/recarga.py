"""Recarga Rapida, o Monstro do Mosqueteiro, em tres ideias. A maquina de animar, medir e exportar e a de magias.py, lida sem alterar.
As tres batidas (.51, .77, .93) e a trava (1.66) sao as do gesto "monster"; do seu lado tudo e mais curto ("_seu").
J o Coringa; M uma carta da mao do oponente (y para cima, r giro); B a cinta (z = ponta, x = rabo, sy = aperto);
S1 a S3 as capsulas (z = pulo, r = giro); I a marca em cada carta (sx); P a polvora derramada (z); F a chama (z)."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))
f = lambda v: "%.3f" % v
SOCOS = (.51, .765, .93)
TRAVA = 1.66


def plano(k, gesto):
    p = lambda v: f(v * k)
    coringa = "0 sx 1 y 0" + "".join(" | %s sx 1 y 0 | %s sx .90 y -.04 entra | %s sx 1.12 y .08 sai" % (p(s - .13), p(s - .03), p(s + .04)) for s in SOCOS) + " | %s sx 1 y 0" % p(1.12)
    salto = lambda h, a: " | %s y 0 r 0 sx 1 | %s y %.2f r 5 sx 1.05 sai | %s y -.02 r -1.5 sx .98 cai | %s y 0 r 0 sx 1" % (p(h), p(h + .08), a, p(h + .22), p(h + .32))
    marca = " | %s sx 0 | %s sx 1.4 sai | %s sx .92 | %s sx 1" % (p(TRAVA), p(TRAVA + .07), p(TRAVA + .17), p(TRAVA + .25))

    def capsula(s, i):
        h = [s, s + .24, s + .44, TRAVA - .34 + .10 * i]
        out = "0 z 0 r 0 sx 0 | %s sx 0 | %s z 0 r 0 sx 1 lin" % (p(s - .01), p(s))
        for n in range(1, 4):
            out += " | %s z %d lin | %s r %d lin" % (p(h[n]), n, p(h[n]), [0, 420, 700, 1080][n])
        return out + " | %s sx 1 lin | %s sx 0 lin" % (p(h[3] + .01), p(h[3] + .02))

    return {
        # A cinta de cartuchos sai do Coringa aos puxoes, atravessa a mao do oponente e aperta.
        "bandoleira": (2.15 * k, gesto, {
            "J": coringa,
            "B": "0 z 0 x 0 sy 1 | %s z 0 | %s z .40 sai | %s z .40 | %s z .72 sai | %s z .72 | %s z 1 sai | %s x 0 | %s x 1 vai | %s sy 1 | %s sy .55 sai | %s sy 1.12 | %s sy 1" % (
                p(.45), p(.62), p(.70), p(.84), p(.88), p(1.06), p(1.08), p(1.46), p(TRAVA - .02), p(TRAVA + .05), p(TRAVA + .15), p(TRAVA + .25)),
            "M": "0 y 0 r 0 sx 1 | %s y 0 r 0 sx 1 | %s y -.05 r 0 sx .93 sai | %s y .03 sx 1.02 | %s y 0 sx 1" % (p(TRAVA), p(TRAVA + .05), p(TRAVA + .16), p(TRAVA + .28))}),
        # Tres capsulas quicam pela mesa e entram em tres cartas; na trava, todas viram municao.
        "capsulas": (2.35 * k, gesto, {
            "J": coringa, "S1": capsula(SOCOS[0], 0), "S2": capsula(SOCOS[1], 1), "S3": capsula(SOCOS[2], 2),
            "I": "0 sx 0" + marca, "M": "0 y 0 r 0 sx 1" + salto(TRAVA, .13)}),
        # Tres punhados de polvora fazem um rastro do Coringa a mao; a chama corre por ele e acende um pavio em cada carta.
        "polvora": (2.55 * k, gesto, {
            "J": coringa,
            "P": "0 z 0 | %s z 0 | %s z .36 sai | %s z .36 | %s z .70 sai | %s z .70 | %s z 1 sai" % (p(.49), p(.66), p(.72), p(.86), p(.90), p(1.12)),
            "F": "0 z 0 sx 0 | %s z 0 sx 0 | %s sx 1.5 sai | %s z 0 | %s z 1 sx 1 entra | %s sx 0 sai" % (p(1.22), p(1.29), p(1.29), p(TRAVA + .22), p(TRAVA + .34)),
            "I": "0 sx 0" + marca, "M": "0 y 0 r 0 sx 1" + salto(TRAVA, .10)}),
    }


FEITICOS = {**plano(1.0, 0), **{n + "_seu": v for n, v in plano(.80, -1).items()}}
MEDIR = {"bandoleira": "J M B", "capsulas": "S1 M", "polvora": "F M"}
MEDIR = {**MEDIR, **{n + "_seu": v for n, v in MEDIR.items()}}


def roda(medir=True):
    s = importlib.util.spec_from_file_location("magias_base_recarga", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "scripts", "debug", "tiros", "recarga.json")
    return m.tudo(medir)
