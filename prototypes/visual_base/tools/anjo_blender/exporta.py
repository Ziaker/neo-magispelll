"""Leva o Anjo para o jogo: esqueleto e quinze gestos em assets/models/anjo.glb, pelo Blender aberto (Blender MCP).

    import exporta; exporta.sai()

As linhas de giz sao Geometry Nodes e nao cabem num glb: os pontos delas vao em um texto, na propriedade "giz" da
peca que segura o esqueleto, e scripts/ui/angel.gd as redesenha. As formas da aureola e a grossura dos tracos viram o
lugar de tres ossos de apoio. Eles so existem durante a exportacao; o anjo.blend fica como estava."""
import base64
import json
import os

import bpy
import numpy as np

import anima as A
import corpo as C

SAIDA = os.path.normpath(os.path.join(A.AQUI, "../../../../assets/models/anjo.glb"))
OSSOS = ["Aureola"] + ["Traco%s%d" % (l, i) for l in "EMD" for i in (1, 2, 3)] + [o[0] + l for l in "DE" for o in C.OSSOS_ASA]
APOIO = {"Formas1": ("so*cos(t+%.5f)" % C.INCLINA, "so*sin(t+%.5f)" % C.INCLINA, "arco"), "Formas2": ("cuia", "onda", "bico"), "Formas3": ("gE-1", "gM-1", "gD-1")}
FONTES = {"so": ("Aureola", '["sorriso"]'), "t": ("Aureola", ".rotation_euler[0]"), **{k: ("Aureola", '["%s"]' % k) for k in ("arco", "cuia", "onda", "bico")},
          **{"g" + l: ("Traco" + l, '["grosso"]') for l in "EMD"}}


def no_jogo(p):
    """Do Blender (z para cima) para o Godot (y para cima, z para quem ve)."""
    p = np.asarray(p, float)
    return np.c_[p[:, 0], p[:, 2], -p[:, 1]]


def entradas(ob):
    m = next(m for m in ob.modifiers if m.type == "NODES" and m.node_group.name == "Giz")
    ids = {i.name: i.identifier for i in m.node_group.interface.items_tree if i.item_type == "SOCKET" and i.in_out == "INPUT"}
    return {n: float(getattr(m.properties.inputs, ids[n]).value) for n in ("Raio", "Tremor", "Folga", "Fundo", "Frente", "Semente")}


def pontos(ob, raio, tremor, semente, forma=0, grosso=0):
    """16 numeros por ponto: lugar e raio, 4 pesos, 4 ossos; tremor, semente, angulo na aureola + 1 e traco que engorda."""
    me = ob.data
    n = len(me.vertices)
    p, r = np.empty(n * 3, np.float32), np.ones(n, np.float32)
    me.vertices.foreach_get("co", p)
    me.attributes["raio"].data.foreach_get("value", r)
    out = np.zeros((n, 16), np.float32)
    out[:, :3], out[:, 3] = no_jogo(p.reshape(-1, 3)), r * raio
    nomes = [g.name for g in ob.vertex_groups]
    for v in me.vertices:
        ws = sorted(((g.weight, OSSOS.index(nomes[g.group])) for g in v.groups), reverse=True)[:4]
        s = sum(w for w, _ in ws)
        for i, (w, b) in enumerate(ws):
            out[v.index, 4 + i], out[v.index, 8 + i] = w / s, b
    out[:, 12], out[:, 13], out[:, 15] = tremor, semente, grosso
    if forma:
        out[:, 14] = np.arange(n) * 2 * np.pi / n + 1
    return out


def giz():
    """Todas as linhas e o recheio das asas em uma lista so de pontos."""
    ps, linhas, tris, base = [], [], [], 0
    for nome in ["Aureola", "TracoE", "TracoM", "TracoD"] + ["Asa%s%s" % (l, k) for l in "DE" for k in ("1", "2", "Riscado", "Fundo")]:
        ob = bpy.data.objects[nome]
        if nome.endswith("Fundo"):
            ps.append(pontos(ob, 0, 0, 0))
            for f in ob.data.polygons:
                v = list(f.vertices)
                tris += [x for i in range(1, len(v) - 1) for x in (base + v[0], base + v[i], base + v[i + 1])]
        else:
            e = entradas(ob)
            raio = {"E": .036, "M": .040, "D": .037}[nome[-1]] if nome.startswith("Traco") else e["Raio"]    # o do traco tem driver
            ps.append(pontos(ob, raio, e["Tremor"], e["Semente"], nome == "Aureola", "EMD".index(nome[-1]) + 1 if nome.startswith("Traco") else 0))
            n = len(ob.data.vertices)
            segue = np.zeros(n, int) - 1
            for a in ob.data.edges:                                  # fio(): cada ponto liga no seguinte; fechado, o ultimo volta ao primeiro
                i, j = sorted(a.vertices)
                if j == i + 1:
                    segue[i] = j
            ini = 0
            fechado = any(sorted(a.vertices) == [0, n - 1] for a in ob.data.edges) and n > 2
            for i in range(n):
                if segue[i] < 0:
                    linhas.append([base + ini, i - ini + 1, int(fechado), e["Folga"], e["Fundo"], e["Frente"]])
                    ini = i + 1
        base += len(ps[-1])
    p = np.vstack(ps)
    print("GIZ", len(p), "pontos,", len(linhas), "linhas,", len(tris) // 3, "triangulos")
    return {"ossos": OSSOS, "pontos": base64.b64encode(p.astype("<f4").tobytes()).decode(), "linhas": linhas, "tris": tris,
            "aro": {"raio": C.R, "inclina": C.INCLINA, "centro": no_jogo([C.CENTRO])[0].tolist()}}


def apoia(arm):
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for n in APOIO:
        o = arm.data.edit_bones.new(n)
        o.head, o.tail, o.use_deform = (0, 0, 0), (0, 0, .1), False
        o.align_roll(C.Vector((0, -1, 0)))
    bpy.ops.object.mode_set(mode="OBJECT")
    for n, contas in APOIO.items():
        for i, conta in enumerate(contas):
            d = arm.pose.bones[n].driver_add("location", i).driver
            for f, (osso, prop) in FONTES.items():
                if f in conta.replace("sin", "").replace("cos", ""):
                    v = d.variables.new()
                    v.name = f
                    v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["%s"]%s' % (osso, prop)
            d.expression = conta


def desapoia(arm):
    for n in APOIO:
        for i in range(3):
            arm.pose.bones[n].driver_remove("location", i)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for n in APOIO:
        arm.data.edit_bones.remove(arm.data.edit_bones[n])
    bpy.ops.object.mode_set(mode="OBJECT")


def sai():
    arm, sc = A.arm(), bpy.context.scene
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
        A.usa("idle")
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
        A.usa("idle")
    print("GLB", SAIDA, os.path.getsize(SAIDA))


def confere(nome, quadros):
    """Lugar de cada osso de controle nestes quadros, ja nos eixos do Godot, para comparar com o jogo."""
    arm = A.arm()
    A.usa(nome)
    out = {}
    for f in quadros:
        bpy.context.scene.frame_set(f)
        out[f] = {b: np.round(no_jogo([arm.pose.bones[b].tail])[0], 4).tolist() for b in ("Aureola", "TracoM3", "Pena1bD", "Pena3bE", "Carta")}
    return out
