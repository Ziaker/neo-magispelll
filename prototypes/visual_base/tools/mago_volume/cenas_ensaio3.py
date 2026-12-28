"""As sete atuacoes do segundo estudo. Tempos em quadros de 60 por segundo: k(quadro, duracao, poses, jeito, atraso)."""
import sys

import bpy

import ato

TITULO = {"pula": "Pula", "ri": "Gargalha", "susto": "Susto", "olho": "Vira olho", "serpente": "Vira serpente", "poca": "Derrete", "golpe": "Golpe"}
PAR = {"pula": "throw_low", "ri": "laugh", "susto": "react", "olho": "magic_q", "serpente": "magic_k", "poca": "hurt", "golpe": "attack"}


# onde a pose segura para dar tempo de ler, e por quantos quadros. O Anjo fica quase parado em mais da metade de cada gesto
PAUSA = {"pula": {14: 8, 87: 8, 114: 10, 138: 18}, "ri": {16: 8, 32: 6, 120: 22, 130: 5, 152: 10, 166: 12},
         "susto": {15: 14, 45: 14, 57: 4, 69: 12, 86: 5, 111: 14}, "olho": {47: 8, 69: 14, 83: 5, 91: 10, 134: 6, 145: 16},
         "serpente": {33: 6, 91: 8, 108: 8, 142: 16}, "poca": {12: 4, 23: 8, 38: 6, 57: 6, 111: 6, 131: 8, 148: 8, 170: 0},
         "golpe": {11: 8, 26: 10, 38: 10, 61: 10, 83: 5, 114: 6, 141: 14}}


def novo(quadros):
    A = ato.Ato(quadros / 60, pausas=PAUSA[sys._getframe(1).f_code.co_name])
    return A, lambda q, n, txt, jeito="vai", atraso=1: A.p(q / 60, n, txt, jeito, atraso)


def pula():
    """Exibido: pula de ponta-cabeca na propria cauda, com a estrela na bandeja, ate a cauda cansar."""
    A, k = novo(156)
    k(0, 6, "corpo.estica -.38 corpo.gira -16 corpo.x -.10 copa.ponta 46 copa.meio 14 aba.sorri .8 aba.s 1.08", "sai")
    k(3, 9, "estrela.z 1.0 estrela.x -1.15 estrela.gira -60", "vai", 0)
    A.treme(8 / 60, 15 / 60, "corpo.x", .012)
    k(15, 4, "corpo.estica .28 corpo.gira 10 copa.ponta -40 copa.meio -14 copa.reta .5 aba.sorri -.7 aba.s .86", "sai4")
    k(16, 13, "corpo.z 1.20 corpo.x -.42", "sai", 0)
    k(14, 9, "estrela.x -1.5 estrela.z 2.55 estrela.gira 200", "sai", 0)
    k(26, 9, "estrela.x -.82", "vai", 0)
    k(20, 14, "corpo.gira 180 corpo.eixo 1", "vai", 0)
    k(24, 10, "corpo.estica 0 copa.raiz -29 copa.meio 16 copa.ponta -21 copa.fio .15 aba.sorri -1.1 aba.s 1.05")
    k(31, 4, "estrela.bandeja 1", "vai", 0)
    k(92, 4, "estrela.bandeja 0", "vai", 0)
    k(31, 7, "corpo.z .20 corpo.x 0", "entra", 0)
    # tres quiques na ponta: baixo e reto; torto; alto demais
    k(38, 2, "copa.longo -.48 copa.largo 1.22 corpo.z -.16", "sai", 0)
    k(36, 8, "estrela.x -.86 estrela.z 1.26", "entra", 0)
    k(43, 7, "copa.longo .10 copa.largo .94 corpo.z .62", "sai", 0)
    k(45, 8, "estrela.z 1.9 estrela.gira 260", "sai", 0)
    k(50, 6, "corpo.z .20 corpo.gira 168", "entra", 0)
    k(56, 2, "copa.longo -.50 copa.largo 1.24 corpo.z -.18 corpo.x -.12", "sai", 0)
    k(53, 6, "estrela.z 1.24 estrela.x -1.0", "entra", 0)
    k(60, 8, "copa.longo .14 copa.largo .92 corpo.z .95 corpo.gira 196", "sai", 0)
    k(62, 9, "estrela.z 2.2 estrela.x -.74 estrela.gira 440", "sai", 0)
    k(68, 7, "corpo.z .20 corpo.x .10", "entra", 0)
    k(75, 2, "copa.longo -.56 copa.largo 1.30 corpo.z -.22", "sai", 0)
    k(71, 6, "estrela.z 1.22", "entra", 0)
    k(80, 9, "copa.longo .20 copa.largo .88 corpo.z 1.45 corpo.gira 178 corpo.x 0", "sai4", 0)
    k(82, 11, "estrela.z 2.66 estrela.x -.5 estrela.gira 560", "sai", 0)
    # la em cima a cauda cansa: amolece, e ele percebe
    k(90, 5, "copa.reta 1 copa.fio .55 copa.raiz 0 copa.meio 0 copa.ponta 0 copa.longo 0 copa.largo .92 copa.onda 1.15 aba.sorri -.3 aba.s .84", "sai", 0)
    k(88, 14, "copa.fase 420", "vai", 0)
    k(100, 9, "corpo.gira 372 corpo.z 0", "entra4", 0)
    k(103, 4, "aba.sorri 0 aba.s .9 copa.fio .3 copa.reta 0 copa.onda 0 copa.meio -20 copa.ponta -60", "vai", .5)
    k(109, 2, "corpo.estica -.50 aba.s 1.24 corpo.z -.10", "sai", 0)
    k(112, 7, "copa.fio 0 copa.meio 26 copa.ponta 62", "vai")
    k(115, 6, "corpo.estica .08 corpo.z .03 aba.s .98", "vai", 0)
    k(121, 6, "corpo.estica 0 corpo.z 0 aba.s 1", "vai", 0)
    k(100, 9, "estrela.x .34", "vai", 0)
    k(106, 14, "estrela.z .55 estrela.gira 720", "entra", 0)
    A.volta(130 / 60, "estrela.gira", 720)
    A.volta(123 / 60, "corpo.gira", 360)
    # reverencia, como se fosse o combinado
    k(124, 6, "corpo.gira 24 copa.raiz 8 copa.meio 18 copa.ponta 40 aba.sorri 1.1 corpo.x -.08", "passa")
    k(124, 8, "estrela.x .40 estrela.z .10", "vai", 0)
    A.fim(141 / 60, 8)
    return A


