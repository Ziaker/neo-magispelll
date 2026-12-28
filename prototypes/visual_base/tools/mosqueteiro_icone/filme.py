"""python filme.py video <0|1|2> saida.mp4 | folha saida.png | json saida.json"""
import json, math, subprocess, sys
import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
import mosq
from giz import BLUE, CREAM, GOLD, RED, VOID, Canvas, beast, hat
FONTE = (__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/assets/fonts/Giz.ttf"
W, ALTO, Y0, Y1, FPS, N = 1080, 900, 180, 1440, 60, 300
CX, CY, U = 540, 470, 95.0


def mesa():
    im = cv2.imread("m5.7.png").astype(np.float32)
    b, g, r = im[..., 0], im[..., 1], im[..., 2]
    m = np.clip((r - b) / 50, 0, 1)[..., None] * (np.arange(1920) < 1012)[:, None, None]
    v = r[..., None] / 255 * np.array(mosq.INK, np.float32)
    return (im * (1 - m) + v * m).astype(np.uint8)


def escreve(im, xy, txt, tam, cor, anc="la"):
    p = Image.fromarray(im[..., ::-1])
    ImageDraw.Draw(p).text(xy, txt, font=ImageFont.truetype(FONTE, tam), fill=tuple(cor[::-1]), anchor=anc)
    im[:] = np.asarray(p)[..., ::-1]


op = sys.argv[1]
if op == "video":
    i = int(sys.argv[2]); d = mosq.OPCOES[i]()
    big = Canvas(W, ALTO, 300, ss=2, ink=mosq.INK, center=(540, ALTO / 2 + 62)); fundo = mesa()[Y0:Y1].copy()
    tit = np.zeros((130, W, 3), np.uint8); escreve(tit, (36, 20), "%d" % (i + 1), 76, mosq.INK); escreve(tit, (104, 46), d.nome, 44, CREAM)
    x0, x1, y0, y1 = 300, 780, 240, 700
    vao = cv2.resize(fundo[y0 - Y0:y1 - Y0, x0:x1], None, fx=2, fy=2, interpolation=cv2.INTER_LINEAR)
    p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (W, ALTO + Y1 - Y0), "-r", "60", "-i", "-", "-an",
                          "-c:v", "libx264", "-threads", "3", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", sys.argv[3]], stdin=subprocess.PIPE)
    mini = Canvas(x1 - x0, y1 - y0, U, ink=mosq.INK, center=(CX - x0, CY - y0))
    for q in range(N):
        t, boil = q / FPS, int(q / FPS * 7) % 3
        big.clear(); big.icon(d, t, boil)
        mini.im = vao.copy(); mini.icon(d, t, boil)
        g = fundo.copy(); g[y0 - Y0:y1 - Y0, x0:x1] = mini.out()
        a = big.out(); a[:130] = np.maximum(a[:130], tit)
        p.stdin.write(np.vstack([a, g]).tobytes())
    p.stdin.close(); assert p.wait() == 0
elif op == "folha":
    im = np.empty((1240, 1800, 3), np.uint8); im[:] = VOID
    def poe(d, cx, cy, cor, u=190):
        c = Canvas(580, 560, u, ink=cor); c.icon(d, 0.0, 0); a = im[max(0, cy - 280):cy + 280, cx - 290:cx + 290]; a[:] = np.maximum(a, c.out()[max(0, 280 - cy):])
    poe(beast, 500, 250, RED); poe(hat, 1300, 265, BLUE)
    escreve(im, (500, 520), "Besta, já no jogo", 30, CREAM, "ms"); escreve(im, (1300, 520), "Mago", 30, CREAM, "ms")
    im[548:550, 60:-60] = (52, 46, 42)
    for n, O in enumerate(mosq.OPCOES):
        poe(O(), 300 + 600 * n, 895, mosq.INK, 205)
        escreve(im, (30 + 600 * n, 572), "%d" % (n + 1), 56, mosq.INK); escreve(im, (300 + 600 * n, 1215), O.nome, 32, CREAM, "ms")
    cv2.imwrite(sys.argv[2], im)
else:
    out = {}
    for O in mosq.OPCOES:
        d = O(); e = d.fit[0]
        for nome in d.pose(0):
            if nome in ("torce", "fecha", "boca", "pluma"): continue
            fr = []
            for q in range(N):
                ang, (x, y) = d.pose(q / FPS)[nome]; a = math.radians(-ang); s = .06
                px = [CX + (x * e + d.fit[1]) * U, CY + (y * e + d.fit[2]) * U]
                fr.append(dict(t=q / FPS, px=px, pos=[x * e, -y * e, 0.0], bend=0.0, corpo=[1.0, 1.0],
                               base=[s * math.cos(a), -s * math.sin(a), 0.0, s * math.sin(a), s * math.cos(a), 0.0, 0.0, 0.0, s]))
            out["%s_%s" % (O.__name__, nome)] = fr
    json.dump(out, open(sys.argv[2], "w"))
