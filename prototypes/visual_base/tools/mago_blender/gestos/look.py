"""Pensando, em laco de 4 s: debrucado, de boca torta, ele tamborila o tentaculo na aba enquanto a estrela anda de um lado para o outro
em cima dela; ela para, coca a cabeca, tem a ideia e salta; ele se ergue esperancoso, ela repensa, balanca que nao, e os dois murcham."""
G = Gesto(dur=4.0, laco=True, ondas=3)
PENSA = "corpo.x 0 corpo.z -.06 corpo.y .3 corpo.gira 4 corpo.vira -5 corpo.tomba 10 corpo.estica -.03 copa.inclina 6 boca.sorri -.4 boca.torta -8 boca.abre 0"
DIR, ESQ = .80, -.92
TOMBO = [(0, -4), (.46, -6), (.88, -10), (1.22, 4), (1.55, 7), (2.1, 7), (3.5, -1), (3.7, -1), (4, -4)]   # gira + torta: a aba leva o chao junto


def chao(x, t):
    """Altura da estrela em pe na aba, que sobe para as pontas e balanca com ele."""
    a, b = [p for p in zip(TOMBO, TOMBO[1:]) if p[0][0] <= t <= p[1][0]][0]
    g = a[1] + (b[1] - a[1]) * (t - a[0]) / (b[0] - a[0])
    return -.58 + .13 * (x / .9) ** 2 - .02 * x - x * (g + 4) * .0175 - .12 * max(0, -x)


def passos(a, b, x0, x1, n):
    """Passinhos: um pulinho por passo, trocando a perna, com o corpo tombado para onde vai."""
    dt, d = (b - a) / n, (x1 - x0) / n
    rumo = 8 if x1 > x0 else -8
    for i in range(n):
        t, s = a + i * dt, 1 if i % 2 else -1
        G.k(t + dt * .5, "estrela.x %.3f estrela.z %.3f estrela.gira %.1f estrela.perna %d estrela.sq .10" % (x0 + d * (i + .55) - 1, chao(x0 + d * (i + .55), t + dt * .5) + .15, rumo + 11 * s, 17 * s))
        G.k(t + dt, "estrela.x %.3f estrela.z %.3f estrela.gira %.1f estrela.perna 0 estrela.sq -.12" % (x0 + d * (i + 1) - 1, chao(x0 + d * (i + 1), t + dt), rumo * .6 - 3 * s))


def toque(t, alto):
    """Um toque: ergue a ponta, bate acelerando, e a aba cede dois quadros depois."""
    G.k(t - .085, "cauda.tz %.2f cauda.tx 1.24" % alto)
    G.k(t, "cauda.tz -.42 cauda.tx 1.12", "entra")
    G.k(t, "abaD.sobe 0")
    G.k(t + .035, "abaD.sobe -8", "sai")
    G.k(t + .12, "abaD.sobe 0")


G.k(0, PENSA + " cauda.toca 1 cauda.tx 1.22 cauda.tz -.08 cauda.raiz 0 cauda.meio 6 cauda.ponta 6 cauda.estira .05 cauda.onda .6 abaD.sobe 0")
G.k(0, "estrela.x %.3f estrela.z %.3f estrela.y .62 estrela.gira 0 estrela.sq -.08 estrela.bracos -8 estrela.cabeca 0 estrela.perna 0 estrela.pop .18" % (DIR - 1, chao(DIR, 0)))
# tamborila: tres seguidos, pausa, tres, e um mais forte
for t, a in ((.13, -.02), (.30, -.08), (.47, -.08), (.85, .02), (1.02, -.08), (1.19, -.08), (1.50, .20)):
    toque(t, a)
G.k(.64, "cauda.tz -.10 cauda.tx 1.22")
G.k(1.33, "cauda.tz .06 cauda.tx 1.22")
# ela vai ate a esquerda, para, da meia volta, e volta
passos(.04, .74, DIR, ESQ, 6)
G.k(.80, "estrela.gira -9 estrela.sq -.04")
G.k(.87, "estrela.gira 6 estrela.sq .04 estrela.x %.3f estrela.z %.3f" % (ESQ - 1, chao(ESQ, .87) + .02))
passos(.90, 1.60, ESQ, DIR, 6)
# ele a acompanha, trocando a boca de lado
G.k(.46, "corpo.gira 1 corpo.vira -9 copa.inclina 3 corpo.estica 0")
G.k(.88, "corpo.gira -4 corpo.vira -13 copa.inclina -3 boca.torta -6 boca.sorri -.35 corpo.estica -.02")
G.k(1.22, "boca.torta 4")
G.k(1.55, "corpo.gira 3 corpo.vira -4 copa.inclina 4 boca.sorri -.5 corpo.estica -.04", "vai")
# coca a cabeca: tomba para o lado e esfrega, com a ponta de cima indo e voltando
G.k(1.62, "estrela.bracos -8 estrela.cabeca 0")
for i, t in enumerate((1.70, 1.77, 1.84, 1.91, 1.97)):
    G.k(t, "estrela.gira %d estrela.cabeca %d estrela.bracos %d estrela.sq %.2f estrela.z %.3f" % ((-36, -12)[i % 2], (-26, 6)[i % 2], (22, -2)[i % 2], (.07, -.08)[i % 2], chao(DIR, 1.9) + (.05, .01)[i % 2]))
