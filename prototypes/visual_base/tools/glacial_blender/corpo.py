"""Glacial dentro do Blender: o rosto de boneco de neve escolhido pelo criador em 01/01/2027 (dois olhos cheios, a cenoura riscada e
quatro carvoes cheios), no mesmo giz dos outros. Roda no Blender aberto, em cena propria (casa.py do Mago).

Desenho: x para a direita, y para baixo, centro em (0, 0). Na cena: x, z para cima, quem ve esta em -y."""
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

CIANO, VAZIO = "#7FF2FF", "#08090B"
FPS, LADO, UNID, DIST, K = 60, 960, 200.0, 9.0, .95
CARTAS = ("Carta1",)
CASA = {"OlhoE": (-.49, -.745), "OlhoD": (.485, -.735), "Nariz": (0, -.40), "Carvao1": (-.89, -.08), "Carvao2": (-.57, .22), "Carvao3": (.52, .18), "Carvao4": (.91, -.02)}
RAIO, PONTA = .145, .84
CARVOES = ("Carvao1", "Carvao2", "Carvao3", "Carvao4")


# ---------- desenho ----------
def olho(s):
    """Tira do olho do lado s (-1 esquerdo): {forma: (cima, baixo)}, com u de fora para dentro da tela da esquerda para a direita."""
    u = np.linspace(0, 1, 61)
    t = (u - .5) * 2
    barriga = np.interp(np.abs(t), [0, .30, .42, .95, 1], [1, 1, .93, .07, 0])        # o trapezio, com as quinas de baixo gastas
    dentro = (1 - s * t) / 2                                                          # 1 no canto perto da cenoura
    arco = 1 - t * t
    f = lambda w, c, b: (np.c_[t * w, c + 0 * t], np.c_[t * w, b + 0 * t])
    return {"base": f(.30, -.105, -.105 + .21 * barriga),
            "fecha": f(.31, .035 + .015 * arco, .070 + .025 * arco),
            "arregala": f(.27, .03 - .25 * barriga ** .8, .03 + .23 * barriga ** .8),
            "bravo": f(.31, -.13 + .17 * dentro, .03 + .17 * dentro - .13 * (1 - barriga) * (1 - .4 * dentro)),
            "triste": f(.30, -.11 + .13 * (1 - dentro), -.11 + .13 * (1 - dentro) + .19 * barriga),
            "feliz": f(.30, .07 - .20 * arco, .11 - .10 * arco)}


FORMAS = {o: [k for k in olho(1) if k != "base"] for o in ("OlhoE", "OlhoD")}


def cenoura(w=.45, y0=-.40, y1=PONTA):
    """De frente: base reta em cima e a ponta embaixo."""
    b = lambda p0, p1, p2, p3, n=14: [(1 - u) ** 3 * np.array(p0) + 3 * u * (1 - u) ** 2 * np.array(p1) + 3 * u * u * (1 - u) * np.array(p2) + u ** 3 * np.array(p3) for u in np.linspace(0, 1, n)[:-1]]
    h = y1 - y0
    return np.array(b((-w / 2, y0), (-w / 6, y0 - .02), (w / 6, y0 - .02), (w / 2, y0)) + b((w / 2, y0), (w * .30, y0 + h * .45), (.06, y1 - .12), (0, y1))
                    + b((0, y1), (-.06, y1 - .12), (-w * .30, y0 + h * .45), (-w / 2, y0)))


def carvao(r, seed, n=22):
    a = np.arange(n) * math.tau / n
    k = 1 + .10 * np.sin(a * 3 + seed) + .06 * np.sin(a * 5 + seed * 2.3)
    return np.c_[np.cos(a) * r * k, np.sin(a) * r * k]


def na_cena(p, y=0.0):
    p = np.atleast_2d(np.asarray(p, float))
    return np.c_[p[:, 0] * K, np.full(len(p), y), -p[:, 1] * K]


def contorno():
    """Pontos do rosto parado, para o Motion Lens medir tamanho e movimento: (x, z)."""
    p = [cenoura()] + [np.vstack(olho(s)["base"]) + CASA[o] for o, s in (("OlhoE", -1), ("OlhoD", 1))] + [carvao(RAIO, 10 + i) + CASA[c] for i, c in enumerate(CARVOES)]
    p = np.vstack(p)
    return np.c_[p[:, 0], -p[:, 1]] * K


