"""Movimento do corpo com volume. As chaves viram curvas em numpy e sao gravadas quadro a quadro nos ossos.

    M = Mov(17); M.k(1.2, "corpo.tomba 80 aba.plana 1"); M.grava(arm, "mv_ensaio")

Chegada em cada chave: nada = passa por ela sem parar (para so nos extremos); para; entra (acelera ate bater); sai (arranca e freia); salto.
CANAIS, em graus e unidades do icone
  corpo: x z y(+ = para quem ve) gira(+ = direita) tomba(+ = topo para quem ve) vira eixo(0 = roda na base, 1 = no meio do corpo) estica
  giro.vira: roda em volta do proprio eixo, mesmo tombado
  copa: x z y gira tomba vira longo largo raiz meio ponta(+ = direita) fr fm fp(+ = para quem ve) reta(1 = sem curva) onda fase bolo bola
  aba: x z y gira tomba vira s abre sorri plana aro olho onda
  estrela: x z y gira tomba vira s orbita(graus em volta do chapeu)"""
import math

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

import corpo as C
import prova as P

FPS, G = 60, math.pi / 180
NB = C.NB
ESP = C.F["espinha"]
SEG = np.diff(ESP, axis=0)
CURVA = np.diff(np.unwrap(np.arctan2(SEG[:, 0], SEG[:, 1])))                 # dobra do icone em cada junta, + = direita
TJ = C.F["tb"][1:-1]


def onde(c, w):
    b = np.where(np.abs(TJ - c) < w, np.cos((TJ - c) / w * math.pi / 2) ** 2, 0)
    return b / b.sum()


BASE = np.stack([onde(.26, .24), onde(.52, .30), onde(.86, .34)])
PADRAO = {"copa.largo": 1.0, "aba.s": 1.0, "estrela.s": 1.0, "copa.bola": .5}


