"""Entra e sai do Blender aberto sem encostar no que ja esta la: outra conversa pode estar com o arquivo dela em uso.
Cada chamada traz a cena "Volume" do meu arquivo, trabalha nela, salva de volta e retira tudo o que trouxe.

    with casa.dentro():            # le e grava volume.blend
        ...
"""
import contextlib
import os

import bpy

AQUI = os.path.dirname(os.path.abspath(__file__))
ARQ = os.path.join(AQUI, "volume.blend")
TIPOS = ("objects", "meshes", "armatures", "cameras", "lights", "curves", "node_groups", "materials", "actions", "images", "texts", "collections", "worlds", "shape_keys", "scenes")


def conta():
    return {t: {x.as_pointer() for x in getattr(bpy.data, t)} for t in TIPOS}


@contextlib.contextmanager
def dentro(novo=False, salva=True):
    jan = bpy.context.window_manager.windows[0]
    antes, cena = conta(), jan.scene
    try:
        if novo:
            sc = bpy.data.scenes.new("Volume")
        else:
            with bpy.data.libraries.load(ARQ, link=False) as (de, para):
                para.scenes, para.actions = ["Volume"], [a for a in de.actions if a.startswith("mv_")]
            sc = para.scenes[0]
        jan.scene = sc
        with bpy.context.temp_override(window=jan, scene=sc, view_layer=sc.view_layers[0]):
            yield sc
            if salva:
                meus = {a for a in bpy.data.actions if a.as_pointer() not in antes["actions"]}
                bpy.data.libraries.write(ARQ + "~", {sc, *meus}, fake_user=True, compress=True)
                os.replace(ARQ + "~", ARQ)
    finally:
        jan.scene = cena
        fora = [x for t in TIPOS if t != "shape_keys" for x in getattr(bpy.data, t) if x.as_pointer() not in antes[t]]
        cenas = [x for x in fora if isinstance(x, bpy.types.Scene)]
        for x in cenas:
            bpy.data.scenes.remove(x)
        fora = [x for t in TIPOS if t not in ("shape_keys", "scenes") for x in getattr(bpy.data, t) if x.as_pointer() not in antes[t]]
        bpy.data.batch_remove(fora)
        sobra = {t: len(v - antes[t]) for t, v in conta().items() if v - antes[t]}
        falta = {t: len(antes[t] - v) for t, v in conta().items() if antes[t] - v}
        print("CASA", "limpa" if not sobra and not falta else "sobrou %s faltou %s" % (sobra, falta))
