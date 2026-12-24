"""Leva os gestos do motor para um esqueleto de verdade no Blender, confere que a malha bate com o motor e passa o Motion Lens.

Uso: python exporta.py <poses.npz>                               (fora do Blender: resolve os gestos)
     blender -b --factory-startup --python no_blender.py -- <poses.npz> <saida.blend> [pasta dos relatorios]
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector

sys.dont_write_bytecode = True
args = sys.argv[sys.argv.index("--") + 1:]
D = np.load(args[0], allow_pickle=True)
rest, clips = D["rest"].item(), D["clips"].item()
K, CENTER, PIVOT = rest["K"], rest["CENTER"], rest["PIVOT"]
BASE_Y = -1.05


def place(p, z=0.0):
    return Vector((CENTER[0] + p[0] * K, BASE_Y - z * K, CENTER[1] + p[1] * K))


def turn(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = rest["FPS"]
data = bpy.data.armatures.new("Mago")
arm = bpy.data.objects.new("Mago", data)
sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
bones = {}


def bone(name, at, ang, size, parent, z=0.0):
    b = data.edit_bones.new(name)
    b.head = place(at, z)
    a = math.radians(ang)
    b.tail = b.head + Vector((math.sin(a), 0, math.cos(a))) * size
    b.align_roll(Vector((0, -1, 0)))
    b.use_connect = False
    if parent:
        b.parent = data.edit_bones[parent]
    bones[name] = (at, ang)


bone("Root", (0, -.95), 0, .2, None)
bone("Body", tuple(PIVOT), 0, .2, "Root")
CROWN = [f"Copa{i:02d}" for i in range(rest["NB"])]
BRIM = [f"Aba{i}" for i in range(rest["NA"])]
LIMBS = ["PontaN", "PontaE", "PontaS", "PontaW"]
for i, n in enumerate(CROWN):
    bone(n, rest["SPINE"][i], rest["RHO"][i], .12, "Body")
for n in ("LabioE", "LabioD"):
    bone(n, rest["SPINE"][0], rest["RHO"][0], .10, "Body")
for i, n in enumerate(BRIM):
    bone(n, rest["BC"][i], rest["BRHO"][i], .12, "Body", .03)
bone("Estrela", rest["HOME"], 0, .12, "Root", .06)
for n, v in zip(LIMBS, rest["LIMB"]):
    bone(n, rest["HOME"], math.degrees(math.atan2(v[0], v[1])), .2, "Estrela", .06)
bone("Carta", (-1.3, .3), 0, .3, "Root")
bpy.ops.object.mode_set(mode="OBJECT")
data.display_type = "STICK"
arm.show_in_front = True
for pb in arm.pose.bones:
    pb.rotation_mode = "QUATERNION"
mat = bpy.data.materials.new("Mago")
mat.diffuse_color = (.147, .468, 1, 1)
obs = {}
for name, m in rest["mesh"].items():
    me = bpy.data.meshes.new(name)
    me.from_pydata([place(p, z) for p, z in zip(m["p"], m["z"])], [], [tuple(int(v) for v in f) for f in m["f"]])
    uv = me.uv_layers.new(name="Riscado")              # posicao no desenho parado: o riscado do jogo le daqui e nao escorrega
    for loop in me.loops:
        uv.data[loop.index].uv = m["p"][loop.vertex_index]
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    sc.collection.objects.link(ob)
    ob.parent = arm
    names = {"Copa": CROWN + ["LabioE", "LabioD"], "Aba": BRIM, "Estrela": ["Estrela"] + LIMBS}[name]
    for n in names:
        ob.vertex_groups.new(name=n)
    for i, row in enumerate(m["w"]):
        for n, w in zip(names, row):
            if w > 1e-5:
                ob.vertex_groups[n].add([i], float(w), "REPLACE")
    ob.modifiers.new("Ossos", "ARMATURE").object = arm
    obs[name] = ob
cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
cam.data.type, cam.data.ortho_scale = "ORTHO", 5
cam.location, cam.rotation_euler = (0, -12, 2.4), (math.radians(90), 0, 0)
sc.collection.objects.link(cam)
sc.camera = cam

arm.animation_data_create()
Rrest = {b.name: b.matrix_local.to_3x3() for b in data.bones}


def curves(action, name, prop, vals, n):
    fc = action.fcurve_ensure_for_datablock(arm, f'pose.bones["{name}"].{prop}', index=n)
    fc.keyframe_points.add(len(vals))
    co = np.empty(len(vals) * 2)
    co[::2], co[1::2] = np.arange(1, len(vals) + 1), vals
    fc.keyframe_points.foreach_set("co", co)
    fc.keyframe_points.foreach_set("interpolation", np.ones(len(vals), int))      # linear entre quadros
    fc.update()


for name, s in clips.items():
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    N = s["N"]
    loc, rot, scl = {}, {}, {}

    def put(n, i, r, t, k=(1, 1, 1)):
        m = Rrest[n]
        q = (m.inverted() @ r @ m).to_quaternion()
        if i and q.dot(Quaternion(rot[n][i - 1])) < 0:
            q.negate()
        loc.setdefault(n, np.empty((N, 3)))[i] = m.inverted() @ t
        rot.setdefault(n, np.empty((N, 4)))[i] = q
        scl.setdefault(n, np.ones((N, 3)))[i] = k

    for i in range(N):
        b = s["body"][i]
        put("Body", i, Euler((math.radians(b[5]), math.radians(b[3]), math.radians(b[4])), "XYZ").to_matrix(), Vector((b[0], -b[2], b[1])) * K)
        for j, n in enumerate(CROWN + ["LabioE", "LabioD"]):
            c = j if j < rest["NB"] else 0
            p = s["cp"][i][c] + (s["lip"][i][j - rest["NB"]] if j >= rest["NB"] else 0) - rest["SPINE"][c]
            put(n, i, turn(s["ca"][i][c] - rest["RHO"][c]), Vector((p[0], 0, p[1])) * K, (s["cs"][i][c][0], s["cs"][i][c][1], 1))
        for j, n in enumerate(BRIM):
            p = s["bp"][i][j] - rest["BC"][j]
            put(n, i, turn(s["ba"][i][j] - rest["BRHO"][j]), Vector((p[0], 0, p[1])) * K, (s["bs"][i][j][0], s["bs"][i][j][1], 1))
        g, p = 1 + .55 * s["pop"][i], s["star"][i]
        put("Estrela", i, turn(0) @ Euler((0, 0, math.radians(s["flip"][i])), "XYZ").to_matrix() @ turn(s["spin"][i]), Vector((p[0] - rest["HOME"][0], -p[2], p[1] - rest["HOME"][1])) * K, (g, g, 1))
        for j, n in enumerate(LIMBS):
            v = s["limbs"][i][j] / g
            put(n, i, Matrix.Identity(3), Vector((v[0], 0, v[1])) * K)
        c = s["card"][i] if s["card"] is not None and i < len(s["card"]) and s["card"][i] is not None else None
        p = (0, 0, 0, 0) if c is None else c
        put("Carta", i, turn(p[3]), Vector((p[0] + 1.3, -p[2], p[1] - .3)) * K if c is not None else Vector())
    for n in loc:
        for k in range(3):
            curves(act, n, "location", loc[n][:, k], k)
            curves(act, n, "scale", scl[n][:, k], k)
        for k in range(4):
            curves(act, n, "rotation_quaternion", rot[n][:, k], k)


def activate(name):
    act = bpy.data.actions[name]
    arm.animation_data.action = act
    arm.animation_data.action_slot = act.slots[0]
    sc.frame_start, sc.frame_end = 1, clips[name]["N"]


deps = bpy.context.evaluated_depsgraph_get()
for name, s in clips.items():
    activate(name)
    worst = 0
    for i, want in s["check"].items():
        sc.frame_set(i + 1)
        deps.update()
        for part, ob in obs.items():
            ev = ob.evaluated_get(deps)
            got = np.array([ev.matrix_world @ v.co for v in ev.data.vertices])
            got = np.c_[(got[:, 0] - CENTER[0]) / K, (got[:, 2] - CENTER[1]) / K]
            worst = max(worst, float(np.abs(got - want[part]).max()))
    print("CONFERE", name, "maior desvio entre Blender e motor:", round(worst, 4), flush=True)

activate("idle")
sc.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(args[1]), compress=True)
print("SALVO", args[1], flush=True)

if len(args) > 2:
    os.makedirs(args[2], exist_ok=True)
    sys.path.insert(0, os.path.join(os.environ["APPDATA"], "Blender Foundation", "Blender", "5.2", "scripts", "addons"))
    import motion_lens as lens
    lens.register()
    sc.motion_lens_ground_z = -10.0
    sc.motion_lens_analyze_color = False
    sc.motion_lens_bone_map = json.dumps({"Hips": "Body", "Head": "Copa03", "Tail1": "Copa05", "Tail2": "Copa07", "Tail3": "Copa09", "Tail4": "Copa11",
                                          "RightHand": "Aba8", "LeftHand": "Aba0", "Brim": "Aba4", "Star": "Estrela"})
    sc.motion_lens_output_dir = os.path.abspath(args[2])
    total = {}
    for name, s in clips.items():
        activate(name)
        sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": s["N"], **({"loop_tolerance": .01} if s["loop"] else {})})
        res = lens.analyze_motion(bpy.context, armature_name=arm.name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
        with open(os.path.join(args[2], name + ".txt"), "w", encoding="utf-8") as h:
            h.write(lens.build_report(bpy.context, analysis=res))
        kinds = {}
        for i in res.all_issues:
            if i.severity in ("ALTO", "MEDIO"):
                kinds.setdefault(f"{i.severity} {i.kind}", []).append((i.frame, i.bone))
        total[name] = {"nota": res.overall_score, "contrato": res.contract.get("violations"), "alertas": kinds}
        print("LENS", name, res.overall_score, "contrato", res.contract.get("violations"), {k: len(v) for k, v in kinds.items()}, flush=True)
    with open(os.path.join(args[2], "resumo.json"), "w", encoding="utf-8") as h:
        json.dump(total, h, ensure_ascii=False, indent=1)
