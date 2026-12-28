"""Roda no Blender aberto (MCP). Traz a Besta do jogo, prende a lingua (8 ossos) no osso da boca e anima por cima dos gestos reais dela.
A mesma linha do tempo para as tres: parada, lambida, susto, risada, parada. Grava lingua.blend e movimento.json, que filma.py desenha.

Canais da lingua: ang (na raiz), c1 (no meio), c2 (na ponta), em graus, + para a direita da tela; fora (0 = dentro da boca, 1 = toda
fora: ela escorrega, a raiz some primeiro); comp (estica; afina junto); onda (graus da onda que corre ate a ponta)."""
import importlib
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", "..", ".."))
sys.path[:0] = [p for p in (os.path.join(AQUI, "..", "mago_volume"),) if p not in sys.path]
import casa  # noqa: E402

import lingua as LINGUA  # noqa: E402

casa.ARQ = os.path.join(AQUI, "lingua.blend")
FPS, NB, K = 60, 8, .95                              # K = tamanho do icone no modelo (Enemy.ICON)
CENTRO = Vector((0, -1.05, 1.95))                    # Enemy.FACE
CARA = ("Root", "Hips", "Spine", "Head", "EyeL", "EyeR", "Mouth")
N = 540
# (quadro em que comeca, clipe, quadro do clipe, quanto dura a passagem)
TEMPO = [(0, "idle", 0, 0), (240, "react", 0, 3), (302, "idle", 0, 9), (360, "laugh", 0, 3), (458, "idle", 0, 9), (506, "idle0", 0, 34)]
PESO = {"ang": (.55, .35, .10, 0, 0, 0, 0, 0), "c1": (0, .12, .26, .28, .22, .12, 0, 0), "c2": (0, 0, 0, .08, .20, .26, .26, .20)}
PADRAO = {"ang": 0, "c1": 0, "c2": 0, "fora": 1, "comp": 1, "onda": 0}


def mola(u):
    u = np.maximum(u, 0)
    return 1 - np.exp(-3.2 * u) * np.cos(math.pi * 1.5 * u)


JEITO = {"vai": lambda u: u * u * (3 - 2 * u), "vai4": lambda u: u ** 3 * (u * (6 * u - 15) + 10), "sai": lambda u: 1 - (1 - u) ** 2.4, "entra": lambda u: u ** 2.2, "mola": None}


class Ato:
    def __init__(self):
        self.passos, self.alvo = [], dict(PADRAO)

    def p(self, t, n, txt, jeito="vai4"):
        w = txt.split()
        for c, v in zip(w[::2], map(float, w[1::2])):
            self.passos.append((c, t * FPS, n, v - self.alvo[c], jeito))
            self.alvo[c] = v
        return self

    def canal(self, c, q):
        y = np.full(np.shape(q), float(PADRAO[c]))
        for cc, t, n, d, j in self.passos:
            if cc == c:
                u = (q - t) / n
                y = y + d * (mola(u) if j == "mola" else JEITO[j](np.clip(u, 0, 1)))
        return y


def de_lado():
    A = Ato()
    # lambida: recolhe, atravessa a boca ate a outra presa e volta balancando
    A.p(1.75, 20, "ang 14 comp .84").p(2.05, 26, "ang -52 c1 -8 c2 -52 comp 1.62").p(2.42, 26, "ang -34 c1 4 c2 -20 comp 1.40").p(2.80, 34, "ang 0 c1 0 c2 0 comp 1", "vai4")
    A.p(4.03, 8, "fora 0 comp .8", "entra").p(4.72, 24, "fora 1 comp 1.0", "vai4").p(4.80, 34, "ang 8", "vai").p(5.3, 30, "ang 0", "vai")
    A.p(5.95, 14, "comp 1.18 ang 8", "vai4").p(7.45, 30, "comp 1 ang 0", "vai4")
    return A, dict(ofego=(.045, 1.7), mole=1.0)


