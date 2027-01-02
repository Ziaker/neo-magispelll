"""Os gestos do Glacial, no Blender aberto (Blender MCP) e com o Motion Lens nas tres pontas:
  fazer      o esticao do voo e o amasso das batidas de cada gesto saem de motion_lens_parts.squash_stretch, com as batidas marcadas em gestos/
  auditar    lente(): analise geral, principios (com o contrato do gesto), squash e golpe
  melhorar   conserta(): cada conserto que a ferramenta propoe e testado numa copia e so fica se melhorar sem mexer nas batidas

Chaves a mao em gestos/. Por cima: respiracao no corpo, e o nariz e os carvoes seguem o rosto como molas.
Canais: corpo olhoE olhoD olhos nariz carvao1..4 carvoes carta1 + x z y gira vira tomba dobra espelha s sx sz e as formas. y + vem para quem ve; gira + e horario."""
import json
import math
import os
import runpy

import bpy
import numpy as np
from mathutils import Matrix

import corpo as C

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = __import__("tempfile").gettempdir().replace("\\", "/") + "/glac"
FPS, GRAU, DIST = C.FPS, math.pi / 180, C.DIST
CHEGA = {"": None, "lin": "LINEAR", "salto": "CONSTANT", "passa": "BACK", "sai": (.22, .68, 0), "vai": (.42, .42, 0), "lento": (.42, .42, 0), "entra": (.55, .20, 1.9), "corre": (.33, .10, 3.0), "cai": (.46, .30, 1.35), "volta": (.30, .60, 0)}
LUGAR = {"x": ("location", 0, 1), "z": ("location", 1, 1), "y": ("location", 2, 1), "gira": ("rotation_euler", 2, -GRAU), "vira": ("rotation_euler", 1, GRAU), "tomba": ("rotation_euler", 0, GRAU)}
OSSO = {"corpo": ("Corpo",), "olhoE": ("OlhoE",), "olhoD": ("OlhoD",), "olhos": ("OlhoE", "OlhoD"), "nariz": ("Nariz",), "carvao1": ("Carvao1",), "carvao2": ("Carvao2",), "carvao3": ("Carvao3",), "carvao4": ("Carvao4",), "carvoes": ("Carvao1", "Carvao2", "Carvao3", "Carvao4"), "carta1": ("Carta1",)}
ROSTO = ("Corpo", "OlhoE", "OlhoD", "Nariz", "Nariz1", "Nariz2", "Nariz3", "Carvao1", "Carvao2", "Carvao3", "Carvao4")
LUGARES = {"vaga": (1.016, -3.315, 3.2, 1.29, .60), "leque": (0, -2.30, .3, .8, 1)}
PARADO = " ".join("%s.%s %d" % (p, q, v)
                  for p, qs, v in (("corpo", "x z y gira vira tomba", 0), ("corpo", "sx sz", 1),
                                   ("olhos", "x z y gira", 0), ("olhos", "sx sz", 1),
                                   ("olhos", " ".join(C.FORMAS["OlhoE"]), 0),
                                   ("nariz", "x z y gira vira tomba dobra", 0), ("nariz", "sx sz", 1),
                                   ("carvoes", "x z y gira", 0), ("carvoes", "sx sz", 1))
                  for q in qs.split())


def abre_canal(c, v):
    peca, _, q = c.partition(".")
    if peca == "nariz" and q == "dobra":
        return [("Nariz%d" % i, "rotation_euler", 2, v / 3 * LUGAR["gira"][2]) for i in (1, 2, 3)]
    if peca == "olhos" and q == "espelha":
        return [("OlhoD", "rotation_euler", 2, v * LUGAR["gira"][2]), ("OlhoE", "rotation_euler", 2, -v * LUGAR["gira"][2])]
    out = []
    for o in OSSO[peca]:
        if q in LUGAR:
            p, i, f = LUGAR[q]
            out.append((o, p, i, v * f))
        elif q in ("s", "sx", "sz"):
            out += [(o, "scale", i, v) for i in {"s": (0, 1, 2), "sx": (0,), "sz": (1,)}[q]]
        elif q in C.FORMAS.get(o, ()) or (q == "frente" and o in C.CARTAS):
            out.append((o, '["%s"]' % q, -1, v))
        else:
            raise ValueError("canal desconhecido: " + c)
    return out


neutro = lambda o, p: (0.0 if o in C.CARTAS else 1.0) if p == "scale" else 0.0


def liso(chaves):
    """Curva por {t: valor} que nunca passa das chaves: devolve f(t)."""
    ts = np.array(sorted(chaves), float)
    vs = np.array([chaves[k] for k in sorted(chaves)], float)
    d = np.diff(vs) / np.diff(ts)
    m = np.r_[d[0], [0 if a * b <= 0 else 2 * a * b / (a + b) for a, b in zip(d[:-1], d[1:])], d[-1]]

    def f(t):
        x = min(max(t, ts[0]), ts[-1])
        j = min(int(np.searchsorted(ts, x, "right")) - 1, len(d) - 1)
        h = ts[j + 1] - ts[j]
        u = (x - ts[j]) / h
        return float(vs[j] * (1 + 2 * u) * (1 - u) ** 2 + vs[j + 1] * u * u * (3 - 2 * u) + h * u * (1 - u) * (m[j] * (1 - u) - m[j + 1] * u))
    return f


