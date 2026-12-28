"""Corpo da Besta dentro do Blender: olhos, boca e a terceira figura (chifres, orelhas ou garras), com o mesmo giz do Anjo e do Mosqueteiro.
Roda no Blender aberto, pelo Blender MCP, em cena propria (casa.py): nada do arquivo que esta aberto e tocado.

Unidades do icone vezes K: x para a direita, z para cima, centro do rosto em (0, 0, 0); quem ve esta em -y.
Osso de controle alinhado a tela: X = direita, Y = cima, Z = para quem ve; giro Z + = anti-horario.
A terceira figura e um par: osso 0 na raiz e os outros ate a ponta (ou um por garra); anima.py grava a pose de cada um."""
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
FPS, LADO, UNID, DIST = 60, 960, 200.0, 9.0
K = .95                                              # do icone para o tamanho no jogo (Enemy.ICON)
OLHO = (.62, -.42)                                   # centro do olho direito, no icone (y para baixo)
PRESAS = "min(1, max(0, (v - .38) / .42))"          # so nascem com a boca ja aberta
BOCA_FORMAS = ("abre", "fecha", "triste", "bico", "largo", "cheia")
OLHO_FORMAS = ("fecha", "feliz", "arregala", "bravo", "triste")


# ---------- boca: borda de cima e borda de baixo como funcoes de x, no icone ----------
W = .82
arco = lambda x, e=1.0: np.clip(1 - (np.asarray(x, float) / W) ** 2, 0, 1) ** e
dente = lambda x, c, m: np.clip(1 - np.abs(np.abs(x) - c) / m, 0, 1)
cima = lambda x: .12 + .30 * arco(x)
baixo = lambda x: np.interp(x, [-W, -.55, -.45, 0, .45, .55, W], [.12, .86, .5, .62, .5, .86, .12])


def forma_boca(k, x):
    """(x novo, borda de cima, borda de baixo) de cada expressao."""
    a, c, b = arco(x), cima(x), baixo(x)
    if k == "abre":                                  # bocarra: o buraco e liso; os dentes sao desenhados dentro dele (dentes)
        return x * 1.04, .16 - .34 * arco(x, .75), .16 + 1.06 * arco(x, .56)
    if k == "fecha":                                 # labios juntos, so as pontas das presas aparecem
        return x * .96, c + .02, c + .02 + .075 * arco(x, .5) + .17 * dente(x, .52, .09)
    if k == "triste":
        return x * .80, .62 - .26 * a, .62 - .26 * a + (b - c) * .62
    if k == "bico":
        return x * .30, .47 - .20 * arco(x, .5), .47 + .22 * arco(x, .5)
    if k == "largo":                                 # sorriso de orelha a orelha
        return x * 1.16, c - .20 * (x / W) ** 4 + .05 * a, b - .20 * (x / W) ** 4 + .10 * a
    if k == "cheia":                                 # bochecha cheia: um bolo fechado
        return x * .92, .42 - .24 * arco(x, .5), .42 + .40 * arco(x, .5)


def molda_boca(k, p):
    x = np.clip(p[:, 0], -W, W)
    c, b = cima(x), baixo(x)
    v = np.where(b - c > 1e-4, (p[:, 1] - c) / np.maximum(b - c, 1e-4), 0)
    x2, c2, b2 = forma_boca(k, x)
    return np.c_[x2, c2 + (b2 - c2) * v]


def desmolda(k, q):
    """O caminho de volta: do desenho da expressao para o ponto da boca parada que vai parar ali."""
    g = np.linspace(-W, W, 2001)
    x = np.interp(q[:, 0], forma_boca(k, g)[0], g)
    _, c2, b2 = forma_boca(k, x)
    v = np.clip((q[:, 1] - c2) / np.maximum(b2 - c2, 1e-4), 0, 1)
    return np.c_[x, cima(x) + (baixo(x) - cima(x)) * v]


