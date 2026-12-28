"""Corpo do Mosqueteiro ("Na mira") dentro do Blender: chapeu, olhos e mosquete, com o mesmo giz do Anjo e do Mago.
Roda no Blender aberto, pelo Blender MCP. Refaz a cena inteira.

Unidades do icone: x para a direita, z para cima; quem ve esta em -y. Osso de controle: X = direita, Y = cima, Z = para quem ve.
O mosquete nasce de pe no plano da tela, com o eixo no Y do osso: gira o aponta na tela (0 = cima, 90 = esquerda, 180 = baixo)
e mira o inclina para quem ve (0 = de lado, 90 = bem na sua cara). A coronha so aparece quando ele esta de lado."""
import importlib.util
import math
import os

import bpy
import numpy as np
from mathutils import Vector, geometry

AQUI = os.path.dirname(os.path.abspath(__file__))
_s = importlib.util.spec_from_file_location("corpo_do_anjo", os.path.join(AQUI, "../../../../prototypes/visual_base/tools/anjo_blender/corpo.py"))
J = importlib.util.module_from_spec(_s)
_s.loader.exec_module(J)

PRATA, VAZIO = "#C3C9D1", "#08090B"
FPS, LADO, UNID, DIST, MEIO = 60, 960, 200.0, 9.0, 0.0
K = .82                                                         # do desenho aprovado para o tamanho no jogo
CHAPEU, OLHO, CULATRA = (0.0, .34), (.369, -.03), (.36, -.34)
GIRA, MIRA, L = 152.0, 63.0, 1.28                               # repouso do mosquete e comprimento do cano
RB, RF, RC = .062, .268, .16                                    # meia largura na culatra, raio da boca e do furo

COPA = J.bezier("M -.43 .04 C -.44 -.16 -.42 -.34 -.36 -.47 C -.18 -.55 .22 -.55 .40 -.47 C .44 -.34 .45 -.16 .45 .04 C .20 .13 -.20 .13 -.43 .04")
ABA = J.bezier("M -.98 -.62 C -.86 -.52 -.74 -.10 -.36 .10 C .10 .24 .62 .16 1.22 .30 C 1.06 .48 .50 .50 .02 .45 C -.62 .38 -1.14 .10 -.98 -.62")
VISTA = J.bezier("M -.34 -.10 C -.16 -.17 .14 -.10 .32 .06 C .18 .21 -.16 .24 -.34 -.10")
CORONHA = J.bezier("M -.075 .10 C -.085 -.06 -.10 -.14 -.17 -.26 C -.24 -.42 -.30 -.56 -.36 -.78 C -.26 -.84 -.10 -.84 .02 -.80 C .04 -.56 .05 -.36 .06 -.20 C .07 -.08 .075 .0 .075 .10")
CAO = J.bezier("M .05 .02 C .16 .00 .24 -.06 .25 -.17 C .20 -.18 .17 -.17 .14 -.15 C .14 -.11 .11 -.09 .05 -.09")
GATILHO = J.bezier("M -.08 .04 C -.20 .02 -.22 -.12 -.13 -.16 C -.19 -.10 -.17 -.01 -.08 .04")


def chapeu(p):
    """Do desenho (y para baixo), espelhado como na opcao 3 e inclinado 3 graus."""
    p = np.atleast_2d(np.asarray(p, float)) * (-1, 1)
    a = math.radians(3)
    q = p - (0, .2)
    x, y = q[:, 0] * math.cos(a) - q[:, 1] * math.sin(a), q[:, 0] * math.sin(a) + q[:, 1] * math.cos(a) + .2
    return np.c_[x * K, np.zeros(len(p)), -(y - .50 - .16) * K]


def olho(p, s):
    p = np.atleast_2d(np.asarray(p, float))
    return np.c_[(p[:, 0] * -s) * K + OLHO[0] * s, np.zeros(len(p)), -p[:, 1] * K + OLHO[1]]


def plano(p, y=0.0):
    p = np.atleast_2d(np.asarray(p, float))
    return np.c_[p[:, 0], np.full(len(p), y), p[:, 1]]