class Gesto:
    def __init__(self, dur, laco=False, solta=None, batida=None, forca=1.0, mole=1.0, diz=None, segue=None):
        """forca: do esticao do Motion Lens; diz: contrato dos principios; mole: forca das molas do rosto.
        segue: {canal do corpo: quadros de atraso}; por padrao nao ha atraso."""
        self.dur, self.laco, self.solta, self.batida, self.forca, self.mole, self.diz = dur, laco, solta, batida, forca, mole, dict(diz or {})
        self.segue = dict(segue or {})
        self.solto = {}
        self.folga = None
        self.rastro = None                              # dict(quadros, estilo, semente) do smear do Motion Lens: rastro.py
        self.canais, self.nomes, self.cola, self.voo, self.batidas = {}, {}, [], {}, []
        self.N = int(round(dur * FPS)) + 1

    def q(self, t):
        return int(round(t * FPS)) + 1

    def poe(self, canal, f, v, chega):
        for o, p, i, x in abre_canal(canal, float(v)):
            self.canais.setdefault((o, p, i), {})[f] = (x, chega)
            self.nomes.setdefault(canal.partition(".")[0], set()).add((o, p, i))

    def k(self, t, texto, chega=""):
        CHEGA[chega]
        tok, f = texto.split(), self.q(t)
        if len(tok) % 2 or f > self.N:
            raise ValueError("chave ruim em %.2f: %s" % (t, texto))
        for c, v in zip(tok[::2], tok[1::2]):
            self.poe(c, f, v, chega)
        return self

    def h(self, t, pecas="corpo olhoE olhoD olhos nariz carvao1 carvao2 carvao3 carvao4 carvoes"):
        """Segura o ultimo valor destas pecas ate t."""
        f = self.q(t)
        for c in {c for p in pecas.split() for c in self.nomes.get(p, ())}:
            antes = [q for q in self.canais[c] if q < f]
            if antes and f not in self.canais[c]:
                self.canais[c][f] = (self.canais[c][max(antes)][0], "")
        return self

    def amostra(self, canal, t0, t1, f):
        """Uma chave LINEAR por quadro, de t0 a t1 inclusive, com f(u) em segundos desde t0."""
        a, b = self.q(t0), self.q(t1)
        for fr in range(a, b + 1):
            self.poe(canal, fr, f((fr - a) / FPS), "lin")
        return self

    def em(self, t, peca, x=None, y=None, gira=0.0, chega=""):
        """Poe a peca num ponto do desenho (y para baixo); sem ponto, em casa."""
        cx, cy = C.CASA[OSSO[peca][0]]
        x, y = cx if x is None else x, cy if y is None else y
        return self.k(t, "%s.x %.5f %s.z %.5f %s.gira %.4f" % (peca, (x - cx) * C.K, peca, -(y - cy) * C.K, peca, gira), chega)

    def trilha(self, peca, t0, t1, f):
        """Uma chave por quadro, com f(segundos desde t0) = (x, y, giro) no desenho."""
        for fr in range(self.q(t0), self.q(t1) + 1):
            self.em((fr - 1) / FPS, peca, *f((fr - self.q(t0)) / FPS), chega="lin")
        return self

    def orbita(self, peca, t0, t1, centro, raio, a0, a1, casa, ease=None):
        """Circulo no desenho (x direita, y para baixo; graus: 0 = direita, 90 = baixo), como deslocamento em volta de casa."""
        e = ease or (lambda u: u * u * (3 - 2 * u))
        a, b = self.q(t0), self.q(t1)
        n = max(b - a, 1)

        def desl(u):
            w = e(min(max(u * FPS / n, 0), 1))
            ang = (a0 + (a1 - a0) * w) * GRAU
            return (centro[0] + raio * math.cos(ang) - casa[0]) * C.K, -(centro[1] + raio * math.sin(ang) - casa[1]) * C.K

        self.amostra(peca + ".x", t0, t1, lambda u: desl(u)[0])
        return self.amostra(peca + ".z", t0, t1, lambda u: desl(u)[1])

    def salta(self, peca, t0, t1, de, ate, alto):
        """Parabola balistica entre dois deslocamentos (x, z) na cena, com altura alto acima da reta."""
        a, b = self.q(t0), self.q(t1)
        n = max(b - a, 1)

        def desl(u):
            w = min(max(u * FPS / n, 0), 1)
            return de[0] + (ate[0] - de[0]) * w, de[1] + (ate[1] - de[1]) * w + 4 * alto * w * (1 - w)

        self.amostra(peca + ".x", t0, t1, lambda u: desl(u)[0])
        return self.amostra(peca + ".z", t0, t1, lambda u: desl(u)[1])

    def treme(self, t0, t1, canal, forca, passo=.05, cai=True):
        n = max(2, int(round((t1 - t0) / passo)))
        base = {}
        for o, p, i, _ in abre_canal(canal, 0.0):
            q = {f: v for f, (v, _) in self.canais.get((o, p, i), {}).items() if f <= self.q(t0)}
            base[(o, p, i)] = q[max(q)] if q else neutro(o, p)
        for j in range(n + 1):
            w = 0 if j in (0, n) else (1 if j % 2 else -1) * (1 - j / n * .7 if cai else 1)
            for o, p, i, x in abre_canal(canal, forca * w):
                self.canais.setdefault((o, p, i), {})[self.q(t0 + (t1 - t0) * j / n)] = (base[(o, p, i)] + x, "")
                self.nomes.setdefault(canal.partition(".")[0], set()).add((o, p, i))
        return self

    def bate(self, t, tipo="contato", amassa=.75, eixo=(0, 1)):
        """Batida do plano de squash & stretch do Motion Lens. eixo (x, z) na tela, para longe do apoio."""
        self.batidas.append((tipo, self.q(t) - 1, eixo, amassa))
        return self

    def carta(self, t, i, onde, chega="", gira=0, dx=0, dz=0, s=1.0, dy=0.0):
        """dy < 0 poe a carta por baixo das outras, no mesmo lugar e tamanho da tela."""
        x, z, y, w, chata = LUGARES[onde]
        e = (DIST - y - dy) / (DIST - y)
        x, z, dx, dz, w, y = x * e, z * e, dx * e, dz * e, w * e, y + dy
        c = "carta%d." % i
        return self.k(t, " ".join("%s%s %.4f" % (c, q, v) for q, v in (("x", x + dx), ("z", z + dz), ("y", y), ("gira", gira), ("s", w * s), ("sz", w * s * chata))), chega)

    def tam(self, t, i, s, chega=""):
        return self.k(t, "carta%d.s %.3f" % (i, s), chega)

    def gruda(self, i, t0, t1, em=(0, -.50), frente=.035, gira=0.0, entra=4, cabo=0.0, dobra=None, aba=None, osso="Corpo"):
        """A carta i anda presa ao osso: em = (x, z) ate o centro dela; frente = profundidade; entra = quadros para chegar la.
        dobra = {t: graus}: a carta balanca na ponta como chicote (+ = a barra dela para a esquerda); ai em e a mordida e cabo, dela ate o centro.
        aba = o mesmo para a frente e para tras (+ = a barra dela para quem ve); osso = a peca que a leva."""
        ang, tomba = np.zeros(self.N) + gira, np.zeros(self.N)
        for alvo, chaves in ((ang, dobra), (tomba, aba)):
            if not chaves:
                continue
            h = liso(chaves)
            alvo += [h(f / FPS) for f in range(self.N)]
        self.cola.append((i, self.q(t0), self.q(t1), em, frente, -ang * GRAU, entra, cabo, -tomba * GRAU, osso))
        return self

    def lanca(self, i, alvo="vaga", volta=540, quadros=20, some=200, forca=.15, sobe=0.0):
        """Depois de solta, a carta voa no rumo em que ia ate o alvo e pousa; sobe = altura do arco."""
        x, z, y, w, chata = LUGARES[alvo]
        self.voo[i] = (np.array((x, z, y), float), -volta * GRAU, quadros, some, w, chata, forca, sobe)
        return self


