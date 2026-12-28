"""Videos dos tres arremessos refeitos: a esquerda a Besta de perto (Blender), a direita a partida gravada no Godot, no mesmo quadro.

  python arremessos.py <quadros> <saida> <gesto> <gravacao.avi> <quadro da marca no Godot> <pose do poster>"""
import os
import subprocess
import sys

import cv2
import numpy as np

sys.dont_write_bytecode = True
import monta as M  # noqa: E402

pasta, saida, gesto, avi, marca, pose = sys.argv[1:]
marca, pose, n = int(marca), int(pose), M.conta(pasta, gesto)
jogo = cv2.VideoCapture(avi)
for _ in range(marca):
    jogo.grab()
s = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (M.GRANDE + M.LADO, M.ALTO), "-r", "60", "-i", "-", "-c:v", "libx264", "-preset", "veryfast",
                      "-crf", "17", "-pix_fmt", "yuv420p", "-threads", "2", "-movflags", "+faststart", os.path.join(saida, gesto + ".mp4")], stdin=subprocess.PIPE)
for i in range(1, n + 31):
    im = M.quadro(pasta, gesto, i) if i <= n else M.quadro(pasta, gesto, i - n + 1, "idle")
    ok, g = jogo.read()
    assert ok, "a gravacao acabou no quadro %d" % i
    im[:, M.GRANDE + 1:] = cv2.resize(g, (M.LADO, M.ALTO), interpolation=cv2.INTER_AREA)[:, 1:]
    s.stdin.write(np.ascontiguousarray(im).tobytes())
    if i == pose:
        cv2.imwrite(os.path.join(saida, gesto + ".jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 88])
s.stdin.close()
assert s.wait() == 0
print(gesto, n + 30)