def esqueleto():
    arm = bpy.data.objects.new("Mosq", bpy.data.armatures.new("Mosq"))
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    E = arm.data.edit_bones

    def osso(nome, pai, a, b=None, deforma=False, y=0.0, sem_escala=False):
        o = E.new(nome)
        o.head = Vector((a[0], y, a[1]))
        o.tail = Vector((b[0], y, b[1])) if b is not None else o.head + Vector((0, 0, .16))
        o.align_roll(Vector((0, -1, 0)))
        o.use_deform = deforma
        if pai:
            o.parent = E[pai]
        if sem_escala:
            o.inherit_scale = "NONE"

    osso("Root", None, (0, -1.0))
    osso("Corpo", "Root", (0, 0))
    osso("Chapeu", "Corpo", CHAPEU)
    osso("Copa", "Chapeu", (0, CHAPEU[1] + .06), (0, CHAPEU[1] + .45), True)
    osso("Aba", "Chapeu", CHAPEU, deforma=True)
    m = lambda x, y: tuple(chapeu([(x, y)])[0][[0, 2]])         # pontos da aba no desenho original
    for l, a, b, c in (("D", (-.42, .20), (-.80, -.10), (-.98, -.60)), ("E", (.45, .31), (.82, .32), (1.20, .31))):
        osso("Aba%s1" % l, "Aba", m(*a), m(*b), True)
        osso("Aba%s2" % l, "Aba%s1" % l, m(*b), m(*c), True)
    osso("Olhos", "Corpo", (0, OLHO[1]))
    for l, s in (("E", -1), ("D", 1)):
        osso("Olho" + l, "Olhos", (OLHO[0] * s, OLHO[1]), deforma=True)
    osso("Cano", "Corpo", CULATRA)
    z = CULATRA[1]
    for i in range(3):
        osso("Cano%d" % (i + 1), "Cano" if i == 0 else "Cano%d" % i, (CULATRA[0], z + L * i / 3), (CULATRA[0], z + L * (i + 1) / 3), True)
    osso("Boca", "Cano3", (CULATRA[0], z + L), deforma=True)
    osso("Clarao", "Cano3", (CULATRA[0], z + L), deforma=True)
    osso("Coronha", "Cano", CULATRA, deforma=True)
    osso("Carta", "Root", (0, 0), deforma=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
    for l in "ED":
        for k in ("fecha", "feliz", "arregala", "triste"):
            arm.pose.bones["Olho" + l][k] = 0.0
            arm.pose.bones["Olho" + l].id_properties_ui(k).update(min=-1.0, max=2.0)
    arm.pose.bones["Cano"]["boca"] = 1.0
    c = arm.pose.bones["Cano"]
    c.rotation_euler = (math.radians(MIRA), 0, math.radians(GIRA))

    def dirige(osso, prop, i, expr):
        dr = arm.pose.bones[osso].driver_add(prop, i).driver
        for n, cam in (("m", "rotation_euler[0]"), ("g", "rotation_euler[2]"), ("b", '["boca"]')):
            v = dr.variables.new()
            v.name = n
            v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["Cano"]' + (cam if cam[0] == "[" else "." + cam)
        dr.expression = expr
    lado = "min(1,max(0,(cos(m)-.50)/.30))"
    for i in (0, 1, 2):
        dirige("Boca", "scale", i, "b*(1-.56*min(1,max(0,(cos(m)-.46)/.5)))")
    dirige("Coronha", "scale", 0, lado + "*(1 if sin(g+0.15)>0 else -1)")
    dirige("Coronha", "scale", 1, lado)
    dirige("Coronha", "scale", 2, lado)
    arm.show_in_front = True
    arm.data.display_type = "STICK"
    return arm


def pesos(p, ossos, expoente=3.2):
    """Peso pela distancia aos ossos (nome, de, ate) no plano da tela."""
    d = []
    q = p[:, [0, 2]]
    for _, a, b in ossos:
        a, b = np.array(a), np.array(b)
        ab = b - a
        t = np.clip(((q - a) @ ab) / (ab @ ab), 0, 1)
        d.append(np.linalg.norm(q - a - t[:, None] * ab, axis=1))
    w = 1 / (np.array(d).T + .02) ** expoente
    w /= w.sum(1, keepdims=True)
    w[w < .02] = 0
    w /= w.sum(1, keepdims=True)
    return dict(zip([o[0] for o in ossos], w.T))


def formas_do_olho(p):
    """p no desenho do olho; cada forma devolve onde o ponto vai parar."""
    x, y = p[:, 0], p[:, 1] - .03
    return {"fecha": np.c_[x, .06 * y + .10 - .9 * x * x + .03], "feliz": np.c_[x, .06 * y - .12 + 1.1 * x * x + .03],
            "arregala": np.c_[x * .92, (y - .55 * x * .3) * 1.75 + .03], "triste": np.c_[x, y - .75 * x + .03]}


def monta():
    J.limpa()
    sc = bpy.context.scene
    tinta_, vazio = J.material("Prata", PRATA), J.material("Vazio", VAZIO)
    G, F = J.giz(), J.recheio()
    arm = esqueleto()
    tinta = dict(Tinta=tinta_, Vazio=vazio)

    def peca(nome, poly, lugar, w, seed, fundo, formas=None, raio=(.0215, .011), tremor=(.010, .017), folga=.04, frente=0.0, dens=.9, risca=True):
        """Contorno dobrado, fundo vazio e riscado de uma peca chapada; lugar leva do desenho para a cena."""
        obs = []

        def poe(sufixo, pts, arestas=(), faces=(), r=None, mat=()):
            q = lugar(pts)
            ob = J.malha(nome + sufixo, arm, q, arestas, faces, pesos=w(q) if callable(w) else {w: 1.0}, raio=r, mat=mat)
            obs.append((ob, pts))
            return ob
        c = J.reparte(poly)
        for k in range(2):
            J.modificador(poe(str(k + 1), c, J.fio(len(c), 0, True)), G, Raio=raio[k], Tremor=tremor[k], Folga=folga if k == 0 else 0.0, Fundo=fundo, Frente=frente, Semente=seed + k * 7.0, **tinta)
        lo, hi = poly.min(0), poly.max(0)
        gx, gy = np.meshgrid(np.arange(lo[0], hi[0], .06), np.arange(lo[1], hi[1], .06))
        meio = np.c_[gx.ravel(), gy.ravel()]
        meio = meio[J.dentro(poly, meio)]
        meio = np.array([m for m in meio if np.min(np.hypot(*(c - m).T)) > .025]).reshape(-1, 2)
        v, _, f, *_ = geometry.delaunay_2d_cdt([Vector(q) for q in np.vstack([c, meio])], J.fio(len(c), 0, True), [], 1, 1e-5)
        v = np.array([tuple(q) for q in v])
        f = [t for t in f if J.dentro(poly, v[list(t)].mean(0)[None])[0]]
        J.modificador(poe("Fundo", v, faces=f, mat=[vazio]), F)
        if risca:
            vs, es, rs = [], [], []
            for linha, r in J.riscos(poly, dens):
                es += J.fio(len(linha), len(vs))
                vs += list(linha)
                rs += [r / .0068] * len(linha)
            J.modificador(poe("Risco", np.array(vs), es, r=rs), G, Raio=.0062, Tremor=.004, Folga=0.0, Frente=frente - .008, Semente=seed + 40.0, **tinta)
        for ob, pts in obs if formas else ():
            ob.shape_key_add(name="Basis")
            for k, q in formas(pts).items():
                sk = ob.shape_key_add(name=k)
                sk.slider_min, sk.slider_max = -1.0, 2.0
                for d, z in zip(sk.data, lugar(q)):
                    d.co = z
                dr = sk.driver_add("value").driver
                vv = dr.variables.new()
                vv.name = "v"
                vv.targets[0].id, vv.targets[0].data_path = arm, 'pose.bones["%s"]["%s"]' % (w, k)
                dr.expression = "v"
        return obs

    # chapeu
    ponto = lambda x, y: chapeu([(x, y)])[0][[0, 2]]
    peca("Copa", COPA, chapeu, "Copa", 1.0, .10)
    abas = [("Aba", ponto(-.30, .24), ponto(.35, .31))]
    for l, a, b, c in (("D", (-.42, .20), (-.80, -.10), (-.98, -.60)), ("E", (.45, .31), (.82, .32), (1.20, .31))):
        abas += [("Aba%s1" % l, ponto(*a), ponto(*b)), ("Aba%s2" % l, ponto(*b), ponto(*c))]
    peca("Aba", ABA, lambda p: chapeu(p) + (0, -.04, 0), lambda q: pesos(q, abas), 10.0, .06)
    # olhos
    for l, s in (("E", -1), ("D", 1)):
        peca("Olho" + l, VISTA, lambda p, s=s: olho(p, s) + (0, .02, 0), "Olho" + l, 20.0 if s > 0 else 25.0, .05, formas_do_olho, tremor=(.007, .012))

    # cano: duas bordas e o riscado, presos aos tres ossos e a boca
    cx, cz = CULATRA
    ossos = ["Cano1", "Cano2", "Cano3", "Boca"]

    def w_cano(q):
        u = np.clip((q[:, 2] - cz) / L, 0, 1)
        w = {"Cano%d" % (i + 1): np.clip(1 - np.abs(np.clip(u * 3 - .5, 0, 2) - i), 0, 1) for i in range(3)}
        b = np.clip((u - .10) / .90, 0, 1)                       # a largura fecha aos poucos ate a boca
        w = {k: v * (1 - b) for k, v in w.items()}
        w["Boca"] = b
        return w
    # a boca so muda a largura, entao as bordas do cano sao um trapezio ate o raio dela
    trap = lambda u: RB + (RF * .94 - RB) * np.clip(u, 0, 1)
    us = np.linspace(0, 1, 34)
    contorno = np.vstack([np.c_[trap(us[::-1]), us[::-1] * L], np.c_[-trap(us), us * L]])
    lugar = lambda p: plano(np.atleast_2d(p) + (cx, cz))
    q = lugar(contorno)
    for k in range(2):
        ob = J.malha("Cano%d" % (k + 1), arm, q, J.fio(len(q)), pesos=w_cano(q))
        J.modificador(ob, G, Raio=(.0205, .0105)[k], Tremor=(.008, .014)[k], Folga=0.0, Fundo=.05, Semente=30.0 + 7 * k, **tinta)
    n = len(us)
    ob = J.malha("CanoFundo", arm, q, faces=[(i, i + 1, 2 * n - 2 - i, 2 * n - 1 - i) for i in range(n - 1)], pesos=w_cano(q), mat=[vazio])
    J.modificador(ob, F)
    vs, es, rs = [], [], []
    for linha, r in J.riscos(contorno, .85):
        es += J.fio(len(linha), len(vs))
        vs += list(linha)
        rs += [r / .0068] * len(linha)
    q = lugar(vs)
    J.modificador(J.malha("CanoRisco", arm, q, es, pesos=w_cano(q), raio=rs), G, Raio=.0062, Tremor=.004, Folga=0.0, Frente=-.006, Semente=75.0, **tinta)

    # boca: dois aros no plano cruzado ao cano
    aro = lambda r, a, sobe=0.0: np.c_[cx + np.cos(a) * r, -np.sin(a) * r, np.full(len(a), cz + L + sobe)]
    a = np.arange(56) * math.tau / 56
    for nome, r, raio, folga, seed in (("BocaFora", RF, .0215, .022, 50.0), ("BocaFora2", RF, .011, 0.0, 57.0), ("BocaFuro", RC, .0185, 0.0, 60.0), ("BocaFuro2", RC, .010, 0.0, 67.0)):
        ob = J.malha(nome, arm, aro(r, a, .004), J.fio(56, 0, True), pesos={"Boca": 1.0})
        J.modificador(ob, G, Raio=raio, Tremor=.009 if raio > .015 else .015, Folga=folga, Fundo=.03, Frente=.012, Semente=seed, **tinta)
    ob = J.malha("BocaFundo", arm, aro(RF, a, 0), faces=[tuple(range(56))], pesos={"Boca": 1.0}, mat=[vazio])
    g = bpy.data.node_groups.get("RecheioBoca") or J.recheio()
    g.name = "RecheioBoca"
    next(x for x in g.nodes if x.type == "SET_POSITION").inputs["Offset"].default_value = (0, -.012, 0)
    J.modificador(ob, g)
    disco = np.c_[np.cos(a), np.sin(a)]
    vs, es, rs = [], [], []
    for linha, r in J.riscos(disco * RF, .62):
        fora = np.hypot(*linha.T) > RC + .012
        c = np.flatnonzero(np.diff(np.r_[0, fora.astype(int), 0]))
        for i, j in zip(c[::2], c[1::2]):
            if j - i > 1:
                es += J.fio(j - i, len(vs))
                vs += list(linha[i:j])
                rs += [r / .0068] * (j - i)
    vs = np.array(vs)
    ob = J.malha("BocaRisco", arm, np.c_[cx + vs[:, 0], -vs[:, 1], np.full(len(vs), cz + L + .004)], es, pesos={"Boca": 1.0}, raio=rs)
    J.modificador(ob, G, Raio=.006, Tremor=.003, Folga=0.0, Frente=.020, Semente=70.0, **tinta)

    # coronha, cao e guarda do gatilho: um osso so, que encolhe quando ele aponta para quem ve
    w = "Coronha"
    peca("Coronha", CORONHA, lambda p: plano(np.atleast_2d(p) + (cx, cz), .01), w, 80.0, .05, tremor=(.007, .012))
    for nome, pol, s in (("Cao", CAO, 90.0), ("Gatilho", GATILHO, 95.0)):
        c = J.reparte(pol, .02)
        J.modificador(J.malha(nome, arm, plano(c + (cx, cz), .03), J.fio(len(c), 0, True), pesos={w: 1.0}), G, Raio=.0165, Tremor=.006, Folga=.02, Fundo=.02, Semente=s, **tinta)

    # clarao do tiro: seis riscos abrindo em cone na boca; escala 0 = apagado
    vs, es = [], []
    for i in range(6):
        t = i * math.tau / 6 + math.tau / 12
        d = np.array([math.cos(t) * .8, -math.sin(t) * .8, .60])
        es += J.fio(7, len(vs))
        vs += [np.array([cx, 0, cz + L]) + d * u for u in np.linspace(.46, .82, 7)]
    ob = J.malha("Clarao", arm, vs, es, pesos={"Clarao": 1.0})
    J.modificador(ob, G, Raio=.022, Tremor=.006, Folga=0.0, Semente=99.0, **tinta)

    # a mesma carta de costas do Anjo, so para situar o gesto
    x0, z0 = .31, .44
    tela3 = lambda p: plano(p)
    caixa = J.reparte(np.array([(-x0, -z0), (x0, -z0), (x0, z0), (-x0, z0)]), .04)
    est = J.reparte(np.array([(math.sin(i * math.pi / 4) * (.17 if i % 2 == 0 else .05), math.cos(i * math.pi / 4) * (.21 if i % 2 == 0 else .055)) for i in range(8)]), .03)
    peso = {"Carta": 1.0}
    J.modificador(J.malha("Carta1", arm, tela3(caixa), J.fio(len(caixa), 0, True), pesos=peso), G, Raio=.018, Tremor=.012, Folga=.05, Fundo=.06, Semente=90.0, **tinta)
    J.modificador(J.malha("Carta2", arm, tela3(est), J.fio(len(est), 0, True), pesos=peso), G, Raio=.015, Tremor=.006, Folga=.03, Fundo=.005, Frente=.004, Semente=95.0, **tinta)
    J.modificador(J.malha("CartaFundo", arm, tela3([(-x0, -z0), (x0, -z0), (x0, z0), (-x0, z0)]), faces=[(0, 1, 2, 3)], pesos=peso, mat=[vazio]), F)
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
    J.modificador(J.malha("Carta3", arm, tela3(vs), es, pesos=peso), G, Raio=.0055, Tremor=.004, Folga=0.0, Frente=-.008, Semente=97.0, **tinta)
    for nomes, osso in ((("Carta1", "Carta2", "Carta3", "CartaFundo"), "Carta"), (("Clarao",), "Clarao"), (("Coronha1", "Coronha2", "CoronhaFundo", "CoronhaRisco", "Cao", "Gatilho"), "Cano")):
        for nm in nomes:                                        # guardada, a peca some por inteiro
            dr = bpy.data.objects[nm].driver_add("hide_render").driver
            v = dr.variables.new()
            v.name = "s"
            v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["%s"].%s' % (osso, "rotation_euler[0]" if osso == "Cano" else "scale[1]")
            dr.expression = "cos(s)<.52" if osso == "Cano" else "s<.03"

    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    bpy.context.collection.objects.link(cam)
    cam.location, cam.rotation_euler = (0, -DIST, MEIO), (math.pi / 2, 0, 0)
    cam.data.sensor_width, cam.data.lens = 36, 36 * DIST / (LADO / UNID)
    cam.data.clip_start, cam.data.clip_end = .1, 100
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light, sc.display.shading.color_type = "FLAT", "MATERIAL"
    sc.display.render_aa = "16"
    sc.render.resolution_x = sc.render.resolution_y = LADO
    sc.render.resolution_percentage, sc.render.fps, sc.render.fps_base = 100, FPS, 1.0
    sc.render.film_transparent = True
    sc.view_settings.view_transform, sc.view_settings.look, sc.view_settings.gamma, sc.view_settings.exposure = "Standard", "None", 1, 0
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode, sc.render.image_settings.compression = "PNG", "RGBA", 15
    sc.render.use_stamp = False
    arm.pose.bones["Carta"].scale = arm.pose.bones["Clarao"].scale = (0, 0, 0)
    return arm
