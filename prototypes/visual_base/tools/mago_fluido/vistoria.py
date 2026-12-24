"""Vistoria quadro a quadro de todos os gestos: saltos, contorno que se cruza, cotovelos na aba, peca fora da tela, comeco e fim exatos.
Uso: python vistoria.py [gesto ...]"""
import math
import sys

import numpy as np

sys.dont_write_bytecode = True
import giz as G
import motor as M

HALF = G.SIZE / 2 / G.UNIT
TOP, LOW = (G.SIZE / 2 + G.FOOT) / G.UNIT, -(G.SIZE / 2 - G.FOOT) / G.UNIT


def crossings(p):
    a, b = p, np.roll(p, -1, 0)
    d = b - a
    n = len(p)
    r = a[None] - a[:, None]
    den = d[:, None, 0] * d[None, :, 1] - d[:, None, 1] * d[None, :, 0]
    with np.errstate(all="ignore"):
        t = (r[..., 0] * d[None, :, 1] - r[..., 1] * d[None, :, 0]) / den
        u = (r[..., 0] * d[:, None, 1] - r[..., 1] * d[:, None, 0]) / den
    hit = (t > 0) & (t < 1) & (u > 0) & (u < 1)
    i, j = np.nonzero(np.triu(hit, 3))
    return [(a, b) for a, b in zip(i, j) if min(b - a, n - b + a) > 2]


def look(name):
    s = M.solve(G.load(name))
    P, N = G.parts(), s["N"]
    pts = [np.stack([p.line.pose(s, i) for i in range(N)]) for p in P]
    note = []
    for part, w in zip(("copa", "aba", "estrela"), pts):
        flat = np.stack([G.project(f) for f in w])
        v = np.hypot(*np.diff(flat, axis=0).transpose(2, 0, 1)).max(1)
        a = np.hypot(*np.diff(flat, 2, axis=0).transpose(2, 0, 1)).max(1)
        for i in range(1, len(v) - 1):
            if v[i] > 1.8 * max(v[i - 1], v[i + 1]) + .035:
                note.append(f"{part}: salto no quadro {i + 1} ({v[i]:.2f} contra {v[i - 1]:.2f} e {v[i + 1]:.2f})")
        out = [i for i in range(N) if (np.abs(flat[i, :, 0]) > HALF - .03).any() or (-flat[i, :, 1] > TOP - .03).any() or (-flat[i, :, 1] < LOW + .03).any()]
        if out:
            note.append(f"{part}: fora da tela nos quadros {out[0]}-{out[-1]}")
        if part == "copa":
            bad = [i for i in range(N) if crossings(flat[i])]
            if bad:
                note.append(f"copa: contorno cruzado em {len(bad)} quadros: {bad[:12]}")
        if part == "aba":
            for i in range(N):
                g = np.unwrap(np.radians(s["ba"][i]))
                k = np.degrees(np.abs(np.diff(g))).max()
                if k > 52:
                    note.append(f"aba: cotovelo de {k:.0f} graus no quadro {i}")
                    break
        print(f"  {part:8s} maior passo {v.max():.2f}  maior mudanca de passo {a.max():.2f}")
    if s["loop"]:
        gap = max(np.abs(w[0] - w[-1]).max() for w in pts)
    else:
        rest = M.solve(G.load("idle"))
        gap = max(max(np.abs(w[k] - p.line.pose(rest, 0)).max() for k in (0, -1)) for w, p in zip(pts, P))
    if gap > .03:
        note.append(f"comeco ou fim fora do lugar: {gap:.3f}")
    # estrela em cima da ponta do tentaculo sem querer
    print(name, N, "quadros;", "sem alertas" if not note else "")
    for t in note:
        print("   -", t)


if __name__ == "__main__":
    for n in sys.argv[1:] or G.exists():
        look(n)
