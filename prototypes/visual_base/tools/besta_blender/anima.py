"""Anima a Besta no Blender aberto (Blender MCP). Cada gesto e um arquivo em gestos/, com chaves a mao na linguagem do Anjo e do
Mosqueteiro; por cima, a lingua ganha curva, atraso e balanco calculados quadro a quadro, e as cartas grudam nela ou nos dentes.

Uso, sempre dentro da cena propria:
    exec(open(".../abre.py").read())
    with casa.dentro(): A.testa("idle")"""
import json
import math
import os
import runpy

import bpy
import numpy as np
from mathutils import Matrix, Vector

import corpo as C

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = __import__("tempfile").gettempdir().replace("\\", "/") + "/besta"
FPS, GRAU, K, DIST = 60, math.pi / 180, C.K, C.DIST
ORDEM = ["idle", "look", "throw_low", "throw_spin", "throw_high", "react", "attack", "damage", "laugh", "hurt", "magic_j", "magic_q", "magic_k", "monster", "numeral"]
CHEGA = {"": None, "lin": "LINEAR", "salto": "CONSTANT", "passa": "BACK", "quica": "BOUNCE", "mola": "ELASTIC",
         "sai": (.22, .68, 0), "sai4": (.16, .84, 0), "vai": (.42, .42, 0), "vai4": (.62, .62, 0), "entra": (.55, .20, 1.9), "entra4": (.72, .14, 2.8)}
LUGAR = {"x": ("location", 0, 1), "z": ("location", 1, 1), "y": ("location", 2, 1), "gira": ("rotation_euler", 2, GRAU), "vira": ("rotation_euler", 1, GRAU), "tomba": ("rotation_euler", 0, GRAU)}
OSSO = {"corpo": "Corpo", "olhos": "Olhos", "olhoE": "OlhoE", "olhoD": "OlhoD", "boca": "Boca", "lingua": "Lingua", "carta1": "Carta1", "carta2": "Carta2", "carta3": "Carta3"}
LENTE = {"Hips": "Corpo", "Head": "Boca", "RightHand": "D2", "RightForeArm": "L6", "RightArm": "L2", "LeftHand": "OlhoE", "LeftForeArm": "Olhos"}
VOO = 20                                             # quadros da carta no ar

# ---------- lingua ----------
MEIO = np.array([(0, .50), (.01, .66), (-.075, .82), (-.06, .99), (.05, 1.13), (.10, 1.28), (.13, 1.42)])      # o repouso aprovado


def _repouso():
    p = np.vstack([2 * MEIO[0] - MEIO[1], MEIO, 2 * MEIO[-1] - MEIO[-2]])
    q = []
    for a, b, c, d in zip(p[:-3], p[1:-2], p[2:-1], p[3:]):
        u = np.linspace(0, 1, 24, endpoint=False)[:, None]
        q.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3))
    q = np.vstack(q + [p[-2:-1]])
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
    k = C.S0 * s[-1]
    j = np.c_[np.interp(k, s, q[:, 0]), np.interp(k, s, q[:, 1])]
    d = np.diff(j, axis=0)
    return np.arctan2(d[:, 0], d[:, 1])


REST = _repouso()
_n = np.arange(C.NL)
_b = lambda c, m: np.cumsum(np.clip(1 - np.abs(_n - c) / m, 0, 1) / np.clip(1 - np.abs(_n - c) / m, 0, 1).sum())
SOMA1, SOMA2 = _b(2.8, 3.2), _b(7.0, 3.6)            # como as duas curvas se repartem ao longo dela
DR = [np.array([(b[0] - a[0]) * K, -(b[1] - a[1]) * C.COMP * K]) for a, b in zip(C.DENTE[:-1], C.DENTE[1:])]
R2 = lambda a: np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])


def estira(v):
    """O garfo e a largura nao esticam tanto quanto o comprimento."""
    return float(np.clip(v, .05, 1) if v < 1 else 1 + (min(v, 3) - 1) * .16), 1 / max(1, v) ** .30


