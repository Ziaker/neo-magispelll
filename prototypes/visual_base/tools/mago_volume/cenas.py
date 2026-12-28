"""As sete atuacoes do quarto ensaio: uma ideia por gesto, poucos movimentos, longos, cada um comecando antes de o outro acabar.
Tempos em segundos: k(quando comeca, quanto dura, poses, jeito, atraso das pecas soltas). Movimentos do mesmo canal que se cruzam se
somam sem quina. O ensaio anterior, picotado, esta em cenas_ensaio3.py."""
import bpy

import ato

TITULO = {"pula": "Pula", "ri": "Gargalha", "susto": "Susto", "olho": "Vira olho", "serpente": "Vira serpente", "poca": "Derrete", "golpe": "Golpe"}
PAR = {"pula": "throw_low", "ri": "laugh", "susto": "react", "olho": "magic_q", "serpente": "magic_k", "poca": "hurt", "golpe": "attack"}


def novo(dur):
    A = ato.Ato(dur)
    return A, lambda t, n, txt, jeito="vai", atraso=2: A.p(t, round(n * 60), txt, jeito, atraso)


def pula():
    """Um salto de ponta-cabeca: cai na propria cauda, que cede feito mola, e volta de pe. A estrela pousa na aba e volta junto."""
    A, k = novo(2.75)
    k(0, .36, "corpo.estica -.32 corpo.gira -12 corpo.x -.06 copa.ponta 40 copa.meio 12 aba.sorri .7 aba.s 1.06")
    k(.32, .16, "corpo.estica .20 copa.ponta -30 copa.meio -10 aba.sorri -.5 aba.s .92")
    k(.38, .44, "corpo.z 1.25", "sai", 0)
    k(.36, .64, "corpo.gira 180 corpo.eixo 1 corpo.x 0", "vai", 0)
    k(.58, .40, "corpo.estica 0 copa.raiz -29 copa.meio 16 copa.ponta -21 copa.fio .15 aba.sorri -1.1 aba.s 1.05", "vai", .5)
    k(.82, .28, "corpo.z .20", "entra", 0)
    k(.24, .56, "estrela.x -1.30", "vai", 0)
    k(.12, .56, "estrela.z 2.72 estrela.gira 200", "sai", 0)
    k(.70, .44, "estrela.x -.88", "vai", 0)
    k(.80, .38, "estrela.z 1.26 estrela.gira 260", "entra", 0)
    k(.98, .10, "estrela.bandeja 1", "vai", 0)
    # a cauda cede e devolve
    k(1.10, .17, "copa.longo -.50 copa.largo 1.24 corpo.z -.17", "sai", 0)
    k(1.28, .24, "copa.longo 0 copa.largo 1", "vai", 0)
    k(1.29, .43, "corpo.z 1.30", "sai", 0)
    k(1.36, .06, "estrela.bandeja 0", "vai", 0)
    k(1.34, .66, "corpo.gira 360", "vai", 0)
    k(1.42, .48, "copa.raiz 0 copa.meio -14 copa.ponta -34 copa.fio 0 aba.sorri -.4 aba.s .95", "vai", .5)
    k(1.72, .30, "corpo.z 0", "entra", 0)
    k(1.27, .40, "estrela.z 2.78 estrela.gira 420", "sai", 0)
    k(1.22, .30, "estrela.x -1.28", "vai", 0)
    k(1.56, .62, "estrela.x .24", "vai", 0)
    k(1.74, .48, "estrela.z .06 estrela.gira 720", "entra", 0)
    k(2.02, .12, "corpo.estica -.30 aba.s 1.12 aba.sorri .5 copa.meio 14 copa.ponta 44", "sai", 1)
    A.volta(2.03, "corpo.gira", 360)
    A.volta(2.24, "estrela.gira", 720)
    A.fim(2.14, 28)
    return A


