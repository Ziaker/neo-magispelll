"""exec no Blender com OPCAO, CRIA, FOLHA (None ou lista de quadros), CEL, DE, ATE (0 = nao grava): monta, anima, confere e grava."""
import time, traceback
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_nova/abre.py").read())
import os
_t = time.time()
casa.ARQ = P + "\\" + OPCAO + ".blend"
with casa.dentro(novo=CRIA, salva=CRIA):
    try:
        C.QUAL = OPCAO
        if CRIA:
            C.monta(OPCAO)
            g, av = A.cria(OPCAO)
            nota, viola, al = A.lente(OPCAO)
            print(OPCAO, g.N, "lente %.0f" % nota, viola or "contrato ok", {k: sorted({f for f, _ in v})[:14] for k, v in al.items()}, *(av + A.confere(OPCAO)), sep=" | ")
        if FOLHA:
            A.folha(OPCAO, FOLHA, 1, CEL, 8, A.SAIDA + "/" + OPCAO + ".png")
        if ATE:
            pasta = os.path.join(A.SAIDA, OPCAO)
            A.usa(OPCAO)
            os.makedirs(pasta, exist_ok=True)
            sc = bpy.context.scene
            for f in range(DE, min(ATE, sc.frame_end) + 1):
                sc.frame_set(f)
                sc.render.filepath = os.path.join(pasta, "%04d.png" % f)
                bpy.ops.render.render(write_still=True)
    except Exception:
        print(traceback.format_exc()[-1800:])
print("%.0f s" % (time.time() - _t))
