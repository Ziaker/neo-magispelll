"""Leva os gestos do Anjo para um esqueleto de verdade no Blender, confere que a malha bate com o corpo e passa o Motion Lens.
Uso: blender -b --factory-startup --python no_blender.py -- <poses.npz> <saida.blend> [pasta dos relatorios]"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.geometry import delaunay_2d_cdt

sys.dont_write_bytecode = True
args = sys.argv[sys.argv.index("--") + 1:]
D = np.load(args[0], allow_pickle=True)
rest, clips = D["rest"].item(), D["clips"].item()
K, CENTER, BASE_Y = rest["K"], rest["CENTER"], -1.05
place = lambda x, u, z=0.0: Vector((CENTER[0] + x * K, BASE_Y - z * K, CENTER[1] + u * K))

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = rest["FPS"]
data = bpy.data.armatures.new("Anjo")
arm = bpy.data.objects.new("Anjo", data)
sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name, parent, h, ang, size in [("Root", None, (0, -.9), 0, .2), *rest["BONES"]]:
    b = data.edit_bones.new(name)
    a = math.radians(ang)
    b.head = place(*h)
    b.tail = b.head + Vector((math.sin(a), 0, math.cos(a))) * size
    b.align_roll(Vector((0, -1, 0)))
    b.use_connect = False
    if parent:
        b.parent = data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
data.display_type, arm.show_in_front = "STICK", True
for pb in arm.pose.bones:
    pb.rotation_mode = "QUATERNION"
mat = bpy.data.materials.new("Anjo")
mat.diffuse_color = (1, .68, .147, 1)
obs = {}


def mesh(name, verts, faces, flat, groups, w):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    uv = me.uv_layers.new(name="Riscado")                # posicao no desenho parado: o riscado do jogo le daqui e nao escorrega
    for loop in me.loops:
        uv.data[loop.index].uv = flat[loop.vertex_index]
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    sc.collection.objects.link(ob)
    ob.parent = arm
    for n in groups:
        ob.vertex_groups.new(name=n)
    for i, row in enumerate(w):
        for n, v in zip(groups, row):
            if v > 1e-6:
                ob.vertex_groups[n].add([i], float(v), "REPLACE")
    ob.modifiers.new("Ossos", "ARMATURE").object = arm
    obs[name] = ob


for name, (p, groups) in rest["mesh"].items():
    q = np.vstack([p, rest["fill"][name]])
    v, _, f, *_ = delaunay_2d_cdt([Vector(t) for t in q], [], [list(range(len(p)))], 1, 1e-6)
    assert len(v) == len(q)
    mesh(name, [place(*t) for t in q], f, q, groups, rest["w"][name])
C, n = rest["ring"], len(rest["ring"])                   # o aro: 48 voltas, 6 lados; o primeiro anel de vertices e o meio, para a conferencia
mid = C.mean(0)
v, w, f = [], [], []
for i, c in enumerate(C):
    out = (c - mid) / np.linalg.norm(c - mid)
    axis = np.cross(C[(i + 1) % n] - c, out)
    axis /= np.linalg.norm(axis)
    for k in range(6):
        a = k * math.tau / 6
        v.append(c + (out * math.cos(a) + axis * math.sin(a)) * rest["TH"])
        w.append(rest["w"]["Aureola"][i])
        f.append((i * 6 + k, i * 6 + (k + 1) % 6, (i + 1) % n * 6 + (k + 1) % 6, (i + 1) % n * 6 + k))
mesh("Aureola", [place(t[0], t[1], -t[2]) for t in v], f, np.array(v)[:, :2], [f"Aro{j}" for j in range(7)], w)
cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
cam.data.type, cam.data.ortho_scale = "ORTHO", 5
cam.location, cam.rotation_euler = (0, -12, 2.0), (math.radians(90), 0, 0)
sc.collection.objects.link(cam)
sc.camera = cam
arm.animation_data_create()
axes = {b.name: b.matrix_local.to_3x3() for b in data.bones}


def curves(action, name, prop, vals, k):
    fc = action.fcurve_ensure_for_datablock(arm, f'pose.bones["{name}"].{prop}', index=k)
    fc.keyframe_points.add(len(vals))
    co = np.empty(len(vals) * 2)
    co[::2], co[1::2] = np.arange(1, len(vals) + 1), vals
    fc.keyframe_points.foreach_set("co", co)
    fc.keyframe_points.foreach_set("interpolation", np.ones(len(vals), int))
    fc.update()


for name, s in clips.items():
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    for n in s["loc"]:
        m = axes[n]
        inv = m.inverted()
        loc, rot = np.empty((s["N"], 3)), np.empty((s["N"], 4))
        for i in range(s["N"]):
            l = s["loc"][n][i]
            loc[i] = inv @ (Vector((l[0], -l[2], l[1])) * K)
            q = (inv @ Matrix(s["rot"][n][i]) @ m).to_quaternion()
            if i and q.dot(Quaternion(rot[i - 1])) < 0:
                q.negate()
            rot[i] = q
        for k in range(3):
            curves(act, n, "location", loc[:, k], k)
            curves(act, n, "scale", s["scl"][n][:, k], k)
        for k in range(4):
            curves(act, n, "rotation_quaternion", rot[:, k], k)


def activate(name):
    act = bpy.data.actions[name]
    arm.animation_data.action, arm.animation_data.action_slot = act, act.slots[0]
    sc.frame_start, sc.frame_end = 1, clips[name]["N"]


deps = bpy.context.evaluated_depsgraph_get()
for name, s in clips.items():
    activate(name)
    worst = {}
    for i, want in s["check"].items():
        sc.frame_set(i + 1)
        deps.update()
        for part, ob in obs.items():
            ev = ob.evaluated_get(deps)
            got = np.array([ev.matrix_world @ v.co for v in ev.data.vertices])
            got = np.c_[(got[:, 0] - CENTER[0]) / K, (got[:, 2] - CENTER[1]) / K, -(got[:, 1] - BASE_Y) / K]
            got = got.reshape(n_ring, 6, 3).mean(1) if part == "Aureola" and (n_ring := len(got) // 6) else got[:len(want[part])]
            worst[part] = max(worst.get(part, 0), float(np.abs(got - want[part]).max()))
    print("CONFERE", name, {k: round(v, 3) for k, v in worst.items()}, flush=True)
activate(next(iter(clips)))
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
    sc.motion_lens_bone_map = json.dumps({"Hips": "Corpo", "Head": "Aureola", "RightHand": "Pena1bD", "LeftHand": "Pena1bE", "RightForeArm": "BracoD", "LeftForeArm": "BracoE",
                                          "Tail1": "TracoA1", "Tail2": "TracoB1", "Tail3": "TracoC1"})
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