def ri():
    """Gargalha com a copa de tampa: a boca abre, a copa balanca em cima, cada vez menos, ate assentar."""
    A, k = novo(3.0)
    k(0, .40, "corpo.estica -.26 aba.sorri .9 copa.ponta 40 copa.meio 10 copa.bolo .12 copa.bola .16 corpo.gira -4")
    k(.06, .5, "estrela.x .86 estrela.z .16 estrela.gira -14", "vai", 0)
    q0 = .36
    for i, (g, sobe, desce) in enumerate(((1.0, .24, .24), (.86, .24, .24), (.68, .23, .24), (.46, .22, .26))):
        l = 1 if i % 2 else -1
        k(q0, sobe, "aba.boca %.2f aba.riso 0 aba.sorri 0 corpo.z %.2f corpo.estica %.2f aba.s %.2f copa.bolo 0" % (.45 + .55 * g, .42 * g, .15 * g, 1 + .16 * g), "vai", 0)
        k(q0 + sobe, desce, "aba.boca .26 aba.riso .32 corpo.z .02 corpo.estica %.2f aba.s 1.04" % (-.15 * g), "vai", 0)
        k(q0 - .02, sobe + desce, "copa.gira %.0f copa.x %.2f copa.ponta %.0f copa.meio %.0f corpo.gira %.0f corpo.x %.2f" % (24 * l * g, .16 * l * g, -44 * l * g, -14 * l * g, 6 * l * g, .10 * l * g), "vai", 1.5)
        k(q0 + .02, sobe, "copa.z %.2f" % (.20 * g), "vai", 0)
        k(q0 + .02 + sobe, desce, "copa.z .05", "vai", 0)
        k(q0 + .06, sobe + desce, "estrela.gira %.0f estrela.x %.2f" % (20 * l * g, .86 + .10 * l * g), "vai", 0)
        q0 += sobe + desce
    # suspira e assenta
    k(q0, .34, "corpo.estica .08 aba.boca 0 aba.riso 0 aba.sorri .8 copa.gira 0 copa.x 0 copa.ponta 24 copa.meio 4 corpo.gira 0 corpo.x 0 copa.z 0 aba.s 1 corpo.z 0")
    A.fim(q0 + .30, 26)
    return A


def susto():
    """A copa salta fora da aba, desce para dentro dela e so a cauda sai, olhando em volta."""
    A, k = novo(2.85)
    k(0, .11, "corpo.estica -.30 aba.s 1.10 copa.ponta 26", "vai", .5)
    k(.10, .26, "corpo.estica .08 corpo.z .05 copa.z .95 copa.reta .85 copa.largo .82 copa.ponta 0 aba.anel 1 aba.s .68 aba.z -.10", "sai", 1)
    k(.12, .34, "estrela.x .42 estrela.z 1.10 estrela.gira 80", "sai", 0)
    A.treme(.32, .66, "copa.x", .018, 14, -1)
    k(.36, .34, "copa.z .86 aba.s .62", "vai", 0)
    k(.62, .42, "copa.z -.08 copa.reta 0 copa.longo -.26 copa.largo 1.18 aba.anel 0 aba.s 1.10 aba.z 0 corpo.z 0", "entra", 0)
    k(1.03, .15, "corpo.estica -.30 copa.ponta 50 copa.meio 14", "sai", 1)
    # a cauda espia, sem pressa
    k(1.18, .46, "copa.reta .92 copa.fio 1.10 copa.longo -.12 copa.largo 1.08 copa.ponta -20 copa.meio 0 corpo.estica -.12", "vai", 1)
    k(1.42, .42, "copa.ponta -118 copa.meio -10 corpo.gira -3", "vai", 1)
    k(1.80, .54, "copa.ponta 112 copa.meio 10 corpo.gira 3", "vai", 1)
    k(.74, .80, "estrela.x .52 estrela.z .50 estrela.gira 0", "vai", 0)
    k(1.75, .70, "estrela.x 0 estrela.z 0", "vai", 0)
    A.fim(2.26, 32)
    return A


