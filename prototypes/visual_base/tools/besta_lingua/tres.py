"""exec no Blender: as tres linguas, uma cena por vez, com a Motion Lens medindo cada uma."""
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_lingua/abre.py").read())
import json, os, time
import motion_lens as ML
def mede(arm, nome):
    sc = A.bpy.context.scene
    sc.motion_lens_ground_z, sc.motion_lens_analyze_color = -10.0, False
    sc.motion_lens_bone_map = json.dumps({"Hips": "Hips", "Head": "Head", "Tail1": "L2", "Tail2": "L4", "Tail3": "L6", "Tail4": "L8", "Prop": "Mouth"})
    sc.motion_lens_output_dir = os.path.join(os.environ["TEMP"], "besta_lingua_lens")
    sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": A.N + 1})
    r = ML.analyze_motion(A.bpy.context, armature_name=arm.name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=600)
    al = {}
    for i in r.all_issues:
        if i.severity in ("ALTO", "MEDIO") and i.bone.startswith("Tail"):
            al.setdefault(i.severity + " " + i.kind, {}).setdefault(i.frame, []).append(i.bone[4:])
    cara = sorted({i.frame for i in r.all_issues if i.severity in ("ALTO", "MEDIO") and not i.bone.startswith("Tail")})
    print("alertas do proprio rosto (gestos do jogo):", cara)
    print("==", nome, {k: {f: "".join(sorted(set(b))) for f, b in sorted(v.items())} for k, v in sorted(al.items())})
def vai(nomes, lente=True):
    for n in nomes:
        t0 = time.time()
        with A.casa.dentro(novo=True, salva=False) as sc:
            arm = A.tudo(n)
            if lente: mede(arm, n)
        print(round(time.time() - t0, 1), "s")