def arm():
    return next(o for o in bpy.context.scene.objects if o.type == "ARMATURE" and o.name.startswith("Glacial"))


def curva(act, o, p, i):
    return act.fcurve_ensure_for_datablock(arm(), 'pose.bones["%s"]%s' % (o, p if p.startswith("[") else "." + p), index=max(i, 0), group_name=o)


def malhas(on):
    for ob in arm().children:
        ob.hide_viewport = not on


def densa(fc, vals):
    for m in list(fc.modifiers):
        fc.modifiers.remove(m)
    fc.keyframe_points.clear()
    fc.keyframe_points.add(len(vals))
    co = np.empty(len(vals) * 2)
    co[::2], co[1::2] = np.arange(1, len(vals) + 1), vals
    fc.keyframe_points.foreach_set("co", co)
    for k in fc.keyframe_points:
        k.interpolation = "LINEAR"
    fc.update()


def le(act, o, p, i, N):
    fc = curva(act, o, p, i)
    return np.array([fc.evaluate(f + 1) for f in range(N)])


def fcurvas(act):
    return [fc for camada in act.layers for faixa in camada.strips for bolsa in faixa.channelbags for fc in bolsa.fcurves]


def carrega(nome):
    base = {"Gesto": Gesto, "np": np, "math": math, "PARADO": PARADO, "C": C, "liso": liso, "FPS": FPS}
    if nome.startswith("attack"):
        base.update({k: v for k, v in runpy.run_path(os.path.join(AQUI, "lanca.py"), init_globals=base).items() if not k.startswith("__")})
    return runpy.run_path(os.path.join(AQUI, "gestos", nome + ".py"), init_globals=base)["G"]


def cria(nome, squash=True, vivo=True, extra=None):
    g, a = carrega(nome), arm()
    a.animation_data_create()
    a.animation_data.action = None
    velha = bpy.data.actions.get("mv_" + nome)
    if velha:
        bpy.data.actions.remove(velha)
    act = bpy.data.actions.new("mv_" + nome)
    act.use_fake_user = True
    a.animation_data.action = act
    avisos = []
    todos = {(o, p, i) for o in ROSTO + C.CARTAS + ("Eixo", "Volta") for p in ("location", "rotation_euler", "scale") for i in (0, 1, 2)}
    todos |= {(o, '["%s"]' % q, -1) for o, ks in C.FORMAS.items() for q in ks} | {(c, '["frente"]', -1) for c in C.CARTAS}
    for c in sorted(todos | set(g.canais)):
        o, p, i = c
        ks, n = dict(g.canais.get(c, {})), neutro(o, p)
        d = next((q for k, q in g.segue.items() if o == "Corpo" and LUGAR[k][:2] == (p, i)), 0)
        ks = {f if f in (1, g.N) else min(max(f + d, 2), g.N - 1): v for f, v in ks.items()}
        if ks and min(ks) > 22 and not g.laco:       # quieto ate perto da primeira chave
            ks[min(ks) - 14] = (n, "")
        ks.setdefault(1, (n, ""))
        if g.laco:
            ks[g.N] = (ks[1][0], ks.get(g.N, (0, ""))[1])
        elif o not in C.CARTAS and abs(ks[max(ks)][0] - n) > 1e-4:
            avisos.append("%s %s[%d] nao volta ao repouso" % c)
        fs = sorted(ks)
        if o not in C.CARTAS:                        # duas chaves distantes: espera e so entao vai, em vez de deslizar
            for f0, f1 in zip(fs[:-1], fs[1:]):
                if f1 - f0 > 26 and ks[f1][1] != "lento" and abs(ks[f1][0] - ks[f0][0]) > 1e-4:
                    ks[f1 - 16] = (ks[f0][0], "")
            fs = sorted(ks)
        fc = curva(act, o, p, i)
        fc.keyframe_points.add(len(fs))
        for k, f in zip(fc.keyframe_points, fs):
            k.co = (f, ks[f][0])
            k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED"
        pts = list(fc.keyframe_points)
        for k, q, prox in zip(pts[:-1], pts[1:], fs[1:]):
            e = CHEGA[ks[prox][1]]
            if isinstance(e, str):
                k.interpolation, k.easing, k.back = e, "EASE_OUT", 1.4
                continue
            k.interpolation = "BEZIER"
            if e:
                dt, dv = q.co[0] - k.co[0], q.co[1] - k.co[1]
                k.handle_right_type = q.handle_left_type = "FREE"
                k.handle_right = (k.co[0] + e[0] * dt, k.co[1])
                q.handle_left = (q.co[0] - e[1] * dt, q.co[1] - e[2] * e[1] * dv)
        if g.laco and len(fs) > 1:
            fc.modifiers.new("CYCLES")
        fc.update()
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, g.N
    act["laco"], act["solta"], act["batida"] = g.laco, g.solta or 0.0, g.batida or 0.0
    act["diz"] = json.dumps(g.diz)
    act.use_frame_range, act.frame_start, act.frame_end, act.use_cyclic = True, 1, g.N, g.laco
    malhas(False)
    if vivo:
        amolece(g, act)
    for fid, f0, f1 in (consertos(nome) if extra is None else extra):
        aplica(act, fid, f0, f1)
    if squash and not g.laco:
        amassa(g, act)
    if g.cola or g.voo:
        cartas(g, act)
    malhas(True)
    sc.frame_set(1)
    return g, avisos


def matrizes(N, osso="Corpo"):
    a, sc, M = arm(), bpy.context.scene, np.zeros((N, 4, 4))
    for f in range(N):
        sc.frame_set(f + 1)
        M[f] = a.pose.bones[osso].matrix
    return M


