"""J, Revelacao Forcada: debruca-se para quem ve, estica o tentaculo por cima da mesa ate a mao do jogador e fisga a carta; ela resiste, a estrela empurra, e no segundo
puxao ela sai de tranco e mostra a face; os dois espiam, ele sorri malandro e a devolve com um peteleco."""
import math
G = Gesto(dur=2.4, batida=1.12, puxa=.6)


MAO = -10.7                                     # altura da mao do jogador, na tela do celular


def estica(t, z, chega="", antes=.034):
    """Quanto mais longe, mais comprida a cauda; pede dois quadros antes, porque o comprimento chega com atraso."""
    G.k(t - antes, "cauda.estira %.2f" % max(.22 if z < -1 else 0.0, (-z - 1.4) * .57), chega)


def carta(t, x, z, g=0, chega="", s=1.12, extra="", solta=False, antes=.034):
    """Carta no lugar (x, z), pendurada pela beirada de cima; a ponta da cauda vai junto."""
    G.k(t, "carta.x %.3f carta.z %.3f carta.gira %.1f %s" % (x, z, g, extra), chega)
    if not solta:
        r = math.radians(g)
        G.k(t, "cauda.ax %.3f cauda.az %.3f" % (x + math.sin(r) * .37 * s, z + math.cos(r) * .37 * s), chega)
        estica(t, z, chega, antes)


# debruca-se, xereta
G.k(.10, "corpo.z -.07 corpo.estica -.12 corpo.gira -4 corpo.x .02 boca.sorri .2")
G.k(.28, "corpo.y .75 corpo.z .02 corpo.x -.16 corpo.gira 9 corpo.tomba 5 corpo.estica .06 boca.sorri .6 boca.abre .10", "vai")
G.k(.34, "aba.sx 1")
G.k(.42, "aba.sx .90")
G.k(1.03, "aba.sx .90")
G.k(1.12, "aba.sx 1")
G.k(.30, "copa.inclina 5 cauda.raiz 20 cauda.meio 40 cauda.ponta 12")
G.k(1.00, "cauda.raiz 14 cauda.meio 30")
G.k(1.14, "copa.inclina 2 cauda.raiz 0 cauda.meio 6 cauda.ponta 4", "vai")
# o tentaculo mergulha pela frente, por cima da mesa, e tateia na mao do jogador
G.k(.16, "cauda.alvo 0 cauda.ax 1.0 cauda.az .1 cauda.estira 0")
G.k(.36, "cauda.alvo 1", "vai")
G.k(.28, "cauda.ax 1.15 cauda.az -.60", "vai")
estica(.28, -.6, "vai")
G.k(.43, "cauda.ax -.10 cauda.az %.2f" % (MAO + .30), "vai")
estica(.43, MAO, "vai")
G.k(.52, "cauda.ax 1.25 cauda.az %.2f" % (MAO + .55))
G.k(.44, "corpo.x -.20 corpo.gira 13 corpo.z -.24 corpo.tomba -1 boca.torta 5")
G.k(.54, "corpo.x -.10 corpo.gira 7 corpo.z -.22 boca.sorri .4 boca.abre .06")
# achou!
G.k(.62, "corpo.z -.10 corpo.estica -.08 corpo.gira 7 corpo.x -.10 boca.torta 0 corpo.y .75 corpo.tomba -1")
G.k(.60, "boca.abre .04")
G.k(.67, "boca.abre .40 boca.sorri .7", "sai")
# primeiro puxao: a carta aparece ate o meio, e o puxa de volta
G.k(.58, "carta.s 0 carta.y 1.0 carta.vira 0")
G.k(.60, "carta.s 1.12", "salto")
carta(.60, .62, MAO, 0)
carta(.76, .58, -1.45, -7, "vai")
G.k(.75, "corpo.z .38 corpo.x -.26 corpo.gira -5 corpo.tomba -4 corpo.estica .15 corpo.y .6", "vai")
G.k(.77, "boca.abre -.08 boca.sorri -.3")
carta(.80, .60, -1.40, 6)
carta(.91, .62, MAO + .3, 0, "vai")
G.k(.92, "corpo.z -.12 corpo.x -.04 corpo.gira 15 corpo.tomba -1 corpo.estica -.16 corpo.y .85", "vai")
G.k(.90, "boca.abre .45 boca.sorri -.5", "vai")
# segundo puxao, com a estrela por baixo: ela sai de tranco e vira
G.k(.98, "corpo.z -.17 corpo.gira 16 corpo.x -.02 corpo.estica -.22 boca.abre -.10 boca.sorri -.4")
carta(.98, .62, MAO, 2)
carta(1.06, .86, -.85, -20, "entra", antes=.012)
G.k(1.06, "corpo.z .50 corpo.x -.42 corpo.gira -9 corpo.tomba -6 corpo.estica .18", "vai")
G.k(1.03, "carta.vira 0")
G.k(1.12, "carta.vira 180")
carta(1.12, 1.28, .32, 10, "sai")
G.k(1.18, "corpo.z .10 corpo.x -.56 corpo.gira -4 corpo.estica -.10 corpo.y .3 corpo.tomba 0")
carta(1.20, 1.36, .22, -6)
# os dois espiam, de boca aberta
G.k(1.16, "boca.abre .05 boca.sorri 0")
G.k(1.28, "corpo.gira 11 corpo.x -.46 corpo.z .14 corpo.estica .05 corpo.vira 12", "vai")
G.k(1.27, "boca.abre .80", "vai")
carta(1.32, 1.30, .28, 3)
G.k(1.46, "corpo.gira 13 corpo.x -.42 corpo.z .17 boca.abre .86 corpo.vira 14")
carta(1.48, 1.32, .24, -2, extra="carta.vira 180")
# sorri malandro, de lado para quem ve
G.k(1.48, "boca.sorri 0")
G.k(1.58, "boca.abre .06 boca.sorri 1.0 boca.torta -6", "vai")
G.k(1.60, "corpo.gira 4 corpo.x -.46 corpo.z .10 corpo.vira -8 corpo.estica -.06 corpo.y .5", "vai")
G.k(1.67, "corpo.z .15 corpo.estica .02")
G.k(1.75, "corpo.z .10 corpo.estica -.04 boca.sorri .95")
carta(1.66, 1.31, .27, 3)
# solta a carta no ar, arma a ponta e da o peteleco
carta(1.76, 1.26, .20, -6, extra="carta.y 1.0")
carta(1.86, 1.12, .62, -30, "sai", extra="carta.y 1.1", solta=True)
G.k(1.88, "cauda.ax .95 cauda.az 1.55", "vai")
G.k(1.88, "corpo.gira -6 corpo.x -.50 corpo.z .16 corpo.estica .10 corpo.vira 0", "vai")
G.k(1.90, "carta.x 1.08 carta.z .58 carta.gira -36 carta.y 1.15 carta.vira 180")
G.k(1.95, "cauda.ax 1.25 cauda.az .45", "entra")
G.k(1.96, "corpo.gira 9 corpo.x -.30 corpo.z -.02 corpo.estica -.12 corpo.y .3", "vai")
G.k(2.09, "carta.x .30 carta.z %.2f carta.y 1.0 carta.gira 180" % MAO, "lin")        # de volta a mao do jogador
G.k(2.12, "carta.s 0", "salto")
G.k(1.95, "cauda.alvo 1")
G.k(2.03, "cauda.ax 1.35 cauda.az -.10")
G.k(2.16, "cauda.alvo 0 cauda.estira 0 cauda.meio -12 cauda.ponta 24", "vai")
G.k(2.12, "corpo.gira -3 corpo.x -.06 corpo.z .05 corpo.estica .06 corpo.y .05 boca.torta 3 boca.sorri .8", "vai")

