"""Corpo da Besta dentro do Blender: olhos, boca e a sobrancelha (tres opcoes), com o mesmo giz do Anjo e do Mosqueteiro.
Roda no Blender aberto, pelo Blender MCP, em cena propria (casa.py): nada do arquivo que esta aberto e tocado.

Unidades do icone vezes K: x para a direita, z para cima, centro do rosto em (0, 0, 0); quem ve esta em -y.
Osso de controle alinhado a tela: X = direita, Y = cima, Z = para quem ve; giro Z + = anti-horario.
A sobrancelha nasce reta, deitada; anima.py calcula a curva e grava a pose de cada pedaco dela."""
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


# ---------- sobrancelha: reta, u = ao longo dela (da esquerda para a direita da tela), h = para cima ----------
# linha do meio de cada opcao no rosto: lado e altura (y para CIMA, icone), do meio do rosto para fora
LINHAS = {"Monocelha": [(0, .47), (.12, .52), (.30, .66), (.52, .81), (.76, .92), (1.0, .98)],
          "Par": [(.21, .56), (.34, .67), (.52, .81), (.74, .93), (1.0, 1.02)],
          "Uma so": [(.21, .64), (.36, .83), (.56, .97), (.78, .99), (1.02, .86)]}
# (lado: M = os dois, E, D), pedacos
TIRAS = {"Monocelha": [("M", 13)], "Par": [("E", 7), ("D", 7)], "Uma so": [("D", 7)]}
QUAL = "Monocelha"


def suave(p, n=40):
    """Catmull-Rom pelos pontos dados."""
    p = np.asarray(p, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    q = []
    for a, b, c, d in zip(p[:-3], p[1:-2], p[2:-1], p[3:]):
        u = np.linspace(0, 1, n, endpoint=False)[:, None]
        q.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3))
    return np.vstack(q + [p[-2:-1]])


def linha(lado):
    """Linha do meio no repouso, da esquerda para a direita, e o comprimento andado em cada ponto."""
    q = suave(LINHAS[QUAL])
    if lado == "M":
        q = np.vstack([(q * [-1, 1])[::-1][:-1], q])
    elif lado == "E":
        q = (q * [-1, 1])[::-1]
    return q, np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]


def juntas(lado, n):
    q, s = linha(lado)
    k = np.linspace(0, s[-1], n)
    return k, np.c_[np.interp(k, s, q[:, 0]), np.interp(k, s, q[:, 1])]


def tufos(L, dentro, fora, quantos, alto, tomba, comeca=0.0, primeiro=.80):
    """Metade direita: borda de baixo lisa, borda de cima em tufos de pelo penteados para fora, ponta afiada. u vai de 0 (dentro) a L."""
    meia = lambda u: np.interp(u / L, [0, .25, .6, 1], [dentro, dentro * 1.02, (dentro + fora) / 1.9, fora])
    vale = np.linspace(comeca, L * .80, quantos + 1)
    cima_ = []
    curva = lambda a, m, b, n: [(1 - t) ** 2 * a + 2 * t * (1 - t) * m + t * t * b for t in np.linspace(0, 1, n)[:-1]]
    for i, (a, b) in enumerate(zip(vale[:-1], vale[1:])):
        va, vb = np.array([a, meia(a)]), np.array([b, meia(b)])
        h = alto * [primeiro, 1.0, .92, .80, .66][min(i, 4)]
        bico = np.array([b + tomba * h, meia(b) + h])
        cima_ += curva(va, np.array([a + (b - a) * .55, meia(a) + h * .22]), bico, 7)
        cima_ += curva(bico, np.array([b + tomba * h * .25, meia(b) + h * .30]), vb, 5)
    p = np.array([vale[-1], meia(vale[-1])])
    ponta = np.array([L * 1.05, .015])
    cima_ += curva(p, np.array([L * .92, meia(L * .92) + .012]), ponta, 6) + [ponta]
    return np.array(cima_), meia


def tira(lado):
    """Contorno fechado da tira reta deste lado."""
    L = linha(lado)[1][-1]
    if lado == "M":
        c, meia = tufos(L / 2, .088, .050, 4, .125, .60, .05, .62)
        c = np.vstack([[[0, .070]], c])
        u = np.linspace(L / 2 * .97, 0, 24)
        baixo_ = np.c_[u, -meia(u) - .045 * np.clip(1 - u / .16, 0, 1)]
        m = np.vstack([c, baixo_])
        esq = (m * [-1, 1])[::-1][1:-1]
        return np.vstack([m, esq]) + [L / 2, 0]
    alto, dentro, n = (.135, .088, 3) if QUAL == "Par" else (.150, .112, 4)
    c, meia = tufos(L, dentro, .046, n, alto, .55, .03)
    u = np.linspace(L * .97, .045, 18)
    raiz = np.array([(.0, -dentro * .55), (-.035, -.01), (-.005, dentro * .62)])
    m = np.vstack([c, np.c_[u, -meia(u)], raiz])
    return m if lado == "D" else (m * [-1, 1])[::-1] + [L, 0]


