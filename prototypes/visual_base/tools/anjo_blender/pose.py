"""Folha de poses paradas, para achar uma forma antes de animar: cada pose e um texto de canais, como no Gesto.k."""
import os

import bpy
import numpy as np

import anima as A


def poe(texto):
    a = A.arm()
    for t in list(a.animation_data.nla_tracks):
        a.animation_data.nla_tracks.remove(t)
    a.animation_data.action = None
    for b in a.pose.bones:
        b.location, b.rotation_euler, b.scale = (0, 0, 0), (0, 0, 0), (0, 0, 0) if b.name == "Carta" else (1, 1, 1)
        for q in b.keys():
            if q in ("sorriso", "arco", "cuia", "onda", "bico"):
                b[q] = 0.0
            elif q == "grosso":
                b[q] = 1.0
    tok = texto.split()
    for c, v in zip(tok[::2], tok[1::2]):
        for o, p, i, x in A.abre_canal(c, float(v)):
            b = a.pose.bones[o]
            if p.startswith("["):
                b[p[2:-2]] = x
            else:
                getattr(b, p)[i] = x
    a.update_tag()
    bpy.context.view_layer.update()


def poses(textos, png="poses.png", cel=300, colunas=6):
    ims = []
    for n, t in enumerate(textos):
        poe(t)
        im = np.ascontiguousarray(A.pinta(1, cel))
        A.numero(im, n + 1, 5, 4)
        ims.append(im)
    while len(ims) % colunas:
        ims.append(ims[0] * 0)
    h, w = ims[0].shape[:2]
    out = np.zeros((len(ims) // colunas * (h + 4), colunas * (w + 4), 3), np.float32) + .17
    for i, im in enumerate(ims):
        y, x = i // colunas * (h + 4), i % colunas * (w + 4)
        out[y:y + h, x:x + w] = im
    p = os.path.join(A.SAIDA, png)
    A.salva(out, p)
    print("POSES", p)
