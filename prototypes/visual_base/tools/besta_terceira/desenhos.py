"""exec no Blender com OPCOES e POSES = {opcao: [canais, ...]}: folha das poses paradas, uma linha por opcao."""
import time
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_terceira/abre.py").read())
import numpy as np
_t = time.time()
linhas = []
for q in OPCOES:
    with casa.dentro(novo=True, salva=False):
        C.monta(q)
        fila = []
        for n, pose in enumerate(POSES[q]):
            G = A.Gesto(dur=.5)
            G.k(0, "corpo.z 0 " + pose)
            velho, A.runpy = A.runpy, type("R", (), {"run_path": staticmethod(lambda *a, **k: {"G": G})})
            A.cria("p%d" % n)
            A.runpy = velho
            A.usa("p%d" % n)
            fila.append(A.pinta(8, CEL))
        linhas.append(np.hstack(fila))
A.salva(np.vstack(linhas), A.SAIDA + "/desenhos.png")
print("%.0f s" % (time.time() - _t))
