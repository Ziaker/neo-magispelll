"""O movimento dos quatro descartes da Compra: Bolinha, Aviaozinho, Apagador e Arremesso.
Rodar no Blender aberto: runpy.run_path(P)["roda"](). Grava assets/spells/descarte.json. A maquina e a de magias_besta/fera.py; os canais
de cada peca estao em scripts/ui/crumple.gd, glider.gd, duster.gd e fling.gd."""
import importlib.util, json, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))

FEITICOS = {
    # U = a carta sobe da mao (z caminho, r giro, sx tamanho). A = o amasso (z quanto, sx aperto): tres apertos. V = o arremesso (z caminho, r giro).
    # B = o quique no monte (y altura). P = ela se desamassa (z quanto ainda falta).
    "bolinha": (1.32, -1, {
        "U": "0 z 0 r 0 sx 1 | .05 z -.05 sx .97 | .20 z 1.05 r -4 sx 1.06 sai | .27 z 1 r 0 sx 1",
        "A": "0 z 0 sx 1 | .17 z 0 sx 1 | .24 z .44 sx .90 entra | .28 z .40 sx 1.03 sai | .35 z .80 sx .88 entra | .39 z .76 sx 1.03 sai | .46 z 1 sx .86 entra | .52 sx 1.05 sai | .57 sx 1",
        "V": "0 z 0 r 0 sx 1 | .52 z 0 r 0 | .60 z -.09 r 50 sai | .96 z 1 r -540 lin | 1.10 r -720 sai",
        "B": "0 y 0 sx 1 | .96 y 0 sx 1 | .97 sx .80 lin | 1.04 y .42 sx 1.04 sai | 1.12 y 0 sx 1 cai",
        "P": "0 z 1 sx 1 | 1.04 z 1 | 1.14 z .30 entra | 1.18 z .36 sai | 1.28 z 0 sai"}),
    # D = as dobras (x os cantos, y as laterais, z o corpo e as asas, de 0 a 1). T = ele vira o bico para a rota (z). V = o voo (z caminho; sx tamanho).
    # P = pousa e se abre (z). R = o rastro (z quanto dele ja se apagou).
    "aviaozinho": (1.86, -1, {
        "U": "0 z 0 r 0 sx 1 | .05 z -.05 sx .97 | .20 z 1.05 r 4 sx 1.06 sai | .27 z 1 r 0 sx 1",
        "D": "0 x 0 y 0 z 0 sx 1 | .16 x 0 | .27 x 1 vai | .25 y 0 | .36 y 1 vai | .35 z 0 | .47 z 1.10 vai | .54 z 1 sai",
        "T": "0 z 0 r 0 sx 1 | .40 z 0 | .62 z 1 vai",
        "V": "0 z 0 sx 1 | .54 z 0 | .64 z -.035 sai | 1.52 z 1 vai",
        "P": "0 z 0 y 0 sx 1 | 1.52 z 0 y 0 | 1.58 y .10 sai | 1.66 y 0 z .55 | 1.78 z 1.0 sai",
        "R": "0 z 0 sx 1 | .95 z 0 | 1.80 z 1 lin"}),
    # E = o apagador (z: 0 a 1 passa pelas cartas, 1 a 2 vai ate o monte; y altura sobre ele, ate bater; r inclina; sx tamanho). G = o po que cai (z).
    "apagador": (1.40, -1, {
        "U": "0 z 0 r 0 sx 1 | .05 z -.05 sx .97 | .20 z 1.05 r 0 sx 1.06 sai | .27 z 1 sx 1",
        "E": "0 z 0 y 1 r 0 sx 0 | .12 sx 0 | .24 sx 1.08 z -.05 r 10 sai | .28 sx 1 z -.07 | .58 z 1 r -14 vai | .84 z 2 r 8 y 1.25 vai | .90 y 1.35 r 16 sai | .97 y 0 r 0 entra | 1.04 y .34 r -8 sai | 1.11 y 0 r 0 cai | 1.17 y .10 sx 1 | 1.32 y 1.1 r 12 sx 0 entra",
        "G": "0 z 0 sx 1 | .30 z 0 | .97 z 1 vai"}),
    # V = da mao ao monte (z caminho, com o recuo antes; r giro; sx tamanho). Bate com velocidade: o peso vem do achatamento, no jogo.
    "arremesso": (0.68, -1, {
        "V": "0 z 0 r 0 sx 1 | .08 z -.05 r 5 sx .98 sai | .18 z .16 sx 1.04 entra | .30 r -14 vai | .44 z 1 r 0 sx 1 lin"}),
}
MEDIR = {"bolinha": "U A V B", "aviaozinho": "U D V", "apagador": "U E", "arremesso": "V"}
CAI = {"bolinha": "B", "aviaozinho": "P", "apagador": "E", "arremesso": "V"}


def roda(medir=True, saida=None):
    s = importlib.util.spec_from_file_location("fera_base_descarte", os.path.join(AQUI, "..", "magias_besta", "fera.py"))
    f = importlib.util.module_from_spec(s)
    s.loader.exec_module(f)
    f.FEITICOS, f.MEDIR, f.CAI = FEITICOS, MEDIR, CAI
    m = f.maquina()
    m.SAIDA = saida or os.path.join(RAIZ, "assets", "spells", "descarte.json")
    notas = m.tudo(medir)
    with open(m.SAIDA, encoding="utf-8") as h:
        dados = json.load(h)
    return notas, f.principios(m, dados) if medir else None
