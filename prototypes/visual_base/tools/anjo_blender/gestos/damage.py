"""Receber dano: a pancada amassa a aureola e joga tudo para tras; ele volta e ela assenta bamboleando como um prato na mesa."""
import math
G = Gesto(dur=1.35, batida=.05)

# a pancada, de baixo e da frente
G.k(.05, "corpo.z .04 corpo.sz .74 corpo.sx 1.16 aureola.sz .62 aureola.sx 1.18 aureola.tomba 20", "vai")
G.k(.19, "corpo.z .58 corpo.x .20 corpo.y -1.6 corpo.gira -26 corpo.sz 1.12 corpo.sx .94", "sai")
G.k(.20, "aureola.sz 1 aureola.sx 1 aureola.tomba 88 cabeca.gira -10", "sai")
# as asas ficam para tras como panos
G.k(.05, "asa.sobe 0 asa.fecha 0 asa.fora 0")
G.k(.17, "asa.sobe -52 asa.fecha 36 asa.fora -.10 asa.p1b -18 asa.p2 -14 asa.p3 -18", "sai")
# cada traco voa para um lado
G.k(.05, "traco.z 0 traco.x 0 traco.gira 0")
G.k(.22, "tracoE.x -.46 tracoE.z .16 tracoE.gira 130", "sai")
G.k(.24, "tracoM.x .10 tracoM.z .50 tracoM.gira -110", "sai")
G.k(.23, "tracoD.x .50 tracoD.z .26 tracoD.gira -150", "sai")
# suspenso, e cai de volta
G.k(.30, "corpo.z .60 corpo.x .20 corpo.y -1.65 corpo.gira -29 asa.sobe -30 asa.fecha 20")
G.k(.48, "corpo.z -.24 corpo.x -.04 corpo.y 0 corpo.gira 7 corpo.sz .82 corpo.sx 1.10 cabeca.gira 0", "vai")
G.k(.46, "asa.sobe 46 asa.fecha 0 asa.fora .10 asa.p1b 10 asa.p2 8 asa.p3 4", "vai")
G.k(.62, "corpo.z .05 corpo.x .02 corpo.gira -3 corpo.sz 1.04 corpo.sx .98 asa.sobe -16 asa.p1b 0 asa.p2 0 asa.p3 0", "vai")
G.k(.76, "corpo.z 0 corpo.x 0 corpo.gira 0 corpo.sz 1 corpo.sx 1 asa.sobe 10 asa.fora 0", "vai")
G.k(.94, "asa.sobe -5")
G.k(1.10, "asa.sobe 0")
# o prato: bamboleia cada vez mais depressa e mais baixo, ate o estalo
G.k(.48, "aureola.tomba 4 aureola.gira 0 aureola.vira 0 aureola.onda 0", "entra")
t, forca, passo, lado = .48, 24.0, .115, 1
while forca > 1.6 and t + passo < 1.18:
    G.k(t + passo / 2, "aureola.vira %.1f aureola.tomba %.1f aureola.onda %.2f" % (forca * lado * .9, 6 + forca * .4, forca * .008 * lado))
    t += passo
    G.k(t, "aureola.gira %.1f" % (forca * .62 * lado))
    forca, passo, lado = forca * .76, max(.055, passo * .90), -lado
G.k(t + .05, "aureola.gira 0 aureola.vira 0 aureola.onda 0 aureola.tomba 0", "vai")
# os tracos pousam: um, dois... e o preguicoso
G.k(.40, "tracoE.x -.44 tracoE.z .20 tracoE.gira 200")
G.k(.60, "tracoE.x 0 tracoE.z 0 tracoE.gira 360", "entra")
G.k(.44, "tracoM.z .54 tracoM.gira -230")
G.k(.70, "tracoM.x 0 tracoM.z 0 tracoM.gira -360", "entra")
G.k(.42, "tracoD.x .54 tracoD.z .34 tracoD.gira -250")
G.k(.70, "tracoD.x .46 tracoD.z .40 tracoD.gira -330")
G.k(.94, "tracoD.x 0 tracoD.z 0 tracoD.gira -360", "entra")
for l, t, v in (("E", .60, 360), ("M", .70, -360), ("D", .94, -360)):
    G.k(t + 1 / 60, "traco%s.gira 0" % l, "salto")
    G.k(t + .06, "traco%s.z .07 traco%s.gira %.0f" % (l, l, -9 if v > 0 else 9), "sai")
    G.k(t + .13, "traco%s.z 0 traco%s.gira 0" % (l, l), "vai")
# confere se esta tudo no lugar
G.k(1.02, "corpo.z 0")
G.k(1.06, "cabeca.gira 0 aureola.sorriso 0 corpo.gira 0")
G.k(1.17, "cabeca.gira 6 aureola.sorriso -.35 corpo.z -.03", "vai")
G.k(1.35, "cabeca.gira 0 aureola.sorriso 0 corpo.z 0", "vai")
