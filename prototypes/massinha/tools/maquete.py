"""Maquete: a tela do jogo de hoje (planta tirada por planta.gd) em tres massas. Uso: python3 tools/maquete.py A|B|C
Gera tex/mq_X_*.png, lidos por maquete.gd: cartas, mesa, lugares fora da mesa e a interface inteira."""
import sys, os, json, numpy as np
sys.argv, op = sys.argv[:1], sys.argv[1]
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter as blur, distance_transform_edt as edt, map_coordinates, binary_fill_holes, label, binary_closing, binary_dilation
AQ = os.path.dirname(os.path.abspath(__file__)); RAIZ = AQ + '/../../..'; T = AQ + '/../tex/'; D = RAIZ + '/debug/out/'
R = np.random.default_rng(4)
plan = json.load(open(D + 'maq.json'))
def ruido(h, w, s):
    k = max(1, int(s // 3)); n = blur(R.standard_normal((h // k + 2, w // k + 2)), s / k)
    n = np.asarray(Image.fromarray(n.astype('float32')).resize((w, h), 3)); return n / n.std()
def rolo(m, raio):
    t = np.clip(edt(m) / raio, 0, 1); return np.sqrt(1 - (1 - t) ** 2) * m
def normal(h, f):
    gy, gx = np.gradient(h); n = np.dstack([-gx * f, gy * f, np.ones_like(h)]); return n / np.linalg.norm(n, axis=2, keepdims=True)
def grava(nome, alt, tinta, ao, cor=None, f=8):
    """_n = normal + sombra de contato; _m = r altura, g onde ha traco"""
    n = normal(alt * f, 1)
    Image.fromarray((np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, ao]).clip(0, 1) * 255).astype('uint8')).save(T + f'mq_{op}_{nome}_n.png')
    Image.fromarray((np.dstack([alt, tinta, tinta * 0]).clip(0, 1) * 255).astype('uint8')).save(T + f'mq_{op}_{nome}_m.png')
def torto(m, s, q):
    h, w = m.shape; yy, xx = np.mgrid[0:h, 0:w].astype('float32')
    return map_coordinates(m.astype('float32'), [yy + ruido(h, w, s) * q, xx + ruido(h, w, s) * q], order=1)
def relevo(m, raio):
    """traco -> altura, tinta e sombra; na C o traco e um sulco"""
    r = rolo(m, raio); t = blur(m * 1., .8)
    if op == 'C':
        d = np.clip(edt(~m) / 5, 0, 1)
        borda = np.exp(-((edt(~m) - 3.0) / 2.4) ** 2) * ~m * .30         # a massa empurrada pelo palito
        return .55 - blur(r, .9) * .5 + blur(borda, .8), t, 1 - .55 * blur(m * 1., 1.5)
    return blur(r, .9), t, np.where(m, 1 - .30 * np.clip(1 - edt(m) / 3, 0, 1), 1 - .6 * np.clip(blur(m * 1., 4) * 1.6, 0, 1))

def macico(m):
    """os naipes riscados viram peca inteira"""
    lab, n = label(binary_dilation(m, iterations=5)); out = m.copy()
    for i in range(1, n + 1):
        b = lab == i; ys, xs = np.where(b)
        if len(ys) < 60: continue
        cheio = binary_fill_holes(b)
        if np.ptp(xs) < m.shape[1] * .75: 
            if xs.min() > m.shape[1] * .28 and ys.min() > m.shape[0] * .45: out |= edt(cheio) > 5
    return out