# inercia de cada peca: velocidade, amortecimento, quanto escapa, ate onde
MOLA = {"OlhoE": (26, .5, .5, .16), "OlhoD": (24, .5, .5, .16), "Nariz": (17, .36, .8, .42), "Carvao1": (14, .38, .9, .36), "Carvao2": (18, .42, .9, .26), "Carvao3": (19, .42, .9, .26), "Carvao4": (15, .38, .9, .36)}


def amolece(g, act):
    """Respiracao no Corpo. Depois cada peca vira um peso preso por mola ao lugar dela na tela: quando o rosto corre, freia ou gira, ela fica para tras e passa do ponto.
    O nariz gira pela base, com o peso na ponta. G.solto = {osso: ganho}; G.folga(t) = quanto disso vale em cada momento."""
    N, dt, t = g.N, 1 / FPS, np.arange(g.N) / FPS
    borda = np.ones(N) if g.laco else np.clip(np.minimum(t, t[-1] - t) / .15, 0, 1)
    per = g.dur / round(g.dur / 1.9) if g.laco else 1.9
    fc = curva(act, "Corpo", "location", 1)
    densa(fc, le(act, "Corpo", "location", 1, N) + .02 * np.sin(2 * np.pi * t / per) * borda)
    a, sc = arm(), bpy.context.scene
    alvo, R = {b: np.zeros((N, 2)) for b in MOLA}, np.zeros((N, 2, 2))
    cabo = np.zeros((N, 2))
    for f in range(N):
        sc.frame_set(f + 1)
        m = a.pose.bones["Corpo"].matrix
        ang = math.atan2(-m[0][1], m[2][1])                       # pelo eixo de cima, que a pirueta nao mexe
        R[f] = (math.cos(ang), -math.sin(ang)), (math.sin(ang), math.cos(ang))
        for b in MOLA:
            p = a.pose.bones["Nariz3"].tail if b == "Nariz" else a.pose.bones[b].head
            alvo[b][f] = p.x, p.z
        h = a.pose.bones["Nariz"].head
        cabo[f] = alvo["Nariz"][f] - (h.x, h.z)
    fim = np.ones(N) if g.laco else np.clip((N - 1 - np.arange(N)) / 16, 0, 1)
    vale = np.array([g.folga(x) if g.folga else 1.0 for x in t]) * fim
    vezes = 3 if g.laco else 1
    for b, (w, z, puxa, lim) in MOLA.items():
        ganho = g.solto.get(b, 1.0) * puxa
        if not ganho:
            continue
        P = np.concatenate([alvo[b][:-1]] * vezes + [alvo[b][-1:]])
        V = np.gradient(P, dt, axis=0)
        x, v, out = P[0].copy(), V[0].copy(), np.zeros_like(P)
        for f in range(len(P)):
            for k in range(4):
                u = k / 4
                p0, v0 = (P[f - 1] * (1 - u) + P[f] * u, V[f - 1] * (1 - u) + V[f] * u) if f else (P[0], V[0])
                v += (w * w * (p0 - x) + 2 * z * w * (v0 - v)) * dt / 4
                x = x + v * dt / 4
            out[f] = x - P[f]
        d = out[-N:] * ganho
        n = np.linalg.norm(d, axis=1, keepdims=True)
        d = d * np.tanh(n / lim) * lim / np.maximum(n, 1e-6) * vale[:, None]
        if b == "Nariz":
            giro = (cabo[:, 0] * d[:, 1] - cabo[:, 1] * d[:, 0]) / np.maximum((cabo ** 2).sum(1), .2)
            for o, parte in (("Nariz", .55), ("Nariz2", .25), ("Nariz3", .35)):
                densa(curva(act, o, "rotation_euler", 2), le(act, o, "rotation_euler", 2, N) + giro * parte)
            continue
        loc = np.einsum("fji,fj->fi", R, d)
        for i in (0, 1):
            densa(curva(act, b, "location", i), le(act, b, "location", i, N) + loc[:, i])


def amassa(g, act):
    """Squash & stretch do Motion Lens (squash_stretch.build): o esticao sai da velocidade na tela; o amasso, das batidas do gesto.
    A deformacao e gravada nos ossos Eixo e Volta, dentro da mesma Action."""
    from motion_lens_parts import squash_stretch as ss
    N = g.N
    M = matrizes(N)
    p = C.contorno()
    p3 = np.c_[p[:, 0], p[:, 1], np.zeros(len(p)), np.ones(len(p))]                    # eixos do osso: x, z da tela, frente
    q = np.einsum("fij,nj->fni", M, p3)[..., :3]
    k = DIST / (DIST + M[:, 1, 3])                                                      # tamanho pela distancia
    tela = np.stack([q[..., 0], q[..., 2]], -1) * k[:, None, None]
    # o tamanho na tela muda com a profundidade; a velocidade e medida em tamanhos do rosto parado
    nuvem = np.stack([tela[..., 0], np.zeros(tela.shape[:2]), tela[..., 1]], -1)
    B = [ss.Beat(t, f, (e[0], 0.0, e[1]), am) for t, f, e, am in sorted(g.batidas, key=lambda b: b[1])]
    D = ss.build(nuvem, FPS, ss.Style(forca=g.forca, estica_max=1.30), B, floor=False)
    act["plano"] = json.dumps(ss.to_dict(D, FPS, 1, ss.Style(forca=g.forca, estica_max=1.30), "Glacial", False)["batidas"])
    mt, d = np.asarray(D.matriz), np.asarray(D.desloca)
    a1, a2, s, ant = np.zeros(N), np.zeros(N), np.ones((N, 2)), 0.0
    for f in range(N):
        U, S, Vt = np.linalg.svd(mt[f][np.ix_((0, 2), (0, 2))])
        if np.linalg.det(U) < 0:
            U[:, 1] *= -1
            Vt[1] *= -1
        s[f] = S
        u = math.atan2(U[1, 0], U[0, 0])
        if S[0] / S[1] < 1.002:
            u, v = ant, ant
        else:
            v = u + math.remainder(math.atan2(Vt[0, 1], Vt[0, 0]) - u, math.tau)
            n = round((ant - u) / (math.pi / 2))      # o eixo mais perto do anterior: trocar de eixo num quadro entortaria o rosto no jogo, que interpola
            v, u = v + n * math.pi / 2, u + n * math.pi / 2
            if n % 2:
                s[f] = S[::-1]
        a1[f], a2[f], ant = u, -v, u
    for o, pr, i, v in (("Eixo", "location", 0, d[:, 0] / k), ("Eixo", "location", 1, d[:, 2] / k), ("Eixo", "rotation_euler", 2, a1), ("Eixo", "scale", 0, s[:, 0]), ("Eixo", "scale", 1, s[:, 1]), ("Volta", "rotation_euler", 2, a2)):
        densa(curva(act, o, pr, i), v)


