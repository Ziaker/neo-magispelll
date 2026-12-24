"""Monta o icone do Mago (o Chapeu, escolhido em 23/12/2026) com ossos, pronto para o Motion Lens.

Uso: blender -b --factory-startup --python rig_mago_icone.py -- <saida.blend> [pasta do teste]

O .blend sai em repouso, sem animacao. Com a pasta do teste, mexe um osso de cada vez numa acao
descartavel, confere que o repouso e identico ao desenho escolhido e que o Motion Lens le todos os
ossos, e grava os contornos quadro a quadro (teste.json).
"""
import json
import math
import os
import re
import sys

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
FPS = 30
K = 0.95                       # mesmo tamanho e mesmo centro do rosto da Besta (enemy.gd: ICON e FACE)
CENTER = (0.0, 1.95)

# Contornos da opcao 1 em docs/art-previews/icone-mago-2026-12-23: x e y de -1 a 1, y para baixo.
CROWN = "M-.56 .40 C-.50 -.10 -.36 -.62 -.04 -.94 C.26 -1.22 .78 -1.10 .96 -.60 C.74 -.80 .46 -.76 .38 -.52 C.36 -.20 .48 .12 .56 .40 C.20 .50 -.20 .50 -.56 .40"
BRIM = "M-1.16 .46 C-.70 .72 .70 .72 1.16 .46 C.92 1.02 -.92 1.02 -1.16 .46"
STAR = (1.0, -.24, .24, .3)

# A espinha da copa, da boca ate a ponta: a parte fina e o tentaculo.
SPINE = [(0, .42), (.03, -.05), (.10, -.42), (.20, -.72), (.36, -.87), (.57, -.90), (.79, -.80), (.96, -.60)]
TAIL = ["Crown", "Tail1", "Tail2", "Tail3", "Tail4", "Tail5", "Tail6"]
LIMBS = {"StarN": (0, -1), "StarE": (1, 0), "StarS": (0, 1), "StarW": (-1, 0)}

# nome -> (cabeca, cauda, pai), nas unidades do desenho
BONES = {
    "Root": ((0, .95), (0, .70), None),
    "Body": ((0, .66), (0, .44), "Root"),         # o chapeu inteiro
    "Brim": ((0, .62), (0, .88), "Body"),         # a aba: o queixo da boca
    "BrimR": ((.34, .72), (1.16, .46), "Brim"),   # cantos da boca (R = direita da tela)
    "BrimL": ((-.34, .72), (-1.16, .46), "Brim"),
    **{b: (SPINE[i], SPINE[i + 1], TAIL[i - 1] if i else "Body") for i, b in enumerate(TAIL)},
    "Lip": ((0, .46), (0, .20), "Crown"),         # o labio de cima: o meio da borda da copa
    "Star": ((1.0, -.24), (1.0, -.36), "Root"),   # a estrela e solta: um bicho a parte
    **{b: ((1.0, -.24), (1.0 + x * .24, -.24 + y * .24), "Star") for b, (x, y) in LIMBS.items()},
    "Card": ((-1.3, .3), (-1.3, -.1), "Root"),    # a carta, antes de sair voando
}
PARTS = {"Copa": TAIL + ["Lip"], "Aba": ["Brim", "BrimL", "BrimR"], "Estrela": ["Star", *LIMBS]}
# Nomes que o Motion Lens conhece.
ROLES = {"Hips": "Body", "Head": "Crown", "Tail1": "Tail2", "Tail2": "Tail4", "Tail3": "Tail5", "Tail4": "Tail6",
         "RightHand": "BrimR", "LeftHand": "BrimL", "Brim": "Brim", "Star": "Star"}
DEPTH = {"Copa": -1.05, "Aba": -1.08, "Estrela": -1.11}


def poly(d, seg=14):
    t = re.findall(r"[MLC]|-?[\d.]+", d)
    out, i, c, at = [], 0, "", (0.0, 0.0)
    while i < len(t):
        if t[i] in "MLC":
            c, i = t[i], i + 1
        n = 3 if c == "C" else 1
        p = [at] + [(float(t[i + 2 * k]), float(t[i + 2 * k + 1])) for k in range(n)]
        i += 2 * n
        if c != "C":
            out.append(p[1])
        else:
            for k in range(1, seg + 1):
                q, u = p, k / seg
                while len(q) > 1:
                    q = [(a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u) for a, b in zip(q, q[1:])]
                out.append(q[0])
        at = p[n]
    return out[:-1] if math.dist(out[0], out[-1]) < 1e-6 else out