def olho():
    """A estrela entra na aba e vira pupila; o olho varre de um lado ao outro, encara voce e fecha."""
    A, k = novo(3.2)
    k(0, .42, "corpo.estica -.24 copa.ponta 36 copa.meio 10 corpo.gira -4")
    k(.02, .52, "estrela.x -1", "vai", 0)
    k(.02, .30, "estrela.z -.62 estrela.y .1", "vai", 0)
    k(.24, .30, "estrela.z -.78 estrela.s .55", "vai", 0)
    k(.40, .42, "aba.lente 1 aba.s 1.18 aba.z .16 corpo.estica 0 corpo.gira 0 copa.z .96 copa.longo -.42 copa.largo 1.10 copa.ponta -14 copa.meio 0", "vai", .5)
    k(.46, .40, "estrela.s 1.65 estrela.z -.76", "vai", 0)
    # a pupila puxa, o olho segue, a copa vem de sobrancelha
    k(.88, .44, "estrela.x -1.50 estrela.z -.96 estrela.gira -14 estrela.s .85", "vai", 0)
    k(.96, .48, "aba.x -.22 aba.gira -4 copa.x -.20 copa.gira -13 copa.z .66 aba.palp .50", "vai", 0)
    k(1.40, .66, "estrela.x -.46 estrela.gira 14 estrela.s 1.5", "vai", 0)
    k(1.40, .33, "estrela.z -.98", "vai", 0)
    k(1.73, .33, "estrela.z -.76", "vai", 0)
    k(1.50, .66, "aba.x .20 aba.gira 4 copa.x .18 copa.gira 12 copa.z .92 aba.palp 0", "vai", 0)
    k(2.10, .42, "estrela.x -1 estrela.gira 0 estrela.s 1.05 aba.x 0 aba.gira 0 copa.x 0 copa.gira 0 aba.s 1.30 copa.z 1.20", "vai", 0)
    # fecha e devolve a estrela
    k(2.56, .28, "aba.lente 0 aba.s 1.06 aba.z 0 copa.z 0 copa.longo 0 copa.largo 1 copa.ponta 30 estrela.s .6", "entra", 0)
    k(2.62, .46, "estrela.x 0", "vai", 0)
    k(2.72, .40, "estrela.z 0 estrela.s 1 estrela.y 0 estrela.gira 0", "vai", 0)
    k(2.82, .10, "corpo.estica -.20", "sai", 0)
    A.fim(2.90, 18)
    return A


def serpente():
    """A copa vira cobra, danca atras da estrela, arma o bote e erra."""
    A, k = novo(3.35)
    k(0, .26, "copa.ponta -40 copa.meio -8 corpo.estica -.12")
    k(.20, .56, "copa.reta .92 copa.fio .62 copa.longo .06 copa.largo .66 copa.raiz -10 copa.meio 26 copa.ponta 104 copa.bolo .85 copa.bola .88 aba.s .92 aba.sorri .5 corpo.estica .04", "vai", 1.5)
    k(.24, .60, "estrela.x .52 estrela.z 1.16", "vai", 0)
    k(.74, .60, "estrela.x .12 estrela.z 1.38 estrela.gira -22", "vai", 0)
    k(.84, .62, "copa.raiz -26 copa.meio 12 copa.ponta 98 aba.gira 5 corpo.x .04", "vai", 2)
    k(1.26, .62, "estrela.x 1.02 estrela.z 1.20 estrela.gira 22", "vai", 0)
    k(1.38, .62, "copa.raiz 6 copa.meio 30 copa.ponta 102 aba.gira -5 corpo.x -.04", "vai", 2)
    k(1.80, .48, "estrela.x .60 estrela.z 1.10 estrela.gira 0", "vai", 0)
    # recua devagar, bote rapido, passa do ponto e volta num arco so
    k(1.92, .50, "copa.raiz -50 copa.meio -4 copa.ponta 124 aba.sorri -.5 aba.gira 4 corpo.gira -7", "vai", 1)
    k(2.42, .17, "copa.raiz 36 copa.meio 42 copa.ponta 14 copa.longo -.12 corpo.gira 5 aba.gira -7", "entra", .5)
    k(2.24, .32, "estrela.z 1.86 estrela.x .34 estrela.gira 90", "sai", 0)
    k(2.59, .22, "copa.raiz 44 copa.meio 58 copa.ponta 34", "sai", 1)
    k(2.76, .46, "copa.fio 0 copa.reta 0 copa.bolo 0 copa.raiz 0 copa.meio 0 copa.ponta 0 copa.largo 1 copa.longo 0 aba.gira 0 aba.sorri 0 aba.s 1 corpo.gira 0 corpo.x 0 corpo.estica 0", "vai", 1.5)
    k(2.62, .40, "estrela.x .84", "vai", 0)
    k(2.78, .48, "estrela.z 0 estrela.gira 0", "vai", 0)
    k(2.94, .38, "estrela.x 0", "vai", 0)
    A.fim(3.1, 12)
    return A