def cartas(g, act):
    """Cartas presas nos ossos ou dentro do rosto, e o voo depois de soltas."""
    N = g.N
    MO = {o: matrizes(N, o) for o in {c[9] for c in g.cola}}
    rest = np.array(arm().data.bones["Carta1"].matrix_local)
    ri = np.linalg.inv(rest)
    for i in sorted({c[0] for c in g.cola} | set(g.voo)):
        o = "Carta%d" % i
        canais = [("location", j) for j in (0, 1, 2)] + [("rotation_euler", j) for j in (0, 1, 2)]
        livre = np.stack([le(act, o, p, j, N) for p, j in canais], 1)
        s, sz = le(act, o, "scale", 0, N), le(act, o, "scale", 1, N)
        out, ganho = livre.copy(), np.ones(N)
        for _, f0, f1, em, frente, gira, entra, cabo, aba, osso in sorted((c for c in g.cola if c[0] == i), key=lambda c: c[1]):
            m, L = [], MO[osso]
            for f in range(f0 - 1, f1):
                b = Matrix((ri @ L[f]).tolist()) @ Matrix.Translation((em[0], em[1], frente)) @ Matrix.Rotation(gira[f], 4, "Z") @ Matrix.Rotation(aba[f], 4, "X") @ Matrix.Translation((0, -cabo, 0)) @ Matrix.Rotation(livre[f, 4], 4, "Y")
                l, r, e = b.decompose()
                m.append((*l, *r.to_euler("XYZ")))
                ganho[f] = math.sqrt(abs(e.x * e.y))
            m = np.array(m)
            m[:, 3:] = np.unwrap(m[:, 3:], axis=0)
            m[:, 5] += round((out[max(f0 - 2, 0), 5] - m[0, 5]) / math.tau) * math.tau
            w = np.ones(len(m)) if not entra else np.clip(np.arange(1, len(m) + 1) / entra, 0, 1)
            w = (w * w * (3 - 2 * w))[:, None]
            out[f0 - 1:f1] = out[f0 - 1:f1] * (1 - w) + m * w
            fim = out[f1 - 1].copy()                  # solta: o que falta ate as chaves livres se desfaz ate a proxima chave
            prox = min((f for (oo, pp, _), ks in g.canais.items() if oo == o and pp == "location" for f in ks if f > f1), default=None)
            if prox is None:
                out[f1:] = fim
            else:
                ks = g.canais[(o, "location", 0)][prox][1]
                u = np.clip((np.arange(f1, N) - f1 + 1) / (prox - f1), 0, 1)[:, None]
                u = u * u if ks in ("entra", "corre") else 1 - (1 - u) ** 2 if ks == "sai" else u * u * (3 - 2 * u)
                alvo = livre[prox - 1]
                out[f1:] = np.where(np.arange(f1, N)[:, None] < prox - 1, fim * (1 - u) + alvo * u, livre[f1:])
        s, sz = s * ganho, sz * ganho
        if i in g.voo:
            fim, volta, quadros, some, w, chato, forca, sobe = g.voo[i]
            f1 = max([c[2] for c in g.cola if c[0] == i] + [g.q(g.solta)]) - 1
            vel = out[f1] - out[f1 - 1]
            vel[:3] *= min(1, forca / max(1e-6, np.linalg.norm(vel[:3])))
            vel[3:5] = 0
            fim = np.r_[fim, 0, 0, round((out[f1, 5] + volta) / math.tau) * math.tau]
            s0 = s[f1]
            for j in range(1, N - f1):
                u = min(1, j / quadros)
                q = u * u * (3 - 2 * u)
                out[f1 + j] = out[f1] * (1 - q) + fim * q + vel * quadros * u * (1 - u) ** 2
                out[f1 + j, 1] += sobe * 4 * u * (1 - u)
                s[f1 + j] = (s0 * (1 - q) + w * q) * (j < quadros + some)
                sz[f1 + j] = s[f1 + j] * (1 - (1 - chato) * q)
        for (p, j), x in zip(canais, out.T):
            densa(curva(act, o, p, j), x)
        for j, x in ((0, s), (1, sz), (2, s)):
            densa(curva(act, o, "scale", j), np.where(x < .28, 0, x))


def usa(nome):
    a = arm()
    act = bpy.data.actions["mv_" + nome]
    a.animation_data_create()
    a.animation_data.action, a.animation_data.action_slot = act, act.slots[0]
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, int(act.frame_range[1])
    return act


# ---------- Motion Lens ----------
# Ossos lidos direto dos pose bones, sem avaliar malha. Nariz vai da base ate a ponta da cadeia; Ponta continua a ponta.
OSSOS_L = ("Corpo", "Nariz", "Ponta", "OlhoE", "OlhoD", "Carvao1", "Carvao2", "Carvao3", "Carvao4")
MAPA = {"Hips": "Corpo", "Head": "Nariz", "LeftHand": "Carvao1", "RightHand": "Carvao4"}
CORRENTES = {"Nariz": ("Corpo", "Nariz", "Ponta")}


def pontos(N):
    """{osso: (N, 2, 3)}: comeco e ponta de cada osso da Leitura, lidos direto dos pose bones."""
    sc, a, out = bpy.context.scene, arm(), {o: np.zeros((N, 2, 3)) for o in OSSOS_L}
    mw = np.array(a.matrix_world)
    for f in range(N):
        sc.frame_set(f + 1)
        pb = a.pose.bones
        for o in ("Corpo", "OlhoE", "OlhoD", "Carvao1", "Carvao2", "Carvao3", "Carvao4"):
            m = mw @ np.array(pb[o].matrix)
            p0 = m[:3, 3]
            out[o][f] = p0, p0 + m[:3, 1] * .2
        hn = np.array(a.matrix_world @ pb["Nariz"].head)
        t3 = np.array(a.matrix_world @ pb["Nariz3"].tail)
        out["Nariz"][f] = hn, t3
        h3 = np.array(a.matrix_world @ pb["Nariz3"].head)
        d = t3 - h3
        d = d / max(np.linalg.norm(d), 1e-5)
        out["Ponta"][f] = t3, t3 + d * .12
    return out


