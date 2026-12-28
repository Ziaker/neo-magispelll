"""O que entra em cena alem do chapeu: a carta e as seis estrelas a mais. Ficam num esqueleto a parte, para o corpo continuar igual.
Canais de Ato: carta.x z y gira vira(180 = face) s, no mundo; carta.presa (1 = pendurada na ponta da cauda, carta.pega = distancia);
carta.roda (1 = apoiada na borda da aba, no angulo carta.onde); e1..e6 com x z y gira s, contados da casa da estrela.
aba.roda: a aba gira no proprio plano, mesmo tombada."""
import math

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

import ato
import corpo as C

J, G = C.J, math.pi / 180
MAIS = ["E%d" % (i + 1) for i in range(6)]


def acha(osso):
    return next((o for o in bpy.context.scene.objects if o.type == "ARMATURE" and osso in o.data.bones and not o.name.startswith("ML_")), None)


mago, pecas = (lambda: acha("Copa")), (lambda: acha("Carta"))


def some(ob, arm, osso, conta="s<.03"):
    ob.driver_remove("hide_render")
    dr = ob.driver_add("hide_render").driver
    for n, p in (("s", "scale[0]"), ("g", "rotation_euler[1]")):
        v = dr.variables.new()
        v.name = n
        v.targets[0].id, v.targets[0].data_path = arm, 'pose.bones["%s"].%s' % (osso, p)
    dr.expression = conta


def monta():
    velho = pecas()
    if velho:
        bpy.data.batch_remove([*velho.children, velho])
    corpo = mago()
    pega = lambda n: next(o for o in corpo.children if o.name.split(".")[0] == n)
    nos = lambda n: next(m.node_group for m in pega(n).modifiers if m.type == "NODES")
    Giz, Rec = nos("Estrela_f1"), nos("Estrela_fFundo")
    vazio = pega("Estrela_fFundo").data.materials[0]
    azul = J.material("Mv_Azul2", C.AZUL)
    creme = J.material("Mv_Creme", C.CREME)
    arm = bpy.data.objects.new("Pecas", bpy.data.armatures.new("Pecas"))
    sc = bpy.context.scene
    sc.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for n, a in [("Carta", (0, 0))] + [(e, C.CASA) for e in MAIS]:
        o = arm.data.edit_bones.new(n)
        o.head = Vector((a[0], 0, a[1]))
        o.tail = o.head + Vector((0, 0, .16))
        o.align_roll(Vector((0, -1, 0)))
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
        p.scale = (0, 0, 0)
    for i, e in enumerate(MAIS):
        for ob in [o for o in corpo.children if o.name.startswith("Estrela_f")]:
            c = ob.copy()
            c.data = ob.data.copy()
            c.name = e + ob.name.split("_f")[1]
            sc.collection.objects.link(c)
            c.parent = arm
            c.vertex_groups[0].name = e
            for m in c.modifiers:
                if m.type == "ARMATURE":
                    m.object = arm
            some(c, arm, e)
    # a mesma carta do Mago: verso com a estrela; virada, uma face com losangos, para nao dizer que carta e
    plano = lambda p: np.c_[p[:, 0], 0 * p[:, 0], p[:, 1]]
    cx, cz = .31, .44
    caixa = J.reparte(np.array([(-cx, -cz), (cx, -cz), (cx, cz), (-cx, cz)]), .04)
    est = np.array([(math.sin(i * math.pi / 4) * (.17 if i % 2 == 0 else .05), math.cos(i * math.pi / 4) * (.21 if i % 2 == 0 else .055)) for i in range(8)])
    peso, frente, verso = {"Carta": 1.0}, "s<.03 or cos(g)<0", "s<.03 or cos(g)>=0"
    xad, exa = [], []
    for i in range(-7, 8):
        for sg in (1, -1):
            u = np.linspace(-.6, .6, 60)
            p = np.c_[u, sg * u * 1.15 + i * .125]
            p = p[(np.abs(p[:, 0]) < cx - .04) & (np.abs(p[:, 1]) < cz - .04)]
            if len(p) > 3:
                p = p[np.unique(np.r_[np.arange(0, len(p), 5), len(p) - 1])]
                exa += J.fio(len(p), len(xad))
                xad += list(p)
    los, elo = [], []
    for x, z, a in ((0, 0, .125), (-.19, .30, .042), (.19, -.30, .042)):
        q = J.reparte(np.array([(x, z + a * 1.3), (x + a, z), (x, z - a * 1.3), (x - a, z)]), .03)
        elo += J.fio(len(q), len(los), True)
        los += list(q)
    e = J.reparte(est, .03)
    for n, p, es, cor, k, conta in (
            ("Carta1", caixa, J.fio(len(caixa), 0, True), azul, dict(Raio=.018, Tremor=.012, Folga=.05, Fundo=.06, Semente=90.0), frente),
            ("Carta2", e, J.fio(len(e), 0, True), azul, dict(Raio=.015, Tremor=.006, Folga=.03, Fundo=.005, Frente=.004, Semente=95.0), frente),
            ("Carta3", np.array(xad), exa, azul, dict(Raio=.0055, Tremor=.004, Folga=0.0, Frente=-.008, Semente=97.0), frente),
            ("Face1", caixa, J.fio(len(caixa), 0, True), creme, dict(Raio=.020, Tremor=.012, Folga=.05, Fundo=.06, Semente=100.0), verso),
            ("Face2", np.array(los), elo, creme, dict(Raio=.017, Tremor=.006, Folga=0.0, Frente=.004, Semente=103.0), verso)):
        ob = J.malha(n, arm, plano(p), es, (), peso)
        J.modificador(ob, Giz, Tinta=cor, Vazio=vazio, **k)
        some(ob, arm, "Carta", conta)
    ob = J.malha("CartaFundo", arm, plano(np.array([(-cx, -cz), (cx, -cz), (cx, cz), (-cx, cz)])), (), [(0, 1, 2, 3)], peso, None, [vazio])
    J.modificador(ob, Rec)
    some(ob, arm, "Carta")
    return arm


