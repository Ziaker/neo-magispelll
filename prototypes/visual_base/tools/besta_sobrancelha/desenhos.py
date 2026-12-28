"""exec no Blender: desenho parado das tres opcoes, cheia e riscada, normal, brava, triste, erguida e eriçada, numa folha."""
import time, runpy, os
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_sobrancelha/abre.py").read())
import numpy as np
_t = time.time()
POSES = ["", "sob.alta -.16 sob.tilt .45 olhos.bravo 1", "sob.alta .05 sob.tilt -.75 olhos.triste 1", "sobD.alta .30 sobD.arco .12 sobE.alta -.10 olhoD.arregala .5 olhoE.bravo .7", "sob.alta .12 sob.erica 1 olhos.arregala 1"]
linhas = []
for q in C.LINHAS:
    for cheia in CHEIAS:
        with casa.dentro(novo=True, salva=False):
            C.monta(q, cheia)
            fila = []
            for n, pose in enumerate(POSES):
                def cena():
                    G = A.Gesto(dur=.5)
                    G.k(0, "corpo.z 0 " + pose)
                    return {"G": G}
                velho, A.runpy = A.runpy, type("R", (), {"run_path": staticmethod(lambda *a, **k: cena())})
                A.cria("p%d" % n)
                A.runpy = velho
                A.usa("p%d" % n)
                fila.append(A.pinta(8, CEL))
            linhas.append(np.hstack(fila))
A.salva(np.vstack(linhas), A.SAIDA + "/desenhos.png")
print("%.0f s" % (time.time() - _t))
