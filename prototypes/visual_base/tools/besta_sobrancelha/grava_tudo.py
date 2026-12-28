"""exec no Blender com GESTOS, PASSO, ONDE e CRIA (refaz a acao antes): grava os quadros no enquadramento final."""
import time, traceback
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_sobrancelha/abre.py").read())
_t = time.time()
with casa.dentro(salva=CRIA):
    for _g in GESTOS:
        try:
            if CRIA:
                g, av = A.cria(_g)
                nota, viola, al = A.lente(_g)
                print(_g, g.N, "lente %.0f" % nota, viola or "contrato ok", {k: sorted({f for f, _ in v})[:10] for k, v in al.items() if k.startswith("ALTO")}, *(av + A.confere(_g)), sep=" | ")
            A.grava(_g, passo=PASSO, onde=ONDE)
        except Exception:
            print(_g, traceback.format_exc()[-900:])
    print("%.0f s" % (time.time() - _t))