def bifurcada():
    A = Ato()
    A.p(.40, 9, "fora .3", "vai4").p(.57, 10, "fora 1 comp 1.12 onda 13", "vai4").p(.80, 9, "fora .35", "vai4").p(.97, 11, "fora 1 comp 1.0", "vai4").p(1.15, 30, "onda 6")
    A.p(1.80, 26, "ang -36 c1 -4 c2 -18 comp 1.12 onda 4").p(2.32, 28, "ang 34 c1 26 c2 16 comp 1.05").p(2.85, 32, "ang 0 c1 0 c2 0 comp 1 onda 6")
    A.p(4.02, 7, "fora 0", "entra").p(4.62, 12, "fora .42 onda 12", "vai4").p(4.86, 9, "fora .12", "vai4").p(5.05, 16, "fora 1", "vai4").p(5.4, 26, "onda 6")
    A.p(5.95, 14, "comp 1.14 onda 14").p(7.45, 30, "comp 1 onda 6")
    return A, dict(ofego=(0, 1), mole=.7)


def comprida():
    A = Ato()
    A.p(.10, 58, "c2 -24 c1 8").p(1.05, 42, "c2 0 c1 0")
    # lambida: desenrola, varre por baixo ate a outra presa, enrola la e volta
    A.p(1.72, 40, "ang -8 c1 -104 c2 -150 comp .84").p(2.16, 34, "c2 -190 c1 -128 ang -20 comp .95").p(2.68, 44, "ang 0 c1 0 c2 0 comp .84").p(3.25, 34, "comp 1")
    A.p(4.02, 9, "fora 0", "entra").p(4.68, 40, "fora 1", "vai4").p(4.80, 24, "c2 -26", "vai").p(5.2, 40, "c2 0", "vai4")
    A.p(5.92, 18, "comp 1.10 c1 -22 c2 -30").p(6.55, 24, "c1 -6 c2 -4").p(7.0, 24, "c1 -16 c2 -26").p(7.45, 30, "comp 1 c1 0 c2 0")
    return A, dict(ofego=(.018, .5), mole=.8)


ATOS = {"De lado": de_lado, "Bifurcada": bifurcada, "Comprida": comprida}


# ------------------------------------------------------------------- o rosto: os clipes do jogo numa linha do tempo so
def curvas(ac):
    from motion_lens_parts.sampler import iter_action_fcurves
    return {(f.data_path, f.array_index): f for f in iter_action_fcurves(ac) if any('"%s"' % b in f.data_path for b in CARA)}


def linha_do_tempo(clipes):
    todas = sorted({k for c in clipes.values() for k in c})
    base = {k: (1.0 if k[0].endswith("scale") or (k[0].endswith("quaternion") and k[1] == 0) else 0.0) for k in todas}

    def le(clip, q):
        if clip == "idle0":
            clip, q = "idle", 0
        fim = {"idle": 240}.get(clip)
        return np.array([clipes[clip][k].evaluate(2 + (q % fim if fim else q)) if k in clipes[clip] else base[k] for k in todas])
    out, antes = [], None
    for q in range(N + 1):
        i = max(j for j, x in enumerate(TEMPO) if x[0] <= q)
        t0, clip, _, pas = TEMPO[i]
        v = le(clip, q - t0)
        if i and q - t0 < pas:
            u = (q - t0) / pas
            u = u * u * (3 - 2 * u)
            v = le(TEMPO[i - 1][1], q - TEMPO[i - 1][0]) * (1 - u) + v * u
        out.append(v)
    return todas, np.array(out)


def grava(ac_dono, nome, canais, dados):
    ac = bpy.data.actions.new(nome)
    ac_dono.animation_data_create().action = ac
    for k, y in zip(canais, np.asarray(dados).T):
        f = ac.fcurve_ensure_for_datablock(ac_dono, k[0], index=k[1])
        f.keyframe_points.add(len(y))
        f.keyframe_points.foreach_set("co", np.c_[np.arange(1, len(y) + 1), y].ravel().astype(np.float32))
        f.keyframe_points.foreach_set("interpolation", [bpy.types.Keyframe.bl_rna.properties["interpolation"].enum_items["LINEAR"].value] * len(y))
        f.update()
    return ac


