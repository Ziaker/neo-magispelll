"""O movimento da Furia Sanguinaria (a Magia Numeral da Besta: 6, 6, 6) = a Serra e, no turno seguinte, o Rasga.
Rodar no Blender aberto: runpy.run_path(P)["roda"](). Grava assets/spells/furor.json. A maquina e a de fera.py; os canais de cada peca
estao em scripts/ui/saw.gd e shred.gd."""
import importlib.util, json, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))

# Pecas de relogio proprio, da Serra. A = carta puxada para o meio (z caminho, r giro). D = carta nova que sai do baralho. H = a que sobra vai para a mao.
# X = pedaco cortado (x afasta, y cai, r gira, sx encolhe).
COMUM = {
    "A": "0 z 0 r 0 sx 1 | .07 z -.05 r -7 | .36 z 1.05 r 5 sai | .47 z .99 r -1 | .56 z 1 r 0",
    "D": "0 z 0 r 0 sx 1 | .34 z 1.04 r 5 sai | .45 z 1 r 0",
    "H": "0 z 0 r 0 sx 1 | .09 z -.05 r -4 | .42 z 1 r 0 entra",
    "X": "0 x 0 y 0 r 0 sx 1 | .16 x .72 y -.10 r .30 sai | .62 x 1.25 y 1 r 1 entra",
}
FEITICOS = {
    # Os tres 6 saltam das cartas e se juntam num disco deitado sobre a mesa. Ele se ergue, corre pela mesa em profundidade cortando a fila do outro e volta por ela: so corta o que passa de 6.
    # C = as cartas 6 (y salto, sx tamanho, sy brilho). L = cada 6 solto (z ao meio, sx tamanho, r giro). S = a serra (z caminho entre as paradas, sx tamanho, y dentes, r giro). P = a pose dela (z de deitada a erguida, r tombo).
    "serra": (5.05, -1, {**COMUM,
        "C": "0 y 0 sx 1 sy 0 | .10 y -.02 sx .95 sy .3 | .24 y .16 sx 1.08 sy 1 sai | .50 y .03 sx .97 | .60 y .03 sx 1",
        "L": "0 z 0 sx 0 r 0 | .13 sx 1.12 sai | .20 sx 1 z 0 r 0 | .28 z -.07 r -24 | .56 z 1 r 330 sx .92 entra",
        "S": "0 z 0 sx 0 y 0 r 0 | .78 z 0 sx .55 y 0 r 0 | .87 sx 1.18 sai | .97 sx 1 y 1 | 1.02 z 0 | 1.10 z -.07 | 1.50 z 1 vai | 1.66 z .97 | 1.78 z 1.0 entra | 2.36 z 2 lin | 2.74 z 3 lin | 3.30 z 3 | 3.43 z 2.90 sai | 3.58 z 4 lin | 4.06 z 5 lin | 4.44 z 6 lin | 1.0 r 300 entra | 1.8 r 1500 lin | 2.4 r 3300 lin | 3.4 r 5200 lin | 4.5 r 8300 lin",
        "P": "0 z 0 r 0 sx 1 | 1.00 z 0 r 0 | 1.08 z -.06 | 1.48 z 1.06 r 42 vai | 1.60 z 1 r 34 | 1.80 r 38 | 2.30 r 33 | 3.42 r 38 | 4.0 r 33"}),
    # O turno seguinte: a numeral acima de 6 sobe da mao, a Besta a rasga e as tiras vao para o Cemiterio. U = a carta sobe (z caminho, r giro, sx tamanho).
    # G = as garras (z ponta, x cauda). T = a tira (x abre, z ao monte).
    "rasga": (1.90, -1, {
        "U": "0 z 0 r 0 sx 1 | .08 z -.06 sx .97 | .36 z 1.04 r -3 sx 1.08 sai | .46 z 1 r 0 sx 1",
        "G": "0 z 0 x 0 sx 1 | .06 z .23 sai | .10 z .26 | .14 z .24 | .27 z 1 entra | .28 x 0 | .48 x 1 vai",
        "T": "0 x 0 z 0 sx 1 | .09 x 1 sai | .26 x 1.18 z 0 | .60 x .2 z 1 vai | .64 x 0"}),
}
MEDIR = {"serra": "A D H L S P", "rasga": "U T"}
CAI = {"serra": "X", "rasga": "T"}


def fera():
    s = importlib.util.spec_from_file_location("fera_base_furor", os.path.join(AQUI, "fera.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR, m.CAI = FEITICOS, MEDIR, CAI
    return m


def roda(medir=True):
    f = fera()
    m = f.maquina()
    m.SAIDA = os.path.join(RAIZ, "assets", "spells", "furor.json")
    notas = m.tudo(medir)
    with open(m.SAIDA, encoding="utf-8") as h:
        dados = json.load(h)
    return notas, f.principios(m, dados) if medir else None
