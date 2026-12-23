"""Modela os personagens (Mago e Besta), com esqueleto.

Uso: blender -b --factory-startup --python build_characters.py -- <pasta_de_saida> [pasta_de_previas]

Rodado direto, exporta o Mago com as animacoes dele. A Besta e animada e exportada por
animate_besta.py, que importa este arquivo.
"""
import math
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
PREVIEW = ARGS[1] if len(ARGS) > 1 else None
FPS = 30

COLORS = {
    "robe": "2E5C8A", "robe_dark": "1A3A5C", "robe_light": "4A90E2", "gold": "C59E4F",
    "void": "05070B", "mago_eye": "A8D5FF", "wood": "8F6A30", "crystal": "6BB6FF",
    "fur": "A83636", "fur_dark": "5C1A1A", "fur_light": "E24A4A", "ivory": "EFE7D6",
    "besta_eye": "FFD76B",
}


def srgb(hexa):
    c = [int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1.0]


def material(name):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = srgb(COLORS[name])
    bsdf.inputs["Roughness"].default_value = 0.8
    mat.diffuse_color = srgb(COLORS[name])
    return mat


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS


def mesh_object(name, verts, faces, mats, face_mats=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    for m in mats:
        me.materials.append(material(m))
    if face_mats:
        for poly, idx in zip(me.polygons, face_mats):
            poly.material_index = idx
    me.validate()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def basis(direction):
    d = direction.normalized()
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 1e-3:
        side = Vector((1, 0, 0))
    side.normalize()
    return side, d.cross(side).normalized()


def tube(name, points, radii, seg, mat, caps=True, squash=1.0):
    """Tubo por aneis ao longo de pontos; raio 0 fecha em ponta."""
    pts = [Vector(p) for p in points]
    verts, faces = [], []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        a, b = basis(d)
        for s in range(seg):
            t = 2 * math.pi * s / seg
            verts.append(p + (a * math.cos(t) + b * math.sin(t) * squash) * max(radii[i], 1e-3))
    for i in range(len(pts) - 1):
        for s in range(seg):
            n = (s + 1) % seg
            faces.append((i * seg + s, i * seg + n, (i + 1) * seg + n, (i + 1) * seg + s))
    if caps:
        faces.append(tuple(range(seg))[::-1])
        faces.append(tuple(range((len(pts) - 1) * seg, len(pts) * seg)))
    return fix_normals(mesh_object(name, verts, faces, [mat]))


def ball(name, center, scale, mat, seg=20, rings=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=center)
    ob = bpy.context.object
    ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.data.materials.append(material(mat))
    return ob


def fix_normals(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def select(obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]


def join(obs, name):
    select(obs)
    if len(obs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = name
    return ob


def modifier(ob, kind, **kw):
    m = ob.modifiers.new(kind, kind)
    for k, v in kw.items():
        setattr(m, k, v)
    select([ob])
    bpy.ops.object.modifier_apply(modifier=m.name)


def shade(ob):
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    ob.data.update()


def rigid(ob, bone):
    g = ob.vertex_groups.new(name=bone)
    g.add(range(len(ob.data.vertices)), 1.0, "REPLACE")
    return ob


# --------------------------------------------------------------------------- rig

def armature(name, bones):
    """bones: nome -> (cabeca, cauda, pai)"""
    data = bpy.data.armatures.new(name)
    ob = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(ob)
    select([ob])
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (h, t, parent) in bones.items():
        b = data.edit_bones.new(n)
        b.head, b.tail = h, t
        if parent:
            b.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in ob.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return ob


def seg_dist(p, a, b):
    ab = b - a
    t = max(0, min(1, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def skin(ob, bones, names, power=5, bias=None):
    """Peso por distancia ao osso, ate 3 influencias."""
    groups = {n: ob.vertex_groups.new(name=n) for n in names}
    for v in ob.data.vertices:
        ws = []
        for n in names:
            h, t, _ = bones[n]
            d = seg_dist(v.co, Vector(h), Vector(t)) * ((bias or {}).get(n, 1.0))
            ws.append((1.0 / max(d, 0.02) ** power, n))
        ws = sorted(ws, reverse=True)[:3]
        total = sum(w for w, _ in ws)
        for w, n in ws:
            if w / total > 0.02:
                groups[n].add([v.index], w / total, "REPLACE")


class Animator:
    """Poses em eixos do personagem (X lado, Y frente/tras, Z altura)."""

    def __init__(self, arm):
        self.arm = arm
        arm.animation_data_create()
        self.names = [b.name for b in arm.pose.bones]

    def clip(self, name, keys):
        """keys: [(frame, {osso: (rx, ry, rz) ou ((rx, ry, rz), (dx, dy, dz))})]"""
        action = bpy.data.actions.new(name)
        self.arm.animation_data.action = action
        for frame, pose in keys:
            for bone in self.names:
                pb = self.arm.pose.bones[bone]
                val = pose.get(bone, (0, 0, 0))
                rot, loc = val if isinstance(val[0], tuple) else (val, (0, 0, 0))
                m = pb.bone.matrix_local.to_3x3()
                q = (Matrix.Rotation(math.radians(rot[2]), 3, "Z")
                     @ Matrix.Rotation(math.radians(rot[1]), 3, "Y")
                     @ Matrix.Rotation(math.radians(rot[0]), 3, "X"))
                pb.rotation_quaternion = (m.inverted() @ q @ m).to_quaternion()
                pb.location = m.inverted() @ Vector(loc)
                pb.keyframe_insert("rotation_quaternion", frame=frame)
                pb.keyframe_insert("location", frame=frame)
        track = self.arm.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, int(keys[0][0]), action)
        strip.name = name
        self.arm.animation_data.action = None
        track.mute = True


def finish(name, arm, parts):
    body = join(parts, name + "_mesh")
    shade(body)
    body.parent = arm
    m = body.modifiers.new("Armature", "ARMATURE")
    m.object = arm
    return body


def export(name, arm, body):
    for pb in arm.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    select([body, arm])
    path = f"{OUT}/{name}.glb"
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_yup=True,
        export_animations=True, export_animation_mode="NLA_TRACKS", export_skins=True,
        export_vertex_color="NONE", export_force_sampling=True)
    print("EXPORT", path, "faces", len(body.data.polygons), "tracks", [t.name for t in arm.animation_data.nla_tracks])


def preview(name, arm, shots):
    if not PREVIEW:
        return
    sc = bpy.context.scene
    engines = [i.identifier for i in sc.render.bl_rna.properties["engine"].enum_items]
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "BLENDER_WORKBENCH"):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            print("engine indisponivel", eng, engines)
    sc.render.resolution_x, sc.render.resolution_y = 420, 520
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    next(n for n in world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.25, 0.27, 0.3, 1)
    sc.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 50
    sc.collection.objects.link(cam)
    sc.camera = cam
    for label, track, frame, angle in shots:
        for t in arm.animation_data.nla_tracks:
            t.mute = t.name != track
        sc.frame_set(frame)
        a = math.radians(angle)
        pos = Vector((math.sin(a) * 5.4, -math.cos(a) * 5.4, 2.0))
        cam.location = pos
        cam.rotation_euler = (Vector((0, 0, 1.15)) - pos).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = f"{PREVIEW}/{name}_{label}.png"
        bpy.ops.render.render(write_still=True)
    for t in arm.animation_data.nla_tracks:
        t.mute = True


# -------------------------------------------------------------------------- MAGO

def build_mago():
    clear()
    seg = 56
    bones = {
        "root": ((0, 0, 0), (0, 0, 0.3), None),
        "hem": ((0, 0, 0.95), (0, 0, 0.1), "root"),
        "spine": ((0, 0, 0.95), (0, 0, 1.55), "root"),
        "head": ((0, 0, 1.62), (0, 0.02, 2.1), "spine"),
        "arm_l": ((0.30, 0, 1.52), (0.60, -0.08, 1.24), "spine"),
        "fore_l": ((0.60, -0.08, 1.24), (0.72, -0.46, 1.16), "arm_l"),
        "arm_r": ((-0.30, 0, 1.52), (-0.60, -0.08, 1.24), "spine"),
        "fore_r": ((-0.60, -0.08, 1.24), (-0.72, -0.46, 1.16), "arm_r"),
        "wand": ((-0.75, -0.60, 1.16), (-0.75, -0.72, 1.62), "fore_r"),
    }
    arm = armature("Mago", bones)
    parts = []

    # Manto: aneis do chao ao pescoco, com dobras mais fundas perto da barra.
    prof = [(0.02, 0.66, 1.0), (0.10, 0.655, 1.0), (0.17, 0.64, 0.95), (0.45, 0.54, 0.75), (0.75, 0.43, 0.5),
            (0.98, 0.335, 0.25), (1.06, 0.325, 0.12), (1.20, 0.35, 0.1), (1.42, 0.385, 0.05), (1.56, 0.33, 0.0),
            (1.66, 0.20, 0.0)]
    folds = 7
    verts, faces, fm = [], [], []
    for z, r, k in prof:
        for s in range(seg):
            t = 2 * math.pi * s / seg
            wave = 1 + 0.085 * k * math.sin(folds * t + 0.6) + 0.03 * k * math.sin(3 * t)
            zz = z + (0.05 * math.sin(folds * t + 0.6) + 0.05 if z < 0.2 else 0) * k
            verts.append((math.sin(t) * r * wave, -math.cos(t) * r * wave * 0.86, zz))
    for i in range(len(prof) - 1):
        for s in range(seg):
            n = (s + 1) % seg
            faces.append((i * seg + s, i * seg + n, (i + 1) * seg + n, (i + 1) * seg + s))
            z = (prof[i][0] + prof[i + 1][0]) / 2
            ang = (s + 0.5) / seg
            front = min(ang, 1 - ang) < 0.055
            if z < 0.16:
                fm.append(2)
            elif 0.97 < z < 1.07:
                fm.append(2)
            elif front:
                fm.append(1)
            else:
                fm.append(0)
    robe = fix_normals(mesh_object("robe", verts, faces, ["robe", "robe_dark", "gold"], fm))
    # Fundo escuro: o manto e vazio por dentro.
    disc = mesh_object("inside", [(math.sin(2 * math.pi * s / seg) * 0.50, -math.cos(2 * math.pi * s / seg) * 0.42, 0.16)
                                  for s in range(seg)], [tuple(range(seg))[::-1]], ["void"])
    robe = join([robe, disc], "robe")
    skin(robe, bones, ["hem", "spine"], 3)
    parts.append(robe)

    # Capa curta sobre os ombros, com ponta na frente e nas costas.
    cap = [(1.70, 0.20, 0), (1.62, 0.36, 0), (1.50, 0.485, 0), (1.34, 0.555, 0.6), (1.29, 0.57, 0.8), (1.24, 0.575, 1.0)]
    verts, faces, fm = [], [], []
    for z, r, k in cap:
        for s in range(seg):
            t = 2 * math.pi * s / seg
            dip = 0.20 * k * abs(math.cos(t)) ** 3
            verts.append((math.sin(t) * r, -math.cos(t) * r * 0.80 - 0.0, z - dip))
    for i in range(len(cap) - 1):
        for s in range(seg):
            n = (s + 1) % seg
            faces.append((i * seg + s, i * seg + n, (i + 1) * seg + n, (i + 1) * seg + s))
            fm.append(1 if i == len(cap) - 2 else 0)
    cape = fix_normals(mesh_object("cape", verts, faces, ["robe_light", "gold"], fm))
    modifier(cape, "SOLIDIFY", thickness=0.03, offset=-1)
    parts.append(rigid(cape, "spine"))

    # Capuz: tubo da abertura do rosto ate a ponta caida atras.
    path = [((0, -0.335, 1.90), 0.262, 0.33), ((0, -0.345, 1.905), 0.300, 0.372), ((0, -0.27, 1.925), 0.325, 0.395),
            ((0, -0.10, 1.94), 0.335, 0.385), ((0, 0.10, 1.95), 0.290, 0.330), ((0, 0.27, 1.99), 0.200, 0.225),
            ((0, 0.43, 2.00), 0.115, 0.125), ((0, 0.56, 1.93), 0.055, 0.06), ((0, 0.63, 1.82), 0.004, 0.004)]
    hseg = 40
    verts, faces, fm = [], [], []
    for (c, rx, rz) in path:
        for s in range(hseg):
            t = 2 * math.pi * s / hseg
            x, z = math.sin(t) * rx, math.cos(t) * rz
            # Topo em bico e queixo mais estreito.
            if z > 0:
                x *= 1 - 0.42 * (z / rz) ** 3
                z *= 1.10
            else:
                x *= 1 - 0.18 * (z / rz) ** 2
            lean = 0.10 * z / max(rz, 0.05) if c[1] < -0.2 else 0
            verts.append((x, c[1] - lean, c[2] + z))
    for i in range(len(path) - 1):
        for s in range(hseg):
            n = (s + 1) % hseg
            faces.append((i * hseg + s, i * hseg + n, (i + 1) * hseg + n, (i + 1) * hseg + s))
            fm.append(1 if i == 0 else 0)
    hood = fix_normals(mesh_object("hood", verts, faces, ["robe", "gold"], fm))
    parts.append(rigid(hood, "head"))
    # Forro preto logo atras da borda: o capuz e vazio.
    keep = 6
    lv = [(v[0] * 0.88, v[1] + 0.03, 1.92 + (v[2] - 1.92) * 0.90) for v in verts[hseg:hseg * keep]]
    rows = len(lv) // hseg
    lf = [(i * hseg + s, i * hseg + (s + 1) % hseg, (i + 1) * hseg + (s + 1) % hseg, (i + 1) * hseg + s) for i in range(rows - 1) for s in range(hseg)]
    lf.append(tuple(range((rows - 1) * hseg, rows * hseg)))
    parts.append(rigid(fix_normals(mesh_object("liner", lv, lf, ["void"])), "head"))
    for sx in (-1, 1):
        eye = ball("eye", (0.092 * sx, -0.302, 1.925), (0.048, 0.022, 0.030), "mago_eye", 16, 10)
        eye.data.transform(Matrix.Translation((0.092 * sx, -0.302, 1.925))
                           @ Matrix.Rotation(math.radians(-16 * sx), 4, "Y")
                           @ Matrix.Translation((-0.092 * sx, 0.302, -1.925)))
        parts.append(rigid(eye, "head"))

    # Mangas vazias que se abrem no punho.
    aseg = 28
    for sx, side in ((1, "l"), (-1, "r")):
        pts = [(0.24 * sx, 0.0, 1.55), (0.42 * sx, -0.02, 1.42), (0.60 * sx, -0.09, 1.25), (0.68 * sx, -0.29, 1.18),
               (0.73 * sx, -0.46, 1.15), (0.735 * sx, -0.50, 1.147)]
        rad = [0.12, 0.135, 0.15, 0.175, 0.215, 0.222]
        sleeve = tube("sleeve", pts, rad, aseg, "robe", caps=False)
        sleeve.data.materials.append(material("gold"))
        for poly in list(sleeve.data.polygons)[-aseg:]:
            poly.material_index = 1
        inner = tube("inner", [pts[3], pts[4], pts[5]], [0.02, 0.19, 0.215], aseg, "void", caps=False)
        sleeve = join([sleeve, inner], "sleeve")
        skin(sleeve, bones, ["arm_" + side, "fore_" + side], 5)
        parts.append(sleeve)

    # Varinha flutuando diante da manga direita.
    wseg = 14
    wand = tube("wand", [(-0.75, -0.60, 1.00), (-0.75, -0.615, 1.06), (-0.75, -0.64, 1.18), (-0.75, -0.655, 1.22), (-0.75, -0.72, 1.56)],
                [0.022, 0.036, 0.032, 0.024, 0.015], wseg, "wood")
    ring = tube("ring", [(-0.75, -0.655, 1.20), (-0.75, -0.662, 1.245)], [0.042, 0.042], wseg, "gold")
    gem = tube("gem", [(-0.75, -0.715, 1.54), (-0.75, -0.733, 1.62), (-0.75, -0.76, 1.75)], [0.012, 0.062, 0.002], 6, "crystal")
    parts.append(rigid(join([wand, ring, gem], "wand"), "wand"))

    body = finish("Mago", arm, parts)
    an = Animator(arm)

    def idle(p):
        s, c = math.sin(p), math.cos(p)
        return {"root": ((0, 0, 0), (0, 0, 0.05 + 0.035 * s)), "hem": (2.5 * c, 2 * s, 0), "spine": (1.5 * s, 0, 1.5 * c),
                "head": (2.5 * c, 0, 3 * s), "arm_l": (3 * s, 3 * c, 0), "arm_r": (-3 * s, -3 * c, 0),
                "fore_l": (4 * c, 0, 0), "fore_r": (-4 * s, 0, 0), "wand": ((6 * s, 5 * c, 0), (0, 0, 0.03 * c))}
    an.clip("idle", [(1 + i * 9, idle(2 * math.pi * i / 8)) for i in range(9)])
    rest = idle(0)
    wind = {"root": ((0, 0, 14), (0, 0.10, 0.02)), "spine": (-12, 0, 16), "head": (4, 0, -14), "hem": (10, 0, -6),
            "arm_r": (-62, 0, -18), "fore_r": (-58, 0, 0), "wand": (-34, 0, 0), "arm_l": (18, 0, 22), "fore_l": (-12, 0, 0)}
    cast = {"root": ((0, 0, -10), (0, -0.22, 0.10)), "spine": (17, 0, -16), "head": (-8, 0, 12), "hem": (-16, 0, 6),
            "arm_r": (-46, 0, 18), "fore_r": (22, 0, 8), "wand": (62, 0, 0), "arm_l": (34, 0, 30), "fore_l": (16, 0, 0)}
    hold = {**cast, "root": ((0, 0, -9), (0, -0.20, 0.08)), "spine": (15, 0, -14)}
    an.clip("attack", [(1, rest), (12, wind), (15, wind), (19, cast), (28, hold), (42, rest)])
    hit = {"root": ((-14, 0, 16), (0, 0.42, 0.04)), "spine": (-24, 0, 12), "head": (-20, 0, 18), "hem": (24, 0, 0),
           "arm_r": (-32, -26, 0), "fore_r": (-24, 0, 0), "arm_l": (-32, 26, 0), "fore_l": (-24, 0, 0), "wand": (30, 26, 0)}
    curl = {"root": ((6, 0, 6), (0, 0.30, -0.02)), "spine": (20, 0, 4), "head": (16, 0, 4), "hem": (-6, 0, 0),
            "arm_r": (10, 0, 0), "arm_l": (10, 0, 0)}
    an.clip("hit", [(1, rest), (5, hit), (10, hit), (20, curl), (36, rest)])
    export("mago", arm, body)
    preview("mago", arm,
            [("front", "idle", 1, 20), ("side", "idle", 1, 80), ("back", "idle", 1, 160),
             ("wind", "attack", 13, 60), ("cast", "attack", 20, 60), ("hit", "hit", 7, 60)])


# ------------------------------------------------------------------------- BESTA

def project(shape2d, tris, bvh, offset):
    """Projeta um desenho 2D (x, z) na frente da cabeca."""
    out = []
    for x, z in shape2d:
        loc, nor, _, _ = bvh.ray_cast(Vector((x, -3, z)), Vector((0, 1, 0)))
        out.append((loc if loc else Vector((x, -0.6, z))) + Vector((0, -offset, 0)))
    return out, tris


def build_besta():
    clear()
    bones = {
        "Root": ((0, 0, 0), (0, 0, 0.3), None),
        "Hips": ((0, 0.10, 1.02), (0, 0.06, 1.25), "Root"),
        "Spine": ((0, 0.06, 1.25), (0, -0.06, 1.72), "Hips"),
        "Head": ((0, -0.20, 1.86), (0, -0.52, 2.02), "Spine"),
        "Tail": ((0, 0.26, 1.02), (0, 0.80, 0.86), "Hips"),
    }
    for sx, s in ((1, "Left"), (-1, "Right")):
        bones.update({
            s + "Arm": ((0.44 * sx, -0.06, 1.74), (0.80 * sx, 0.02, 1.32), "Spine"),
            s + "ForeArm": ((0.80 * sx, 0.02, 1.32), (0.88 * sx, -0.26, 0.92), s + "Arm"),
            s + "Hand": ((0.88 * sx, -0.26, 0.92), (0.88 * sx, -0.38, 0.68), s + "ForeArm"),
            s + "UpLeg": ((0.22 * sx, 0.08, 1.02), (0.34 * sx, -0.16, 0.62), "Hips"),
            s + "Leg": ((0.34 * sx, -0.16, 0.62), (0.33 * sx, 0.16, 0.28), s + "UpLeg"),
            s + "Foot": ((0.33 * sx, 0.16, 0.28), (0.34 * sx, -0.20, 0.07), s + "Leg"),
        })
    # Rosto do icone (scripts/enemy.gd): cada peca gira e estica em volta do proprio osso.
    face = {
        "EyeL": ((0.589, -1.05, 2.349), (0.589, -1.05, 2.50), "Head"),
        "EyeR": ((-0.589, -1.05, 2.349), (-0.589, -1.05, 2.50), "Head"),
        "Mouth": ((0, -1.05, 1.80), (0, -1.05, 1.95), "Head"),
    }
    arm = armature("Besta", {**bones, **face})

    # Volumes do corpo, fundidos depois por remesh em uma pele unica.
    v = [
        ball("hips", (0, 0.08, 1.06), (0.30, 0.25, 0.24), "fur"),
        ball("belly", (0, 0.0, 1.30), (0.31, 0.27, 0.27), "fur"),
        ball("chest", (0, -0.05, 1.62), (0.47, 0.35, 0.36), "fur"),
        ball("hump", (0, 0.12, 1.82), (0.36, 0.28, 0.24), "fur"),
        ball("neck", (0, -0.22, 1.90), (0.24, 0.26, 0.23), "fur"),
        ball("skull", (0, -0.42, 2.05), (0.285, 0.26, 0.24), "fur"),
        ball("muzzle", (0, -0.60, 1.955), (0.225, 0.19, 0.145), "fur"),
        ball("jaw", (0, -0.54, 1.865), (0.205, 0.17, 0.085), "fur"),
        ball("brow", (0, -0.58, 2.125), (0.20, 0.09, 0.055), "fur"),
    ]
    for sx in (1, -1):
        v += [
            ball("shoulder", (0.47 * sx, -0.05, 1.75), (0.215, 0.21, 0.20), "fur"),
            tube("arm", [(0.44 * sx, -0.05, 1.74), (0.64 * sx, -0.01, 1.53), (0.80 * sx, 0.02, 1.32)], [0.155, 0.150, 0.105], 14, "fur"),
            tube("fore", [(0.80 * sx, 0.02, 1.33), (0.86 * sx, -0.12, 1.13), (0.88 * sx, -0.26, 0.92)], [0.105, 0.145, 0.085], 14, "fur"),
            ball("hand", (0.88 * sx, -0.31, 0.83), (0.125, 0.10, 0.125), "fur"),
            tube("thigh", [(0.20 * sx, 0.08, 1.05), (0.28 * sx, -0.04, 0.84), (0.34 * sx, -0.16, 0.62)], [0.20, 0.185, 0.115], 14, "fur"),
            tube("shin", [(0.34 * sx, -0.16, 0.64), (0.34 * sx, 0.02, 0.44), (0.33 * sx, 0.16, 0.28)], [0.115, 0.105, 0.072], 14, "fur"),
            tube("foot", [(0.33 * sx, 0.17, 0.29), (0.335 * sx, 0.04, 0.13), (0.34 * sx, -0.14, 0.085)], [0.075, 0.085, 0.10], 14, "fur"),
            ball("toes", (0.34 * sx, -0.19, 0.07), (0.135, 0.12, 0.07), "fur"),
            tube("ear", [(0.165 * sx, -0.36, 2.20), (0.225 * sx, -0.33, 2.36), (0.262 * sx, -0.29, 2.54)], [0.095, 0.068, 0.006], 10, "fur"),
        ]
        for k in (-1, 0, 1):
            x = 0.88 * sx + 0.066 * k
            v.append(tube("finger", [(x, -0.34, 0.80), (x + 0.012 * k, -0.40, 0.72), (x + 0.012 * k, -0.42, 0.655)], [0.045, 0.040, 0.028], 8, "fur"))
        v.append(tube("thumb", [(0.80 * sx, -0.33, 0.86), (0.745 * sx, -0.40, 0.79)], [0.040, 0.030], 8, "fur"))
    v.append(tube("tail", [(0, 0.24, 1.05), (0, 0.44, 1.00), (0, 0.66, 0.90), (0, 0.86, 0.84), (0, 1.00, 0.88)], [0.09, 0.115, 0.135, 0.095, 0.01], 12, "fur"))
    body = join(v, "body")
    modifier(body, "REMESH", mode="VOXEL", voxel_size=0.026)
    modifier(body, "SMOOTH", factor=0.5, iterations=7)
    bvh = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())
    modifier(body, "DECIMATE", ratio=9000 / max(1, len(body.data.polygons) * 2))

    body.data.materials.clear()
    for m in ("fur", "fur_dark", "fur_light"):
        body.data.materials.append(material(m))
    for poly in body.data.polygons:
        c, n = poly.center, poly.normal
        if n.y < -0.30 and abs(c.x) < 0.25 and 1.02 < c.z < 1.72 and c.y < 0:
            poly.material_index = 2
        elif c.z < 0.17 or (abs(c.x) > 0.70 and c.z < 0.98) or c.y > 0.80 or (c.z > 2.42):
            poly.material_index = 1
    skin(body, bones, [b for b in bones if b != "Root"], 6, {"Head": 0.75, "Tail": 0.9, "Spine": 0.85})
    # A cabeca gira inteira: peso total no osso da cabeca.
    hg = body.vertex_groups["Head"]
    for vert in body.data.vertices:
        if vert.co.y < -0.36 and vert.co.z > 1.76:
            for g in body.vertex_groups:
                g.remove([vert.index])
            hg.add([vert.index], 1.0, "REPLACE")
    parts = [body]

    # Rosto do icone original: olhos em folha inclinados e sorriso com duas presas.
    n = 12
    for sx in (1, -1):
        a, b = Vector((0.052, 2.050)), Vector((0.232, 2.150))
        axis = b - a
        perp = Vector((-axis.y, axis.x)).normalized()
        pts, tris = [], []
        for i in range(n + 1):
            t = i / n
            p = a + axis * t
            w = math.sin(math.pi * t) ** 0.8
            pts += [(p + perp * 0.030 * w), (p - perp * 0.050 * w)]
        for i in range(n):
            tris.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
        shape, tris = project([(p.x * sx, p.y) for p in pts], tris, bvh, 0.016)
        parts.append(rigid(fix_front(mesh_object("eye", shape, tris, ["besta_eye"])), "Head"))
    m = 24
    pts, tris = [], []
    for i in range(m + 1):
        t = -1 + 2 * i / m
        x = 0.200 * t
        top = 1.900 + 0.070 * t * t
        thick = 0.052 * (1 - abs(t) ** 3)
        pts += [(x, top), (x, (top + top - thick) / 2), (x, top - thick)]
    for i in range(m):
        for r in range(2):
            o = i * 3 + r
            tris.append((o, o + 1, o + 4, o + 3))
    shape, tris = project(pts, tris, bvh, 0.012)
    parts.append(rigid(fix_front(mesh_object("mouth", shape, tris, ["void"])), "Head"))
    teeth = [(-0.105, 0.115, 0.027), (0.105, 0.115, 0.027)] + [(x, 0.038, 0.016) for x in (-0.062, -0.022, 0.022, 0.062, -0.145, 0.145)]
    for x, length, w in teeth:
        t = x / 0.200
        z = 1.905 + 0.070 * t * t
        loc, _, _, _ = bvh.ray_cast(Vector((x, -3, z)), Vector((0, 1, 0)))
        y = loc.y - 0.012 if loc else -0.75
        tooth = tube("tooth", [(x, y, z), (x, y - 0.012, z - length * 0.5), (x, y - 0.002, z - length)], [w, w * 0.75, 0.002], 10, "ivory")
        parts.append(rigid(tooth, "Head"))
    nose_loc, _, _, _ = bvh.ray_cast(Vector((0, -3, 2.0)), Vector((0, 1, 0)))
    parts.append(rigid(ball("nose", (0, nose_loc.y - 0.008, 2.0), (0.055, 0.040, 0.036), "fur_dark", 16, 10), "Head"))

    # Garras.
    cseg = 10
    for sx, s in ((1, "Left"), (-1, "Right")):
        for k in (-1, 0, 1):
            x = 0.88 * sx + 0.078 * k
            parts.append(rigid(tube("claw", [(x, -0.415, 0.675), (x, -0.455, 0.590), (x, -0.425, 0.490)], [0.030, 0.023, 0.002], cseg, "ivory"), s + "Hand"))
            fx = 0.34 * sx + 0.080 * k
            parts.append(rigid(tube("toe", [(fx, -0.28, 0.075), (fx, -0.36, 0.070), (fx, -0.42, 0.015)], [0.030, 0.023, 0.002], cseg, "ivory"), s + "Foot"))
        parts.append(rigid(tube("claw", [(0.752 * sx, -0.39, 0.80), (0.715 * sx, -0.45, 0.73), (0.715 * sx, -0.44, 0.65)], [0.026, 0.019, 0.002], cseg, "ivory"), s + "Hand"))

    # Juba: tufos conicos sobre pescoco, ombros e costas.
    rng = random.Random(3)
    tufts = []
    rows = [(-0.30, 2.06, 0.27, 9, 0.30), (-0.14, 1.96, 0.33, 10, 0.36), (0.04, 1.86, 0.39, 9, 0.38)]
    for ri, (y, z, r, count, length) in enumerate(rows):
        for i in range(count):
            t = math.radians(-112 + 224 * i / (count - 1) + (6 if ri % 2 else 0))
            base = Vector((math.sin(t) * r * 0.80, y, z + math.cos(t) * r * 0.62 - 0.05))
            out = Vector((math.sin(t) * 0.62, 0.72, math.cos(t) * 0.55 - 0.05)).normalized()
            ln = length * rng.uniform(0.85, 1.2)
            tip = base + out * ln + Vector((0, 0, -0.10 * ln / 0.3))
            mid = base + out * ln * 0.5 + Vector((0, 0, 0.02))
            tufts.append(rigid(tube("tuft", [base - out * 0.05, mid, tip], [0.115, 0.075, 0.003], 9, "fur_dark", squash=0.6),
                               "Head" if ri == 0 else "Spine"))
    for i in range(4):
        z = 1.62 - i * 0.16
        base = Vector((0, 0.27 - i * 0.015, z))
        tufts.append(rigid(tube("tuft", [base, base + Vector((0, 0.13, -0.03)), base + Vector((0, 0.22, -0.16))], [0.09, 0.055, 0.003], 9, "fur_dark"), "Spine"))
    for sx, s in ((1, "Left"), (-1, "Right")):
        for (x, y, z, dx, dy, dz) in ((0.85, 0.08, 1.33, 0.10, 0.20, -0.02), (0.93, -0.02, 1.16, 0.13, 0.13, -0.05)):
            base = Vector((x * sx, y, z))
            tufts.append(rigid(tube("tuft", [base, base + Vector((dx * sx * 0.5, dy * 0.5, dz)), base + Vector((dx * sx, dy, dz * 3))], [0.07, 0.045, 0.003], 9, "fur_dark"), s + "ForeArm"))
    parts += tufts

    return arm, finish("Besta", arm, parts)


def fix_front(ob):
    """Garante que o desenho projetado olhe para fora do rosto (-Y)."""
    for poly in ob.data.polygons:
        if poly.normal.y > 0:
            poly.flip()
    ob.data.update()
    return ob


if __name__ == "__main__":
    build_mago()
