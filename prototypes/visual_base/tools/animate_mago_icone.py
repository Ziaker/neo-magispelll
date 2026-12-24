"""Motor das animacoes do Chapeu do Mago. Cada gesto e um arquivo em mago_gestos/.

Uso: blender -b --factory-startup --python animate_mago_icone.py -- <saida.blend> [pasta das evidencias] [--so a,b] [--sem-lens]

Tres vidas numa figura so: a base e uma boca (a aba e o queixo, a borda da copa e o labio), a cauda e um
tentaculo que ondula, estica e agarra, e a estrela e um bichinho a parte, com quatro membros.
As poses sao chaves por canal; ondas, balanco e membros moles entram por cima. Tudo e gravado quadro a quadro.

Unidades do desenho: x para a direita e up para cima, com o centro do icone em (0, 0). O chapeu parado vai de
-1.16 a 1.16 em x e de -.90 a 1.08 em up. Angulos em graus, + = para a direita (sentido do relogio).
"""
import glob
import json
import math
import os
import runpy
import sys

import bpy
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import rig_mago_icone as rig  # noqa: E402

K = rig.K
SPINE = [Vector((x, -y)) for x, y in rig.SPINE]
SEG = [b - a for a, b in zip(SPINE, SPINE[1:])]
HOME = Vector((1.0, .24, 0.0))            # onde a estrela fica no icone parado

# --- canais do chapeu (dict "keys")
# x, up, z   posicao (z + vem para a camera)         roll, yaw, pitch   giro do corpo (pitch + = curva-se para nos)
# m          boca aberta, de 0 a cerca de .6          sm   sorriso + / tristeza - (graus nos cantos)
# jaw        queixo torto (graus)                     pull  empurra a copa para cima sem abrir o labio (salto)
# st         estica + / achata - a copa               lean  inclina a copa toda
# c1         enrola a raiz do tentaculo (graus POR junta, 2 juntas)    c2  enrola a ponta (graus POR junta, 4 juntas)
# c3         soma so nas 3 juntas finais: com sinal contrario a c2 faz um S; forte, faz um caracol
# ln         comprimento extra da parte fina: 0 normal, 1 = tres vezes mais longa
# wa         tamanho da onda que corre pelo tentaculo (graus)
# aim        0 a 1: a ponta persegue a estrela        tap  0 a 1: a ponta vai ate o ponto (tx, tu), no espaco do chapeu
CHANNELS = ("x", "up", "z", "roll", "yaw", "pitch", "m", "sm", "jaw", "pull", "st", "lean", "c1", "c2", "c3", "ln", "wa", "aim", "tap", "tx", "tu")
# --- canais da estrela (dict "star")
# x, up, z   posicao do centro no mundo               spin  giro      flip  meia-volta em pe (vira de lado)
# arm        ergue os dois bracos (graus)             hi    ergue so o braco direito (acenar)    leg  balanca a perna
# sq         estica + / achata - em pe                pop   incha + / encolhe -
STAR = ("x", "up", "z", "spin", "flip", "arm", "hi", "leg", "sq", "pop")

EASE = {
    "s": lambda t: t * t * (3 - 2 * t),
    "l": lambda t: t,
    "o": lambda t: 1 - (1 - t) ** 3,
    "q": lambda t: 1 - (1 - t) ** 2,
    "i": lambda t: t ** 3,
    "b": lambda t: 1 + 2.9 * (t - 1) ** 3 + 1.9 * (t - 1) ** 2,      # passa do ponto e volta
}


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------- chaves

def tracks(keys, channels, start=None):
    out = {c: [] for c in channels}
    for f, how, values in sorted(keys, key=lambda k: k[0]):
        for c, v in values.items():
            out[c].append((f, how, v))
    for c, t in out.items():
        if start and (not t or t[0][0] > 1):
            t.insert(0, (1, "s", start.get(c, 0.0)))
    return out


def value(track, f):
    """Como cada chave e alcancada: s suave, l reta, o/q freia, i acelera, b passa do ponto e volta,
    c passa pela chave sem parar (curva continua) e y e uma queda ou um pulo sob a gravidade (so para "up")."""
    if not track:
        return 0.0
    if f <= track[0][0]:
        return track[0][2]
    for n, ((a, _, u), (b, how, v)) in enumerate(zip(track, track[1:])):
        if f > b:
            continue
        t = (f - a) / (b - a)
        after = track[n + 2] if n + 2 < len(track) else None
        if how == "c" or (track[n][1] == "c" and how in "sc"):
            before = track[n - 1] if n else None
            m0 = (v - before[2]) / (b - before[0]) * (b - a) if track[n][1] == "c" and before else 0.0
            m1 = (after[2] - u) / (after[0] - a) * (b - a) if how == "c" and after else 0.0
            return (2 * t ** 3 - 3 * t * t + 1) * u + (t ** 3 - 2 * t * t + t) * m0 + (3 * t * t - 2 * t ** 3) * v + (t ** 3 - t * t) * m1
        if how == "y":
            return u + (v - u) * (t * t if v < u else 1 - (1 - t) ** 2)
        return u + (v - u) * EASE[how](t)
    return track[-1][2]