def dentes():
    """As quatro presas da bocarra: (contorno, raiz na gengiva), no desenho da boca toda aberta."""
    out = []
    for cx, larga, alto in ((-.47, .30, .56), (.47, .30, .56), (-.25, .21, -.33), (.25, .21, -.33)):
        x = np.linspace(cx - larga / 2, cx + larga / 2, 7)
        gengiva = np.interp(x, np.linspace(-W, W, 801) * 1.04, forma_boca("abre", np.linspace(-W, W, 801))[1 if alto > 0 else 2])
        raiz = np.c_[x, gengiva]
        ponta = np.array([cx * (.94 if alto > 0 else 1), gengiva[3] + alto])
        barriga = lambda a, l: (a + ponta) / 2 + [l * larga * .09, 0]
        lado = lambda a, l: np.array([(1 - u) ** 2 * a + 2 * u * (1 - u) * barriga(a, l) + u * u * ponta for u in np.linspace(0, 1, 8)[1:]])
        c = np.vstack([raiz, lado(raiz[-1], 1), lado(raiz[0], -1)[::-1][1:]])
        out.append((c, np.c_[np.clip(c[:, 0], x[0], x[-1]), np.interp(c[:, 0], x, gengiva)]))
    return out


def contorno_boca(passo=.018):
    def linha(f, nos):
        x = np.unique(np.r_[np.linspace(-W, W, 1200), nos])
        p = np.c_[x, f(x)]
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
        k = np.linspace(0, s[-1], int(s[-1] / passo))
        k = np.unique(np.r_[k, np.interp(nos, x, s)])
        return np.c_[np.interp(k, s, x), f(np.interp(k, s, x))]
    return np.vstack([linha(cima, [-W, W]), linha(baixo, [-W, -.55, -.45, .45, .55, W])[::-1][1:-1]])


# ---------- olho direito, em volta do proprio centro ----------
ANG = math.radians(.62 * 180 / math.pi)              # inclinacao da folha no icone


def gira(p, a):
    return np.c_[p[:, 0] * math.cos(a) - p[:, 1] * math.sin(a), p[:, 0] * math.sin(a) + p[:, 1] * math.cos(a)]


def folha(n=22, l=.62, w=.42):
    t = np.arange(n + 1) / n
    c = np.c_[(t - .5) * l, -np.sin(np.pi * t) * w * .42]
    t = t[::-1][1:-1]
    return np.vstack([c, np.c_[(t - .5) * l, np.sin(np.pi * t) * w * .58]])


def forma_olho(k, p):
    """p na folha deitada (a = comprida, b = alta); devolve no icone, ja inclinado, olho DIREITO (canto de fora para cima)."""
    a, b = p[:, 0], p[:, 1]
    cedo = 1 - (2 * a / .62) ** 2                    # 1 no meio, 0 nos cantos
    if k == "base":
        return gira(p, -ANG)
    if k == "fecha":
        return gira(np.c_[a, b * .10 + .06 * cedo], -ANG * .75)
    if k == "feliz":
        return gira(np.c_[a * 1.02, b * .12 - .19 * cedo + .07], -ANG * .12)
    if k == "arregala":
        onde = b / np.maximum(1e-3, .42 * np.where(b < 0, .42, .58) * np.sin(np.pi * np.clip(a / .62 + .5, 0, 1)))
        return gira(np.c_[a * .86, np.clip(onde, -1, 1) * .30 * np.sqrt(np.clip(cedo, 0, 1)) - .02], -ANG * .9)
    if k == "bravo":                                 # palpebra de cima cai reta
        return gira(np.c_[a * 1.06, np.where(b < 0, b * .06, b * .82)], -ANG * .95)
    if k == "triste":
        return gira(np.c_[a * .95, b * .72], ANG * .72)


# ---------- terceira figura: um par igual, desenhado do lado DIREITO (icone, y para baixo) e espelhado no esquerdo ----------
NOMES = ("Chifres", "Orelhas", "Garras")
QUAL = "Chifres"


def suave(p, n=30):
    """Catmull-Rom pelos pontos dados."""
    p = np.asarray(p, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    q = []
    for a, b, c, d in zip(p[:-3], p[1:-2], p[2:-1], p[3:]):
        u = np.linspace(0, 1, n, endpoint=False)[:, None]
        q.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3))
    return np.vstack(q + [p[-2:-1]])


CHIFRE = [(.36, -.88), (.60, -.97), (.83, -1.15), (.92, -1.42), (.80, -1.74)]          # linha do meio, da raiz a ponta
# nos dos ossos: a raiz e as juntas ate a ponta; nas garras, a palma e os tres dedos
NOS = {"Chifres": [CHIFRE[0], CHIFRE[2], CHIFRE[3], CHIFRE[4]], "Orelhas": [(.84, -.84), (.97, -1.06), (1.08, -1.28), (1.18, -1.50)],
       "Garras": [(1.32, .46), (1.08, .32), (1.32, .22), (1.56, .32)]}


