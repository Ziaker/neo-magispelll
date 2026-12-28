"""exec no Blender com GESTOS e ATE_S (segundos): grava os quadros finais que faltam e para antes do limite. Rodar de novo ate dizer FIM."""
import time, os
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_mandibulas/abre.py").read())
_t = time.time()
with casa.dentro(salva=False):
    falta = 0
    for _g in GESTOS:
        N = int(bpy.data.actions["mv_" + _g].frame_range[1])
        pasta = os.path.join(A.SAIDA, "quadros", _g)
        os.makedirs(pasta, exist_ok=True)
        q = [f for f in range(1, N + 1) if not os.path.exists(os.path.join(pasta, "%04d.png" % f))]
        if q:
            A.enquadra(A.usa(_g))
        for f in q:
            if time.time() - _t > ATE_S:
                falta += 1
                continue
            bpy.context.scene.frame_set(f)
            bpy.context.scene.render.filepath = os.path.join(pasta, "%04d.png" % f)
            bpy.ops.render.render(write_still=True)
    print("FALTAM", falta) if falta else print("FIM")
print("%.0f s" % (time.time() - _t))
