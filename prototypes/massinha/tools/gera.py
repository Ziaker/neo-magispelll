"""Massinha: gera o relevo, a cor e a sombra de contato das pecas. Uso: python3 tools/gera.py (dentro de prototypes/massinha)
Cada peca sai em dois arquivos: NOME_c.png = cor + altura no alfa; NOME_n.png = normal (rg) + sombra de contato (b)."""
import numpy as np, os
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter as blur, distance_transform_edt as edt, map_coordinates
T = os.path.join(os.path.dirname(__file__), '..', 'tex') + '/'
FONTE = os.path.join(os.path.dirname(__file__), '..', 'fredoka.ttf')
R = np.random.default_rng(5)
CREME, PRETO, VERM, AZUL = (236, 219, 184), (44, 38, 44), (196, 46, 36), (44, 98, 176)
MOSTARDA = (222, 164, 52)

def ruido(h, w, s, wrap=False):
    n = blur(R.standard_normal((h, w)), s, mode='wrap' if wrap else 'reflect')
    return n / n.std()

def normal(h, forca, wrap=False):
    if wrap:
        gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    else:
        gy, gx = np.gradient(h)
    n = np.dstack([-gx * forca, gy * forca, np.ones_like(h)])
    return n / np.linalg.norm(n, axis=2, keepdims=True)

def salva_n(nome, n, ao):
    Image.fromarray((np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, ao]).clip(0, 1) * 255).astype('uint8')).save(T + nome + '_n.png')

# --- a superficie: caroços, arrastos de polegar, digitais e furinhos, sem emenda nas bordas
def massa(S=1024):
    h = ruido(S, S, 46, True) * 3.0 + ruido(S, S, 15, True) * .9 + ruido(S, S, 1.1, True) * .05
    brilho = np.zeros((S, S))
    yy, xx = np.mgrid[0:S, 0:S].astype(float)
    def perto(cx, cy):
        return (xx - cx + S / 2) % S - S / 2, (yy - cy + S / 2) % S - S / 2
    for i in range(30):                      # arrastos: sulcos rasos e compridos
        cx, cy, a = R.uniform(0, S), R.uniform(0, S), R.uniform(0, np.pi)
        dx, dy = perto(cx, cy); u = dx * np.cos(a) + dy * np.sin(a); v = -dx * np.sin(a) + dy * np.cos(a)
        L, W = R.uniform(50, 130), R.uniform(12, 30)
        m = np.exp(-(u / L) ** 4 - (v / W) ** 4)
        h += m * (-1.7 + .22 * np.sin(v * .9 + R.uniform(0, 6))) 
    for i in range(17):                      # digitais: cristas em laço dentro de um oval afundado
        cx, cy, a = R.uniform(0, S), R.uniform(0, S), R.uniform(0, 2 * np.pi)
        dx, dy = perto(cx, cy); u = dx * np.cos(a) + dy * np.sin(a); v = -dx * np.sin(a) + dy * np.cos(a)
        A, B = R.uniform(52, 74), R.uniform(38, 52)
        r = np.sqrt((u / A) ** 2 + (v / B) ** 2)
        m = 1 / (1 + np.exp((r - 1) * 11))
        uu = u + 14
        anel = np.sqrt(uu ** 2 * np.where(uu > 0, .30, 1.0) + v ** 2 * 1.25) + np.sin(u * .05 + v * .04 + i) * 3.5
        falha = blur(R.random((S, S)), 5, mode='wrap'); falha = (falha - falha.mean()) / falha.std()
        crista = np.sin(anel * 2 * np.pi / 8.2) * np.clip(1.1 + falha * .5, 0, 1.3)
        h += m * (crista * .50 - 2.0)
        brilho = np.maximum(brilho, m * .8)
    for i in range(70):                      # furinhos e migalhas
        cx, cy = R.uniform(0, S), R.uniform(0, S); dx, dy = perto(cx, cy); r = R.uniform(1.6, 4)
        h += np.exp(-(dx ** 2 + dy ** 2) / r ** 2) * R.choice([-2.2, -1.6, 1.3])
    n = normal(h, .42, True)
    oco = np.clip(.5 + (h - blur(h, 9, mode='wrap')) * .22, 0, 1)
    salva_n('massa', n, oco)
    # r = mistura mal feita de pigmento, g = digital (mais lisa), b = cisco de outra cor, a = relevo grande
    xw = ruido(S, S, 60, True) * 42; yw = ruido(S, S, 60, True) * 42
    veio = map_coordinates(blur(R.standard_normal((S, S)), (3, 34), mode='wrap'), [(yy + yw) % S, (xx + xw) % S], order=1, mode='wrap')
    veio = np.clip(.5 + veio / veio.std() * .2, 0, 1)
    cisco = np.zeros((S, S))
    for i in range(26):
        dx, dy = perto(R.uniform(0, S), R.uniform(0, S)); a = R.uniform(0, 3.1)
        u = dx * np.cos(a) + dy * np.sin(a); v = -dx * np.sin(a) + dy * np.cos(a)
        cisco = np.maximum(cisco, np.exp(-(u / R.uniform(3, 11)) ** 4 - (v / R.uniform(1.5, 3)) ** 4))
    g = ruido(S, S, 46, True)
    Image.fromarray((np.dstack([veio, brilho, cisco, np.clip(.5 + g * .17, 0, 1)]) * 255).astype('uint8')).save(T + 'massa_x.png')

