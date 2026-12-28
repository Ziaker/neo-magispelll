"""exec no Blender com GESTOS = [nomes], PASSO, CEL, COL e NOVO (monta o corpo de novo): anima, confere com o Motion Lens e tira as folhas."""
import time, traceback, os
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_sobrancelha/abre.py").read())
_t = time.time()
with casa.dentro(novo=NOVO):
    if NOVO:
        C.monta("Monocelha", False)
    for _g in GESTOS:
        try:
            A.testa(_g, passo=PASSO, colunas=COL, cel=CEL)
        except Exception:
            print(_g, traceback.format_exc()[-900:])
        print("  %.0f s" % (time.time() - _t))