def cadeia(v):
    """Pose de cada pedaco no plano da lingua: {osso: (x, z, giro, larga, comp, para quem ve)}; v = canais, angulos em graus."""
    th = (v["ang"] + v["c1"] * SOMA1 + v["c2"] * SOMA2 + v["onda"] * np.sin(v["fase"] * GRAU - _n * .8) * (_n + 1) / C.NL) * GRAU + v["s"] * REST
    g, fina = estira(v["comp"])
    larga = v["larga"] * fina
    p, y, out = np.zeros(2), 0.0, {}
    cm, sm = math.cos(v["mira"] * GRAU), math.sin(v["mira"] * GRAU)
    for i in range(C.NL):
        out["L%d" % (i + 1)] = (p[0], p[1], th[i], larga, v["comp"] * cm, y)
        d = (C.S0[i + 1] - C.S0[i]) * C.COMP * K * v["comp"]
        p, y = p + R2(th[i]) @ [0, -d * cm], y + d * sm
    t = th[-1]
    for l, s in (("D", 1), ("E", -1)):
        h = p + R2(t) @ [C.DENTE[0][0] * K * larga * s, 0]
        a = t + s * v["garfo"] * GRAU * .55
        out[l + "1"] = (h[0], h[1], a, larga, g, y)
        h = h + R2(a) @ [DR[0][0] * larga * s, DR[0][1] * g]
        a = t + s * v["garfo"] * GRAU * 1.35
        out[l + "2"] = (h[0], h[1], a, larga, g, y)
        d = h + R2(a) @ [DR[1][0] * larga * s, DR[1][1] * g]
        out[l + "p"] = (d[0], d[1], a, 1, 1, y)
    out["fim"] = (p[0], p[1], t, larga, g, y)
    return out if sm < 1e-3 else perto(out)


def perto(c):
    """O que vem para quem ve cresce na tela; a fita continua no plano, para nao se cortar com ela mesma."""
    r = np.array([0, -C.RAIZ * K])
    d = {o: DIST / (DIST - min(v[5], 6)) for o, v in c.items()}
    q = {o: (np.array(v[:2]) + r) * d[o] - r for o, v in c.items()}
    ordem = ["L%d" % (i + 1) for i in range(C.NL)] + ["fim"]
    out = {o: (q[o][0], q[o][1], v[2], v[3] * d[o], v[4] * d[o], v[5]) for o, v in c.items()}
    for a, b in zip(ordem[:-1], ordem[1:]):
        i = int(a[1:]) - 1
        s = q[b] - q[a]
        n = np.hypot(*s)
        if n > 1e-5:
            g = math.atan2(s[0], -s[1])
            g += round((c[a][2] - g) / math.tau) * math.tau
            out[a] = (q[a][0], q[a][1], g, c[a][3] * d[a], n / ((C.S0[i + 1] - C.S0[i]) * C.COMP * K), c[a][5])
    return out


REPOUSO_L = {"L%d" % (i + 1): (0, -C.S0[i] * C.COMP * K) for i in range(C.NL)}
REPOUSO_L.update({l + str(i + 1): (C.DENTE[i][0] * s * K, -C.DENTE[i][1] * C.COMP * K) for l, s in (("D", 1), ("E", -1)) for i in (0, 1)})


def abre_canal(c, v):
    """Um canal do gesto vira um ou mais (osso, propriedade, indice, valor)."""
    peca, _, q = c.partition(".")
    osso = OSSO[peca]
    if peca == "lingua" and q in C.PADRAO:
        return [(osso, '["%s"]' % q, -1, v)]
    if peca == "boca" and q in C.BOCA_FORMAS:
        return [("Labio", '["%s"]' % q, -1, v)]
    if peca in ("olhos", "olhoE", "olhoD") and q in C.OLHO_FORMAS:
        return [(o, '["%s"]' % q, -1, v) for o in (("OlhoE", "OlhoD") if peca == "olhos" else (osso,))]
    if q == "frente":
        return [(osso, '["frente"]', -1, v)]
    if q in LUGAR:
        p, i, f = LUGAR[q]
        return [(osso, p, i, v * f)]
    if q in ("s", "sx", "sz"):
        return [("Labio" if peca == "boca" else osso, "scale", i, v) for i in {"s": (0, 1, 2), "sx": (0,), "sz": (1,)}[q]]
    raise ValueError("canal desconhecido: " + c)


VOLTA = "lingua.ang 0 lingua.c1 0 lingua.c2 0 lingua.comp 1 lingua.mira 0 lingua.garfo 0 lingua.larga 1 lingua.s 1 "       # a lingua no repouso