def costas(m):
    """verso macico: a hachura vira o fundo liso; ficam a moldura, as runas e a estrela inteira"""
    cheio = binary_closing(np.pad(m, 20), iterations=6)[20:-20, 20:-20]; lab, _ = label(~cheio)
    estrela = lab == lab[240, 168]; yy, xx = np.mgrid[0:480, 0:336]
    beira = np.minimum(np.minimum(xx, 335 - xx), np.minimum(yy, 479 - yy))
    out = (m & (beira < 20)) | binary_dilation(estrela, iterations=5)
    grosso = binary_dilation(edt(m) > 3.0, iterations=3) & m
    l2, n = label(m & (beira > 24)); maior = np.bincount(l2.ravel())[1:].argmax() + 1
    for i in range(1, n + 1):
        b = l2 == i; ys, xs = np.where(b)
        if i != maior and 60 < len(ys) and np.ptp(ys) > 18 and min(ys.mean(), 480 - ys.mean()) < 110 and min(xs.mean(), 336 - xs.mean()) < 110: out |= b
    return out

def cartas():
    a = np.asarray(Image.open(RAIZ + '/assets/cards/cards.png'))[..., 0] / 255.
    usadas = sorted({tuple(int(v) for v in c[k]) for c in plan['cards'] for k in ('cell', 'back')})
    W, H = 336, 480; alt, tin, ao = [], [], []
    for x, y in usadas:
        m = a[y * 480:y * 480 + 480, x * 336:x * 336 + 336] > .45
        verso = (x, y) in [(7, 5), (8, 5)]
        if (x, y) == (5, 1): m = m.copy(); m[230:455, 120:315] = False   # no Cemiterio o total fica ali
        if op == 'B' and not verso: m = macico(m)
        if op == 'B' and verso: m = costas(m)
        if op != 'C': m = binary_dilation(m, iterations=1)
        h, t, o = relevo(m, 7 if op != 'B' else 13); alt.append(h); tin.append(t); ao.append(o)
    grava('cartas', np.hstack(alt), np.hstack(tin), np.hstack(ao), f=7)
    json.dump([list(u) for u in usadas], open(T + f'mq_{op}_ordem.json', 'w'))

def risco(im, a, b, w, jit=2.2):
    n = max(2, int(np.hypot(b[0] - a[0], b[1] - a[1]) / 30)); p = [(a[0] + (b[0] - a[0]) * i / n + R.normal(0, jit) * .6, a[1] + (b[1] - a[1]) * i / n + R.normal(0, jit) * .6) for i in range(n + 1)]
    d = ImageDraw.Draw(im); d.line(p, 255, w, joint='curve')
    for q in (p[0], p[-1]): d.ellipse([q[0] - w / 2, q[1] - w / 2, q[0] + w / 2, q[1] + w / 2], 255)
def tracejado(im, x0, y0, x1, y1, passo, w):
    for (a, b) in [((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))]:
        L = np.hypot(b[0] - a[0], b[1] - a[1]); n = max(1, round(L / passo)); u = ((b[0] - a[0]) / L, (b[1] - a[1]) / L); s = L / n
        for i in range(n): risco(im, (a[0] + u[0] * (i + .16) * s, a[1] + u[1] * (i + .16) * s), (a[0] + u[0] * (i + .80) * s, a[1] + u[1] * (i + .80) * s), w, 1.)
