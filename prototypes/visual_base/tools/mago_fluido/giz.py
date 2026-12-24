"""Desenha o Chapeu no traco de giz do jogo, visto pela camera do jogo, e grava videos e folhas de quadros.

O riscado nasce no desenho parado e fica preso a pele: dobra e estica junto com o chapeu, sem escorregar.

Uso: python giz.py folha <gesto> [passo] [de] [ate]      folha de quadros em <saida>/<gesto>.jpg
     python giz.py video <gesto|todos> [...]             <saida>/<gesto>.mp4 a 60 quadros por segundo
     A pasta de saida vem da variavel MAGO_SAIDA.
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
import motor as M  # noqa: E402

cv2.setNumThreads(1)
OUT = os.environ.get("MAGO_SAIDA", ".")
INK, VOID, PAPER = (255, 182, 107), (11, 9, 8), (214, 231, 239)      # BGR
ORDER = ["idle", "look", "throw_low", "throw_spin", "throw_high", "react", "attack", "damage", "laugh", "hurt"]
SIZE, UNIT, FOOT = 960, 188, 130         # lado do video, pixels por unidade e quanto o centro desce

# camera do jogo: em (0,-9.6,2.6), olhando para (0,-1.05,1.75)
_c, _t = np.array([0, -9.6, 2.6]), np.array([0, -1.05, 1.75])
_f = _t - _c
_D = np.linalg.norm(_f)
_f = _f / _D
_u = np.array([0, -_f[2], _f[1]])
BASE_Y = -1.05


def project(p):
    q = np.stack([p[:, 0] * M.K, BASE_Y - p[:, 2] * M.K, M.CENTER[1] + p[:, 1] * M.K], 1) - _c
    z = q @ _f
    return np.stack([q[:, 0] / z * _D / M.K, -(q @ _u) / z * _D / M.K], 1)


_v = lambda n: np.modf(np.sin(np.asarray(n, float) * 127.1 + 311.7) * 43758.5453)[0]


def hsh(n):
    x = np.sin(np.asarray(n, float) * 127.1 + 311.7) * 43758.5453
    return x - np.floor(x)


def noise(x, s):
    x = np.asarray(x, float)
    i = np.floor(x)
    f = x - i
    return hsh(i + s * 57) * (1 - f * f * (3 - 2 * f)) + hsh(i + 1 + s * 57) * f * f * (3 - 2 * f)


def resample(p, step):
    out = []
    for a, b in zip(p[:-1], p[1:]):
        n = max(1, int(round(math.dist(a, b) / step)))
        out.append(a + (b - a) * (np.arange(n) / n)[:, None])
    return np.vstack(out + [p[-1:]])


def inside(poly, p):
    x, y = p[:, 0], p[:, 1]
    r = np.zeros(len(p), bool)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        c = (a[1] > y) != (b[1] > y)
        r ^= c & (x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
    return r


class Part:
    """Uma peca pronta para desenhar: contorno fechado, faixas de preenchimento e riscado, tudo preso a pele."""

    def __init__(self, i):
        self.i = i
        if i == 0:
            grid = M.CROWN
            t = np.repeat(M.T[:, None], M.NV, 1)
            v = np.repeat(M.V[None], M.NT, 0)
            self.grid = M.Skin(0, grid.reshape(-1, 2), (t.ravel(), v.ravel()))
            left, right, base = grid[:, 0], grid[:, -1], grid[0]
            line = np.vstack([left, right[::-1][1:], base[::-1][1:]])
            tv = np.vstack([np.c_[M.T, 0 * M.T], np.c_[M.T, 0 * M.T + 1][::-1][1:], np.c_[0 * M.V, M.V][::-1][1:]])
        elif i == 1:
            line = np.vstack([M._top, M._bot[::-1][1:]])
            tv = np.r_[M.S, M.S[::-1][1:]][:, None]
        else:
            line, tv = np.vstack([M.STAR, M.STAR[:1]]), None
        d = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
        n = int(round(d[-1] / .035))
        if i == 2:
            pts = resample(line, .035)[:-1]
            self.line = M.Skin(2, pts)
        else:
            q = np.linspace(0, d[-1], n + 1)[:-1]
            pts = np.c_[np.interp(q, d, line[:, 0]), np.interp(q, d, line[:, 1])]
            uv = [np.interp(q, d, tv[:, k]) for k in range(tv.shape[1])]
            self.line = M.Skin(i, pts, uv)
        self.pts, N = pts, len(pts)
        self.poly = line[:-1]
        k = np.arange(N)
        self.jit = []
        soft = .55 if i == 2 else 1.0
        for boil in range(3):
            rows = []
            for run in range(2):
                s, j = (i + 1) * 7 + run * 3 + boil * 13, (.034 if run else .02) * soft
                off = np.stack([noise(k * .17, s) - .5, noise(k * .17, s + 50) - .5], 1) * j * 2
                w = (.026 if run else .05) * (.7 + .6 * noise(k * .105, s + 90)) * (.85 if i == 2 else 1)
                rows.append((off, w))
            self.jit.append(rows)
        # riscado: duas familias de linhas, cortadas no contorno parado
        self.hatch = []
        for boil in range(3):
            runs, all_p, at = [], [], 0
            for ang, gap, s in ((.8, .078, 2), (-.7, .088, 5)):
                ca, sa = math.cos(ang), math.sin(ang)
                for r in range(-int(1.9 / gap) - 1, int(1.9 / gap) + 2):
                    u = np.arange(-1.9, 1.9, .012)
                    v = r * gap + (noise(u * 1.3 + 9, r + s * 31) - .5) * .09 + (noise(u * 4 + boil * 3.1, r + s * 17) - .5) * .018
                    keep = noise(u * 1.5 + 40, r * 3 + s * 13) > .27
                    p = np.c_[u * ca - v * sa, -(u * sa + v * ca)]
                    ok = keep & inside(self.poly, p)
                    if not ok.any():
                        continue
                    e = np.flatnonzero(np.diff(np.r_[0, ok.astype(int), 0]))
                    for a, b in zip(e[::2], e[1::2]):
                        idx = np.unique(np.r_[np.arange(a, b, 5), b - 1])
                        if len(idx) < 2:
                            continue
                        all_p.append(p[idx])
                        runs.append((at, at + len(idx), .013 * (.7 + .7 * float(hsh(r + s * 9)))))
                        at += len(idx)
            self.hatch.append((M.Skin(i, np.vstack(all_p)), runs))


PARTS = None


def parts():
    global PARTS
    PARTS = PARTS or [Part(i) for i in range(3)]
    return PARTS


class Canvas:
    def __init__(self, size=SIZE, unit=UNIT, foot=FOOT, ss=2):
        self.size, self.k, self.ss = size, unit * ss, ss
        self.off = np.array([size / 2, size / 2 + foot]) * ss
        self.im = np.empty((size * ss, size * ss, 3), np.uint8)

    def px(self, p):
        return project(p) * self.k + self.off

    def seg(self, p, w, color):
        q = np.round(p * 16).astype(np.int32)
        for i in range(len(q) - 1):
            cv2.line(self.im, tuple(int(v) for v in q[i]), tuple(int(v) for v in q[i + 1]), color, max(1, int(round(w[i]))), cv2.LINE_AA, 4)

    def fill(self, p, color=VOID):
        cv2.fillPoly(self.im, [np.round(p * 16).astype(np.int32)], color, cv2.LINE_AA, 4)

    def frame(self, s, i, boil, card=None):
        self.im[:] = VOID
        k = self.k
        items = [(s["body"][i][2], 0), (s["body"][i][2] + .031, 1), (s["star"][i][2] + .06, 2)]
        if card is not None:
            items.append((card[2], 9))
        for _, n in sorted(items):
            self.card(card) if n == 9 else self.part(parts()[n], s, i, boil)
        return cv2.resize(self.im, (self.size, self.size), interpolation=cv2.INTER_AREA)

    def part(self, P, s, i, boil):
        k = self.k
        line = self.px(P.line.pose(s, i))
        skin, runs = P.hatch[boil]
        h = self.px(skin.pose(s, i))
        hq = np.round(h * 16).astype(np.int32)
        if P.i == 2:                       # respiro escuro fino, para a estrela nao sumir no riscado
            q = np.round(line * 16).astype(np.int32)
            cv2.polylines(self.im, [q], True, VOID, int(k * .115), cv2.LINE_AA, 4)
        N = len(line)
        if P.i == 0:                       # a copa e pintada da base para a ponta: o tentaculo passa por cima dela
            g = self.px(P.grid.pose(s, i)).reshape(M.NT, M.NV, 2)
            bands = [(a, min(a + 6, M.NT - 1)) for a in range(0, M.NT - 1, 6)]
            lt = P.line.t
            nxt = np.roll(lt, -1)
            mid = (lt + nxt) / 2
            ht = np.array([skin.t[(a + b) // 2] for a, b, _ in runs])
        else:
            bands, mid, ht = [None], np.zeros(N), np.zeros(len(runs))
        for band in bands:
            if band is None:
                self.fill(line)
                on, onh = np.ones(N, bool), None
            else:
                a, b = band
                self.fill(np.vstack([g[a:b + 1, 0], g[b, 1:], g[a:b + 1, -1][::-1][1:], g[a, ::-1][1:]]))
                lo, hi = M.T[a], M.T[b] + (1 if b == M.NT - 1 else 0)
                on = (mid >= lo) & (mid < hi)
            for r, (a, b, w) in enumerate(runs):
                if band is None:
                    cv2.polylines(self.im, [hq[a:b]], False, INK, max(1, int(round(w * k))), cv2.LINE_AA, 4)
                else:
                    t = skin.t[a:b]
                    e = np.flatnonzero((t >= lo - .02) & (t < hi + .02))
                    if len(e) > 1:
                        for c in np.split(e, np.flatnonzero(np.diff(e) > 1) + 1):
                            if len(c) > 1:
                                cv2.polylines(self.im, [hq[a + c[0]:a + c[-1] + 1]], False, INK, max(1, int(round(w * k))), cv2.LINE_AA, 4)
            for off, w in P.jit[boil]:
                p = line + off * [k, k]
                q = np.round(p * 16).astype(np.int32)
                n = np.roll(q, -1, 0)
                for j in np.flatnonzero(on):
                    cv2.line(self.im, (int(q[j, 0]), int(q[j, 1])), (int(n[j, 0]), int(n[j, 1])), INK, max(1, int(round(w[j] * k))), cv2.LINE_AA, 4)

    def card(self, c):
        x, u, z, a = c[:4]
        if len(c) > 4 and c[4] < 1:            # a carta vai sendo riscada de baixo para cima, como no jogo
            old = self.im.copy()
            self.card(c[:4])
            t = math.radians(a)
            box = np.array([[x + px * math.cos(t) + py * math.sin(t), u - px * math.sin(t) + py * math.cos(t), z] for px, py in ((-.4, -.55), (.4, -.55), (.4, -.55 + 1.1 * c[4]), (-.4, -.55 + 1.1 * c[4]))])
            mask = np.zeros(self.im.shape[:2], np.uint8)
            cv2.fillPoly(mask, [np.round(self.px(box) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
            w = mask[..., None].astype(np.uint16)
            self.im[:] = ((self.im * w + old * (255 - w)) // 255).astype(np.uint8)
            return
        a = math.radians(a)
        R = lambda pts: self.px(np.array([[x + px * math.cos(a) + py * math.sin(a), u - px * math.sin(a) + py * math.cos(a), z] for px, py in pts]))
        k = self.k
        box = [(-.31, -.44), (.31, -.44), (.31, .44), (-.31, .44)]
        self.fill(R(box))
        for i in range(-7, 8):
            for sgn in (1, -1):
                t = np.linspace(-.6, .6, 40)
                p = np.c_[t, sgn * t * 1.15 + i * .12]
                p = p[(np.abs(p[:, 0]) < .29) & (np.abs(p[:, 1]) < .42)]
                if len(p) > 1:
                    cv2.polylines(self.im, [np.round(R(p[[0, -1]]) * 16).astype(np.int32)], False, tuple(int(v * .45) for v in PAPER), max(1, int(k * .010)), cv2.LINE_AA, 4)
        e = resample(np.array(box + box[:1], float), .06)
        self.seg(R(e + (np.stack([noise(np.arange(len(e)) * .5, 3), noise(np.arange(len(e)) * .5, 9)], 1) - .5) * .03), np.full(len(e), k * .04), PAPER)
        rune = R([(-.14, .2), (-.14, -.2), (.14, .06), (.14, .2), (.14, -.2), (-.14, .06)])
        rune = np.round(rune * 16).astype(np.int32)
        rune = R([(-.14, -.2), (-.14, .2), (.14, -.06), (.14, .2), (.14, -.2)]) if False else R([(-.14, -.2), (-.14, .2), (0, .04), (.14, .2), (.14, -.2)])
        rune = np.round(rune * 16).astype(np.int32)
        cv2.polylines(self.im, [rune], False, VOID, int(k * .12), cv2.LINE_AA, 4)
        cv2.polylines(self.im, [rune], False, PAPER, int(k * .042), cv2.LINE_AA, 4)


def load(name):
    p = importlib.util.spec_from_file_location("gesto_" + name, os.path.join(HERE, "gestos", name + ".py"))
    m = importlib.util.module_from_spec(p)
    p.loader.exec_module(m)
    return m.CLIP


def exists():
    have = {os.path.basename(p)[:-3] for p in glob.glob(os.path.join(HERE, "gestos", "*.py"))}
    return [n for n in ORDER if n in have]


def card_at(s, i):
    """A carta na mao dele ate soltar; depois, so a indicacao do voo (no jogo vale o voo que ja existe)."""
    if s.get("card") is None:
        return None
    r = s["release"]
    if i <= r:
        return s["card"][i]
    a, b = s["card"][r][:4], s["card"][r - 1][:4]
    t = (i - r) / 15
    if t > 1:
        return None
    v = (a - b)
    x, spin = s["land"]
    free = a + v * (i - r)
    goal = np.array([x, -1.7, 3.6, a[3] + spin * (i - r) / 2])
    w = t * t * (3 - 2 * t)
    return free * (1 - w) + goal * w


def pre(s, name):
    return s


def timeline(clips, names, idle_in=.55, idle_out=1.1, loop=True):
    """Como o jogo toca: parado vivo, entra no gesto com 0,05 s de mistura e volta ao parado com 0,15 s."""
    idle = clips["idle"]
    n0 = idle["N"] - 1
    seq = []
    at = n0 - int(idle_in * M.FPS)
    first = at
    for _ in range(int(idle_in * M.FPS)):
        seq.append((idle, at % n0, None, 0, 0, None))
        at += 1
    for name in names:
        s = clips[name]
        reps = 2 if s["loop"] and name != "idle" else 1
        total = (s["N"] - 1) * reps
        for j in range(total):
            w = min(1, (j + 1) / (9 if s["loop"] else 3))
            c = card_at(s, j)
            i = j % (s["N"] - 1)
            seq.append((idle, (at + j) % n0, s, i, w, c) if w < 1 else (s, i, None, 0, 0, c))
        last = s["N"] - 1 if not s["loop"] else 0
        at = 0
        for j in range(int(idle_out * M.FPS)):
            w = min(1, (j + 1) / 9)
            seq.append((s, last, idle, j % n0, w, None) if w < 1 else (idle, j % n0, None, 0, 0, None))
            at = j + 1
    if loop:                                 # emenda o fim com o comeco
        for j in range(12):
            w = (j + 1) / 13
            seq.append((idle, at % n0, idle, (first - 12 + j) % n0, w, None))
            at += 1
    return seq


def pose_of(e):
    a, i, b, j, w, _ = e
    return M.blend(a, i, a, i, 0) if b is None else M.blend(a, i, b, j, w)


def encode(path, seq, size=SIZE, crf=17):
    cv = Canvas(size, UNIT * size / SIZE, FOOT * size / SIZE)
    ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{size}x{size}", "-r", str(M.FPS), "-i", "-",
                           "-c:v", "libx264", "-preset", "medium", "-threads", "2", "-crf", str(crf), "-pix_fmt", "yuv420p", "-movflags", "+faststart", path], stdin=subprocess.PIPE)
    for f, e in enumerate(seq):
        ff.stdin.write(cv.frame(pose_of(e), 0, int(f / M.FPS * 7) % 3, e[5]).tobytes())
    ff.stdin.close()
    assert ff.wait() == 0


def sheet(name, step=2, a=0, b=None, cell=300, cols=6, path=None):
    s = M.solve(load(name))
    b = s["N"] - 1 if b is None else min(b, s["N"] - 1)
    cv = Canvas(cell * 2, UNIT * cell * 2 / SIZE, FOOT * cell * 2 / SIZE, 1)
    ims = []
    for i in range(a, b + 1, step):
        im = cv2.resize(cv.frame(s, i, int(i / M.FPS * 7) % 3, card_at(s, i)), (cell, cell), interpolation=cv2.INTER_AREA)
        cv2.putText(im, f"{i} ({i / 2:g})", (6, 18), cv2.FONT_HERSHEY_SIMPLEX, .45, (107, 215, 255), 1, cv2.LINE_AA)
        cv2.rectangle(im, (0, 0), (cell - 1, cell - 1), (40, 34, 30), 1)
        ims.append(im)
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
    else:
        names = exists() if name == "todos" else [name, *rest]
        clips = {n: M.solve(load(n)) for n in {*names, "idle"}}
        for n in names:
            seq = [(clips["idle"], i, None, 0, 0, None) for i in range(clips["idle"]["N"] - 1)] if n == "idle" else timeline(clips, [n])
            encode(os.path.join(OUT, n + ".mp4"), seq)
            print("VIDEO", n, len(seq), flush=True)