def star(cx, cy, r, k):
    return [(cx + math.cos(i * math.tau / 8 - math.tau / 4) * (r * k if i % 2 else r),
             cy + math.sin(i * math.tau / 8 - math.tau / 4) * (r * k if i % 2 else r)) for i in range(8)]


def place(p, depth=-1.05):
    return Vector((CENTER[0] + p[0] * K, depth, CENTER[1] - p[1] * K))


def unplace(v):
    return [round((v.x - CENTER[0]) / K, 5), round((CENTER[1] - v.z) / K, 5)]


SHAPES = {"Copa": poly(CROWN), "Aba": poly(BRIM), "Estrela": star(*STAR)}


def weights(p, bones):
    if bones[0] == "Star":     # as pontas obedecem aos membros; os vaos entre elas cedem um pouco
        near = {}
        for b, (x, y) in LIMBS.items():
            if math.dist(p, (STAR[0] + x * STAR[2], STAR[1] + y * STAR[2])) < .01:
                return {b: 1.0}
            if (p[0] - STAR[0]) * x + (p[1] - STAR[1]) * y > .001:
                near[b] = .2
        return {"Star": 1 - sum(near.values()), **near}
    if bones[0] == "Brim":
        side = min(1.0, max(0.0, (abs(p[0]) - .16) / .70))
        side = side * side * (3 - 2 * side)
        return {"Brim": 1 - side, "BrimR" if p[0] > 0 else "BrimL": side}
    if p[1] >= .395:           # borda da copa: os cantos ficam presos, o meio e o labio
        lip = max(0.0, 1 - (p[0] / .56) ** 2)
        return {"Crown": 1 - lip, "Lip": lip}
    # Copa: posicao do ponto ao longo da espinha, com peso em sino entre os ossos vizinhos.
    best = (9e9, 0.0)
    for i, (a, c) in enumerate(zip(SPINE, SPINE[1:])):
        a, c = Vector(a), Vector(c)
        t = max(0.0, min(1.0, (Vector(p) - a).dot(c - a) / (c - a).length_squared))
        best = min(best, ((a.lerp(c, t) - Vector(p)).length, i + t))
    w = {b: math.exp(-((i + .5 - best[1]) / .85) ** 2) for i, b in enumerate(TAIL)}
    if best[1] < .5:
        w = {"Crown": 1.0}
    total = sum(w.values())
    return {b: v / total for b, v in w.items() if v / total > .02}


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS
    data = bpy.data.armatures.new("MagoIcone")
    arm = bpy.data.objects.new("MagoIcone", data)
    sc.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (h, t, parent) in BONES.items():
        b = data.edit_bones.new(n)
        b.head, b.tail = place(h), place(t)
        b.align_roll(Vector((0, -1, 0)))     # o eixo Z de cada osso olha para a camera
        if parent:
            b.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    data.display_type = "STICK"
    arm.show_in_front = True
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    mat = bpy.data.materials.new("Mago")
    mat.diffuse_color = (0.147, 0.468, 1.0, 1)
    obs = {}
    for name, pts in SHAPES.items():
        me = bpy.data.meshes.new(name)
        me.from_pydata([place(p, DEPTH[name]) for p in pts], [], [tuple(range(len(pts)))])
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        sc.collection.objects.link(ob)
        ob.parent = arm
        for b in PARTS[name]:
            ob.vertex_groups.new(name=b)
        for i, p in enumerate(pts):
            for b, w in weights(p, PARTS[name]).items():
                if w > 0.001:
                    ob.vertex_groups[b].add([i], w, "REPLACE")
        ob.modifiers.new("Ossos", "ARMATURE").object = arm
        obs[name] = ob
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 3.2
    cam.location, cam.rotation_euler = (0, -8, 1.95), (math.radians(90), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.resolution_x = sc.render.resolution_y = 900
    sc.render.engine = "BLENDER_WORKBENCH"
    return arm, obs


def lens_setup(folder=""):
    sys.path.insert(0, os.path.join(os.environ["APPDATA"], "Blender Foundation", "Blender", "5.2", "scripts", "addons"))
    import motion_lens
    motion_lens.register()
    sc = bpy.context.scene
    sc.motion_lens_ground_z = -10.0          # o icone paira: nao ha chao
    sc.motion_lens_analyze_color = False
    sc.motion_lens_bone_map = json.dumps(ROLES)
    if folder:
        sc.motion_lens_output_dir = folder
    return motion_lens


def contours(obs):
    deps = bpy.context.evaluated_depsgraph_get()
    out = []
    for ob in obs.values():
        ev = ob.evaluated_get(deps)
        out.append([unplace(ev.matrix_world @ v.co) for v in ev.data.vertices])
    return out


def turn(pb, degrees):
    """Gira no plano da tela, em volta da cabeca do osso."""
    m = pb.bone.matrix_local.to_3x3()
    return (m.inverted() @ Matrix.Rotation(math.radians(degrees), 3, "Y") @ m).to_quaternion()


def test(arm, obs, lens, folder):
    sc = bpy.context.scene
    rest = contours(obs)
    want = [p for pts in SHAPES.values() for p in pts]
    got = [p for part in rest for p in part]
    print("REPOUSO maior desvio", max(math.dist(a, b) for a, b in zip(want, got)))
    order = [b for b in BONES if b not in ("Root", "Card")]
    angle = {"Body": 12, "Star": 35, "BrimR": 18, "BrimL": 18, "Brim": 9, **{b: 45 for b in LIMBS}}
    step = 24
    arm.animation_data_create()
    arm.animation_data.action = bpy.data.actions.new("teste_ossos")
    for i, name in enumerate(order):
        pb, a = arm.pose.bones[name], angle.get(name, 20)
        for f, v in ((0, 0), (6, a), (18, -a), (24, 0)):
            pb.rotation_quaternion = turn(pb, v)
            pb.keyframe_insert("rotation_quaternion", frame=1 + i * step + f)
    last = 1 + len(order) * step
    sc.frame_start, sc.frame_end = 1, last
    frames, moved = [], {b: 0.0 for b in order}
    for f in range(1, last):
        sc.frame_set(f)
        now = contours(obs)
        name = order[(f - 1) // step]
        moved[name] = max(moved[name], max(math.dist(a, b) for p, q in zip(now, rest) for a, b in zip(p, q)))
        bones = [[unplace(arm.pose.bones[b].head), unplace(arm.pose.bones[b].tail)] for b in order]
        frames.append({"bone": name, "parts": now, "bones": bones})
    print("MEXEU", {k: round(v, 3) for k, v in moved.items()})
    res = lens.analyze_motion(bpy.context, armature_name=arm.name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=50)
    text = lens.build_report(bpy.context, analysis=res)
    print("MOTION LENS nota", res.overall_score, "alertas", res.issue_count_total)
    seen = {m.bone_name: r for r, m in res.rig_map.roles.items()}
    for i, b in enumerate(order):
        q = res.rotations.get(seen.get(b), [])[i * step:(i + 1) * step]
        spin = (math.degrees(q[0].rotation_difference(x).angle) for x in q)
        print("LIDO", b, "como", seen.get(b), "giro", round(max((min(a, 360 - a) for a in spin), default=0), 1))
    print("CADEIAS", res.rig_map.chains)
    lens.render_graphs(bpy.context, output_path=os.path.join(folder, "graficos.png"), analysis=res)
    with open(os.path.join(folder, "relatorio.txt"), "w", encoding="utf-8") as h:
        h.write(text)
    with open(os.path.join(folder, "teste.json"), "w", encoding="utf-8") as h:
        json.dump({"rest": rest, "order": order, "frames": frames}, h)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    arm, obs = build()
    lens = lens_setup()
    bpy.context.preferences.filepaths.save_version = 0     # sem copia .blend1 (vale so nesta execucao)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(args[0]), compress=True)
    print("SALVO", args[0])
    if len(args) > 1:
        os.makedirs(args[1], exist_ok=True)
        bpy.context.scene.motion_lens_output_dir = os.path.abspath(args[1])
        test(arm, obs, lens, args[1])
