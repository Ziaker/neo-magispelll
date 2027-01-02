"""Confere os quadros RGBA renderizados pelo Blender.

  python confere_quadros.py <pasta> <gesto> [...]"""
import os
import sys

import cv2
import numpy as np

FACE = 1000          # regiao do rosto: linhas acima desta
OPACO = 25           # alfa acima disto conta como opaco
SOLIDO = 128         # alfa da silhueta
AREA = 120           # area minima de um componente
PARADO = 0.3         # deslocamento maximo do centroide, em px
GESTOS = ("idle", "look", "throw_low", "throw_high", "throw_spin")


def lista(pasta, gesto):
    return sorted(int(f[:4]) for f in os.listdir(os.path.join(pasta, gesto)) if f.endswith(".png") and f[:4].isdigit())


def confere(pasta, gesto):
    problemas = []

    def erro(msg):
        problemas.append(msg)
        print(msg, flush=True)

    fs = lista(pasta, gesto)
    if not fs:
        erro("%s: nenhum quadro" % gesto)
        return problemas
    faltam = sorted(set(range(1, fs[-1] + 1)) - set(fs))
    if faltam:
        erro("%s: numeracao descontinua, faltam %s" % (gesto, faltam))
    ref = first = prev = None
    prev_area = prev_c = None
    dist = {}
    difs = []
    corrida = melhor = 0
    ini = melhor_ini = melhor_fim = None
    for i in fs:
        im = cv2.imread(os.path.join(pasta, gesto, "%04d.png" % i), -1)
        if im is None or im.ndim != 3 or im.shape[2] < 4:
            erro("%s quadro %d: leitura invalida" % (gesto, i))
            continue
        if ref is None:
            ref, first = im.shape, im
        elif im.shape != ref:
            erro("%s quadro %d: tamanho %dx%dx%d, esperado %dx%dx%d" % (gesto, i, im.shape[1], im.shape[0], im.shape[2], ref[1], ref[0], ref[2]))
        a = im[..., 3]
        lados = []
        if a[0].max() > OPACO:
            lados.append("topo")
        if a[:, 0].max() > OPACO:
            lados.append("esquerda")
        if a[:, -1].max() > OPACO:
            lados.append("direita")
        if not gesto.startswith("throw") and a[-1].max() > OPACO:
            lados.append("baixo")
        if lados:
            erro("%s quadro %d: toca a borda (%s)" % (gesto, i, ", ".join(lados)))
        est = cv2.connectedComponentsWithStats((a[:FACE] > SOLIDO).astype(np.uint8), connectivity=8)[2]
        k = int((est[1:, cv2.CC_STAT_AREA] > AREA).sum())
        dist[k] = dist.get(k, 0) + 1
        if k < 3:
            erro("%s quadro %d: %d componentes no rosto" % (gesto, i, k))
        reg = a[:FACE] if gesto.startswith("throw") else a
        area = int((reg > OPACO).sum())
        if prev_area is not None and prev.shape == im.shape:
            if prev_area == 0:
                if area:
                    erro("%s quadro %d: apareceu area opaca" % (gesto, i))
            elif abs(area - prev_area) / prev_area > .25:
                erro("%s quadro %d: area opaca variou %.0f%% (%d -> %d)" % (gesto, i, 100 * abs(area - prev_area) / prev_area, prev_area, area))
        prev_area = area
        if gesto in ("idle", "look") and prev is not None and prev.shape == im.shape:
            difs.append(float(cv2.absdiff(prev, im).mean()))
        m = cv2.moments((a > SOLIDO).astype(np.uint8), binaryImage=True)
        c = (m["m10"] / m["m00"], m["m01"] / m["m00"]) if m["m00"] else None
        if c is not None and prev_c is not None:
            if ((c[0] - prev_c[0]) ** 2 + (c[1] - prev_c[1]) ** 2) ** .5 < PARADO:
                corrida += 1
                if corrida > melhor:
                    melhor, melhor_ini, melhor_fim = corrida, ini, i
            else:
                corrida, ini = 1, i
        elif c is not None:
            corrida, ini = 1, i
        else:
            corrida, ini = 0, None
        prev_c, prev = c, im
    print("%s: componentes: %s" % (gesto, ", ".join("%d: %d" % (k, v) for k, v in sorted(dist.items()))), flush=True)
    if melhor > 1:
        print("%s: maior sequencia de centroide parado (< %.1f px): %d quadros (%d..%d)" % (gesto, PARADO, melhor, melhor_ini, melhor_fim), flush=True)
    else:
        print("%s: maior sequencia de centroide parado (< %.1f px): %d quadros" % (gesto, PARADO, melhor), flush=True)
    if gesto in ("idle", "look") and first is not None and prev is not None and first.shape == prev.shape and difs:
        med = float(np.median(difs))
        emenda = float(cv2.absdiff(first, prev).mean())
        if emenda > 4 * med and emenda > 1.0:
            erro("%s: emenda do laco: %.2f contra mediana %.3f" % (gesto, emenda, med))
    return problemas


if __name__ == "__main__":
    pasta, *gestos = sys.argv[1:]
    total = sum(len(confere(pasta, g)) for g in (gestos or GESTOS))
    print("OK" if not total else total)
    sys.exit(1 if total else 0)
