"""Traz a cena do Mosqueteiro para o Blender aberto, monta um gesto novo, mede no Motion Lens, exporta so ele e limpa tudo.

    import pronto; pronto.faz("ready")"""
import importlib.util
import os
import sys

import bpy

AQUI = os.path.dirname(os.path.abspath(__file__))
DESTINO = os.path.normpath(os.path.join(AQUI, "../../../../assets/models/mosqueteiro_%s.glb"))
TIPOS = ("scenes", "objects", "meshes", "armatures", "actions", "materials", "node_groups", "cameras", "lights", "worlds", "collections", "texts", "images", "curves")


def modulo(nome):
    s = importlib.util.spec_from_file_location("mosq_" + nome, os.path.join(AQUI, nome + ".py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    return m


def faz(nome, quadros=None, passo=3, cel=300):
    antes = {t: set(getattr(bpy.data, t)) for t in TIPOS}
    janela = bpy.context.window_manager.windows[0]
    cena = janela.scene
    if nome in bpy.data.actions or "Mosq" in bpy.data.objects:
        print("JA EXISTE: nada feito")
        return
    with bpy.data.libraries.load(os.path.join(AQUI, "mosqueteiro.blend"), link=False) as (de, para):
        para.scenes = de.scenes[:1]
    try:
        janela.scene = para.scenes[0]
        with bpy.context.temp_override(window=janela, scene=para.scenes[0]):
            A = modulo("anima")
            A.testa(nome, passo=passo, cel=cel, quadros=quadros)
            sys.modules["corpo"] = modulo("corpo")
            X = modulo("exporta")
            del sys.modules["corpo"]
            arm = bpy.data.objects["Mosq"]
            X.apoia(arm)
            try:
                for o in bpy.context.view_layer.objects:
                    o.select_set(o == arm)
                for p in arm.pose.bones:
                    p.custom_shape = None
                bpy.ops.export_scene.gltf(filepath=DESTINO % nome, export_format="GLB", use_selection=True, export_animations=True, export_animation_mode="ACTIVE_ACTIONS", export_force_sampling=True,
                                          export_frame_step=1, export_yup=True, export_anim_slide_to_zero=True, export_optimize_animation_size=True, export_morph=False, export_materials="NONE", export_def_bones=False, export_frame_range=False)
            finally:
                X.desapoia(arm)
            print("GLB", os.path.getsize(DESTINO % nome))
    finally:
        janela.scene = cena
        for t in TIPOS:
            for d in set(getattr(bpy.data, t)) - antes[t]:
                try:
                    getattr(bpy.data, t).remove(d)
                except (ReferenceError, RuntimeError):
                    pass
        print("RESTO", {t: len(set(getattr(bpy.data, t)) - antes[t]) for t in TIPOS}, [s.name for s in bpy.data.scenes], bpy.context.window.scene.name)