def ri():
    """Ri tanto que perde a copa; a boca segue rindo sozinha, ate notar o vazio em cima dela."""
    A, k = novo(180)
    k(2, 6, "copa.raiz 22 copa.meio -14 copa.ponta -54 copa.fio .35 corpo.gira 5 aba.sorri .9 aba.gira -6", "passa")
    k(0, 4, "estrela.x .66 estrela.z -.14 estrela.gira 22", "sai", 0)
    k(17, 6, "copa.raiz 0 copa.meio 10 copa.ponta 40 copa.fio 0 corpo.gira 0 aba.gira 0 corpo.estica -.30 copa.bolo .16 copa.bola .16 aba.sorri -.5 aba.s .74", "vai")
    k(18, 8, "estrela.gira 0 estrela.x .30 estrela.z .06")
    A.treme(23 / 60, 34 / 60, "corpo.x", .022, 19, 1)
    boca = lambda s, a: "aba.boca 1 aba.sorri 0 aba.s %.2f %s" % (s, a)
    k(34, 4, boca(1.12, "corpo.estica .16 copa.bolo 0 corpo.z .42 copa.gira -24 copa.ponta -46 copa.meio -10 corpo.gira -5 copa.z .06"), "sai4", .7)
    k(36, 6, "estrela.z .34 estrela.x .16 estrela.gira -20", "sai")
    k(45, 4, "aba.boca .30 aba.riso .3 corpo.z .06 corpo.estica -.18 copa.gira 6 copa.ponta 30 copa.meio 10 copa.x -.10 copa.z 0", "entra", .5)
    k(50, 5, boca(1.16, "aba.riso 0 corpo.z .46 corpo.estica .14 copa.gira 20 copa.ponta -30 corpo.gira 7 corpo.x .10 copa.x -.24 copa.z .10"), "sai4", .7)
    k(59, 4, "aba.boca .25 aba.riso .35 corpo.z .04 corpo.estica -.20 copa.gira -14 copa.ponta 34 copa.x -.40 copa.z 0", "entra", .5)
    k(63, 4, boca(1.22, "aba.riso 0 corpo.z .40 corpo.estica .12 copa.gira -30 copa.ponta -40 corpo.gira -8 corpo.x -.06 copa.x -.66 copa.z .16"), "sai4", .7)
    k(47, 5, "estrela.z .30 estrela.x .84 estrela.gira 18", "vai", 0)
    k(63, 7, "estrela.z .42 estrela.x .60 estrela.gira -10", "sai", 0)
    # a copa escorrega e cai em pe, ao lado; a boca nao nota
    k(72, 9, "copa.x -1.20 copa.z -.40 copa.gira 0 copa.ponta 40 copa.meio 0", "entra", 0)
    k(72, 6, "corpo.z .02 corpo.gira 0 corpo.x 0 corpo.estica 0 aba.x .68 aba.boca .3 aba.riso .4", "vai", 0)
    k(81, 2, "copa.longo -.26 copa.largo 1.2", "sai", 0)
    k(84, 7, "copa.longo 0 copa.largo 1 copa.ponta 0", "mola", 0)
    for q, h in ((79, .34), (91, .26), (101, .18)):
        k(q, 4, "aba.boca 1 aba.riso 0 aba.z %.2f aba.gira %d" % (h, -10 if q == 91 else 9), "sai4", 0)
        k(q + 6, 4, "aba.boca .3 aba.riso .4 aba.z 0 aba.gira 0", "entra", 0)
    k(92, 10, "estrela.x -.42 estrela.z .66 estrela.gira 26", "vai", 0)
    k(104, 3, "estrela.gira -26", "vai", 0)
    # silencio: um o pequenino
    k(111, 4, "aba.boca 0 aba.riso 0 aba.anel 1 aba.s .30 aba.z .10", "sai4", 0)
    k(113, 6, "estrela.z .82 estrela.gira 0", "vai", 0)
    # a cauda da a volta, fisga a boca e puxa
    k(121, 6, "copa.fio 1.25 copa.raiz 30 copa.meio 48 copa.ponta 2", "vai", .5)
    k(131, 5, "aba.x -1.20 aba.z -.40 aba.anel 0 aba.s 1 copa.fio .2 copa.raiz -6 copa.meio -14 copa.ponta -40", "entra", 0)
    k(136, 8, "copa.x 0 copa.z 0 aba.x 0 aba.z 0", "vai", 0)
    k(136, 4, "corpo.z .42", "sai", 0)
    k(140, 4, "corpo.z -.04", "entra", 0)
    k(144, 2, "corpo.estica -.30 copa.raiz 0 copa.meio 0 copa.ponta 30 copa.gira 9", "sai", 0)
    k(148, 4, "corpo.estica 0 corpo.z 0", "vai", 0)
    k(138, 10, "estrela.x .38 estrela.z .14", "vai", 0)
    # escapa mais um, e a cauda tampa a boca
    k(153, 3, "aba.boca 1 corpo.z .34 copa.gira -16 copa.ponta -30", "sai4", 0)
    k(158, 4, "aba.boca .55 aba.riso .2 corpo.z .10 copa.gira 4 copa.fio .66 copa.raiz 18 copa.meio 72 copa.ponta 4", "vai", .3)
    k(154, 5, "estrela.x .46 estrela.z .34 estrela.gira 16", "sai", 0)
    A.treme(162 / 60, 170 / 60, "corpo.z", .03, 14, -1)
    A.fim(168 / 60, 7, "vai")
    return A


