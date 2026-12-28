"""Corpo do Mago dentro do Blender: esqueleto, pecas do icone aprovado (forma.npz) e o mesmo giz do Anjo em Geometry Nodes.
Roda no Blender aberto, pelo Blender MCP. Refaz a cena inteira.

Unidades do icone: x para a direita, z para cima, centro em (0, 0, 0); quem ve esta em -y. Todo osso de controle nasce
alinhado a tela: X local = direita, Y local = cima, Z local = para quem ve."""
import importlib.util
import math
import os

import bpy
import numpy as np
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
_s = importlib.util.spec_from_file_location("corpo_do_anjo", os.path.join(AQUI, "../anjo_blender/corpo.py"))
J = importlib.util.module_from_spec(_s)
_s.loader.exec_module(J)                          # giz, recheio e materiais sao os mesmos dos dois
F = dict(np.load(os.path.join(AQUI, "forma.npz")))

AZUL, CREME, VAZIO = "#6BB6FF", "#EFE7D6", "#08090B"
FPS, LADO, UNID, DIST, ALTO = 60, 960, 188.0, 9.0, 130 / 188     # px do quadro, px por unidade, camera e quanto o centro desce
CASA, PIVO, MEIO_COPA, MEIO_ABA = (1.0, .24), (0, -.66), (.12, .22), (0, -.62)
NB = len(F["espinha"]) - 1                                       # 16 ossos da copa
CAUDA = ["Copa%02d" % (i + 1) for i in range(NB)]
PONTAS = {"N": (0, 1), "E": (-1, 0), "S": (0, -1), "D": (1, 0)}  # N em cima, S embaixo, E esquerda, D direita
RAIO = .24
Y_ABA, Y_ESTRELA, FUNDURA = -.03, -.06, .25                      # a copa vem para quem ve da base ate a ponta