def lamina(q, w, afina=.72, redonda=.05):
    """Contorno de uma peca curva e pontuda em volta da linha do meio q; w = meia largura na raiz."""
    q = suave(q)
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
    s /= s[-1]
    d = np.gradient(q, axis=0)
    nrm = np.c_[-d[:, 1], d[:, 0]] / np.hypot(d[:, 0], d[:, 1])[:, None]
    w = w * (1 - s) ** afina
    a = np.linspace(-np.pi / 2, np.pi / 2, 9)[1:-1]
    t = d[0] / np.hypot(*d[0])
    raiz = np.array([q[0] + nrm[0] * w[0] * -np.sin(x) - t * redonda * np.cos(x) for x in a])
    return np.vstack([q + nrm * w[:, None], (q - nrm * w[:, None])[::-1][1:], raiz[::-1]])


def desenho():
    """Contornos fechados da peca direita: [(contorno, osso ou None para pesar ao longo dela, y)]."""
    if QUAL == "Chifres":
        return [(lamina(CHIFRE, .155), None, .06)]
    if QUAL == "Orelhas":                            # de lobo: larga, aba de fora rasgada
        fora = np.vstack([suave([(1.10, -.76), (1.23, -.92), (1.29, -1.10)]), suave([(1.17, -1.15), (1.29, -1.24), (1.31, -1.40), (1.25, -1.64)])])
        dentro_ = suave([(1.25, -1.64), (.98, -1.45), (.72, -1.20), (.54, -.94)])
        pe = suave([(.54, -.94), (.80, -.81), (1.10, -.76)])
        return [(np.vstack([fora[:-1], dentro_[:-1], pe[:-1]]), None, .06)]
    # pata erguida: palma redonda, tres dedos gordos e uma garra curva saindo de cada um
    cx, cy = NOS["Garras"][0]
    out = []
    for j, (dx, y, alto) in enumerate(((-.235, -.14, .36), (0, -.24, .42), (.235, -.14, .36))):
        x, y = cx + dx * 1.04, cy + y
        out.append((lamina([(x, y), (x + dx * .25 + .035, y - alto * .5), (x + dx * .30 - .035, y - alto)], .092, .62), j + 1, -.24))
    lobo = lambda x, y, de, ate: [(x + .125 * np.cos(u), y - .125 * np.sin(u)) for u in np.radians(np.linspace(de, ate, 10))]
    p = lobo(cx - .225, cy - .09, 173, 26) + lobo(cx, cy - .19, 202, -22) + lobo(cx + .225, cy - .09, 154, 7)
    p += [(cx + .345 * np.cos(u), cy - .03 + .33 * np.sin(u)) for u in np.linspace(.12, np.pi - .12, 17)]
    out.append((np.array(p), 0, -.30))
    return out


def pesos_ter(lado):
    n = np.array(NOS[QUAL], float)

    def f(p):
        p = np.abs(p * [1, 0]) + p * [0, 1]                       # vale para os dois lados
        seg, s = np.diff(n, axis=0), np.r_[0, np.cumsum(np.hypot(*np.diff(n, axis=0).T))]
        cand = []
        for a, d, s0 in zip(n[:-1], seg, s):
            u = np.clip(((p - a) @ d) / (d @ d), 0, 1)
            cand.append((np.hypot(*(p - a - u[:, None] * d).T), s0 + u * np.hypot(*d)))
        dist, pos = np.array([c[0] for c in cand]), np.array([c[1] for c in cand])
        i = np.interp(pos[np.argmin(dist, 0), np.arange(len(p))], s, np.arange(len(n)))
        i = np.clip(i - .15, 0, len(n) - 1)
        return {"%s%d" % (lado, j): np.clip(1 - np.abs(i - j), 0, 1) for j in range(len(n))}
    return f


def no_icone(p, y=0.0, curvo=.10):
    """Do icone (y para baixo) para a cena; o rosto e um pouco abaulado, para ter lado quando vira."""
    p = np.atleast_2d(np.asarray(p, float))
    return np.c_[p[:, 0] * K, y + curvo * p[:, 0] ** 2, -p[:, 1] * K]