def neutro(o, p, i=-1):
    if o == "Lingua" and p[0] == "[":
        return C.PADRAO[p[2:-2]]
    return 1.0 if p == "scale" and not o.startswith("Carta") else 0.0


class Gesto:
    def __init__(self, dur, laco=False, solta=None, mole=1.0, batida=None):
        self.dur, self.laco, self.solta, self.mole, self.batida = dur, laco, solta, mole, batida
        self.canais, self.nomes, self.cola, self.voo, self.antes = {}, {}, [], {}, {}
        self.N = int(round(dur * FPS)) + 1

    def q(self, t):
        return int(round(t * FPS)) + 1

    def k(self, t, texto, chega=""):
        f = self.q(t)
        tok = texto.replace(",", " ").split()
        if len(tok) % 2:
            raise ValueError("canal sem valor em %.2f: %s" % (t, texto))
        if f > self.N:
            raise ValueError("chave em %.2f passa do fim (%.2f)" % (t, self.dur))
        CHEGA[chega]
        for c, v in zip(tok[::2], tok[1::2]):
            for o, p, i, x in abre_canal(c, float(v)):
                self.canais.setdefault((o, p, i), {})[f] = (x, chega)
                self.nomes.setdefault(c.partition(".")[0], set()).add((o, p, i))
        return self

    def h(self, t, pecas):
        """Segura o ultimo valor destas pecas ate t."""
        f = self.q(t)
        for p in pecas.replace(",", " ").split():
            for c in self.nomes.get(p, ()):
                antes = [q for q in self.canais[c] if q < f]
                if antes and f not in self.canais[c]:
                    self.canais[c][f] = (self.canais[c][max(antes)][0], "")
        return self

    def treme(self, t0, t1, canal, forca, passo=.04, cai=True):
        n = max(2, int(round((t1 - t0) / passo)))
        base = {}
        for o, p, i, _ in abre_canal(canal, 0.0):
            q = {f: v for f, (v, _) in self.canais.get((o, p, i), {}).items() if f <= self.q(t0)}
            base[(o, p, i)] = q[max(q)] if q else neutro(o, p, i)
        for j in range(n + 1):
            w = 0 if j in (0, n) else (1 if j % 2 else -1) * (1 - j / n * .8 if cai else 1)
            for o, p, i, x in abre_canal(canal, forca * w):
                self.canais.setdefault((o, p, i), {})[self.q(t0 + (t1 - t0) * j / n)] = (base[(o, p, i)] + x, "")
                self.nomes.setdefault(canal.partition(".")[0], set()).add((o, p, i))
        return self

    def alcanca(self, t, x, z, y=0.0, c1=0.0, c2=0.0, chega="vai", garfo=0.0, abre=0.0, mais=""):
        """Leva o fim da lingua ao ponto (x, z) do rosto, y para quem ve, com as curvas pedidas; abre = quanto a boca esta aberta ali."""
        v = dict(C.PADRAO, c1=c1, c2=c2, s=0.0)
        p = np.array(cadeia(v)["fim"][:2])
        z = z + (C.RAIZ + .24 * abre) * K
        plano, fundo = math.hypot(x, z) / np.linalg.norm(p), y / (C.S0[-1] * C.COMP * K)
        comp, mira = math.hypot(plano, fundo), math.degrees(math.atan2(fundo, plano))
        ang = math.degrees(math.atan2(x, -z) - math.atan2(p[0], -p[1]))
        antes = {q: x for q, (x, _) in self.canais.get(("Lingua", '["ang"]', -1), {}).items() if q < self.q(t)}
        perto = antes[max(antes)] if antes else 0.0
        ang += round((perto - ang) / 360) * 360              # pelo caminho curto a partir de onde ela esta
        return self.k(t, "lingua.ang %.3f lingua.c1 %.3f lingua.c2 %.3f lingua.comp %.4f lingua.mira %.3f lingua.garfo %.2f lingua.s 0 %s" % (ang, c1, c2, comp, mira, garfo, mais), chega)

    def lambe(self, t, dur=.52, alto=-.04, lado=1):
        """De uma presa a outra por cima do labio. A lingua tem de estar recolhida (comp 0) em t e termina recolhida."""
        z = "lingua.c1 0 lingua.c2 0 lingua.garfo 0 lingua.mira 0 lingua.s 0 "
        self.k(t, "lingua.comp 0 lingua.ang %d %s lingua.frente 1" % (-96 * lado, z), "salto")
        for u, x, h, c, g in ((.24, -.62, alto - .06, -34, -8), (.44, -.26, alto + .05, -14, -14), (.62, .26, alto + .05, 14, -14), (.80, .64, alto - .06, 34, -8)):
            self.alcanca(t + dur * u, x * lado, h, c1=c * lado, c2=c * 1.2 * lado, garfo=g, chega="vai" if u < .3 else "")
        self.k(t + dur, "lingua.comp 0", "entra")
        self.k(t + dur + 1 / 60, "lingua.ang 0 lingua.frente 0 " + z, "salto")
        return self

    def gruda(self, i, t0, t1, onde="garfo", dist=.28, gira=0.0, entra=3, y=-.05, fixo=False):
        """A carta i anda presa: garfo (as duas pontas), D ou E (uma ponta) ou boca (nos dentes). fixo = nao gira junto."""
        self.cola.append((i, self.q(t0), self.q(t1), onde, dist, gira * GRAU, entra, y, fixo))
        return self

    def espera(self, i, t0, vem=(0, 0), leva=.14):
        """A carta ja esta la, parada, desde t0, no ponto em que a lingua vai pega-la; pode chegar deslizando de vem (x, z)."""
        self.antes[i] = (self.q(t0), np.array(vem, float), max(1, int(round(leva * FPS))))
        return self

    def lanca(self, i, alvo=(0, -3.2, 3.2), volta=540, quadros=VOO, some=20, deita=.58, forca=.15):
        """Depois de solta, a carta voa no rumo em que ia ate o alvo (x, z, y) e some."""
        self.voo[i] = (np.array(alvo, float), volta * GRAU, quadros, some, deita, forca)
        return self