# --- pecas em relevo
def torto(m, s=16, q=2.2):
    h, w = m.shape; yy, xx = np.mgrid[0:h, 0:w].astype(float)
    return map_coordinates(m, [yy + ruido(h, w, s) * q, xx + ruido(h, w, s) * q], order=1)

def rolo(m, raio):
    """Mascara -> cordao de massa: redondo na borda e achatado no meio."""
    d = edt(m > .5); t = np.clip(d / raio, 0, 1)
    return np.sqrt(1 - (1 - t) ** 2) * (m > .5)

class Peca:
    def __init__(s, w, h, base):
        s.w, s.h = w, h; s.cor = np.ones((h, w, 3)) * np.array(base) / 255.; s.alt = np.zeros((h, w)); s.ao = np.ones((h, w))
    def poe(s, desenho, cor, raio=9, alto=1., q=2.2, borra=True):
        im = Image.new('L', (s.w, s.h), 0); desenho(ImageDraw.Draw(im), im)
        m = torto(np.asarray(im) / 255., 15, q); r = rolo(m, raio); dentro = m > .5
        s.ao = np.where(dentro, 1 - .35 * np.clip(1 - edt(dentro) / 4, 0, 1), s.ao * (1 - .62 * np.clip(blur(dentro * 1., 4.5) * 1.7, 0, 1)))
        a = blur(dentro * 1., .8)[..., None]
        s.cor = s.cor * (1 - a) + np.array(cor) / 255. * a
        s.alt = np.maximum(s.alt, blur(r, 1.0) * alto)
        if borra:    # um tico da cor escorre para a massa de baixo
            f = np.clip(blur(dentro * 1., 3) * (ruido(s.h, s.w, 7) > 1.1), 0, .3)[..., None] * (1 - a)
            s.cor = s.cor * (1 - f) + np.array(cor) / 255. * f
    def sai(s):
        n = normal(s.alt * 10, .85)
        return np.dstack([s.cor, s.alt]).clip(0, 1), np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, s.ao]).clip(0, 1)

def fonte(t):
    return ImageFont.truetype(FONTE, t)

