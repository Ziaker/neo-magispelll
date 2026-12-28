"""exec no Blender com QUAIS, PASSO e CEL definidos: monta o corpo do zero, testa os gestos e guarda besta.blend com os que passaram."""
import time, traceback
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_blender/abre.py").read())
_t = time.time()
with casa.dentro(novo=True, salva=globals().get("SALVA", False)):
    C.monta()
    for n in QUAIS:
        try:
            A.testa(n, passo=globals().get("PASSO", 4), colunas=globals().get("COL", 10), cel=globals().get("CEL", 192), quadros=globals().get("QUADROS"))
        except Exception:
            print(n, traceback.format_exc()[-700:])
print("%.0f s" % (time.time() - _t))