def susto():
    """Explode de susto, se enterra e poe a cauda de periscopio; a estrela aparece por tras e da outro susto."""
    A, k = novo(138)
    k(0, 3, "corpo.estica -.44 aba.s 1.16 copa.ponta 34 corpo.z -.04", "sai", .3)
    k(5, 5, "corpo.estica .10 corpo.z .06 copa.z .92 copa.reta .85 copa.longo .06 copa.largo .80 copa.ponta 0 aba.anel 1 aba.s .66 aba.z -.10", "sai4", .4)
    k(6, 7, "estrela.x .62 estrela.z 1.30 estrela.gira 120", "sai4", 0)
    k(10, 7, "aba.s .54 copa.z .80 copa.longo 0 copa.largo .85", "vai", 0)
    A.treme(9 / 60, 26 / 60, "copa.x", .035, 20, -1)
    k(16, 5, "estrela.x -.10 estrela.z .95 estrela.gira 60", "vai", 0)
    k(21, 6, "estrela.x -.95 estrela.z -.64 estrela.y -1.3 estrela.s .55 estrela.gira 0", "entra", 0)
    k(25, 6, "copa.z -.10 copa.longo -.30 copa.largo 1.24 copa.reta 0 aba.anel 0 aba.s 1.10 aba.z 0", "entra4", 0)
    k(31, 2, "corpo.estica -.34 corpo.z -.04 copa.ponta 66 copa.meio 20", "sai", 0)
    k(35, 6, "corpo.estica -.10", "vai", 0)
    A.treme(36 / 60, 46 / 60, "corpo.x", .014, 18, -1)
    # periscopio
    k(46, 9, "copa.reta .95 copa.fio 1.25 copa.longo -.12 copa.largo 1.10 copa.ponta 0 copa.meio 0", "vai4", .4)
    k(58, 3, "copa.ponta -128 copa.meio -8", "sai4", 0)
    k(70, 3, "copa.ponta 128 copa.meio 8", "sai4", 0)
    k(74, 8, "estrela.x -2.0 estrela.z .06 estrela.s 1 estrela.gira -14", "vai", 0)
    k(82, 1, "estrela.y .3", "lin", 0)
    k(84, 3, "estrela.x -1.72 estrela.gira 12", "entra", 0)
    # segundo susto, de lado
    k(87, 4, "corpo.x .46 corpo.z .42 corpo.gira 14 corpo.estica .14 copa.longo 0 copa.largo .92 copa.reta .3 copa.fio .1 copa.ponta -120 copa.meio -30 aba.anel 1 aba.s .36", "sai4", 0)
    k(87, 5, "estrela.x -2.0", "sai", 0)
    k(93, 5, "corpo.z 0 corpo.gira 0", "entra", 0)
    k(98, 2, "corpo.estica -.26 copa.largo 1 copa.reta 0 copa.fio 0 copa.ponta 46 copa.meio 10", "sai", .5)
    k(103, 5, "corpo.estica 0 aba.anel 0 aba.s 1 aba.sorri -.7 copa.ponta 0 copa.meio -34 copa.raiz -14", "vai", .5)
    # e so a estrela: peteleco, e faz de conta que nada houve
    k(112, 3, "copa.meio -58 copa.ponta -50 copa.fio .5 corpo.gira -5", "entra", 0)
    k(114, 9, "estrela.x -1.3 estrela.z 1.8 estrela.gira 300", "sai", 0)
    k(117, 7, "copa.meio 0 copa.raiz 0 copa.ponta 0 copa.fio 0 corpo.gira 0 corpo.x 0 aba.sorri .5", "vai", .5)
    k(120, 7, "estrela.x .42 estrela.z .95 estrela.gira 360", "vai", 0)
    k(126, 5, "estrela.z 0", "entra", 0)
    k(128, 6, "estrela.x 0", "vai", 0)
    A.volta(131 / 60, "estrela.gira", 360)
    A.fim(130 / 60, 5)
    return A


