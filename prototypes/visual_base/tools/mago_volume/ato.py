"""Atuacao do Mago: cada gesto e uma fila de poses. Uma pose parte de onde a anterior parou, estala em poucos quadros e segura
sozinha ate a proxima; cada peca chega com o seu atraso, e a cauda, a aba e a estrela terminam depois do corpo.

    A = Ato(1.5)
    A.p(.10, 5, "corpo.estica -.4 copa.ponta 40", "sai4")      # em .10 s, em 5 quadros
    A.fim(1.0, 9)                                                # tudo volta ao icone

COMO CHEGA: vai, vai4 (para nas pontas); sai, sai4 (arranca e freia); entra, entra4 (acelera ate bater); lin; passa (passa um pouco e
volta); mola (passa e balanca ate parar). Canais: os de anima.py, mais copa.fio (so a cauda afina e alonga), copa.some (a base entra no
chao e sobra a cauda), copa.risco (0 = sem riscado), aba.boca/anel/lente/palp/poca, estrela.presa (1 = na ponta da cauda)."""
import math

import bpy
import numpy as np
from mathutils import Vector

import anima as M
import corpo as C

FPS, G = 60, math.pi / 180
ATRASO = {"copa.raiz": 1, "copa.meio": 3, "copa.ponta": 5, "copa.fr": 1, "copa.fm": 3, "copa.fp": 5, "copa.reta": 2, "aba": 1, "estrela": 4}
PADRAO = {**M.PADRAO, "copa.risco": 1.0}


def _mola(u):
    u = np.maximum(u, 0)
    return 1 - np.exp(-1.15 * u) * np.cos(math.pi / 2 * u)


JEITO = {"lin": lambda u: u, "vai": lambda u: u * u * (3 - 2 * u), "vai4": lambda u: u ** 3 * (u * (6 * u - 15) + 10),
         "sai": lambda u: 1 - (1 - u) ** 2.4, "sai4": lambda u: 1 - (1 - u) ** 4, "entra": lambda u: u ** 2.4, "entra4": lambda u: u ** 4,
         "passa": lambda u: 1 + 2.6 * (u - 1) ** 3 + 1.6 * (u - 1) ** 2}


