"""Desenha o Anjo vivo no giz do jogo e grava folhas de quadros e videos.

  python tela.py folha <gesto> [passo] [de] [ate]    folha de quadros em <saida>/<gesto>.jpg (numero do quadro a 60 qps e, entre parenteses, da chave)
  python tela.py video <gesto> [...]                 <saida>/<gesto>.mp4: entra e sai do parado, como no jogo
  python tela.py quadro <gesto> <quadro> <arq.png>   um quadro grande
A pasta de saida vem da variavel ANJO_SAIDA. Os gestos ficam em gestos/<nome>.py.
"""
import glob
import importlib.util
import math
import os
import subprocess
import sys

import cv2
import numpy as np

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import corpo as C  # noqa: E402
from giz import CREAM, GOLD, VOID, Canvas, Piece, noise  # noqa: E402
import icone  # noqa: E402

cv2.setNumThreads(1)
OUT = os.environ.get("ANJO_SAIDA", ".")
ORDER = ["idle", "look", "throw_low", "throw_spin", "throw_high", "react", "attack", "damage", "laugh", "hurt",
         "magic_j", "magic_q", "magic_k", "monster", "numeral"]
SIZE, UNIT, FOOT = 960, 226, 60                          # lado do video, pixels por unidade e quanto o centro desce

# as mesmas pecas do icone aprovado: mesmo tremor, mesmo riscado
_asa = dict(width=.85, soft=.6, dense=.9)
WINGS = [Piece(C.ASA * [1, -1], seed=20 + j, **_asa) for j in range(2)]
_aro = icone.aureola(icone.R, .22, **icone.FINO)
RING, HOLE, STROKES = _aro[0], _aro[1], _aro[2:]
A_OUT, A_IN = (-np.arange(len(q.pts)) * math.tau / len(q.pts) for q in (RING, HOLE))
_memo = {}


def _skin(p, kind):
    """Pontos do desenho parado e o peso de cada osso, guardados por peca."""
    if id(p) not in _memo:
        q = p * [1, -1]
        _memo[id(p)] = (p, q, C.wing_weights(q) if kind is None else C.stroke_weights(q, kind))
    return _memo[id(p)][1:]