def arm():
    return next(o for o in bpy.context.scene.objects if o.type == "ARMATURE" and o.name.startswith("Besta"))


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


def cria(nome):
    g = runpy.run_path(os.path.join(AQUI, "gestos", nome + ".py"), init_globals={"Gesto": Gesto, "np": np, "math": math, "VOLTA": VOLTA})["G"]
    a = arm()
    a.animation_data_create()
    a.animation_data.action = None
    velha = bpy.data.actions.get("mv_" + nome)
    if velha:
        bpy.data.actions.remove(velha)
    act = bpy.data.actions.new("mv_" + nome)
    act.use_fake_user = True
    a.animation_data.action = act
    avisos = []
    todos = {(o, p, i) for o in list(OSSO.values()) + ["Labio"] for p in ("location", "rotation_euler", "scale") for i in (0, 1, 2)}
    todos |= {("Olho" + l, '["%s"]' % q, -1) for q in C.OLHO_FORMAS for l in "ED"} | {("Labio", '["%s"]' % q, -1) for q in C.BOCA_FORMAS}
    todos |= {("Lingua", '["%s"]' % q, -1) for q in C.PADRAO} | {("Carta%d" % i, '["frente"]', -1) for i in (1, 2, 3)}
    for c in sorted(todos | set(g.canais)):
        o, p, i = c
        ks = dict(g.canais.get(c, {}))
        n = neutro(o, p, i)
        if ks and min(ks) > 22 and not g.laco:       # quieto ate perto da primeira chave
            ks[min(ks) - 14] = (n, "")
        ks.setdefault(1, (n, ""))
        if g.laco:
            ks[g.N] = (ks[1][0] if c != ("Lingua", '["fase"]', -1) else ks.get(g.N, ks[1])[0], ks.get(g.N, (0, ""))[1])
        elif len(ks) > 1 or ks[1][0] != n:
            u = max(ks)
            if abs(ks[u][0] - n) > 1e-4 and not o.startswith("Carta") and p != '["fase"]':
                avisos.append("%s %s nao volta ao repouso (fica em %.2f)" % (o, p + ("[%d]" % i if i >= 0 else ""), ks[u][0] / (GRAU if p == "rotation_euler" else 1)))
        fc = curva(act, o, p, i)
        fs = sorted(ks)
        if not g.laco and p != '["fase"]' and c in g.canais and not o.startswith("Carta"):
            for f0, f1 in zip(fs[:-1], fs[1:]):              # duas chaves distantes: ele espera quieto e so entao vai, em vez de deslizar
                if f1 - f0 > 26 and abs(ks[f1][0] - ks[f0][0]) > 1e-4:
                    ks[f1 - 16] = (ks[f0][0], "")
            fs = sorted(ks)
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
    act["solta"], act["laco"], act["batida"] = g.solta or 0.0, g.laco, g.batida or 0.0
    act.use_frame_range, act.frame_start, act.frame_end, act.use_cyclic = True, 1, g.N, g.laco
    malhas(False)
    amolece(g, act)
    if g.cola or g.voo:
        cartas(g, act)
    malhas(True)
    sc.frame_set(1)
    return g, avisos


