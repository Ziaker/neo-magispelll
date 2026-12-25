"""Corpo do Anjo dentro do Blender: esqueleto, pecas do icone aprovado e o giz em Geometry Nodes.
Roda no Blender aberto, pelo Blender MCP. Refaz a cena inteira.

Unidades do icone: x para a direita, z para cima, centro em (0, 0, 0); quem ve esta em -y.
Todo osso de controle nasce alinhado a tela: X local = direita, Y local = cima, Z local = para quem ve.
Entao rotacao Z gira no plano da tela (+ = anti-horario), Y vira de lado, X tomba."""
import math

import bpy
import numpy as np
from mathutils import Vector, geometry

OURO, CREME, VAZIO = "#FFD76B", "#EFE7D6", "#08090B"
FPS, LADO, UNID, DIST = 60, 960, 226.0, 9.0      # quadro de 960 px, 226 px por unidade no plano do icone
R, CENTRO = .543, Vector((0, 0, -.22))           # linha do meio do aro e centro da aureola
INCLINA = math.radians(17.3)


# ---------- geometria tirada do icone aprovado ("Dos lados", anjo_icone/icone.py) ----------
def bezier(d, n=12):
    tok = d.replace("M", " M ").replace("C", " C ").replace(",", " ").split()
    pts, i, c, p0 = [], 0, "", None
    while i < len(tok):
        if tok[i] in "MC":
            c, i = tok[i], i + 1
        k = 1 if c == "M" else 3
        q = [np.array([float(tok[i + 2 * j]), float(tok[i + 2 * j + 1])]) for j in range(k)]
        i += 2 * k
        if c == "M":
            pts.append(q[0])
        else:
            for u in np.linspace(0, 1, n)[1:]:
                v = 1 - u
                pts.append(v ** 3 * p0 + 3 * v * v * u * q[0] + 3 * v * u * u * q[1] + u ** 3 * q[2])
        p0 = q[-1]
    return np.array(pts[:-1])


ASA = bezier("M .02 .27 C -.05 .10 -.02 -.07 .11 -.18 C .25 -.30 .46 -.31 .66 -.50 C .71 -.31 .62 -.16 .43 -.09 "
             "C .51 -.07 .59 -.04 .66 .01 C .57 .12 .45 .17 .30 .16 C .37 .19 .43 .22 .49 .27 C .35 .37 .16 .37 .02 .27")


def na_tela(p, lado=1):
    """Do desenho da asa (y para baixo) para o lugar dela no icone."""
    a = math.radians(-4)
    p = np.atleast_2d(np.asarray(p, float)) * .84
    x = math.cos(a) * p[:, 0] - math.sin(a) * p[:, 1] + .74
    y = math.sin(a) * p[:, 0] + math.cos(a) * p[:, 1] + .14
    return np.c_[x * lado, np.zeros(len(p)), -y]


# ossos da asa no desenho dela: (nome, pai, de, ate)
OSSOS_ASA = [("Braco", "Asa", (.07, .22), (.20, -.02)),
             ("Pena1", "Braco", (.20, -.02), (.43, -.25)), ("Pena1b", "Pena1", (.43, -.25), (.66, -.50)),
             ("Pena2", "Braco", (.22, .03), (.45, .03)), ("Pena2b", "Pena2", (.45, .03), (.66, .01)),
             ("Pena3", "Braco", (.14, .17), (.32, .25)), ("Pena3b", "Pena3", (.32, .25), (.49, .27))]
# tracos: centro x, z, altura, giro (+ = anti-horario), meia espessura
TRACOS = {"E": (-.395, .148, .222, 45, .036), "M": (0, .309, .270, 0, .040), "D": (.392, .150, .222, -45, .037)}


def cor(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c] + [1.0]


def limpa():
    for c in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.cameras, bpy.data.lights, bpy.data.node_groups, bpy.data.materials, bpy.data.actions):
        for x in list(c):
            c.remove(x)


