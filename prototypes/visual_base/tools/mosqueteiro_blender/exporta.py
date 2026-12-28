"""Leva o Mosqueteiro para o jogo: esqueleto e quinze gestos em assets/models/mosqueteiro.glb, pelo Blender aberto (Blender MCP).

    import exporta; exporta.sai()

Mesmo caminho do Anjo (prototypes/visual_base/tools/anjo_blender/exporta.py): os pontos das linhas de giz vao em um texto, na
propriedade "giz" da peca que segura o esqueleto, e scripts/ui/musketeer.gd as redesenha. As oito formas dos olhos viram o lugar
de tres ossos de apoio, que so existem durante a exportacao; o mosqueteiro.blend fica como estava."""
import base64
import json
import os

import bpy
import numpy as np
from mathutils import Vector

import corpo as C

SAIDA = os.path.normpath(os.path.join(C.AQUI, "../../../../assets/models/mosqueteiro.glb"))
OSSOS = ["Copa", "Aba", "AbaD1", "AbaD2", "AbaE1", "AbaE2", "OlhoE", "OlhoD", "Cano1", "Cano2", "Cano3", "Boca", "Clarao", "Coronha"]
FORMAS = [(l, k) for l in "ED" for k in ("fecha", "feliz", "arregala", "triste")]
APOIO = ("Formas1", "Formas2", "Formas3")
SOME = {"Clarao": .03, "Coronha": .067, "Cao": .067, "Gatilho": .067}      # abaixo desta escala do osso, a peca nao aparece
PECAS = ("Copa1", "Aba1", "OlhoE1", "OlhoD1", "Cano1", "BocaFora")        # contornos que o golpe parte em cacos


def no_jogo(p):
    """Do Blender (z para cima) para o Godot (y para cima, z para quem ve)."""
    p = np.asarray(p, float)
    return np.c_[p[:, 0], p[:, 2], -p[:, 1]]


def modificador(ob):
    return next((m for m in ob.modifiers if m.type == "NODES"), None)


def entradas(ob):
    m = modificador(ob)
    ids = {i.name: i.identifier for i in m.node_group.interface.items_tree if i.item_type == "SOCKET" and i.in_out == "INPUT"}
    return {n: float(getattr(m.properties.inputs, ids[n]).value) for n in ("Raio", "Tremor", "Folga", "Fundo", "Frente", "Semente")}


def pontos(ob, raio, tremor, semente):
    """16 numeros por ponto: lugar e raio, 4 pesos, 4 ossos; tremor, semente, olho (1 = E, 2 = D) e escala em que a peca some."""
    me = ob.data
    n = len(me.vertices)
    p, r = np.empty(n * 3, np.float32), np.ones(n, np.float32)
    me.vertices.foreach_get("co", p)
    if "raio" in me.attributes:
        me.attributes["raio"].data.foreach_get("value", r)
    out = np.zeros((n, 16), np.float32)
    out[:, :3], out[:, 3] = no_jogo(p.reshape(-1, 3)), r * raio
    nomes = [g.name for g in ob.vertex_groups]
    for v in me.vertices:
        ws = sorted(((g.weight, OSSOS.index(nomes[g.group])) for g in v.groups if g.weight > 0), reverse=True)[:4]
        s = sum(w for w, _ in ws)
        for i, (w, b) in enumerate(ws):
            out[v.index, 4 + i], out[v.index, 8 + i] = w / s, b
    out[:, 12], out[:, 13] = tremor, semente
    out[:, 14] = {"OlhoE": 1, "OlhoD": 2}.get(ob.name[:5], 0)
    out[:, 15] = next((v for k, v in SOME.items() if ob.name.startswith(k)), 0)
    return out