def le(act, o, p, i, N):
    fc = curva(act, o, p, i)
    return np.array([fc.evaluate(f + 1) for f in range(N)])


def amolece(g, act):
    """Da os canais a pose de cada pedaco da lingua; o meio e a ponta chegam atrasados, como mola, puxados pelo balanco do rosto."""
    a, sc, N, dt = arm(), bpy.context.scene, g.N, 1 / FPS
    v = {q: le(act, "Lingua", '["%s"]' % q, -1, N) for q in C.PADRAO}
    c = v["comp"]                                    # curta demais ela e so um farrapo sob a boca: abaixo de .55 recolhe de vez
    u = np.clip((c - .30) / .25, 0, 1)
    v["comp"] = np.where(c < .55, c * u * u * (3 - 2 * u), c)
    abre, cheia = le(act, "Labio", '["abre"]', -1, N), le(act, "Labio", '["cheia"]', -1, N)
    u = np.clip((abre - .20) / .18, 0, 1)
    frente = np.clip(np.maximum(v["frente"], u * u * (3 - 2 * u)), 0, 1)
    for prop, i, x in (("location", 2, frente * .42), ("location", 1, -.24 * K * np.clip(abre, 0, 1.2))):
        fc = curva(act, "Lingua", prop, i)
        x = x + np.array([fc.evaluate(f + 1) for f in range(N)])
        densa(fc, x)
    P, T = np.zeros((N, 2)), np.zeros(N)
    for f in range(N):
        sc.frame_set(f + 1)
        b = a.pose.bones["Lingua"]
        P[f] = b.head.x, b.head.z
        x = a.pose.bones["Boca"].x_axis
        T[f] = math.atan2(x.z, x.x)
    T = np.unwrap(T) + (v["ang"] + .5 * v["c1"]) * GRAU
    vezes = 2 if g.laco else 1
    volta = lambda x: np.concatenate([x[:-1]] * vezes + [x[-1:]]) if g.laco else x
    ps, th, comp = volta(P), volta(T), volta(v["comp"])
    n = len(ps)
    ac, aa = np.zeros((n, 2)), np.zeros(n)
    ac[1:-1] = (ps[2:] - 2 * ps[1:-1] + ps[:-2]) / dt ** 2
    aa[1:-1] = (th[2:] - 2 * th[1:-1] + th[:-2]) / dt ** 2
    saidas = []
    for forca, w, amort in ((.55, 15.0, .42), (1.0, 11.0, .34)):       # meio e ponta
        x = vel = 0.0
        out = np.zeros(n)
        for f in range(n):
            lado = np.array([math.cos(th[f]), math.sin(th[f])])
            puxa = float(np.clip((-(ac[f] @ lado) * .75 - aa[f] * .22) * forca, -150, 150))
            for _ in range(4):
                vel += (puxa - 2 * amort * w * vel - w * w * x) * dt / 4
                x += vel * dt / 4
            out[f] = x
        out = np.tanh(out * g.mole / .8) * .8 * np.clip(comp, 0, 1)
        saidas.append(np.degrees(out[-N:] if g.laco else out * np.clip((n - 1 - np.arange(n)) / 10, 0, 1)))
    v["c1"], v["c2"] = v["c1"] + saidas[0], v["c2"] + saidas[1]
    pose = [cadeia({q: float(x[f]) for q, x in v.items()}) for f in range(N)]
    for o, (x0, z0) in REPOUSO_L.items():
        m = np.array([p[o] for p in pose])
        for prop, i, x in (("location", 0, m[:, 0] - x0), ("location", 1, m[:, 1] - z0), ("rotation_euler", 2, m[:, 2]), ("scale", 0, m[:, 3]), ("scale", 1, m[:, 4]), ("scale", 2, np.ones(N)), ("location", 2, m[:, 5] * .02)):
            fc = curva(act, o, prop, i)
            densa(fc, x)
            if g.laco:
                fc.modifiers.new("CYCLES")
    g.pose = pose