class Tela(Canvas):
    def frame(self, s, i, boil, card=None, clear=True):
        if clear:
            self.clear()
        b = s["body"][i]
        see = lambda w: C.flat(C.to_world(b, w[:, :2], w[:, 2]))
        zoom = lambda z: C.VIEW / (C.VIEW - min(z + b[2], C.VIEW - 1.5))
        h = s["halo"][i]
        _, outer, _, deep = C.ring(h, A_OUT)
        mid, _, hole, deep_in = C.ring(h, A_IN)
        up = lambda p, z: see(np.c_[p, z])
        # a inclinacao do aro ja esta na forma aprovada; so o giro de moeda (hy) ganha perspectiva
        turn = lambda q: h[2] + C.MID * np.cos(q) * math.sin(math.radians(h[5])) * (1 + h[6])
        O, H, M = up(outer, turn(A_OUT)), None if hole is None else up(hole, turn(A_IN)), up(mid, turn(A_IN))
        near, near_in = deep >= h[2], deep_in >= h[2]
        items = []
        for j in range(2):
            a = s["asas"][i][j]
            f = lambda p, a=a, j=j: see(C.pose_wing(a, 2 * j - 1, *_skin(p, None)))
            items.append((a[2] + .30 * math.sin(math.radians(a[7])), WINGS[j], f, a[9]))
        for j in range(3):
            q = s["tracos"][i][j]
            if q[4] > .04:
                items.append((q[2], STROKES[j], lambda p, q=q, j=j: up(C.pose_stroke(q, j, *_skin(p, j)), np.full(len(p), q[2])), s["enfia"][i][j]))
        if card is not None:
            items.append((card[2] - b[2], "carta", None, card[5] if len(card) > 5 else 0))
        thick = max(1e-3, float(deep.max() - h[2]))
        lo, hi = O.min(0) - .12, O.max(0) + .12

        def meets(it):
            if it[3] > .5:
                return True
            if abs(it[0] - h[2]) >= thick:
                return False
            p = self.card_box(card) if it[1] == "carta" else it[2](it[1].pts)
            return bool((p.max(0) > lo).all() and (p.min(0) < hi).all())
        split = H is not None and any(meets(it) for it in items)
        if split:
            jobs = [(h[2] - thick / 2, "fundo", None, 0), (h[2] + thick / 2, "frente", None, 0)]
        else:
            jobs = [(h[2], "aro", None, 0)]
        inside = lambda it: (min(max(it[0], h[2] - thick * .4), h[2] + thick * .4), *it[1:]) if it[3] > .5 else it
        for z, P, f, tuck in sorted([inside(it) for it in items] + jobs, key=lambda q: q[0]):
            self.wk = zoom(z)
            if P == "aro":
                self.halo(O, H, boil)
            elif P == "fundo":
                self.arc(O, H, ~near, ~near_in, boil, 0)
            elif P == "frente":
                self.arc(O, H, near, near_in, boil, RING.margin)
            else:
                old = self.im.copy() if tuck > .5 else None
                if P == "carta":
                    self.card(card)
                else:
                    self.body(P, f, boil)
                if old is not None:                      # enfiada na aureola: some o que passa da borda da frente
                    e = np.flatnonzero(near_in)
                    e = e[np.argsort(M[e, 0])]
                    rim = M[e]
                    poly = np.vstack([rim, [[rim[-1, 0], rim[-1, 1] + 8], [rim[0, 0], rim[0, 1] + 8]]])
                    mask = np.zeros(self.im.shape[:2], np.uint8)
                    cv2.fillPoly(mask, [self.px(poly)], 255, cv2.LINE_AA, 4)
                    m = mask[..., None].astype(np.uint16)
                    self.im[:] = ((old * m + self.im * (255 - m)) // 255).astype(np.uint8)
        self.wk = 1.0
        return self.out()

    def body(self, P, f, boil):
        line = f(P.pts)
        cv2.polylines(self.im, [self.px(line)], True, VOID, int(self.k * .15 * self.wk), cv2.LINE_AA, 4)
        self.fill(line, self.ink if P.solid else VOID)
        if P.hatch and not P.solid:
            pts, n, ws = P.lines(boil, self.lod)
            if len(pts):
                q = self.px(f(pts))
                for a, b, w in zip(n[:-1], n[1:], ws):
                    cv2.polylines(self.im, [q[a:b]], False, self.ink, max(1, int(round(max(1.1 * self.ss, w * self.k * self.wk)))), cv2.LINE_AA, 4)
        for off, w in P.jit[boil][:2 if self.k / self.ss > 40 else 1]:
            self.stroke(line + off, w)

    def halo(self, O, H, boil):
        cv2.polylines(self.im, [self.px(O)], True, VOID, int(self.k * .15 * self.wk), cv2.LINE_AA, 4)
        if H is not None:
            cv2.polylines(self.im, [self.px(H)], True, VOID, int(self.k * .15 * self.wk), cv2.LINE_AA, 4)
        cv2.fillPoly(self.im, [self.px(O)] + ([] if H is None else [self.px(H)]), self.ink, cv2.LINE_AA, 4)
        for P, line in ((RING, O), (HOLE, H)):
            if line is not None:
                for off, w in P.jit[boil]:
                    self.stroke(line + off, w)

    def arc(self, O, H, on, on_in, boil, margin):
        """Meia aureola, para algo passar por dentro dela."""
        def run(ok, more=1):
            n, start = len(ok), np.flatnonzero(ok & ~np.roll(ok, 1))
            if not len(start):
                return np.arange(n)
            m = int(ok.sum())
            return (start[0] - more + np.arange(m + 2 * more)) % n
        a, b = run(on), run(on_in)
        if np.hypot(*(O[a[0]] - H[b[0]])) > np.hypot(*(O[a[0]] - H[b[-1]])):
            b = b[::-1]
        if margin:
            for q in (O[a], H[b]):
                if len(q) > 12:
                    cv2.polylines(self.im, [self.px(q[5:-5])], False, VOID, int(self.k * (margin * 2 + .05) * self.wk), cv2.LINE_AA, 4)
        self.fill(np.vstack([O[a], H[b][::-1]]), self.ink)
        for P, line, idx in ((RING, O, a), (HOLE, H, b)):
            for off, w in P.jit[boil]:
                self.stroke((line + off)[idx], w[idx], closed=False)

    def card_box(self, c, box=((-.31, -.44), (.31, -.44), (.31, .44), (-.31, .44))):
        a = math.radians(c[3])
        return C.flat(np.array([[c[0] + x * math.cos(a) + y * math.sin(a), c[1] - x * math.sin(a) + y * math.cos(a), c[2]] for x, y in box]))

    def card(self, c):
        """Carta de costas, so para situar o gesto: x, up, z, giro, quanto dela ja foi riscada (0..1), enfiada na aureola (0 ou 1)."""
        old = self.im.copy() if len(c) > 4 and c[4] < 1 else None
        R = lambda pts: self.card_box(c, pts)
        dim = tuple(int(v * .45) for v in CREAM)
        box = [(-.31, -.44), (.31, -.44), (.31, .44), (-.31, .44)]
        cv2.polylines(self.im, [self.px(R(box))], True, VOID, int(self.k * .13), cv2.LINE_AA, 4)
        self.fill(R(box))
        t = np.linspace(-.6, .6, 40)
        for i in range(-7, 8):
            for sgn in (1, -1):
                p = np.c_[t, sgn * t * 1.15 + i * .12]
                p = p[(np.abs(p[:, 0]) < .29) & (np.abs(p[:, 1]) < .42)]
                if len(p) > 1:
                    self.poly(R(p[[0, -1]]), .010, dim)
        e = np.vstack([np.linspace(p, q, 12)[:-1] for p, q in zip(box, box[1:] + box[:1])])
        k = np.arange(len(e))
        self.stroke(R(e + (np.stack([noise(k * .5, 3), noise(k * .5, 9)], 1) - .5) * .03), .04, CREAM)
        rune = R([(-.14, -.2), (-.14, .2), (0, .04), (.14, .2), (.14, -.2)])
        self.poly(rune, .12, VOID)
        self.poly(rune, .042, CREAM)
        if old is not None:
            q = max(0.0, float(c[4]))
            mask = np.zeros(self.im.shape[:2], np.uint8)
            cv2.fillPoly(mask, [self.px(R([(-.42, -.56), (.42, -.56), (.42, -.56 + 1.12 * q), (-.42, -.56 + 1.12 * q)]))], 255, cv2.LINE_AA, 4)
            w = mask[..., None].astype(np.uint16)
            self.im[:] = ((self.im * w + old * (255 - w)) // 255).astype(np.uint8)


def tela(size=SIZE, ss=2):
    return Tela(size, size, UNIT * size / SIZE, ss, center=(size / 2, size / 2 + FOOT * size / SIZE))


def load(name):
    p = importlib.util.spec_from_file_location("gesto_" + name, os.path.join(HERE, "gestos", name + ".py"))
    m = importlib.util.module_from_spec(p)
    p.loader.exec_module(m)
    return m.CLIP


def exists():
    have = {os.path.basename(p)[:-3] for p in glob.glob(os.path.join(HERE, "gestos", "*.py"))}
    return [n for n in ORDER if n in have]


def card_at(s, i):
    """A carta presa ao gesto; depois de solta, so a indicacao do voo (no jogo vale o voo que ja existe)."""
    if s["card"] is None:
        return None
    last = len(s["card"]) - 1
    if i <= last:
        return s["card"][i]
    if "release" not in s:
        return None
    a, b = s["card"][last][:4], s["card"][last - 1][:4]
    t = (i - last) / 15
    if t > 1:
        return None
    x, spin = s["land"]
    goal = np.array([x, -1.7, 3.6, a[3] + spin * (i - last) / 2])
    w = t * t * (3 - 2 * t)
    return (a + (a - b) * (i - last)) * (1 - w) + goal * w


def timeline(clips, names, idle_in=.55, idle_out=1.1, loop=True):
    """Como o jogo toca: parado vivo, entra no gesto com 0,05 s de mistura e volta ao parado com 0,15 s."""
    idle = clips["idle"]
    n0 = idle["N"] - 1
    seq, first = [], n0 - int(idle_in * C.FPS)
    at = first
    for _ in range(int(idle_in * C.FPS)):
        seq.append((idle, at % n0, None, 0, 0, None))
        at += 1
    for name in names:
        s = clips[name]
        for j in range((s["N"] - 1) * (2 if s["loop"] and name != "idle" else 1)):
            w = min(1, (j + 1) / (9 if s["loop"] else 3))
            i, c = j % (s["N"] - 1), card_at(s, j)
            seq.append((idle, (at + j) % n0, s, i, w, c) if w < 1 else (s, i, None, 0, 0, c))
        last = 0 if s["loop"] else s["N"] - 1
        for j in range(int(idle_out * C.FPS)):
            w = min(1, (j + 1) / 9)
            seq.append((s, last, idle, j % n0, w, None) if w < 1 else (idle, j % n0, None, 0, 0, None))
            at = j + 1
    if loop:                                             # emenda o fim com o comeco
        for j in range(12):
            seq.append((idle, at % n0, idle, (first - 12 + j) % n0, (j + 1) / 13, None))
            at += 1
    return seq


def pose_of(e):
    a, i, b, j, w, _ = e
    return C.blend(a, i, a, i, 0) if b is None else C.blend(a, i, b, j, w)


def ffmpeg(path, w, h, crf=17, threads=2):
    return subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{w}x{h}", "-r", str(C.FPS), "-i", "-", "-c:v", "libx264",
                             "-preset", "medium", "-threads", str(threads), "-crf", str(crf), "-pix_fmt", "yuv420p", "-movflags", "+faststart", path], stdin=subprocess.PIPE)