def leitura(nome, N):
    """Cria o esqueleto de leitura com a Action le_<nome>."""
    sc = bpy.context.scene
    P = pontos(N)
    velho = bpy.data.objects.get("Leitura")
    if velho:
        bpy.data.objects.remove(velho)
    ob = bpy.data.objects.new("Leitura", bpy.data.armatures.new("Leitura"))
    sc.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for o in OSSOS_L:
        b = ob.data.edit_bones.new(o)
        b.head, b.tail = P[o][0, 0].tolist(), P[o][0, 1].tolist()
        b.align_roll((0, -1, 0))
    bpy.ops.object.mode_set(mode="OBJECT")
    velha = bpy.data.actions.get("le_" + nome)
    if velha:
        bpy.data.actions.remove(velha)
    act = bpy.data.actions.new("le_" + nome)
    ob.animation_data_create().action = act
    for o in OSSOS_L:
        pb = ob.pose.bones[o]
        pb.rotation_mode = "QUATERNION"
        R = np.array(ob.data.bones[o].matrix_local)
        ri = np.linalg.inv(R)
        y0 = max(np.linalg.norm(P[o][0, 1] - P[o][0, 0]), 1e-5)
        L, Q, S = np.zeros((N, 3)), np.zeros((N, 4)), np.ones((N, 3))
        for f in range(N):
            d = P[o][f, 1] - P[o][f, 0]
            n = np.linalg.norm(d)
            y = d / n if n >= 1e-5 else np.array((0, 0, 1.0))
            n = max(n, 1e-5)
            z = np.array((0, -1.0, 0)) - y * -y[1]
            z /= max(np.linalg.norm(z), 1e-6)
            m = np.eye(4)
            m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = np.cross(y, z), y, z, P[o][f, 0]
            l, q, _ = Matrix((ri @ m).tolist()).decompose()
            if f and Q[f - 1] @ np.array(q) < 0:
                q.negate()
            L[f], Q[f], S[f, 1] = l, q, n / y0
        for pr, v in (("location", L), ("rotation_quaternion", Q), ("scale", S)):
            for i in range(v.shape[1]):
                densa(act.fcurve_ensure_for_datablock(ob, 'pose.bones["%s"].%s' % (o, pr), index=i, group_name=o), v[:, i])
    act.use_frame_range, act.frame_start, act.frame_end = True, 1, N
    return ob


def squash_na_tela(N):
    """Auditoria de squash do Motion Lens (squash_stretch.recognise) no contorno do rosto como quem ve: caminho na tela, sem o tamanho que so vem da distancia."""
    from motion_lens_parts import squash_stretch as ss
    M, p = matrizes(N), C.contorno()
    q = np.einsum("fij,nj->fni", M, np.c_[p, np.zeros(len(p)), np.ones(len(p))])[..., :3]
    c, k = M[:, None, :3, 3], (DIST / (DIST + M[:, 1, 3]))[:, None, None]
    q = q - c + c * k
    q[..., 1] = 0
    return ss.recognise(q, FPS, 0)


def exagero(N):
    """Janela `stretch` do contrato, no gesto inteiro: esticar e achatar e escolha do criador (02/01/2027), e nao erro de escala. Os limites da ferramenta ficam como sao."""
    return {"windows": {"stretch": {"start": 1, "end": N, "bones": list(MAPA), "min_deviation": 0}}}


