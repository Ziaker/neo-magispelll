"""exec no Blender com OPCAO, PASSO e CEL (0 = quadros finais): monta, anima, confere e grava a cena de uma opcao."""
import time, traceback
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_terceira/abre.py").read())
_t = time.time()
casa.ARQ = P + "\\" + OPCAO + ".blend"
with casa.dentro(novo=CRIA, salva=CRIA):
    try:
        C.QUAL = OPCAO
        if CRIA:
            C.monta(OPCAO)
            g, av = A.cria("mostra")
            nota, viola, al = A.lente("mostra")
            print(OPCAO, g.N, "lente %.0f" % nota, viola or "contrato ok", {k: sorted({f for f, _ in v})[:14] for k, v in al.items() if k.startswith("ALTO")}, *(av + A.confere("mostra")), sep=" | ")
        if CEL:
            A.folha("mostra", None, PASSO, CEL, 10, A.SAIDA + "/" + OPCAO + ".png")
        else:
            pasta = os.path.join(A.SAIDA, OPCAO, "mostra") if (os := __import__("os")) else ""
            A.usa("mostra")
            os.makedirs(pasta, exist_ok=True)
            sc = bpy.context.scene
            for f in range(DE, min(ATE, sc.frame_end) + 1, PASSO):
                sc.frame_set(f)
                sc.render.filepath = os.path.join(pasta, "%04d.png" % f)
                bpy.ops.render.render(write_still=True)
    except Exception:
        print(traceback.format_exc()[-1500:])
print("%.0f s" % (time.time() - _t))
