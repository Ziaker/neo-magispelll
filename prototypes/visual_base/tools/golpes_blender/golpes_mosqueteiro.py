"""PROTOTIPO: tres ideias para o golpe do Mosqueteiro. Usa os ossos e as chaves de golpes.py, sem mexer nas curvas ja aprovadas:
grava so scripts/debug/golpes_mosqueteiro/golpes.json. O instante 0 e o clarao do mosquete (0,50 s do gesto Atacar).
Uso na nuvem: blender-py prototypes/visual_base/tools/golpes_blender/golpes_mosqueteiro.py"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import golpes as G

SAIDA = os.path.join(G.AQUI, *[".."] * 4, "scripts", "debug", "golpes_mosqueteiro", "golpes.json")


def chumbo():
    """Uma bala enorme vem girando, se achata no alvo, escorre e cai. A na sua tela; P1 no rosto do oponente, onde ela cai na mesa
    e quica. P2: sx e o quanto esta achatada, sy o quanto o amassado ainda se ve."""
    vem = [(0, dict(z=0, x=0, y=0, sx=.05, sy=.05, r=0), "quad"), (.10, dict(z=1, sx=.60, sy=.60, r=150), "sai")]
    k = {"A": vem + [(.14, dict(sx=1.02, sy=.90, r=156), "vai"), (.22, dict(sx=.84, sy=.80, r=156), "vai"), (.32, dict(z=1, x=0, y=0, sx=.84, sy=.82, r=156), "vai"),
                     (.60, dict(x=.02, y=-.42, sx=.70, sy=.86, r=158), "quad"), (.92, dict(z=1, x=.06, y=-2.3, sx=.60, sy=.66, r=200), "lin")],
         "P1": vem + [(.14, dict(sx=1.02, sy=.90, r=156), "vai"), (.22, dict(sx=.84, sy=.80, r=156), "vai"), (.32, dict(z=1, x=0, y=0, sx=.84, sy=.80, r=156), "vai"),
                      (.54, dict(x=.02, y=-.40, sx=.62, sy=.74, r=160), "quad"), (.72, dict(x=.10, y=-2.88, sx=.40, sy=.46, r=250), "lin"), (.745, dict(y=-2.94, sx=.50, sy=.32), "sai"),
                      (.84, dict(x=.42, y=-2.42, sx=.40, sy=.42), "entra"), (.94, dict(x=.72, y=-2.92, sx=.43, sy=.37), "sai"), (1.12, dict(z=1, x=1.15, y=-2.92, sx=.40, sy=.40, r=560), "lin")],
         "P2": [(0, dict(z=1, sx=0, sy=0), "lin"), (.095, dict(sx=0, sy=0), "sai"), (.13, dict(sx=1, sy=1), "lin"), (.60, dict(sx=1), "vai"), (.72, dict(sx=.35, sy=1), "vai"), (1.12, dict(sx=0, sy=0), "lin")]}
    return .10, 1.14, k


def corrente():
    """Duas balas presas por uma corrente vem girando; ela pega o alvo pelo meio e as balas dao a volta por tras, cada uma por
    um lado, ate se chocarem na frente. Aperta, e arrebenta. A: o voo. P1: r e o angulo da volta. P2: sx e o quanto apertou.
    P3: sx e o quanto ja arrebentou."""
    k = {"A": [(0, dict(z=0, x=0, y=0, sx=.06, sy=.06, r=0), "quad"), (.10, dict(z=1, sx=1, sy=1, r=360), "lin"), (.12, dict(z=1, sx=1, sy=1, r=360), "lin")],
         "P1": [(0, dict(z=1, r=90, sx=1), "lin"), (.10, dict(r=90), "vai"), (.44, dict(r=712, sx=1), "lin"), (.62, dict(z=1, r=712, sx=1), "lin")],
         "P2": [(0, dict(z=1, sx=0), "lin"), (.40, dict(sx=0), "entra"), (.47, dict(sx=1), "sai"), (.51, dict(sx=.72), "vai"), (.60, dict(sx=.92), "entra"), (.64, dict(z=1, sx=1.12), "lin")],
         "P3": [(0, dict(z=1, sx=0), "lin"), (.64, dict(sx=0), "sai"), (1.10, dict(z=1, sx=1), "lin")]}
    return .10, 1.12, k


def picote():
    """Uma carga de chumbo fura o contorno de uma carta em volta do alvo; o rasgo liga os furos e a carta tomba deitada na mesa.
    A: a carga no ar. P1: sx e o rasgo. P2: r e o tombo (0 de pe, 90 deitada), sy o quanto ela ja caiu, sx o sumico."""
    k = {"A": [(0, dict(z=0, x=0, y=0, sx=.02, sy=.02, r=0), "lin"), (.08, dict(z=1, sx=1, sy=1), "lin")],
         "P1": [(0, dict(z=1, sx=0), "lin"), (.13, dict(sx=0), "entra"), (.30, dict(z=1, sx=1), "lin")],
         "P2": [(0, dict(z=1, r=0, sy=0, sx=0), "lin"), (.26, dict(r=0, sy=0), "vai"), (.33, dict(r=-7, sy=-.02), "entra"), (.60, dict(r=90, sy=1), "sai"), (.67, dict(r=80, sy=1), "entra"),
                (.74, dict(r=90, sy=1), "lin"), (.94, dict(sx=0, r=90, sy=1), "vai"), (1.18, dict(z=1, sx=1), "lin")]}
    return .08, 1.20, k


if __name__ == "__main__":
    G.GOLPES = {f.__name__: f for f in (chumbo, corrente, picote)}
    with open(SAIDA, "w", encoding="utf-8") as h:
        json.dump({n: G.anima(n) for n in G.GOLPES}, h, separators=(",", ":"))
    print("GRAVADO", os.path.normpath(SAIDA))
