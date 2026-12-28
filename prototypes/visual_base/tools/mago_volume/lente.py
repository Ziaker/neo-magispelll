"""A Motion Lens em cada gesto: tranco e quina (analyze_motion), principios pela camera e batida sem squash."""
import json
import os

import bpy

import cenas
import prova

MAPA = {"Hips": "Corpo", "Head": "Copa04", "Tail1": "Copa07", "Tail2": "Copa10", "Tail3": "Copa13", "Tail4": "Copa16", "Star": "Estrela", "Prop": "Aba"}


def prepara(arm):
    sc = bpy.context.scene
    sc.motion_lens_ground_z, sc.motion_lens_analyze_color = -10.0, False
    sc.motion_lens_bone_map = json.dumps(MAPA)
    sc.motion_lens_output_dir = os.path.join(prova.SAIDA, "lens")
    return sc


def trancos(arm, nome):
    import motion_lens as L
    sc, N = prepara(arm), cenas.usa(arm, nome)
    for o in arm.children:
        o.hide_viewport = True
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": N})
    r = L.analyze_motion(bpy.context, armature_name=arm.name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=400)
    al = {}
    for i in r.all_issues:
        if i.severity in ("ALTO", "MEDIO"):
            al.setdefault(i.severity + " " + i.kind, {}).setdefault(i.frame, []).append(i.bone)
    print("==", nome, "trancos", {k: {f: "/".join(b) for f, b in sorted(v.items())} for k, v in sorted(al.items())})
    for o in arm.children:
        o.hide_viewport = False


def principios(arm, nome):
    from motion_lens_parts import principles_cli
    from motion_lens_parts.principles import report
    sc = prepara(arm)
    N = cenas.usa(arm, nome)
    r = principles_cli.measure(bpy.context, arm.name, "", False, 1, N, (), (), sc.camera.name, {"acao": True})[0]
    print("==", nome, "principios\n  " + "\n  ".join(report.lines(r)))


def batidas(arm, nome, osso="Giro"):
    from motion_lens_parts import squash_blender as S
    prepara(arm)
    N = cenas.usa(arm, nome)
    r = S.audit(bpy.context, arm.name, osso, 1, N, 1)
    print("==", nome, "squash", r["medido_em"], "| eventos", [(e.get("papel"), e.get("pico", e.get("quadro")), round(e.get("quanto", 0), 2)) for e in r["eventos"]],
          "| alertas", [(a.get("tipo"), a.get("quadro")) for a in r["alertas"]], "| falta", [(a.get("tipo"), a.get("quadro")) for a in r["falta"]])


def squash(arm, nome, aceitas=None, soltas=(), forca=1.0):
    """O squash e stretch da Motion Lens, somado a atuacao. Mede a malha sem o traco (que cria vertices); das batidas que ela acha ficam
    as aceitas, {quadro: amassa}, e o primeiro e o ultimo quadro continuam no icone exato."""
    from motion_lens_parts import squash_blender as S
    from motion_lens_parts import squash_stretch as ss
    prepara(arm)
    N = cenas.usa(arm, nome)
    nos = [m for o in arm.children if o.type == "MESH" for m in o.modifiers if m.type == "NODES"]
    antes = [m.show_viewport for m in nos]
    for m in nos:
        m.show_viewport = False
    est, onde = ss.Style(forca=forca, ganho=.045, parado=1.6), dict(bone="Giro", floor=False, first=1, last=N)
    try:
        r = S.create(bpy.context, arm.name, style=est, **onde)
        if aceitas is not None:
            quais = list(soltas)
            for b in r["batidas"]:
                perto = [q for q in aceitas if abs(q - b["quadro"]) <= 2 and q not in [s["quadro"] for s in soltas]]
                if perto:
                    v = aceitas[perto[0]]
                    quais.append({**b, "inclina": [0, 0], **({"amassa": v} if v else {}), **({"eixo": [0, 0, 1]} if b["eixo"][2] > .5 and v else {})})
            r = S.create(bpy.context, arm.name, style=est, plan={**r, "batidas": sorted(quais, key=lambda b: b["quadro"])}, **onde)
    finally:
        for m, v in zip(nos, antes):
            m.show_viewport = v
    h = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE" and o.name.startswith("ML_"))
    from motion_lens_parts.sampler import iter_action_fcurves
    for fc in iter_action_fcurves(h.animation_data.action):
        nada = 1.0 if fc.data_path.endswith("scale") or (fc.data_path.endswith("quaternion") and fc.array_index == 0) else 0.0
        for k in fc.keyframe_points:
            w = min(1, max(0, min(k.co[0] - 1, N - 3 - k.co[0]) / 4))
            k.co[1] = nada + (k.co[1] - nada) * w
        fc.update()
    print("==", nome, r["medido_em"], round(r["antes"]["tamanho"], 2), "| batidas", [(b["tipo"], b["quadro"], [round(x, 2) for x in b["eixo"]], b["amassa"]) for b in r["batidas"]])
    return r


def limpa(arm):
    from motion_lens_parts import squash_blender as S
    S.clear(bpy.context, arm.name)
