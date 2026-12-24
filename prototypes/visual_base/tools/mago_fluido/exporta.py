"""Resolve os gestos e grava as poses para no_blender.py. Uso: python exporta.py <poses.npz> [gesto ...]"""
import sys

import numpy as np

sys.dont_write_bytecode = True
import giz as G
import motor as M


def quads(a, b):
    i = np.arange(a * b).reshape(a, b)
    return np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)


t, v = np.meshgrid(M.T, M.V, indexing="ij")
crown = M.Skin(0, M.CROWN.reshape(-1, 2), (t.ravel(), v.ravel()))
s_, w_ = np.meshgrid(M.S, np.linspace(0, 1, 3), indexing="ij")
brim = M.Skin(1, M.BRIM.reshape(-1, 2), (s_.ravel(),))
sp = np.r_[M.STAR, M.HOME[None]]
star = M.Skin(2, sp)
star_w = np.c_[1 - star.w.sum(1), star.w]
fan = np.array([[8, i, (i + 1) % 8] for i in range(8)])
mesh = {"Copa": {"p": crown.p, "z": .02 * t.ravel(), "f": quads(M.NT, M.NV), "w": crown.w},
        "Aba": {"p": brim.p, "z": np.full(len(brim.p), .03), "f": quads(M.NS, 3), "w": brim.w},
        "Estrela": {"p": sp, "z": np.full(9, .06), "f": fan, "w": star_w}}
rest = {k: getattr(M, k) for k in ("K", "CENTER", "PIVOT", "FPS", "NB", "NA", "SPINE", "RHO", "BC", "BRHO", "HOME", "LIMB")}
rest["mesh"] = mesh
clips = {}
for n in sys.argv[2:] or G.exists():
    s = M.solve(G.load(n))
    keep = {k: s[k] for k in ("N", "loop", "body", "cp", "ca", "cs", "lip", "bp", "ba", "bs", "star", "spin", "flip", "limbs", "pop", "card")}
    keep["check"] = {i: {p: k.pose(s, i)[:, :2] for p, k in (("Copa", crown), ("Aba", brim), ("Estrela", star))} for i in range(0, s["N"], 7)}
    clips[n] = keep
np.savez_compressed(sys.argv[1], rest=np.array(rest, object), clips=np.array(clips, object))
print("POSES", sys.argv[1], {n: c["N"] for n, c in clips.items()})
