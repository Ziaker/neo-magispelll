"""Os olhos no Motion Lens: a mesma leitura de anima.lente, com os dois olhos no lugar das maos e o tamanho do osso igual a altura desenhada do olho, para ele ver tambem a troca de forma.
mede(A, C, gesto, ate): alertas dos olhos ate este quadro, e a altura por quadro."""
import bpy
import numpy as np


def mede(A, C, nome, ate=10 ** 6):
    orig, mapa, alt = A.pontos, dict(A.MAPA), {}

    def pontos(N):
        P, sc, a = orig(N), bpy.context.scene, A.arm()
        for o, s in (("OlhoE", -1), ("OlhoD", 1)):
            d = C.olho(s)
            base = np.vstack(d["base"])
            dif = {k: np.vstack(v) - base for k, v in d.items() if k != "base"}
            alt[o] = np.zeros(N)
            for f in range(N):
                sc.frame_set(f + 1)
                pb = a.pose.bones[o]
                q, m = base + sum(pb[k] * v for k, v in dif.items()), np.array(pb.matrix)
                n = np.linalg.norm(m[:3, 1])
                alt[o][f] = np.ptp(q[:, 1]) * n
                P[o][f] = m[:3, 3], m[:3, 3] + m[:3, 1] / n * max(alt[o][f], .02)
        return P
    A.pontos = pontos
    A.MAPA.update(LeftHand="OlhoE", RightHand="OlhoD")
    try:
        r = A.lente(nome)
    finally:
        A.pontos = orig
        A.MAPA.clear()
        A.MAPA.update(mapa)
    quem = {"LeftHand": "OlhoE", "RightHand": "OlhoD"}
    geral = {k: [(q, quem[o]) for q, o in sorted(set(v)) if o in quem and q <= ate] for k, v in r["geral"].items()}
    return {k: v for k, v in geral.items() if v}, [(x["quadro"], x["nivel"], x["texto"]) for x in r["principios"]["alertas"] if "Olho" in x["texto"] and x["quadro"] <= ate], alt