def mundo(p):
    return Vector((p[0] * K, CENTRO.y, CENTRO.z - p[1] * K))


def ossos(arm, L):
    """Oito ossos do mesmo comprimento sobre a linha do meio, em repouso, filhos da boca e sem herdar a escala."""
    lingua = LINGUA
    m = lingua.curva(L.meio, NB * 8 + 1)[::8]
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    pai = arm.data.edit_bones["Mouth"]
    for i in range(NB):
        b = arm.data.edit_bones.new("L%d" % (i + 1))
        b.head, b.tail, b.parent = mundo(m[i]), mundo(m[i + 1]), pai
        b.align_roll(Vector((0, -1, 0)))              # o eixo Z do osso olha para a camera: girar em Z dobra a lingua no plano do rosto
        b.use_connect, b.inherit_scale, pai = i > 0, "NONE", b
    bpy.ops.object.mode_set(mode="OBJECT")
    return m


def pendulo(ax, w, z, dt=1 / FPS):
    x = v = 0.0
    out = []
    for a in ax:
        for _ in range(4):
            v += (-w * w * x - 2 * z * w * v + a) * dt / 4
            x += v * dt / 4
        out.append(x)
    return np.array(out)


def monta(nome):
    """Dentro de casa.dentro(novo=True). Devolve a armadura pronta, com o rosto e a lingua animados."""
    lingua = LINGUA
    sc = bpy.context.scene
    sc.name, sc.render.fps, sc.frame_start, sc.frame_end = "Lingua", FPS, 1, N + 1
    ja = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets", "models", "besta.glb"))
    arm = next(o for o in sc.objects if o.type == "ARMATURE")
    for o in [o for o in sc.objects if o.type == "MESH"]:
        bpy.data.objects.remove(o)
    novos = {a.name.split(".")[0]: a for a in bpy.data.actions if a not in ja}
    for t in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(t)
    canais, dados = linha_do_tempo({c: curvas(novos[c]) for c in ("idle", "react", "laugh")})
    for b in arm.pose.bones:
        b.rotation_mode = "QUATERNION"
    L = next(x for x in lingua.LINGUAS if x.nome == nome)
    ossos(arm, L)
    grava(arm, "lingua_" + nome, canais, dados)
    # o que a boca faz: a lingua mole fica para tras e balanca
    boca = []
    for q in range(N + 1):
        sc.frame_set(q + 1)
        m = arm.pose.bones["Mouth"].matrix
        boca.append([m.translation.x / K, -m.translation.z / K, math.atan2(-m.col[1].x, m.col[1].z)])
    boca = np.array(boca)
    vel = np.gradient(boca, axis=0) * FPS
    ac = np.gradient(vel, axis=0) * FPS
    A, op = ATOS[nome]()
    q = np.arange(N + 1, dtype=float)
    lado = -pendulo(ac[:, 0], 11.0, .34) * 60 * op["mole"]            # graus
    alto = -pendulo(ac[:, 1], 15.0, .40) * .55 * op["mole"]           # estica quando a boca sobe, encolhe quando desce
    prumo = np.degrees(boca[:, 2]) * .5
    env = np.clip(np.minimum(q, N - q) / 24, 0, 1)
    env = env * env * (3 - 2 * env)
    r, s = np.zeros((N + 1, NB)), np.zeros((N + 1, NB))
    fora, amp, comp = A.canal("fora", q), A.canal("onda", q) * env, A.canal("comp", q)
    comp = comp * (1 + np.where(alto < 0, .17, .24) * np.tanh(alto / np.where(alto < 0, .17, .24)) * env + op["ofego"][0] * np.sin(2 * np.pi * op["ofego"][1] * q / FPS) * env)
    for i in range(NB):
        qa = q - i * 1.3
        r[:, i] = sum(PESO[c][i] * A.canal(c, qa) for c in PESO)
        at = np.interp(qa, q, lado) * env
        r[:, i] += 55 * np.tanh(at / 55) * (.10 + .03 * i) + PESO["ang"][i] * np.interp(qa, q, prumo) * env
        r[:, i] += amp * (.35 + .09 * i) * np.sin(2 * np.pi * (1.25 * q / FPS - i / 6.5))
        s[:, i] = comp * np.maximum(.015, np.clip(fora * NB - (NB - 1 - i), 0, 1))
    # a lingua escorrega pelo proprio caminho: cada osso toma o angulo do lugar em que esta, contado a partir da boca
    m = LINGUA.curva(L.meio, NB * 8 + 1)[::8]
    d = np.diff(m, axis=0)
    rep = np.unwrap(np.arctan2(d[:, 0], d[:, 1]))
    absol = np.degrees(rep) + np.cumsum(r, axis=1)
    for k in range(N + 1):
        absol[k] = np.interp(np.arange(NB) - (1 - np.clip(fora[k], 0, 1)) * NB, np.arange(NB), absol[k])
    g = np.radians(np.diff(np.c_[np.zeros(N + 1), absol - np.degrees(rep)], axis=1))
    larga = comp ** -.5 * np.clip(.30 + 1.1 * fora, .30, 1)
    can, dad = [], []
    for i in range(NB):
        p = 'pose.bones["L%d"].' % (i + 1)
        arm.pose.bones["L%d" % (i + 1)].rotation_mode = "XYZ"
        can += [(p + "rotation_euler", 2), (p + "scale", 1), (p + "scale", 0)]
        dad += [g[:, i], s[:, i], larga]
    a = arm.animation_data.action
    for k, y in zip(can, dad):
        f = a.fcurve_ensure_for_datablock(arm, k[0], index=k[1])
        f.keyframe_points.add(len(y))
        f.keyframe_points.foreach_set("co", np.c_[np.arange(1, len(y) + 1), y].ravel().astype(np.float32))
        f.keyframe_points.foreach_set("interpolation", [1] * len(y))
        f.update()
    return arm


