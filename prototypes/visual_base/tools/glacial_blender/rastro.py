"""O rastro da tacada: o smear rasgado do Motion Lens (create_torn_smear), no arco que o nariz percorre. So existe durante a gravacao do gesto.

with rastro(A, gesto): grava; ao sair, a cena volta ao que era."""
from contextlib import contextmanager

import bpy


@contextmanager
def rastro(A, gesto, **troca):
    import motion_lens as L
    from motion_lens_parts import torn_smear
    d = {**A.carrega(gesto).rastro, **troca}
    act, a, sc = A.usa(gesto), A.arm(), bpy.context.scene
    A.enquadra(act)
    pecas = [o for o in a.children if "GlNariz" in o.name]
    fundo = next(o for o in pecas if "Fundo" in o.name)
    bpy.ops.object.select_all(action="DESELECT")
    a.select_set(True)
    bpy.context.view_layer.objects.active = a
    sc.motion_lens_smear_bones, sc.motion_lens_smear_torn_frames = "Nariz", d["quadros"]
    sc.motion_lens_smear_style, sc.motion_lens_smear_seed = d["estilo"], d["semente"]
    vazio, tinta = fundo.data.materials[0], next(m for m in bpy.data.materials if m.name.startswith("GlCiano"))
    torn_smear.clear_torn_smear()
    fundo.data.materials[0] = tinta                              # o rasgo sai na cor do giz, e nao no escuro do miolo
    try:
        r = L.create_torn_smear(bpy.context)
    finally:
        fundo.data.materials[0] = vazio
    some = set(r["frames"])

    def esconde(cena, *_):                                       # a ferramenta so tira as faces; o traco de giz some junto
        for o in pecas:
            o.hide_render = cena.frame_current in some
    bpy.app.handlers.frame_change_pre.append(esconde)
    try:
        yield r
    finally:
        bpy.app.handlers.frame_change_pre.remove(esconde)
        for o in pecas:
            o.hide_render = False
        torn_smear.clear_torn_smear()