def cartas(g, act):
    """Cartas grudadas na lingua ou nos dentes, e o voo depois de soltas (no jogo vale a carta de verdade)."""
    a, sc, N = arm(), bpy.context.scene, g.N
    quais = sorted({c[0] for c in g.cola} | set(g.voo))
    canais = [("location", 0), ("location", 1), ("location", 2), ("rotation_euler", 2)]
    livre = {i: np.stack([le(act, "Carta%d" % i, p, j, N) for p, j in canais], 1) for i in quais}
    peso = {i: np.zeros(N) for i in quais}
    alvo, tam = {i: np.zeros((N, 4)) for i in quais}, {i: np.ones(N) for i in quais}
    for f in range(N):
        cola = [c for c in g.cola if c[1] - c[6] <= f + 1 <= c[2]]
        if not cola:
            continue
        sc.frame_set(f + 1)
        for i, f0, f1, onde, dist, gira, entra, y, fixo in cola:
            if onde == "boca":
                b = a.pose.bones["Boca"]
                M = b.matrix
                cresce = 1.0
                p = M @ Vector((0, -dist, y))
                gz = math.atan2(b.x_axis.z, b.x_axis.x)
            else:
                M = a.pose.bones["Lingua"].matrix
                h = g.pose[f]["fim" if onde == "garfo" else onde + "p"]
                p = M @ Vector((h[0] + math.sin(h[2]) * dist, h[1] - math.cos(h[2]) * dist, h[5] * .02 + y))
                cresce = DIST / (DIST - min(h[5], 6))
                d = M.to_3x3() @ Vector((math.sin(h[2]), -math.cos(h[2]), 0))
                gz = math.atan2(d.x, -d.z)
            u = float(np.clip((f + 1 - f0 + entra) / entra, 0, 1)) if entra else 1.0
            u = u * u * (3 - 2 * u)
            q = np.array([p.x, p.z, -p.y, (0 if fixo else gz) + gira])
            if peso[i][f]:                                       # ja presa em outro lugar: passa de um para o outro
                q[3] += round((alvo[i][f, 3] - q[3]) / math.tau) * math.tau
                alvo[i][f] += (q - alvo[i][f]) * u
                tam[i][f] += (cresce - tam[i][f]) * u
            else:
                alvo[i][f], tam[i][f] = q, 1 + (cresce - 1) * u
            peso[i][f] = max(peso[i][f], u)
    for i in quais:
        w, m = peso[i][:, None], alvo[i]
        ok = np.flatnonzero(peso[i] > 0)
        for a0, b0 in zip(np.r_[ok[:1], ok[1:][np.diff(ok) > 1]], np.r_[ok[:-1][np.diff(ok) > 1], ok[-1:]]):
            m[a0:b0 + 1, 3] = np.unwrap(m[a0:b0 + 1, 3])
            m[a0:b0 + 1, 3] += round((livre[i][a0, 3] - m[a0, 3]) / math.tau) * math.tau
        out = livre[i] * (1 - w) + m * w
        if len(ok) and i not in g.voo and not any(f > ok[-1] + 1 for f in g.canais.get(("Carta%d" % i, "location", 0), {})):
            out[ok[-1] + 1:] = out[ok[-1]]                   # solta sem destino, ela fica onde estava
            u = np.clip((np.arange(ok[-1] + 1, N) - ok[-1]) / 6, 0, 1)
            out[ok[-1] + 1:, 2] -= getattr(g, "afunda", 0) * u * u * (3 - 2 * u)      # deitada na mesa, a lingua sai por cima dela
        s = le(act, "Carta%d" % i, "scale", 0, N)
        s = np.where(s < .04, 0, np.where(s < .8, .44 + .45 * s, s))    # entra e sai ja com cara de carta, nunca como um ponto
        if i in g.antes and len(ok):
            f0, vem, leva = g.antes[i]
            u = np.clip((np.arange(f0 - 1, ok[0]) - f0 + 2) / leva, 0, 1)[:, None]
            out[f0 - 1:ok[0]] = out[ok[0]]
            out[f0 - 1:ok[0], :2] += vem * (1 - u) ** 3
            tam[i][f0 - 1:ok[0]] = tam[i][ok[0]]
        s = s * tam[i]
        deita = np.ones(N)
        if i in g.voo:
            fim, volta, quadros, some, chato, forca = g.voo[i]
            f1 = max(c[2] for c in g.cola if c[0] == i) - 1
            vel = out[f1] - out[f1 - 1]
            vel[:3] *= min(1, forca / max(1e-6, np.linalg.norm(vel[:3])))
            reto = round((out[f1, 3] + math.copysign(volta, vel[3] or 1)) / math.tau) * math.tau
            fim = np.r_[fim, reto]
            for j in range(1, N - f1):
                u = min(1, j / quadros)
                q = u * u * (3 - 2 * u)
                out[f1 + j] = out[f1] * (1 - q) + fim * q + vel * quadros * u * (1 - u) ** 2
                s[f1 + j] = (s[f1] * (1 - q) + q) * (j < quadros + some)
                deita[f1 + j] = 1 - (1 - chato) * q
        for (p, j), x in zip(canais, out.T):
            densa(curva(act, "Carta%d" % i, p, j), x)
        for j in range(3):
            densa(curva(act, "Carta%d" % i, "scale", j), s * (deita if j == 1 else 1))