def poca():
    """Derrete num movimento so, a cauda sai da poca, pega a estrela e ele brota com ela espetada na ponta."""
    A, k = novo(3.7)
    k(0, .30, "corpo.estica .10 aba.sorri -.6 copa.ponta -16 copa.meio -4")
    k(.22, .62, "corpo.estica -.36 copa.meio 42 copa.ponta 66 copa.gira 13 copa.largo 1.12 aba.s 1.12 aba.sorri -1.0", "vai", 1.5)
    k(.70, .40, "copa.longo -.93 copa.fio -.5 copa.largo .8 copa.z -.40 copa.gira 0 corpo.estica 0 aba.poca 1 aba.sorri 0 aba.s 1.14 copa.meio 0 copa.ponta 30", "entra", 0)
    k(1.03, .07, "copa.some 1 copa.largo 1", "lin", 0)
    k(1.10, .40, "aba.s 1", "vai", 0)
    k(.20, .44, "estrela.x .40 estrela.z .14", "vai", 0)
    k(.72, .60, "estrela.x -.20 estrela.z .70 estrela.gira 16", "vai", 0)
    # a cauda sobe procurando; a estrela chega por cima
    k(1.06, .54, "copa.longo .25 copa.fio .45 copa.reta .75 copa.raiz -12 copa.meio -8 copa.ponta -36", "vai", .5)
    k(1.48, .52, "copa.raiz 4 copa.meio 12 copa.ponta 44", "vai", 1)
    k(1.16, .70, "estrela.x -.98 estrela.z 1.12 estrela.gira -10", "vai", 0)
    k(1.82, .36, "copa.longo .32 copa.fio .42 copa.reta .95 copa.raiz 0 copa.meio 0 copa.ponta 0", "vai", .5)
    k(2.00, .30, "estrela.z .62 estrela.gira 0", "vai", 0)
    k(2.24, .10, "estrela.presa 1", "vai", 0)
    k(2.36, .34, "copa.longo -.93 copa.fio -.5 estrela.s .02", "entra", 0)
    k(2.62, .22, "aba.s .88", "vai", 0)
    # brota
    k(2.70, .08, "copa.some 0", "lin", 0)
    k(2.76, .34, "copa.longo 0 copa.fio 0 copa.z 0 copa.reta .45 aba.poca 0 aba.s .95 corpo.estica .20 corpo.z .26 estrela.s 1.1", "sai", 0)
    k(3.08, .18, "corpo.z 0", "entra", 0)
    k(3.24, .12, "corpo.estica -.20 aba.s 1.08", "sai", 0)
    k(2.90, .10, "estrela.x .42 estrela.z .62", "vai", 0)
    k(3.08, .24, "estrela.presa 0 estrela.s 1", "vai", 0)
    k(3.26, .36, "estrela.x 0 estrela.z 0", "vai", 0)
    A.fim(3.34, 20)
    return A


