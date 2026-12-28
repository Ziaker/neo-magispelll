"""Venceu: segura o riso de labios apertados, inchando e tremendo; estoura numa gargalhada, engata duas curtas, toma folego e solta outra,
chicoteando a cauda para o alto; a estrela da estrelinhas do lado no compasso, pousa na ponta da cauda, e os dois fazem pose de fim de show."""
G = Gesto(dur=3.0, ondas=3)

# segura o riso
G.k(.13, "corpo.z -.04 corpo.estica -.07 boca.abre -.08 boca.sorri .35 copa.bojo .12 copa.z .05 cauda.ponta 14", "vai")
G.k(.13, "corpo.treme .35")
G.k(.26, "corpo.treme .5 copa.bojo .20 copa.z .07 corpo.z -.05")
G.k(.41, "corpo.z -.12 corpo.estica -.18 boca.abre -.18 boca.sorri .15 copa.bojo .34 copa.z .10 corpo.treme 1.3 cauda.raiz -2 cauda.meio -10 cauda.ponta 22 abas.sobe 5 corpo.tomba 5")
G.k(.46, "corpo.treme 0 copa.bojo .30 copa.z .09 corpo.x 0")
# as gargalhadas: pico, forca, lado
HA = [(.54, 1.0, 1), (.82, .74, -1), (1.05, .58, 1), (1.42, 1.0, -1), (1.70, .62, 1)]
VALE = [.68, .94, 1.16, 1.56, 1.82]
for (t, a, s), v in zip(HA, VALE):
    G.k(t - .06, "abas.sobe 20")                         # sobe antes: a inercia puxa a ponta para baixo e a aba nao vira gaivota
    G.k(t, "corpo.estica %.2f boca.abre %.2f boca.sorri .60" % (.17 * a, .16 + .66 * a), "sai")
    G.k(t + .02, "corpo.z %.2f corpo.gira %.1f corpo.x %.2f corpo.tomba %.0f" % (.04 + .16 * a, 9 * a * s, .08 * a * s, -9 * a), "sai")
    G.k(t + .03, "copa.inclina %.1f abas.sobe %.0f" % (5 * a * s, 9 * a))
    G.k(t + .06, "cauda.raiz %.0f cauda.meio %.0f cauda.ponta %.0f cauda.estira %.2f" % (-8 * a, -28 - 30 * a, 12 - 44 * a, .03 + .10 * a), "vai")
    G.k(v, "corpo.estica %.2f boca.abre %.2f boca.sorri .75" % (-.13 * a, .16), "vai")
    G.k(v + .02, "corpo.z -.05 corpo.gira %.1f corpo.x %.2f corpo.tomba 0" % (1.5 * s, .01 * s), "vai")
    G.k(v + .03, "copa.inclina %.1f abas.sobe 7" % (1 * s))
    G.k(v + .05, "cauda.raiz 2 cauda.meio -14 cauda.ponta 28 cauda.estira .02", "vai")
G.k(.54, "copa.bojo 0 copa.z 0", "sai")
# toma folego antes da grande
G.k(1.18, "copa.bojo 0")
G.k(1.32, "corpo.estica -.20 corpo.z -.09 boca.abre .04 copa.bojo .24 corpo.gira 2 cauda.ponta 38 corpo.tomba 4", "vai")
G.k(1.42, "copa.bojo 0", "sai")
# a estrela: prende o riso junto, e uma estrelinha por gargalhada
G.k(.16, "estrela.x .40 estrela.z -.08 estrela.sq -.14 estrela.bracos -8 estrela.gira -8", "vai")
G.k(.30, "estrela.x .56 estrela.z -.10 estrela.gira 6 estrela.sq -.16")
G.k(.47, "estrela.x .62 estrela.z -.14 estrela.gira 8 estrela.sq -.28 estrela.bracos -14")
chao = [.47] + [v + .02 for v in VALE]
for i, ((t, a, s), c0, c1) in enumerate(zip(HA, chao, chao[1:])):
    m = (c0 + c1) / 2
    G.k(c0 + .06, "estrela.sq .18")
    G.k(m, "estrela.z %.2f estrela.sq .02 estrela.bracos 12" % (.18 + .95 * a), "sai")
    G.k(c1, "estrela.z -.06 estrela.sq %.2f estrela.bracos -8" % (-.14 - .10 * a), "entra")
    G.k(c1, "estrela.x %.2f estrela.gira %d" % ((.98, .58)[i % 2], -180 * (i + 1)))
