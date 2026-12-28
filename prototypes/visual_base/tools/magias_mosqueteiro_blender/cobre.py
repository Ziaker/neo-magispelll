"""O reforco extra do Tiro de Cobertura: a carta sobe, leva o tiro e quica ate o slot. Mesma maquina de tiros.py.
C a carta (z = ponto do caminho: 0 a mao, 1 no ar, depois cada quina, o ultimo o slot; y = salto; r = giro; sx = tamanho);
B a bala. "longo" tem uma quina a mais, para o slot do lado em que a carta chegaria cedo demais."""
import importlib.util, os

AQUI = os.path.dirname(os.path.abspath(__file__))


def carta(sobe, hit, quinas, volta):
    """Sobe e para no ar; do tiro em diante anda reto de quina em quina, e o giro troca de lado em cada uma."""
    f = lambda v: "%.3f" % v
    out = "0 z 0 y 0 r 0 sx 1 | %s z .97 r -14 sai | %s z 1 r -10 lin" % (f(sobe), f(hit))
    out += " | %s sx 1 | %s sx 1.16 sai | %s sx 1" % (f(hit), f(hit + .035), f(hit + .15))
    giro = [volta, -volta, volta, -volta]
    t0 = hit
    for i, t in enumerate(quinas):
        fim = i == len(quinas) - 1
        out += " | %s z %d %s" % (f(t), i + 2, "sai" if fim else "lin")
        out += " | %s r %d %s" % (f(t), 0 if fim else giro[i], "sai" if fim else "lin")
        if i:
            out += " | %s y 0 | %s y 1 sai | %s y 0 cai" % (f(t0), f((t0 + t) / 2), f(t))
        t0 = t
    return out


def bala(a, b):
    return "0 z 0 sx 0 | %.3f sx 0 | %.3f z 0 sx 1 lin | %.3f z 1 sx 1 lin | %.3f sx 0 lin" % (a - .01, a, b, b + .01)


FEITICOS = {
    "dele": (1.02, 0, {"C": carta(.34, .483, (.60, .78, 1.00), 330), "B": bala(.45, .483)}),
    "dele_longo": (1.16, 0, {"C": carta(.34, .483, (.60, .77, .94, 1.14), 330), "B": bala(.45, .483)}),
    "meu": (.86, 0, {"C": carta(.20, .317, (.44, .62, .84), 330), "B": bala(.267, .317)}),
    "meu_longo": (1.00, 0, {"C": carta(.20, .317, (.44, .61, .78, .98), 330), "B": bala(.267, .317)}),
}
MEDIR = {n: "C" for n in FEITICOS}
SAIDA = os.path.normpath(os.path.join(AQUI, *[".."] * 4, "assets", "spells", "cobre.json"))


def roda():
    s = importlib.util.spec_from_file_location("magias_base_cobre", os.path.normpath(os.path.join(AQUI, *[".."] * 4, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py")))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR, m.SAIDA = FEITICOS, MEDIR, SAIDA
    return m.tudo(True)