def olho():
    """A cauda poe a estrela de pupila; o olho desconfia, varre, e a pupila escapa."""
    A, k = novo(168)
    k(0, 6, "copa.fio .30 copa.raiz 20 copa.meio 6 copa.ponta 20 corpo.gira 4", "vai", .4)
    k(6, 4, "estrela.presa 1", "vai", 0)
    k(11, 4, "copa.raiz -4 copa.meio -10 copa.ponta -40", "sai", .5)
    k(17, 6, "copa.fio .68 copa.raiz 20 copa.meio 76 copa.ponta 6 corpo.gira 0 corpo.estica -.10 aba.boca .5 corpo.z .16", "vai", .3)
    k(25, 2, "estrela.presa 0 estrela.x -1 estrela.z -.86 estrela.s .5 estrela.y .1", "lin", 0)
    k(26, 5, "copa.fio 0 copa.raiz 0 copa.meio 0 copa.ponta 20 aba.boca 0 corpo.estica -.24 corpo.z 0", "entra", 0)
    # abre de estalo
    k(35, 5, "aba.lente 1 aba.s 1.24 aba.z .16 corpo.estica 0 copa.z .98 copa.longo -.42 copa.largo 1.10 copa.ponta -20 estrela.s 1.9 estrela.z -.76", "sai4", 0)
    k(40, 6, "aba.s 1.08 copa.z .86 estrela.s 1.6 copa.ponta 0", "vai", 0)
    # desconfia para a esquerda: primeiro a pupila, depois o olho, depois a sobrancelha
    k(48, 4, "estrela.x -1.60 estrela.gira -12", "sai4", 0)
    k(52, 5, "aba.x -.26 aba.gira -4 estrela.z -.88 estrela.s 1.2", "sai", 0)
    k(55, 6, "copa.x -.22 copa.gira -15 copa.z .62 aba.palp .55", "vai", 0)
    # varre para a direita, por baixo, e passa do ponto
    k(70, 8, "estrela.x -.42 estrela.gira 14", "vai4", 0)
    k(70, 4, "estrela.z -.96 estrela.s 1.6", "vai", 0)
    k(74, 4, "estrela.z -.74", "vai", 0)
    k(74, 6, "aba.x .24 aba.gira 4 aba.palp 0", "sai", 0)
    k(77, 6, "copa.x .20 copa.gira 13 copa.z .90", "vai", 0)
    k(84, 5, "estrela.x .72 estrela.z -.46 estrela.s 1.15 estrela.gira 60", "sai4", 0)
    # o olho vazio, cego
    k(92, 4, "copa.z 1.22 copa.gira 0 copa.x 0 copa.ponta -40 aba.s 1.16 aba.x 0 aba.gira 0", "passa", 0)
    k(99, 5, "aba.x -.26 aba.gira -6 copa.gira -10", "vai", 0)
    k(108, 5, "aba.x .16 aba.gira 5 copa.gira 10", "vai", 0)
    k(97, 5, "estrela.gira 24", "vai", 0)
    k(106, 5, "estrela.gira -16", "vai", 0)
    # a cauda bate na estrela e a devolve
    k(111, 6, "copa.fio 1.30 copa.raiz 66 copa.meio -4 copa.ponta -14 copa.z .80 copa.x .30", "vai", .3)
    k(116, 3, "estrela.presa 1", "entra", 0)
    k(121, 5, "copa.meio 84 copa.ponta 46 copa.fio 1.1 copa.raiz 30", "entra", .3)
    k(125, 2, "estrela.presa 0", "lin", 0)
    k(121, 4, "estrela.x -.80 estrela.z -.60", "lin", 0)
    k(126, 5, "estrela.x -1 estrela.z -.72 estrela.gira 0 estrela.s 1.5", "mola", 0)
    k(127, 6, "copa.fio 0 copa.raiz 0 copa.meio 0 copa.ponta 0 copa.gira 0 copa.x 0 aba.x 0 aba.gira 0 aba.s 1", "vai", .4)
    # encara quem ve
    k(135, 4, "aba.s 1.34 estrela.s .85 copa.z 1.28 copa.ponta -30", "sai4", 0)
    # fecha de uma vez, vira boca e cospe
    k(146, 4, "aba.lente 0 aba.s 1.1 aba.z 0 copa.z -.06 copa.longo 0 copa.largo 1 copa.ponta 30 estrela.s .4", "entra", 0)
    k(150, 2, "corpo.estica -.30 aba.s 1.12", "sai", 0)
    k(153, 3, "aba.boca .9 corpo.estica .12 corpo.z .22 copa.gira -10 aba.s 1 copa.z 0", "sai4", 0)
    k(153, 9, "estrela.x 0 estrela.z 0 estrela.s 1 estrela.gira 360 estrela.y 0", "sai", 0)
    A.volta(163 / 60, "estrela.gira", 360)
    A.fim(159 / 60, 6)
    return A