def usa(nome):
    a = arm()
    act = bpy.data.actions["mv_" + nome]
    a.animation_data_create()
    a.animation_data.action, a.animation_data.action_slot = act, act.slots[0]
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, int(act.frame_range[1])
    return act


PONTOS = {"olhoE": "OlhoE", "olhoD": "OlhoD", "boca": "Boca", "lingua": "L10", "garfoD": "D2", "garfoE": "E2", "carta1": "Carta1", "carta2": "Carta2", "carta3": "Carta3"}


def confere(nome):
    """Pulos de um quadro para o outro, saidas do quadro e trancos."""
    act, a, sc = usa(nome), arm(), bpy.context.scene
    N = int(act.frame_range[1])
    malhas(False)
    T, vista = {k: np.zeros((N, 3)) for k in PONTOS}, {k: np.ones(N) for k in PONTOS}
    for f in range(N):
        sc.frame_set(f + 1)
        for k, o in PONTOS.items():
            b = a.pose.bones[o]
            T[k][f] = b.head
            vista[k][f] = b.scale[1] if k[0] in "clg" and k != "boca" else 1
    malhas(True)
    av = []
    for k, p in T.items():
        some = vista[k] < .05
        if some.all():
            continue
        p = p.copy()
        p[some] = np.nan
        tela = np.c_[p[:, 0:1], p[:, 2:3]] * (9.0 / (9.0 + p[:, 1:2]))
        v = np.linalg.norm(np.diff(tela, axis=0), axis=1)
        ruim = [int(i) + 2 for i in np.flatnonzero(np.nan_to_num(v) > .46)]
        if ruim:
            av.append("%s anda mais de .46 em 1 quadro: %s" % (k, ruim[:12]))
        ac = np.linalg.norm(tela[2:] - 2 * tela[1:-1] + tela[:-2], axis=1)
        ruim = [int(i) + 2 for i in np.flatnonzero(np.nan_to_num(ac) > .32)]
        if ruim:
            av.append("%s muda de velocidade de repente: %s" % (k, ruim[:12]))
        fora = [int(i) + 1 for i in np.flatnonzero(np.abs(np.nan_to_num(tela)).max(1) > 2.35)]
        if fora and not k.startswith("carta"):
            av.append("%s sai do quadro: %d a %d" % (k, fora[0], fora[-1]))
    return av


