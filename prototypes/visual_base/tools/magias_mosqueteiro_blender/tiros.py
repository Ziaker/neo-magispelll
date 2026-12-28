"""O movimento das magias do Mosqueteiro. A maquina de animar, medir e exportar e a das magias do Anjo (magias.py), lida
sem alterar; aqui so ha as ideias dele. Pecas: J a magia, C a carta descartada, B1 e B2 as balas (z = ponto do caminho),
V a vaga (sy = quanto do contorno ja foi riscado) e N o "+1". Os tiros caem nos do gesto dele: 0,45 s e 1,13 s depois de "gesto"."""
import importlib.util, os, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))
MAGIAS = os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py")

COICE = "0 y 0 r 0 sx 1 | .16 y -.06 sx .97 | .32 y .05 sx 1.02 r -4 | {a} y .05 r -4 lin | {a1} y -.62 r 12 sx 1.04 sai | {a2} y 0 r 0 sx 1 | {b0} y .05 r -4 | {b} y .05 r -4 lin | {b1} y -.62 r 12 sx 1.04 sai | {b2} y 0 r 0 sx 1"


def coice(a, b):
    f = lambda v: "%.3f" % v
    return COICE.format(a=f(a), a1=f(a + .06), a2=f(a + .30), b0=f(b - .12), b=f(b), b1=f(b + .06), b2=f(b + .30))


VAGA = "| {t} sx 1 y 0 | {u} sx 1.10 y .10 sai | {v} sx .97 y 0 cai | {w} sx 1"


def pulo(t):
    return VAGA.format(t="%.3f" % t, u="%.3f" % (t + .09), v="%.3f" % (t + .20), w="%.3f" % (t + .30))


MAIS = "0 sx 0 | {t} sx 0 | {u} sx 1.35 sai | {v} sx .94 | {w} sx 1"


def mais(t):
    return MAIS.format(t="%.3f" % t, u="%.3f" % (t + .07), v="%.3f" % (t + .17), w="%.3f" % (t + .26))


QUEDA = "0 z 0 y 0 r 0 sx 1 | {h} z 0 y 0 r 0 | {i} z .04 y .16 r 40 sai | {j} y .92 sai | {k} z 1 vai | {k} y 0 cai | {k} r 360 sai"


def queda(h, dura):
    return QUEDA.format(h="%.3f" % h, i="%.3f" % (h + .05), j="%.3f" % (h + dura * .46), k="%.3f" % (h + dura))