class Cena(ato.Ato):
    def calcula(self):
        r, contas = super().calcula()
        a = self.v("aba.roda")
        if np.abs(a).max() > 0:
            loc, rot, esc = r["Aba"]
            ant = None
            for i in range(self.N):
                ant = (Euler(rot[i], "XYZ").to_matrix() @ Matrix.Rotation(a[i] * G, 3, "Y")).to_euler("XYZ", ant or Euler(rot[i], "XYZ"))
                rot[i] = ant
        return r, contas

    def pecas(self, arm, arm2, nome):
        """Rodar depois do squash: a carta segue a ponta e a aba onde elas estiverem de verdade."""
        V, N, sc = self.v, self.N, bpy.context.scene
        velha = bpy.data.actions.get(nome)
        if velha:
            bpy.data.actions.remove(velha)
        act = bpy.data.actions.new(nome)
        slot = act.slots.new("OBJECT", arm2.name)
        saco = act.layers.new("Base").strips.new(type="KEYFRAME").channelbag(slot, ensure=True)
        q = np.arange(1, N + 1, dtype=np.float32)
        for b in ["Carta"] + MAIS:
            o = b.lower()
            loc = np.stack([V(o + ".x"), V(o + ".z"), V(o + ".y")], 1)
            rot = np.stack([V(o + ".tomba"), V(o + ".vira"), -V(o + ".gira")], 1) * G
            s = np.clip(V(o + ".s"), 0, None)
            if o == "carta":
                presa, roda, pega = np.clip(V("carta.presa"), 0, 1), np.clip(V("carta.roda"), 0, 1), V("carta.pega")
                for i in np.flatnonzero(((presa > 0) | (roda > 0)) & (s > .03)):
                    sc.frame_set(int(i) + 1)
                    if presa[i] > 0:
                        p = arm.pose.bones[C.CAUDA[-1]]
                        t, h = (self.cede(arm.matrix_world @ v, arm) for v in (p.tail, arm.pose.bones[C.CAUDA[-3]].head))
                        d = (t - h).normalized()
                        ang = math.atan2(d.x, d.z)
                        t = t + d * (.34 + pega[i])
                        k = presa[i]
                        loc[i] = loc[i] * (1 - k) + (np.array([t.x, t.z, -t.y + .10]) + [0, 0, loc[i][2]]) * k
                        rot[i][2] = rot[i][2] - ang * k
                    if roda[i] > 0:
                        a = V("carta.onde")[i] * G
                        m = arm.matrix_world @ arm.pose.bones["Aba"].matrix @ arm.data.bones["Aba"].matrix_local.inverted()
                        t = m @ Vector(C.ponto_aba(a, 1.0, plana=1)[0])
                        k = roda[i]
                        loc[i] = loc[i] * (1 - k) + np.array([t.x, t.z + .34, -t.y]) * k
                # largada, ela sai de onde estava e so aos poucos entra no voo pedido
                junta = np.maximum(presa, roda)
                fim = np.flatnonzero((junta[:-1] > .99) & (junta[1:] <= .99))
                if len(fim):
                    f = int(fim[-1])
                    livre = np.stack([V("carta.x"), V("carta.z"), V("carta.y")], 1)
                    dl, dr = loc[f] - livre[f], rot[f][2] + V("carta.gira")[f] * G
                    dr = (dr + math.pi) % math.tau - math.pi
                    for i in range(f + 1, N):
                        u = min(1, (i - f) / 20)
                        loc[i], rot[i][2] = livre[i] + dl * (1 - u), -V("carta.gira")[i] * G + dr * (1 - u)
            for caminho, m in (("location", loc), ("rotation_euler", rot), ("scale", np.repeat(s[:, None], 3, 1))):
                for i in range(3):
                    fc = saco.fcurves.new('pose.bones["%s"].%s' % (b, caminho), index=i)
                    fc.keyframe_points.add(N)
                    fc.keyframe_points.foreach_set("co", np.stack([q, m[:, i].astype(np.float32)], 1).ravel())
                    fc.keyframe_points.foreach_set("interpolation", np.full(N, 1, np.int32))
                    fc.update()
        ad = arm2.animation_data or arm2.animation_data_create()
        ad.action, ad.action_slot = act, slot
        return act
