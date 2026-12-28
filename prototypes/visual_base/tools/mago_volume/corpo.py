"""Corpo do Mago com volume: copa = cone oco, aba = disco com furo, estrela = solido. Parado e de frente e o icone aprovado
(forma.npz); virado, mostra dentro, costas, topo e lado de baixo. Roda no Blender aberto, pelo Blender MCP, dentro de casa.dentro().

Unidades do icone: x direita, z cima, quem ve esta em -y. Osso de controle: X local = direita, Y local = cima, Z local = para quem ve."""
import importlib.util
import math
import os

import bpy
import numpy as np
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
_s = importlib.util.spec_from_file_location("corpo_do_anjo", os.path.join(AQUI, "../anjo_blender/corpo.py"))
J = importlib.util.module_from_spec(_s)
_s.loader.exec_module(J)                          # o giz e o mesmo dos dois
F = dict(np.load(os.path.join(AQUI, "forma.npz")))
AZUL, CREME, VAZIO = "#6BB6FF", "#EFE7D6", "#08090B"
FPS, LADO, UNID, DIST, ALTO = 60, 960, 188.0, 9.0, 130 / 188
CASA, PIVO, MEIO_ABA = (1.0, .24), (0, -.66), (0, -.70)
NB = len(F["espinha"]) - 1
CAUDA = ["Copa%02d" % (i + 1) for i in range(NB)]
TAU = math.tau

def na_vista(x, y, z, k=1.0):
    """Compensa a perspectiva: o ponto fica na fundura y, mas aparece onde o icone o desenha."""
    e = 1 + k * y / DIST
    return np.c_[x * e, y, ALTO + (z - ALTO) * e]


# ---------- copa: cada altura do icone vira um anel ----------
GR = F["copa_fundo"].reshape(49, 7, 2)            # altura x largura; coluna 0 = borda esquerda, 6 = direita
TT = F["copa_fundo_t"].reshape(49, 7)[:, 0]
VV = np.linspace(0, 1, 7)


def ponto_copa(t, v, frente, dentro=0.0):
    """Ponto do cone na altura t e largura v (0 esquerda, 1 direita), na metade da frente (+1) ou das costas (-1)."""
    t, v, frente = np.broadcast_arrays(np.asarray(t, float), np.asarray(v, float), np.asarray(frente, float))
    k = np.clip(np.searchsorted(TT, t, side="right") - 1, 0, 47)
    f = ((t - TT[k]) / (TT[k + 1] - TT[k]))[:, None]
    lin = GR[k] * (1 - f)[..., None] + GR[k + 1] * f[..., None]
    c = np.clip(v, 0, 1) * 6
    j = np.clip(c.astype(int), 0, 5)
    i = np.arange(len(t))
    g = (c - j)[:, None]
    p = lin[i, j] * (1 - g) + lin[i, j + 1] * g
    reta = lin[:, 0] * (1 - v)[:, None] + lin[:, -1] * v[:, None]
    p = np.where(frente[:, None] > 0, p, 2 * reta - p)               # as costas espelham a barriga da frente
    meia = np.hypot(*(lin[:, -1] - lin[:, 0]).T) / 2
    y = -frente * meia * .96 * np.sqrt(np.clip(1 - (2 * v - 1) ** 2, 0, 1))
    if dentro:                                    # parede de dentro: encolhe para o eixo
        e = np.clip(1 - dentro / np.maximum(meia, .02), 0, 1)
        eixo = (lin[:, 0] + lin[:, -1]) / 2
        p, y = eixo + (p - eixo) * e[:, None], y * e
    return na_vista(p[:, 0], y, p[:, 1])


# ---------- aba: a linha de baixo do icone e a borda da frente, a de cima e a de tras ----------
AB = F["aba_fundo"].reshape(49, 3, 2)
RX, RY, FURO = 1.16, 1.06, .47
_x = np.linspace(-RX, RX, 401)
_c = np.interp(_x, AB[:, 0, 0], AB[:, 0, 1])
_b = np.interp(_x, AB[:, 2, 0], AB[:, 2, 1])