def spring(force, freq, damp, loop, sub=8):
    w, a, v, out = math.tau * freq / rig.FPS, 0.0, 0.0, []
    seq = force[:-1] * 4 + force[-1:] if loop else force
    for x in seq:
        for _ in range(sub):
            v += (x - w * w * a - 2 * damp * w * v) / sub
            a += v / sub
        out.append(a)
    return out[-len(force):]


def second(seq, loop):
    n = len(seq)
    get = (lambda i: seq[i % (n - 1)]) if loop else (lambda i: seq[max(0, min(n - 1, i))])
    return [get(i + 1) - 2 * get(i) + get(i - 1) for i in range(n)]


def fade(seq, loop, tail=8):
    n = len(seq)
    return seq if loop else [v * smooth((n - 1 - i) / tail) for i, v in enumerate(seq)]


def clip(v, top):
    return max(-top, min(top, v))


# ------------------------------------------------------------------- geometria

def turn2(v, deg):
    """Gira no sentido do relogio (+ cai para a direita)."""
    a = math.radians(deg)
    return Vector((v.x * math.cos(a) + v.y * math.sin(a), -v.x * math.sin(a) + v.y * math.cos(a)))


def chain(angles, slides, base):
    """Juntas da copa no espaco do chapeu, dados o giro e o deslize de cada osso."""
    at, total, out = SPINE[0] + base, 0.0, [SPINE[0] + base]
    for i, seg in enumerate(SEG):
        total += angles[i]
        step = seg + (slides[i + 1] if i + 1 < len(SEG) else Vector((0, 0)))
        at = at + turn2(step, total)
        out.append(at)
    return out


def reach(angles, slides, base, goal, weight, ln):
    """Dobra o tentaculo ate a ponta tocar o alvo; se nao alcanca, estica."""
    new, extra = list(angles), 0.0
    for _ in range(9):
        sl = [s + (SEG[i - 1] * extra if i >= 4 else Vector((0, 0))) for i, s in enumerate(slides)]
        for _ in range(14):
            for j in (6, 5, 4, 3, 2):
                pts = chain(new, sl, base)
                a, b = pts[-1] - pts[j], goal - pts[j]
                if a.length < 1e-4 or b.length < 1e-4:
                    continue
                d = math.degrees(math.atan2(a.y, a.x) - math.atan2(b.y, b.x))
                d = (d + 180) % 360 - 180
                new[j] = clip(new[j] + clip(d, 25) * .6, 78 if j > 2 else 32)
        if (chain(new, sl, base)[-1] - goal).length < .03 or ln + extra > 1.5:
            break
        extra += .2
    mix = [a + (b - a) * weight for a, b in zip(angles, new)]
    return mix, [s + (SEG[i - 1] * extra * weight if i >= 4 else Vector((0, 0))) for i, s in enumerate(slides)]


def vec(x, up, z=0.0):
    return Vector((x * K, -z * K, up * K))


def unvec(v):
    return Vector((v.x / K, v.z / K, -v.y / K))


def rot(roll, yaw=0.0, pitch=0.0):
    return Euler((math.radians(pitch), math.radians(roll), math.radians(yaw)), "XYZ").to_matrix()


# ------------------------------------------------------------------- gravar

def set_bone(pb, r=None, t=None):
    m = pb.bone.matrix_local.to_3x3()
    pb.rotation_quaternion = (m.inverted() @ (r or Matrix.Identity(3)) @ m).to_quaternion()
    pb.location = m.inverted() @ (t or Vector())


def key(pb, f, last):
    q = pb.rotation_quaternion.copy()
    if pb.name in last and q.dot(last[pb.name]) < 0:
        q.negate()
        pb.rotation_quaternion = q
    last[pb.name] = q
    pb.keyframe_insert("rotation_quaternion", frame=f)
    pb.keyframe_insert("location", frame=f)