def erica(lado, p):
    """Pelo em pe: os tufos crescem e abrem."""
    L = linha(lado)[1][-1]
    d = p[:, 0] - (L / 2 if lado == "M" else 0 if lado == "D" else L)
    a, s = np.abs(d), np.sign(d) if lado == "M" else (1 if lado == "D" else -1)
    m = L / 2 if lado == "M" else L
    base = np.interp(a / m, [0, .25, .6, 1], [.088, .09, .072, .048])
    sobe = np.clip(p[:, 1] - base, 0, None)
    meio = .35 + .65 * np.clip(a / .42, 0, 1) if lado == "M" else 1.0      # os do meio crescem menos: com a testa franzida eles se encontrariam
    return np.c_[p[:, 0] - s * sobe * .30 * (meio if lado != "M" else (meio - .35) / .65), p[:, 1] + sobe * .95 * meio]


def pesos_tira(lado, n):
    k = juntas(lado, n)[0]

    def f(p):
        i = np.interp(p[:, 0], k, np.arange(n))
        return {"%s%d" % (lado, j + 1): np.clip(1 - np.abs(i - j), 0, 1) for j in range(n)}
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
    osso("Sob", "Corpo", 0, PIVO * K)                # gira em volta do proprio meio, para poder sair voando
    for lado, n in TIRAS[QUAL]:
        for j, u in enumerate(juntas(lado, n)[0]):
            osso("%s%d" % (lado, j + 1), "Sob", u * K, 0, True)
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
        prop("Sob", k, v)
    for i in (1, 2, 3):
        prop("Carta%d" % i, "frente", 0.0)
    arm.show_in_front = True
    arm.data.display_type = "STICK"
    return arm


# canais da sobrancelha, um valor por lado do rosto (E = esquerda da tela): alta = sobe (icone), tilt = ponta de fora sobe (raiva, +) ou a de
# dentro (tristeza, -), arco = curva para cima, grossa = espessura; erica = pelo em pe
PADRAO = {"altaE": 0.0, "altaD": 0.0, "tiltE": 0.0, "tiltD": 0.0, "arcoE": 0.0, "arcoD": 0.0, "grossaE": 1.0, "grossaD": 1.0, "erica": 0.0, "onda": 0.0, "fase": 0.0}
PIVO = .72
# no que ela se transforma (gestos): metade direita da linha do meio, do meio do rosto para fora; o peso de cada uma e um canal
FORMAS = {"asas": [(0, .66), (.20, .86), (.46, 1.00), (.78, .92), (1.10, .70)],                 # gaivota
          "taca": [(0, .60), (.24, .58), (.52, .66), (.70, .92), (.72, 1.24), (.62, 1.52)],      # chifres, bracos erguidos
          "fisga": [(0, 1.50), (.20, 1.24), (.46, .92), (.74, .68), (1.0, .54)],                 # estilingue puxado para cima
          "prancha": [(0, .72), (.35, .72), (.70, .72), (1.08, .72)],                            # reta, gangorra
          "pinca": [(0, 1.02), (.34, 1.00), (.62, .80), (.70, .50), (.50, .26)],                 # garra fechando para baixo
          "lagarta": [(0, 1.10), (.14, 1.00), (.27, .78), (.40, .62), (.58, .60)]}               # encolhida para dar o passo
PADRAO.update({k: 0.0 for k in FORMAS})


def monta(qual="Monocelha", cheia=True):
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
    # sobrancelha na frente dos olhos, com margem escura para poder cair sobre eles
    reta = lambda p: np.c_[p[:, 0] * K, np.zeros(len(p)), p[:, 1] * K]
    for lado, n in TIRAS[qual]:
        peca("Sob" + lado, J.reparte(tira(lado), .024), lambda p, k, lado=lado: reta(p if k == "base" else erica(lado, p)), pesos_tira(lado, n), 40.0 + 3 * (lado == "E"), .10,
             ("erica",), risca=not cheia, cheio=cheia, raio=(.017, .009), tremor=(.006, .010), folga=.092, passo=.04, dens=.7, dono="Sob")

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
