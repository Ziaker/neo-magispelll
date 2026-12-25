"""Venceu: reza de santinho, segura o riso, estoura numa gargalhada e volta a rezar como se nada fosse."""
G = Gesto(dur=3.0)
PRECE = "asa.sobe 52 asa.fora -.52 asa.z -.66 asa.y .8 asa.fecha 20 asa.p1 6 asa.p1b 4 asa.p2 24 asa.p2b 10 asa.p3 40 asa.p3b 14"

# junta as asas em prece embaixo do rosto, cara de inocente olhando para cima
G.k(.12, "corpo.z .05 asa.sobe -14 asa.fora .03")
G.k(.36, PRECE + " corpo.z .02 aureola.tomba 4 aureola.sorriso .30 cabeca.z .22 cabeca.gira 8 traco.abre -8", "vai4")
G.h(.54, "asa aureola cabeca traco")
# o riso escapa: tres solucos, cada um maior
for i, t in enumerate((.54, .70, .84)):
    f = .6 + .3 * i
    G.k(t, "corpo.z .02 cabeca.z .22 aureola.sorriso .30 traco.sai 0")
    G.k(t + .03, "corpo.x %.3f" % (.03 * (1 if i % 2 else -1)))
    G.k(t + .07, "corpo.z %.2f cabeca.z %.2f aureola.sorriso %.2f traco.sai %.2f" % (.02 + .06 * f, .22 + .05 * f, .3 + .45 * f, .06 * f), "vai")
    G.k(t + .115, "corpo.x %.3f" % (.03 * (-1 if i % 2 else 1)))
# prende o ar: encolhe e treme
G.h(.98, "asa cabeca")
G.k(1.10, "corpo.z -.14 corpo.sz .84 corpo.sx 1.07 cabeca.z .12 cabeca.gira 0 aureola.tomba -9 aureola.sorriso .1 aureola.cuia 0 traco.abre 16 traco.sai 0 asa.fecha 30 asa.z -.60", "vai")
# estoura: a boca abre inteira e as asas voam
G.k(1.26, "corpo.z .26 corpo.sz 1.10 corpo.sx .96 cabeca.z .10 cabeca.gira 8 aureola.tomba 54 aureola.cuia .60 aureola.sorriso .22 aureola.sx 1.06 traco.abre 4 traco.sai .30", "sai")
G.k(1.29, "asa.sobe 30 asa.fora .20 asa.z .10 asa.y 0 asa.fecha 0 asa.p1 -6 asa.p1b -12 asa.p2 0 asa.p2b 0 asa.p3 0 asa.p3b 0", "sai")
G.k(1.10, "corpo.x -.05", "vai")
G.k(1.19, "corpo.x .05")
G.k(1.34, "corpo.x .10")
# ha, ha, ha: o corpo quica, a cabeca joga de um lado para o outro e as asas batem palma na barriga
for j, (baixo, alto, lado) in enumerate([(1.42, 1.54, -1), (1.67, 1.79, 1), (1.91, 2.02, -1), (2.12, 2.22, 1)]):
    q = 1 - j * .20
    G.k(baixo, "corpo.z %.2f corpo.sz %.2f corpo.sx %.2f aureola.tomba %.0f aureola.cuia .80 cabeca.z .04 traco.sai .05" % (-.06 * q, 1 - .12 * q, 1 + .06 * q, 22 + 5 * j), "vai")
    G.k((baixo + alto) / 2, "corpo.x %.2f" % (.11 * lado * q))          # o balanco corre em arco, nunca em linha reta
    G.k(alto + .06, "corpo.x %.2f" % (.09 * lado * q))
    G.k(baixo + .02, "asa.sobe %.0f asa.fora %.2f asa.z %.2f" % (-30 * q, .06, -.06), "vai")
    G.k(alto, "corpo.z %.2f corpo.sz %.2f corpo.sx %.2f aureola.tomba %.0f aureola.cuia .60 cabeca.gira %.0f cabeca.z .10 traco.sai %.2f" % (.22 * q, 1 + .07 * q, 1 - .04 * q, 50 - 4 * j, 9 * lado * q, .26 * q), "vai")
    G.k(alto + .02, "asa.sobe %.0f asa.fora .16 asa.z .06" % (28 * q), "vai")
# percebe que estao olhando e volta a prece num pulo
G.k(2.40, "corpo.x -.03")
G.k(2.58, "corpo.x 0")
G.k(2.34, "corpo.z -.05 corpo.sz .95 corpo.sx 1.02 cabeca.gira 0 cabeca.z .10 traco.sai .02 aureola.sx 1 aureola.tomba 0 aureola.cuia .1 aureola.sorriso .5", "vai")
G.k(2.44, PRECE + " corpo.z .03 corpo.sz 1 corpo.sx 1 traco.abre 0 traco.sai 0 aureola.cuia 0 aureola.sorriso .45", "vai")
G.k(2.58, "corpo.z 0 cabeca.gira -9 cabeca.z .22 aureola.tomba 5 aureola.sorriso .30", "vai")
G.h(2.72, "asa cabeca aureola")
G.k(3.0, "asa.sobe 0 asa.fora 0 asa.z 0 asa.y 0 asa.fecha 0 asa.p1 0 asa.p1b 0 asa.p2 0 asa.p2b 0 asa.p3 0 asa.p3b 0 cabeca.gira 0 cabeca.z 0 aureola.tomba 0 aureola.sorriso 0", "vai")