# oferece a ponta da cauda; ela salta para la
G.k(1.95, "corpo.z .02 corpo.estica .03 corpo.gira 0 corpo.x 0 boca.abre .22 boca.sorri .70 copa.inclina 0 abas.sobe 0")
G.k(1.80, "cauda.alvo 0 cauda.ax .80 cauda.az 1.25")
G.k(1.98, "cauda.alvo 1 cauda.ax .74 cauda.az 1.34", "vai")
G.k(1.90, "estrela.sq .16 estrela.y 0")
G.k(2.02, "estrela.z 1.95 estrela.sq .04 estrela.bracos 14", "sai")
G.k(2.06, "estrela.x .28")
G.k(2.12, "estrela.cauda 0 estrela.hx 0 estrela.hz .24 estrela.pop 0")
G.k(2.15, "estrela.cauda 1 estrela.x -.26 estrela.z 1.34 estrela.gira -1080", "entra")
# o peso dela: cede, e joga os dois para o alto na pose
G.k(2.20, "corpo.y 0")
G.k(2.13, "corpo.z .02 corpo.estica .03 cauda.az 1.34")
G.k(2.22, "corpo.z -.11 corpo.estica -.16 boca.abre .06 boca.sorri .6 cauda.az 1.06 cauda.ax .78 estrela.hz .20 estrela.sq -.28 estrela.bracos -14", "sai")
G.k(2.37, "corpo.z .13 corpo.estica .15 cauda.az 1.62 cauda.ax .66 corpo.gira -5 corpo.tomba -3 corpo.y .5", "sai")
G.k(2.40, "boca.abre .50 boca.sorri .95 abas.sobe 12 estrela.sq .12 estrela.hz .48 estrela.bracos 24 estrela.pop .40 estrela.gira -1068", "sai")
G.k(2.52, "corpo.z .08 corpo.estica .08 cauda.az 1.54 estrela.hz .42 estrela.sq 0 boca.abre .42 estrela.gira -1088 estrela.pop .30")
G.k(2.62, "corpo.y .5 corpo.z .09 corpo.estica .08 cauda.az 1.55 estrela.gira -1076 estrela.bracos 20 boca.sorri .95 cauda.alvo 1 abas.sobe 9 estrela.cauda 1")
# desmonta a pose: ela escorrega de volta, ele fecha a boca satisfeito
G.k(2.68, "estrela.x -.22 estrela.z 1.75 estrela.cauda 1 estrela.pop .22")
G.k(2.70, "estrela.cauda 0")
G.k(2.76, "estrela.z 1.71 estrela.sq .08")
G.k(2.83, "estrela.x .22")
G.k(2.94, "estrela.x .03")
G.k(2.92, "estrela.z -.05 estrela.sq -.16 estrela.gira -1080 estrela.bracos 0 estrela.pop 0", "entra")
G.k(2.86, "corpo.z -.05 corpo.estica -.06 boca.abre .02 boca.sorri .5 corpo.y 0 corpo.gira 0 corpo.tomba 0 cauda.alvo 0", "vai")
G.k(2.90, "cauda.meio 2 cauda.ponta 10 cauda.raiz 0 cauda.estira 0 abas.sobe 0", "vai")
G.k(3.0, "corpo.z 0 corpo.estica 0 boca.abre 0 boca.sorri 0 cauda.meio 0 cauda.ponta 0 cauda.raiz 0 estrela.x 0 estrela.z 0 estrela.sq 0")
# para o Motion Lens: onde a estrela toca o chao dela e a ponta da cauda
G.declara = {"contatos": [round(c, 3) for c in chao[1:]] + [2.15, 2.92]}
