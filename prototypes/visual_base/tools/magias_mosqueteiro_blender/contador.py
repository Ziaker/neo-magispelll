"""O contador do Mosqueteiro: a soma das cartas que o J e o Q dele descartaram nos ultimos tres turnos. Tres ideias.
A maquina de animar, medir e exportar e a de magias.py, lida sem alterar. Cada peca conta do instante em que a coisa acontece:
E o cartucho do Cemiterio ao contador (z = caminho), N o pulo do numero, G um dente do tambor (r), L o cartucho que pousa em pe,
S o cartucho que vai embora quando o turno dele sai da conta (y altura, r tombo, sy quanto ainda aparece)."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))
FEITICOS = {"contador": (4.3, -1, {
    "E": "0 z 0 sx .5 r 0 | .07 sx 1 sai | .36 z 1 sx 1 r 1 cai",
    "N": "0 sx 1 | .06 sx 1.34 sai | .18 sx .95 | .28 sx 1",
    "G": "0 r 0 y 0 sx 1 | .07 r 46 y .05 sai | .14 r 40 y 0",
    "L": "0 sx 1 sy .72 r 0 | .07 sy 1.12 r 7 sai | .15 sy .96 r -4 | .24 sy 1 r 0",
    "S": "0 y 0 r 0 sy 1 | .11 y .22 r -14 sai | .46 y -1.3 r -120 sy 0 cai"})}
MEDIR = {"contador": "E N G L S"}


def roda(medir=True):
    s = importlib.util.spec_from_file_location("magias_base_contador", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "scripts", "debug", "tiros", "contador.json")
    return m.tudo(medir)
