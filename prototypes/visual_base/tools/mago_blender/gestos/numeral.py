"""Visao Arcana, tres 9: a boca vira um olho vazio, a estrela mergulha nele e e a pupila; abre um pouco, abre mais, abre inteiro e enorme;
le a mao do oponente da esquerda para a direita, estranha uma carta, volta e arregala; pisca com tanta forca que cospe a estrela, tonta."""
import math

G = Gesto(dur=3.6, batida=1.98)
CASA = 1.0, .24, .06                                          # de onde contam os canais da estrela


def olho(t, chega="", x=0.0, z=0.0, y=0.0, gira=0.0, estica=0.0, abre=0.0, olho=1.0, px=0.0, pz=0.0, pop=0.0, alt=1.0, pupila=True, frente=-.08, rola=0.0, largo=1.0):
    """O chapeu e a pupila na mesma chave: ela fica por tras das palpebras, no meio da abertura, onde quer que ele va."""
    G.k(t, "corpo.x %.3f corpo.z %.3f corpo.y %.3f corpo.gira %.2f corpo.estica %.3f boca.abre %.3f boca.olho %.3f aba.sx %.3f" % (x, z, y, gira, estica, abre, olho, largo), chega)
    if not pupila:
        return
    cima, baixo, g = -.42 + .31 * olho + .32 * abre, -.65 - .61 * abre, math.radians(gira)
    d = (cima + baixo) / 2 + .66 + pz
    G.k(t, "estrela.x %.3f estrela.z %.3f estrela.y %.3f estrela.pop %.2f estrela.sz %.3f estrela.gira %.1f" % (
        x + px * math.cos(g) + d * math.sin(g) - CASA[0], z - .66 + d * math.cos(g) - px * math.sin(g) - CASA[1], y + frente - CASA[2], pop, alt, gira + rola), chega)