def esqueleto():
    arm = bpy.data.objects.new("Mago", bpy.data.armatures.new("Mago"))
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    E = arm.data.edit_bones

    def osso(nome, pai, a, b=None, deforma=False, y=0.0, solto=False):
        o = E.new(nome)
        o.head = Vector((a[0], y, a[1]))
        o.tail = Vector((b[0], y, b[1])) if b is not None else o.head + Vector((0, 0, .16))
        o.align_roll(Vector((0, -1, 0)))
        o.use_deform = deforma
        if pai:
            o.parent = E[pai]
        if solto:
            o.inherit_scale = "NONE"
        return o

    osso("Root", None, (0, -.95))
    osso("Corpo", "Root", PIVO)
    osso("Copa", "Corpo", MEIO_COPA)
    esp = F["espinha"]
    for i, n in enumerate(CAUDA):
        osso(n, "Copa" if i == 0 else CAUDA[i - 1], esp[i], esp[i + 1], True, 0.0, i > 0)
    osso("Cauda", "Copa", (0, .9))                                # so guarda as contas da cauda
    osso("Aba", "Corpo", MEIO_ABA, deforma=True)
    for l, s in (("E", -1), ("D", 1)):
        z = lambda x: float(np.interp(x, F["aba_meio"][:, 0], F["aba_meio"][:, 1]))
        osso("Aba%s1" % l, "Aba", (s * .72, z(.72)), (s * .95, z(.95)), True)
        osso("Aba%s2" % l, "Aba%s1" % l, (s * .95, z(.95)), (s * 1.16, z(1.16)), True)
    osso("Estrela", "Root", CASA, deforma=True, y=Y_ESTRELA)
    for n, d in PONTAS.items():
        osso("Ponta" + n, "Estrela", CASA, (CASA[0] + d[0] * RAIO, CASA[1] + d[1] * RAIO), True, Y_ESTRELA)
    for i in range(6):
        osso("Copia%d" % (i + 1), "Root", (0, 0), deforma=True)
    osso("Mini", "Root", (0, 0))
    osso("Carta", "Root", (0, 0), deforma=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
    for o, ps in {"Aba": ("abre", "sorri", "olho", "desdem"), "Cauda": ("inclina", "raiz", "meio", "ponta", "estica", "estira", "bojo", "onda", "dura", "bola", "bolo",
                                                                        "pega", "px", "pz", "toca", "tx", "tz", "alvo", "ax", "az"),
                  "Estrela": ("sq", "pop", "bracos", "cabeca", "perna", "cauda", "abaE", "abaD", "hx", "hz"), "Carta": ("cauda", "boca"), "Corpo": ("treme",)}.items():
        for k in ps:
            arm.pose.bones[o][k] = 1.0 if k == "onda" else 0.0
    arm.show_in_front = True
    arm.data.display_type = "STICK"
    return arm


def malha(nome, arm, p, y, arestas=(), faces=(), pesos=None, raio=None, mat=(), rest=None):
    v = np.c_[p[:, 0], np.broadcast_to(y, len(p)), p[:, 1]]
    ob = J.malha(nome, arm, v, arestas, faces, pesos, raio, mat)
    if rest is not None:
        ob.data.attributes["rest"].data.foreach_set("vector", np.c_[rest[:, 0], rest[:, 0] * 0, rest[:, 1]].astype(np.float32).ravel())
    return ob


def formas(ob, nome, chaves, conta):
    """Chaves de forma ligadas as propriedades do osso Aba por drivers."""
    arm = ob.parent
    ob.shape_key_add(name="Basis")
    p = F[nome]
    base = np.array([v.co for v in ob.data.vertices])
    for k in chaves:
        sk = ob.shape_key_add(name=k)
        sk.slider_min, sk.slider_max = -3.0, 3.0
        d = F[nome + "_" + k]
        sk.data.foreach_set("co", (base + np.c_[d[:, 0], d[:, 0] * 0, d[:, 1]]).astype(np.float32).ravel())
        dr = ob.data.shape_keys.key_blocks[k].driver_add("value").driver
        dr.expression, prop = conta[k]
        v = dr.variables.new()
        v.name = "v"
        v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["Aba"]["%s"]' % prop
        assert len(p) == len(d)


def contas():
    a = [float(x) for x in F["abre"]]                              # [-.25, .35, .70, 1.10], com 0 no repouso
    r = {"abre0": ("min(1.6,max(0,v/%g))" % a[0], "abre"), "abre1": ("max(0,min(v/%g,(%g-v)/%g))" % (a[1], a[2], a[2] - a[1]), "abre"),
         "abre2": ("max(0,min((v-%g)/%g,(%g-v)/%g))" % (a[1], a[2] - a[1], a[3], a[3] - a[2]), "abre"), "abre3": ("max(0,min(1.3,(v-%g)/%g))" % (a[2], a[3] - a[2]), "abre"),
         "sorri": ("max(0,v)", "sorri"), "triste": ("max(0,-v)", "sorri"), "labio": ("v", "abre"), "desdem": ("v", "desdem"), "olho": ("v", "olho")}
    return r


def suave(u):
    u = np.clip(u, 0, 1)
    return u * u * (3 - 2 * u)


def pesos_copa(t):
    x = np.asarray(t)[:, None] * NB - .5 - np.arange(NB)
    a = np.abs(x)
    w = np.where(a < .5, .75 - a * a, np.where(a < 1.5, .5 * (1.5 - a) ** 2, 0))
    return dict(zip(CAUDA, (w / w.sum(1, keepdims=True)).T))


def pesos_aba(p):
    x = p[:, 0]
    out, resto = {}, np.ones(len(x))
    for l, s in (("E", -1), ("D", 1)):
        a, b = suave((s * x - .58) / .30), suave((s * x - .84) / .24)
        out["Aba%s1" % l], out["Aba%s2" % l] = a - b * a, b * a
        resto = resto - a
    return {"Aba": resto, **out}


def pesos_estrela(p):
    d = p - np.array(CASA)
    w = {"Ponta" + n: suave(d @ np.array(v) / RAIO) for n, v in PONTAS.items()}
    return {"Estrela": np.clip(1 - sum(w.values()), 0, 1), **w}


def linhas(faixas):
    es, r = [], []
    for a, b in faixas:
        es += [(i, i + 1) for i in range(a, b - 1)]
    return es


def some(ob, conta, osso="Carta", prop="scale[0]"):
    dr = ob.driver_add("hide_render").driver
    v = dr.variables.new()
    v.name = "s"
    v.targets[0].id, v.targets[0].data_path = ob.parent, 'pose.bones["%s"].%s' % (osso, prop)
    if "g" in conta:
        w = dr.variables.new()
        w.name = "g"
        w.targets[0].id, w.targets[0].data_path = ob.parent, 'pose.bones["%s"].rotation_euler[1]' % osso
    dr.expression = conta


def encolhe():
    """Copia pequena do chapeu inteiro, no lugar do osso Mini: faz ao mesmo tempo tudo o que o grande faz."""
    g = bpy.data.node_groups.new("Encolhe", "GeometryNodeTree")
    for d in ("INPUT", "OUTPUT"):
        g.interface.new_socket("Geometry", in_out=d, socket_type="NodeSocketGeometry")
    N, L = g.nodes, g.links
    a, z = N.new("NodeGroupInput"), N.new("NodeGroupOutput")
    c, t, o = N.new("GeometryNodeTransform"), N.new("GeometryNodeTransform"), N.new("GeometryNodeObjectInfo")
    o.transform_space = "RELATIVE"
    o.inputs["Object"].default_value = bpy.data.objects["MiniAlvo"]
    c.inputs["Translation"].default_value = (0, 0, .15)
    L.new(a.outputs[0], c.inputs["Geometry"])
    L.new(c.outputs[0], t.inputs["Geometry"])
    L.new(o.outputs["Location"], t.inputs["Translation"])
    L.new(o.outputs["Rotation"], t.inputs["Rotation"])
    L.new(o.outputs["Scale"], t.inputs["Scale"])
    L.new(t.outputs[0], z.inputs[0])
    return g


def monta():
    J.limpa()
    sc = bpy.context.scene
    azul, creme, vazio = J.material("Azul", AZUL), J.material("Creme", CREME), J.material("Vazio", VAZIO)
    G, R = J.giz(), J.recheio()
    arm = esqueleto()
    tinta, claro = dict(Tinta=azul, Vazio=vazio), dict(Tinta=creme, Vazio=vazio)
    K = contas()
    alvo = bpy.data.objects.new("MiniAlvo", None)
    bpy.context.collection.objects.link(alvo)
    alvo.parent, alvo.parent_type, alvo.parent_bone = arm, "BONE", "Mini"
    alvo.location, alvo.rotation_euler = (0, -.16, 0), (-math.pi / 2, 0, 0)      # desfaz o eixo do osso: fica alinhado ao mundo
    alvo.empty_display_size = .1
    P = encolhe()

    def peca(nome, pesos, prof, chaves, sem):
        """Contorno de duas passadas, riscado e fundo; e tudo de novo, pequeno."""
        lin, ris, fun = F[nome + "_linha"], F[nome + "_risco"], F[nome + "_fundo"]
        rr = np.zeros(len(ris))
        for (a, b), r in zip(F[nome + "_risco_i"], F[nome + "_risco_r"]):
            rr[a:b] = r / .0068
        for mini in (False, True):
            m = "Mini" if mini else ""
            esc = .52 if mini else 1.0
            for k, (raio, tremor, folga) in enumerate([(.0245, .012, .045), (.0125, .0205, 0.0)][:1 if mini else 2]):
                ob = malha("%s%s%d" % (m, nome.title(), k + 1), arm, lin, prof(nome + "_linha"), J.fio(len(lin), 0, True), pesos=pesos(nome + "_linha"))
                formas(ob, nome + "_linha", chaves, K)
                if mini:
                    ob.modifiers.new("Encolhe", "NODES").node_group = P
                    some(ob, "s<.03", "Mini")
                J.modificador(ob, G, Raio=raio * esc, Tremor=tremor * esc, Folga=folga * esc, Fundo=.035, Semente=sem + k * 7, **tinta)
            ob = malha("%s%sRisco" % (m, nome.title()), arm, ris, prof(nome + "_risco"), linhas(F[nome + "_risco_i"]), pesos=pesos(nome + "_risco"), raio=rr)
            formas(ob, nome + "_risco", chaves, K)
            if mini:
                ob.modifiers.new("Encolhe", "NODES").node_group = P
                some(ob, "s<.03", "Mini")
            J.modificador(ob, G, Raio=.0068 * (.62 if mini else 1), Tremor=.004 * esc, Folga=0.0, Frente=-.008, Semente=80.0, **tinta)
            ob = malha("%s%sFundo" % (m, nome.title()), arm, fun, prof(nome + "_fundo"), faces=F[nome + "_fundo_f"], pesos=pesos(nome + "_fundo"), mat=[vazio])
            formas(ob, nome + "_fundo", chaves, K)
            if mini:
                ob.modifiers.new("Encolhe", "NODES").node_group = P
                some(ob, "s<.03", "Mini")
            J.modificador(ob, R)

    peca("copa", lambda n: pesos_copa(F[n + "_t"]), lambda n: -FUNDURA * F[n + "_t"], ("labio", "desdem", "olho"), 1.0)
    peca("aba", lambda n: pesos_aba(F[n]), lambda n: Y_ABA, ("abre0", "abre1", "abre2", "abre3", "sorri", "triste"), 20.0)

    def estrela(nome, pesos, sem, no_centro=False):
        lin, ris, fun = F["estrela_linha"], F["estrela_risco"], F["estrela_fundo"]
        c = np.array(CASA) * no_centro
        y = 0 if no_centro else Y_ESTRELA
        for k, (raio, tremor, folga) in enumerate([(.0205, .007, .042), (.0105, .012, 0.0)]):
            ob = malha("%s%d" % (nome, k + 1), arm, lin - c, y, J.fio(len(lin), 0, True), pesos=pesos(lin), rest=lin)
            J.modificador(ob, G, Raio=raio, Tremor=tremor, Folga=folga, Fundo=.03, Semente=sem + k * 5, **tinta)
            if no_centro:
                some(ob, "s<.03", nome)
        n = len(lin)
        ob = malha(nome + "Fundo", arm, fun - c, y, faces=[(0, i + 1, (i + 1) % n + 1) for i in range(n)], pesos=pesos(fun), mat=[vazio])
        J.modificador(ob, R)
        if no_centro:
            some(ob, "s<.03", nome)
        elif len(ris):
            ob = malha(nome + "Risco", arm, ris, y, linhas(F["estrela_risco_i"]), pesos=pesos(ris), raio=np.ones(len(ris)))
            J.modificador(ob, G, Raio=.0068, Tremor=.003, Folga=0.0, Frente=-.008, Semente=80.0, **tinta)

    estrela("Estrela", pesos_estrela, 40.0)
    for i in range(6):
        n = "Copia%d" % (i + 1)
        estrela(n, lambda p, n=n: {n: 1.0}, 50.0 + i * 3, True)

    # carta: verso do Mago; virada, uma face com losangos, para nao dizer que carta e
    cx, cz = .31, .44
    caixa = J.reparte(np.array([(-cx, -cz), (cx, -cz), (cx, cz), (-cx, cz)]), .04)
    est = np.array([(math.sin(i * math.pi / 4) * (.17 if i % 2 == 0 else .05), math.cos(i * math.pi / 4) * (.21 if i % 2 == 0 else .055)) for i in range(8)])
    peso, frente, verso = {"Carta": 1.0}, "s<.03 or cos(g)<0", "s<.03 or cos(g)>=0"
    ob = malha("Carta1", arm, caixa, 0, J.fio(len(caixa), 0, True), pesos=peso)
    J.modificador(ob, G, Raio=.018, Tremor=.012, Folga=.05, Fundo=.06, Semente=90.0, **tinta)
    some(ob, frente)
    e = J.reparte(est, .03)
    ob = malha("Carta2", arm, e, 0, J.fio(len(e), 0, True), pesos=peso)
    J.modificador(ob, G, Raio=.015, Tremor=.006, Folga=.03, Fundo=.005, Frente=.004, Semente=95.0, **tinta)
    some(ob, frente)
    vs, es = [], []
    for i in range(-7, 8):
        for sg in (1, -1):
            u = np.linspace(-.6, .6, 60)
            p = np.c_[u, sg * u * 1.15 + i * .125]
            p = p[(np.abs(p[:, 0]) < cx - .04) & (np.abs(p[:, 1]) < cz - .04)]
            if len(p) > 3:
                p = p[np.unique(np.r_[np.arange(0, len(p), 5), len(p) - 1])]
                es += J.fio(len(p), len(vs))
                vs += list(p)
    ob = malha("Carta3", arm, np.array(vs), 0, es, pesos=peso)
    J.modificador(ob, G, Raio=.0055, Tremor=.004, Folga=0.0, Frente=-.008, Semente=97.0, **tinta)
    some(ob, frente)
    ob = malha("CartaFundo", arm, np.array([(-cx, -cz), (cx, -cz), (cx, cz), (-cx, cz)]), 0, faces=[(0, 1, 2, 3)], pesos=peso, mat=[vazio])
    J.modificador(ob, R)
    some(ob, "s<.03")
    ob = malha("Face1", arm, caixa, 0, J.fio(len(caixa), 0, True), pesos=peso)
    J.modificador(ob, G, Raio=.020, Tremor=.012, Folga=.05, Fundo=.06, Semente=100.0, **claro)
    some(ob, verso)
    los = lambda x, z, a: J.reparte(np.array([(x, z + a * 1.3), (x + a, z), (x, z - a * 1.3), (x - a, z)]), .03)
    vs, es = [], []
    for x, z, a in ((0, 0, .125), (-.19, .30, .042), (.19, -.30, .042)):
        q = los(x, z, a)
        es += J.fio(len(q), len(vs), True)
        vs += list(q)
    ob = malha("Face2", arm, np.array(vs), 0, es, pesos=peso)
    J.modificador(ob, G, Raio=.017, Tremor=.006, Folga=0.0, Frente=.004, Semente=103.0, **claro)
    some(ob, verso)

    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    bpy.context.collection.objects.link(cam)
    cam.location, cam.rotation_euler = (0, -DIST, ALTO), (math.pi / 2, 0, 0)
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
    for n in ["Carta", "Mini"] + ["Copia%d" % (i + 1) for i in range(6)]:
        arm.pose.bones[n].scale = (0, 0, 0)
    return arm
