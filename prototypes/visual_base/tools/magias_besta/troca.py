"""O movimento das tres ideias da Troca Predatoria (Q da Besta). A maquina de animar, medir e exportar e a de magias_anjo_blender/magias.py.
Rodar no Blender aberto: runpy.run_path(P)["roda"](). Grava assets/spells/troca.json. Os canais de cada peca estao em scripts/debug/magias/*.gd."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))

GARRADA = "0 z 0 x 0 | .08 z 0 x 0 | .20 z 1 entra | .17 x 0 | .36 x 1 sai"
FEITICOS = {
    # O Q mergulha no Cemiterio com a numeral, corre por baixo da mesa e puxa a presa para o buraco. A numeral salta dele, de costas.
    "emboscada": (3.10, -1, {
        "Q": "0 z 0 y 0 r 0 | .10 z -.06 r -6 | .30 z 1 r 0 vai | .34 y -.05 | .44 y 1 entra",
        "P": "0 sx 0 sy 1 | .36 sx 0 | .46 sx 1.15 sai | .54 sx 1 | .66 sx 1 | .76 sx 0 entra | .90 sy 1 | 1.30 sy .4 | 1.98 sy .4 sx 0 | 2.02 sy 1 | 2.10 sx 1.1 sai | 2.28 sx .9 | 2.40 sx 0 entra | 2.50 sy 1 | 2.95 sy 0",
        "D": "0 y 0 r 0 | .46 y 0 r 0 | .64 y 1 r 30 entra",
        "F": "0 z 0 sy 0 | .62 z 0 sy 0 | .70 sy 1.1 sai | .78 sy 1 | 1.02 sy 1 | 1.10 z 1 vai | 1.16 sy 0 entra",
        "H": "0 sx 0 sy 1 | 1.12 sx 0 | 1.20 sx .12 sai | 1.34 sx .07 | 1.43 sx 1.15 sai | 1.52 sx 1 | 1.68 sx 1 | 1.78 sx .05 entra | 1.86 sx .13 | 1.93 sx .04 | 2.01 sx 1.2 sai | 2.12 sx 1 | 2.38 sx .9 | 2.46 sx 0 entra | 2.60 sy 1 | 3.05 sy 0",
        "G": "0 sy 0 sx 0 y 0 | 1.36 sy 0 | 1.47 sy 1.12 sai | 1.54 sy 1 sx 0 | 1.62 sx 1 entra | 1.63 y 0 | 1.76 y 1 entra",
        "C": "0 y 0 z 0 r 0 sx 1 | 1.97 y 0 r -200 | 2.19 y 1.05 r 8 sai | 2.27 y 1 r 0 z 0 | 2.46 z 1 entra",
        "O": "0 z 0 r 0 sx 1 | 2.03 z 0 r 0 | 2.44 z 1 r 360 lin"}),
    # A numeral salta do Cemiterio sobre a presa. As duas brigam numa nuvem de garradas; a que perde e atirada ao Cemiterio.
    "briga": (2.95, -1, {
        "S1": GARRADA,
        "S2": "0 z 0 x 0 | .20 z 0 x 0 | .36 z 1 entra | .30 x 0 | .50 x 1 sai",
        "N": "0 z 0 r 0 sx 1 | .36 z 0 r 0 | .72 z 1 r -372 sai | .78 r -360",
        "A": "0 z 0 r 0 | .40 z 0 r 0 | .72 z 1 r 10 sai | .78 r 0",
        "X": "0 x 1 r 0 | .74 x 1 r 0 | .90 x 1.32 r 16 sai | .98 x .18 r -14 entra",
        "W": "0 sx 0 | .97 sx 0 | 1.06 sx 1.15 sai | 1.16 sx .96 | 1.40 sx 1.06 | 1.62 sx .98 | 1.74 sx .84 vai | 1.82 sx 1.25 sai | 1.86 sx 0 entra",
        "L": "0 z 0 r 0 sx 1 | 1.82 z 0 r 0 | 2.20 z 1 r 700 lin",
        "V": "0 z 0 sx .7 r 0 | 1.82 sx .7 r -20 | 1.92 sx 1.2 r 6 sai | 2.04 sx 1 r 0 | 2.12 z -.05 | 2.32 z 1 entra"}),
    # As garras da magia abrem a presa, a numeral entra pelo corte e rasga a carta por dentro; as tiras se juntam no Cemiterio.
    "pele": (2.85, -1, {
        "S1": GARRADA,
        "K": "0 z 0 x 0 | .20 z 0 x 0 | .50 z 1 vai | .34 x 0 | .62 x 1 sai",
        "A": "0 z 0 r 0 | .22 z 0 r 0 | .48 z 1 r -8 sai | .54 r 5 sai | .66 r 0",
        "N": "0 z 0 sx 1 r 0 | .44 z 0 r 0 | .66 sx 1 | .72 r -394 sai | .84 z 1 sx .60 entra",
        "B": "0 sx 1 r 0 | .84 sx 1 | .90 sx 1.10 r 5 sai | 1.00 sx 1 r 0 | 1.08 sx 1.13 r -7 sai | 1.19 sx 1 r 0 | 1.26 sx 1.17 r 8 sai | 1.35 sx 1.03 r 0 | 1.42 sx 1.21 r -8 sai | 1.51 sx .92 r 0 entra",
        "E": "0 z 0 sx 0 | 1.54 z 0 sx 0 | 1.70 sx 1 sai | 1.62 z .02 | 2.14 z 1 sx 0 vai",
        "V": "0 z 0 sx .8 r 0 | 1.54 sx .8 r 8 | 1.64 sx 1.2 r -4 sai | 1.78 sx 1 r 0 | 1.96 z -.05 | 2.18 z 1 entra"}),
}
MEDIR = {"emboscada": "C O", "briga": "N L V", "pele": "N V"}


def roda(medir=True):
    s = importlib.util.spec_from_file_location("magias_base_troca", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "assets", "spells", "troca.json")
    return m.tudo(medir)