def golpe():
    """A aba vira aro, a copa toma distancia e atravessa num bote; volta por cima e se encaixa. Unico com perspectiva inteira."""
    A, k = novo(2.6)
    k(0, .38, "corpo.gira -14 corpo.x -.20 corpo.estica -.26 copa.ponta 60 copa.meio 16 aba.sorri -.7")
    k(.04, .60, "estrela.x -.20 estrela.z 1.74 estrela.s 1.12 estrela.gira 90", "vai", 0)
    k(.32, .42, "corpo.gira 0 corpo.x 0 corpo.estica 0 aba.sorri 0 aba.anel 1 aba.s 1.10 aba.x .72 aba.z .74", "vai", 0)
    k(.34, .46, "copa.x -1.20 copa.z .30 copa.y -2.6 copa.gira -26 copa.raiz -16 copa.meio -20 copa.ponta -30 copa.fio .3 copa.largo 1.05", "vai", .5)
    k(.80, .20, "copa.x -.26 copa.z .98 copa.y 1.7 copa.gira 112 copa.tomba 34 copa.raiz 0 copa.meio 0 copa.ponta 0 copa.reta .9 copa.longo .02 copa.largo .84 copa.fio 0 copa.risco .7", "entra", 0)
    k(1.00, .14, "copa.longo -.12 copa.largo 1.06 copa.ponta 40 aba.s 1.30", "sai", 0)
    k(.86, .44, "estrela.x 1.12 estrela.z 1.44 estrela.gira 220", "vai", 0)
    # recolhe por cima; a aba desce e espera
    k(1.14, .60, "copa.x 0 copa.y 0 copa.gira 0 copa.tomba 0 copa.reta 0 copa.longo 0 copa.largo .96 copa.ponta -24 copa.risco 1", "vai", 0)
    k(1.14, .34, "copa.z 1.45", "vai", 0)
    k(1.48, .32, "copa.z -.02", "entra", 0)
    k(1.12, .50, "aba.anel 0 aba.x 0 aba.z 0 aba.s 1", "vai", 0)
    k(1.80, .13, "corpo.estica -.28 copa.ponta 44 copa.largo 1 aba.s 1.10", "sai", 1)
    k(1.50, .60, "estrela.z .02 estrela.s 1 estrela.gira 360", "vai", 0)
    k(1.72, .50, "estrela.x 0", "vai", 0)
    A.volta(2.12, "estrela.gira", 360)
    k(1.94, .32, "corpo.estica 0 aba.s 1 corpo.gira -7 aba.sorri .7 copa.ponta -14", "vai", 1)
    A.fim(2.22, 20)
    return A


