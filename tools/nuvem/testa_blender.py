"""Prova do Blender da nuvem: abre os personagens, desenha um quadro de cada e exporta os gestos para debug/out/, sem tocar no jogo.
Uso: blender-py tools/nuvem/testa_blender.py    Compara com os .glb de assets/models: mesmos gestos, ossos e valores."""
import importlib.util
import json
import os
import struct
import sys
import time

import bpy
import numpy as np

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
os.environ.setdefault("NEO", RAIZ)
T = os.path.join(RAIZ, "prototypes/visual_base/tools")
S = os.path.join(RAIZ, "debug/out")
os.makedirs(S, exist_ok=True)
open(os.path.join(S, ".gdignore"), "a").close()     # o Godot nao importa o que sai daqui
TIPO = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}
N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def gestos(p):
    b = open(p, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j, bruto = json.loads(b[20:20 + n]), b[28 + n:]

    def le(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        return np.frombuffer(bruto, TIPO[a["componentType"]], a["count"] * N[a["type"]], v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], -1)
    out = {}
    for a in j["animations"]:
        for c in a["channels"]:
            s = a["samplers"][c["sampler"]]
            out[a["name"], j["nodes"][c["target"]["node"]]["name"], c["target"]["path"]] = le(s["input"]), le(s["output"])
    return out


def compara(novo, velho):
    a, b = gestos(novo), gestos(velho)
    pior, onde = 0.0, None
    for k in a.keys() & b.keys():
        t = np.linspace(0, float(min(a[k][0][-1, 0], b[k][0][-1, 0])), 60)
        for i in range(a[k][1].shape[1]):
            if len(a[k][0]) != len(a[k][1]) or len(b[k][0]) != len(b[k][1]):
                continue
            x, y = np.interp(t, a[k][0][:, 0], a[k][1][:, i]), np.interp(t, b[k][0][:, 0], b[k][1][:, i])
            d = float(np.abs(x - y).max())
            if k[2] == "rotation":                       # q e -q sao o mesmo giro
                d = min(d, float(np.abs(x + y).max()))
            if d > pior:
                pior, onde = d, k
    print("  %d gestos (no jogo %d), %d canais (no jogo %d), %d em comum; maior diferenca %.4f em %s" % (
        len({k[0] for k in a}), len({k[0] for k in b}), len(a), len(b), len(a.keys() & b.keys()), pior, onde))


def modulo(pasta, nome):
    s = importlib.util.spec_from_file_location(nome, os.path.join(T, pasta, nome + ".py"))
    m = importlib.util.module_from_spec(s)
    sys.modules[nome] = m
    s.loader.exec_module(m)
    return m


def desenha(nome, quadro):
    sc = bpy.context.scene
    sc.frame_set(quadro)
    sc.render.filepath = os.path.join(S, nome + ".png")
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(sc.render.filepath)
    p = np.array(im.pixels[:]).reshape(-1, 4)
    print("  desenho %s.png %dx%d, %.1f%% da tela com traco" % (nome, *im.size, 100 * (p[:, 3] > .1).mean()))


def simples(nome, pasta, arquivo, jogo):
    t = time.time()
    print(nome)
    bpy.ops.wm.open_mainfile(filepath=os.path.join(T, pasta, arquivo))
    sys.dont_write_bytecode = True
    sys.path.insert(0, os.path.join(T, pasta))
    for m in ("corpo", "anima", "exporta"):
        sys.modules.pop(m, None)
    modulo(pasta, "corpo")
    desenha("blender-" + nome, 40)
    e = modulo(pasta, "exporta")
    e.SAIDA = os.path.join(S, nome + ".glb")
    e.sai()
    sys.path.pop(0)
    compara(e.SAIDA, os.path.join(RAIZ, "assets/models", jogo))
    print("  %.0f s" % (time.time() - t))


def besta():
    t = time.time()
    print("besta")
    bpy.ops.wm.read_factory_settings()
    g = {}
    exec(open(os.path.join(T, "besta_mandibulas/abre.py"), encoding="utf-8").read(), g)
    with g["casa"].dentro(salva=False):
        g["A"].enquadra(g["A"].usa("attack"))
        desenha("blender-besta", 40)
    print("  %.0f s" % (time.time() - t))


simples("mosqueteiro", "mosqueteiro_blender", "mosqueteiro.blend", "mosqueteiro.glb")
simples("anjo", "anjo_blender", "anjo.blend", "anjo.glb")
besta()
print("CONFERE")
