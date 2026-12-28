"""Receber dano: a pancada amassa a copa e o joga para tras; o tentaculo se estica e pesca a estrela pela ponta antes que ela va embora;
os dois se sacodem como cachorro molhado e voltam a guarda num estalo, de cara fechada."""
G = Gesto(dur=1.35, batida=.05, puxa=.8)

# a pancada: amassa tudo no mesmo instante, a copa entorta por cima da aba
G.k(.05, "corpo.estica -.34 corpo.z -.12 corpo.y -.2 corpo.gira 6 copa.gira 8 copa.x .10 copa.bojo .16 boca.abre -.12 boca.sorri -.5", "sai")
G.k(.05, "cauda.meio -18 cauda.ponta -24 cauda.onda .2", "sai")
# voa para tras, de boca aberta
G.k(.16, "corpo.y -1.5 corpo.x -.34 corpo.z .30 corpo.gira -20 corpo.tomba -22 corpo.estica .20 copa.bojo 0", "sai")
G.k(.17, "copa.gira -9 copa.x -.10 boca.abre .70 boca.sorri -.3 boca.torta 6", "sai")
G.k(.17, "cauda.raiz 0 cauda.meio -10 cauda.ponta 20", "vai")
# o tentaculo se lanca e agarra a estrela pela ponta
G.k(.14, "cauda.pega 0 cauda.px -.13 cauda.pz .03")
G.k(.27, "cauda.pega 1 cauda.estira .22", "vai")
G.k(.30, "corpo.y -1.65 corpo.x -.38 corpo.z .26 corpo.gira -13 corpo.estica .10 boca.abre .34 boca.torta 3")
# elastico: estica, segura um instante e devolve de tranco
G.k(.36, "corpo.x -.30 corpo.gira -8 corpo.z .20 copa.gira 5 copa.x .02 cauda.estira .40 boca.abre .10 boca.sorri -.7")
G.k(.48, "corpo.y -.1 corpo.x .04 corpo.z -.12 corpo.gira 7 corpo.tomba 6 corpo.estica -.20 copa.gira 0 copa.x 0", "vai")
G.k(.49, "cauda.estira 0 cauda.pega 1 boca.abre -.08 boca.torta 0")
G.k(.58, "cauda.pega 0", "vai")
# cachorro molhado: a aba vai para um lado, a copa chega depois
for i, (t, a) in enumerate([(.565, 1), (.633, -1), (.70, .9), (.767, -.75), (.833, .5)]):
    G.k(t, "corpo.vira %.1f corpo.gira %.1f corpo.x %.3f corpo.estica %.2f" % (26 * a, -11 * a, .07 * a, .05 - .02 * i))
    G.k(t + .033, "copa.gira %.1f copa.inclina %.1f cauda.meio %.1f cauda.ponta %.1f" % (13 * a, 8 * a, -14 + 22 * a, 10 + 30 * a))
    G.k(t + .017, "estrela.gira %.1f estrela.x %.2f estrela.sq %.2f estrela.bracos %.1f" % (360 - 46 * a, .20 - .13 * a, .10 * a, 12 * a))
G.k(.60, "corpo.tomba 6 corpo.z 0 boca.sorri -.5")
# junta
G.k(.92, "corpo.vira 0 corpo.gira 1 corpo.x 0 corpo.z -.12 corpo.estica -.20 corpo.y -.35 corpo.tomba 0 boca.abre -.08 boca.sorri -.8")
G.k(.94, "copa.gira 0 copa.inclina 3 cauda.meio 6 cauda.ponta 34")
# estala na guarda, encarando
G.k(1.00, "corpo.y 1.15 corpo.z .06 corpo.estica .13 corpo.gira -4 corpo.tomba 7 boca.sorri -1.15", "sai")
G.k(1.02, "copa.inclina -3 cauda.meio -36 cauda.ponta -6 cauda.onda .4", "sai")
G.k(1.07, "corpo.estica .05 corpo.y 1.0")
G.k(1.17, "corpo.y .95 corpo.gira -3 corpo.z .04 corpo.estica .06 corpo.tomba 7 boca.sorri -1.1 cauda.meio -30 cauda.ponta 2 copa.inclina -2")
# estrela
G.k(.05, "estrela.x .16 estrela.z -.05 estrela.sq -.28 estrela.gira 14 estrela.bracos -14", "sai")
G.k(.17, "estrela.z .92 estrela.sq .10 estrela.bracos 8", "sai")
G.k(.26, "estrela.x 1.02 estrela.gira 236 estrela.y -1.1", "sai")
G.k(.29, "estrela.z 1.02 estrela.sq 0")
G.k(.35, "estrela.x 1.34 estrela.z .90 estrela.y -1.1 estrela.gira 262 estrela.sq .16 estrela.bracos 16", "sai")
G.k(.47, "estrela.x .16 estrela.gira 352 estrela.sq .16 estrela.y .1", "vai")
G.k(.50, "estrela.z -.10", "entra")
G.k(.54, "estrela.sq -.16 estrela.z -.06 estrela.bracos 0")
G.k(.90, "estrela.x .10 estrela.z -.02")
G.k(.95, "estrela.gira 360 estrela.sq -.20 estrela.z -.12 estrela.bracos -10 estrela.pop 0 estrela.y .1")
G.k(1.03, "estrela.sq .12 estrela.z .22 estrela.x .22 estrela.bracos 14 estrela.pop .22 estrela.y .7 estrela.gira 352", "sai")
G.k(1.10, "estrela.sq 0 estrela.z .17")
G.k(1.19, "estrela.pop .20 estrela.bracos 12 estrela.x .21 estrela.y .65 estrela.z .18 estrela.gira 354")
G.k(1.32, "estrela.x 0 estrela.y 0 estrela.pop 0 estrela.bracos 0 estrela.z -.02 estrela.gira 360", "vai")
# baixa a guarda
G.k(1.30, "corpo.y 0 corpo.tomba 0 corpo.gira 0 corpo.z -.02 corpo.estica -.03 boca.sorri -.4", "vai")
G.k(1.35, "corpo.z 0 corpo.estica 0 boca.sorri 0 boca.abre 0 copa.inclina 0 copa.bojo 0 cauda.meio 0 cauda.ponta 0 cauda.onda 1 estrela.z 0 estrela.sq 0")
