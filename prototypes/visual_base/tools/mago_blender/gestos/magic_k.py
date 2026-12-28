"""Destruicao de Reforco: a estrela incha e estoura numa rodinha de sete, que se abre em coroa em volta da copa enquanto ele rege; ele aponta, as copias
passam zunindo por quem ve, e a ultima, a propria estrela, se esborracha na tela e o joga para tras. Ele sopra a ponta, como pistola, e o sopro a empurra."""
import math

G = Gesto(dur=2.8, batida=1.46)
VOLTA = math.tau
liso = lambda u: (lambda v: v * v * (3 - 2 * v))(min(1.0, max(0.0, u)))
NASCE, PARA, TIRO, PASSO, VOO = .32, .89, 1.085, .042, .155      # divide, a roda para, primeiro disparo, entre um e outro, tempo de voo


def roda(t, i):
    """Lugar da estrela i (0 = a de verdade): rodinha que estoura da estrela inchada, coroa deitada em volta da copa, tambor de frente."""
    u = min(1.0, max(0.0, (t - NASCE) / (PARA - NASCE)))
    ang = VOLTA * 1.245 * (u * u * (3 - 2 * u) * .55 + (1 - (1 - u) ** 2) * .45) + .55 * max(0.0, t - PARA) - i * VOLTA / 7
    abre, sai, larga = liso((t - .70) / .19), liso((t - NASCE) / .07), liso((t - NASCE - .06) / .27)
    s, r = math.sin(ang), .47 * sai * (1 - larga)
    x = 1.30 + (.04 - 1.30) * larga + (r + (1.36 - .04 * abre) * larga) * math.cos(ang)
    z = .50 + .16 * abre - (r + (.24 + .90 * abre) * larga) * s
    return x, z, (.80 - .45 * abre) * s * larga, ang


# ---------- a estrela e as copias ----------
G.k(.12, "estrela.x .10 estrela.z -.08 estrela.sq -.20 estrela.pop -.10 estrela.gira -14", "vai")
G.k(.25, "estrela.x .27 estrela.z .22 estrela.sq .08 estrela.pop .75 estrela.gira 10", "vai")
G.k(NASCE, "estrela.sq -.12 estrela.pop .85")
x0, z0, y0, _ = roda(NASCE, 0)
G.k(NASCE, "estrela.x %.3f estrela.z %.3f estrela.y %.3f" % (x0 - 1, z0 - .24, y0))
G.k(.40, "estrela.sq .06 estrela.pop 0", "sai")
G.k(.54, "estrela.sq 0")
f0 = round(NASCE * 60)
for i in range(7):
    sai = TIRO + PASSO * (i - 1)                               # a verdadeira (0) nao sai aqui: e a ultima, a mao
    fim = sai + VOO if i else 1.335
    p = "copia%d" % i if i else "estrela"
    cx, cz = (0, 0) if i else (1.0, .24)
    f1 = math.ceil(fim * 60) + 1 if i else round(fim * 60)              # uma a mais: some ja fora do quadro
    for f in range(f0, f1 + 1):
        t = f / 60
        v = max(0.0, (t - sai) / VOO) if i else 0.0
        x, z, y, ang = roda(min(t, sai) if i else t, i)
        recuo = .10 * math.sin(math.pi * min(1.0, max(0.0, (t - sai + .07) / .07))) if i else 0.0
        fecha = 1 - .22 * liso(v * 1.6) + 1.2 * v ** 3                  # fecha e depois abre: todas saem da tela do celular antes de sumir
        x, z = x * fecha, .69 + (z - .69) * fecha
        y += min(8.0, 7.0 * v ** 2.1) - recuo * 2 + (0 if i else 1.15 * liso((t - .95) / .12))       # a ultima espera na frente da boca
        G.k(t, "%s.x %.4f %s.z %.4f %s.y %.4f" % (p, x - cx, p, z - cz, p, y), "lin")
        if i:
            s = .86 * (.35 + .65 * liso((t - NASCE) / .08)) * (t > NASCE)
            G.k(t, "copia%d.s %.3f copia%d.gira %.1f" % (i, 0 if f == f1 else s * (1 - .25 * recuo * 10 * .5), i, 22 * math.sin(ang * 2) + 190 * v ** 1.5), "salto" if f == f1 else "lin")
