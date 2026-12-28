"""Besta nova dentro do Blender: tres personagens inteiros (Caveira, Mandibulas, Pegada), cada um com ate 3 figuras, no mesmo giz do Anjo.
Roda no Blender aberto, pelo Blender MCP, em cena propria (casa.py).

Desenho no icone: x para a direita, y para baixo, centro em (0, 0). Na cena: x, z para cima, quem ve esta em -y.
Ha dois tipos de peca: solida (um contorno, so os ossos mexem) e tira (borda de cima e borda de baixo com o mesmo u, que troca de forma)."""
import importlib.util
import math
import os

import bpy
import numpy as np
from mathutils import Vector, geometry

AQUI = os.path.dirname(os.path.abspath(__file__))
_s = importlib.util.spec_from_file_location("corpo_do_anjo", os.path.join(AQUI, "..", "anjo_blender", "corpo.py"))
J = importlib.util.module_from_spec(_s)
_s.loader.exec_module(J)

RUBRO, VAZIO = "#FF6B6B", "#08090B"
FPS, LADO, UNID, DIST, K = 60, 960, 200.0, 9.0, .95
NOMES = ("Caveira", "Mandibulas", "Pegada")
QUAL = "Caveira"


# ---------- desenho ----------
def bez(d, n=16):
    """M, L, Q e C absolutos viram pontos."""
    tok, out, i, c = d.replace(",", " ").split(), [], 0, ""
    while i < len(tok):
        if tok[i][0] in "MLQC":
            c, tok[i] = tok[i][0], tok[i][1:]
            if not tok[i]:
                i += 1
        k = {"M": 1, "L": 1, "Q": 2, "C": 3}[c]
        p = [np.array([float(tok[i + 2 * j]), float(tok[i + 2 * j + 1])]) for j in range(k)]
        i += 2 * k
        if k == 1:
            out.append(p[0])
            continue
        q = [out[-1]] + p
        for u in np.linspace(0, 1, n)[1:]:
            r = q
            while len(r) > 1:
                r = [a + (b - a) * u for a, b in zip(r[:-1], r[1:])]
            out.append(r[0])
    return np.array(out)


par = lambda d: np.vstack([bez(d), (bez(d) * [-1, 1])[::-1][1:-1]])


def gira(p, g, em=(0, 0)):
    a = math.radians(g)
    q = np.asarray(p, float) - em
    return np.c_[q[:, 0] * math.cos(a) - q[:, 1] * math.sin(a), q[:, 0] * math.sin(a) + q[:, 1] * math.cos(a)] + em


U = np.linspace(0, 1, 61)
SEN = np.sin(np.pi * U)
RED = np.sqrt(np.clip(1 - (2 * U - 1) ** 2, 0, 1))
tri = lambda x, c, m: np.clip(1 - np.abs(x - c) / m, 0, 1)


def olho(l, a, ang, s, lugar):
    """Olho do lado s: {forma: (cima, baixo)}, ja no lugar."""
    t = (U - .5) * l
    f = {"base": ((t, -SEN * a * .42), (t, SEN * a * .58), ang),
         "bravo": ((t * 1.12, -SEN * a * .02 + a * .06), (t * 1.12, SEN * a * .62 + a * .06), ang * 1.05),
         "arregala": ((t * 1.0, -RED * l * .54), (t * 1.0, RED * l * .54), ang * .6),
         "fecha": ((t * 1.05, SEN * a * .16), (t * 1.05, SEN * a * .30), ang * .6),
         "feliz": ((t * 1.12, -SEN * a * .95 + a * .30), (t * 1.12, -SEN * a * .42 + a * .30), ang * .15)}
    return {k: tuple(gira(np.c_[x, y], g) * [s, 1] + [lugar[0] * s, lugar[1]] for x, y in (c, b)) for k, (c, b, g) in f.items()}


# --- Caveira: cranio com os chifres numa peca so, olhos vazados e queixo
CRANIO = par("M0 -.60 Q.20 -.64 .32 -.56 C.62 -.48 .86 -.66 .90 -1.12 C1.22 -.66 1.04 -.18 .57 -.16 C.63 -.02 .63 .08 .52 .16 C.40 .22 .36 .30 .37 .44 L.28 .80 L.15 .48 Q.08 .52 0 .52")
QUEIXO = par("M0 .92 Q.14 .91 .22 .84 L.31 .92 L.45 .58 C.55 .92 .32 1.22 0 1.22")


