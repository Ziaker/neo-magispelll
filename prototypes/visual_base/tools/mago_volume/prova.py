"""Folha de poses paradas do corpo, para olhar o volume antes de animar."""
import math
import os

import bpy
import numpy as np
from mathutils import Vector

import corpo as C

SAIDA = os.path.join(os.environ["TEMP"], "mago_volume")
G = math.pi / 180


def rampa(x, a, b):
    u = min(1, max(0, (x - a) / (b - a)))
    return u * u * (3 - 2 * u)


_a = np.arange(48) * math.tau / 48
BORDA = {k: C.ponto_aba(_a, 1.0, **v) for k, v in {"": {}, **C.FORMAS_ABA}.items()}


def area_vista(q):
    s = np.stack([q[:, 0], q[:, 2] - C.ALTO], 1) / (C.DIST + q[:, 1])[:, None] * C.DIST
    n = np.roll(s, -1, 0)
    return abs((s[:, 0] * n[:, 1] - s[:, 1] * n[:, 0]).sum()) / 2


REPOUSO = area_vista(BORDA[""])


def vista(arm):
    """Contas que o desenho precisa em cada quadro: quanto da aba se ve, e quanto cada estrela esta de frente."""
    bpy.context.view_layer.update()
    b = arm.pose.bones["Aba"]
    p = BORDA[""] + sum(b[k] * (BORDA[k] - BORDA[""]) for k in C.FORMAS_ABA)
    m = np.array(arm.matrix_world @ b.matrix @ b.bone.matrix_local.inverted())
    q = p @ m[:3, :3].T + m[:3, 3]
    area = area_vista(q)
    lado = m[:3, 0] / np.linalg.norm(m[:3, 0])
    b["vista"] = rampa(area, REPOUSO + .10, REPOUSO + .36)
    b["perfil"] = (1 - b["vista"]) * rampa(abs(lado[0]), .80, .96)
    e = arm.pose.bones["Estrela"]
    m = np.array(arm.matrix_world @ e.matrix)
    d = np.array([0, -C.DIST, C.ALTO]) - m[:3, 3]
    d /= np.linalg.norm(d)
    v = {k: abs(m[:3, i] @ d) / np.linalg.norm(m[:3, i]) for k, i in (("f", 2), ("l", 0), ("t", 1))}   # eixo do osso para fora de cada plano
    for k in v:
        e[k] = float(v[k] == max(v.values()))


def zera(arm):
    for b in arm.pose.bones:
        b.location, b.rotation_euler, b.scale = (0, 0, 0), (0, 0, 0), (1, 1, 1)
    for k in C.FORMAS_ABA:
        arm.pose.bones["Aba"][k] = 0.0


def pose(arm, d):
    """d: {"Osso": {"x","y"(para quem ve),"z","tomba","vira","gira","s"} ou "aba.abre": v}"""
    zera(arm)
    for o, v in d.items():
        if o.startswith("aba."):
            arm.pose.bones["Aba"][o[4:]] = float(v)
            continue
        for b in ([arm.pose.bones[n] for n in C.CAUDA] if o == "Cauda" else [arm.pose.bones[o]]):
            b.location = (v.get("x", 0), v.get("z", 0), v.get("y", 0))
            b.rotation_euler = (v.get("tomba", 0) * G, v.get("vira", 0) * G, v.get("gira", 0) * G)
            b.scale = (v.get("sx", 1) * v.get("s", 1), v.get("sz", 1) * v.get("s", 1), v.get("sy", v.get("sx", 1)) * v.get("s", 1))
    arm.update_tag()
    vista(arm)
    arm.update_tag()
    for ob in arm.children:
        ob.update_tag()
        if ob.data.shape_keys:
            ob.data.shape_keys.update_tag()
    bpy.context.view_layer.update()


def fotografa(arm, poses, nome, cel=400, colunas=5, corte=()):
    os.makedirs(SAIDA, exist_ok=True)
    sc = bpy.context.scene
    sc.render.resolution_percentage = int(cel / C.LADO * 100)
    tira = []
    for i, d in enumerate(poses):
        pose(arm, d)
        p = os.path.join(SAIDA, "_%s_%02d.png" % (nome, i))
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tira.append(p)
    sc.render.resolution_percentage = 100
    zera(arm)
    import subprocess
    r = subprocess.run(["python", os.path.join(os.path.dirname(os.path.abspath(__file__)), "closes.py"), nome, str(len(poses)), str(colunas), *map(str, corte)], capture_output=True, text=True)
    print("FOLHA", nome, r.stderr[-300:])