# ---------- esqueleto ----------
def esqueleto(col):
    arm = bpy.data.objects.new("Glacial", bpy.data.armatures.new("Glacial"))
    col.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    E = arm.data.edit_bones

    def osso(nome, pai, x=0.0, y=0.0, ate=None):
        o = E.new(nome)
        o.head = Vector((x * K, 0, -y * K))
        o.tail = Vector((x * K, 0, -ate * K)) if ate is not None else o.head + Vector((0, 0, .16))
        o.align_roll(Vector((0, -1, 0)))
        if pai:
            o.parent = E[pai]
    for nome, pai in (("Root", None), ("Eixo", "Root"), ("Volta", "Eixo"), ("Corpo", "Volta")):
        osso(nome, pai)
    for o, (x, y) in CASA.items():
        osso(o, "Corpo", x, y)
    ys = np.linspace(CASA["Nariz"][1], PONTA, 4)
    for i in range(3):
        osso("Nariz%d" % (i + 1), "Nariz%d" % i if i else "Nariz", 0, ys[i], ys[i + 1])
    for c in CARTAS:
        osso(c, "Root")
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
    for o, ks in FORMAS.items():
        for k in ks:
            arm.pose.bones[o][k] = 0.0
            arm.pose.bones[o].id_properties_ui(k).update(min=-4.0, max=4.0)
    arm.data.display_type = "STICK"
    return arm


