"""O movimento dos dois efeitos da Ilusao Arcana (Monstro do Mago): Marionete, o de base, e Espelho, o equipavel. A maquina de animar, medir e exportar e a de magias_anjo_blender/magias.py.
Rodar no Blender aberto: runpy.run_path(P)["roda"](). Grava assets/spells/ilusao.json. Os canais de cada peca estao em
scripts/ui/puppet.gd e mirror.gd."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))

FEITICOS = {
    # J = o Coringa (z sobe, y o tranco, r inclina); V = ele volta; Q = a cruzeta (sx nasce, r inclina); F = os fios (x descem, y arrebentam);
    # A = a copiada e B = a que recebe (z sobem, r balanco, y salto, x voltas); C e D = as quedas; N = o numero no verso.
    "marionete": (3.40, -1, {
        "J": "0 z 0 y 0 r 0 sx 1 sy 1 | .04 z -.05 | .30 z 1 vai | .54 y 0 | .60 y 1 sai | .82 y 0 | .98 r 0 | 1.14 r -9 | 1.36 r 8 | 1.54 r 0 | 2.34 y 0 | 2.40 y .4 sai | 2.56 y 0",
        "V": "0 z 0 sx 1 sy 1 | 2.62 z 0 | 2.68 z -.05 | 2.96 z 1 cai",
        "Q": "0 sx 0 sy 1 r 0 | .16 sx 0 | .30 sx 1.10 sai | .38 sx 1 | .98 r 0 | 1.14 r 10 | 1.36 r -9 | 1.54 r 0",
        "F": "0 x 0 y 0 sx 1 sy 1 | .28 x 0 | .52 x 1 entra | 2.70 y 0 | 2.86 y 1 sai",
        "A": "0 z 0 r 0 y 0 x 0 sx 1 sy 1 | .56 z 0 r 0 | .84 z 1.05 sai | .96 z 1 | .74 r -10 sai | .92 r 6 | 1.08 r 0 | 1.08 y 0 | 1.18 y .5 r 12 sai | 1.30 y 0 cai | 1.34 r -5 | 1.48 r 0 | 1.56 x 0 | 1.62 x -.06 | 2.36 x 3 vai4",
        "B": "0 z 0 r 0 y 0 x 0 sx 1 sy 1 | .58 z 0 r 0 | .90 z 1.05 sai | 1.02 z 1 | .78 r 11 sai | .98 r -6 | 1.14 r 0 | 1.28 y 0 r 0 | 1.38 y .5 r 12 sai | 1.50 y 0 cai | 1.52 r -4 | 1.60 r 0 | 1.56 x 0 | 1.62 x -.06 | 2.36 x 3 vai4 | 2.36 sx 1 | 2.42 sx 1.10 sai | 2.54 sx 1",
        "C": "0 z 0 sx 1 sy 1 | 2.70 z 0 | 2.86 z 1 cai",
        "D": "0 z 0 sx 1 sy 1 | 2.70 z 0 | 2.75 z -.04 | 2.92 z 1 cai",
        "N": "0 sx 0 sy 1 | 2.36 sx 0 | 2.42 sx 1.15 sai | 2.50 sx 1 | 2.68 sx 1 | 2.86 sx 0 entra"}),
    # M = o espelho: z 0 no Coringa, 1 atras da carta copiada, 2 atras da que recebe; sx = tamanho; x = volta sobre si; r = oscila;
    # y = deita sobre a carta. K = a moldura se apaga (sx) e o reflexo aparece (sy). C = a carta amassa. G = o numero novo, claro (sy);
    # N = o numero se acomoda (z) e o papel da folha se desfaz (sx); O = o mesmo, na carta oculta.
    "espelho": (2.98, 0, {
        "J": "0 z 0 sx 1 sy 1 | .07 z -.05 | .28 z 1 cai | .31 sx 1.14 sy .84 sai | .40 sx .96 sy 1.05 | .48 sx 1 sy 1",
        "M": "0 z 0 sx 0 x 0 y 0 r 0 | .29 z 0 sx 0 | .72 z 1 sx 1.04 vai4 | .84 sx 1 | .96 z 1 | 1.44 z 2 vai4 | .30 r 60 | .74 r -10 | .88 r 0 | .96 x 0 | 1.46 x 1 vai | 1.46 r 0 | 1.54 r 5 sai | 1.64 r 0 "
             "| 1.62 y 0 | 1.68 y -.05 | 1.94 y 1 entra",
        "K": "0 sx 0 sy 0 | .62 sy 0 | .80 sy 1.08 sai | .90 sy 1 | 1.90 sx 0 | 2.08 sx 1",
        "C": "0 sx 1 sy 1 | 1.94 sx 1 sy 1 | 1.98 sx 1.07 sy .92 sai | 2.08 sx .98 sy 1.03 | 2.18 sx 1 sy 1",
        "G": "0 sy 0 | 1.94 sy 0 | 1.96 sy 1 lin | 2.64 sy 1 | 2.88 sy 0",
        "N": "0 z 0 sx 0 | 1.96 sx 0 | 2.14 sx .90 | 2.12 z 0 | 2.38 z 1",
        "O": "0 z 0 sx 0 | 1.96 sx 0 | 2.14 sx .90 | 2.34 z 0 | 2.62 z 1 entra | 2.62 sx .90 | 2.64 sx 1 lin"}),
}
MEDIR = {"marionete": "J A B", "espelho": "M"}


def roda(medir=True):
    s = importlib.util.spec_from_file_location("magias_base_ilusao", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "assets", "spells", "ilusao.json")
    return m.tudo(medir)