def golpe_lanca():
    """Candidato 1: recua, a copa endireita feito lanca e a aba vira a guarda; investe de ponta, bate e volta de pe."""
    A, k = novo(2.4)
    k(0, .48, "corpo.gira -24 corpo.x -.36 corpo.estica -.24 copa.ponta 26 copa.meio 8 aba.sorri -.6", "vai", 1)
    k(.40, .22, "copa.reta .95 copa.ponta 0 copa.meio 0 copa.longo .12 copa.largo .82", "vai", 0)
    k(.48, .20, "corpo.gira 74 corpo.x -.60 corpo.z .42 corpo.y .8 corpo.estica .10 aba.sorri .3", "entra", 0)
    k(0, .16, "estrela.x .32", "vai", 0)
    k(.02, .32, "estrela.z 1.75", "vai", 0)
    k(.14, .40, "estrela.x -2.55 estrela.gira -90", "vai", 0)
    k(.36, .24, "estrela.z 1.20", "vai", 0)
    # a ponta bate: a lanca encurta, segura um instante e e empurrada para tras
    k(.68, .08, "copa.longo -.30 copa.largo 1.14 corpo.x -.40", "sai", 0)
    A.treme(.74, .88, "corpo.x", .02, 18, -1)
    k(.86, .28, "copa.longo .06 copa.largo .96 corpo.x -.56 corpo.z .52", "vai", 0)
    k(.92, .56, "corpo.gira -10 corpo.y 0", "vai", 0)
    k(1.02, .46, "copa.reta 0 copa.longo 0 copa.largo 1 copa.ponta -26 copa.meio -6 corpo.estica 0 aba.sorri 0", "vai", 1)
    k(1.12, .34, "corpo.z 0", "entra", 0)
    k(1.46, .13, "corpo.estica -.22 copa.ponta 34 copa.meio 8 aba.s 1.08", "sai", 1)
    k(1.16, .30, "estrela.z 1.75", "vai", 0)
    k(1.24, .54, "estrela.x .34 estrela.gira 0", "vai", 0)
    k(1.52, .46, "estrela.z 0", "vai", 0)
    k(1.78, .30, "estrela.x 0", "vai", 0)
    k(1.58, .34, "corpo.estica .03 corpo.gira 0 corpo.x 0 aba.s 1 copa.ponta -8 copa.meio 0", "vai", 1)
    A.fim(1.92, 24)
    return A


def golpe_chicote():
    """Candidato 2: a cauda se arma la atras, estala para a frente feito chicote, e o tranco levanta o chapeu."""
    A, k = novo(2.6)
    k(0, .20, "corpo.estica -.14 copa.ponta 20")
    k(.14, .54, "copa.reta .92 copa.fio .54 copa.largo .84 copa.raiz -22 copa.meio -30 copa.ponta -40 corpo.gira -8 corpo.estica .08 corpo.x .22 aba.sorri -.5", "vai", 1.5)
    k(0, .40, "estrela.x .98", "vai", 0)
    k(.04, .54, "estrela.z 1.90 estrela.gira 90", "vai", 0)
    k(.72, .19, "copa.raiz 52 copa.meio 58 copa.ponta 22 corpo.gira 9 corpo.x -.30 corpo.estica -.06", "entra", .4)
    # bate: a aba levanta do outro lado e o corpo pula com o tranco
    k(.92, .10, "corpo.estica -.24 aba.s 1.10 aba.sorri .4", "sai", 0)
    k(.98, .20, "corpo.z .20 corpo.gira 15 corpo.estica .04", "sai", 0)
    k(1.18, .20, "corpo.z 0 corpo.gira 4", "entra", 0)
    k(1.38, .12, "corpo.estica -.12", "sai", 0)
    k(1.44, .62, "copa.reta 0 copa.fio 0 copa.largo 1 copa.raiz 0 copa.meio 0 copa.ponta -12 corpo.gira -4 corpo.x 0 corpo.estica .02 aba.s 1 aba.sorri .3", "vai", 1.5)
    k(1.46, .60, "estrela.z 0 estrela.gira 360", "vai", 0)
    k(1.84, .40, "estrela.x 0", "vai", 0)
    A.volta(2.10, "estrela.gira", 360)
    A.fim(2.06, 26)
    return A