def monta():
    sc = bpy.context.scene
    col = sc.collection
    tinta_, vazio = J.material("GlCiano", CIANO), J.material("GlVazio", VAZIO)
    G, F, tinta = J.giz(), J.recheio(), dict(Tinta=tinta_, Vazio=vazio)
    arm = esqueleto(col)

    def malha(nome, pts, w, arestas=(), faces=(), r=None, mat=()):
        ob = J.malha("Gl" + nome, arm, pts, arestas, faces, pesos=w, raio=r, mat=mat)
        for c in list(ob.users_collection):
            c.objects.unlink(ob)
        col.objects.link(ob)
        return ob

    giz = lambda ob, raio, tremor, folga, seed, **k: J.modificador(ob, G, Raio=raio, Tremor=tremor, Folga=folga, Semente=seed, **k, **tinta)

    def enche(c):
        """Triangulos por dentro do contorno."""
        lo, hi = c.min(0), c.max(0)
        m = np.stack(np.meshgrid(np.arange(lo[0], hi[0], .06), np.arange(lo[1], hi[1], .06)), -1).reshape(-1, 2)
        m = m[J.dentro(c, m)]
        m = np.array([q for q in m if np.min(np.hypot(*(c - q).T)) > .022]).reshape(-1, 2)
        v, _, f, *_ = geometry.delaunay_2d_cdt([Vector(q) for q in np.vstack([c, m])], J.fio(len(c), 0, True), [], 1, 1e-5)
        v = np.array([tuple(q) for q in v])
        return v, [t for t in f if J.dentro(c, v[list(t)].mean(0)[None])[0]]

    # carvoes: pedras cheias, presas cada uma ao seu osso
    for i, o in enumerate(CARVOES):
        c = J.reparte(carvao(RAIO - .012, 10 + i), .024) + CASA[o]
        giz(malha(o + "1", na_cena(c, -.05), {o: 1.0}, J.fio(len(c), 0, True)), .016, .008, .045, 10.0 + 7 * i, Fundo=.05)
        v, f = enche(c)
        J.modificador(malha(o + "Fundo", na_cena(v, -.05), {o: 1.0}, faces=f, mat=[tinta_]), F)
    # olhos: tira que troca de forma, cheia
    for o, s, seed in (("OlhoE", -1, 50.0), ("OlhoD", 1, 60.0)):
        d = olho(s)
        n = len(d["base"][0])
        uv = np.vstack([np.c_[np.linspace(0, 1, 34), np.zeros(34)], np.c_[np.linspace(1, 0, 40)[1:-1], np.ones(38)]])
        m = np.array([(u, v) for u in np.linspace(0, 1, n) for v in np.linspace(0, 1, 5)])
        xs = np.linspace(0, 1, n)

        def pos(q, k):
            c, b = (np.c_[np.interp(q[:, 0], xs, e[:, 0]), np.interp(q[:, 0], xs, e[:, 1])] for e in d[k])
            return c + (b - c) * q[:, 1:] + CASA[o]
        linha = malha(o + "1", na_cena(pos(uv, "base")), {o: 1.0}, J.fio(len(uv), 0, True))
        giz(linha, .016, .007, .045, seed, Fundo=.05)
        fundo = malha(o + "Fundo", na_cena(pos(m, "base")), {o: 1.0}, faces=[(i * 5 + j, i * 5 + j + 1, i * 5 + j + 6, i * 5 + j + 5) for i in range(n - 1) for j in range(4)], mat=[tinta_])
        J.modificador(fundo, F)
        for ob, q in ((linha, uv), (fundo, m)):
            ob.shape_key_add(name="Basis")
            for k in FORMAS[o]:
                sk = ob.shape_key_add(name=k)
                sk.slider_min, sk.slider_max = -1.0, 2.0
                for a, z in zip(sk.data, na_cena(pos(q, k))):
                    a.co = z
                dr = sk.driver_add("value").driver
                v = dr.variables.new()
                v.name, v.targets[0].id, v.targets[0].data_path = "v", arm, 'pose.bones["%s"]["%s"]' % (o, k)
                dr.expression = "v"
    # cenoura: contorno e riscado que dobram com os tres ossos
    def pesos(p):
        y = np.clip((p[:, 1] - CASA["Nariz"][1]) / (PONTA - CASA["Nariz"][1]), 0, 1) * 3
        a, b = np.clip((y - .7) / .6, 0, 1), np.clip((y - 1.7) / .6, 0, 1)
        a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        return {"Nariz1": 1 - a, "Nariz2": a - b, "Nariz3": b}
    c = J.reparte(cenoura(), .024)
    for k in (0, 1):
        giz(malha("Nariz" + "ab"[k], na_cena(c), pesos(c), J.fio(len(c), 0, True)), (.0235, .012)[k], (.008, .013)[k], .045 if k == 0 else 0.0, 1.0 + 7 * k, Fundo=.05)
    v, f = enche(c)
    J.modificador(malha("NarizFundo", na_cena(v), pesos(v), faces=f, mat=[vazio]), F)
    vs, es = [], []
    for ang, vao in ((50, .135), (-48, .15)):
        d = np.array([math.cos(math.radians(ang)), math.sin(math.radians(ang))])
        nn = np.array([-d[1], d[0]])
        for q in np.arange(-1.3, 1.3, vao):
            s = np.linspace(-1.5, 1.5, 500)
            p = np.array([0, .1]) + nn * q + d * s[:, None]
            i = np.flatnonzero(J.dentro(c, p))
            if len(i) > 8:
                linha = p[np.linspace(i[0], i[-1], max(4, len(i) // 5)).astype(int)]
                es += J.fio(len(linha), len(vs))
                vs += list(linha)
    vs = np.array(vs)
    giz(malha("NarizRisco", na_cena(vs), pesos(vs), es), .0092, .005, 0.0, 41.0, Frente=-.008)
    # a carta, de costas, igual a do Anjo e da Besta
    x0, z0 = .31, .44
    plano = lambda p: np.c_[np.asarray(p, float)[:, 0], np.zeros(len(p)), np.asarray(p, float)[:, 1]]
    canto = np.array([(-x0, -z0), (x0, -z0), (x0, z0), (-x0, z0)])
    caixa = J.reparte(canto, .04)
    est = J.reparte(np.array([(math.sin(i * math.pi / 4) * (.17 if i % 2 == 0 else .05), math.cos(i * math.pi / 4) * (.21 if i % 2 == 0 else .055)) for i in range(8)]), .03)
    vs, es = [], []
    for i in range(-7, 8):
        for sg in (1, -1):
            u = np.linspace(-.6, .6, 60)
            p = np.c_[u, sg * u * 1.15 + i * .125]
            p = p[(np.abs(p[:, 0]) < x0 - .04) & (np.abs(p[:, 1]) < z0 - .04)]
            if len(p) > 3:
                p = p[np.unique(np.r_[np.arange(0, len(p), 5), len(p) - 1])]
                es += J.fio(len(p), len(vs))
                vs += list(p)
    for i, o in enumerate(CARTAS):
        w = {o: 1.0}
        pecas = [(malha(o + "Borda", plano(caixa), w, J.fio(len(caixa), 0, True)), dict(Raio=.018, Tremor=.012, Folga=.07, Fundo=.03, Semente=90.0 + i)),
                 (malha(o + "Estrela", plano(est), w, J.fio(len(est), 0, True)), dict(Raio=.015, Tremor=.006, Folga=.03, Fundo=.005, Frente=.004, Semente=95.0 + i)),
                 (malha(o + "Trama", plano(vs), w, es), dict(Raio=.0055, Tremor=.004, Folga=0.0, Frente=-.008, Semente=97.0 + i))]
        fundo = malha(o + "Fundo", plano(canto), w, faces=[(0, 1, 2, 3)], mat=[vazio])
        J.modificador(fundo, F)
        for ob, op in pecas + [(fundo, None)]:
            if op:
                J.modificador(ob, G, **op, **tinta)
            dr = ob.driver_add("hide_render").driver
            v = dr.variables.new()
            v.name, v.targets[0].id, v.targets[0].data_path = "s", arm, 'pose.bones["%s"].scale[0]' % o
            dr.expression = "s<.03"
        arm.pose.bones[o].scale = (0, 0, 0)
    cam = bpy.data.objects.new("GlCamera", bpy.data.cameras.new("GlCamera"))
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