def serpente():
    """A estrela encanta a cobra; provocada, ela da o bote, erra e morde a propria aba."""
    A, k = novo(180)
    k(0, 4, "copa.ponta -50 copa.meio -6", "sai", 0)
    k(6, 4, "copa.ponta -14", "vai", 0)
    k(11, 4, "copa.ponta -70 copa.meio -16", "sai", 0)
    k(16, 9, "copa.reta .92 copa.fio .62 copa.longo .06 copa.largo .66 copa.raiz -10 copa.meio 26 copa.ponta 104 copa.bolo .85 copa.bola .88 aba.s .90 aba.sorri .55 corpo.estica .04", "vai4")
    k(20, 9, "estrela.x .50 estrela.z 1.12", "vai", 0)
    # a flauta: a estrela vai e vem, a cobra copia atrasada
    k(34, 11, "estrela.x .22 estrela.z 1.36 estrela.gira -24", "vai", 0)
    k(39, 12, "copa.raiz -24 copa.meio 14 copa.ponta 96 aba.gira 5", "vai", 1.4)
    k(48, 11, "estrela.x .92 estrela.z 1.22 estrela.gira 24", "vai", 0)
    k(53, 12, "copa.raiz 6 copa.meio 30 copa.ponta 104 aba.gira -5", "vai", 1.4)
    k(62, 11, "estrela.x .62 estrela.z 1.30 estrela.gira -16", "vai", 0)
    k(67, 12, "copa.raiz -18 copa.meio 10 copa.ponta 112 copa.longo -.04 aba.gira 4", "vai", 1.4)
    # peteleco no focinho
    k(78, 4, "estrela.x .34 estrela.z 1.02 estrela.gira 30", "vai", 0)
    k(83, 2, "estrela.x .02 estrela.z 1.08", "entra", 0)
    k(85, 3, "copa.raiz -30 copa.meio -16 copa.ponta 40 aba.gira -7", "sai4", 0)
    k(86, 8, "estrela.x .50 estrela.z .46 estrela.gira 0", "sai", 0)
    # arma o bote
    k(92, 8, "copa.raiz -52 copa.meio -6 copa.ponta 128 copa.longo 0 copa.fio .60 aba.sorri -.6 aba.s 1 corpo.gira -8", "vai", .6)
    A.treme(100 / 60, 109 / 60, "copa.raiz", 1.6, 20, 1)
    k(109, 5, "copa.raiz 36 copa.meio 44 copa.ponta 6 copa.longo -.06 copa.fio .50 corpo.gira 4", "entra", .5)
    k(106, 5, "estrela.z 1.55 estrela.x .30 estrela.gira 60", "sai4", 0)
    # erra, da a volta e morde a aba
    k(116, 5, "copa.raiz 20 copa.meio 110 copa.ponta 62 copa.fio .60 copa.longo .02 aba.x .16", "sai", .4)
    k(121, 2, "aba.gira -15 aba.sorri -1.1 aba.z .06", "sai", 0)
    k(123, 6, "copa.raiz 16 copa.meio 113", "mola", 0)
    k(126, 6, "estrela.x -.22 estrela.z 1.04 estrela.gira 0", "entra", 0)
    k(132, 6, "copa.raiz 21 estrela.z .94", "mola", 0)
    # solta: a aba bate, a copa infla de volta
    k(143, 4, "copa.raiz -8 copa.meio -20 copa.ponta -60 copa.fio .2 copa.longo 0 aba.gira 9 aba.sorri .3 aba.z 0 aba.x 0 corpo.gira 0", "sai4", .4)
    k(144, 8, "estrela.x .52 estrela.z 1.10 estrela.gira 120", "sai", 0)
    k(149, 4, "copa.fio 0 copa.reta 0 copa.bolo 0 copa.raiz 0 copa.meio 0 copa.ponta 24 copa.largo 1.18 copa.longo -.16", "sai", 0)
    k(149, 5, "aba.gira 0 aba.sorri 0", "mola", 0)
    k(154, 5, "copa.largo 1 copa.longo 0 copa.ponta 0", "mola", 0)
    k(152, 7, "estrela.z 0 estrela.gira 360", "entra", 0)
    k(156, 7, "estrela.x 0", "vai", 0)
    A.volta(164 / 60, "estrela.gira", 360)
    A.fim(168 / 60, 5)
    return A