def material(nome, h):
    m = bpy.data.materials.new(nome)
    m.diffuse_color = cor(h)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    e, o = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
    e.inputs[0].default_value = cor(h)
    nt.links.new(e.outputs[0], o.inputs[0])
    return m


# ---------- giz ----------
def giz():
    """Linha de giz sobre a malha ja deformada: treme 7 vezes por segundo, espessura irregular, e por tras um
    contorno vazio que separa as pecas. A linha nunca engorda nem afina quando a peca estica."""
    g = bpy.data.node_groups.new("Giz", "GeometryNodeTree")
    s = g.interface
    s.new_socket("Geometry", in_out="INPUT", socket_type="NodeSocketGeometry")
    for n, v in (("Raio", .02), ("Tremor", .02), ("Folga", 0.0), ("Fundo", .1), ("Frente", 0.0), ("Semente", 0.0)):
        s.new_socket(n, in_out="INPUT", socket_type="NodeSocketFloat").default_value = v
    s.new_socket("Tinta", in_out="INPUT", socket_type="NodeSocketMaterial")
    s.new_socket("Vazio", in_out="INPUT", socket_type="NodeSocketMaterial")
    s.new_socket("Geometry", in_out="OUTPUT", socket_type="NodeSocketGeometry")
    N, L = g.nodes, g.links

    def no(t, **k):
        n = N.new(t)
        for a, b in k.items():
            setattr(n, a, b)
        return n

    def liga(a, b):
        L.new(a, b)

    def conta(op, a, b=None, c=None):
        n = no("ShaderNodeMath", operation=op)
        for i, v in enumerate((a, b, c)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                liga(v, n.inputs[i])
        return n.outputs[0]

    e = no("NodeGroupInput")
    I = {k.name: k for k in e.outputs}
    tempo = no("GeometryNodeInputSceneTime")
    quadro = conta("MODULO", conta("FLOOR", conta("MULTIPLY", tempo.outputs["Seconds"], 7.0)), 3.0)
    w = conta("ADD", conta("MULTIPLY", quadro, 13.7), I["Semente"])
    rest = no("GeometryNodeInputNamedAttribute", data_type="FLOAT_VECTOR")
    rest.inputs["Name"].default_value = "rest"
    raio = no("GeometryNodeInputNamedAttribute", data_type="FLOAT")
    raio.inputs["Name"].default_value = "raio"

    def ruido(escala, mais):
        n = no("ShaderNodeTexNoise", noise_dimensions="4D")
        liga(rest.outputs[0], n.inputs["Vector"])
        liga(conta("ADD", w, mais), n.inputs["W"])
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = escala, 0.0
        return n

    # tremor do contorno, so no plano da tela
    r1 = ruido(5.2, 0.0)
    sub = no("ShaderNodeVectorMath", operation="SUBTRACT")
    liga(r1.outputs["Color"], sub.inputs[0])
    sub.inputs[1].default_value = (.5, .5, .5)
    mul = no("ShaderNodeVectorMath", operation="MULTIPLY")
    liga(sub.outputs[0], mul.inputs[0])
    amp = no("ShaderNodeCombineXYZ")
    liga(conta("MULTIPLY", I["Tremor"], 2.4), amp.inputs[0])
    liga(conta("MULTIPLY", I["Tremor"], 2.4), amp.inputs[2])
    liga(amp.outputs[0], mul.inputs[1])
    p = no("GeometryNodeSetPosition")
    liga(I["Geometry"], p.inputs["Geometry"])
    liga(mul.outputs[0], p.inputs["Offset"])
    curva = no("GeometryNodeMeshToCurve")
    liga(p.outputs[0], curva.inputs[0])
    # espessura: .7 a 1.3 da media
    r2 = ruido(3.6, 41.0)
    fator = conta("MULTIPLY", raio.outputs[0], conta("ADD", conta("MULTIPLY", conta("SUBTRACT", r2.outputs[0], .5), 1.1), 1.0))
    grosso = conta("MULTIPLY", fator, I["Raio"])
    pos = no("GeometryNodeInputPosition")
    guarda = no("GeometryNodeCaptureAttribute", domain="POINT")
    guarda.capture_items.new("VECTOR", "centro")
    guarda.capture_items.new("FLOAT", "grosso")
    liga(curva.outputs[0], guarda.inputs[0])
    liga(pos.outputs[0], guarda.inputs["centro"])
    liga(grosso, guarda.inputs["grosso"])
    perfil = no("GeometryNodeCurvePrimitiveCircle", mode="RADIUS")
    perfil.inputs["Resolution"].default_value, perfil.inputs["Radius"].default_value = 10, 1.0

    def tubo(esc, recuo, mat):
        """Tubo achatado contra a tela: a linha tem a mesma cara de qualquer lado e nao fura as outras pecas."""
        t = no("GeometryNodeCurveToMesh")
        liga(guarda.outputs[0], t.inputs["Curve"])
        liga(perfil.outputs[0], t.inputs["Profile Curve"])
        liga(esc, t.inputs["Scale"])
        t.inputs["Fill Caps"].default_value = True
        q = no("GeometryNodeSetPosition")
        liga(t.outputs[0], q.inputs["Geometry"])
        a, b, c = no("ShaderNodeSeparateXYZ"), no("ShaderNodeSeparateXYZ"), no("ShaderNodeCombineXYZ")
        liga(pos.outputs[0], a.inputs[0])
        liga(guarda.outputs["centro"], b.inputs[0])
        liga(a.outputs[0], c.inputs[0])
        liga(a.outputs[2], c.inputs[2])
        liga(conta("ADD", conta("ADD", b.outputs[1], conta("MULTIPLY", conta("SUBTRACT", a.outputs[1], b.outputs[1]), .04)), recuo), c.inputs[1])
        liga(c.outputs[0], q.inputs["Position"])
        m = no("GeometryNodeSetMaterial")
        liga(q.outputs[0], m.inputs[0])
        liga(mat, m.inputs["Material"])
        return m.outputs[0]

    linha = tubo(guarda.outputs["grosso"], conta("MULTIPLY", I["Frente"], -1.0), I["Tinta"])
    borda = tubo(conta("MULTIPLY", conta("ADD", guarda.outputs["grosso"], I["Folga"]), conta("GREATER_THAN", I["Folga"], 0.0)), I["Fundo"], I["Vazio"])
    j = no("GeometryNodeJoinGeometry")
    liga(borda, j.inputs[0])
    liga(linha, j.inputs[0])
    o = no("NodeGroupOutput")
    liga(j.outputs[0], o.inputs[0])
    return g


def recheio():
    """Fundo vazio da asa, um fio atras do riscado, sempre na direcao de quem ve."""
    g = bpy.data.node_groups.new("Recheio", "GeometryNodeTree")
    for d in ("INPUT", "OUTPUT"):
        g.interface.new_socket("Geometry", in_out=d, socket_type="NodeSocketGeometry")
    a, p, o = g.nodes.new("NodeGroupInput"), g.nodes.new("GeometryNodeSetPosition"), g.nodes.new("NodeGroupOutput")
    p.inputs["Offset"].default_value = (0, .02, 0)
    g.links.new(a.outputs[0], p.inputs["Geometry"])
    g.links.new(p.outputs[0], o.inputs[0])
    return g


def modificador(ob, grupo, **k):
    m = ob.modifiers.new(grupo.name, "NODES")
    m.node_group = grupo
    ids = {i.name: i.identifier for i in grupo.interface.items_tree if i.item_type == "SOCKET" and i.in_out == "INPUT"}
    for n, v in k.items():
        getattr(m.properties.inputs, ids[n]).value = v
    return m


# ---------- esqueleto ----------
def esqueleto():
    arm = bpy.data.objects.new("Anjo", bpy.data.armatures.new("Anjo"))
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    E = arm.data.edit_bones

    def osso(nome, pai, a, b=None, deforma=False):
        o = E.new(nome)
        a = Vector(a)
        o.head, o.tail = a, Vector(b) if b is not None else a + Vector((0, 0, .16))
        o.align_roll(Vector((0, -1, 0)))
        o.use_deform = deforma
        if pai:
            o.parent = E[pai]
        return o

    osso("Root", None, (0, 0, -.62))
    osso("Corpo", "Root", CENTRO)
    osso("Cabeca", "Corpo", CENTRO)
    osso("Aureola", "Cabeca", CENTRO, deforma=True)
    for n, (x, z, h, g, _) in TRACOS.items():
        a = math.radians(g)
        d = Vector((-math.sin(a), 0, math.cos(a)))
        pe = Vector((x, 0, z)) - d * h / 2
        osso("Traco" + n, "Cabeca", pe)
        for i in range(3):
            osso("Traco%s%d" % (n, i + 1), "Traco" + n if i == 0 else "Traco%s%d" % (n, i), pe + d * h * i / 3, pe + d * h * (i + 1) / 3, True)
    for l, s in (("D", 1), ("E", -1)):
        osso("Asa" + l, "Corpo", na_tela(OSSOS_ASA[0][2], s)[0])
        for n, pai, a, b in OSSOS_ASA:
            osso(n + l, pai + l, na_tela(a, s)[0], na_tela(b, s)[0], True)
    osso("Carta", "Root", (0, 0, 0), deforma=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
    a = arm.pose.bones["Aureola"]
    for k in ("sorriso", "arco", "cuia", "onda", "bico"):
        a[k] = 0.0
        a.id_properties_ui(k).update(min=-2.0, max=2.0, soft_min=-1.0, soft_max=1.0)
    for n in TRACOS:                             # o traco engorda quando vira outra coisa: pupila, anilha
        t = arm.pose.bones["Traco" + n]
        t["grosso"] = 1.0
        t.id_properties_ui("grosso").update(min=.2, max=4.0)
    arm.show_in_front = True
    arm.data.display_type = "STICK"
    return arm


def pesos_asa(p, l):
    """Peso de cada ponto pela distancia aos ossos, no desenho parado."""
    s = 1 if l == "D" else -1
    d = []
    for n, _, a, b in OSSOS_ASA:
        a, b = na_tela(a, s)[0], na_tela(b, s)[0]
        ab = b - a
        t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
        d.append(np.linalg.norm(p - a - t[:, None] * ab, axis=1))
    w = 1 / (np.array(d).T + .018) ** 3.2
    w /= w.sum(1, keepdims=True)
    w[w < .02] = 0
    return w / w.sum(1, keepdims=True)


def malha(nome, arm, verts, arestas=(), faces=(), pesos=None, raio=None, mat=()):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(map(float, v)) for v in verts], [tuple(map(int, a)) for a in arestas], [tuple(map(int, f)) for f in faces])
    ob = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(ob)
    ob.parent = arm
    me.attributes.new("rest", "FLOAT_VECTOR", "POINT").data.foreach_set("vector", np.asarray(verts, np.float32).ravel())
    me.attributes.new("raio", "FLOAT", "POINT").data.foreach_set("value", np.broadcast_to(np.float32(1 if raio is None else raio), len(verts)).astype(np.float32).copy())
    for m in mat:
        me.materials.append(m)
    for b, w in pesos.items():
        v = ob.vertex_groups.new(name=b)
        for i, x in enumerate(np.broadcast_to(w, len(verts))):
            if x > 0:
                v.add([i], float(x), "REPLACE")
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    return ob