def _contorno(forma, a):
    """Formas ja desenhadas no plano da tela: x, z e fundura da borda de fora. a de 0 a pi = metade de baixo."""
    ca, sa = np.cos(a), np.sin(a)
    baixo, m = sa > 0, np.abs(sa)
    if forma == "boca":                           # meia-lua: labio de cima quase reto, embaixo redonda
        return 1.10 * ca, np.where(baixo, -.56 - .86 * m ** .92, -.56 + .05 * m) + .10 * ca ** 2, .2 + 0 * a
    if forma == "riso":                           # a mesma boca com os cantos para cima
        return 1.16 * ca, np.where(baixo, -.72 - .62 * m ** .92, -.72 + .03 * m) + .42 * ca ** 2, .2 + 0 * a
    if forma == "anel":                           # aro redondo, traco unico
        return ca, -.70 - sa, .2 + 0 * a
    if forma in ("lente", "fechada"):             # olho: dois arcos que se encontram em cantos finos
        h = np.where(baixo, .52, .60 if forma == "lente" else -.20)
        return 1.30 * ca, -.70 - np.sign(sa) * h * m ** 1.55 + .05 * ca ** 2, .2 + 0 * a
    if forma == "poca":                           # mancha baixa e larga, com lobulos desiguais
        k = 1 + .07 * np.sin(3 * a + .5) + .05 * np.sin(5 * a + 2.1)
        return 1.42 * ca * k, -.84 - .25 * sa * k, -.75 * sa
    raise ValueError(forma)


def _no_plano(forma, a, q):
    x, z, y = _contorno(forma, a)
    if forma == "poca":
        r = .03 + .97 * q
        return na_vista(x * r, y * r, -.84 + (z + .84) * r)
    e = 2e-3                                      # borda de dentro: a de fora recuada por uma banda fina
    x1, z1, _ = _contorno(forma, a + e)
    x0, z0, _ = _contorno(forma, a - e)
    tx, tz = x1 - x0, z1 - z0
    n = np.maximum(np.hypot(tx, tz), 1e-9)
    grosso = {"boca": .026, "riso": .026, "anel": .026, "lente": .022, "fechada": .022}[forma] * (1 + .5 * np.clip(np.sin(a), 0, 1))
    d = (1 - q) * grosso
    return na_vista(x + tz / n * d, y, z - tx / n * d)


def ponto_aba(a, q, abre=0, sorri=0, plana=0, aro=0, olho=0, onda=0, forma="", palp=0):
    """a = angulo na volta (0 direita, 90 frente), q = 0 no furo e 1 na borda."""
    a, q = np.broadcast_arrays(np.asarray(a, float), np.asarray(q, float))
    if forma:
        return _no_plano(forma, a, q)
    if palp:                                      # so a palpebra de cima desce, somada a "lente"
        return ponto_aba(a, q) + _no_plano("fechada", a, q) - _no_plano("lente", a, q)
    ca, sa = np.cos(a), np.sin(a)
    furo = FURO + aro * (.90 - FURO)
    x = ca * (furo + (RX - furo) * q)
    y = -sa * (furo + (RY - furo) * q)
    yr = np.sqrt(np.clip(1 - (x / RX) ** 2, 1e-6, 1)) * RY
    s = np.clip(-y / yr, -1, 1)
    cima, baixo = np.interp(x, _x, _c), np.interp(x, _x, _b)
    z = (cima + baixo) / 2 + s * (baixo - cima) / 2
    r = np.abs(x) / RX
    bacia = np.where(r < .8, np.maximum(0, 1 - (r / .8) ** 2.3) ** 1.35, 0)
    z = z - abre * .56 * bacia + abre * .10 * r ** 2 + sorri * .34 * (r ** 2 - .16)
    x = x * (1 - .20 * abre)
    z = z * (1 - plana) + plana * MEIO_ABA[1]
    if plana:
        y = y * (1 + plana * (RX / RY - 1))
    if olho:                                      # amendoa, com os cantos puxados
        k = np.clip(np.abs(ca), 0, 1)
        y = y * (1 - olho * (.30 + .28 * k ** 2))
        x = x * (1 + olho * .16 * k ** 3)
    if onda:
        z = z + onda * .10 * np.sin(5 * a + .6) * q
        x, y = x * (1 + onda * .09 * np.sin(3 * a + 1) * q), y * (1 + onda * .09 * np.sin(3 * a + 1) * q)
    return na_vista(x, y, z, 1 - max(plana, 0))


