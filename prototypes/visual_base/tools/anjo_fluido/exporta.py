"""Resolve os gestos e grava os ossos prontos para o Blender.
Uso: python exporta.py <poses.npz> [gesto ...]    depois: blender -b --factory-startup --python no_blender.py -- <poses.npz> <saida.blend> [pasta dos relatorios]

Cada osso guarda a origem parada (h), a direcao (ang) e, por quadro, deslocamento (x, up, z), giro 3x3 e escala nos eixos dele,
sempre no espaco do pai. O eixo de giro usa o mundo do Blender: x direita, y para dentro da tela, z para cima."""
import math
import sys

import numpy as np

sys.dont_write_bytecode = True
import corpo as C
import tela as V

NR = 7
XR = np.linspace(-C.MID, C.MID, NR)
SIDE = ("E", "D")


def turn(deg):
    """Giro no plano da tela, sentido do relogio."""
    a = math.radians(deg)
    return np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])


def spin(deg):
    """Giro no eixo vertical: a direita vem para quem ve."""
    a = math.radians(deg)
    return np.array([[math.cos(a), math.sin(a), 0], [-math.sin(a), math.cos(a), 0], [0, 0, 1]])


def ring_axes(e, y):
    e, y = math.radians(e), math.radians(y)
    e1 = np.array([math.cos(y), -math.sin(y), 0])
    e2 = np.array([math.cos(e) * math.sin(y), math.cos(e) * math.cos(y), math.sin(e)])
    return np.stack([e1, e2, np.cross(e1, e2)], 1)


BONES = [("Corpo", "Root", C.PIVOT, 0, .2), ("Aureola", "Corpo", C.AT, 0, .2)]
for j in range(NR):
    BONES += [(f"Curva{j}", "Aureola", C.AT, 0, .06), (f"Aro{j}", f"Curva{j}", C.AT + [XR[j], 0], 0, .12)]
for i, n in enumerate("ABC"):
    for j in range(3):
        BONES.append((f"Traco{n}{j}", "Corpo", C.S_C[i] + C.rot(np.array([0., 1.]), C.S_A[i]) * (j - 1) * C.S_L[i] / 2, C.S_A[i], .08))
for s, n in ((-1, "E"), (1, "D")):
    BONES.append((f"Asa{n}", "Corpo", C.RAIZ * [s, 1], 0, .12))
    for k, a, b in C.OSSOS_ASA:
        v = (C.JOINT[b] - C.JOINT[a]) * [s, 1]
        BONES.append((k + n, f"Asa{n}", C.JOINT[a] * [s, 1], math.degrees(math.atan2(v[0], v[1])), float(np.hypot(*v))))
BONES.append(("Carta", "Root", np.array([-1.3, .3]), 0, .3))
HEAD = {n: np.asarray(h, float) for n, _, h, *_ in BONES}


def bones(s, i):
    """Nome -> (deslocamento x up z, giro 3x3, escala) no quadro i."""
    out, one = {}, (1, 1, 1)
    b = s["body"][i]
    out["Corpo"] = ((b[0], b[1], b[2]), C.euler(*b[3:6]), ((1 + b[6]) ** -.5, 1 + b[6], 1))
    x, u, z, r, o, y, g, q, k = s["halo"][i]
    out["Aureola"] = ((x, u, z), turn(r), one)
    A = ring_axes(o, y) @ ring_axes(C.E0, 0).T
    wide = (1 + g) * (1 + q)
    for j in range(NR):
        xj = XR[j] * abs(math.cos(math.radians(y))) * wide
        out[f"Curva{j}"] = ((0, k * ((xj / C.R) ** 2 - .5), 0), np.eye(3), (wide, (1 + g) / (1 + q), 1 + g))
        d = A @ np.array([XR[j], 0, 0]) - [XR[j], 0, 0]
        out[f"Aro{j}"] = ((d[0], d[2], -d[1]), A, one)
    for t, n in enumerate("ABC"):
        v = s["tracos"][i][t]
        a, c = C.stroke_bones(v, t)
        for j in range(3):
            l = c[j] - HEAD[f"Traco{n}{j}"]
            out[f"Traco{n}{j}"] = ((l[0], l[1], v[2]), turn(a[j] - C.S_A[t]), (v[5], v[4] if j == 1 else 1, 1))
    for w, (sg, n) in enumerate(((-1, "E"), (1, "D"))):
        a = s["asas"][i][w]
        h = HEAD[f"Asa{n}"]
        out[f"Asa{n}"] = ((a[0] - h[0], a[1] - h[1], a[2]), spin(sg * a[7]), (a[8],) * 3)
        ang, o_, q_ = C.wing_bones(a, sg)
        for (k_, *_), g_, o1, q1 in zip(C.OSSOS_ASA, ang, o_, q_):
            l = q1 / a[8] + C.RAIZ - o1
            out[k_ + n] = ((sg * l[0], l[1], 0), turn(sg * g_), one)
    c = V.card_at(s, i)
    out["Carta"] = ((0, 0, 0), np.eye(3), one) if c is None else ((c[0] + 1.3, c[1] - .3, c[2]), turn(c[3]), one)
    return out