def exporta(arm, nome):
    """Le do Blender, quadro a quadro: a matriz de cada peca do rosto e as juntas da lingua no plano da boca, em unidades do icone."""
    sc, out = bpy.context.scene, []
    rest = {b: arm.data.bones[b].matrix_local.inverted() for b in ("EyeR", "EyeL", "Mouth")}
    for q in range(N + 1):
        sc.frame_set(q + 1)
        P = arm.pose.bones
        d = {b: [list(x) for x in (P[b].matrix @ rest[b])] for b in rest}
        t, rot, _ = P["Mouth"].matrix.decompose()
        plano = Matrix.Translation(t) @ rot.to_matrix().to_4x4() @ rest["Mouth"]
        inv, J = plano.inverted(), []
        for i in range(NB + 1):
            v = inv @ (P["L%d" % (i + 1)].head if i < NB else P["L%d" % NB].tail)
            J.append([v.x / K, (CENTRO.z - v.z) / K])
        ang = []
        for i in range(NB):
            y = (inv.to_3x3() @ P["L%d" % (i + 1)].matrix.to_3x3()).col[1]
            ang.append(math.atan2(y.x, -y.z))
        d.update(plano=[list(x) for x in plano], J=J, ang=list(np.unwrap(ang)), larga=P["L4"].matrix.to_scale().x)
        out.append(d)
    json.dump(out, open(os.path.join(AQUI, "movimento_%s.json" % nome.replace(" ", "_")), "w"))
    print(nome, len(out), "quadros; ponta x %.2f..%.2f y %.2f..%.2f" % tuple(f(d["J"][-1][k] for d in out) for k in (0, 1) for f in (min, max)))


def tudo(nome):
    arm = monta(nome)
    exporta(arm, nome)
    return arm