# ---------- a boca vira olho, vazio, e procura a pupila ----------
G.k(.08, "corpo.z -.05 corpo.estica -.07 boca.abre -.06 boca.olho 0", "vai")
olho(.24, "sai", z=.07, estica=.08, abre=.52, gira=3, x=.03, pupila=False)
olho(.36, "", z=.03, estica=.02, abre=.42, gira=5, x=.05, pupila=False)
G.k(.12, "cauda.raiz 2 cauda.meio 6 cauda.ponta 8")
G.k(.28, "cauda.raiz -8 cauda.meio -46 cauda.ponta 4", "vai")
G.k(.44, "cauda.raiz -8 cauda.meio -44 cauda.ponta 6")
# ela entende, toma impulso e mergulha
G.k(.07, "estrela.x .11 estrela.z 0")
G.k(.12, "estrela.z .02 estrela.gira 6 estrela.sq 0")
G.k(.25, "estrela.x .12 estrela.z -.10 estrela.gira 22 estrela.sq -.24 estrela.y .1", "vai")
G.k(.35, "estrela.x .48 estrela.z .44 estrela.gira -36 estrela.sq .22 estrela.y .4", "sai")
G.k(.44, "estrela.x .20 estrela.z .10 estrela.gira -120 estrela.sq .10 estrela.y .5", "entra")
G.k(.50, "estrela.x -.58 estrela.z -.62 estrela.gira -300 estrela.y .34", "lin")
olho(.55, "", z=-.04, estica=-.06, abre=.50, rola=-360)
G.k(.55, "estrela.sq -.10")
olho(.62, "vai", z=-.10, estica=-.16, abre=-.06, olho=0, alt=.06, rola=-360)
G.k(.60, "cauda.raiz 6 cauda.meio 14 cauda.ponta 24", "vai")
# ---------- primeiro 9: uma fresta ----------
olho(.68, "", z=-.11, estica=-.17, abre=-.06, olho=0, alt=.06, rola=-360)
G.k(.68, "estrela.sq 0")
olho(.78, "sai", z=.05, estica=.08, abre=.36, alt=1, pop=-.05, rola=-360)
G.k(.82, "cauda.raiz -4 cauda.meio -26 cauda.ponta 4", "vai")
olho(.92, "", z=.02, estica=.02, abre=.30, alt=.95, pop=-.08, px=.05, rola=-360)
olho(1.00, "", z=.03, estica=.03, abre=.31, alt=.95, pop=-.08, px=.05, rola=-360)
olho(1.06, "entra", z=-.10, estica=-.14, abre=-.08, olho=0, alt=.06, rola=-360)
G.k(1.00, "cauda.raiz -4 cauda.meio -20 cauda.ponta 8")
G.k(1.12, "cauda.raiz 4 cauda.meio 0 cauda.ponta 22", "vai")
# ---------- segundo 9: maior ----------
olho(1.18, "", z=-.16, estica=-.20, abre=-.08, olho=0, alt=.06, rola=-360)
olho(1.34, "sai", z=.17, y=.5, estica=.16, abre=.70, olho=1.06, largo=1.05, alt=1, pop=.24, rola=-360)
G.k(1.38, "cauda.raiz -10 cauda.meio -50 cauda.ponta -8", "vai")
olho(1.48, "", z=.12, y=.45, estica=.09, abre=.62, olho=1.05, largo=1.04, alt=1, pop=.18, px=-.05, rola=-360)
olho(1.58, "", z=.14, y=.45, estica=.10, abre=.64, olho=1.05, largo=1.04, alt=1, pop=.18, px=-.05, rola=-360)
olho(1.65, "entra", z=-.12, y=.2, estica=-.17, abre=-.10, olho=0, alt=.06, rola=-360)
G.k(1.57, "cauda.raiz -9 cauda.meio -44 cauda.ponta 0")
G.k(1.70, "cauda.raiz 6 cauda.meio 6 cauda.ponta 26", "vai")
# ---------- terceiro 9: inteiro, enorme ----------
olho(1.80, "", z=-.24, y=0, estica=-.29, abre=-.14, olho=0, alt=.05, rola=-360)
G.k(1.66, "corpo.treme 0")
G.k(1.78, "corpo.treme .6")
G.k(1.84, "corpo.treme 0")
G.k(1.82, "cauda.alvo 0 cauda.ax .15 cauda.az 1.9")
olho(1.98, "sai", z=.52, y=1.5, estica=.24, abre=1.06, olho=1.2, largo=1.2, alt=1, pop=.72, rola=-360)
G.k(2.01, "cauda.raiz -16 cauda.meio -56 cauda.ponta -34 cauda.alvo 1 cauda.ax .05 cauda.az 2.52", "sai")
olho(2.10, "", z=.42, y=1.4, estica=.13, abre=.92, olho=1.16, largo=1.15, alt=1, pop=.56, rola=-360)
# ---------- le a mao do oponente: carta por carta, da esquerda para a direita ----------
olho(2.19, "vai", x=-.14, z=.42, y=1.45, gira=-4, estica=.12, abre=.88, olho=1.15, largo=1.15, pop=.38, px=-.30, pz=.02, rola=-360)
olho(2.36, "", x=-.07, z=.43, y=1.5, gira=-2, estica=.13, abre=.90, olho=1.15, largo=1.15, pop=.40, px=-.14, pz=.01, rola=-360)
olho(2.52, "", x=.03, z=.42, y=1.5, gira=1, estica=.12, abre=.89, olho=1.15, largo=1.15, pop=.40, px=.08, pz=.01, rola=-360)
olho(2.68, "", x=.13, z=.42, y=1.5, gira=4, estica=.11, abre=.88, olho=1.15, largo=1.15, pop=.38, px=.29, pz=.02, rola=-360)
G.k(2.12, "cauda.ax .12 cauda.az 2.42")
G.k(2.27, "cauda.ax -.45 cauda.az 2.28", "vai")
G.k(2.68, "cauda.ax .52 cauda.az 2.30")
# estranha: aperta as palpebras
olho(2.79, "vai", x=.15, z=.36, y=1.6, gira=7, estica=.07, abre=.40, olho=.80, largo=1.12, pop=.08, px=.26, pz=0, rola=-360)
G.k(2.81, "cauda.ax .86 cauda.az 1.72", "vai")
# volta uma carta e arregala, com a pupila miuda
olho(2.89, "vai", x=-.02, z=.42, y=1.6, gira=-2, estica=.12, abre=.55, olho=.95, largo=1.10, pop=.10, px=-.18, pz=0, rola=-360)
olho(2.96, "sai", x=-.05, z=.56, y=1.8, gira=-3, estica=.21, abre=1.12, olho=1.16, largo=1.22, pop=-.22, px=-.12, pz=.02, rola=-360)
G.k(2.98, "cauda.ax -.10 cauda.az 2.48 cauda.dura .8 corpo.treme 0", "vai")
olho(3.06, "", x=-.05, z=.53, y=1.8, gira=-3, estica=.17, abre=1.06, olho=1.14, largo=1.2, pop=-.16, px=-.10, pz=.02, rola=-360)
G.k(3.00, "corpo.treme .55")
G.k(3.08, "corpo.treme 0 cauda.az 2.44 cauda.alvo 1")
# ---------- pisca com forca e cospe ----------
olho(3.13, "entra", x=-.02, z=-.12, y=.7, gira=-2, estica=-.26, abre=-.16, olho=0, alt=.05, rola=-360)
G.k(3.20, "cauda.raiz 6 cauda.meio 6 cauda.ponta 30 cauda.alvo 0 cauda.dura 0", "vai")
olho(3.18, "", z=-.14, y=.3, gira=-4, estica=-.24, abre=-.14, olho=0, alt=.05, pop=-.1, rola=-360)
G.k(3.24, "corpo.x -.10 corpo.z .06 corpo.y 0 corpo.gira -7 corpo.estica .10 boca.abre .66 boca.olho 0 boca.sorri 0 aba.sx 1", "sai")
G.k(3.21, "estrela.x -.90 estrela.z -.86 estrela.y .10 estrela.sz .8 estrela.sq .1 estrela.gira -330", "lin")
G.k(3.32, "estrela.x .34 estrela.z .56 estrela.y .4 estrela.sz 1 estrela.sq .16 estrela.pop 0 estrela.gira -60", "sai")
G.k(3.42, "estrela.x .28 estrela.z .14 estrela.y .1 estrela.sq -.10 estrela.gira 34", "vai")
G.k(3.51, "estrela.x -.03 estrela.z -.03 estrela.y 0 estrela.sq .04 estrela.gira -16")
G.k(3.6, "estrela.x 0 estrela.z 0 estrela.sq 0 estrela.gira 0")
G.k(3.38, "corpo.x .03 corpo.z -.04 corpo.gira 3 corpo.estica -.05 boca.abre .06 boca.sorri .4", "vai")
G.k(3.34, "cauda.raiz -6 cauda.meio -30 cauda.ponta -6", "vai")
G.k(3.48, "cauda.raiz 0 cauda.meio -6 cauda.ponta 2")
G.k(3.6, "corpo.x 0 corpo.z 0 corpo.gira 0 corpo.estica 0 boca.abre 0 boca.sorri 0 cauda.raiz 0 cauda.meio 0 cauda.ponta 0")