# --- Mandibulas: as duas arcadas sao as palpebras, os dentes sao os cilios
def arcada(n, desl):
    x = -np.cos(np.pi * np.linspace(0, 1, 121)) * 1.12
    a = np.sqrt(np.clip(1 - (x / 1.12) ** 2, 0, 1))
    fora, liso = -.10 - .84 * a ** .8, -.08 - .60 * a
    d = sum(tri(x, c, .80 / n) * (.33 - .10 * abs(c) - .05 * (n == 5)) for c in (np.arange(n) - (n - 1) / 2) * 1.62 / n)
    return x, a, fora, liso + d * (a > .02)


def mandibula(n, s):
    """s = 1 a de cima, -1 a de baixo."""
    x, a, f, d = arcada(n, 0)
    v = 1 - np.abs(x) / 1.12
    g = lambda dx, df, dd: (np.c_[x * dx, (f + df) * s], np.c_[x * dx, (d + dd) * s])
    q = {"base": g(1, 0, 0), "fecha": g(1.02, .46 * a ** 1.2, .50 * a ** 1.2), "abre": g(.94, -.17 * a, -.21 * a), "bravo": g(1.05, .30 * v - .10, .34 * v - .08)}
    # sorriso: os cantos sobem; a de cima e a de baixo andam para o mesmo lado da tela
    c, b = q["base"]
    sobe = np.c_[x * .06, -.62 * (x / 1.12) ** 2 + .20]
    q["ri"] = (c + sobe + np.c_[x * 0, .20 * a * s * (s > 0)], b + sobe + np.c_[x * 0, .20 * a * s * (s > 0)])
    q["triste"] = (c - sobe * .8, b - sobe * .8)
    if s < 0:                                        # mordida fechada: a borda de baixo passa para tras da de cima e a boca vira uma costura so
        m = np.clip((.80 - np.abs(x)) / .16, 0, 1)
        m = m * m * (3 - 2 * m)
        q["cerra"] = (c, b + np.c_[x * 0, m * ((-.08 - .68 * a + .50 * a ** 1.2) + d + .50 * a ** 1.2)])
    return q


def globo(r, dx=0):
    t = -np.cos(np.pi * U)
    c = lambda sx, a, b, m=0: (np.c_[t * r * sx, -np.sqrt(np.clip(1 - t * t, 0, 1)) * r * a + m], np.c_[t * r * sx, np.sqrt(np.clip(1 - t * t, 0, 1)) * r * b + m])
    return {"base": c(1, 1, 1), "bravo": c(1.08, .42, 1.0), "feliz": c(1.15, .85, -.45, .08), "fecha": c(1.12, .05, .16)}


def fenda(l, h):
    t = -np.cos(np.pi * U)
    e = lambda w, a, p: (np.c_[t * w, -np.clip(1 - np.abs(t) ** p, 0, 1) * a], np.c_[t * w, np.clip(1 - np.abs(t) ** p, 0, 1) * a])
    return {"base": e(l, h, 1.35), "abre": e(l * 1.9, h * .95, 2), "ponto": e(.075, .075, 2),
            "bravo": (np.c_[t * l * 1.05, -np.clip(1 - t * t, 0, 1) * .06], np.c_[t * l * 1.05, np.clip(1 - np.abs(t) ** 1.35, 0, 1) * h])}


# --- Pegada: a almofada tem a boca; quatro dedos que ja terminam em garra
ALMOFADA = par("M0 -.20 C.16 -.21 .28 -.05 .41 .08 C.68 .26 .84 .52 .68 .80 C.52 1.02 .26 .90 0 .90")
DEDO = bez("M.05 -.62 C.05 -.36 .20 -.18 .18 .06 C.16 .27 -.15 .27 -.18 .06 C-.20 -.14 -.10 -.36 .05 -.62", 14)[:-1]
DEDOS = [((-.90, -.04), -34, 1), ((-.35, -.50), -9, 1), ((.35, -.50), 9, -1), ((.90, -.04), 34, -1)]           # lugar, giro, lado da curva