class Ato(M.Mov):
    MOLA = 1

    def __init__(self, dur, vida=1.0, pausas=None):
        """pausas: {quadro: quantos quadros a pose segura ali}; tudo o que vem depois espera."""
        self.pausas = pausas or {}
        dur += sum(self.pausas.values()) / FPS
        self.N, self.dur, self.vida = int(round(dur * FPS)) + 1, dur, vida
        self.passos, self.alvo, self.soma = {}, {}, {}

    def quando(self, t):
        return t + sum(n for q, n in self.pausas.items() if q < t * FPS - 1e-6) / FPS

    def p(self, t, n, txt, jeito="vai", atraso=1.0):
        """No instante t, em n quadros, cada canal vai do ultimo valor pedido ate o novo."""
        t = self.quando(t)
        w = txt.split()
        assert len(w) % 2 == 0, txt
        for c, v in zip(w[::2], map(float, w[1::2])):
            de = self.alvo.get(c, PADRAO.get(c, 0.0))
            q = ATRASO.get(c, ATRASO.get(c.split(".")[0], 0)) * atraso
            self.passos.setdefault(c, []).append((t + q / FPS, n / FPS, v - de, jeito))
            self.alvo[c] = v

    def fim(self, t, n, jeito="vai", menos=""):
        """Volta ao icone tudo o que ainda esta fora dele."""
        for c, v in list(self.alvo.items()):
            r = PADRAO.get(c, 0.0)
            if abs(v - r) > 1e-9 and c.split(".")[0] not in menos.split() and c not in menos.split():
                self.p(t, n, "%s %g" % (c, r), jeito)

    def volta(self, t, canal, graus):
        """Depois de uma volta completa, o canal recomeca do zero sem desenrolar."""
        t = self.quando(t)
        self.soma[canal] = self.soma.get(canal, 0) - graus * (np.arange(self.N) / FPS >= t - 1e-6)
        self.alvo[canal] -= graus

    def treme(self, t0, t1, canal, quanto, hz=17, cresce=0):
        """Tremor de t0 a t1; cresce=1 aumenta, -1 morre."""
        t0, t1 = self.quando(t0), self.quando(t1)
        x = np.arange(self.N) / FPS
        u = np.clip((x - t0) / (t1 - t0), 0, 1)
        borda = np.clip(np.minimum(x - t0, t1 - x) * FPS / 2, 0, 1)
        f = u if cresce > 0 else 1 - u if cresce < 0 else 1
        self.soma[canal] = self.soma.get(canal, 0) + quanto * borda * f * np.sin(math.tau * hz * (x - t0))

    def v(self, c):
        x = np.arange(self.N) / FPS
        y = np.full(self.N, PADRAO.get(c, 0.0))
        for t0, d, dv, j in self.passos.get(c, ()):
            y += dv * (_mola((x - t0) / d) if j == "mola" else JEITO[j](np.clip((x - t0) / d, 0, 1)))
        y = y + self.soma.get(c, 0)
        # vida: o corpo respira, a cauda nunca para e a estrela boia fora de fase; ciclos inteiros, para emendar no Parado
        w = {"corpo.z": (.016, .50, 0), "copa.ponta": (3.4, .72, .6), "copa.meio": (1.2, .72, 0), "estrela.z": (.026, .62, 1.4)}.get(c)
        if w:
            n = max(1, round(w[1] * self.dur))
            y = y + self.vida * w[0] * (np.sin(math.tau * n * x / self.dur + w[2]) - math.sin(w[2]))
        r = PADRAO.get(c, 0.0)                    # os ultimos quadros encostam no icone exato
        k = np.clip((self.N - 1 - np.arange(self.N)) / 9, 0, 1)
        return r + (y - r) * k * k * (3 - 2 * k)

    def grava(self, arm, nome):
        act = super().grava(arm, nome)
        self.amarra(arm, act)
        return act

    def amarra(self, arm, act):
        """Os contatos da estrela. Rodar de novo depois do squash, que move a ponta e a aba."""
        presa = np.clip(self.v("estrela.presa"), 0, 1)
        if presa.max() > 0:
            self.prende(arm, act, presa)
        solta = np.clip(self.v("estrela.bandeja"), 0, 1)
        if solta.max() > 0:
            self.apoia(arm, act, solta)

    @staticmethod
    def cede(p, arm):
        """Onde o squash da Motion Lens leva o ponto p, neste quadro."""
        h = next((o for o in bpy.context.scene.objects if o.type == "ARMATURE" and o.name.startswith("ML_") and any(v == arm.name for v in o.values() if isinstance(v, str))), None)
        if not h:
            return p
        b = next(b for b in h.pose.bones if b.parent)
        return h.matrix_world @ b.matrix @ h.data.bones[b.name].matrix_local.inverted() @ p

    def apoia(self, arm, act, liga, folga=.34):
        """De ponta-cabeca a aba e uma bandeja: a estrela nunca a atravessa."""
        sc, saco = bpy.context.scene, act.layers[0].strips[0].channelbags[0]
        cs = [saco.fcurves.find('pose.bones["Estrela"].location', index=i) for i in range(2)]
        casa = arm.data.bones["Estrela"].matrix_local.translation
        for i in np.flatnonzero(liga > 0):
            sc.frame_set(int(i) + 1)
            m = arm.matrix_world @ arm.pose.bones["Aba"].matrix @ arm.data.bones["Aba"].matrix_local.inverted()
            a, b = (self.cede(m @ Vector((x, 0, C.MEIO_ABA[1])), arm) for x in (-1, 1))
            k = cs[1].keyframe_points[int(i)]
            x = casa[0] + cs[0].keyframe_points[int(i)].co[1]
            z = a[2] + (b[2] - a[2]) * (x - a[0]) / (b[0] - a[0] if abs(b[0] - a[0]) > .2 else .2)
            alvo = max(k.co[1], z + folga - casa[2])
            k.co[1] += (alvo - k.co[1]) * liga[i]
        cs[1].update()

    def prende(self, arm, act, presa):
        """A estrela fica na ponta da cauda, onde ela estiver depois da mola."""
        sc, saco = bpy.context.scene, act.layers[0].strips[0].channelbags[0]
        cs = [saco.fcurves.find('pose.bones["Estrela"].location', index=i) for i in range(3)]
        casa = np.array(arm.data.bones["Estrela"].matrix_local.translation)
        for i in np.flatnonzero(presa > 0):
            sc.frame_set(int(i) + 1)
            b = arm.pose.bones[C.CAUDA[-1]]
            t = np.array(self.cede(arm.matrix_world @ b.tail, arm))
            e = 1 + (t[1] - .16) / C.DIST                       # um dedo na frente da cauda, sem mudar de lugar na tela
            alvo = np.array([t[0], t[1] - .16, t[2]]) - casa
            for c, v in zip(cs, (alvo[0], alvo[2], -alvo[1])):
                k = c.keyframe_points[int(i)]
                k.co[1] = k.co[1] * (1 - presa[i]) + v * presa[i]
        for c in cs:
            c.update()