def fio(n, base=0, fechado=False):
    return [(base + i, base + i + 1) for i in range(n - 1)] + ([(base + n - 1, base)] if fechado else [])


def reparte(p, passo=.03):
    """Pontos a cada passo, com os cantos exatos."""
    out = []
    for a, b in zip(p, np.roll(p, -1, 0)):
        n = max(1, int(round(np.linalg.norm(b - a) / passo)))
        out += [a + (b - a) * i / n for i in range(n)]
    return np.array(out)


def dentro(poly, p):
    x, y = p[:, 0], p[:, 1]
    r = np.zeros(len(p), bool)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        r ^= ((a[1] > y) != (b[1] > y)) & (x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
    return r


def sorte(n):
    x = np.sin(np.asarray(n, float) * 127.1 + 311.7) * 43758.5453
    return x - np.floor(x)


def ruido1(x, s):
    x = np.asarray(x, float)
    i = np.floor(x)
    f = x - i
    f = f * f * (3 - 2 * f)
    return sorte(i + s * 57) * (1 - f) + sorte(i + 1 + s * 57) * f


def riscos(poly, dens=.9):
    """Riscado cruzado do jogo (Shapes.scribble), no desenho parado: lista de (pontos, meia espessura)."""
    lo, hi = poly.min(0), poly.max(0)
    c, rad = (lo + hi) / 2, np.hypot(*(hi - lo)) / 2 + .05
    out = []
    for ang, gap, s in ((.8, .078, 2), (-.7, .088, 5)):
        gap *= dens
        ca, sa = math.cos(ang), math.sin(ang)
        cu, cv = c[0] * ca + c[1] * sa, -c[0] * sa + c[1] * ca
        for r in range(int((cv - rad) // gap), int((cv + rad) // gap) + 2):
            u = np.arange(cu - rad, cu + rad, .014)
            v = r * gap + (ruido1(u * 1.3 + 9, r + s * 31) - .5) * .09
            p = np.c_[u * ca - v * sa, u * sa + v * ca]
            ok = (ruido1(u * 1.5 + 40, r * 3 + s * 13) > .25) & dentro(poly, p)
            e = np.flatnonzero(np.diff(np.r_[0, ok.astype(int), 0]))
            for a, b in zip(e[::2], e[1::2]):
                if b - a > 3:
                    out.append((p[np.unique(np.r_[np.arange(a, b, 3), b - 1])], .0068 * (.75 + .6 * float(sorte(r + s * 9)))))
    return out


def monta():
    limpa()
    sc = bpy.context.scene
    ouro, creme, vazio = material("Ouro", OURO), material("Creme", CREME), material("Vazio", VAZIO)
    G, F = giz(), recheio()
    arm = esqueleto()
    tinta = dict(Tinta=ouro, Vazio=vazio)

    # aureola: aro de secao redonda, inclinado como no icone; mais grosso na frente, como o original
    n = 96
    a = np.arange(n) * math.tau / n
    c, s = math.cos(INCLINA), math.sin(INCLINA)
    aro = lambda x, y, z: np.c_[x, y * c - z * s, y * s + z * c] + np.array(CENTRO)
    x, y, zero = np.cos(a) * R, np.sin(a) * R, np.zeros(n)
    ob = malha("Aureola", arm, aro(x, y, zero), fio(n, 0, True), pesos={"Aureola": 1.0}, raio=1 - .16 * (np.sin(a) * .5 + .5))
    modificador(ob, G, Raio=.0415, Tremor=.0085, Folga=.05, Fundo=.32, Semente=1.0, **tinta)
    q = x / R
    formas = {"sorriso_n": aro(x, y, (q * q - .5) * .42), "sorriso_p": aro(x, y + (q * q - .5) * .42, zero),
              "arco": aro(x, np.where(y < 0, -y * .93, y), zero), "cuia": aro(x, np.where(y > 0, -y * .93, y), zero),
              "onda": aro(x, y, np.sin(a * 3) * .10), "bico": aro(x * (1 - .55 * np.clip(np.sin(a), 0, 1)), y * 1.15, zero)}
    ob.shape_key_add(name="Basis")
    for k, v in formas.items():
        sk = ob.shape_key_add(name=k)
        sk.slider_min, sk.slider_max = -2.0, 2.0
        for d, z in zip(sk.data, v):
            d.co = z
    for k in ("sorriso_n", "sorriso_p", "arco", "cuia", "onda", "bico"):
        dr = ob.data.shape_keys.key_blocks[k].driver_add("value").driver
        v = dr.variables.new()
        v.name = "v"
        v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["Aureola"]["%s"]' % k.split("_")[0]
        dr.expression = "v"
        if k.startswith("sorriso"):              # o sorriso sempre curva para cima na tela, com a aureola aberta ou de perfil
            t = dr.variables.new()
            t.name = "t"
            t.targets[0].id, t.targets[0].data_path = arm, 'pose.bones["Aureola"].rotation_euler[0]'
            dr.expression = "v*%s(t+%.4f)" % ("cos" if k.endswith("n") else "sin", INCLINA)

    for i, (nome, (cx, cz, h, g, r)) in enumerate(TRACOS.items()):
        t = np.linspace(-1, 1, 25)
        u = np.sign(t) * (1 - (1 - np.abs(t)) ** 1.6) * h / 2
        borda = np.clip((np.abs(u) - (h / 2 - r)) / r, 0, 1)
        d = np.array([-math.sin(math.radians(g)), 0, math.cos(math.radians(g))])
        p = np.array([cx, 0, cz]) + u[:, None] * d
        k = (u / h + .5) * 3 - .5                # posicao entre os meios dos tres ossos
        w = {"Traco%s%d" % (nome, j + 1): np.clip(1 - np.abs(np.clip(k, 0, 2) - j), 0, 1) for j in range(3)}
        ob = malha("Traco" + nome, arm, p, fio(25), pesos=w, raio=np.sqrt(1 - borda ** 2) * .97 + .03)
        m = modificador(ob, G, Raio=r, Tremor=.006, Folga=.035, Fundo=.05, Semente=20.0 + i * 5, **tinta)
        ident = next(k.identifier for k in G.interface.items_tree if k.item_type == "SOCKET" and k.in_out == "INPUT" and k.name == "Raio")
        dr = ob.driver_add('modifiers["%s"].properties.inputs.%s.value' % (m.name, ident)).driver
        v = dr.variables.new()
        v.name = "g"
        v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["Traco%s"]["grosso"]' % nome
        dr.expression = "%.4f*g" % r

    for l, s in (("D", 1), ("E", -1)):
        nomes = [o[0] + l for o in OSSOS_ASA]
        w = lambda p: dict(zip(nomes, pesos_asa(p, l).T))
        p = na_tela(reparte(ASA), s)
        for k, (raio, tremor, folga) in enumerate([(.0225, .012, .045), (.0115, .0205, 0.0)]):
            ob = malha("Asa%s%d" % (l, k + 1), arm, p, fio(len(p), 0, True), pesos=w(p))
            modificador(ob, G, Raio=raio, Tremor=tremor, Folga=folga, Fundo=.16, Semente=(40.0 if s > 0 else 60.0) + k * 7, **tinta)
        # recheio com pontos por dentro, para dobrar macio
        gx, gy = np.meshgrid(np.arange(-.05, .72, .05), np.arange(-.5, .38, .05))
        meio = np.c_[gx.ravel(), gy.ravel()]
        meio = meio[dentro(ASA, meio)]
        b = reparte(ASA)
        meio = meio[[np.min(np.hypot(*(b - m).T)) > .025 for m in meio]]
        todos = np.vstack([b, meio])
        v, _, f, *_ = geometry.delaunay_2d_cdt([Vector(q) for q in todos], fio(len(b), 0, True), [], 1, 1e-5)
        v = np.array([tuple(q) for q in v])
        f = [t for t in f if dentro(ASA, v[list(t)].mean(0)[None])[0]]
        q = na_tela(v, s)
        ob = malha("Asa%sFundo" % l, arm, q, faces=f, pesos=w(q), mat=[vazio])
        modificador(ob, F)
        vs, es, rs = [], [], []
        no_icone = na_tela(ASA)[:, [0, 2]] * [1, -1]             # o mesmo riscado do icone, espelhado na esquerda
        for linha, raio in riscos(no_icone):
            es += fio(len(linha), len(vs))
            vs += list(linha)
            rs += [raio / .0068] * len(linha)
        vs = np.array(vs)
        q = np.c_[vs[:, 0] * s, np.zeros(len(vs)), -vs[:, 1]]
        ob = malha("Asa%sRiscado" % l, arm, q, es, pesos=w(q), raio=rs)
        modificador(ob, G, Raio=.0068, Tremor=.004, Folga=0.0, Frente=-.008, Semente=80.0, **tinta)

    # carta de costas, so para situar o gesto; no jogo vale a carta de verdade
    cx, cz = .31, .44
    caixa = reparte(np.array([(-cx, -cz), (cx, -cz), (cx, cz), (-cx, cz)]), .04)
    tela3 = lambda p: np.c_[np.asarray(p)[:, 0], np.zeros(len(p)), np.asarray(p)[:, 1]]
    est = np.array([(math.sin(i * math.pi / 4) * (.17 if i % 2 == 0 else .05), math.cos(i * math.pi / 4) * (.21 if i % 2 == 0 else .055)) for i in range(8)])
    peso = {"Carta": 1.0}
    ob = malha("Carta1", arm, tela3(caixa), fio(len(caixa), 0, True), pesos=peso)
    modificador(ob, G, Raio=.018, Tremor=.012, Folga=.05, Fundo=.06, Semente=90.0, **tinta)
    e = reparte(est, .03)
    ob = malha("Carta2", arm, tela3(e), fio(len(e), 0, True), pesos=peso)
    modificador(ob, G, Raio=.015, Tremor=.006, Folga=.03, Fundo=.005, Frente=.004, Semente=95.0, **tinta)
    ob = malha("CartaFundo", arm, tela3([(-cx, -cz), (cx, -cz), (cx, cz), (-cx, cz)]), faces=[(0, 1, 2, 3)], pesos=peso, mat=[vazio])
    modificador(ob, F)
    vs, es = [], []
    for i in range(-7, 8):
        for sg in (1, -1):
            u = np.linspace(-.6, .6, 60)
            p = np.c_[u, sg * u * 1.15 + i * .125]
            p = p[(np.abs(p[:, 0]) < cx - .04) & (np.abs(p[:, 1]) < cz - .04)]
            if len(p) > 3:
                p = p[np.unique(np.r_[np.arange(0, len(p), 5), len(p) - 1])]
                es += fio(len(p), len(vs))
                vs += list(p)
    ob = malha("Carta3", arm, tela3(vs), es, pesos=peso)
    modificador(ob, G, Raio=.0055, Tremor=.004, Folga=0.0, Frente=-.008, Semente=97.0, **tinta)

    for n in ("Carta1", "Carta2", "Carta3", "CartaFundo"):       # guardada, ela some por inteiro
        dr = bpy.data.objects[n].driver_add("hide_render").driver
        v = dr.variables.new()
        v.name = "s"
        v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["Carta"].scale[0]'
        dr.expression = "s < .03"

    # camera e saida
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    bpy.context.collection.objects.link(cam)
    cam.location, cam.rotation_euler = (0, -DIST, .27), (math.pi / 2, 0, 0)      # o icone fica um pouco abaixo do meio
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
    arm.pose.bones["Carta"].scale = (0, 0, 0)
    return arm


if __name__ in ("__main__", "corpo_anjo"):
    monta()
    print("CORPO", len(bpy.data.objects), "objetos,", len(bpy.data.objects["Anjo"].data.bones), "ossos")