def giz():
    """Linhas: primeiro ponto, quantos, fechada, folga, fundo, frente. Recuos: ate que indice de tris vale cada recuo."""
    ps, linhas, tris, recuos, pecas, base = [], [], [], [], {}, 0
    for ob in sorted(bpy.context.scene.objects, key=lambda o: o.name):
        if ob.type != "MESH" or ob.name.startswith("Carta") or not modificador(ob):
            continue
        if ob.name.endswith("Fundo"):
            ps.append(pontos(ob, 0, 0, 0))
            for f in ob.data.polygons:
                v = list(f.vertices)
                tris += [x for i in range(1, len(v) - 1) for x in (base + v[0], base + v[i], base + v[i + 1])]
            passo = next(x for x in modificador(ob).node_group.nodes if x.type == "SET_POSITION")
            recuos.append([len(tris), passo.inputs["Offset"].default_value[1]])
        else:
            e = entradas(ob)
            ps.append(pontos(ob, e["Raio"], e["Tremor"], e["Semente"]))
            n = len(ob.data.vertices)
            pares = {tuple(sorted(a.vertices)) for a in ob.data.edges}
            fechado = (0, n - 1) in pares and n > 2
            ini = 0
            for i in range(n):
                if (i, i + 1) not in pares:
                    linhas.append([base + ini, i - ini + 1, int(fechado), e["Folga"], e["Fundo"], e["Frente"]])
                    ini = i + 1
            if ob.name in PECAS:
                pecas[ob.name] = [base, n]
        base += len(ps[-1])
    p = np.vstack(ps)
    print("GIZ", len(p), "pontos,", len(linhas), "linhas,", len(tris) // 3, "triangulos, recuos", recuos, pecas)
    return {"ossos": OSSOS, "pontos": base64.b64encode(p.astype("<f4").tobytes()).decode(), "linhas": linhas, "tris": tris, "recuos": recuos,
            "olho": [C.OLHO[0], C.OLHO[1], C.K], "pecas": [pecas[k] for k in PECAS]}


def apoia(arm):
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for n in APOIO:
        o = arm.data.edit_bones.new(n)
        o.head, o.tail, o.use_deform = (0, 0, 0), (0, 0, .1), False
        o.align_roll(Vector((0, -1, 0)))
    bpy.ops.object.mode_set(mode="OBJECT")
    for i, (l, k) in enumerate(FORMAS):
        d = arm.pose.bones[APOIO[i // 3]].driver_add("location", i % 3).driver
        v = d.variables.new()
        v.name = "v"
        v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["Olho%s"]["%s"]' % (l, k)
        d.expression = "v"


def desapoia(arm):
    for i in range(len(FORMAS)):
        arm.pose.bones[APOIO[i // 3]].driver_remove("location", i % 3)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for n in APOIO:
        arm.data.edit_bones.remove(arm.data.edit_bones[n])
    bpy.ops.object.mode_set(mode="OBJECT")


def sai():
    arm, sc = bpy.data.objects["Mosq"], bpy.context.scene
    dados = json.dumps(giz(), separators=(",", ":"))
    me = bpy.data.meshes.new("Giz")
    me.from_pydata([(0, 0, 0), (.01, 0, 0), (0, 0, .01)], [], [(0, 1, 2)])
    ob = bpy.data.objects.new("Giz", me)
    sc.collection.objects.link(ob)
    ob.parent = arm
    ob["giz"] = dados
    ob.vertex_groups.new(name="Root").add([0, 1, 2], 1, "REPLACE")
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    apoia(arm)
    try:
        for o in bpy.context.view_layer.objects:
            o.select_set(o in (arm, ob))
        op = bpy.ops.export_scene.gltf
        quer = dict(filepath=SAIDA, export_format="GLB", use_selection=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_step=1,
                    export_extras=True, export_yup=True, export_anim_slide_to_zero=True, export_optimize_animation_size=True, export_morph=False, export_materials="NONE",
                    export_def_bones=False, export_frame_range=False)
        tem = {p.identifier for p in op.get_rna_type().properties}
        print("SEM ESTA OPCAO:", sorted(set(quer) - tem))
        op(**{k: v for k, v in quer.items() if k in tem})
    finally:
        desapoia(arm)
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)
    print("GLB", SAIDA, os.path.getsize(SAIDA))


def confere(nome, quadros):
    """Lugar da ponta de cada osso nestes quadros, nos eixos do Godot, e as formas dos olhos, para comparar com o jogo."""
    arm, a = bpy.data.objects["Mosq"], bpy.data.actions[nome]
    arm.animation_data.action, arm.animation_data.action_slot = a, a.slots[0]
    out = {}
    for f in quadros:
        bpy.context.scene.frame_set(f)
        out[f] = {b: np.round(no_jogo([arm.pose.bones[b].tail])[0], 4).tolist() for b in ("Copa", "AbaE2", "AbaD2", "OlhoE", "Boca", "Coronha", "Carta")}
        out[f]["formas"] = [round(float(arm.pose.bones["Olho" + l][k]), 4) for l, k in FORMAS]
    return out