def lente(nome):
    """As auditorias do Motion Lens: geral, principios com o contrato do gesto, squash e golpe."""
    import motion_lens as L
    from motion_lens_parts.principles import blender_io, report
    act, sc = usa(nome), bpy.context.scene
    N, laco = int(act.frame_range[1]), bool(act["laco"])
    ob, dz = leitura(nome, N), json.loads(act["diz"])
    sc.motion_lens_ground_z, sc.motion_lens_analyze_color = -10.0, False
    sc.motion_lens_bone_map = json.dumps(MAPA)
    pasta = os.path.join(SAIDA, "lens")
    os.makedirs(pasta, exist_ok=True)
    sc.motion_lens_output_dir = pasta
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": N, **exagero(N), **({"loop_tolerance": .01} if laco else {})})
    malhas(False)
    try:
        r = L.analyze_motion(bpy.context, armature_name=ob.name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
        with open(os.path.join(pasta, nome + ".txt"), "w", encoding="utf-8") as h:
            h.write(L.build_report(bpy.context, analysis=r))
        geral = {}
        for i in r.all_issues:
            if i.severity in ("ALTO", "MEDIO"):
                geral.setdefault("%s %s" % (i.severity, i.kind), []).append((i.frame, i.bone))
        diz = {"ciclo": laco, "simetrico": True, "correntes": CORRENTES, **{k: v for k, v in dz.items() if k != "golpe"}}
        p = report.analyze(blender_io.read(bpy.context, ob, 1, N, mapping=MAPA, contract=diz, with_mesh=False))
        golpe = None
        if "golpe" in dz:                            # mede so a janela do golpe, com o carvao escolhido contra a ponta do nariz
            g = dz["golpe"]
            le_ = ob.animation_data.action
            le_.frame_start, le_.frame_end = (int(round(x * FPS)) + 1 for x in g[:2])
            sc.motion_lens_bone_map = json.dumps({"Hips": "Corpo", "Head": "Nariz", "RightHand": g[2], "LeftHand": "Ponta"})
            sc.motion_lens_strike_effectors = "RightHand,LeftHand"
            ob.select_set(True)
            bpy.context.view_layer.objects.active = ob
            golpe = L.analyze_strike(bpy.context)
            le_.frame_start, le_.frame_end = 1, N
        sq = squash_na_tela(N)
    finally:
        malhas(True)
    return {"nota": r.overall_score, "contrato": r.contract.get("violations"), "geral": geral, "principios": p, "squash": sq, "golpe": golpe, "analise": r}


def consertos(nome):
    p = os.path.join(AQUI, "consertos", nome + ".json")
    return json.load(open(p, encoding="utf-8"))["fica"] if os.path.exists(p) else []


def aplica(act, fid, f0, f1):
    """Um conserto do Motion Lens na trajetoria do Corpo (antes do squash e das cartas, que se recalculam por cima)."""
    from motion_lens_parts.fixes import FIX_HANDLERS
    from motion_lens_parts.models import Issue
    from motion_lens_parts.rig_resolver import resolve_rig
    a = arm()
    alerta = Issue(f0, "arco", "Hips", 50.0, "", frame_end=f1)
    return FIX_HANDLERS[fid]["fn"](bpy.context, a, act, resolve_rig(a, {"Hips": "Corpo", "Head": "Nariz"}), alerta)


def rapida(nome):
    """So a analise geral, sobre a leitura: (peso dos alertas, nota, analise)."""
    import motion_lens as L
    act, sc = usa(nome), bpy.context.scene
    N = int(act.frame_range[1])
    ob = leitura(nome, N)
    sc.motion_lens_ground_z, sc.motion_lens_analyze_color = -10.0, False
    sc.motion_lens_bone_map = json.dumps(MAPA)
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": N, **exagero(N)})
    malhas(False)
    r = L.analyze_motion(bpy.context, armature_name=ob.name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
    malhas(True)
    return sum({"ALTO": 3, "MEDIO": 1}.get(i.severity, 0) for i in r.all_issues), r.overall_score, r


def conserta(nome, limite=60):
    """Melhorar: testa cada conserto que o Motion Lens propoe para a trajetoria. So fica o que baixa os alertas sem mexer nas batidas."""
    import time
    fim = time.time() + limite
    g = carrega(nome)
    duros = {g.q(t) for t in g.diz.get("contatos", [])} | {b[1] + 1 for b in g.batidas} | {g.q(t) for t in (g.solta, g.batida) if t}
    duros |= {f for c in g.cola for f in c[1:3]}
    fica, testados, registro = [], set(), []
    cria(nome, extra=fica)
    peso, nota, r = rapida(nome)
    antes = (peso, nota)
    M0 = matrizes(g.N)[:, :3, 3]
    while time.time() < fim:
        c = next((q for i in r.all_issues for q in [(i.fix_ids[0] if i.fix_ids else "", int(i.frame), int(i.frame_end or i.frame))]
                  if i.severity in ("ALTO", "MEDIO") and q[0] in ("fix_pop_smooth", "fix_spacing_ease", "fix_arc_smooth") and q not in testados), None)
        if c is None:
            break
        testados.add(c)
        if any(c[1] - 4 <= d <= c[2] + 4 for d in duros):
            registro.append([*c, "batida: nao mexe"])
            continue
        cria(nome, extra=fica + [c])
        p2, n2, r2 = rapida(nome)
        M = matrizes(g.N)[:, :3, 3]
        andou = max([np.abs(M[d - 1] - M0[d - 1]).max() for d in duros if d <= g.N] or [0])
        ok = p2 < peso and n2 >= nota - .5 and andou < .04
        registro.append([*c, "fica: alertas %d > %d, nota %.1f > %.1f" % (peso, p2, nota, n2) if ok else "sai: alertas %d > %d, nota %.1f > %.1f" % (peso, p2, nota, n2)])
        if ok:
            fica.append(c)
            peso, nota, r = p2, n2, r2
    os.makedirs(os.path.join(AQUI, "consertos"), exist_ok=True)
    json.dump({"fica": fica, "antes": antes, "depois": (peso, nota), "testes": registro}, open(os.path.join(AQUI, "consertos", nome + ".json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    cria(nome)
    return antes, (peso, nota), len(fica), len(registro)


def tempo_parado(N):
    """Trechos de pelo menos 8 quadros em que nenhum osso do rosto anda mais de .002 na tela por quadro."""
    if N < 2:
        return []
    sc, a = bpy.context.scene, arm()
    tel = {o: np.zeros((N, 2)) for o in ROSTO}
    malhas(False)
    try:
        for f in range(N):
            sc.frame_set(f + 1)
            for o in ROSTO:
                M = np.array(a.pose.bones[o].matrix)
                k = DIST / (DIST + M[1, 3])
                tel[o][f] = M[0, 3] * k, M[2, 3] * k
    finally:
        malhas(True)
    anda = np.max([np.hypot(*np.diff(t, axis=0).T) for t in tel.values()], axis=0)
    parado, out, i = anda <= .002, [], 0
    while i < len(parado):
        if not parado[i]:
            i += 1
            continue
        j = i
        while j + 1 < len(parado) and parado[j + 1]:
            j += 1
        if j - i + 2 >= 8:
            out.append((i + 1, j + 2))
        i = j + 1
    return out


def confere(nome):
    """Pulos de um quadro para o outro, na tela, o rosto saindo do quadro, quebras do laco e trechos parados (devolvidos a parte)."""
    act = usa(nome)
    N = int(act.frame_range[1])
    malhas(False)
    M = matrizes(N)
    malhas(True)
    k = DIST / (DIST + M[:, 1, 3])
    tela = np.c_[M[:, 0, 3], M[:, 2, 3]] * k[:, None]
    av = []
    for q, lim, txt in ((np.diff(tela, axis=0), .75, "anda demais"), (tela[2:] - 2 * tela[1:-1] + tela[:-2], .45, "muda de repente")):
        ruim = [int(i) + 2 for i in np.flatnonzero(np.hypot(*q.T) > lim)]
        if ruim:
            av.append("%s: %s" % (txt, ruim[:10]))
    lado = np.abs(tela[:, 0]) + 1.10 * k
    if lado.max() > 3.2:
        av.append("sai pelo lado em %d (%.2f)" % (lado.argmax() + 1, lado.max()))
    if act["laco"]:
        for fc in fcurvas(act):
            nom = '%s[%d]' % (fc.data_path, fc.array_index)
            v = [fc.evaluate(f) for f in (1, 2, N - 1, N)] if N > 2 else [fc.evaluate(1), fc.evaluate(N)]
            if abs(v[0] - v[-1]) > 1e-4:
                av.append("laco quebrado em %s: valor %.4f -> %.4f" % (nom, v[0], v[-1]))
            if N > 2 and abs((v[1] - v[0]) - (v[3] - v[2])) > 1e-4:
                av.append("laco quebrado em %s: inclinacao %.4f -> %.4f" % (nom, v[1] - v[0], v[3] - v[2]))
    return av, tempo_parado(N)


def choques(N):
    """Colisoes entre carvoes e entre carvao e a cenoura do Nariz, por quadro."""
    sc, a, out = bpy.context.scene, arm(), []
    malhas(False)
    try:
        for f in range(N):
            sc.frame_set(f + 1)
            pb = a.pose.bones
            c = []
            for o in ("Carvao1", "Carvao2", "Carvao3", "Carvao4"):
                m = np.array(a.matrix_world @ pb[o].matrix)
                c.append((o, m[:3, 3], .145 * C.K * np.mean(np.linalg.norm(m[:3, :3], axis=0))))
            for i in range(4):
                for j in range(i + 1, 4):
                    a_, pa, ra = c[i]
                    b_, pbb, rb = c[j]
                    pen = ra + rb - np.linalg.norm(pa - pbb)
                    if pen > .03:
                        out.append((f + 1, a_, b_, float(pen)))
            p = [np.array(a.matrix_world @ pb[o].head) for o in ("Nariz",)] + [np.array(a.matrix_world @ pb[o].tail) for o in ("Nariz1", "Nariz2", "Nariz3")]
            segs = [(p[i], p[i + 1]) for i in range(3)]
            comp = [np.linalg.norm(p[i + 1] - p[i]) for i in range(3)]
            total = sum(comp)
            for nome, pc, r in c:
                melhor = None
                for k, (p0, p1) in enumerate(segs):
                    d = p1 - p0
                    t = np.dot(pc - p0, d) / max(np.dot(d, d), 1e-12)
                    t = min(max(t, 0.0), 1.0)
                    q = p0 + d * t
                    dist = np.linalg.norm(pc - q)
                    if melhor is None or dist < melhor[0]:
                        melhor = (dist, q, sum(comp[:k]) + t * comp[k])
                dist, q, s = melhor
                if abs(pc[1] - q[1]) < .15:
                    larg = (.225 + (.03 - .225) * (s / max(total, 1e-9))) * C.K
                    pen = r + larg - dist
                    if pen > .03:
                        out.append((f + 1, nome, "Nariz", float(pen)))
    finally:
        malhas(True)
    return out


# ---------- imagem ----------
NUM = {c: [int(x, 2) for x in s.split()] for c, s in {"0": "111 101 101 101 111", "1": "010 110 010 010 111", "2": "111 001 111 100 111", "3": "111 001 111 001 111", "4": "101 101 111 001 001",
                                                     "5": "111 100 111 001 111", "6": "111 100 111 101 111", "7": "111 001 010 010 010", "8": "111 101 111 101 111", "9": "111 101 111 001 111"}.items()}


def numero(im, n, x, y, e=2):
    for c in str(n):
        for l, b in enumerate(NUM[c]):
            for k in range(3):
                if b >> (2 - k) & 1:
                    im[y + l * e:y + l * e + e, x + k * e:x + k * e + e] = (.94, .91, .84)
        x += 4 * e


# quadro final em pixels, 200 por unidade: largura, altura, linha do centro do rosto e tamanho gravado
QUADROS = {"rosto": (1312, 1280, 640, 100), "lanca": (1312, 1920, 680, 100), "ataque": (1600, 2600, 680, 100)}


def enquadra(act):
    sc = bpy.context.scene
    w, h, acima, pct = QUADROS["ataque" if act.name.startswith("mv_attack") else "lanca" if act["solta"] else "rosto"]
    cam = sc.camera.data
    cam.sensor_fit, cam.lens, cam.shift_y = "HORIZONTAL", 36 * DIST / (w / C.UNID), (acima - h / 2) / w
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, pct
    return w, h, pct


def pinta(f, larg):
    sc = bpy.context.scene
    sc.render.resolution_percentage = max(1, round(larg * 100 / sc.render.resolution_x))
    os.makedirs(SAIDA, exist_ok=True)
    sc.render.filepath = os.path.join(SAIDA, "_q.png")
    sc.frame_set(f)
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(sc.render.filepath, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    p = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(p)
    bpy.data.images.remove(im)
    p = p.reshape(h, w, 4)[::-1]
    return p[..., :3] * p[..., 3:] + np.array([8, 9, 11]) / 255 * (1 - p[..., 3:])


def salva(rgb, p):
    h, w = rgb.shape[:2]
    im = bpy.data.images.new("_folha", w, h, alpha=False)
    im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(np.dstack([rgb[::-1], np.ones((h, w), np.float32)]).astype(np.float32).ravel())
    im.filepath_raw, im.file_format = p, "PNG"
    im.save()
    bpy.data.images.remove(im)


def folha(nome, quadros=None, passo=4, cel=190, colunas=10, saida=None):
    act = usa(nome)
    enquadra(act)
    quadros = quadros or list(range(1, int(act.frame_range[1]) + 1, passo))
    ims = [pinta(f, cel) for f in quadros]
    h = len(ims[0])
    out = np.zeros((-(-len(ims) // colunas) * (h + 3), colunas * (cel + 3), 3), np.float32) + .17
    for i, (f, im) in enumerate(zip(quadros, ims)):
        im = np.ascontiguousarray(im)[:h, :cel]
        numero(im, f, 5, 4)
        y, x = (i // colunas) * (h + 3), (i % colunas) * (cel + 3)
        out[y:y + im.shape[0], x:x + im.shape[1]] = im
    p = saida or os.path.join(SAIDA, nome + ".png")
    salva(out, p)
    return p


def grava(nome, de=1, ate=None, onde="quadros"):
    """Quadros finais, de fundo transparente."""
    act, sc = usa(nome), bpy.context.scene
    enquadra(act)
    ate = min(ate or 10 ** 6, int(act.frame_range[1]))
    pasta = os.path.join(SAIDA, onde, nome)
    os.makedirs(pasta, exist_ok=True)
    for v in os.listdir(pasta) if de == 1 else ():
        os.remove(os.path.join(pasta, v))
    for f in range(de, ate + 1):
        sc.frame_set(f)
        sc.render.filepath = os.path.join(pasta, "%04d.png" % f)
        bpy.ops.render.render(write_still=True)
    return ate >= int(act.frame_range[1])
