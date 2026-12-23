"""Anima a Besta, confere cada acao com o Motion Lens e o Direction Lines e exporta o GLB.

Uso: blender -b --factory-startup --python animate_besta.py -- <pasta dos modelos> [pasta das evidencias]

So o icone (olhos e boca) aparece no jogo; o corpo e da cor do vazio. Por isso o que conta e o
percurso da cabeca, a expressao do rosto e a mao direita, que segura a carta.
Sem pasta de evidencias, apenas exporta.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import build_characters as build  # noqa: E402

EVIDENCE = build.PREVIEW
L, B = "LINEAR", "BEZIER"


def eyes(y, x=1.0):
    return {"EyeL": {"s": (x, y, 1)}, "EyeR": {"s": (x, y, 1)}}


def mouth(y, x=1.0, roll=0.0, drop=0.0):
    return {"Mouth": {"s": (x, y, 1), "r": (0, roll, 0), "t": (0, 0, -drop)}}


REST = {}

# Cada chave: (quadro, como sai dela, pose). "t" = deslocamento em metros, "r" = graus em X, Y e Z,
# "s" = escala do osso. X positivo e a direita da tela; Y negativo vem para a camera.
CLIPS = {
    # A espreita: dois respiros diferentes, gingado, duas piscadas e um tique de cabeca.
    "idle": {"profile": "STYLIZED_CARTOON", "loop": True, "keys": [
        (1, B, {"Hips": {"t": (0, 0, 0)}, "Spine": (2, 0, 0), "Head": (-2, 0, 5), "Tail": (0, 0, 14), **mouth(1.0)}),
        (22, B, {"Hips": {"t": (0.16, -0.10, 0.20), "r": (0, 0, 7)}, "Spine": (-4, 5, 0), "Head": (4, -10, -12), "Tail": (4, 0, -6), **mouth(0.86, 1.07)}),
        (42, B, {"Hips": {"t": (0.03, 0.06, -0.06)}, "Spine": (3, 0, 0), "Head": (-3, 3, 8), "Tail": (-3, 0, -16), **mouth(1.14)}),
        (62, L, {"Hips": {"t": (-0.17, -0.08, 0.14), "r": (0, 0, -7)}, "Spine": (-3, -5, 0), "Head": (3, 7, 12), "Tail": (2, 0, 4), **mouth(0.88, 1.06)}),
        (65, B, {"Hips": {"t": (-0.21, -0.14, 0.10), "r": (0, 0, -8)}, "Spine": (-3, -6, 0), "Head": (4, 23, 15), "Tail": (2, 0, 6), **mouth(1.32, 1.08, 6)}),
        (82, L, {"Hips": {"t": (-0.19, -0.18, 0.06), "r": (0, 0, -8)}, "Spine": (-2, -6, 0), "Head": (4, 25, 17), "Tail": (2, 0, 10), **mouth(1.26, 1.08, 6)}),
        (86, B, {"Hips": {"t": (-0.08, 0.04, -0.02), "r": (0, 0, -3)}, "Spine": (1, -1, 0), "Head": (-3, -5, 2), "Tail": (0, 0, 14), **mouth(0.94)}),
        (104, B, {"Hips": {"t": (0.05, -0.05, 0.12), "r": (0, 0, 3)}, "Spine": (-2, 2, 0), "Head": (1, -3, -3), "Tail": (0, 0, 2), **mouth(1.06, 1.03)}),
        (121, B, {"Hips": {"t": (0, 0, 0)}, "Spine": (2, 0, 0), "Head": (-2, 0, 5), "Tail": (0, 0, 14), **mouth(1.0)}),
    ], "extra": {eye: [(1, B, {"s": (1, 1, 1)}), (30, L, {"s": (1, 1, 1)}), (32, L, {"s": (1.12, 0.10, 1)}), (35, B, {"s": (0.96, 1.14, 1)}), (41, B, {"s": (1, 1, 1)}),
                       (63, L, {"s": (1, 1, 1)}), (65, B, {"s": (1.06, 0.58, 1)}), (83, L, {"s": (1.06, 0.58, 1)}), (85, L, {"s": (1.12, 0.10, 1)}), (88, B, {"s": (0.97, 1.12, 1)}),
                       (121, B, {"s": (1, 1, 1)})] for eye in ("EyeL", "EyeR")}},

    # Pensa na jogada: semicerra os olhos e encara um slot de cada vez.
    "look": {"profile": "STYLIZED_CARTOON", "loop": True, "keys": [
        (1, L, {"Hips": {"t": (0, -0.25, -0.06)}, "Spine": (8, 0, 0), "Head": (6, 0, 0), **eyes(0.60, 1.06), **mouth(0.80)}),
        (4, B, {"Hips": {"t": (-0.24, -0.30, -0.08), "r": (0, 0, -7)}, "Spine": (8, -4, -4), "Head": (6, -10, -15), **eyes(0.52, 1.08), **mouth(0.76, 1.0, -5)}),
        (18, L, {"Hips": {"t": (-0.27, -0.32, -0.09), "r": (0, 0, -8)}, "Spine": (8, -4, -5), "Head": (7, -11, -17), **eyes(0.50, 1.08), **mouth(0.76, 1.0, -5)}),
        (21, B, {"Hips": {"t": (0.24, -0.30, -0.08), "r": (0, 0, 7)}, "Spine": (8, 4, 4), "Head": (6, 10, 15), **eyes(0.52, 1.08), **mouth(0.76, 1.0, 5)}),
        (36, L, {"Hips": {"t": (0.27, -0.32, -0.09), "r": (0, 0, 8)}, "Spine": (8, 4, 5), "Head": (7, 11, 17), **eyes(0.50, 1.08), **mouth(0.76, 1.0, 5)}),
        (39, B, {"Hips": {"t": (0, -0.45, -0.02)}, "Spine": (6, 0, 0), "Head": (2, 0, 0), **eyes(0.44, 1.12), **mouth(1.50, 1.10)}),
        (54, B, {"Hips": {"t": (0, -0.48, 0.00)}, "Spine": (6, 0, 0), "Head": (0, 0, 0), **eyes(0.42, 1.12), **mouth(1.56, 1.12)}),
        (61, B, {"Hips": {"t": (0, -0.25, -0.06)}, "Spine": (8, 0, 0), "Head": (6, 0, 0), **eyes(0.60, 1.06), **mouth(0.80)}),
    ]},

    # Lancar 1, rasante: afunda, recua o braco por baixo e solta rente a mesa.
    "throw_low": {"profile": "STRIKE_COMBAT", "release": 14, "keys": [
        (1, B, REST),
        (7, B, {"Hips": {"t": (0.34, 0.60, -0.26), "r": (6, 0, -13)}, "Spine": (10, 5, -13), "Head": (-8, 12, 14), "RightArm": (16, 44, 0), "RightForeArm": (4, 0, 0),
                "LeftArm": (-40, 0, 0), "Tail": (0, 0, 30), **eyes(0.60, 1.08), **mouth(0.70, 0.92)}),
        (12, L, {"Hips": {"t": (0.42, 0.78, -0.36), "r": (8, 0, -16)}, "Spine": (12, 6, -16), "Head": (-10, 16, 17), "RightArm": (22, 54, 0), "RightForeArm": (6, 0, 0),
                 "LeftArm": (-46, 0, 0), "Tail": (0, 0, 36), **eyes(0.50, 1.10), **mouth(0.64, 0.90)}),
        (14, B, {"Hips": {"t": (-0.34, -1.50, -0.34), "r": (12, 0, 18)}, "Spine": (16, -6, 16), "Head": (-20, -14, -20), "RightArm": (-52, 22, 0), "RightForeArm": (-6, 0, 0),
                 "LeftArm": (40, 0, 0), "Tail": (0, 0, -30), **eyes(1.34, 1.06), **mouth(1.70, 1.12)}),
        (17, B, {"Hips": {"t": (-0.42, -1.86, -0.30), "r": (14, 0, 23)}, "Spine": (18, -8, 20), "Head": (-24, -19, -25), "RightArm": (-84, 14, 0), "RightForeArm": (-18, 0, 0),
                 "LeftArm": (50, 0, 0), "Tail": (0, 0, -40), **eyes(1.22, 1.04), **mouth(1.86, 1.14)}),
        (25, B, {"Hips": {"t": (-0.28, -1.25, -0.20), "r": (8, 0, 14)}, "Spine": (12, -4, 12), "Head": (-16, -10, -14), "RightArm": (-60, 10, 0), "RightForeArm": (-14, 0, 0),
                 "LeftArm": (32, 0, 0), "Tail": (0, 0, -20), **eyes(0.82), **mouth(1.40, 1.10)}),
        (39, B, REST),
    ]},

    # Lancar 2, giro: enrola o corpo para um lado e chicoteia para o outro.
    "throw_spin": {"profile": "STRIKE_COMBAT", "release": 15, "keys": [
        (1, B, REST),
        (8, B, {"Hips": {"t": (-0.42, 0.35, 0.04), "r": (0, 0, 34)}, "Spine": (4, 0, 26), "Head": (0, -16, -36), "RightArm": (-66, 0, 58), "RightForeArm": (-12, 0, 24),
                "LeftArm": (12, -10, 0), "Tail": (0, 0, -34), **eyes(0.60, 1.06), **mouth(0.74, 0.94, -7)}),
        (13, L, {"Hips": {"t": (-0.54, 0.44, 0.06), "r": (0, 0, 42)}, "Spine": (4, 0, 30), "Head": (0, -20, -42), "RightArm": (-70, 0, 64), "RightForeArm": (-14, 0, 28),
                 "LeftArm": (16, -14, 0), "Tail": (0, 0, -42), **eyes(0.50, 1.08), **mouth(0.68, 0.92, -9)}),
        (15, B, {"Hips": {"t": (0.58, -1.10, 0.02), "r": (0, 0, -36)}, "Spine": (6, 0, -28), "Head": (-3, 22, 42), "RightArm": (-78, 0, -44), "RightForeArm": (-4, 0, -10),
                 "LeftArm": (20, 40, 0), "Tail": (0, 0, 40), **eyes(1.36, 1.05), **mouth(1.60, 1.10, 10)}),
        (18, B, {"Hips": {"t": (0.76, -1.34, 0.00), "r": (0, 0, -44)}, "Spine": (6, 0, -34), "Head": (-3, 29, 52), "RightArm": (-70, 0, -62), "RightForeArm": (0, 0, -18),
                 "LeftArm": (24, 48, 0), "Tail": (0, 0, 52), **eyes(1.18, 1.04), **mouth(1.74, 1.12, 13)}),
        (26, B, {"Hips": {"t": (0.44, -0.86, 0.02), "r": (0, 0, -26)}, "Spine": (4, 0, -20), "Head": (-2, 14, 30), "RightArm": (-44, 0, -38), "RightForeArm": (-6, 0, -8),
                 "LeftArm": (14, 26, 0), "Tail": (0, 0, 24), **eyes(0.82), **mouth(1.32, 1.08, 6)}),
        (40, B, REST),
    ]},

    # Lancar 3, cometa: empina com a carta la no alto e arremessa de cima para baixo. O corpo sai
    # para a direita da tela, para o rosto nao ficar atras da carta que paira a esquerda.
    "throw_high": {"profile": "STRIKE_COMBAT", "release": 16, "keys": [
        (1, B, REST),
        (8, B, {"Hips": {"t": (0.30, 0.55, 0.06), "r": (-5, 0, -5)}, "Spine": (-9, 8, -5), "Head": (-2, 12, 8), "RightArm": (-140, 34, 0), "RightForeArm": (-8, 0, 0),
                "LeftArm": (-30, -18, 0), "Tail": (20, 0, 0), **eyes(1.12), **mouth(1.40, 1.04)}),
        (14, L, {"Hips": {"t": (0.38, 0.74, 0.12), "r": (-7, 0, -7)}, "Spine": (-12, 10, -6), "Head": (-3, 16, 10), "RightArm": (-150, 36, 0), "RightForeArm": (-12, 0, 0),
                 "LeftArm": (-38, -22, 0), "Tail": (26, 0, 0), **eyes(1.26), **mouth(1.66, 1.06)}),
        (16, B, {"Hips": {"t": (0.56, -1.40, -0.30), "r": (11, 0, -6)}, "Spine": (15, 6, -6), "Head": (-14, 10, 8), "RightArm": (-76, 6, 0), "RightForeArm": (-6, 0, 0),
                 "LeftArm": (34, 0, 0), "Tail": (-24, 0, 0), **eyes(0.74, 1.10), **mouth(0.66, 1.12)}),
        (19, B, {"Hips": {"t": (0.72, -1.70, -0.42), "r": (14, 0, -7)}, "Spine": (20, 8, -7), "Head": (-20, 14, 10), "RightArm": (-34, 4, 0), "RightForeArm": (-4, 0, 0),
                 "LeftArm": (44, 0, 0), "Tail": (-32, 0, 0), **eyes(0.62, 1.12), **mouth(0.60, 1.14)}),
        (27, B, {"Hips": {"t": (0.62, -1.25, -0.26), "r": (8, 0, -4)}, "Spine": (12, 4, -4), "Head": (-12, 6, 6), "RightArm": (-22, 4, 0), "RightForeArm": (-8, 0, 0),
                 "LeftArm": (26, 0, 0), "Tail": (-14, 0, 0), **eyes(0.88), **mouth(1.30, 1.06)}),
        (41, B, REST),
    ]},

    # A sua carta bateu na mesa: leva um susto e depois desconfia.
    "react": {"profile": "STYLIZED_CARTOON", "keys": [
        (1, L, REST),
        # O queixo cai: a boca encolhe e desce, para nao encostar nos olhos arregalados.
        (3, B, {"Hips": {"t": (0, 0.80, 0.14), "r": (-3, 0, 0)}, "Spine": (-6, 0, 0), "Head": (-3, -9, 0), "LeftArm": (-60, -30, 0), "RightArm": (-60, 30, 0), "Tail": (-26, 0, 0),
                **eyes(1.50, 1.12), **mouth(0.86, 0.66, 0, 0.26)}),
        (9, L, {"Hips": {"t": (0, 0.86, 0.17), "r": (-3, 0, 0)}, "Spine": (-7, 0, 0), "Head": (-3, -11, 0), "LeftArm": (-64, -32, 0), "RightArm": (-64, 32, 0), "Tail": (-30, 0, 0),
                **eyes(1.56, 1.14), **mouth(0.80, 0.62, 0, 0.30)}),
        (12, B, {"Hips": {"t": (0.05, -0.40, -0.12)}, "Spine": (12, 0, 0), "Head": (4, 13, 0), "LeftArm": (-10, 0, 0), "RightArm": (-10, 0, 0), "Tail": (8, 0, 14),
                 **eyes(0.46, 1.12), **mouth(0.84, 1.0, 7)}),
        (22, B, {"Hips": {"t": (0.06, -0.46, -0.10)}, "Spine": (12, 0, 0), "Head": (3, 15, 0), "LeftArm": (-10, 0, 0), "RightArm": (-10, 0, 0), "Tail": (8, 0, 18),
                 **eyes(0.42, 1.12), **mouth(0.80, 1.0, 8)}),
        (32, B, REST),
    ]},

    # Venceu: joga a cabeca para tras e gargalha em quatro golpes.
    "laugh": {"profile": "STYLIZED_CARTOON", "keys": [
        (1, B, REST),
        (5, L, {"Hips": {"t": (0, 0.10, -0.24)}, "Spine": (20, 0, 0), "Head": (12, 0, 0), **eyes(0.50, 1.08), **mouth(0.66, 1.06)}),
        (8, L, {"Hips": {"t": (0, -0.50, 0.16)}, "Spine": (-14, 0, 0), "Head": (-14, 9, 0), "LeftArm": (-20, -34, 0), "RightArm": (-20, 34, 0), **eyes(0.36, 1.22), **mouth(2.05, 1.18, 4)}),
        (11, L, {"Hips": {"t": (0.05, -0.55, 0.02)}, "Spine": (-6, 0, 0), "Head": (-6, 6, 0), "LeftArm": (-16, -28, 0), "RightArm": (-16, 28, 0), **eyes(0.42, 1.18), **mouth(1.20, 1.14, 3)}),
        (14, L, {"Hips": {"t": (-0.05, -0.60, 0.20)}, "Spine": (-17, 0, 0), "Head": (-15, -10, 0), "LeftArm": (-22, -38, 0), "RightArm": (-22, 38, 0), **eyes(0.32, 1.24), **mouth(2.20, 1.20, -4)}),
        (17, L, {"Hips": {"t": (-0.02, -0.55, 0.04)}, "Spine": (-7, 0, 0), "Head": (-6, -6, 0), "LeftArm": (-16, -28, 0), "RightArm": (-16, 28, 0), **eyes(0.42, 1.18), **mouth(1.20, 1.14, -3)}),
        (20, L, {"Hips": {"t": (0.05, -0.60, 0.20)}, "Spine": (-17, 0, 0), "Head": (-15, 11, 0), "LeftArm": (-22, -38, 0), "RightArm": (-22, 38, 0), **eyes(0.32, 1.24), **mouth(2.15, 1.20, 5)}),
        (24, L, {"Hips": {"t": (0.02, -0.50, 0.04)}, "Spine": (-6, 0, 0), "Head": (-5, 6, 0), "LeftArm": (-14, -24, 0), "RightArm": (-14, 24, 0), **eyes(0.44, 1.16), **mouth(1.25, 1.12, 3)}),
        (28, B, {"Hips": {"t": (-0.03, -0.50, 0.12)}, "Spine": (-12, 0, 0), "Head": (-10, -7, 0), "LeftArm": (-16, -28, 0), "RightArm": (-16, 28, 0), **eyes(0.40, 1.18), **mouth(1.75, 1.16, -3)}),
        (38, B, {"Hips": {"t": (0, -0.35, 0.02)}, "Spine": (2, 0, 0), "Head": (2, 0, 0), **eyes(0.60, 1.08), **mouth(1.30, 1.12)}),
        (50, B, REST),
    ]},

    # Perdeu: e jogada para tras, treme, desaba e volta com raiva.
    "hurt": {"profile": "STRIKE_COMBAT", "keys": [
        (1, L, REST),
        (3, L, {"Hips": {"t": (0.80, 1.60, 0.12), "r": (-4, 0, 10)}, "Spine": (-8, 14, 6), "Head": (-6, 36, 2), "LeftArm": (-70, -30, 0), "RightArm": (-70, 30, 0), "Tail": (-30, 0, -20),
                **eyes(0.30, 1.30), **mouth(2.10, 0.92, 14)}),
        (5, L, {"Hips": {"t": (0.56, 1.80, 0.26), "r": (-4, 0, 6)}, "Spine": (-9, 11, 4), "Head": (-7, 28, 0), "LeftArm": (-74, -32, 0), "RightArm": (-74, 32, 0), "Tail": (-34, 0, -10),
                **eyes(0.24, 1.36), **mouth(2.30, 0.90, 10)}),
        (7, L, {"Hips": {"t": (0.82, 1.76, 0.10), "r": (-4, 0, 10)}, "Spine": (-8, 14, 6), "Head": (-6, 38, 2), "LeftArm": (-72, -30, 0), "RightArm": (-72, 30, 0), "Tail": (-32, 0, -20),
                **eyes(0.30, 1.30), **mouth(2.05, 0.92, 14)}),
        (10, B, {"Hips": {"t": (0.62, 1.70, 0.16), "r": (-4, 0, 7)}, "Spine": (-8, 12, 4), "Head": (-6, 31, 1), "LeftArm": (-70, -30, 0), "RightArm": (-70, 30, 0), "Tail": (-30, 0, -14),
                 **eyes(0.26, 1.32), **mouth(2.00, 0.94, 11)}),
        (17, B, {"Hips": {"t": (0.24, 0.50, -0.42), "r": (5, 0, 3)}, "Spine": (13, 5, 2), "Head": (12, 14, 1), "LeftArm": (16, 0, 0), "RightArm": (16, 0, 0), "Tail": (20, 0, 0),
                 **eyes(0.42, 1.10), **mouth(0.70, 0.90, 5)}),
        (24, L, {"Hips": {"t": (0.18, 0.42, -0.48), "r": (5, 0, 3)}, "Spine": (15, 4, 2), "Head": (14, 11, 1), "LeftArm": (18, 0, 0), "RightArm": (18, 0, 0), "Tail": (24, 0, 0),
                 **eyes(0.36, 1.10), **mouth(0.64, 0.90, 4)}),
        (27, B, {"Hips": {"t": (0, -1.10, 0.04)}, "Spine": (8, 0, 0), "Head": (-4, 0, 0), "LeftArm": (-20, -30, 0), "RightArm": (-20, 30, 0), "Tail": (-8, 0, 0),
                 **eyes(0.74, 1.22), **mouth(2.00, 1.18)}),
        (38, B, {"Hips": {"t": (0, -1.00, 0.00)}, "Spine": (7, 0, 0), "Head": (-3, 0, 0), "LeftArm": (-18, -26, 0), "RightArm": (-18, 26, 0), "Tail": (-6, 0, 0),
                 **eyes(0.66, 1.22), **mouth(1.84, 1.18)}),
        (52, B, REST),
    ]},
}

# O quadril sai na frente e as pontas chegam depois: o mesmo desenho de chaves, deslocado.
LAG = {"Hips": -1, "LeftArm": 1, "RightForeArm": 1, "LeftForeArm": 2, "Mouth": 1, "Tail": 2}


def curves(action):
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                yield from bag.fcurves


def clip(arm, name, spec):
    action = bpy.data.actions.new(name)
    arm.animation_data.action = action
    last = spec["keys"][-1][0]
    ease = {}
    for bone in arm.pose.bones:
        track = spec.get("extra", {}).get(bone.name)
        if track is None:
            lag = LAG.get(bone.name, 0)
            track = [(f if f in (1, last) else min(max(f + lag, 2), last - 1), e, pose.get(bone.name, {})) for f, e, pose in spec["keys"]]
        if not any(v for _, _, v in track):
            continue
        m = bone.bone.matrix_local.to_3x3()
        before = Quaternion()
        for frame, how, v in track:
            v = v if isinstance(v, dict) else {"r": v}
            rx, ry, rz = (math.radians(a) for a in v.get("r", (0, 0, 0)))
            q = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rx, 3, "X")
            q = (m.inverted() @ q @ m).to_quaternion()
            if q.dot(before) < 0:
                q.negate()
            before = q
            bone.rotation_quaternion = q
            bone.location = m.inverted() @ Vector(v.get("t", (0, 0, 0)))
            bone.scale = v.get("s", (1, 1, 1))
            for path in ("rotation_quaternion", "location", "scale"):
                bone.keyframe_insert(path, frame=frame)
            ease[bone.name, frame] = how
    for fc in curves(action):
        bone = fc.data_path.split('"')[1]
        for kp in fc.keyframe_points:
            kp.interpolation = ease[bone, round(kp.co.x)]
            kp.handle_left_type = kp.handle_right_type = "AUTO_CLAMPED"
        fc.update()
    return action


def push_to_nla(arm, action):
    """O exportador le uma faixa NLA por acao."""
    track = arm.animation_data.nla_tracks.new()
    track.name = action.name
    track.strips.new(action.name, int(action.frame_range[0]), action)
    track.mute = True


# ------------------------------------------------------------------- evidencias

def addons():
    folder = os.path.join(os.environ["APPDATA"], "Blender Foundation", "Blender", "5.2", "scripts", "addons")
    sys.path.insert(0, folder)
    import direction_lines
    import motion_lens
    motion_lens.register()
    direction_lines.register()
    return motion_lens, direction_lines


def stand_in(arm):
    """Icone e carta de mentira, so para as folhas de quadros."""
    def part(name, bone, pts, color):
        me = bpy.data.meshes.new(name)
        me.from_pydata(pts, [], [tuple(range(len(pts)))])
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = color
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        ob.parent = arm
        ob.modifiers.new("a", "ARMATURE").object = arm
        ob.vertex_groups.new(name=bone).add(range(len(pts)), 1.0, "REPLACE")
        return ob
    red, white = (1, 0.12, 0.12, 1), (0.9, 0.9, 0.95, 1)
    k = 0.95

    def icon(pts):
        return [(x * k, -1.06, 1.95 - y * k) for x, y in pts]
    out = []
    for sx, bone in ((1, "EyeL"), (-1, "EyeR")):
        out.append(part(bone, bone, icon([(sx * x, y) for x, y in [(0.37, -0.24), (0.50, -0.50), (0.87, -0.60), (0.80, -0.34), (0.60, -0.20)]]), red))
    out.append(part("Boca", "Mouth", icon([(-0.82, 0.12), (-0.4, 0.34), (0, 0.42), (0.4, 0.34), (0.82, 0.12), (0.55, 0.86), (0.45, 0.50), (0, 0.62), (-0.45, 0.50), (-0.55, 0.86)]), red))
    out.append(part("Carta", "RightHand", [(-1.35, -0.62, 0.05), (-0.41, -0.62, 0.05), (-0.41, -0.62, 0.72), (-1.35, -0.62, 0.72)], white))
    return out


def all_frames_sheet(arm, body, props, action, path):
    """Todos os quadros vistos pela camera do jogo, com o corpo em cinza escuro."""
    sc = bpy.context.scene
    cam = bpy.data.objects.get("JogoCam") or bpy.data.objects.new("JogoCam", bpy.data.cameras.new("JogoCam"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    cam.data.lens_unit = "FOV"
    cam.data.angle = math.radians(36)
    cam.location = (0, -9.6, 2.6)
    cam.rotation_euler = (Vector((0, -1.05, 1.75)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "MATERIAL"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 220, 220, 100
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.world.color = (0.01, 0.01, 0.012)
    for slot in body.material_slots:
        slot.material.diffuse_color = (0.05, 0.055, 0.07, 1)
    import numpy as np
    from motion_lens_parts.graphs import np_draw_text
    f0, f1 = (int(v) for v in action.frame_range)
    frames = list(range(f0, f1 + 1))
    cols = 10
    rows = -(-len(frames) // cols)
    sheet = np.zeros((rows * 220, cols * 220, 4), dtype=np.float32)
    sheet[..., 3] = 1
    release = CLIPS[action.name].get("release")
    tmp = os.path.join(EVIDENCE, "_quadro.png")
    for i, f in enumerate(frames):
        for o in props:
            if o.name == "Carta":
                o.hide_render = release is None or f > release
        sc.frame_set(f)
        sc.render.filepath = tmp
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(tmp)
        px = np.empty(220 * 220 * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        bpy.data.images.remove(img)
        oy, ox = (rows - 1 - i // cols) * 220, i % cols * 220
        sheet[oy:oy + 220, ox:ox + 220] = px.reshape(220, 220, 4)
        np_draw_text(sheet, ox + 6, oy + 6, str(f) + (" SOLTA" if f == release else ""), (1, 1, 0.3), 2)
    os.remove(tmp)
    out = bpy.data.images.new("folha", cols * 220, rows * 220)
    out.pixels.foreach_set(sheet.ravel())
    out.filepath_raw = path
    out.file_format = "PNG"
    out.save()
    bpy.data.images.remove(out)


def audit(arm, body, props, lens, lines):
    sc = bpy.context.scene
    sc.motion_lens_output_dir = EVIDENCE
    # A Besta paira no vazio: nao ha chao, entao nao ha contato de pe para medir.
    sc.motion_lens_ground_z = -10.0
    sc.motion_lens_analyze_color = False
    sc.motion_lens_bone_map = json.dumps({"EyeL": "EyeL", "EyeR": "EyeR", "Mouth": "Mouth"})
    summary = {}
    for name, spec in CLIPS.items():
        action = bpy.data.actions[name]
        arm.animation_data.action = action
        arm.animation_data.action_slot = action.slots[0]
        f0, f1 = (int(v) for v in action.frame_range)
        sc.frame_start, sc.frame_end = f0, f1
        # Olhos e boca esticam de proposito; a mao tem de estar no pico de velocidade ao soltar a carta.
        contract = {"frame_start": f0, "frame_end": f1, "windows": {"stretch": {"start": f0, "end": f1, "bones": ["EyeL", "EyeR", "Mouth"], "min_deviation": 0.0}}}
        if "release" in spec:
            contract["windows"]["contact"] = {"start": spec["release"] - 1, "end": spec["release"] + 1, "bone": "RightHand"}
        if spec.get("loop"):
            contract["loop_tolerance"] = 0.002
        sc.motion_lens_contract = json.dumps(contract)
        result = lens.analyze_motion(bpy.context, armature_name=arm.name, profile=spec["profile"], use_cache=False, max_issues=400)
        # Estalo = duas chaves a ate 4 quadros com saida linear. Ali o alerta de "pop" e o efeito pedido.
        snaps = set()
        for (a, how, _), (b, _, _) in zip(spec["keys"], spec["keys"][1:]):
            if how == L and b - a <= 4:
                snaps |= set(range(a - 2, b + 4))
        rest = [i for i in result.all_issues if i.severity in ("ALTO", "MEDIO") and not set(range(i.frame, i.frame_end + 1)) & snaps]
        with open(os.path.join(EVIDENCE, f"{name}_motion_lens.txt"), "w", encoding="utf-8") as h:
            h.write(lens.build_report(bpy.context, analysis=result))
            h.write("\n\nFORA DOS ESTALOS (ALTO e MEDIO)\n" + "\n".join(f"  {i.frame_label} {i.kind} {i.bone} {i.detail}" for i in rest))
        lens.render_graphs(bpy.context, output_path=os.path.join(EVIDENCE, f"{name}_graficos.png"), analysis=result)
        all_frames_sheet(arm, body, props, action, os.path.join(EVIDENCE, f"{name}_quadros.png"))
        # Direction Lines: percurso da cabeca e da mao, contra uma curva lisa pelos mesmos pontos.
        for bone in ("Head", "RightHand"):
            bpy.context.view_layer.objects.active = arm
            sc.dl_bone, sc.dl_f0, sc.dl_f1 = bone, f0, spec.get("release", f1) + (2 if "release" in spec else 0)
            bpy.ops.dirlines.new_motion()
        bpy.context.view_layer.objects.active = arm
        report = lines.compare(bpy.context)
        with open(os.path.join(EVIDENCE, f"{name}_direction_lines.txt"), "w", encoding="utf-8") as h:
            h.write(report)
        for ob in list(bpy.data.collections["DL_Guides"].objects):
            bpy.data.objects.remove(ob)
        keys = max(len(fc.keyframe_points) for fc in curves(action))
        summary[name] = {"nota": result.overall_score, "pilares": {k: round(v.score) for k, v in result.category_scores.items()}, "alertas": result.issue_count_total, "fora_dos_estalos": len(rest),
                         "contrato": result.contract["violations"], "chaves_por_osso": keys, "quadros": f1 - f0 + 1}
        print("AUDIT", name, json.dumps(summary[name], ensure_ascii=False))
    with open(os.path.join(EVIDENCE, "resumo.json"), "w", encoding="utf-8") as h:
        json.dump(summary, h, ensure_ascii=False, indent=1)


arm, body = build.build_besta()
arm.animation_data_create()
for name, spec in CLIPS.items():
    clip(arm, name, spec)
if EVIDENCE:
    os.makedirs(EVIDENCE, exist_ok=True)
    lens, lines = addons()
    props = stand_in(arm)
    audit(arm, body, props, lens, lines)
    for ob in props:
        bpy.data.objects.remove(ob)
arm.animation_data.action = None
for name in CLIPS:
    push_to_nla(arm, bpy.data.actions[name])
for pb in arm.pose.bones:
    pb.scale = (1, 1, 1)
build.export("besta", arm, body)