def lente(nome):
    """Motion Lens na acao: nota e alertas altos e medios."""
    import motion_lens as L
    act, sc = usa(nome), bpy.context.scene
    N = int(act.frame_range[1])
    malhas(False)
    sc.motion_lens_ground_z = -10.0
    sc.motion_lens_analyze_color = False
    sc.motion_lens_bone_map = json.dumps(LENTE)
    pasta = os.path.join(SAIDA, "lens")
    os.makedirs(pasta, exist_ok=True)
    sc.motion_lens_output_dir = pasta
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": N, **({"loop_tolerance": .01} if act["laco"] else {})})
    r = L.analyze_motion(bpy.context, armature_name=arm().name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
    with open(os.path.join(pasta, nome + ".txt"), "w", encoding="utf-8") as h:
        h.write(L.build_report(bpy.context, analysis=r))
    malhas(True)
    al = {}
    for i in r.all_issues:
        if i.severity in ("ALTO", "MEDIO"):
            al.setdefault("%s %s" % (i.severity, i.kind), []).append((i.frame, i.bone))
    return r.overall_score, r.contract.get("violations"), al


NUM = {c: [int(x, 2) for x in s.split()] for c, s in {"0": "111 101 101 101 111", "1": "010 110 010 010 111", "2": "111 001 111 100 111", "3": "111 001 111 001 111", "4": "101 101 111 001 001",
                                                     "5": "111 100 111 001 111", "6": "111 100 111 101 111", "7": "111 001 010 010 010", "8": "111 101 111 101 111", "9": "111 101 111 001 111"}.items()}


def numero(im, n, x, y, e=2):
    for c in str(n):
        for l, b in enumerate(NUM[c]):
            for k in range(3):
                if b >> (2 - k) & 1:
                    im[y + l * e:y + l * e + e, x + k * e:x + k * e + e] = (.94, .91, .84)
        x += 4 * e


def pinta(f, tam):
    """Um quadro da cena sobre o fundo do jogo, 0..1, de cima para baixo."""
    sc = bpy.context.scene
    sc.render.resolution_percentage = max(1, round(tam * 100 / sc.render.resolution_x))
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
    sc.render.resolution_percentage = 100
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


def folha(nome, quadros=None, passo=4, cel=240, colunas=8, saida=None):
    act = usa(nome)
    quadros = quadros or list(range(1, int(act.frame_range[1]) + 1, passo))
    ims = [pinta(f, cel) for f in quadros]
    out = np.zeros((-(-len(ims) // colunas) * (cel + 3), colunas * (cel + 3), 3), np.float32) + .17
    for i, (f, im) in enumerate(zip(quadros, ims)):
        im = np.ascontiguousarray(im)
        numero(im, f, 5, 4)
        y, x = (i // colunas) * (cel + 3), (i % colunas) * (cel + 3)
        im = im[:cel, :cel]
        out[y:y + im.shape[0], x:x + im.shape[1]] = im
    p = saida or os.path.join(SAIDA, nome + ".png")
    salva(out, p)
    return p


def testa(nome, passo=4, cel=240, colunas=8, quadros=None, lens=True):
    g, av = cria(nome)
    av += confere(nome)
    print("GESTO %s: %d quadros, %.2f s%s" % (nome, g.N, g.dur, ", laco" if g.laco else ""))
    for x in av:
        print("  AVISO", x)
    if lens:
        nota, viola, al = lente(nome)
        print("  LENS nota %.1f, contrato %s" % (nota, viola or "ok"))
        print("    " + "; ".join("%s %s" % (k, sorted({f for f, _ in v})[:12]) for k, v in al.items() if k.startswith("ALTO") or "pop" in k))
    print("  FOLHA", folha(nome, quadros, passo, cel, colunas))


GRANDE, ACIMA = (1312, 1520), 520                     # quadro final em pixels (200 por unidade) e a linha do centro do rosto


def grava(nome, de=1, ate=None):
    """Quadros finais, com folga em volta e embaixo para a carta sair voando, fundo transparente."""
    act, sc = usa(nome), bpy.context.scene
    cam = sc.camera.data
    larga = GRANDE[0] / C.UNID
    cam.sensor_fit, cam.lens, cam.shift_y = "HORIZONTAL", 36 * DIST / larga, (ACIMA - GRANDE[1] / 2) / GRANDE[0]
    sc.render.resolution_x, sc.render.resolution_y = GRANDE
    ate = min(ate or 10 ** 6, int(act.frame_range[1]))
    pasta = os.path.join(SAIDA, "quadros", nome)
    os.makedirs(pasta, exist_ok=True)
    sc.render.resolution_percentage = 100
    for f in range(de, ate + 1):
        sc.frame_set(f)
        sc.render.filepath = os.path.join(pasta, "%04d.png" % f)
        bpy.ops.render.render(write_still=True)