def mesa():
    E = 300; hx, hz = plan['half']; W, H = int(hx * 2 * E), int(hz * 2 * E); im = Image.new('L', (W, H), 0)
    w = {'A': 13, 'B': 17, 'C': 11}[op]
    for z0, z1 in [(-hz, -.045), (.045, hz)]:
        for r in ([.05, .17] if op != 'B' else [.10]):
            a, b = (-hx + r), (hx - r); c, e = (z0 + r if z0 < -1 else z0), (z1 - r if z1 > 1 else z1)
            P = lambda x, z: ((x + hx) * E, (z + hz) * E)
            fora = -1 if z0 < -1 else 1
            risco(im, P(a, c), P(a, e), w); risco(im, P(b, c), P(b, e), w); risco(im, P(a, c if fora < 0 else e), P(b, c if fora < 0 else e), w)
            risco(im, P(a, e if fora < 0 else c), P(b, e if fora < 0 else c), w)
    for s in (-1, 1):
        for i in (-1, 0, 1):
            cx, cz = i * 1.42, s * .94; tracejado(im, *P(cx - .60, cz - .80), *P(cx + .60, cz + .80), .23 * E, w)
    if op == 'A':                                    # a hachura do tampo, em fios finos, fora dos lugares
        ha = Image.new('L', (W, H), 0)
        for k in np.arange(-H, W + H, 44): risco(ha, (k, 0), (k + H * .8, H), 7, 3)
        ha = np.array(ha); yy, xx = np.mgrid[0:H, 0:W]; X = xx / E - hx; Z = yy / E - hz
        dentro = (np.abs(X - np.clip(np.round(X / 1.42), -1, 1) * 1.42) < .66) & (np.abs(np.abs(Z) - .94) < .86)
        ha[dentro | (np.abs(X) > hx - .22) | (np.abs(Z) > hz - .22) | (np.abs(Z) < .08)] = 0
        pass
        m2 = torto(ha / 255., 40, 4) > .5
    m = torto(np.asarray(im) / 255., 22, 2.4) > .5
    h, t, o = relevo(m, w * .55)
    if op == 'A':
        h2, t2, o2 = relevo(m2 & ~m, 3); h = np.maximum(h, h2 * .42); t = np.maximum(t, t2 * .5); o = o * (.45 + .55 * o2)
    grava('mesa', h, t, o, f=7)
def lugares():
    S = 400; im = Image.new('L', (S, int(S * 1.34)), 0); tracejado(im, 20, 20, S - 20, S * 1.34 - 20, 62, 17)
    m = torto(np.asarray(im) / 255., 22, 2.4) > .5; r = rolo(m, 9)
    n = normal(blur(r, .9) * 8, 1)
    Image.fromarray((np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, np.ones(m.shape), blur(m * 1., .8)]) * 255).astype('uint8')).save(T + f'mq_{op}_lugar.png')
def baralho():
    f = ImageFont.truetype(RAIZ + '/assets/fonts/Giz.ttf', 285); im = Image.new('L', (336, 480), 0); d = ImageDraw.Draw(im)
    d.text((168, 225), '25', 255, f, anchor='mm', stroke_width=4); d.rounded_rectangle([9, 9, 327, 471], 14, outline=255, width=9)
    m = torto(np.asarray(im) / 255., 16, 1.6) > .5; h, t, o = relevo(m, 10); grava('monte', h, t, o, f=7)