# o tentaculo espera no ar
G.k(1.70, "cauda.tz -.02 cauda.tx 1.26")
G.k(1.98, "cauda.tz .14 cauda.tx 1.30 cauda.toca 1")
G.k(2.09, "cauda.tz .20 cauda.tx 1.24")
G.k(2.19, "cauda.tz .52 cauda.tx .98", "vai")                  # recolhe a ponta e abre caminho para ela
# a ideia: agacha e salta em arco para o alto, pela frente dele
G.k(1.98, "estrela.x %.3f estrela.y .62 estrela.pop .18" % (DIR - 1))
G.k(2.09, "estrela.x %.3f estrela.z %.3f estrela.gira -8 estrela.sq -.30 estrela.bracos -18 estrela.cabeca 0 estrela.pop .04 estrela.y .8" % (DIR - 1.03, chao(DIR, 2) - .04), "vai")
G.k(2.20, "estrela.sq .28 estrela.bracos -10 estrela.y 1.0", "sai")
G.k(2.19, "estrela.x .32", "vai")
G.k(2.40, "estrela.z 1.20 estrela.gira 16", "sai")
G.k(2.42, "estrela.x .74 estrela.sq 0 estrela.pop .45 estrela.bracos 24 estrela.y .5", "sai")
G.k(2.53, "estrela.pop .32 estrela.gira 5 estrela.z 1.28")
G.k(2.70, "estrela.gira -4 estrela.z 1.22 estrela.bracos 21 estrela.pop .35 estrela.x .80")
# ele se ergue esperancoso, dois quadros atras dela
G.k(1.98, "corpo.z -.06 corpo.estica -.03 corpo.y .3 corpo.tomba 10 boca.torta 4")
G.k(2.17, "corpo.z -.14 corpo.estica -.13 corpo.gira 2 corpo.tomba 11 boca.torta 3 boca.sorri -.3 boca.abre -.05", "vai")
G.k(2.37, "corpo.z .13 corpo.estica .15 corpo.y .1 corpo.tomba -4 corpo.gira 8 corpo.vira 6 boca.torta 0", "sai")
G.k(2.42, "boca.abre .52 boca.sorri .85 copa.inclina 6", "sai")
G.k(2.21, "cauda.toca 1 cauda.raiz 0 cauda.meio 6 cauda.ponta 6 cauda.estira .05")
G.k(2.38, "cauda.toca 0", "vai")
G.k(2.46, "cauda.raiz -6 cauda.meio -40 cauda.ponta 52 cauda.estira .08", "vai")
G.k(2.56, "corpo.z .08 corpo.estica .07 boca.abre .42")
G.k(2.78, "corpo.z .11 corpo.estica .10 boca.abre .47 boca.sorri .85 corpo.gira 9 cauda.meio -34 cauda.ponta 58")
# ela repensa: nao, nao, nao
G.k(2.78, "estrela.gira 0 estrela.bracos 16 estrela.z 1.23 estrela.x .80")
G.k(2.87, "estrela.gira -28 estrela.bracos 2 estrela.pop .22", "vai")
G.k(2.98, "estrela.gira 26 estrela.x .76", "vai")
G.k(3.09, "estrela.gira -20 estrela.pop .12", "vai")
G.k(3.19, "estrela.gira 8 estrela.bracos -16 estrela.sq -.04 estrela.cabeca 10 estrela.z 1.14 estrela.y .8", "vai")
# o sorriso dele fica esperando, e despenca
G.k(3.02, "boca.sorri .70 boca.abre .34 corpo.z .10 corpo.estica .08")
G.k(3.16, "boca.sorri .1 boca.abre .12 corpo.gira 7", "vai")
G.k(3.40, "corpo.z -.16 corpo.estica -.14 corpo.tomba 13 corpo.y .3 corpo.gira 2 corpo.vira -4 boca.sorri -.80 boca.abre -.05 boca.torta -3 copa.inclina 8", "vai")
G.k(3.26, "cauda.raiz 0 cauda.meio -30 cauda.ponta 44 cauda.estira .06 cauda.toca 0")
G.k(3.56, "cauda.raiz 2 cauda.meio -8 cauda.ponta 34 cauda.estira .04", "vai")
G.k(3.70, "cauda.meio -10 cauda.ponta 30")
G.k(3.66, "cauda.toca 0 cauda.tz .10 cauda.tx 1.28")
G.k(3.88, "cauda.toca 1", "vai")
G.k(3.68, "corpo.z -.10 corpo.estica -.07 boca.sorri -.55")
# murcha e desce como folha, pela frente, ate a aba
G.k(3.38, "estrela.x .78 estrela.z .66 estrela.gira 24 estrela.sq .05 estrela.pop .04 estrela.y 1.05")
G.k(3.58, "estrela.x .44 estrela.z -.02 estrela.gira -18 estrela.cabeca -6 estrela.y .9")
G.k(3.73, "estrela.x %.3f estrela.z %.3f estrela.gira 3 estrela.sq -.24 estrela.bracos -18 estrela.y .75" % (DIR - 1, chao(DIR, 3.73) - .03), "entra")
G.k(3.85, "estrela.sq -.02 estrela.cabeca 0 estrela.z %.3f estrela.perna 0" % (chao(DIR, 3.85) + .01))
# para o Motion Lens: cada passo e cada toque e um contato de verdade
G.declara = {"contatos": [round(a + i * .7 / 6, 3) for a in (.04, .90) for i in range(7)] + [.13, .30, .47, .85, 1.02, 1.19, 1.50, 3.73]}
