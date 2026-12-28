"""Formas do Chapeu para o Blender, tiradas do icone aprovado (mago_fluido/motor.py): contorno, riscado e recheio de cada peca,
com o lugar de cada ponto ao longo da peca e as formas da boca. Roda fora do Blender, uma vez so:  python forma.py"""
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "../mago_fluido"))
import giz as G
import motor as M

ABRE = [-.25, .35, .70, 1.10]                     # chaves de forma da boca; 0 e o repouso
out = {}


def reparte(p, tv, passo):
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    q = np.linspace(0, d[-1], int(round(d[-1] / passo)) + 1)
    return np.c_[np.interp(q, d, p[:, 0]), np.interp(q, d, p[:, 1])], np.stack([np.interp(q, d, tv[:, k]) for k in range(tv.shape[1])], 1)


def quads(a, b):
    i = np.arange(a * b).reshape(a, b)
    return np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)


def riscado(i):
    """Linhas cortadas no contorno parado, com pontos a cada .042."""
    skin, runs = G.Part(i).hatch[0]
    ini, raio = [], []
    for a, b, w in runs:
        ini.append((a, b))
        raio.append(w / 2)
    return skin, np.array(ini), np.array(raio)


def aba(p, s, m, sm):
    """Onde fica cada ponto da aba com a boca aberta (m) e sorrindo (sm)."""
    X, Y = M._bm[:, 0], M._bm[:, 1]
    q = X / 1.16
    r = np.abs(q)
    bacia = np.where(r < .80, np.maximum(0, 1 - (r / .80) ** 2.3) ** 1.35, 0)
    c = np.c_[X * (1 - .20 * m), Y - m * .56 * bacia + sm * .34 * (r ** 2 - .16) + m * .10 * r ** 2]
    ang = np.interp(M.SB, M.S, np.unwrap(np.radians(M.tangent(c))) * 180 / np.pi)
    lam = np.interp(M.SB, M.S, np.hypot(*np.gradient(c, axis=0).T) / np.hypot(*np.gradient(M._bm, axis=0).T))
    pos, esc = M.at_param(c, M.SB), np.stack([np.clip(lam, .6, 1.7) ** -.35 * (1 - .10 * m), lam], 1)
    d = p[:, None] - M.BC[None]
    loc = M.rot2(d, -M.BRHO[None]) * esc[None]
    return ((M.rot2(loc, ang[None]) + pos[None]) * M.bspline(s, M.NA)[..., None]).sum(1)


def copa(p, t, v, q):
    """labio: a base arqueia quando a boca abre; desdem: um canto sobe; olho: a base vira a palpebra de cima."""
    w = M.lip_weight(t, v)
    p = p.copy()
    if q == "labio":
        p[:, 1] += .19 * w.sum(-1)
    elif q == "desdem":
        p[:, 1] += .07 * (w[:, 1] - w[:, 0])
    else:
        perto = np.clip(1 - t / .34, 0, 1) ** 2
        u = 2 * v - 1
        p[:, 0] += u * .40 * perto
        p[:, 1] += perto * (.36 * (1 - u * u) - .06 * u * u)
    return p


# copa
grade = M.CROWN
t = np.repeat(M.T[:, None], M.NV, 1).ravel()
v = np.repeat(M.V[None], M.NT, 0).ravel()
line = np.vstack([grade[:, 0], grade[:, -1][::-1][1:], grade[0][::-1][1:]])
tv = np.vstack([np.c_[M.T, 0 * M.T], np.c_[M.T, 0 * M.T + 1][::-1][1:], np.c_[0 * M.V, M.V][::-1][1:]])
p, uv = reparte(line, tv, .03)
sk, runs, raio = riscado(0)
d, i = M._crown_tree.query(sk.p, k=4)
w = 1 / (d + 1e-5)
w /= w.sum(1, keepdims=True)
hv = (M._grid_v.ravel()[i] * w).sum(1)
for nome, P, T_, V_ in (("copa_linha", p[:-1], uv[:-1, 0], uv[:-1, 1]), ("copa_fundo", grade.reshape(-1, 2), t, v), ("copa_risco", sk.p, sk.t, hv)):
    out[nome], out[nome + "_t"] = P, T_
    for q in ("labio", "desdem", "olho"):
        out[nome + "_" + q] = copa(P, T_, V_, q) - P
out["copa_fundo_f"], out["copa_risco_i"], out["copa_risco_r"] = quads(M.NT, M.NV), runs, raio
# aba
line = np.vstack([M._top, M._bot[::-1][1:]])
p, uv = reparte(line, np.r_[M.S, M.S[::-1][1:]][:, None], .03)
sk, runs, raio = riscado(1)
s = np.repeat(M.S[:, None], 3, 1).ravel()
for nome, P, S_ in (("aba_linha", p[:-1], uv[:-1, 0]), ("aba_fundo", M.BRIM.reshape(-1, 2), s), ("aba_risco", sk.p, sk.t)):
    base = aba(P, S_, 0, 0)
    out[nome], out[nome + "_t"] = P, S_
    for k, m in enumerate(ABRE):
        out[f"{nome}_abre{k}"] = aba(P, S_, m, 0) - base
    out[nome + "_sorri"], out[nome + "_triste"] = aba(P, S_, 0, 1) - base, aba(P, S_, 0, -1) - base
    print(nome, "repouso difere do icone em", np.abs(base - P).max().round(4))
out["aba_fundo_f"], out["aba_risco_i"], out["aba_risco_r"] = quads(M.NS, 3), runs, raio
out["abre"] = np.array(ABRE)
# estrela
p = np.vstack([M.STAR, M.STAR[:1]])
pts = G.resample(p, .03)[:-1]
sk, runs, raio = riscado(2)
out["estrela_linha"], out["estrela_risco"], out["estrela_risco_i"], out["estrela_risco_r"] = pts, sk.p, runs, raio
out["estrela_fundo"] = np.vstack([M.HOME[None], pts])
# espinha com 16 ossos
NB = 17
tb = np.linspace(0, 1, NB)
esp = M.at_param(M._mid, tb)
out["espinha"], out["tb"] = esp, tb
out["meia"] = np.interp(tb, M.T, np.hypot(*(M.L - M.R).T) / 2)
out["aba_meio"] = M._bm
np.savez_compressed(os.path.join(AQUI, "forma.npz"), **out)
print("FORMA", {k: v.shape for k, v in out.items() if v.ndim and len(v) > 40 and "_" in k and not k.split("_")[-1].startswith(("abre", "sorri", "triste", "olho", "lab", "des"))})