CREME = np.array([.90, .83, .68]); CARVAO = np.array([.10, .09, .10])
AZ, VE = np.array([.36, .62, .93]), np.array([.93, .36, .33])
def interface():
    ui = np.asarray(Image.open(D + 'maq_ui.png').convert('RGB')) / 255.; tx = np.asarray(Image.open(D + 'maq_textos.png').convert('RGB')) / 255.
    im = np.maximum(ui, tx); H, W = im.shape[:2]
    im = im.copy(); im[925:1050, 115:280] = 0; im[1020:1120, 490:590] = 0                       # o baralho e feito em 3D
    tudo = np.asarray(Image.open(D + 'maq_tudo.png').convert('RGB')) / 255.       # o selo de carta revelada
    selo = (tudo[..., 1] > .35) & (tudo[..., 1] > tudo[..., 0] * 1.6) & (tudo[..., 1] > tudo[..., 2] * .92); selo[:900] = False; selo[1010:] = False; selo[:, :300] = False; selo[:, 400:] = False
    im[selo] = tudo[selo]; tx = np.where(selo[..., None], tudo, tx)
    forca = im.max(2); ink = forca > .40
    lab, n = label(ink); tam = np.bincount(lab.ravel()); ink &= tam[lab] > 10
    # a cor de cada traco vem do miolo dele
    nucleo = ink & (edt(ink) > 1.2); _, (iy, ix) = edt(~nucleo, return_indices=True); cor = im[iy, ix]
    placa = np.zeros((H, W), bool); dono = np.zeros((H, W, 3)); botao = np.zeros((H, W), bool)
    ps = [(p['r'], p['cor'], p['button']) for p in plan['plates'] if not p['cls'].endswith('eye.gd') and p['text'] not in ('Esperar', 'Pular', 'Escolher')]
    ps.append(([22, 114, 765, 180], '6bb6ff', False))
    for r, c, b in ps:
        im2 = Image.new('L', (W, H), 0); ImageDraw.Draw(im2).rounded_rectangle([r[0] - 5, r[1] - 5, r[0] + r[2] + 5, r[1] + r[3] + 5], 13, 255)
        m = np.asarray(im2) > 0; placa |= m; dono[m] = VE if c.startswith('ff') else AZ; botao |= m & b
    for p in plan['plates']:
        if p['cls'].endswith('eye.gd'):
            yy, xx = np.mgrid[0:H, 0:W]; r = p['r']; m = np.hypot(xx - r[0] - r[2] / 2, yy - r[1] - r[3] / 2) < r[2] / 2 + 3; placa |= m; dono[m] = AZ; botao |= m
    placa = torto(placa * 1., 26, 1.5) > .5
    pal = cor.min(2) > .55                                         # o que hoje e creme
    fraco = np.clip(cor.max(2) / .95, .35, 1)[..., None]
    if op == 'A': cp = np.where(botao[..., None], dono * .17 + .035, np.array([.075, .075, .088])); ct = cor
    if op == 'B':
        cp = dono * np.where(botao[..., None], .62, .44); ct = np.where((placa & ~pal)[..., None], CREME * np.where(fraco < .72, .62, 1), cor)
    if op == 'C':
        cp = CREME * np.where(botao[..., None], 1., .93); forte = np.where(cor[..., 2:] > cor[..., :1], AZ * .52, VE * .74)
        ct = np.where(placa[..., None], np.where(pal[..., None], CARVAO, forte * .0 + np.where(fraco < .72, forte * .55 + CREME * .35, forte)), cor)
    if op == 'C':                                                  # escrito na mesa clara: escurece
        naMesa = (tx.max(2) > .1) & ~placa
        ct = np.where(naMesa[..., None], np.where(pal[..., None], CARVAO, np.where((cor[..., 1:2] > cor[..., :1]) & (cor[..., 1:2] > cor[..., 2:]), np.array([.13, .42, .18]), cor * .9)), ct)
    if op != 'C': ink = ink | (binary_dilation(ink) & (forca > .22))
    tom = np.clip(edt(placa) / 13, 0, 1); base = np.sqrt(1 - (1 - tom) ** 2)
    r = blur(rolo(ink, 5), .8)
    sulco = (op == 'C') & placa
    alt = base * 1.3 + np.where(sulco, -r * .5 + np.exp(-((edt(~ink) - 2.5) / 2.) ** 2) * ~ink * .22, r * .8)
    n = normal(blur(alt, .6) * 5, 1)
    solto = ink | placa; a = blur(solto * 1., .7)
    sombra = np.clip(blur(np.roll(solto, (11, 9), (0, 1)) * 1., 8) * .85, 0, .7)
    t = blur(ink * 1., .6)[..., None]
    c = cp * (1 - t) + ct * t
    ao = np.where(sulco, 1 - .45 * blur(ink * 1., 1.3), np.where(ink, 1, 1 - .5 * np.clip(blur(ink * 1., 3) * 1.5, 0, 1)))
    al = np.maximum(a, sombra)
    Image.fromarray((np.dstack([c, al]).clip(0, 1) * 255).astype('uint8')).save(T + f'mq_{op}_ui_c.png')
    Image.fromarray((np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, ao, a]).clip(0, 1) * 255).astype('uint8')).save(T + f'mq_{op}_ui_n.png')
cartas(); mesa(); lugares(); baralho(); interface()