def ring_weights(p):
    return C._m.bspline((p[:, 0] / C.MID + 1) / 2, NR)


if __name__ == "__main__":
    clips = {}
    for name in sys.argv[2:] or V.exists():
        s = C.solve(V.load(name))
        rows = [bones(s, i) for i in range(s["N"])]
        want = {}
        for i in sorted({int(v) for v in np.linspace(0, s["N"] - 1, 7)}):
            b, W = s["body"][i], {}
            for j, n in enumerate(SIDE):
                q = C.pose_wing(s["asas"][i][j], 2 * j - 1, C.ASA, C.wing_weights(C.ASA))
                W["Asa" + n] = C.to_world(b, q[:, :2], q[:, 2])
            for j, n in enumerate("ABC"):
                v = s["tracos"][i][j]
                W["Traco" + n] = C.to_world(b, C.pose_stroke(v, j, C.TRACOS[j], C.stroke_weights(C.TRACOS[j], j)), v[2])
            a = np.arange(48) * math.tau / 48
            mid, *_, deep = C.ring(s["halo"][i], a)
            W["Aureola"] = C.to_world(b, mid, deep)
            want[i] = W
        clips[name] = {"N": s["N"], "loop": s["loop"], "check": want, "hit": V.load(name).get("hit"), "release": s.get("release"),
                       "loc": {n: np.array([r[n][0] for r in rows], float) for n in HEAD}, "rot": {n: np.array([r[n][1] for r in rows], float) for n in HEAD},
                       "scl": {n: np.array([r[n][2] for r in rows], float) for n in HEAD}}
    a = np.arange(48) * math.tau / 48
    rest = {"FPS": C.FPS, "K": C._m.K, "CENTER": C._m.CENTER, "BONES": BONES, "TH": C.TH,
            "mesh": {"AsaE": (C.ASA * [-1, 1], [k + "E" for k, *_ in C.OSSOS_ASA]), "AsaD": (C.ASA, [k + "D" for k, *_ in C.OSSOS_ASA]),
                     **{"Traco" + n: (C.TRACOS[i], [f"Traco{n}{j}" for j in range(3)]) for i, n in enumerate("ABC")}},
            "ring": np.stack([np.cos(a) * C.MID, np.sin(a) * C.MID * C.SIN0, np.sin(a) * C.MID * math.cos(math.radians(C.E0))], 1) + [*C.AT, 0]}
    fill = {}
    for n, (p, _) in rest["mesh"].items():               # recheio, para a malha dobrar por dentro tambem
        lo, hi = p.min(0), p.max(0)
        g = np.stack(np.meshgrid(np.arange(lo[0], hi[0], .06), np.arange(lo[1], hi[1], .06)), -1).reshape(-1, 2)
        ok = V.icone.np.array([]) if not len(g) else __import__("giz").inside(p, g)
        g = g[ok]
        g = g[[np.hypot(*(p - q).T).min() > .025 for q in g]] if len(g) else g
        fill[n] = g
    rest["fill"] = fill
    every = {n: np.vstack([p, fill[n]]) for n, (p, _) in rest["mesh"].items()}
    rest["w"] = {"AsaE": C.wing_weights(every["AsaE"] * [-1, 1]), "AsaD": C.wing_weights(every["AsaD"]),
                 **{"Traco" + n: C.stroke_weights(every["Traco" + n], i) for i, n in enumerate("ABC")}, "Aureola": ring_weights(rest["ring"][:, :2] - C.AT)}
    np.savez_compressed(sys.argv[1], rest=np.array(rest, object), clips=np.array(clips, object))
    print("POSES", list(clips), {n: v["N"] for n, v in clips.items()})
