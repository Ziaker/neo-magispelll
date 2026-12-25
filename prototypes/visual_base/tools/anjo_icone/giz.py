"""Giz do jogo para icones de personagem, em numpy e OpenCV: contorno passado duas vezes, riscado cruzado preso a peca
e desenho refeito 7 vezes por segundo. O traco segue shaders/icon.gdshader e Shapes.scribble.

Unidades: x para a direita, y para baixo, centro do icone em (0, 0), de -1.2 a 1.2.
"""
import math

import cv2
import numpy as np

cv2.setNumThreads(1)
TAU = math.tau
bgr = lambda h: tuple(int(h[i:i + 2], 16) for i in (5, 3, 1))
GOLD, RED, BLUE, VOID, CREAM = bgr("#FFD76B"), bgr("#FF6B6B"), bgr("#6BB6FF"), bgr("#08090B"), bgr("#EFE7D6")


def hsh(n):
    x = np.sin(np.asarray(n, float) * 127.1 + 311.7) * 43758.5453
    return x - np.floor(x)


def noise(x, s):
    x = np.asarray(x, float)
    i = np.floor(x)
    f = x - i
    f = f * f * (3 - 2 * f)
    return hsh(i + s * 57) * (1 - f) + hsh(i + 1 + s * 57) * f


def path(d, n=18):
    """M, L, Q e C absolutos, separados por espaco ou virgula, viram pontos."""
    import re
    tok = re.findall(r"[MLQC]|-?\d*\.?\d+", d)
    out, i, c, p0 = [], 0, "", np.zeros(2)
    while i < len(tok):
        if tok[i] in "MLQC":
            c = tok[i]
            i += 1
        k = {"M": 1, "L": 1, "Q": 2, "C": 3}[c]
        pts = [p0] + [np.array([float(tok[i + 2 * j]), float(tok[i + 2 * j + 1])]) for j in range(k)]
        i += 2 * k
        if c == "M":
            out.append(pts[1])
        elif c == "L":
            out.append(pts[1])
        else:
            for u in np.linspace(0, 1, n)[1:]:
                q = pts
                while len(q) > 1:
                    q = [a + (b - a) * u for a, b in zip(q[:-1], q[1:])]
                out.append(q[0])
        p0 = pts[-1]
    out = np.array(out)
    keep = np.r_[True, np.hypot(*np.diff(out, axis=0).T) > 1e-6]
    out = out[keep]
    return out[:-1] if np.hypot(*(out[0] - out[-1])) < 1e-6 else out


def flip(p):
    return (np.asarray(p) * [-1, 1])[::-1]


def resample(p, step=.035, closed=True):
    p = np.asarray(p, float)
    if closed:
        p = np.vstack([p, p[:1]])
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    # os cantos ficam exatos: cada trecho e dividido por conta propria
    out = []
    for a, b in zip(p[:-1], p[1:]):
        n = max(1, int(round(math.dist(a, b) / step)))
        out.append(a + (b - a) * (np.arange(n) / n)[:, None])
    out = np.vstack(out)
    return out if closed else np.vstack([out, p[-1:]])