FORMAS_ABA = {"abre": dict(abre=1), "sorri": dict(sorri=1), "plana": dict(plana=1), "aro": dict(aro=1), "olho": dict(olho=1), "onda": dict(onda=1),
              **{k: dict(forma=k) for k in ("boca", "riso", "anel", "lente", "poca")}, "palp": dict(palp=1)}
FINAS = ("boca", "riso", "anel", "lente", "poca")                 # nestas a aba e um traco so, sem riscado


def anel(n):
    return [(i, (i + 1) % n) for i in range(n)]


def grade(na, nb, fecha):
    """Faces de uma malha de na aneis com nb pontos cada."""
    fs = []
    for i in range(na - 1):
        for j in range(nb if fecha else nb - 1):
            k = (j + 1) % nb
            fs.append((i * nb + j, i * nb + k, (i + 1) * nb + k, (i + 1) * nb + j))
    return fs


def pesos_copa(t):
    x = np.asarray(t)[:, None] * NB - .5 - np.arange(NB)
    a = np.abs(x)
    w = np.where(a < .5, .75 - a * a, np.where(a < 1.5, .5 * (1.5 - a) ** 2, 0))
    return dict(zip(CAUDA, (w / w.sum(1, keepdims=True)).T))


# ---------- casca: o contorno do volume, de qualquer angulo ----------
def casca():
    """Corpo escuro por dentro e, por fora, cascas cada vez maiores de que so se ve o lado de la: sobra um contorno de giz
    em volta do volume, com a segunda passada solta e uma folga escura que separa as pecas. No jogo e um material com cull_front."""
    g = bpy.data.node_groups.new("Casca", "GeometryNodeTree")
    s = g.interface
    s.new_socket("Geometry", in_out="INPUT", socket_type="NodeSocketGeometry")
    for n, v in (("Raio", .0245), ("Tremor", .012), ("Raio2", .0125), ("Solta", .034), ("Folga", .045), ("Semente", 1.0)):
        s.new_socket(n, in_out="INPUT", socket_type="NodeSocketFloat").default_value = v
    s.new_socket("Olho", in_out="INPUT", socket_type="NodeSocketVector").default_value = (0, -DIST, ALTO)
    for n in ("Tinta", "Vazio"):
        s.new_socket(n, in_out="INPUT", socket_type="NodeSocketMaterial")
    s.new_socket("Geometry", in_out="OUTPUT", socket_type="NodeSocketGeometry")
    N, L = g.nodes, g.links

    def no(t, **k):
        n = N.new(t)
        for a, b in k.items():
            setattr(n, a, b)
        return n

    def conta(op, *vs, tipo="ShaderNodeMath"):
        n = no(tipo, operation=op)
        for i, v in enumerate(vs):
            if isinstance(v, bpy.types.NodeSocket):
                L.new(v, n.inputs[i])
            else:
                n.inputs[i].default_value = v
        return n.outputs["Value"] if op == "DOT_PRODUCT" else n.outputs[0]

    vet = lambda op, *vs: conta(op, *vs, tipo="ShaderNodeVectorMath")
    e = no("NodeGroupInput")
    I = {k.name: k for k in e.outputs}
    tempo = no("GeometryNodeInputSceneTime")
    w = conta("ADD", conta("MULTIPLY", conta("MODULO", conta("FLOOR", conta("MULTIPLY", tempo.outputs["Seconds"], 7.0)), 3.0), 13.7), I["Semente"])
    rest = no("GeometryNodeInputNamedAttribute", data_type="FLOAT_VECTOR")
    rest.inputs["Name"].default_value = "rest"

    def ruido(escala, mais):
        n = no("ShaderNodeTexNoise", noise_dimensions="4D")
        L.new(rest.outputs[0], n.inputs["Vector"])
        L.new(conta("ADD", w, mais), n.inputs["W"])
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = escala, 0.0
        return n.outputs

    amp = no("ShaderNodeCombineXYZ")
    for i in (0, 2):
        L.new(conta("MULTIPLY", I["Tremor"], 2.4), amp.inputs[i])
    p = no("GeometryNodeSetPosition")
    L.new(I["Geometry"], p.inputs["Geometry"])
    L.new(vet("MULTIPLY", vet("SUBTRACT", ruido(5.2, 0.0)["Color"], (.5, .5, .5)), amp.outputs[0]), p.inputs["Offset"])
    normal, pos = no("GeometryNodeInputNormal").outputs[0], no("GeometryNodeInputPosition").outputs[0]
    # as normais sao guardadas antes de inflar, para todas as cascas seguirem a mesma
    guarda = no("GeometryNodeCaptureAttribute", domain="POINT")
    guarda.capture_items.new("VECTOR", "n")
    guarda.capture_items.new("FLOAT", "g")
    L.new(p.outputs[0], guarda.inputs[0])
    L.new(normal, guarda.inputs["n"])
    grosso = conta("MULTIPLY", I["Raio"], conta("ADD", conta("MULTIPLY", conta("SUBTRACT", ruido(3.6, 41.0)[0], .5), 1.1), 1.0))
    L.new(grosso, guarda.inputs["g"])
    gr = guarda.outputs["g"]
    solta = conta("MULTIPLY", I["Solta"], conta("MULTIPLY", conta("SUBTRACT", ruido(2.3, 77.0)[0], .42), 4.0))
    b_in, b_out = conta("SUBTRACT", solta, I["Raio2"]), conta("ADD", solta, I["Raio2"])
    fora = conta("MAXIMUM", gr, b_out)

    def camada(d, mat, so_costas=True):
        q = no("GeometryNodeSetPosition")
        L.new(guarda.outputs[0], q.inputs["Geometry"])
        esc = no("ShaderNodeVectorMath", operation="SCALE")
        L.new(guarda.outputs["n"], esc.inputs[0])
        L.new(d, esc.inputs["Scale"])
        L.new(esc.outputs[0], q.inputs["Offset"])
        saida = q.outputs[0]
        if so_costas:
            f = no("GeometryNodeDeleteGeometry", domain="FACE", mode="ALL")
            L.new(saida, f.inputs[0])
            L.new(conta("LESS_THAN", vet("DOT_PRODUCT", normal, vet("SUBTRACT", pos, I["Olho"])), 0.0), f.inputs["Selection"])
            saida = f.outputs[0]
        m = no("GeometryNodeSetMaterial")
        L.new(saida, m.inputs[0])
        L.new(mat, m.inputs["Material"])
        return m.outputs[0]

    fino = no("GeometryNodeInputNamedAttribute", data_type="FLOAT")
    fino.inputs["Name"].default_value = "raio"
    j = no("GeometryNodeJoinGeometry")
    for c in (camada(conta("MULTIPLY", conta("MULTIPLY", gr, fino.outputs[0]), -1.0), I["Vazio"], False), camada(gr, I["Tinta"]),
              camada(conta("MAXIMUM", conta("ADD", gr, .0005), b_in), I["Vazio"]), camada(conta("MAXIMUM", conta("ADD", gr, .001), b_out), I["Tinta"]),
              camada(conta("ADD", fora, I["Folga"]), I["Vazio"])):
        L.new(c, j.inputs[0])
    o = no("NodeGroupOutput")
    L.new(j.outputs[0], o.inputs[0])
    return g