def encode(path, seq, size=SIZE):
    cv, ff = tela(size), ffmpeg(path, size, size)
    for f, e in enumerate(seq):
        ff.stdin.write(cv.frame(pose_of(e), 0, int(f / C.FPS * 7) % 3, e[5]).tobytes())
    ff.stdin.close()
    assert ff.wait() == 0


def sheet(name, step=2, a=0, b=None, cell=330, cols=6, path=None):
    s = C.solve(load(name))
    b = s["N"] - 1 if b is None else min(b, s["N"] - 1)
    cv, ims, at = tela(cell * 2, 1), [], list(range(a, b + 1, step))
    for i in at:
        ims.append(cv.frame(s, i, int(i / C.FPS * 7) % 3, card_at(s, i)))
    ink = np.max([im.max(2) for im in ims], 0) > 60           # recorta a area usada, para o desenho ficar grande
    y, x = np.flatnonzero(ink.any(1)), np.flatnonzero(ink.any(0))
    cx, w = (x[0] + x[-1]) // 2, max(x[-1] - x[0], y[-1] - y[0]) // 2 + 12
    y0, y1, x0, x1 = max(0, y[0] - 30), min(cell * 2, y[-1] + 12), max(0, cx - w), min(cell * 2, cx + w)
    k = cell / (x1 - x0)
    for n, i in enumerate(at):
        im = cv2.resize(ims[n][y0:y1, x0:x1], (cell, int((y1 - y0) * k)), interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC)
        cv2.putText(im, f"{i} ({i / 2:g})", (6, 16), cv2.FONT_HERSHEY_SIMPLEX, .45, (255, 215, 107), 1, cv2.LINE_AA)
        cv2.rectangle(im, (0, 0), (im.shape[1] - 1, im.shape[0] - 1), (60, 52, 44), 1)
        ims[n] = im
    while len(ims) % cols:
        ims.append(np.zeros_like(ims[0]))
    path = path or os.path.join(OUT, name + ".jpg")
    cv2.imwrite(path, np.vstack([np.hstack(ims[r:r + cols]) for r in range(0, len(ims), cols)]), [cv2.IMWRITE_JPEG_QUALITY, 88])
    print("FOLHA", path, s["N"], "quadros")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    kind, name, rest = sys.argv[1], sys.argv[2], sys.argv[3:]
    if kind == "folha":
        sheet(name, *(int(v) for v in rest))
    elif kind == "quadro":
        s, i = C.solve(load(name)), int(rest[0])
        cv2.imwrite(rest[1], tela().frame(s, i, 0, card_at(s, i)))
    else:
        names = exists() if name == "todos" else [name, *rest]
        clips = {n: C.solve(load(n)) for n in {*names, "idle"}}
        for n in names:
            seq = [(clips["idle"], i, None, 0, 0, None) for i in range(clips["idle"]["N"] - 1)] if n == "idle" else timeline(clips, [n])
            encode(os.path.join(OUT, n + ".mp4"), seq)
            print("VIDEO", n, len(seq), flush=True)
