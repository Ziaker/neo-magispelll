"""Besta Mandibulas para os 15 gestos: o corpo escolhido em besta_nova, mais as tres cartas e dois ossos (Eixo e Volta) que recebem o
squash & stretch calculado pelo Motion Lens."""
import importlib.util
import math
import os

import bpy
import numpy as np
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
_s = importlib.util.spec_from_file_location("corpo_da_besta_nova", os.path.join(AQUI, "..", "besta_nova", "corpo.py"))
N = importlib.util.module_from_spec(_s)
_s.loader.exec_module(N)
N.QUAL = "Mandibulas"
J, K, DIST, UNID, FPS = N.J, N.K, N.DIST, N.UNID, N.FPS
CARTAS = ("Carta1", "Carta2", "Carta3")
FORMAS = N.formas()                                  # {osso: [formas]}


def contorno():
    """Pontos do rosto parado, para o Motion Lens medir tamanho e movimento: (x, z)."""
    p = np.vstack([N.mandibula(4, 1)["base"][0], N.mandibula(5, -1)["base"][0]])
    return np.c_[p[:, 0], -p[:, 1]] * K


def monta():
    arm = N.monta("Mandibulas")
    col = bpy.context.scene.collection
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    E = arm.data.edit_bones

    def osso(nome, pai):
        o = E.new(nome)
        o.head, o.tail = Vector((0, 0, 0)), Vector((0, 0, .16))
        o.align_roll(Vector((0, -1, 0)))
        o.parent = E[pai]
    osso("Eixo", "Root")
    osso("Volta", "Eixo")
    E["Corpo"].parent = E["Volta"]
    for c in CARTAS:
        osso(c, "Root")
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in ("Eixo", "Volta") + CARTAS:
        arm.pose.bones[b].rotation_mode = "XYZ"
    for c in CARTAS:
        arm.pose.bones[c]["frente"] = 0.0
        arm.pose.bones[c].id_properties_ui("frente").update(min=0.0, max=1.0)
    rubro, vazio = J.material("BtRubro", N.RUBRO), J.material("BtVazio", N.VAZIO)
    G, F, tinta = J.giz(), J.recheio(), dict(Tinta=rubro, Vazio=vazio)

    def malha(nome, pts, arestas, w, faces=(), mat=()):
        ob = J.malha(nome, arm, pts, arestas, faces, pesos=w, raio=None, mat=mat)
        for c in list(ob.users_collection):
            c.objects.unlink(ob)
        col.objects.link(ob)
        return ob
    # costas (a mesma do Anjo) e frente com tres losangos, que so aparece quando a carta e revelada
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
    for i, o in enumerate(CARTAS, 1):
        w = {o: 1.0}
        pecas = [(malha("Bt%sBorda" % o, plano(caixa), J.fio(len(caixa), 0, True), w), dict(Raio=.018, Tremor=.012, Folga=.07, Fundo=.03, Semente=90.0 + i), "s<.03"),
                 (malha("Bt%sEstrela" % o, plano(est), J.fio(len(est), 0, True), w), dict(Raio=.015, Tremor=.006, Folga=.03, Fundo=.005, Frente=.004, Semente=95.0 + i), "s<.03 or f>.5"),
                 (malha("Bt%sTrama" % o, plano(vs), es, w), dict(Raio=.0055, Tremor=.004, Folga=0.0, Frente=-.008, Semente=97.0 + i), "s<.03 or f>.5")]
        for j, z in enumerate((-.25, 0, .25)):
            lo = J.reparte(np.array([(0, z - .10), (.075, z), (0, z + .10), (-.075, z)]), .02)
            pecas.append((malha("Bt%sLosango%d" % (o, j), plano(lo), J.fio(len(lo), 0, True), w), dict(Raio=.020, Tremor=.004, Folga=0.0, Semente=70.0 + i + j), "s<.03 or f<.5"))
        fundo = malha("Bt%sFundo" % o, plano(canto), (), w, faces=[(0, 1, 2, 3)], mat=[vazio])
        J.modificador(fundo, F)
        for ob, op, expr in pecas + [(fundo, None, "s<.03")]:
            if op:
                J.modificador(ob, G, **op, **tinta)
            dr = ob.driver_add("hide_render").driver
            for n, c in (("s", ".scale[0]"), ("f", '["frente"]')):
                v = dr.variables.new()
                v.name, v.targets[0].id, v.targets[0].data_path = n, arm, 'pose.bones["%s"]%s' % (o, c)
            dr.expression = expr
        arm.pose.bones[o].scale = (0, 0, 0)
    return arm
