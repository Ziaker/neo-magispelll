"""O movimento das magias da Besta. A maquina de animar, medir e exportar e a de magias_anjo_blender/magias.py, lida sem alterar.
Rodar no Blender aberto: exec(open(...feiticos.py).read()); roda(). Grava assets/spells/besta.json."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))

FEITICOS = {
    # J, Rasgo. As garras rasgam a carta da magia e a mesa. O Cemiterio perde duas cartas por um rasgo pequeno; elas sobem pelo grande e voam para a mao.
    # S = talho (z = ponta, x = cauda); O e P = quanto cada rasgo abriu (sx) e quanto resta dele (sy); C = subida (y) e voo (z).
    "rasgo": (2.55, -1, {
        "S1": "0 z 0 x 0 | .08 z 0 x 0 | .20 z 1 entra | .17 x 0 | .36 x 1 sai",
        "S2": "0 z 0 x 0 | .36 z 0 x 0 | .46 z 1 entra | .44 x 0 | .62 x 1 sai",
        "S3": "0 z 0 x 0 | .84 z 0 x 0 | .97 z 1 sai | .93 x 0 | 1.16 x 1 vai",
        "S4": "0 z 0 x 0 | 1.04 z 0 x 0 | 1.17 z 1 sai | 1.13 x 0 | 1.36 x 1 vai",
        "S5": "0 z 0 x 0 | .58 z 0 x 0 | .86 z 1 vai | .80 x 0 | 1.12 x .85 vai",
        "O": "0 sx 0 sy 1 | .24 sx 0 | .46 sx 1.16 sai | .56 sx 1 | .84 sx .82 | .94 sx 1.18 sai | 1.04 sx .92 | 1.14 sx 1.14 sai | 1.28 sx 1 | 1.58 sx 1.06 | 1.70 sx 0 entra | 1.82 sy 1 | 2.50 sy 0 vai",
        "P": "0 sx 0 sy 1 | .42 sx 0 | .54 sx 1.15 sai | .62 sx 1 | .90 sx 1 | 1.02 sx 0 entra | 1.10 sy 1 | 1.55 sy 0",
        "D1": "0 y 0 r 0 | .54 y 0 r 0 | .72 y 1 r 24 entra", "D2": "0 y 0 r 0 | .64 y 0 r 0 | .84 y 1 r -24 entra",
        "C1": "0 y 0 z 0 r 0 sx .9 | .88 y 0 r -10 | 1.08 y 1.10 r 8 sx 1.05 sai | 1.20 y 1 r 3 sx 1 z 0 | 1.32 z -.05 r -3 | 1.66 z 1 r 0 vai",
        "C2": "0 y 0 z 0 r 0 sx .9 | 1.08 y 0 r 10 | 1.28 y 1.10 r -8 sx 1.05 sai | 1.38 y 1 r -3 sx 1 z 0 | 1.46 z -.05 r 3 | 1.80 z 1 r 0 vai"}),
}
MEDIR = {"rasgo": "C1 C2"}


def roda(medir=True):
    s = importlib.util.spec_from_file_location("magias_base_besta", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "assets", "spells", "besta.json")
    return m.tudo(medir)