def esqueleto():
    arm = bpy.data.objects.new("Mago", bpy.data.armatures.new("Mago"))
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    E = arm.data.edit_bones

    def osso(nome, pai, a, b=None, deforma=False, solto=False):
        o = E.new(nome)
        o.head = Vector((a[0], 0, a[1]))
        o.tail = Vector((b[0], 0, b[1])) if b is not None else o.head + Vector((0, 0, .16))
        o.align_roll(Vector((0, -1, 0)))
        o.use_deform = deforma
        if pai:
            o.parent = E[pai]
        if solto:
            o.inherit_scale = "NONE"
        return o

    osso("Root", None, (0, -.95))
    osso("Corpo", "Root", PIVO)
    esp = F["espinha"]
    osso("Giro", "Corpo", PIVO)
    osso("Copa", "Giro", (0, -.40))
    for i, n in enumerate(CAUDA):
        osso(n, "Copa" if i == 0 else CAUDA[i - 1], esp[i], esp[i + 1], True, i > 0)
    osso("Aba", "Giro", MEIO_ABA, deforma=True)
    osso("Estrela", "Root", CASA, deforma=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
    for k in (*FORMAS_ABA, "vista", "perfil"):    # vista: 0 = aba de perfil, 1 = de frente ou de cima; perfil: 1 = como no icone
        arm.pose.bones["Aba"][k] = 0.0
    arm.pose.bones["Aba"]["xadrez"], arm.pose.bones["Aba"]["risco"] = 0.0, 1.0       # riscado da aba aberta e da copa
    arm.pose.bones["Aba"]["furo"] = 0.0
    arm.pose.bones["Aba"]["copa"], arm.pose.bones["Aba"]["base"] = 1.0, 1.0          # 0 = a copa, ou so a beira dela, sumiu na poca
    for k in "flt":                               # quanto cada uma das tres estrelas esta de frente
        arm.pose.bones["Estrela"][k] = 1.0 if k == "f" else 0.0
    return arm


def formas(ob, base, pontos):
    ob.shape_key_add(name="Basis")
    for k, par in FORMAS_ABA.items():
        sk = ob.shape_key_add(name=k)
        sk.slider_min, sk.slider_max = -3.0, 3.0
        sk.data.foreach_set("co", pontos(**par).astype(np.float32).ravel())
        dr = ob.data.shape_keys.key_blocks[k].driver_add("value").driver
        v = dr.variables.new()
        v.name = "v"
        v.targets[0].id, v.targets[0].data_path = ob.parent, 'pose.bones["Aba"]["%s"]' % k
        dr.expression = "v"


def monta():
    sc = bpy.context.scene
    azul, vazio = J.material("Mv_Azul", AZUL), J.material("Mv_Vazio", VAZIO)
    G, R, C = J.giz(), J.recheio(), casca()
    arm = esqueleto()
    tinta = dict(Tinta=azul, Vazio=vazio)

    # copa
    nt, nv = 56, 44
    t = np.linspace(0, .992, nt)
    th = np.arange(nv) * TAU / nv
    tg, hg = np.repeat(t, nv), np.tile(th, nt)
    P = ponto_copa(tg, (1 - np.cos(hg)) / 2, np.where(np.sin(hg) >= 0, 1, -1))
    P = np.vstack([P, ponto_copa(np.array([1.0]), np.array([.5]), np.array([1]))])
    fs = grade(nt, nv, True) + [((nt - 1) * nv + j, (nt - 1) * nv + (j + 1) % nv, nt * nv) for j in range(nv)]
    ob = J.malha("Copa", arm, P, (), fs, pesos_copa(np.r_[tg, 1.0]), np.r_[np.clip(np.interp(tg, F["tb"], F["meia"]) / .08, 0, 1) ** 2, 0], [vazio])
    J.modificador(ob, C, **tinta)
    n = 72
    a = np.arange(n) * TAU / n
    P = ponto_copa(np.zeros(n), (1 - np.cos(a)) / 2, np.where(np.sin(a) >= 0, 1, -1))
    for k, (raio, tremor, folga) in enumerate([(.0245, .012, .045), (.0125, .0205, 0.0)]):
        ob = J.malha("CopaBoca%d" % (k + 1), arm, P, anel(n), (), pesos_copa(np.zeros(n)))
        J.modificador(ob, G, Raio=raio, Tremor=tremor, Folga=folga, Fundo=.30, Semente=1.0 + k * 7, **tinta)
    # o riscado do icone na frente e o reflexo dele nas costas, emendados na lateral
    ris, tr, faixas = F["copa_risco"], F["copa_risco_t"], F["copa_risco_i"]
    vr = largura(ris, tr)
    rng = np.random.default_rng(7)
    tp, hp, rp, es = [], [], [], []

    def traco(t, h, r):
        """h = angulo na volta: 0 esquerda, pi/2 frente, pi direita; o resto e costas."""
        nonlocal es
        es += J.fio(len(t), len(tp))
        tp.extend(t)
        hp.extend(h)
        rp.extend([r / .0068] * len(t))

    for (i, k), r in zip(faixas, F["copa_risco_r"]):
        n = k - i
        u, g = np.linspace(0, 1, n), np.arccos(1 - 2 * vr[i:k])
        grau = min(3, n - 1)
        ct, cg = np.polyfit(u, tr[i:k], grau), np.polyfit(u, g, grau)
        q = np.linspace(0, 1, max(5, n * 4))
        tt, gg = np.clip(np.polyval(ct, q), 0, .985), np.polyval(cg, q)
        # quem chega na lateral segue pelas costas, no mesmo rumo
        for ponta in (0, -1):
            a, dentro = gg[ponta], ponta if ponta else 0
            falta = a if a < 1.2 else math.pi - a if a > math.pi - 1.2 else None
            if falta is None or falta > .75:
                continue
            m = len(q) // 3
            de, ate = (0, m) if ponta == 0 else (-1, -1 - m)
            dg, dt = gg[de] - gg[ate], tt[de] - tt[ate]
            if (a < 1.2) != (dg < 0) or abs(dg) < .05:
                continue
            passo = np.arange(.06, falta + rng.uniform(1.5, 2.6), .06)
            sg = gg[de] + np.sign(dg) * passo
            st = tt[de] + dt / abs(dg) * passo * np.clip(1 - passo * .12, .5, 1)
            ok = (st > .01) & (st < .93)
            st, sg = (st[ok], sg[ok]) if ok.all() else (st[:ok.argmin()], sg[:ok.argmin()])
            if ponta == 0:
                tt, gg = np.r_[st[::-1], tt], np.r_[sg[::-1], gg]
            else:
                tt, gg = np.r_[tt, st], np.r_[gg, sg]
        traco(tt, gg, r)
    tp, hp = np.array(tp), np.array(hp)
    ob = J.malha("CopaRisco", arm, ponto_copa(tp, (1 - np.cos(hp)) / 2, np.where(np.sin(hp) >= 0, 1, -1)), es, (), pesos_copa(tp), np.array(rp))
    liga_raio(J.modificador(ob, G, Raio=.0068, Tremor=.004, Folga=0.0, Frente=.012, Semente=80.0, **tinta), arm, .0068, "Aba", "risco")
    # por dentro, aneis e riscos soltos: e o que da fundura quando se olha pela boca
    tp, hp, rp, es = [], [], [], []
    for i, t0 in enumerate(np.linspace(.07, .62, 9)):
        h = np.arange(0, math.tau * .86, .10) + i * 2.1
        traco(t0 + .02 * np.sin(h + i), h, .0075)
    for i in range(11):
        q = np.linspace(.03 + .05 * (i % 3), .42 + .12 * (i % 2), 16)
        traco(q, i * math.tau / 11 + q * .9, .0065)
    tp, hp = np.array(tp), np.mod(hp, math.tau)
    ob = J.malha("CopaDentro", arm, ponto_copa(tp, (1 - np.cos(hp)) / 2, np.where(np.sin(hp) >= 0, 1, -1), .045), es, (), pesos_copa(tp), np.array(rp))
    J.modificador(ob, G, Raio=.0068, Tremor=.004, Folga=0.0, Semente=81.0, **tinta)

    # aba
    so = {"Aba": 1.0}
    n = 120
    a = np.arange(n) * TAU / n
    for k, (raio, tremor, folga) in enumerate([(.0245, .012, .045), (.0125, .0205, 0.0)]):
        ob = J.malha("AbaBorda%d" % (k + 1), arm, ponto_aba(a, 1.0), anel(n), (), so)
        formas(ob, None, lambda **p: ponto_aba(a, 1.0, **p))
        J.modificador(ob, G, Raio=raio, Tremor=tremor, Folga=0.0, Semente=20.0 + k * 7, **tinta)
        ob = J.malha("AbaFuro%d" % (k + 1), arm, ponto_aba(a, 0.0), anel(n), (), so)
        formas(ob, None, lambda **p: ponto_aba(a, 0.0, **p))
        m = J.modificador(ob, G, Raio=raio * .9, Tremor=tremor, Folga=0.0, Fundo=.035, Semente=30.0 + k * 7, **tinta)
        some_de_perfil(m, arm, raio * .9, "furo")
    nq = 9
    ag, qg = np.tile(a, nq), np.repeat(np.linspace(0, 1, nq), n)
    ob = J.malha("AbaFundo", arm, ponto_aba(ag, qg), (), grade(nq, n, True), so, None, [vazio])
    formas(ob, None, lambda **p: ponto_aba(ag, qg, **p))
    J.modificador(ob, R)
    # riscado do icone, para o perfil; e um xadrez de cima, para o disco
    ris, faixas = F["aba_risco"], F["aba_risco_i"]
    x = np.clip(ris[:, 0], -RX * .995, RX * .995)
    ci, ba = np.interp(x, _x, _c), np.interp(x, _x, _b)
    s = np.clip((ris[:, 1] - (ci + ba) / 2) / np.minimum((ba - ci) / 2, -1e-4), -.97, .97)
    y = -s * np.sqrt(1 - (x / RX) ** 2) * RY
    ob = risco_aba(arm, "AbaRiscoPerfil", x, y, faixas, F["aba_risco_r"], so)
    ob.data.attributes["rest"].data.foreach_set("vector", np.c_[ris[:, 0], ris[:, 0] * 0, ris[:, 1]].astype(np.float32).ravel())
    some_de_perfil(J.modificador(ob, G, Raio=.0068, Tremor=.004, Folga=0.0, Frente=.012, Semente=80.0, **tinta), arm, .0068, False)
    xs, ys, fx = [], [], []
    rng = np.random.default_rng(4)
    for ang in (math.radians(38), math.radians(-47)):
        for c in np.arange(-1.12, 1.13, .118):
            c += rng.uniform(-.022, .022)
            u = np.linspace(-1.2, 1.2, 150)
            px, py = u * math.cos(ang) - c * math.sin(ang), u * math.sin(ang) + c * math.cos(ang)
            r = np.hypot(px / RX, py / RY)
            dentro = (r < .955) & (np.hypot(px, py) > FURO + .045)
            for bloco in np.split(np.arange(150), np.flatnonzero(np.diff(dentro.astype(int))) + 1):
                if dentro[bloco[0]] and len(bloco) > 6:
                    b = bloco[rng.integers(0, 3):len(bloco) - rng.integers(0, 3)][::2]
                    fx.append((len(xs), len(xs) + len(b)))
                    xs += list(px[b])
                    ys += list(py[b])
    ob = risco_aba(arm, "AbaRiscoDisco", np.array(xs), np.array(ys), fx, rng.uniform(.005, .009, len(fx)), so)
    some_de_perfil(J.modificador(ob, G, Raio=.0068, Tremor=.004, Folga=0.0, Frente=.012, Semente=84.0, **tinta), arm, .0068, "xadrez")

    # estrela: tres iguais, atravessadas; so aparece a que esta mais de frente, e ela nunca vira um risco
    c = np.array(CASA)
    lin, ris = F["estrela_linha"] - c, F["estrela_risco"] - c
    m, de = len(lin), {"Estrela": 1.0}
    es = [(i, i + 1) for x, y in F["estrela_risco_i"] for i in range(x, y - 1)]
    planos = {"f": lambda p: (p[:, 0], 0 * p[:, 0], p[:, 1]), "l": lambda p: (0 * p[:, 0], p[:, 0], p[:, 1]), "t": lambda p: (p[:, 0], p[:, 1], 0 * p[:, 0])}
    for q, plano in planos.items():
        lugar = lambda p: np.stack(plano(p), 1) + np.array([c[0], 0, c[1]])
        for k, (raio, tremor, folga) in enumerate([(.0205, .007, .042), (.0105, .012, 0.0)]):
            ob = J.malha("Estrela_%s%d" % (q, k + 1), arm, lugar(lin), anel(m), (), de)
            J.modificador(ob, G, Raio=raio, Tremor=tremor, Folga=folga, Fundo=.26, Semente=40.0 + k * 5, **tinta)
            mostra(ob, "Estrela", q)
        ob = J.malha("Estrela_%sFundo" % q, arm, lugar(np.vstack([[0, 0], lin])), (), [(0, i + 1, (i + 1) % m + 1) for i in range(m)], de, None, [vazio])
        J.modificador(ob, R)
        mostra(ob, "Estrela", q)
        if len(ris):
            ob = J.malha("Estrela_%sRisco" % q, arm, lugar(ris), es, (), de)
            J.modificador(ob, G, Raio=.0068, Tremor=.003, Folga=0.0, Frente=.008, Semente=80.0, **tinta)
            mostra(ob, "Estrela", q)
    for ob in arm.children:
        if ob.name.startswith("Copa") and "Risco" not in ob.name and "Boca" not in ob.name and "Dentro" not in ob.name:
            para_fora(ob)

    for ob in arm.children:
        if ob.name.startswith("Copa"):
            mostra(ob, "Aba", "base" if "Boca" in ob.name or "Dentro" in ob.name else "copa")

    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    sc.collection.objects.link(cam)
    cam.location, cam.rotation_euler = (0, -DIST, ALTO), (math.pi / 2, 0, 0)
    cam.data.sensor_width, cam.data.lens = 36, 36 * DIST / (LADO / UNID)
    cam.data.clip_start, cam.data.clip_end = .1, 100
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light, sc.display.shading.color_type = "FLAT", "MATERIAL"
    sc.display.shading.show_backface_culling = False
    sc.display.render_aa = "16"
    sc.render.resolution_x = sc.render.resolution_y = LADO
    sc.render.resolution_percentage, sc.render.fps, sc.render.fps_base = 100, FPS, 1.0
    sc.render.film_transparent = True
    v = sc.view_settings
    v.view_transform, v.look, v.gamma, v.exposure = "Standard", "None", 1, 0
    i = sc.render.image_settings
    i.file_format, i.color_mode, i.compression = "PNG", "RGBA", 15
    return arm


def largura(p, t):
    """Largura v de cada ponto do riscado, dada a altura t: a que mais aproxima o ponto do icone."""
    v = np.linspace(0, 1, 101)
    todos = np.stack([ponto_copa(t, np.full(len(t), k), np.ones(len(t)))for k in v], 1)
    e = 1 + todos[..., 1:2] / DIST                 # volta para o plano do icone
    todos = todos[..., [0, 2]] / e + np.array([0, ALTO]) * (1 - 1 / e)
    d = np.hypot(*(todos - p[:, None]).transpose(2, 0, 1))
    print("riscado da copa: maior distancia do icone %.4f" % d.min(1).max())
    return v[d.argmin(1)]


def risco_aba(arm, nome, x, y, faixas, raios, so):
    """Riscos dados no plano do disco, presos a superficie da aba em todas as formas."""
    a, r = np.arctan2(-y / RY, x / RX), np.hypot(x / RX, y / RY)
    ex, ey = np.cos(a), np.sin(a)
    # q em que o ponto do raio cai: x = ca*(furo+(RX-furo)q)
    q = np.where(np.abs(ex) > np.abs(ey), (r * RX - FURO) / (RX - FURO), (r * RY - FURO) / (RY - FURO))
    rr = np.zeros(len(x))
    for (i, k), w in zip(faixas, raios):
        rr[i:k] = w / .0068
    es = [(i, i + 1) for u, v in faixas for i in range(u, v - 1)]
    ob = J.malha(nome, arm, ponto_aba(a, q), es, (), so, rr)
    formas(ob, None, lambda **p: ponto_aba(a, q, **p))
    return ob


def some_de_perfil(m, arm, raio, some):
    """some=True: a linha so aparece quando a aba deixa de estar de perfil; False: so no perfil do icone."""
    liga_raio(m, arm, raio, "Aba", some if isinstance(some, str) else "vista" if some else "perfil")


def mostra(ob, osso, prop):
    dr = ob.driver_add("hide_render").driver
    v = dr.variables.new()
    v.name = "v"
    v.targets[0].id, v.targets[0].data_path = ob.parent, 'pose.bones["%s"]["%s"]' % (osso, prop)
    dr.expression = "v<.5"


def liga_raio(m, arm, raio, osso, prop, entrada="Raio"):
    ids = {i.name: i.identifier for i in m.node_group.interface.items_tree if i.item_type == "SOCKET" and i.in_out == "INPUT"}
    dr = getattr(m.properties.inputs, ids[entrada]).driver_add("value").driver
    v = dr.variables.new()
    v.name = "v"
    v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["%s"]["%s"]' % (osso, prop)
    dr.expression = "%g*(v if v>.15 else 0)" % raio


def para_fora(ob):
    import bmesh
    b = bmesh.new()
    b.from_mesh(ob.data)
    b.normal_update()
    vol = 0.0
    c = sum((f.calc_center_median() * f.calc_area() for f in b.faces), Vector()) / sum(f.calc_area() for f in b.faces)
    for f in b.faces:
        vol += (f.calc_center_median() - c).dot(f.normal) * f.calc_area()
    if vol < 0:
        bmesh.ops.reverse_faces(b, faces=b.faces[:])
    for f in b.faces:
        f.smooth = True
    b.to_mesh(ob.data)
    b.free()