class Mov:
    MOLA = 0

    def __init__(self, dur):
        self.N, self.c = int(round(dur * FPS)) + 1, {}

    def k(self, t, txt, chega=""):
        w = txt.split()
        for c, v in zip(w[::2], w[1::2]):
            self.c.setdefault(c, {})[t] = (float(v), chega)

    def v(self, c):
        n, ks = PADRAO.get(c, 0.0), dict(self.c.get(c, {}))
        ks.setdefault(0.0, (n, ""))
        ts = sorted(ks)
        T, V = np.array(ts), np.array([ks[t][0] for t in ts])
        if len(T) == 1:
            return np.full(self.N, V[0])
        d, h = np.diff(V) / np.diff(T), np.diff(T)
        m = np.zeros(len(T))
        for i in range(1, len(T) - 1):
            if d[i - 1] * d[i] > 0 and ks[ts[i]][1] == "" and ks[ts[i + 1]][1] in ("", "para"):
                a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
                m[i] = (a + b) / (a / d[i - 1] + b / d[i])
        x = np.arange(self.N) / FPS
        j = np.clip(np.searchsorted(T, x, side="right") - 1, 0, len(T) - 2)
        u = np.clip((x - T[j]) / h[j], 0, 1)
        a, b = 2 * u ** 3 - 3 * u ** 2 + 1, u ** 3 - 2 * u ** 2 + u
        y = a * V[j] + b * h[j] * m[j] + (1 - a) * V[j + 1] + (u ** 3 - u ** 2) * h[j] * m[j + 1]
        for i in range(len(ts) - 1):
            q, modo = j == i, ks[ts[i + 1]][1]
            if modo in ("entra", "sai", "salto"):
                w = u[q] ** 3 if modo == "entra" else 1 - (1 - u[q]) ** 3 if modo == "sai" else (u[q] >= 1) * 1.0
                y[q] = V[i] + (V[i + 1] - V[i]) * w
        return y

    def mola(self, forca, hz, freio):
        """Quanto a ponta fica para tras quando a base acelera."""
        w, x, vx, dt = math.tau * hz, 0.0, 0.0, 1 / FPS / 4
        out = np.zeros(self.N)
        for i in range(self.N):
            for _ in range(4):
                vx += (-w * w * x - 2 * freio * w * vx - forca[i]) * dt
                x += vx * dt
            out[i] = x
        return out

    def calcula(self):
        N, V = self.N, self.v
        r = {}
        inteiro = lambda y: y - 360 * np.r_[0, np.cumsum(np.round(np.diff(y) / 360))]       # a troca de 360 por 0 nao e movimento
        dois = lambda y: np.convolve(np.pad(np.gradient(np.gradient(inteiro(y))) * FPS * FPS, 3, mode="edge"), np.ones(7) / 7, "valid")
        # inercia da copa: no plano da tela e para o fundo
        lado = dois(V("corpo.gira") + V("copa.gira")) + 55 * dois(V("corpo.x") + V("copa.x"))
        funda = dois(V("corpo.tomba") + V("copa.tomba")) - 40 * dois(V("corpo.y") + V("copa.y"))
        if self.MOLA:                             # subir dobra a ponta para baixo, cair a levanta
            lado = lado + self.MOLA * 42 * dois(V("corpo.z") + V("copa.z") + .9 * V("corpo.estica"))
        solto = 1 - .75 * np.clip(V("copa.reta"), 0, 1)
        dobra = {}
        for i, (p, q, hz, f) in enumerate((("raiz", "fr", 5.2, .16), ("meio", "fm", 4.0, .30), ("ponta", "fp", 3.1, .42))):
            lim = (10, 24, 46)[i]
            m = [lim * np.tanh(self.mola(e * f, hz, .22 if self.MOLA else .30) / lim) * solto for e in (lado, funda)]
            dobra[i] = (V("copa." + p) + m[0], V("copa." + q) + m[1])
        plano = sum(dobra[i][0][:, None] * BASE[i] for i in range(3)) * G
        fundo = sum(dobra[i][1][:, None] * BASE[i] for i in range(3)) * G
        plano = plano - V("copa.reta")[:, None] * CURVA
        s = np.linspace(0, 1, NB - 1)
        fase = V("copa.fase")[:, None] * G - s * math.tau * 1.15
        plano = plano + V("copa.onda")[:, None] * np.cos(fase) * .30 * (.35 + s)
        e = V("corpo.estica")
        tb = (C.F["tb"][:-1] + C.F["tb"][1:]) / 2
        bolo = V("copa.bolo")[:, None] * np.exp(-((tb - V("copa.bola")[:, None]) / .11) ** 2)
        largo = (V("copa.largo") / np.sqrt(1 + e))[:, None] + bolo
        longo = np.repeat(((1 + V("copa.longo")) * (1 + e))[:, None], NB, 1)
        # a cauda afina e alonga sozinha; a base pode entrar no chao e deixar so a cauda
        b = np.arange(NB)
        fio, some = V("copa.fio")[:, None], np.clip(V("copa.some"), 0, 1)[:, None]
        w = np.clip((b - 4) / 5, 0, 1)
        w = w * w * (3 - 2 * w)
        baixo = 1 - np.clip((b - 7) / 4, 0, 1)
        largo = largo * (1 - .42 * np.clip(fio, 0, 1.4) * w) * (1 - .86 * some * baixo)
        longo = longo * (1 + 1.35 * fio * w) * (1 - .998 * some * baixo)
        for i, n in enumerate(C.CAUDA):
            z = np.zeros(N)
            r[n] = (np.zeros((N, 3)), np.stack([fundo[:, i - 1] if i else z, z, -plano[:, i - 1] if i else z], 1), np.stack([largo[:, i], longo[:, i], largo[:, i]], 1))

        def solido(o, extra=None):
            loc = np.stack([V(o + ".x"), V(o + ".z"), V(o + ".y")], 1)
            rot = np.stack([V(o + ".tomba"), V(o + ".vira"), -V(o + ".gira")], 1) * G
            return loc, rot

        loc, rot = solido("corpo")
        eixo, c = V("corpo.eixo"), Vector((.10, .15 - C.PIVO[1], 0))          # meio do corpo, visto da base
        for i in range(N):
            if eixo[i] and np.abs(rot[i]).max() > 1e-6:
                loc[i] += np.array(c - Euler(rot[i], "XYZ").to_matrix() @ c) * eixo[i]
        r["Corpo"] = (loc, rot, np.ones((N, 3)))
        z = np.zeros(N)
        r["Giro"] = (np.zeros((N, 3)), np.stack([z, V("giro.vira") * G, z], 1), np.ones((N, 3)))
        # desenho plano: quando sobe ou desce sem virar, a peca se inclina um nada e continua com a cara do icone
        def plano_de(o, k):
            loc, rot = solido(o)
            livre = np.clip(1 - (np.abs(rot[:, 0]) + np.abs(r["Corpo"][1][:, 0]) + np.abs(V("giro.vira") * G)) / (20 * G), 0, 1) * (1 - np.clip(k, 0, 1))
            cg, base = np.cos(V("corpo.gira") * G), {"aba": C.MEIO_ABA[1], "copa": -.40}[o]
            alto = r["Corpo"][0][:, 1] + C.PIVO[1] + cg * (base - C.PIVO[1] + V(o + ".z"))          # serve tambem de ponta-cabeca
            rot[:, 0] += np.arctan((C.ALTO - base - cg * (C.ALTO - alto)) / C.DIST) * livre
            return loc, rot

        r["Copa"] = (*plano_de("copa", V("copa.y") / 2), np.ones((N, 3)))
        r["Aba"] = (*plano_de("aba", V("aba.plana")), np.stack([V("aba.s") / np.sqrt(1 + e), V("aba.s"), V("aba.s")], 1))
        loc, rot = solido("estrela")
        o = V("estrela.orbita") * G
        loc[:, 0] += 1.32 * (np.cos(o) - 1)
        loc[:, 2] += 1.45 * np.sin(o)
        r["Estrela"] = (loc, rot, np.repeat(V("estrela.s")[:, None], 3, 1))
        contas = {("Aba", f): V("aba." + f) for f in C.FORMAS_ABA}
        contas.update(self.vistas(r, contas))
        fina = np.clip(sum(np.clip(contas[("Aba", f)], 0, 1) for f in C.FINAS), 0, 1)
        contas[("Aba", "xadrez")] = contas[("Aba", "vista")] * (1 - np.clip(fina * 1.6, 0, 1))
        contas[("Aba", "perfil")] = contas[("Aba", "perfil")] * (1 - np.clip(fina * 1.6, 0, 1))
        contas[("Aba", "furo")] = contas[("Aba", "vista")] * (1 - np.clip(contas[("Aba", "poca")] * 1.6, 0, 1))
        contas[("Aba", "base")] = (some[:, 0] < .30) * 1.0
        contas[("Aba", "copa")] = 1.0 - (some[:, 0] > .8) * (V("copa.longo") < -.60)
        contas[("Aba", "risco")] = np.clip(V("copa.risco"), 0, 1) if "copa.risco" in getattr(self, "passos", {}) else np.ones(N)
        return r, contas

    def vistas(self, r, contas):
        """As mesmas contas de prova.vista(), para todos os quadros."""
        arm = bpy.data.objects[self.arm]
        rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        N = self.N
        out = {("Aba", "vista"): np.zeros(N), ("Aba", "perfil"): np.zeros(N), **{("Estrela", k): np.zeros(N) for k in "flt"}}

        def mundo(nome, i):
            m = Matrix()
            for o in ({"Aba": ("Corpo", "Giro", "Aba")}.get(nome, (nome,))):
                loc, rot, esc = r[o]
                m = m @ rest[o] @ Matrix.LocRotScale(Vector(loc[i]), Euler(rot[i], "XYZ"), Vector(esc[i])) @ rest[o].inverted()
            return np.array(m)

        for i in range(N):
            m = mundo("Aba", i)
            p = P.BORDA[""] + sum(contas[("Aba", f)][i] * (P.BORDA[f] - P.BORDA[""]) for f in C.FORMAS_ABA)
            v, lado = P.rampa(P.area_vista(p @ m[:3, :3].T + m[:3, 3]), P.REPOUSO + .10, P.REPOUSO + .36), m[:3, 0] / np.linalg.norm(m[:3, 0])
            out[("Aba", "vista")][i], out[("Aba", "perfil")][i] = v, (1 - v) * P.rampa(abs(lado[0]), .80, .96)
            m = mundo("Estrela", i) @ np.array(rest["Estrela"])
            d = np.array([0, -C.DIST, C.ALTO]) - m[:3, 3]
            w = [abs(m[:3, e] @ d) / np.linalg.norm(m[:3, e]) for e in (2, 0, 1)]
            if r["Estrela"][2][i, 0] > .05:           # encolhida a nada, some: senao sobra um ponto do tamanho do traco
                out[("Estrela", "flt"[int(np.argmax(w))])][i] = 1.0
        return out

    def grava(self, arm, nome):
        self.arm = arm.name
        r, contas = self.calcula()
        velha = bpy.data.actions.get(nome)
        if velha:
            bpy.data.actions.remove(velha)
        act = bpy.data.actions.new(nome)
        ad = arm.animation_data or arm.animation_data_create()
        slot = act.slots.new("OBJECT", arm.name)
        saco = act.layers.new("Base").strips.new(type="KEYFRAME").channelbag(slot, ensure=True)
        q = np.arange(1, self.N + 1, dtype=np.float32)

        def curva(caminho, i, y, seco=False):
            fc = saco.fcurves.new(caminho, index=i) if i >= 0 else saco.fcurves.new(caminho)
            fc.keyframe_points.add(self.N)
            fc.keyframe_points.foreach_set("co", np.stack([q, y.astype(np.float32)], 1).ravel())
            fc.keyframe_points.foreach_set("interpolation", np.full(self.N, 0 if seco else 1, np.int32))
            fc.update()

        for o, trio in r.items():
            for p, m in zip(("location", "rotation_euler", "scale"), trio):
                for i in range(3):
                    curva('pose.bones["%s"].%s' % (o, p), i, m[:, i])
        for (o, p), y in contas.items():
            curva('pose.bones["%s"]["%s"]' % (o, p), -1, y, o == "Estrela" or p in ("base", "copa"))
        ad.action, ad.action_slot = act, slot
        sc = bpy.context.scene
        sc.frame_start, sc.frame_end = 1, self.N
        return act