# a ultima: sobra sozinha, encolhe-se para tomar impulso e se esborracha na tela
G.k(.60, "estrela.gira 24")
G.k(.80, "estrela.gira -16")
G.k(1.04, "estrela.gira 10")
G.k(1.24, "estrela.gira -6 estrela.sq 0 estrela.pop 0")
G.k(1.35, "estrela.sq -.20 estrela.pop -.08 estrela.gira -40", "vai")
xs, zs, ys, _ = roda(1.335, 0)
G.k(1.375, "estrela.x %.3f estrela.z %.3f estrela.y %.3f" % (xs - 1 - .02, zs - .24 + .02, ys + .95), "sai")
G.k(1.42, "estrela.sq .24 estrela.pop .1")
G.k(1.46, "estrela.x -.67 estrela.z .76 estrela.y 5.5 estrela.sq -.28 estrela.pop .62 estrela.gira 28 estrela.bracos 0", "entra")
G.k(1.52, "estrela.sq .10 estrela.pop .46 estrela.y 5.3", "sai")
G.k(1.60, "estrela.sq -.05 estrela.pop .52 estrela.x -.67 estrela.z .73 estrela.gira 24 estrela.bracos -5")
# escorrega um tantinho, descola e volta por cima, tonta
G.k(1.74, "estrela.z .74 estrela.x -.55 estrela.y 5.0 estrela.gira 40 estrela.sq .10 estrela.bracos -14 estrela.pop .42")
G.k(1.94, "estrela.x .10 estrela.z 1.40 estrela.y 1.3 estrela.gira 200 estrela.bracos 6 estrela.pop .05 estrela.sq 0", "vai")
G.k(2.10, "estrela.x .42 estrela.z 1.22 estrela.y .2 estrela.gira 335")
G.k(2.22, "estrela.x .20 estrela.z 1.04 estrela.y .1 estrela.gira 392 estrela.pop 0")
G.k(2.26, "estrela.x .30 estrela.z 1.12 estrela.gira 380")
G.k(2.38, "estrela.x .60 estrela.z 1.26 estrela.gira 432 estrela.bracos -8 estrela.sq .08", "sai")
# o sopro a empurra; ela desce em folha seca ate o lugar
G.k(2.51, "estrela.x .36 estrela.z .62 estrela.gira 384 estrela.bracos 4 estrela.y .2 estrela.sq 0")
G.k(2.64, "estrela.x -.03 estrela.z -.05 estrela.gira 350 estrela.sq -.08 estrela.y 0", "vai")
G.k(2.71, "estrela.x .02 estrela.z .03 estrela.gira 364 estrela.sq .04")
G.k(2.8, "estrela.x 0 estrela.z 0 estrela.gira 360 estrela.sq 0 estrela.bracos 0")

# ---------- o maestro ----------
G.k(.14, "corpo.z -.07 corpo.estica -.10 corpo.gira 4 boca.sorri .3 boca.abre 0", "vai")
G.k(.10, "cauda.raiz 0 cauda.meio 0 cauda.ponta 0 cauda.alvo 0 cauda.ax .55 cauda.az 1.6")
G.k(.30, "corpo.z .10 corpo.estica .12 corpo.gira -2 boca.abre .22", "vai")
G.k(.34, "cauda.raiz -14 cauda.meio -56 cauda.ponta -14 cauda.alvo 1 cauda.ax .35 cauda.az 1.98", "vai")
# compasso: baixo-esquerda, direita, esquerda, e ergue a batuta
G.k(.46, "corpo.gira -6 corpo.x -.07 corpo.z -.02 corpo.estica -.05 boca.abre .08", "vai")
G.k(.49, "cauda.ax -.62 cauda.az 1.50", "vai")
G.k(.62, "corpo.gira 6 corpo.x .07 corpo.z .03 corpo.estica .03 boca.sorri .55", "vai")
G.k(.66, "cauda.ax .82 cauda.az 1.58", "vai")
G.k(.77, "corpo.gira -4 corpo.x -.04 corpo.z -.03 corpo.estica -.05", "vai")
G.k(.79, "cauda.ax -.40 cauda.az 1.56", "vai")
G.k(.89, "corpo.gira 1 corpo.x 0 corpo.z .13 corpo.estica .13 corpo.y 0 boca.abre .30 boca.sorri .35", "vai")
G.k(.92, "cauda.ax .12 cauda.az 2.16", "vai")
# pausa: a roda pronta, a batuta no alto
G.k(1.03, "corpo.z .16 corpo.estica .15 corpo.gira -2 corpo.y -.20 copa.tomba 0")
G.k(1.03, "cauda.ax .0 cauda.az 2.21 cauda.alvo 1 cauda.dura .2")
# aponta: debruca-se para quem ve, com a ponta de cano
G.k(1.10, "corpo.z .06 corpo.x -.12 corpo.estica -.08 corpo.gira 8 corpo.y 1.1 copa.tomba 24 boca.abre .02 boca.sorri .6", "vai")
G.k(1.12, "cauda.raiz 4 cauda.meio -44 cauda.ponta -52 cauda.ax 1.26 cauda.az 1.55 cauda.dura .9", "vai")
# cada disparo da um coice
for n in range(1, 6):
    t = TIRO + PASSO * n
    G.k(t, "corpo.y %.2f corpo.gira %.1f cauda.az %.2f" % ((.86, 4, 1.64) if n % 2 else (1.12, 8, 1.50)))
