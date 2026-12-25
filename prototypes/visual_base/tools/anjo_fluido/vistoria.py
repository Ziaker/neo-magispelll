"""Vistoria quadro a quadro: saltos, peca fora da tela, asa que se cruza, comeco e fim exatos, tracos parados fora do lugar.
Uso: python vistoria.py [gesto ...]"""
import sys

import numpy as np

sys.dont_write_bytecode = True
import corpo as C
import tela as V

HALF = V.SIZE / 2 / V.UNIT
LOW, TOP = (V.SIZE / 2 - V.FOOT) / V.UNIT, -(V.SIZE / 2 + V.FOOT) / V.UNIT
NAMES = ["asa esquerda", "asa direita", "traco a", "traco b", "traco c", "aureola"]


def outlines(s, i):
    b = s["body"][i]
    see = lambda w: C.flat(C.to_world(b, w[:, :2], w[:, 2]))
    out = [see(C.pose_wing(s["asas"][i][j], 2 * j - 1, *V._skin(V.WINGS[j].pts, None))) for j in range(2)]
    for j in range(3):
        q = s["tracos"][i][j]
        out.append(see(np.c_[C.pose_stroke(q, j, *V._skin(V.STROKES[j].pts, j)), np.full(len(V.STROKES[j].pts), q[2])]))
    h = s["halo"][i]
    out.append(see(np.c_[C.ring(h, V.A_OUT)[1], np.full(len(V.A_OUT), h[2])]))
    return out


def crossings(p):
    d = np.roll(p, -1, 0) - p
    n, r = len(p), p[None] - p[:, None]
    den = d[:, None, 0] * d[None, :, 1] - d[:, None, 1] * d[None, :, 0]
    with np.errstate(all="ignore"):
        t = (r[..., 0] * d[None, :, 1] - r[..., 1] * d[None, :, 0]) / den
        u = (r[..., 0] * d[:, None, 1] - r[..., 1] * d[:, None, 0]) / den
    i, j = np.nonzero(np.triu((t > 0) & (t < 1) & (u > 0) & (u < 1), 3))
    return sum(1 for a, b in zip(i, j) if min(b - a, n - b + a) > 2)


def look(name):
    s = C.solve(V.load(name))
    N, note = s["N"], []
    every = [outlines(s, i) for i in range(N)]
    for k, part in enumerate(NAMES):
        f = np.stack([e[k] for e in every])
        if k == 5:                                       # ao passar de perfil o aro troca de face; a silhueta e a mesma
            v = np.r_[np.abs(np.diff(f.min(1), axis=0)).max(1)[None], np.abs(np.diff(f.max(1), axis=0)).max(1)[None]].max(0)
        else:
            v = np.hypot(*np.diff(f, axis=0).transpose(2, 0, 1)).max(1)
        for i in range(1, len(v) - 1):
            if v[i] > 1.8 * max(v[i - 1], v[i + 1]) + .035:
                note.append(f"{part}: salto no quadro {i + 1} ({v[i]:.2f} contra {v[i - 1]:.2f} e {v[i + 1]:.2f})")
        out = [i for i in range(N) if (np.abs(f[i, :, 0]) > HALF - .03).any() or (f[i, :, 1] < TOP + .03).any() or (f[i, :, 1] > LOW - .03).any()]
        if out:
            note.append(f"{part}: fora da tela nos quadros {out[0]}-{out[-1]}")
        if k < 2:
            turn = np.abs(np.cos(np.radians(s["asas"][:, k, 7])))
            bad = [i for i in range(N) if turn[i] > .35 and crossings(f[i])]
            if bad:
                note.append(f"{part}: contorno cruzado em {len(bad)} quadros: {bad[:12]}")
        print(f"  {part:13s} maior passo {v.max():.2f}")
    rest = [every[-1]] if s["loop"] else [outlines(C.solve(V.load("idle")), 0)] * 2
    gap = max(np.abs(a - b).max() for e, r in zip((every[0], every[-1]), rest) for a, b in zip(e, r))
    if gap > .03:
        note.append(f"comeco ou fim fora do lugar: {gap:.3f}")
    print(name, N, "quadros;", "sem alertas" if not note else f"{len(note)} alertas")
    for t in note:
        print("   -", t)


if __name__ == "__main__":
    for n in sys.argv[1:] or V.exists():
        look(n)