def bocona():
    x = (U - .5) * 2
    arco = 1 - x * x
    q = lambda w, c, b: (np.c_[x * w, c], np.c_[x * w, b])
    f = lambda c, m: tri(np.abs(x), c, m)
    return {"base": q(.55, .33 + .17 * arco, .35 + .29 * arco + .24 * f(.60, .17)),
            "abre": q(.56, .17 - .04 * arco + .28 * f(.52, .19), .19 + .64 * arco ** .6 - .14 * f(.28, .16)),
            "fecha": q(.50, .42 + .06 * arco, .43 + .11 * arco + .12 * f(.60, .15)),
            "bico": q(.19, .46 - .19 * RED, .46 + .21 * RED),
            "torta": q(.52, .38 + .11 * arco - .15 * x, .40 + .23 * arco - .15 * x + .22 * f(.60, .17) * (x > 0)),
            "triste": q(.50, .60 - .22 * arco, .62 - .09 * arco + .20 * f(.60, .17))}


# ossos: (nome, pai, x, y do icone); Corpo e o centro do rosto. apelidos: canal do gesto -> (osso, lado, parte do giro)
def ficha():
    """(ossos, pecas, apelidos, molas, lente). Peca: (nome, tipo, desenho, osso ou funcao de pesos, y, semente)."""
    if QUAL == "Caveira":
        os_ = [("OlhoE", "Corpo", -.28, -.11), ("OlhoD", "Corpo", .28, -.11), ("Queixo", "Corpo", 0, .66)]
        for l, s in (("E", -1), ("D", 1)):
            os_ += [("Chifre" + l, "Corpo", .50 * s, -.36), ("Ponta" + l, "Chifre" + l, .97 * s, -.58)]

        def pesos(p):
            x, y = np.abs(p[:, 0]), p[:, 1]
            c = np.clip((x - .44) / .20, 0, 1) * np.clip((-.10 - y) / .10, 0, 1)
            t = np.clip((-.46 - y) / .34, 0, 1) * np.clip((x - .72) / .12, 0, 1)
            t = t * t * (3 - 2 * t) * c
            w = {"Corpo": 1 - c}
            for l, m in (("E", p[:, 0] < 0), ("D", p[:, 0] >= 0)):
                w["Chifre" + l], w["Ponta" + l] = (c - t) * m, t * m
            return w
        ol = lambda s: olho(.43, .36, -33, s, (.285, -.11))
        pecas = [("Queixo", "solida", QUEIXO, "Queixo", .10, 5.0), ("Cranio", "solida", CRANIO, pesos, 0, 1.0),
                 ("OlhoE", "furo", ol(-1), "OlhoE", -.07, 20.0), ("OlhoD", "furo", ol(1), "OlhoD", -.07, 25.0)]
        ap = {"olhos": [("OlhoE", -1, 1), ("OlhoD", 1, 1)], "chifres": [("ChifreE", -1, 1), ("ChifreD", 1, 1)], "pontas": [("PontaE", -1, 1), ("PontaD", 1, 1)],
              "olhoE": [("OlhoE", -1, 1)], "olhoD": [("OlhoD", 1, 1)], "chifreE": [("ChifreE", -1, 1)], "chifreD": [("ChifreD", 1, 1)], "queixo": [("Queixo", 1, 1)]}
        mola = {"ChifreE": (40, .55, .5), "ChifreD": (40, .55, .5), "PontaE": (30, .42, 1.0), "PontaD": (30, .42, 1.0)}
        lente = {"Hips": "Corpo", "Head": "Queixo", "RightHand": "PontaD", "RightForeArm": "ChifreD", "RightArm": "OlhoD", "LeftHand": "PontaE", "LeftForeArm": "ChifreE"}
    elif QUAL == "Mandibulas":
        os_ = [("Cima", "Corpo", 0, 0), ("Baixo", "Corpo", 0, 0), ("Olho", "Corpo", 0, 0), ("Pupila", "Olho", 0, 0)]
        pecas = [("Olho", "tira", globo(.36), "Olho", .16, 20.0), ("Pupila", "furo", fenda(.10, .27), "Pupila", .08, 25.0),
                 ("Baixo", "tira", mandibula(5, -1), "Baixo", 0, 3.0), ("Cima", "tira", mandibula(4, 1), "Cima", -.07, 1.0)]
        ap = {"cima": [("Cima", 1, 1)], "baixo": [("Baixo", 1, 1)], "bocas": [("Cima", 1, 1), ("Baixo", 1, 1)], "olho": [("Olho", 1, 1)], "pupila": [("Pupila", 1, 1)]}
        mola = {}
        lente = {"Hips": "Corpo", "Head": "Cima", "RightHand": "Pupila", "RightForeArm": "Olho", "RightArm": "Baixo", "LeftHand": "Baixo", "LeftForeArm": "Cima"}
    else:
        os_ = [("Boca", "Corpo", 0, .48)]
        pecas = [("Almofada", "solida", ALMOFADA, "Corpo", .10, 1.0), ("Boca", "furo", bocona(), "Boca", .03, 9.0)]
        ap = {"boca": [("Boca", 1, 1)], "dedos": [], "meio": [], "fora": []}
        mola = {}
        for i, ((x, y), g, lado) in enumerate(DEDOS):
            n, s = "Dedo%d" % (i + 1), 1 if x > 0 else -1
            pe = gira([(0, .22)], g)[0] + (x, y)
            os_.append((n, "Corpo", pe[0], pe[1]))
            pecas.append((n, "solida", gira(DEDO * [lado, 1], g) + (x, y), n, 0, 20.0 + 5 * i))
            ap[n.lower()] = [(n, s, 1)]
            ap["dedos"].append((n, s, 1 if i in (0, 3) else .45))
            ap["fora" if i in (0, 3) else "meio"].append((n, s, 1))
            mola[n] = (30, .45, 1.0)
        lente = {"Hips": "Corpo", "Head": "Boca", "RightHand": "Dedo4", "RightForeArm": "Dedo3", "RightArm": "Boca", "LeftHand": "Dedo1", "LeftForeArm": "Dedo2"}
    ap["corpo"] = [("Corpo", 1, 1)]
    return os_, pecas, ap, mola, lente