def poca():
    """Derrete em tres trancos e some; sobra a cauda pedindo socorro, que agarra a estrela e a leva junto."""
    A, k = novo(204)
    k(0, 4, "corpo.estica .16 aba.anel 1 aba.s .34 aba.z .10 copa.reta .3 copa.ponta -20", "sai4", 0)
    k(13, 5, "corpo.estica -.06 aba.anel 0 aba.s 1 aba.z 0 aba.sorri -1.1 copa.reta 0 copa.ponta 60 copa.meio 14", "entra", .5)
    k(24, 5, "corpo.estica -.36 copa.meio 44 copa.ponta 70 copa.gira 15 copa.largo 1.12 aba.s 1.14", "entra", .5)
    k(31, 4, "corpo.estica -.27 copa.meio 34 copa.gira 8", "vai", 0)
    A.treme(29 / 60, 39 / 60, "corpo.x", .018, 18, 1)
    k(39, 6, "copa.some 1 copa.longo -.35 copa.largo 1 copa.z -.40 copa.gira 0 corpo.estica 0 aba.poca 1 aba.sorri 0 aba.s 1.16 copa.meio 0 copa.ponta 30", "entra4", 0)
    k(45, 7, "aba.s 1.0 copa.longo -.75 copa.fio -.5", "mola", 0)
    k(22, 6, "estrela.x .32", "vai", 0)
    k(42, 9, "estrela.z -.16 estrela.gira 14 estrela.x .36", "vai", 0)
    # a maozinha
    k(58, 6, "copa.longo .25 copa.fio .45 copa.reta .75 copa.raiz -14 copa.meio -8 copa.ponta 0", "sai", 0)
    for q, a in ((66, 58), (74, -50), (82, 42), (90, -26)):
        k(q, 7, "copa.ponta %d copa.meio %d" % (a, a * .3), "vai", .5)
    k(99, 9, "copa.longo -.80 copa.fio -.5 copa.ponta 20 copa.meio 0", "entra", 0)
    # a estrela vem ver
    k(98, 11, "estrela.x -.98 estrela.z .52 estrela.gira 26", "vai", 0)
    k(112, 5, "estrela.gira -26", "vai", 0)
    k(121, 6, "estrela.z -.10 estrela.gira 0", "vai", 0)
    k(127, 5, "estrela.z -.44", "vai", 0)
    k(132, 4, "aba.s 1.06", "passa", 0)
    k(135, 4, "copa.longo .30 copa.fio .40 copa.raiz 0 copa.ponta 0 copa.reta .95", "sai4", 0)
    k(134, 5, "estrela.z .30", "sai", 0)
    k(139, 2, "estrela.presa 1", "lin", 0)
    A.treme(141 / 60, 149 / 60, "copa.raiz", 3.0, 14)
    k(149, 5, "copa.longo -.85 copa.fio -.5 estrela.s .02 copa.ponta 0", "entra", 0)
    # briga la embaixo
    k(156, 4, "aba.gira 3 aba.s 1.10", "vai", 0)
    k(161, 4, "aba.gira -4 aba.s .98", "vai", 0)
    k(166, 4, "aba.gira 0 aba.s .84", "vai", 0)
    # brota inteiro, com a estrela espetada na ponta
    k(171, 5, "copa.some 0 copa.longo 0 copa.fio 0 copa.z 0 copa.reta .55 copa.raiz 0 aba.poca 0 aba.s .92 corpo.estica .26 corpo.z .34 estrela.s 1.15", "sai4", 0)
    k(177, 5, "corpo.z 0 copa.longo 0", "entra", 0)
    k(182, 2, "corpo.estica -.30 aba.s 1.12", "sai", 0)
    k(184, 3, "corpo.gira 15 corpo.estica 0 copa.reta .3 aba.s 1", "vai", 0)
    k(187, 3, "corpo.gira -12 copa.reta 0", "vai", 0)
    k(190, 3, "corpo.gira 5", "vai", 0)
    k(186, 7, "estrela.presa 0 estrela.x 0 estrela.z 0 estrela.s 1", "sai", 0)
    A.fim(193 / 60, 5)
    return A