def esqueleto(col):
    arm = bpy.data.objects.new("Besta", bpy.data.armatures.new("Besta"))
    col.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    E = arm.data.edit_bones

    def osso(nome, pai, x, z, deforma=False, y=0.0):
        o = E.new(nome)
        o.head, o.tail = Vector((x, y, z)), Vector((x, y, z + .16))
        o.align_roll(Vector((0, -1, 0)))
        o.use_deform = deforma
        if pai:
            o.parent = E[pai]
    osso("Root", None, 0, -.80)
    osso("Corpo", "Root", 0, 0)
    osso("Olhos", "Corpo", 0, -OLHO[1] * K)
    for l, s in (("E", -1), ("D", 1)):
        osso("Olho" + l, "Olhos", OLHO[0] * s * K, -OLHO[1] * K, True)
    osso("Boca", "Corpo", 0, -.42 * K)
    osso("Labio", "Boca", 0, -.42 * K, True)
    osso("Ter", "Corpo", 0, 0)
    n = NOS[QUAL]
    for l, s in (("E", -1), ("D", 1)):
        for j, (x, y) in enumerate(n):
            osso("%s%d" % (l, j), "Ter" if j == 0 else l + "0" if QUAL == "Garras" else "%s%d" % (l, j - 1), x * s * K, -y * K, True)
    for i in (1, 2, 3):
        osso("Carta%d" % i, "Root", 0, 0, True)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"

    def prop(b, k, v):
        arm.pose.bones[b][k] = v
        arm.pose.bones[b].id_properties_ui(k).update(min=-4000.0, max=4000.0)
    for l in "ED":
        for k in OLHO_FORMAS:
            prop("Olho" + l, k, 0.0)
    for k in BOCA_FORMAS:
        prop("Labio", k, 0.0)
    for k, v in PADRAO.items():
        prop("Ter", k, v)
    for i in (1, 2, 3):
        prop("Carta%d" % i, "frente", 0.0)
    arm.show_in_front = True
    arm.data.display_type = "STICK"
    return arm


# canais da terceira figura, um valor por lado (E = esquerda da tela): x = para fora, z = para cima (icone), gira = a ponta vai para fora (graus),
# s = tamanho, sz = comprimento, dobra = curva ao longo dela (graus, para fora), abre = garras separadas, d1..d3 = cada garra encolhida (0 a 1)
CANAIS = {"x": 0.0, "z": 0.0, "gira": 0.0, "s": 1.0, "sz": 1.0, "dobra": 0.0, "abre": 0.0, "d1": 0.0, "d2": 0.0, "d3": 0.0}
PADRAO = {k + l: v for k, v in CANAIS.items() for l in "ED"}