FEITICOS = {
    # Dois tiros. O primeiro fura a carta e segue quicando nas bordas da mesa; cada bala risca metade da vaga ao chegar.
    "ricochete": (2.30, 0, {
        "J": coice(.45, 1.13),
        "B1": "0 z 0 sx 0 | 0.440 sx 0 | .45 z 0 sx 1 lin | .53 z 1 lin | .67 z 2 lin | .80 z 3 lin | .90 z 4 lin | 0.910 sx 1 lin | 0.92 sx 0 lin",
        "B2": "0 z 0 sx 0 | 1.120 sx 0 | 1.13 z 0 sx 1 lin | 1.23 z 1 lin | 1.35 z 2 lin | 1.45 z 3 lin | 1.460 sx 1 lin | 1.47 sx 0 lin",
        "C": queda(.53, .62),
        "V": "0 sy 0 sx 1 | .90 sy 0 | 1.04 sy .5 sai | 1.45 sy .5 | 1.59 sy 1 sai" + pulo(1.45).replace("| 1.450 sx 1 y 0", "| 1.46 sx 1 y 0"),
        "N": mais(1.52)}),
    # Do lado dele a boca aponta para fora: a bala bate primeiro na beira da tela e volta na carta.
    "ricochete_dele": (2.30, 0, {
        "J": "0 y 0 r 0 sx 1 | .14 sx 1.08 sai | .40 sx .50 entra",
        "B1": "0 z 0 sx 0 | 0.440 sx 0 | .45 z 0 sx 1 lin | .51 z 1 lin | .60 z 2 lin | .72 z 3 lin | .90 z 4 lin | 0.910 sx 1 lin | 0.92 sx 0 lin",
        "B2": "0 z 0 sx 0 | 1.120 sx 0 | 1.13 z 0 sx 1 lin | 1.19 z 1 lin | 1.31 z 2 lin | 1.45 z 3 lin | 1.460 sx 1 lin | 1.47 sx 0 lin",
        "C": queda(.60, .62),
        "V": "0 sy 0 sx 1 | .90 sy 0 | 1.04 sy .5 sai | 1.45 sy .5 | 1.59 sy 1 sai" + pulo(1.45).replace("| 1.450 sx 1 y 0", "| 1.46 sx 1 y 0"),
        "N": mais(1.52)}),
    # A carta se enrola como o cartucho de papel de um mosquete, o J vira a bala dentro dela, e o tiro abre a vaga.
    "cartucho": (2.75, .85, {
        "C": "0 z 0 y 0 r 0 sx 1 | .06 z -.03 | .40 z 1 r -6 vai | .52 r 0 | .98 z 1 y 0 r 0 | 1.12 y 0 r 0 | 1.24 y .14 r -3 vai | 1.30 y .14 r -3 | 1.35 y -.80 r 8 sai | 1.36 z 1 | 1.66 y .80 sai | 2.10 z 2 vai | 2.10 y 0 cai | 2.10 r 360 vai",
        "R": "0 sx 0 | .38 sx 0 | .80 sx 1.06 vai4 | .90 sx 1 | 1.30 sx 1 lin | 1.35 sx .86 | 1.66 sx 0 sai",
        "J": "0 z 0 sx 1 y 0 | .30 sx 1.10 y .15 sai | .56 sx .20 y .30 entra | .74 z 0 | .92 z 1 sx .16 y 0 cai | .94 sx 0 lin",
        "B1": "0 z 0 sx 0 | 1.290 sx 0 | 1.30 z 0 sx 1 lin | 1.42 z 1 lin | 1.54 z 2 lin | 1.550 sx 1 lin | 1.56 sx 0 lin",
        "V": "0 sy 0 sx 1 | 1.54 sy 0 | 1.76 sy 1 sai | 1.98 sx 1 y 0 | 2.07 sx 1.10 y .10 sai | 2.18 sx .97 y 0 cai | 2.28 sx 1",
        "N": mais(1.98)}),
    # A carta e lancada para o alto, como um prato; o tiro acerta em cheio, e o contorno dela cai na mesa e vira a vaga.
    "prato": (2.35, .25, {
        "J": coice(.70, 1.38),
        "C": "0 z 0 y 0 r 0 sx 1 | .08 z -.05 r -8 | .52 z .94 r 300 sai | .70 z 1 r 360 lin | .74 z 1.02 r 385 sx 1.10 sai | .74 y 0 | .92 y .34 sx 1 sai | 1.30 z 2 vai | 1.30 y 0 cai | 1.30 r 720 sai",
        "B1": "0 z 0 sx 0 | 0.650 sx 0 | .66 z 0 sx 1 lin | .70 z 1 lin | .80 z 2 lin | 0.810 sx 1 lin | 0.82 sx 0 lin",
        "B2": "0 z 0 sx 0 | 1.370 sx 0 | 1.38 z 0 sx 1 lin | 1.46 z 1 lin | 1.470 sx 1 lin | 1.48 sx 0 lin",
        "V": "0 z 0 sy 0 sx 1 y 0 r 0 | .70 z 0 sy 0 r 0 | .72 sy 1 lin | .80 z -.04 sx 1.14 r 0 sai | 1.22 z 1 sx 1 r 180 cai | 1.27 y .07 sx 1.05 sai | 1.34 y 0 sx 1 cai | 1.46 sx 1 | 1.52 sx 1.10 sai | 1.66 sx 1",
        "N": mais(1.46)}),
}
MEDIR = {"ricochete": "J C", "ricochete_dele": "C", "cartucho": "C J", "prato": "J C V"}


def roda(medir=True):
    spec = importlib.util.spec_from_file_location("magias_base_tiros", MAGIAS)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "scripts", "debug", "tiros", "plano.json")
    return m.tudo(medir)