def golpe():
    """A aba vira aro, a copa atravessa num bote; na volta entala no proprio chapeu."""
    A, k = novo(156)
    k(0, 6, "corpo.gira -20 corpo.x -.34 corpo.estica -.30 corpo.z -.06 copa.ponta 74 copa.meio 20 aba.sorri -.8", "sai")
    k(2, 7, "estrela.z .30 estrela.x .16", "sai", 0)
    k(12, 5, "corpo.gira 0 corpo.x 0 corpo.estica 0 corpo.z 0 aba.sorri 0 aba.anel 1 aba.s 1.10 aba.x .72 aba.z .74", "sai4", 0)
    k(13, 6, "copa.x -1.24 copa.z .30 copa.y -2.6 copa.gira -26 copa.raiz -16 copa.meio -20 copa.ponta -30 copa.fio .3 copa.largo 1.05", "sai4", 0)
    k(13, 7, "estrela.x -.26 estrela.z 1.46 estrela.s 1.15 estrela.gira 90", "sai", 0)
    A.treme(20 / 60, 28 / 60, "copa.x", .03, 20, 1)
    k(28, 5, "copa.x -.26 copa.z .98 copa.y 1.7 copa.gira 112 copa.tomba 34 copa.raiz 0 copa.meio 0 copa.ponta 0 copa.reta .9 copa.longo .02 copa.largo .84 copa.fio 0 copa.risco .7", "entra", 0)
    k(33, 2, "copa.longo -.16 copa.largo 1.12 copa.ponta 60 aba.s 1.42", "sai", 0)
    k(33, 7, "estrela.x .62 estrela.z 2.0 estrela.gira 300", "sai4", 0)
    # o tranco puxa de volta depressa demais: entalou
    k(39, 7, "copa.x 0 copa.z .04 copa.y 0 copa.gira 0 copa.tomba 0 copa.reta 0 copa.longo 0 copa.largo 1 copa.fio 0 copa.ponta 0 copa.risco 1", "vai", 0)
    k(39, 7, "aba.anel 0 aba.x 0 aba.z .74 aba.s .74", "vai", 0)
    k(46, 2, "corpo.estica -.22 copa.ponta 40", "sai", 0)
    k(49, 5, "corpo.estica 0 copa.ponta 0 aba.sorri -1.0", "vai", 0)
    k(50, 12, "estrela.x .44 estrela.z .60 estrela.gira 360", "vai", 0)
    # forca, uma, duas
    k(62, 4, "corpo.estica .16 aba.gira 7 copa.ponta -40", "vai", 0)
    k(67, 3, "corpo.estica -.06 aba.gira 0 copa.ponta 20", "entra", 0)
    k(73, 5, "corpo.estica .30 aba.gira -8 aba.z .62 copa.ponta -60 corpo.z .06", "vai", 0)
    A.treme(76 / 60, 84 / 60, "corpo.x", .025, 20, 1)
    k(78, 5, "estrela.x -.10 estrela.z .02", "entra", 0)
    # a estrela senta na borda, e ploc
    k(84, 3, "aba.z -.02 aba.s 1.14 aba.gira 0 aba.sorri 0", "entra", 0)
    k(85, 7, "copa.z 1.92 corpo.estica 0 corpo.z 0", "sai", 0)
    k(85, 15, "copa.gira 360", "vai", 0)
    k(84, 5, "estrela.x 1.02 estrela.z .06", "sai4", 0)
    k(93, 6, "estrela.z .80 estrela.gira 450", "vai", 0)
    k(93, 7, "copa.z -.04 aba.s 1", "entra", 0)
    k(100, 2, "corpo.estica -.34 copa.ponta 50 aba.s 1.10", "sai", 0)
    A.volta(102 / 60, "copa.gira", 360)
    k(103, 6, "corpo.estica 0 copa.z 0 aba.z 0 aba.s 1 copa.gira 9 copa.ponta 0", "passa", 0)
    k(100, 7, "estrela.z 0 estrela.gira 720", "entra", 0)
    k(105, 8, "estrela.x 0", "vai", 0)
    # ajeita a copa, e pose de quem fez de proposito
    k(115, 4, "copa.gira -6", "sai", 0)
    k(122, 6, "copa.gira 0 corpo.gira -9 aba.sorri .9 copa.ponta -26 estrela.z .20 estrela.x .08", "passa")
    A.volta(110 / 60, "estrela.gira", 720)
    A.fim(142 / 60, 8)
    return A


# as batidas da Motion Lens que ficam em cada gesto: quadro, quanto sobra na altura (None = o que ela mediu), eixo em pe
BATE = {"pula": {16: .74, 39: .80, 57: .84, 81: .84, 111: .82}, "ri": {35: .72, 50: None, 64: .62, 146: .80}, "susto": {6: .80, 33: .80, 100: .80},
        "olho": {36: .78, 153: .72}, "serpente": {116: None, 144: None}, "poca": {46: .80, 172: .62, 185: .78}, "golpe": {74: .70, 102: .80}}
SOLTAS = {"olho": [{"tipo": "contato", "quadro": 153, "eixo": [0, 0, 1], "amassa": .72, "inclina": [0, 0]}], "golpe": [{"tipo": "saida", "quadro": 74, "eixo": [0, 0, 1], "amassa": .70, "inclina": [0, 0]}]}

CENAS = {f.__name__: f for f in (pula, ri, susto, olho, serpente, poca, golpe)}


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
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    for n in nomes:
        ensaio.filma(1, monta(arm, n), "mv_" + n)
    lente.limpa(arm)