def monta(qual="Chifres"):
    """Na cena do momento, sem apagar nada do que ja existe no arquivo."""
    global QUAL
    QUAL = qual
    sc = bpy.context.scene
    col = sc.collection
    tinta_, vazio = J.material("BtRubro", RUBRO), J.material("BtVazio", VAZIO)
    G, F = J.giz(), J.recheio()
    arm = esqueleto(col)
    tinta = dict(Tinta=tinta_, Vazio=vazio)

    def malha(*a, **k):
        ob = J.malha(*a, **k)
        for c in list(ob.users_collection):
            c.objects.unlink(ob)
        col.objects.link(ob)
        return ob

    def aciona(alvo, prop, osso, caminho, expr="v", i=-1):
        dr = (alvo.driver_add(prop) if i < 0 else alvo.driver_add(prop, i)).driver
        v = dr.variables.new()
        v.name = "v"
        v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["%s"]%s' % (osso, caminho)
        dr.expression = expr

    def dentro_de(c, passo=.06, folga=.022):
        lo, hi = c.min(0), c.max(0)
        gx, gy = np.meshgrid(np.arange(lo[0], hi[0], passo), np.arange(lo[1], hi[1], passo))
        m = np.c_[gx.ravel(), gy.ravel()]
        m = m[J.dentro(c, m)]
        m = np.array([q for q in m if np.min(np.hypot(*(c - q).T)) > folga]).reshape(-1, 2)
        v, _, f, *_ = geometry.delaunay_2d_cdt([Vector(q) for q in np.vstack([c, m])], J.fio(len(c), 0, True), [], 1, 1e-5)
        v = np.array([tuple(q) for q in v])
        return v, [t for t in f if J.dentro(c, v[list(t)].mean(0)[None])[0]]

    def peca(nome, c, lugar, w, seed, fundo, formas=None, risca=True, cheio=False, raio=(.0215, .011), tremor=(.010, .017), folga=.04, dens=.9, passo=.06, dono=None):
        """Contorno dobrado, fundo e riscado de uma peca; formas = {nome: funcao(p) no icone}."""
        obs, aberta = [], None

        def poe(sufixo, pts, arestas=(), faces=(), r=None, mat=()):
            ob = malha("Bt" + nome + sufixo, arm, lugar(pts, "base"), arestas, faces, pesos=w(pts) if callable(w) else {w: 1.0}, raio=r, mat=mat)
            obs.append((ob, pts))
            return ob
        for k in range(2):
            J.modificador(poe(str(k + 1), c, J.fio(len(c), 0, True)), G, Raio=raio[k], Tremor=tremor[k], Folga=folga if k == 0 else 0.0, Fundo=fundo, Semente=seed + k * 7.0, **tinta)
        v, f = dentro_de(c, passo)
        J.modificador(poe("Fundo", v, faces=f, mat=[tinta_ if cheio else vazio]), F)
        if risca:
            vs, es, rs = [], [], []
            for linha, r in J.riscos(c, dens):
                es += J.fio(len(linha), len(vs))
                vs += list(linha)
                rs += [r / .0068] * len(linha)
            J.modificador(poe("Risco", np.array(vs), es, r=rs), G, Raio=.0064, Tremor=.004, Folga=0.0, Frente=-.008, Semente=seed + 40.0, **tinta)
        if nome == "Boca":                           # aberta, o riscado e outro, desenhado ja no buraco: um some quando o outro aparece
            vs, es, rs = [], [], []
            for linha, r in J.riscos(molda_boca("abre", c), .95):
                es += J.fio(len(linha), len(vs))
                vs += list(linha)
                rs += [r / .0068] * len(linha)
            aberta = ob = poe("RiscoAberta", desmolda("abre", np.array(vs)), es, r=rs)
            J.modificador(ob, G, Raio=.0064, Tremor=.004, Folga=0.0, Frente=-.008, Semente=seed + 60.0, **tinta)
            for o, expr in ((ob, "min(1,max(0,(v-.12)/.45))"), (obs[-2][0], "min(1,max(0,(.52-v)/.42))*(1-.45*min(1,max(0,b)))")):      # um afina enquanto o outro engrossa
                m = o.modifiers[G.name]
                ident = next(k.identifier for k in G.interface.items_tree if k.item_type == "SOCKET" and k.name == "Raio")
                dr = getattr(m.properties.inputs, ident).driver_add("value").driver
                for n, q in (("v", "abre"), ("b", "bico")):
                    x = dr.variables.new()
                    x.name = n
                    x.targets[0].id, x.targets[0].data_path = arm, 'pose.bones["Labio"]["%s"]' % q
                dr.expression = ".0064*" + expr
            aciona(ob, "hide_render", "Labio", '["abre"]', "v<.13")
            aciona(obs[-2][0], "hide_render", "Labio", '["abre"]', "v>.51")
        for ob, pts in obs if formas else ():
            ob.shape_key_add(name="Basis")
            for k in formas:
                sk = ob.shape_key_add(name=k)
                sk.slider_min, sk.slider_max = -1.0, 2.0
                for d, z in zip(sk.data, lugar(pts, k)):
                    d.co = z
                aciona(sk, "value", dono or w, '["%s"]' % k, "v")
        return obs

    def lugar_boca(p, k):
        return no_icone(p if k == "base" else molda_boca(k, p), -.05)
    peca("Boca", contorno_boca(), lugar_boca, "Labio", 3.0, .05, BOCA_FORMAS, dens=.80, passo=.045)
    # presas da bocarra: crescem da gengiva para dentro do buraco, na frente do riscado
    for n, (d, raiz) in enumerate(dentes()):
        solto = [ob for ob, _ in peca("Presa%d" % (n + 1), J.reparte(d, .03), lambda p, k: no_icone(desmolda("abre", p), -.085), "Labio", 50.0 + 3 * n, .02, risca=False, raio=(.018, .009), tremor=(.005, .009), folga=.018, passo=.04)]
        for ob in solto:
            q = np.array([(v.co.x / K, -v.co.z / K) for v in ob.data.vertices])
            aberto = molda_boca("abre", q)
            m = np.argmin(np.hypot(aberto[:, None, 0] - d[None, :, 0], aberto[:, None, 1] - d[None, :, 1]), 1)
            ob.shape_key_add(name="Basis")
            for k in BOCA_FORMAS:
                sk = ob.shape_key_add(name=k)
                sk.slider_min, sk.slider_max = -1.0, 2.0
                for a, z in zip(sk.data, no_icone(molda_boca(k, q), -.085)):
                    a.co = z
                aciona(sk, "value", "Labio", '["%s"]' % k)
            sk = ob.shape_key_add(name="guarda")
            for a, z, base in zip(sk.data, raiz[m] - aberto, ob.data.vertices):
                a.co = base.co + Vector((z[0] * K, 0, -z[1] * K))
            aciona(sk, "value", "Labio", '["abre"]', "(1-" + PRESAS + ")*min(1,max(0,v))")
            aciona(ob, "hide_render", "Labio", '["abre"]', "v<.42")
    for l, s in (("E", -1), ("D", 1)):
        def lugar_olho(p, k, s=s):
            return no_icone(forma_olho(k, p) * [s, 1] + [OLHO[0] * s, OLHO[1]])
        peca("Olho" + l, J.reparte(folha(), .02), lugar_olho, "Olho" + l, 20.0 if s > 0 else 25.0, .05, OLHO_FORMAS, tremor=(.007, .012), passo=.05)
    # terceira figura: chifres e orelhas nascem atras dos olhos; as garras ficam na frente de tudo
    for l, s in (("E", -1), ("D", 1)):
        for j, (c, osso_, fundo_y) in enumerate(desenho()):
            peca("Ter%s%d" % (l, j), J.reparte(c, .024) * [s, 1], lambda p, k, y=fundo_y: no_icone(p, y), pesos_ter(l) if osso_ is None else "%s%d" % (l, osso_), 40.0 + 3 * (l == "E") + 5 * j, .05,
                 raio=(.0205, .0105), tremor=(.007, .012), folga=.05, passo=.045, dens=.80)

    # tres cartas: costas (a mesma do Anjo) e frente com tres losangos, que so aparece quando a carta e revelada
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
    for i in (1, 2, 3):
        o = "Carta%d" % i
        w = {o: 1.0}
        pecas = [(malha("Bt%sBorda" % o, arm, plano(caixa), J.fio(len(caixa), 0, True), pesos=w), dict(Raio=.018, Tremor=.012, Folga=.07, Fundo=.03, Semente=90.0 + i), "s<.03"),
                 (malha("Bt%sEstrela" % o, arm, plano(est), J.fio(len(est), 0, True), pesos=w), dict(Raio=.015, Tremor=.006, Folga=.03, Fundo=.005, Frente=.004, Semente=95.0 + i), "s<.03 or f>.5"),
                 (malha("Bt%sTrama" % o, arm, plano(vs), es, pesos=w), dict(Raio=.0055, Tremor=.004, Folga=0.0, Frente=-.008, Semente=97.0 + i), "s<.03 or f>.5")]
        for j, z in enumerate((-.25, 0, .25)):
            lo = J.reparte(np.array([(0, z - .10), (.075, z), (0, z + .10), (-.075, z)]), .02)
            pecas.append((malha("Bt%sLosango%d" % (o, j), arm, plano(lo), J.fio(len(lo), 0, True), pesos=w), dict(Raio=.020, Tremor=.004, Folga=0.0, Semente=70.0 + i + j), "s<.03 or f<.5"))
        fundo = malha("Bt%sFundo" % o, arm, plano(canto), faces=[(0, 1, 2, 3)], pesos=w, mat=[vazio])
        J.modificador(fundo, F)
        for ob, op, expr in pecas + [(fundo, None, "s<.03")]:
            if op:
                J.modificador(ob, G, **op, **tinta)
            dr = ob.driver_add("hide_render").driver
            for n, c in (("s", ".scale[0]"), ("f", '["frente"]')):
                v = dr.variables.new()
                v.name = n
                v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["%s"]%s' % (o, c)
            dr.expression = expr
        arm.pose.bones[o].scale = (0, 0, 0)
    cam = bpy.data.objects.new("BtCamera", bpy.data.cameras.new("BtCamera"))
    col.objects.link(cam)
    cam.location, cam.rotation_euler = (0, -DIST, 0), (math.pi / 2, 0, 0)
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
    return arm