def texto(t, x, y, tam, anchor='mm'):
    return lambda d, im: d.text((x, y), t, 255, fonte(tam), anchor=anchor, stroke_width=max(2, tam // 30), stroke_fill=255)

def naipe(qual, cx, cy, r):
    def f(d, im):
        if qual == 'ouros': d.polygon([(cx, cy - r * 1.15), (cx + r * .85, cy), (cx, cy + r * 1.15), (cx - r * .85, cy)], 255); return
        if qual == 'paus':
            for a, b in [(0, -.5), (-.52, .2), (.52, .2)]: d.ellipse([cx + (a - .47) * r, cy + (b - .47) * r, cx + (a + .47) * r, cy + (b + .47) * r], 255)
            d.polygon([(cx - r * .12, cy - r * .1), (cx + r * .12, cy - r * .1), (cx + r * .36, cy + r), (cx - r * .36, cy + r)], 255); return
        s = 1 if qual == 'copas' else -1
        oy = cy if s > 0 else cy - r * .12
        pts = []
        for t in np.linspace(0, 2 * np.pi, 80):
            pts.append((cx + r * .062 * 16 * np.sin(t) ** 3, oy - s * r * .062 * (13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) ))
        d.polygon(pts, 255)
        if s < 0: d.polygon([(cx - r * .1, cy), (cx + r * .1, cy), (cx + r * .34, cy + r), (cx - r * .34, cy + r)], 255)
    return f

def folha(nome, pecas, col):
    w, h = pecas[0].w, pecas[0].h; lin = -(-len(pecas) // col)
    C = np.zeros((h * lin, w * col, 4)); N = np.ones((h * lin, w * col, 3)) * [.5, .5, 1]
    for i, p in enumerate(pecas):
        c, n = p.sai(); y, x = i // col * h, i % col * w
        C[y:y + h, x:x + w] = c; N[y:y + h, x:x + w] = n
    Image.fromarray((C * 255).astype('uint8')).save(T + nome + '_c.png'); Image.fromarray((N * 255).astype('uint8')).save(T + nome + '_n.png')

W, H = 320, 458
def moldura(d, im):
    d.rounded_rectangle([13, 13, W - 14, H - 14], 34, outline=255, width=19)

def cartas():
    fs = []
    for nai in ['copas', 'ouros', 'paus', 'espadas']:
        for v in range(1, 11):
            p = Peca(W, H, CREME); cor = VERM if nai in ('copas', 'ouros') else PRETO
            t = 'A' if v == 1 else str(v)
            p.poe(moldura, (255, 255, 255), 9, .8)            # branco puro = a tela pinta com a cor do dono
            p.poe(texto(t, 102 if v < 10 else 112, 108, 148 if v < 10 else 124), cor, 12, 1.)
            p.poe(naipe(nai, 92, 222, 34), cor, 10, .85)
            p.poe(naipe(nai, 202, 328, 74), cor, 20, 1.)
            fs.append(p)
    for lado in range(2):                                     # versos: voce = espiral; oponente = pelotas
        p = Peca(W, H, (255, 255, 255)); p.poe(moldura, CREME, 9, .8)
        if lado == 0:
            def esp(d, im):
                pts = [(W / 2 + (8 + t * 6.9) * np.cos(t), H / 2 + (8 + t * 6.9) * np.sin(t) * 1.25) for t in np.linspace(0, 15.2, 260)]
                for a in pts: d.ellipse([a[0] - 9, a[1] - 9, a[0] + 9, a[1] + 9], 255)
            p.poe(esp, CREME, 10, .9)
        else:
            def bol(d, im):
                for j in range(5):
                    for i in range(3 if j % 2 == 0 else 2):
                        x = W / 2 + (i - (1 if j % 2 == 0 else .5)) * 78; y = H / 2 + (j - 2) * 74
                        d.ellipse([x - 24, y - 24, x + 24, y + 24], 255)
            p.poe(bol, CREME, 22, 1.)
        fs.append(p)
    folha('cartas', fs, 7)

def numeros():
    fs = []
    for v in range(0, 41):
        p = Peca(192, 192, (255, 255, 255)); p.poe(texto(str(v), 96, 98, 132 if v < 10 else 112), PRETO, 11, 1.); fs.append(p)
    folha('numeros', fs, 7)

def placas():
    fs = []
    for t, c in [('Compra', CREME), ('Estratégia', CREME), ('Combate', CREME), ('Pronto', CREME), ('VOCÊ', CREME), ('OPONENTE', CREME), ('Turno 1', CREME), ('', CREME)]:
        p = Peca(640, 192, (255, 255, 255))
        if t: p.poe(texto(t, 320, 92 if t != 'VOCÊ' else 104, 128 if len(t) < 8 else 104), c, 12, 1.)
        fs.append(p)
    folha('placas', fs, 2)

def coracao():
    p = Peca(256, 256, (255, 255, 255)); p.poe(naipe('copas', 128, 124, 108), VERM, 60, 1.); folha('coracao', [p], 1)

massa(); cartas(); numeros(); placas(); coracao()