def golpe_estrela():
    """Candidato 3: a cauda pega a estrela, arma la atras e a arremessa em quem ve; ela bate e volta sozinha."""
    A, k = novo(2.7)
    k(0, .26, "copa.raiz 10 copa.meio 4 copa.ponta 14 corpo.estica -.10", "vai", 1)
    k(.12, .14, "estrela.presa 1", "vai", 0)
    k(.26, .50, "copa.reta .55 copa.fio .62 copa.raiz -34 copa.meio -34 copa.ponta -44 corpo.gira -14 corpo.x -.12 corpo.estica -.18 aba.sorri -.6", "vai", 1.5)
    k(.30, .10, "estrela.x -.60 estrela.z 2.10", "lin", 0)
    k(.78, .20, "copa.raiz 30 copa.meio 40 copa.ponta 40 corpo.gira 12 corpo.x -.16 corpo.estica .10 aba.sorri .4", "entra", .5)
    k(.917, .034, "estrela.presa 0", "lin", 0)
    k(.93, .20, "estrela.x -.80 estrela.z .50 estrela.y 4.4 estrela.s 2.1 estrela.gira 250", "lin", 0)
    k(1.13, .10, "estrela.s 2.9 corpo.estica -.10", "sai", 0)
    # volta num arco por cima enquanto o chapeu se recompoe
    k(1.22, .66, "estrela.y 0 estrela.s 1 estrela.gira 720", "vai", 0)
    k(1.22, .36, "estrela.z 1.40 estrela.x -.10", "vai", 0)
    k(1.44, .34, "estrela.x .56", "vai", 0)
    k(1.54, .44, "estrela.z 0", "vai", 0)
    k(1.80, .36, "estrela.x 0", "vai", 0)
    A.volta(2.0, "estrela.gira", 720)
    k(1.06, .24, "copa.raiz 34 copa.meio 42 copa.ponta 30", "sai", 1)
    k(1.30, .60, "copa.reta 0 copa.fio 0 copa.raiz 0 copa.meio 0 copa.ponta -10 corpo.gira -5 corpo.x 0 corpo.estica .03 aba.sorri .5", "vai", 1.5)
    A.fim(2.0, 30)
    return A


# as batidas da Motion Lens que ficam em cada gesto: quadro, quanto sobra na altura (None = o que ela mediu), eixo em pe
BATE = {"pula": {23: None}, "ri": {}, "susto": {}, "olho": {}, "serpente": {}, "poca": {}, "golpe": {53: None, 61: .80}, "golpe_lanca": {35: None, 42: .85}, "golpe_chicote": {48: None, 55: .86}, "golpe_estrela": {53: None, 60: .88}}
SOLTAS = {}

CENAS = {f.__name__: f for f in (pula, ri, susto, olho, serpente, poca, golpe, golpe_lanca, golpe_chicote, golpe_estrela)}


def grava(arm, *nomes):
    for n in nomes or CENAS:
        A = CENAS[n]()
        A.grava(arm, "mv_" + n)
        fora = {c: round(v, 3) for c, v in A.alvo.items() if abs(v - ato.PADRAO.get(c, 0.0)) > 1e-6}
        print(n, A.N - 1, "fora do icone no fim: %s" % fora if fora else "")
    return bpy.context.scene


def monta(arm, nome):
    """Grava a atuacao, soma o squash e stretch da Motion Lens e amarra a estrela por cima."""
    import lente
    lente.limpa(arm)
    grava(arm, nome)
    A = CENAS[nome]()
    leva = lambda q: round(A.quando((q - 1) / 60) * 60) + 1
    lente.squash(arm, nome, {leva(q): v for q, v in BATE[nome].items()}, [{**b, "quadro": leva(b["quadro"])} for b in SOLTAS.get(nome, ())])
    A.amarra(arm, bpy.data.actions["mv_" + nome])
    return usa(arm, nome)


def usa(arm, nome):
    a = bpy.data.actions["mv_" + nome]
    arm.animation_data.action = a
    arm.animation_data.action_slot = a.slots[0]
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, int(a.frame_range[1])
    return sc.frame_end


def filma(*nomes):
    """Filma cada atuacao em %TEMP%/mago_volume/mv_<nome>; no maximo uns 270 quadros por chamada do Blender MCP."""
    import ensaio
    import lente
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE" and "Copa" in o.data.bones)
    for n in nomes:
        ensaio.filma(1, monta(arm, n), "mv_" + n)
    lente.limpa(arm)