def inside(poly, p):
    x, y = p[:, 0], p[:, 1]
    r = np.zeros(len(p), bool)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        c = (a[1] > y) != (b[1] > y)
        r ^= c & (x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
    return r


def ellipse(rx, ry, cx=0, cy=0, n=64):
    a = np.arange(n) * TAU / n
    return np.c_[cx + np.cos(a) * rx, cy + np.sin(a) * ry]


def rot(p, deg, at=(0, 0)):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    q = np.asarray(p) - at
    return np.c_[c * q[:, 0] - s * q[:, 1], s * q[:, 0] + c * q[:, 1]] + at


def hatch_runs(poly, boil, lod=1, fams=((.8, .078, 2), (-.7, .088, 5)), dense=1.0, area=None):
    """Riscos cruzados dentro do contorno parado: lista de (pontos, meia espessura)."""
    lo, hi = poly.min(0), poly.max(0)
    c, rad = (lo + hi) / 2, float(np.hypot(*(hi - lo))) / 2 + .05
    out = []
    for ang, gap, s in fams:
        gap = gap * lod * dense
        ca, sa = math.cos(ang), math.sin(ang)
        cu, cv = c[0] * ca + c[1] * sa, -c[0] * sa + c[1] * ca
        for r in range(int(math.floor((cv - rad) / gap)), int(math.ceil((cv + rad) / gap)) + 1):
            u = np.arange(cu - rad, cu + rad, .014)
            v = r * gap + (noise(u * 1.3 + 9, r + s * 31) - .5) * .09 + (noise(u * 4 + boil * 3.1, r + s * 17) - .5) * .018
            p = np.c_[u * ca - v * sa, u * sa + v * ca]
            ok = (noise(u * 1.5 + 40, r * 3 + s * 13) > .25) & inside(poly, p)
            if area is not None:
                ok &= inside(area, p)
            e = np.flatnonzero(np.diff(np.r_[0, ok.astype(int), 0]))
            for a, b in zip(e[::2], e[1::2]):
                if b - a > (3 if area is None else 9):
                    idx = np.unique(np.r_[np.arange(a, b, 4), b - 1])
                    out.append((p[idx], .013 * (.7 + .7 * float(hsh(r + s * 9)))))
    return out


class Piece:
    """Contorno fechado preso a uma pele. warp(pontos, t) leva o desenho parado para a pose do instante t."""

    def __init__(self, line, warp=None, z=0.0, seed=1, hatch=True, solid=False, width=1.0, soft=1.0, margin=0.0, dense=1.0, clip=None, veins=(), fams=None, area=None, empty=False):
        self.empty = empty
        self.poly = np.asarray(line, float)
        self.pts = resample(self.poly)
        self.warp, self.z, self.seed = warp, z, seed
        self.hatch, self.solid, self.width, self.soft, self.margin, self.dense, self.clip = hatch, solid, width, soft, margin, dense, clip
        self.area = area
        self.fams = fams or ((.8, .078, 2), (-.7, .088, 5))
        self.veins = [resample(v, closed=False) for v in veins]
        self.runs = {}
        k = np.arange(len(self.pts))
        self.jit = []
        for boil in range(3):
            rows = []
            for run in range(2):
                s, j = seed * 7 + run * 3 + boil * 13, (.034 if run else .02) * soft
                off = np.stack([noise(k * .17, s) - .5, noise(k * .17, s + 50) - .5], 1) * j * 2
                rows.append((off, (.026 if run else .05) * width * (.7 + .6 * noise(k * .105, s + 90))))
            self.jit.append(rows)

    def at(self, p, t):
        return p if self.warp is None else self.warp(p, t)

    def lines(self, boil, lod):
        key = (boil, lod)
        if key not in self.runs:
            runs = hatch_runs(self.poly, boil, lod, self.fams, self.dense, self.area) if self.hatch else []
            n = np.cumsum([0] + [len(r[0]) for r in runs])
            self.runs[key] = (np.vstack([r[0] for r in runs]) if runs else np.zeros((0, 2)), n, [r[1] for r in runs])
        return self.runs[key]


class Canvas:
    def __init__(self, w, h, unit, ss=2, ink=GOLD, center=None, back=True):
        self.w, self.h, self.ss, self.k, self.ink, self.wk, self.M = w, h, ss, unit * ss, ink, 1.0, None
        self.off = np.array(center if center is not None else (w / 2, h / 2), float) * ss
        self.im = np.empty((h * ss, w * ss, 3), np.uint8)
        self.im[:] = VOID
        self.lod = 2 ** max(0, math.ceil(math.log2(9.0 / (.078 * unit)))) if unit < 116 else 1

    def clear(self):
        self.im[:] = VOID

    def place(self, x, y, unit, ink):
        self.off, self.k, self.ink = np.array([x, y], float) * self.ss, unit * self.ss, ink
        self.lod = 2 ** max(0, math.ceil(math.log2(9.0 / (.078 * unit)))) if unit < 116 else 1
        return self

    def px(self, p):
        p = np.asarray(p) if self.M is None else np.asarray(p) @ self.M      # M inclina o desenho como o rosto no jogo
        return np.round((p * self.k + self.off) * 16).astype(np.int32)

    def fill(self, p, color=VOID, im=None):
        cv2.fillPoly(self.im if im is None else im, [self.px(p)], color, cv2.LINE_AA, 4)

    def poly(self, p, w, color=None, closed=False):
        cv2.polylines(self.im, [self.px(p)], closed, color or self.ink, max(1, int(round(w * self.k))), cv2.LINE_AA, 4)

    def stroke(self, p, w, color=None, closed=True):
        """Linha com espessura variando ponto a ponto."""
        q, color = self.px(p), color or self.ink
        n = np.roll(q, -1, 0) if closed else q[1:]
        w = np.maximum(1.3 * self.ss, np.broadcast_to(w, len(q)) * self.k * self.wk)
        for a, b, e in zip(q.tolist(), n.tolist(), np.round(w).astype(int).tolist()):
            cv2.line(self.im, a, b, color, e, cv2.LINE_AA, 4)

    def piece(self, P, t, boil):
        line = P.at(P.pts, t)
        old = None
        if P.clip is not None:                       # so aparece dentro de outro contorno (iris atras da palpebra)
            q = self.px(line) / 16                   # so a area do olho entra na conta
            m = int(self.k * .12) + 2
            x0, y0 = np.maximum(0, q.min(0) - m).astype(int)
            x1, y1 = np.minimum([self.im.shape[1], self.im.shape[0]], q.max(0) + m).astype(int)
            if x1 <= x0 or y1 <= y0:
                return
            box = (slice(y0, y1), slice(x0, x1))
            old = self.im[box].copy()
        if P.margin:
            cv2.polylines(self.im, [self.px(line)], True, VOID, int(self.k * (P.margin * 2 + .05)), cv2.LINE_AA, 4)
        if not P.empty:
            self.fill(line, self.ink if P.solid else VOID)
        if P.hatch and not P.solid:
            pts, n, ws = P.lines(boil, self.lod)
            if len(pts):
                q = self.px(P.at(pts, t))
                floor = 1.1 * self.ss
                for a, b, w in zip(n[:-1], n[1:], ws):
                    cv2.polylines(self.im, [q[a:b]], False, self.ink, max(1, int(round(max(floor, w * self.k)))), cv2.LINE_AA, 4)
        for i, v in enumerate(P.veins):
            k = np.arange(len(v))
            j = np.stack([noise(k * .21, P.seed + i * 5 + boil * 13) - .5, noise(k * .21, P.seed + 40 + i * 5 + boil * 13) - .5], 1) * .035
            self.stroke(P.at(v, t) + j, .030 * P.width * (.35 + .65 * (1 - k / max(1, len(v) - 1))), closed=False)
        for off, w in P.jit[boil][:(2 if self.k / self.ss > 40 else 1) if P.width else 0]:
            self.stroke(line + off, w)
        if old is not None:
            mask = np.zeros(old.shape[:2], np.uint8)
            cv2.fillPoly(mask, [self.px(P.clip(t)) - np.array([x0, y0]) * 16], 255, cv2.LINE_AA, 4)
            a = mask[..., None].astype(np.uint16)
            self.im[box] = ((self.im[box] * a + old * (255 - a)) // 255).astype(np.uint8)

    def icon(self, design, t, boil):
        """design.fit = (escala, dx, dy) ajusta o desenho a caixa comum; o traco mantem a espessura."""
        e, dx, dy = getattr(design, "fit", (1.0, 0.0, 0.0))
        k, off = self.k, self.off
        self.off, self.k, self.wk = off + (np.array([dx, dy]) if self.M is None else np.array([dx, dy]) @ self.M) * k, k * e, 1 / e
        for op in design(t):
            if isinstance(op, Piece):
                self.piece(op, t, boil)
            else:
                op(self, t, boil)
        self.off, self.k, self.wk = off, k, 1.0

    def out(self):
        return cv2.resize(self.im, (self.w, self.h), interpolation=cv2.INTER_AREA)


class Ring:
    """Aro de secao redonda no espaco: raio R, tubo r. pose(t) devolve (e1, e2, giro, centro): eixos 3D
    (x direita, y baixo, z para quem ve) e o giro dentro do plano. whole = aro inteiro; half = so a frente ou o fundo."""
    DIST = 7.0

    def __init__(self, R, r, pose, seed=1, gap=.16, width=1.0, margin=.045, hatch=True):
        self.R, self.r, self.pose, self.seed, self.gap, self.margin, self.hatch = R, r, pose, seed, gap, margin, hatch
        self.n = n = max(48, int(TAU * R / .035))
        k = np.arange(n)
        fade = np.clip((n - k) / 14, 0, 1)                      # a volta fecha sem degrau
        loop = lambda f: f(k) * fade + f(k - n) * (1 - fade)
        self.jit = []
        for boil in range(3):
            rows = []
            for run in range(2):
                for side in range(2):
                    q, j = seed * 7 + run * 3 + boil * 13 + side * 5, .034 if run else .02
                    off = (loop(lambda x: noise(x * .17 + 90, q)) - .5) * j * 2
                    rows.append((side, off, (.026 if run else .05) * width * (.7 + .6 * loop(lambda x: noise(x * .105 + 90, q + 90)))))
            self.jit.append(rows)

    def world(self, a, t):
        e1, e2, _, c = self.pose(t)
        q = (np.cos(a)[:, None] * np.asarray(e1, float) + np.sin(a)[:, None] * np.asarray(e2, float)) * self.R
        s = self.DIST / (self.DIST - q[:, 2])
        return np.c_[q[:, 0] * s + c[0], q[:, 1] * s + c[1]], q[:, 2], s

    def rim(self, t):
        """Centro do tubo, bordas de fora e de dentro (com o laco das pontas marcado) e profundidade."""
        m = np.arange(self.n) * TAU / self.n + self.pose(t)[2]
        p, z, s = self.world(m, t)
        d = np.roll(p, -1, 0) - np.roll(p, 1, 0)
        d /= np.maximum(1e-6, np.hypot(*d.T))[:, None]
        nrm = np.c_[-d[:, 1], d[:, 0]]
        if ((p - p.mean(0)) * nrm).sum() < 0:
            nrm = -nrm
        r = self.r * s
        A, B = p + nrm * r[:, None], p - nrm * r[:, None]
        near = np.sqrt(((B[:, None] - p[None]) ** 2).sum(2)).min(1)
        return p, z, s, nrm, A, B, near > r * .96

    def hole(self, t):
        """Contorno do vao, por dentro do aro."""
        *_, B, ok = self.rim(t)
        return B[ok]

    def whole(self):
        return lambda cv, t, boil: self._draw(cv, t, boil, None)

    def half(self, front):
        return lambda cv, t, boil: self._draw(cv, t, boil, front)

    def _draw(self, cv, t, boil, front):
        spin = self.pose(t)[2]
        p, z, s, nrm, A, B, ok = self.rim(t)
        n = self.n
        on = np.ones(n, bool) if front is None else (z >= 0) if front else (z < 0)
        if not on.any():
            return
        ends = on & ~np.roll(on, 1)
        if ends.any():
            idx = (np.flatnonzero(ends)[0] + np.arange(int(on.sum()))) % n
            closed = False
        else:
            idx, closed = np.arange(n), True
        if closed:
            for q in (A, B[ok]):
                cv2.polylines(cv.im, [cv.px(q)], True, VOID, int(cv.k * (self.margin * 2 + .05)), cv2.LINE_AA, 4)
            cv2.fillPoly(cv.im, [cv.px(A), cv.px(B[ok])], VOID, cv2.LINE_AA, 4)
        else:
            step = TAU * self.R / n
            c0 = int(round(self.r / step))
            for j in range(7):                                   # o respiro nasce do zero nas pontas: a emenda nao corta
                cut = c0 + int(j * .07 / step)
                if len(idx) > 2 * cut + 2:
                    q = p[idx[cut:len(idx) - cut]]
                    cv2.polylines(cv.im, [cv.px(q)], False, VOID, max(1, int(cv.k * 2 * (self.r + (self.margin + .02) * j / 6))), cv2.LINE_AA, 4)
        # riscado atravessado, preso ao aro
        cnt = max(6, int(round(TAU * self.R / (self.gap * max(1, cv.lod / 2))))) if self.hatch else 0
        for j in range(cnt):
            for sgn, seed in ((1, 3), (-1, 8)):
                if hsh(j * 3 + seed) < .16:
                    continue
                a0 = j * TAU / cnt + spin + (hsh(j + seed) - .5) * .06 + (hsh(j + seed + boil * 7) - .5) * .02
                u = np.linspace(-.92, .92, 6)
                q, zz, ss = self.world(a0 + sgn * u * self.r * 1.1 / self.R, t)
                keep = np.ones(6, bool) if front is None else (zz >= 0) if front else (zz < 0)
                if keep.sum() < 2:
                    continue
                e = self.world(np.array([a0 - .02, a0 + .02]), t)[0]
                dd = (e[1] - e[0]) / max(1e-6, math.dist(e[0], e[1]))
                q = q + np.array([-dd[1], dd[0]]) * (u * self.r * ss)[:, None]
                cv.poly(q[keep], max(1.1 * cv.ss / cv.k, .013 * (.7 + .7 * float(hsh(j + seed * 9)))))
        if not closed:                                           # o traco passa um pouco da emenda
            m = 5
            idx = np.r_[(idx[0] - np.arange(m, 0, -1)) % n, idx, (idx[-1] + np.arange(1, m + 1)) % n]
        for side, off, w in self.jit[boil][:4 if cv.k / cv.ss > 40 else 2]:
            use = idx if side == 0 else idx[ok[idx]]
            S = A if side == 0 else B
            if len(use) > 2:
                cv.stroke(S[use] + nrm[use] * off[use][:, None], w[use], closed=closed)


# ------------------------------------------------------------------------ outros dois, para comparar
def leaf(l, w, seg=14):
    t = np.arange(seg + 1) / seg
    top = np.c_[(t - .5) * l, -np.sin(np.pi * t) * w * .42]
    t = 1 - np.arange(1, seg) / seg
    return np.vstack([top, np.c_[(t - .5) * l, np.sin(np.pi * t) * w * .58]])


_eye = rot(leaf(.62, .42), math.degrees(.62))
_t = -1 + np.arange(13) / 6
_grin = np.vstack([np.c_[_t * .82, .12 + .30 * (1 - _t * _t)], [(.55, .86), (.45, .5), (0, .62), (-.45, .5), (-.55, .86)]])
BEAST = [Piece(_eye * [1, 1] + [-.62, -.42], seed=1), Piece(_eye * [-1, 1] + [.62, -.42], seed=2), Piece(_grin, seed=3)]
_a = np.arange(8) * TAU / 8 - TAU / 4
_star = np.c_[1.0 + np.cos(_a) * np.where(np.arange(8) % 2, .072, .24), -.24 + np.sin(_a) * np.where(np.arange(8) % 2, .072, .24)]
HAT = [Piece(path("M-.56 .40 C-.50 -.10 -.36 -.62 -.04 -.94 C.26 -1.22 .78 -1.10 .96 -.60 C.74 -.80 .46 -.76 .38 -.52 C.36 -.20 .48 .12 .56 .40 C.20 .50 -.20 .50 -.56 .40"), seed=1),
       Piece(path("M-1.16 .46 C-.70 .72 .70 .72 1.16 .46 C.92 1.02 -.92 1.02 -1.16 .46"), seed=2), Piece(_star, seed=3, soft=.55, width=.85)]
beast = lambda t: BEAST
hat = lambda t: HAT
