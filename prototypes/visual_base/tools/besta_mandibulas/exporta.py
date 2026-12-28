"""Leva a Besta Mandibulas para o jogo: esqueleto e quinze gestos em assets/models/mandibulas.glb, pelo Blender aberto (Blender MCP).

    exec(open(...abre.py).read()); import exporta
    with casa.dentro(salva=False): exporta.sai(A)

Mesmo caminho do Anjo e do Mosqueteiro: os pontos das linhas de giz vao em um texto, na propriedade "giz" da peca que segura o
esqueleto, e scripts/ui/beast.gd as redesenha. A boca abre por formas: cada ponto leva quanto anda em cada uma, e o quanto de cada
forma vira o lugar de oito ossos de apoio, que so existem durante a exportacao."""
import base64
import json
import os

import bpy
import numpy as np
from mathutils import Vector

SAIDA = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../assets/models/mandibulas.glb"))
PECAS = ("Cima", "Baixo", "Olho", "Pupila")
FORMAS = {"Cima": ("fecha", "abre", "bravo", "ri", "triste"), "Baixo": ("fecha", "abre", "bravo", "ri", "triste", "cerra"),
          "Olho": ("bravo", "feliz", "fecha"), "Pupila": ("abre", "ponto", "bravo")}
VAGAS, SOME = 6, 2 * 6 + 5                           # seis numeros por peca; o ultimo do olho diz que ele e a pupila sumiram
FILAS = 4 + VAGAS // 2                               # filas da textura: as quatro de todos e tres de formas
APOIO = ["Formas%d" % (i + 1) for i in range(len(PECAS) * VAGAS // 3)]


def no_jogo(p):
    """Do Blender (z para cima) para o Godot (y para cima, z para quem ve)."""
    p = np.asarray(p, float)
    return np.c_[p[:, 0], p[:, 2], -p[:, 1]]


modificador = lambda ob: next(m for m in ob.modifiers if m.type == "NODES")


def entradas(ob):
    m = modificador(ob)
    ids = {i.name: i.identifier for i in m.node_group.interface.items_tree if i.item_type == "SOCKET" and i.in_out == "INPUT"}
    return {n: float(getattr(m.properties.inputs, ids[n]).value) for n in ("Raio", "Tremor", "Folga", "Fundo", "Frente", "Semente")}


def pontos(ob, peca, base, raio=0, tremor=0, semente=0):
    """28 numeros por ponto: lugar e raio, 4 pesos, 4 ossos; tremor, semente, numero do ponto + 1 e da peca + 1; quanto anda em cada forma."""
    me, n = ob.data, len(ob.data.vertices)

    def lugar(k):
        v = np.empty(n * 3, np.float32)
        me.shape_keys.key_blocks[k].data.foreach_get("co", v)
        return no_jogo(v.reshape(-1, 3))
    r = np.ones(n, np.float32)
    if "raio" in me.attributes:
        me.attributes["raio"].data.foreach_get("value", r)
    out = np.zeros((n, FILAS * 4), np.float32)
    q = PECAS.index(peca)
    out[:, :3], out[:, 3], out[:, 4], out[:, 8] = lugar("Basis"), r * raio, 1, q
    out[:, 12], out[:, 13], out[:, 14], out[:, 15] = tremor, semente, base + np.arange(n) + 1, q + 1
    for i, k in enumerate(FORMAS[peca]):
        if k in me.shape_keys.key_blocks:
            out[:, 16 + 2 * i:18 + 2 * i] = (lugar(k) - out[:, :3])[:, :2]
    return out


def giz(arm):
    """Linhas: primeiro ponto, quantos, fechada, folga, fundo, frente. Recuos: ate que indice de tris vale cada recuo."""
    ps, linhas, tris, recuos, pecas, base = [], [], [], [], [], 0
    obs = {o.name.split(".")[0]: o for o in arm.children}
    for peca in PECAS:
        ob = obs["Bt%sFundo" % peca]                 # cinco filas de cima para baixo; no meio a peca e reta, bastam as duas beiras
        p = pontos(ob, peca, base)
        p = np.stack([p[::5], p[4::5]], 1).reshape(-1, p.shape[1])
        p[:, 14] = base + np.arange(len(p)) + 1
        for i in range(0, len(p) - 2, 2):
            a = base + i
            tris += [a, a + 1, a + 3, a, a + 3, a + 2]
        passo = next(x for x in modificador(ob).node_group.nodes if x.type == "SET_POSITION")
        recuos.append([len(tris), passo.inputs["Offset"].default_value[1]])
        ps.append(p)
        base += len(p)
    for peca in PECAS:
        for k in ("1", "2", "Risco"):
            ob = obs.get("Bt" + peca + k)
            if ob is None:
                continue
            e, n = entradas(ob), len(ob.data.vertices)
            ps.append(pontos(ob, peca, base, e["Raio"], e["Tremor"], e["Semente"]))
            pares = {tuple(sorted(a.vertices)) for a in ob.data.edges}
            fechado, ini = (0, n - 1) in pares and n > 2, 0
            for i in range(n):
                if (i, i + 1) not in pares:
                    linhas.append([base + ini, i - ini + 1, int(fechado), e["Folga"], e["Fundo"], e["Frente"]])
                    ini = i + 1
            if k == "1":
                pecas.append([base, n])
            base += n
    p = np.vstack(ps)
    print("GIZ", p.shape, "pontos,", len(linhas), "linhas,", len(tris) // 3, "triangulos, recuos", recuos, pecas)
    return {"ossos": PECAS, "filas": FILAS, "pontos": base64.b64encode(p.astype("<f4").tobytes()).decode(), "linhas": linhas, "tris": tris, "recuos": recuos, "pecas": pecas}


def imita(de, para):
    for v in de.variables:
        n = para.variables.new()
        n.name, n.targets[0].id, n.targets[0].data_path = v.name, v.targets[0].id, v.targets[0].data_path
    para.expression = de.expression


def apoia(arm):
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for n in APOIO:
        o = arm.data.edit_bones.new(n)
        o.head, o.tail, o.use_deform = (0, 0, 0), (0, 0, .1), False
        o.align_roll(Vector((0, -1, 0)))
    bpy.ops.object.mode_set(mode="OBJECT")
    novo = lambda i: arm.pose.bones[APOIO[i // 3]].driver_add("location", i % 3).driver
    obs = {o.name.split(".")[0]: o for o in arm.children}
    for q, peca in enumerate(PECAS):
        chaves = obs["Bt%s1" % peca].data.shape_keys
        for i, k in enumerate(FORMAS[peca]):         # as mesmas contas que movem a malha
            imita(next(f.driver for f in chaves.animation_data.drivers if f.data_path == 'key_blocks["%s"].value' % k), novo(q * VAGAS + i))
    imita(next(f.driver for f in obs["BtOlho1"].animation_data.drivers if f.data_path == "hide_render"), novo(SOME))


def sai(A):
    """Dentro de casa.dentro(salva=False): nada disto volta para o arquivo."""
    arm, sc = A.arm(), bpy.context.scene
    dados = json.dumps(giz(arm), separators=(",", ":"))
    A.usa("idle")
    A.malhas(False)
    bpy.context.view_layer.update()                  # sem isto entre um passo e outro, o Blender cai
    apoia(arm)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new("Giz")
    me.from_pydata([(0, 0, 0), (.01, 0, 0), (0, 0, .01)], [], [(0, 1, 2)])
    ob = bpy.data.objects.new("Giz", me)
    sc.collection.objects.link(ob)
    ob.parent = arm
    ob["giz"] = dados
    ob.vertex_groups.new(name="Root").add([0, 1, 2], 1, "REPLACE")
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    bpy.context.view_layer.update()
    for a in list(bpy.data.actions):
        if a.name.startswith("mv_"):
            a.name = a.name[3:]
        elif a.name.startswith("le_"):               # a leitura do Motion Lens fica no Blender
            bpy.data.actions.remove(a)
    for o in bpy.context.view_layer.objects:
        o.select_set(o in (arm, ob))
    op = bpy.ops.export_scene.gltf
    quer = dict(filepath=SAIDA, export_format="GLB", use_selection=True, use_active_scene=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_step=1,
                export_extras=True, export_yup=True, export_anim_slide_to_zero=True, export_optimize_animation_size=True, export_morph=False, export_materials="NONE",
                export_def_bones=False, export_frame_range=False)
    tem = {p.identifier for p in op.get_rna_type().properties}
    print("SEM ESTA OPCAO:", sorted(set(quer) - tem))
    op(**{k: v for k, v in quer.items() if k in tem})
    print("GLB", SAIDA, os.path.getsize(SAIDA))


def confere(A, nome, quadros):
    """Ponta de cada osso, nos eixos do Godot, e as formas nestes quadros, para comparar com o jogo."""
    arm = A.arm()
    A.usa(nome)
    out = {}
    for f in quadros:
        bpy.context.scene.frame_set(f)
        out[f] = {b: np.round(no_jogo([arm.pose.bones[b].tail])[0], 3).tolist() for b in PECAS + ("Carta1",)}
        out[f]["formas"] = [[round(float(arm.pose.bones[q][k]), 3) for k in FORMAS[q] if k != "cerra"] for q in PECAS]
    return out