# estrela: espia por baixo, do outro lado
G.k(.08, "estrela.x .06 estrela.z .04 estrela.sq -.14")
G.k(.26, "estrela.x .78 estrela.y .4", "vai")
G.k(.30, "estrela.z -.98 estrela.gira 40 estrela.sq .06", "vai")
G.k(.44, "estrela.z -.90 estrela.gira 24 estrela.x .84")
G.k(.60, "estrela.z -1.02 estrela.gira 38 estrela.sq -.12 estrela.x .80")
G.k(.70, "estrela.z -.52 estrela.gira 0 estrela.sq .16 estrela.bracos 14 estrela.pop .12", "sai")
G.k(.77, "estrela.z -.70 estrela.x .84 estrela.sq 0 estrela.y .2")
# mergulha para baixo da aba e empurra
G.k(.92, "estrela.x -1.36", "vai")
G.k(.90, "estrela.z -1.72", "vai")
G.k(.96, "estrela.y .9 estrela.z -1.52 estrela.gira 360 estrela.sq -.10 estrela.bracos 16 estrela.pop .05")
G.k(1.00, "estrela.z -1.55 estrela.sq -.24")
G.k(1.07, "estrela.z -1.18 estrela.x -1.50 estrela.sq .20 estrela.gira 352", "vai")
# da a volta por cima do chapeu para ver a carta
G.k(1.16, "estrela.x -2.66 estrela.z -.62 estrela.y .8")
G.k(1.28, "estrela.x -1.75 estrela.z 1.42 estrela.gira 440 estrela.sq .05 estrela.bracos 0 estrela.y 0")
G.k(1.42, "estrela.x -.16 estrela.z 1.36 estrela.gira 756 estrela.y .3 estrela.pop .08")
G.k(1.50, "estrela.z 1.22 estrela.sq -.12 estrela.gira 762")
# ri baixinho com ele
for i in range(4):
    G.k(1.58 + i * .06, "estrela.z %.2f estrela.sq %.2f estrela.gira %d estrela.bracos %d" % (1.34 - i * .01 if i % 2 == 0 else 1.22, .08 if i % 2 == 0 else -.10, 752 if i % 2 else 768, 10 if i % 2 == 0 else -6))
G.k(1.58, "estrela.x -.16 estrela.pop .08")
# segue a carta com o corpo e volta para casa
G.k(1.88, "estrela.x -.45 estrela.z 1.92 estrela.gira 700 estrela.sq .10", "vai")
G.k(2.04, "estrela.x .62 estrela.z .60 estrela.gira 790 estrela.bracos 8")
G.k(2.17, "estrela.x .30 estrela.z -.12 estrela.gira 730 estrela.sq .06 estrela.pop 0 estrela.y 0")
G.k(2.22, "estrela.sq -.16 estrela.bracos -8")
G.k(2.30, "estrela.x 0 estrela.z .08 estrela.gira 714 estrela.sq .06 estrela.bracos 4")
# assenta, satisfeito
G.k(2.27, "corpo.gira 1 corpo.x 0 corpo.z -.02 corpo.estica -.03 corpo.y 0 corpo.vira 0 boca.torta 0 boca.sorri .6")
G.k(2.40, "corpo.z 0 corpo.gira 0 corpo.estica 0 boca.abre 0 boca.sorri 0 copa.inclina 0 cauda.meio 0 cauda.ponta 0 estrela.z 0 estrela.gira 720 estrela.sq 0 estrela.bracos 0")