def bake(arm, name, spec):
    pose = arm.pose.bones
    loop, n = spec.get("loop", False), spec["n"]
    arm.animation_data.action = bpy.data.actions.new(name)
    t = tracks(spec["keys"], CHANNELS, {})
    s = tracks(spec["star"], STAR, {"x": HOME.x, "up": HOME.y})
    rows = [{c: value(t[c], f) for c in CHANNELS} for f in range(1, n + 1)]
    star = [{c: value(s[c], f) for c in STAR} for f in range(1, n + 1)]

    # Inercia: o chapeu acelera para um lado e o tentaculo fica para tras.
    push = [clip(-a * 34 - b * .30, 8) for a, b in zip(second([r["x"] for r in rows], loop), second([r["roll"] for r in rows], loop))]
    sway = fade(spring(push, 2.3, .24, loop), loop)
    # Membros moles da estrela: as pontas atrasam em relacao ao centro.
    drag = [fade(spring([clip(-a * .55, .06) for a in second([r[c] for r in star], loop)], 4.2, .22, loop), loop) for c in ("x", "up")]

    base0 = rig.place((0, .66))
    pivot = rig.place(spec["pivot"]) if "pivot" in spec else base0
    waves, last, ctx = spec.get("waves", max(1, round(n / 38))), {}, []
    for i, (r, q) in enumerate(zip(rows, star)):
        f = i + 1
        spin = rot(r["roll"], r["yaw"], r["pitch"])
        shift = vec(r["x"], r["up"], r["z"]) + (pivot - base0) - spin @ (pivot - base0)
        set_bone(pose["Body"], spin, shift)
        to_world = lambda p: unvec(spin @ (vec(p.x, p.y) + rig.place((0, 0)) - base0) + base0 + shift - rig.place((0, 0)))
        flat = lambda w: (lambda v: Vector((v.x, v.y)))(unvec(spin.inverted() @ (vec(*w) + rig.place((0, 0)) - base0 - shift) + base0 - rig.place((0, 0))))

        # Tentaculo: chaves + onda que corre da raiz para a ponta + inercia.
        sw = clip(sway[i], 15)
        angles = [r["lean"] + sw * .2]
        for j in range(1, 7):
            phase = math.tau * (waves * i / (n - 1) - j * .15)
            angles.append((r["c1"] if j < 3 else r["c2"]) + (r["c3"] if j > 3 else 0) + r["wa"] * math.sin(phase) * (j / 6) ** 1.2 + sw * (.12 + .13 * j))
        slides = [Vector((0, 0))] + [SEG[j - 1] * (r["st"] if j < 4 else r["st"] * .4 + r["ln"] * 2) for j in range(1, 7)]
        lift = Vector((0, r["m"] * .32 + r["pull"]))
        if r["tap"] > .001:
            angles, slides = reach(angles, slides, lift, Vector((r["tx"], r["tu"])), min(1, r["tap"]), r["ln"])
        at = Vector((q["x"], q["up"], q["z"]))
        if r["aim"] > .001:
            angles, slides = reach(angles, slides, lift, flat(at + Vector((0, .10, 0))), min(1, r["aim"]), r["ln"])
        joints = chain(angles, slides, lift)
        for j, b in enumerate(rig.TAIL):
            set_bone(pose[b], rot(angles[j]), vec(*(lift if j == 0 else slides[j])))
        set_bone(pose["Lip"], None, vec(0, r["m"] * .42))

        # Boca: o queixo desce, os cantos sobem para continuar perto da copa.
        set_bone(pose["Brim"], rot(r["jaw"]), vec(0, -r["m"] * .62))
        corner = r["sm"] + r["m"] * 34
        set_bone(pose["BrimR"], rot(-corner))
        set_bone(pose["BrimL"], rot(corner))

        # Estrela
        sr = rot(q["spin"], q["flip"])
        set_bone(pose["Star"], sr, vec(*(at - HOME)))
        lag = sr.inverted() @ vec(drag[0][i], drag[1][i])
        for b, (x, y) in rig.LIMBS.items():
            v = Vector((x * .24, -y * .24))
            size = (1 + q["pop"]) * (1 + q["sq"] if x == 0 else 1 - q["sq"] * .55)
            swing = {"StarE": -q["arm"] - q["hi"], "StarW": q["arm"], "StarS": q["leg"], "StarN": 0}[b]
            w = turn2(v * max(.25, size), swing) - v
            set_bone(pose[b], None, vec(w.x, w.y) + lag)

        # A carta recebe a ponta do tentaculo, a boca e a estrela, para poder ficar presa a eles.
        ctx.append({"tip": to_world(joints[-1]), "mouth": to_world(Vector((0, -.50 - r["m"] * .15))), "star": at, "roll": r["roll"]})
        card = spec["card"](min(f, spec["release"]), ctx) if "card" in spec else None
        x, up, z, a = card or (-1.3, -.3, 0, 0)
        set_bone(pose["Card"], rot(a), rig.place((0, 0)) + vec(x, up, z) - pose["Card"].bone.head_local)
        for pb in pose:
            if pb.name != "Root":
                key(pb, f, last)
        spec.setdefault("shown", {})[f] = card is not None and f <= spec.get("release", 0)
    action = arm.animation_data.action
    action.use_fake_user = True
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for fc in bag.fcurves:
                    for kp in fc.keyframe_points:
                        kp.interpolation = "LINEAR"
    return action