def formas():
    """{osso: [formas alem da base]}"""
    return {osso: [k for k in d if k != "base"] for _, tipo, d, osso, *_ in ficha()[1] if tipo != "solida"}


def na_cena(p, y=0.0, curvo=.10):
    p = np.atleast_2d(np.asarray(p, float))
    return np.c_[p[:, 0] * K, y + curvo * p[:, 0] ** 2, -p[:, 1] * K]


def esqueleto(col):
    arm = bpy.data.objects.new("Besta", bpy.data.armatures.new("Besta"))
    col.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    E = arm.data.edit_bones
    for nome, pai, x, y in [("Root", None, 0, .84), ("Corpo", "Root", 0, 0)] + ficha()[0]:
        o = E.new(nome)
        o.head, o.tail = Vector((x * K, 0, -y * K)), Vector((x * K, 0, -y * K + .16))
        o.align_roll(Vector((0, -1, 0)))
        if pai:
            o.parent = E[pai]
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
    for o, ks in formas().items():
        for k in ks:
            arm.pose.bones[o][k] = 0.0
            arm.pose.bones[o].id_properties_ui(k).update(min=-4.0, max=4.0)
    arm.data.display_type = "STICK"
    return arm


def monta(qual):
    global QUAL
    QUAL = qual
    sc = bpy.context.scene
    col = sc.collection
    tinta_, vazio = J.material("BtRubro", RUBRO), J.material("BtVazio", VAZIO)
    G, F, tinta = J.giz(), J.recheio(), dict(Tinta=tinta_, Vazio=vazio)
    arm = esqueleto(col)

    def malha(nome, pts, w, arestas=(), faces=(), r=None, mat=()):
        ob = J.malha("Bt" + nome, arm, pts, arestas, faces, pesos=w, raio=r, mat=mat)
        for c in list(ob.users_collection):
            c.objects.unlink(ob)
        col.objects.link(ob)
        return ob

    def giz(ob, raio, tremor, folga, seed, frente=None, fundo=.05):
        J.modificador(ob, G, Raio=raio, Tremor=tremor, Folga=folga, Semente=seed, **({"Fundo": fundo} if frente is None else {"Frente": frente}), **tinta)

    def risco(c):
        vs, es, rs = [], [], []
        for linha, r in J.riscos(c, .85):
            es += J.fio(len(linha), len(vs))
            vs += list(linha)
            rs += [r / .0068] * len(linha)
        return np.array(vs), es, rs

    for nome, tipo, d, osso, y, seed in ficha()[1]:
        w = osso if callable(osso) else lambda p, o=osso: {o: 1.0}
        if tipo == "solida":
            c = J.reparte(d, .024)
            for k in (0, 1):
                giz(malha(nome + str(k + 1), na_cena(c, y), w(c), J.fio(len(c), 0, True)), (.0215, .011)[k], (.009, .015)[k], .045 if k == 0 else 0.0, seed + 7 * k)
            lo, hi = c.min(0), c.max(0)
            m = np.stack(np.meshgrid(np.arange(lo[0], hi[0], .06), np.arange(lo[1], hi[1], .06)), -1).reshape(-1, 2)
            m = m[J.dentro(c, m)]
            m = np.array([q for q in m if np.min(np.hypot(*(c - q).T)) > .022])
            v, _, f, *_ = geometry.delaunay_2d_cdt([Vector(q) for q in np.vstack([c, m])], J.fio(len(c), 0, True), [], 1, 1e-5)
            v = np.array([tuple(q) for q in v])
            J.modificador(malha(nome + "Fundo", na_cena(v, y), w(v), faces=[t for t in f if J.dentro(c, v[list(t)].mean(0)[None])[0]], mat=[vazio]), F)
            v, es, rs = risco(c)
            giz(malha(nome + "Risco", na_cena(v, y), w(v), es, r=rs), .0064, .004, 0.0, seed + 40, frente=-.008)
            continue
        # tira: cada ponto guarda (u, v) da forma parada e segue as bordas das outras
        cb, bb = d["base"]
        n = len(cb)
        fina = lambda q: np.interp(np.linspace(0, 1, 161), np.linspace(0, 1, n), q)
        ref = {k: tuple(np.c_[fina(e[:, 0]), fina(e[:, 1])] for e in par_) for k, par_ in d.items()}
        comp = max(np.hypot(*np.diff(cb, axis=0).T).sum(), .3)
        # passo pela linha de verdade, com os cantos dos dentes no lugar
        us = {}
        for e, b in (("c", cb), ("b", bb)):
            s = np.r_[0, np.cumsum(np.hypot(*np.diff(b, axis=0).T))]
            dir_ = np.diff(b, axis=0)
            quina = [i for i in range(1, n - 1) if abs(math.atan2(dir_[i - 1][0] * dir_[i][1] - dir_[i - 1][1] * dir_[i][0], dir_[i - 1] @ dir_[i])) > .6]
            p = np.interp(np.linspace(0, s[-1], max(12, int(s[-1] / .02))), s, np.linspace(0, 1, n))
            us[e] = np.unique(np.round(np.r_[p, [i / (n - 1) for i in quina]], 5))
        uv = np.vstack([np.c_[us["c"], us["c"] * 0], np.c_[us["b"], us["b"] * 0 + 1][::-1][1:-1]])
        xs = np.linspace(0, 1, n)

        def pos(uv, k):
            c, b = d[k]
            pc, pb = (np.c_[np.interp(uv[:, 0], xs, e[:, 0]), np.interp(uv[:, 0], xs, e[:, 1])] for e in (c, b))
            return pc + (pb - pc) * uv[:, 1:]
        obs = []
        furo = tipo == "furo"
        fino = 1.0 if comp > .6 else .82
        for k in (0, 1):
            ob = malha(nome + str(k + 1), na_cena(pos(uv, "base"), y), {osso: 1.0}, J.fio(len(uv), 0, True))
            giz(ob, (.0215, .011)[k] * fino, (.007, .012)[k], .045 if k == 0 and not furo else 0.0, seed + 7 * k)
            obs.append((ob, uv))
        m = np.array([(u, v) for u in np.linspace(0, 1, n) for v in np.linspace(0, 1, 5)])
        fs = [(i * 5 + j, i * 5 + j + 1, i * 5 + j + 6, i * 5 + j + 5) for i in range(n - 1) for j in range(4)]
        ob = malha(nome + "Fundo", na_cena(pos(m, "base"), y), {osso: 1.0}, faces=fs, mat=[vazio])
        J.modificador(ob, F)
        obs.append((ob, m))
        if not furo:                                 # riscado desenhado na forma parada
            c = pos(uv, "base")
            v, es, rs = risco(c)
            if "Olho" == nome or np.ptp(cb[:, 0]) > 0:
                u = np.interp(v[:, 0], cb[:, 0], xs)
                a, b = np.interp(u, xs, cb[:, 1]), np.interp(u, xs, bb[:, 1])
                q = np.c_[u, np.clip((v[:, 1] - a) / np.where(np.abs(b - a) < 1e-4, 1e-4, b - a), 0, 1)]
            ob = malha(nome + "Risco", na_cena(pos(q, "base"), y), {osso: 1.0}, es, r=rs)
            giz(ob, .0064, .004, 0.0, seed + 40, frente=-.008)
            obs.append((ob, q))
        for ob, q in obs:
            if nome in ("Olho", "Pupila"):           # somem atras dos dentes fechados e no riso: nada de resto entre eles
                dr = ob.driver_add("hide_render").driver
                for n_, c_ in (("s", '"Olho"].scale[1]'), ("a", '"Cima"]["fecha"]'), ("b", '"Baixo"]["fecha"]'), ("c", '"Cima"]["abre"]'), ("d", '"Baixo"]["abre"]'), ("z", '"Baixo"].location[1]'), ("r", '"Olho"]["feliz"]')):
                    v = dr.variables.new()
                    v.name, v.targets[0].id, v.targets[0].data_path = n_, arm, "pose.bones[" + c_
                dr.expression = "a+b-.42*(c+d)+4*min(z,0)>1.62 or r>.45 or s<.08"
            ob.shape_key_add(name="Basis")
            for k in d:
                if k == "base" or (k == "cerra" and ob.name.endswith("Risco")):          # o riscado nao estica com a costura
                    continue
                sk = ob.shape_key_add(name=k)
                sk.slider_min, sk.slider_max = -1.0, 2.0
                for a, z in zip(sk.data, na_cena(pos(q, k), y)):
                    a.co = z
                dr = sk.driver_add("value").driver
                v = dr.variables.new()
                v.name, v.targets[0].id, v.targets[0].data_path = "v", arm, 'pose.bones["%s"]["%s"]' % (osso, k)
                dr.expression = "v"
                if k == "cerra":
                    for n_, c_ in (("a", '"Cima"]["fecha"]'), ("b", '"Baixo"]["fecha"]'), ("c", '"Cima"]["abre"]'), ("d", '"Baixo"]["abre"]'), ("z", '"Baixo"].location[1]'), ("g", '"Baixo"]["bravo"]')):
                        v = dr.variables.new()
                        v.name, v.targets[0].id, v.targets[0].data_path = n_, arm, "pose.bones[" + c_
                    dr.expression = "min(1,max(0,(a+b-.42*(c+d)+5*min(z,0)-1.65)/.2-1.2*max(g,0)))"
    cam = bpy.data.objects.new("BtCamera", bpy.data.cameras.new("BtCamera"))
    col.objects.link(cam)
    cam.location, cam.rotation_euler = (0, -DIST, 0), (math.pi / 2, 0, 0)
    cam.data.sensor_width, cam.data.lens, cam.data.clip_start, cam.data.clip_end = 36, 36 * DIST / (LADO / UNID), .1, 100
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light, sc.display.shading.color_type, sc.display.render_aa = "FLAT", "MATERIAL", "16"
    sc.render.resolution_x = sc.render.resolution_y = LADO
    sc.render.resolution_percentage, sc.render.fps, sc.render.fps_base, sc.render.film_transparent, sc.render.use_stamp = 100, FPS, 1.0, True, False
    sc.view_settings.view_transform, sc.view_settings.look, sc.view_settings.gamma, sc.view_settings.exposure = "Standard", "None", 1, 0
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode, sc.render.image_settings.compression = "PNG", "RGBA", 15
    return arm