G.k(1.36, "corpo.y .70 corpo.gira 4 corpo.z .08 corpo.estica .07 cauda.ax 1.02 cauda.az 1.78 boca.abre -.04 corpo.treme 0", "vai")
G.k(1.42, "corpo.y 1.25 corpo.gira 9 corpo.z .04 corpo.x -.12 corpo.estica -.08 copa.tomba 24 cauda.ax 1.24 cauda.az 1.46", "vai")
# o tranco da ultima: ele e jogado para tras e para o lado, e deixa a tela para ela
G.k(1.43, "cauda.alvo 1")
G.k(1.52, "corpo.y -.9 corpo.gira -15 corpo.x -.66 corpo.z .06 corpo.estica .12 boca.abre .46 boca.sorri .1 copa.tomba 0 corpo.treme 1", "sai")
G.k(1.53, "cauda.alvo 0 cauda.raiz -8 cauda.meio -66 cauda.ponta -30 cauda.dura .3", "sai")
G.k(1.68, "corpo.y -.60 corpo.gira -9 corpo.x -.56 corpo.z -.02 corpo.estica -.04 boca.abre .20 corpo.treme 0")
G.k(1.78, "corpo.x -.60 corpo.gira -8 corpo.y -.50 corpo.z .01 corpo.estica .02 boca.abre .14")
G.k(1.72, "cauda.raiz -6 cauda.meio -40 cauda.ponta 14 boca.sorri .45")
# traz a ponta ate a boca, enche a bochecha e sopra
G.k(1.80, "cauda.toca 0 cauda.tx 1.10 cauda.tz .42 copa.bojo 0")
G.k(1.96, "cauda.raiz 12 cauda.meio 34 cauda.ponta 10", "vai")
G.k(1.98, "corpo.y 0 corpo.gira 6 corpo.x -.05 corpo.z .03 corpo.estica .06 boca.abre .02 boca.sorri .1")
G.k(2.02, "cauda.toca 1 cauda.tx 1.12 cauda.tz -.12", "vai")
G.k(2.12, "copa.bojo .40 copa.inclina 3 corpo.gira 3 corpo.estica .09 boca.abre -.10 boca.torta 0", "vai")
G.k(2.17, "cauda.tx 1.10 cauda.tz -.08")
G.k(2.24, "copa.bojo -.14 copa.inclina 8 corpo.gira 9 corpo.x .03 corpo.estica -.07 boca.abre .24 boca.torta -7", "vai")
G.k(2.25, "cauda.toca 1")
G.k(2.31, "cauda.tx 1.62 cauda.tz .66", "vai")
G.k(2.40, "copa.bojo 0 copa.inclina 5 corpo.gira 6 corpo.estica -.02 boca.abre .10 boca.torta -3 boca.sorri .6 ", "vai")
G.k(2.31, "cauda.raiz 6 cauda.meio -10 cauda.ponta -10")
G.k(2.43, "cauda.toca 0 cauda.raiz 0 cauda.meio -46 cauda.ponta -18", "vai")
G.k(2.56, "corpo.gira -2 corpo.x 0 corpo.z .03 corpo.estica .03 copa.inclina 0 boca.abre 0 boca.torta 0 boca.sorri .75 cauda.meio 8 cauda.ponta 12")
G.k(2.8, "corpo.gira 0 corpo.z 0 corpo.estica 0 boca.sorri 0 cauda.raiz 0 cauda.meio 0 cauda.ponta 0 cauda.dura 0")