# ------------------------------------------------------------------- evidencias

def activate(arm, action):
    arm.animation_data.action = action
    arm.animation_data.action_slot = action.slots[0]
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = (int(v) for v in action.frame_range)


def dump(arm, obs, folder, clips):
    """Contornos no espaco, quadro a quadro, para filma_mago_icone.py."""
    deps, data = bpy.context.evaluated_depsgraph_get(), {}
    for name, spec in clips.items():
        activate(arm, bpy.data.actions[name])
        frames = []
        for f in range(1, spec["n"] + 1):
            bpy.context.scene.frame_set(f)
            deps.update()
            parts = []
            for ob in obs.values():
                ev = ob.evaluated_get(deps)
                parts.append([[round(c, 4) for c in ev.matrix_world @ v.co] for v in ev.data.vertices])
            c = arm.pose.bones["Card"]
            frames.append({"parts": parts, "card": [list(c.head), list((c.tail - c.head).normalized())] if spec["shown"][f] else None})
        data[name] = {"release": spec.get("release"), "loop": spec.get("loop", False), "land": spec.get("land"), "frames": frames}
    data["rest"] = [[[round(c, 4) for c in v.co] for v in ob.data.vertices] for ob in obs.values()]
    with open(os.path.join(folder, "mago.json"), "w", encoding="utf-8") as h:
        json.dump(data, h)


def audit(arm, lens, folder, clips):
    sc = bpy.context.scene
    sc.motion_lens_output_dir = folder
    total = {}
    for name, spec in clips.items():
        activate(arm, bpy.data.actions[name])
        sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": spec["n"], **({"loop_tolerance": 0.01} if spec.get("loop") else {})})
        res = lens.analyze_motion(bpy.context, armature_name=arm.name, profile=spec["profile"], use_cache=False, max_issues=400)
        with open(os.path.join(folder, name + "_motion_lens.txt"), "w", encoding="utf-8") as h:
            h.write(lens.build_report(bpy.context, analysis=res))
        lens.render_graphs(bpy.context, output_path=os.path.join(folder, name + "_graficos.png"), analysis=res)
        frames = {}
        for i in res.all_issues:
            if i.severity in ("ALTO", "MEDIO"):
                frames.setdefault(i.frame, []).append(f"{i.kind} {i.bone}")
        total[name] = {"nota": res.overall_score, "contrato": res.contract.get("violations"), "alertas": frames}
        print("LENS", name, res.overall_score, "contrato", res.contract.get("violations"), {k: len(v) for k, v in sorted(frames.items())})
    with open(os.path.join(folder, "resumo.json"), "w", encoding="utf-8") as h:
        json.dump(total, h, ensure_ascii=False, indent=1)


ORDER = ["idle", "look", "throw_low", "throw_spin", "throw_high", "react", "laugh", "hurt"]


def load(only=None):
    found = {os.path.basename(p)[:-3]: p for p in glob.glob(os.path.join(HERE, "mago_gestos", "*.py"))}
    return {n: runpy.run_path(found[n])["CLIP"] for n in ORDER if n in found and (not only or n in only)}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    only = args[args.index("--so") + 1].split(",") if "--so" in args else None
    clips = load(only)
    arm, obs = rig.build()
    lens = rig.lens_setup()
    arm.animation_data_create()
    for name, spec in clips.items():
        bake(arm, name, spec)
    activate(arm, bpy.data.actions[next(iter(clips))])
    bpy.context.preferences.filepaths.save_version = 0
    os.makedirs(os.path.dirname(os.path.abspath(args[0])), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(args[0]), compress=True)
    print("SALVO", args[0], list(clips))
    if len(args) > 1 and not args[1].startswith("--"):
        os.makedirs(args[1], exist_ok=True)
        dump(arm, obs, args[1], clips)
        if "--sem-lens" not in args:
            audit(arm, lens, args[1], clips)
