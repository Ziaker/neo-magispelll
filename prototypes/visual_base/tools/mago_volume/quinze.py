"""Os rascunhos das ideias que ainda nao tinham desenho: a pose principal de cada gesto, com a entrada e a volta ao icone.
Os aprovados vem de cenas.py: susto, golpe_estrela (Atacar), ri (Venceu), poca (Perdeu) e olho (Numeral)."""
import bpy

import pecas


def novo(dur):
    A = pecas.Cena(dur)
    return A, lambda t, n, txt, jeito="vai", atraso=2: A.p(t, round(n * 60), txt, jeito, atraso)


def parado():
    """Boceja, a estrela entra sem querer, o caroco sobe pela copa e a ponta a cospe."""
    A, k = novo(3.4)
    k(0, .30, "corpo.estica -.08 copa.ponta 18")
    k(.18, .60, "aba.boca .8 copa.z .30 copa.gira -8 copa.ponta -34 copa.meio -8 corpo.estica .06", "vai", 1.5)
    k(.10, .60, "estrela.x -.02 estrela.z .20 estrela.gira 20", "vai", 0)
    k(.70, .36, "estrela.x -1 estrela.z -1.22 estrela.s .55 estrela.gira 160", "entra", 0)
    k(1.02, .10, "estrela.s .02", "vai", 0)
    k(1.00, .28, "aba.boca 0 copa.z 0 copa.gira 0 corpo.estica -.10 aba.sorri .3 copa.ponta 26 copa.meio 0", "vai", 1)
    k(1.10, .20, "copa.bolo 1.05", "vai", 0)
    k(1.02, .04, "copa.bola .10", "lin", 0)
    k(1.20, .84, "copa.bola .80", "vai", 0)
    k(1.24, .60, "copa.reta .55 copa.ponta -18 corpo.estica .06 corpo.gira -4 aba.sorri -.5", "vai", 1)
    k(1.96, .16, "copa.bolo 0 copa.bola .97", "entra", 0)
    k(1.30, .04, "estrela.presa 1", "lin", 0)
    k(2.02, .10, "estrela.s 1", "sai", 0)
    k(1.40, .04, "estrela.x -.30 estrela.z 1.9 estrela.gira 180", "lin", 0)
    k(2.06, .16, "estrela.presa 0", "sai", 0)
    k(2.06, .20, "copa.longo -.12 corpo.estica -.12", "sai", 1)
    k(2.20, .56, "estrela.x .30 estrela.gira 360", "vai", 0)
    k(2.44, .60, "estrela.z 0", "vai", 0)
    k(2.74, .36, "estrela.x 0", "vai", 0)
    A.volta(3.0, "estrela.gira", 360)
    A.fim(2.34, 40)
    return A


def pensando():
    """A copa afina num ponto de interrogacao, com a estrela de ponto; vira exclamacao e murcha."""
    A, k = novo(3.0)
    k(0, .28, "corpo.estica -.12 copa.ponta 22")
    k(.20, .66, "copa.z 1.02 copa.reta 1 copa.largo .40 copa.fio .35 copa.raiz 34 copa.meio -96 copa.ponta -120 corpo.estica 0 aba.s .84 aba.sorri -.3", "vai", 1)
    k(.06, .42, "estrela.z -.34 estrela.y .1", "vai", 0)
    k(.40, .46, "estrela.x -1 estrela.z -.30 estrela.gira -20", "vai", 0)
    k(.90, .50, "copa.gira 6 copa.x .05", "vai", 0)
    k(1.40, .26, "copa.raiz 0 copa.meio 0 copa.ponta 0 copa.gira 0 copa.x 0 copa.largo .52 copa.z 1.12 copa.fio 0 copa.longo .06", "sai", .5)
    k(1.44, .24, "estrela.z -.20 estrela.gira 0 estrela.s 1.15", "sai", 0)
    k(2.0, .5, "copa.z 0 copa.reta 0 copa.largo 1 copa.longo 0 aba.s 1 aba.sorri 0", "vai", 1)
    k(2.02, .36, "estrela.x .05 estrela.s 1", "vai", 0)
    A.fim(2.3, 32)
    return A




def lancar1():
    """Estilingue: a ponta agarra a carta e puxa a propria copa para tras, ate quase o chao; solta."""
    A, k = novo(2.6)
    k(0, .02, "carta.presa 1", "lin", 0)
    k(0, .26, "copa.raiz 8 copa.ponta -20 corpo.estica -.08")
    k(.20, .22, "carta.s 1", "sai", 0)
    k(.24, .76, "copa.reta .95 copa.longo -.07 copa.fio .72 copa.largo .92 copa.raiz -46 copa.meio -76 copa.ponta -16 corpo.gira 9 corpo.x 1.02 aba.sorri -.3 corpo.estica .04", "vai", 1)
    k(0, .26, "estrela.x 1.15 estrela.z .10", "vai", 0)
    A.treme(.90, 1.14, "corpo.x", .018, 16, 1)
    k(1.12, .20, "copa.raiz 24 copa.meio 26 copa.ponta 16 copa.fio .3 corpo.gira -5 corpo.x -.10", "entra", .4)
    k(1.35, .02, "carta.presa 0", "lin", 0)
    k(1.36, .36, "carta.y 3.2 carta.gira 300 carta.x .5", "lin", 0)
    k(1.36, .36, "carta.z -3.6", "entra", 0)
    k(1.74, .03, "carta.s 0", "lin", 0)
    k(1.42, .60, "copa.reta 0 copa.longo 0 copa.fio 0 copa.raiz 0 copa.meio 0 copa.ponta -10 copa.largo 1 corpo.gira 0 corpo.x 0 corpo.estica 0 aba.sorri .3", "vai", 1.5)
    k(1.40, .66, "estrela.z 0", "vai", 0)
    k(1.66, .44, "estrela.x 0", "vai", 0)
    A.fim(2.0, 30)
    return A


def lancar2():
    """Carrossel: a aba deita e gira feito disco embaixo da copa, com a carta na borda; ela sai na tangente."""
    A, k = novo(2.8)
    k(0, .26, "corpo.estica -.14 copa.ponta 24 aba.vira 0")
    k(.02, .05, "carta.roda 1 carta.onde 125", "lin", 0)
    k(.20, .56, "aba.tomba 20 aba.plana 1 aba.s 1.34 aba.z .06 copa.z .46 copa.longo -.06 corpo.estica 0", "vai", 1)
    k(.30, .24, "carta.s .9", "sai", 0)
    k(.18, 1.40, "aba.roda -1080", "vai", 0)
    k(.30, .60, "copa.gira -8 copa.ponta -20", "vai", 0)
    k(.90, .60, "copa.gira 8 copa.ponta 24", "vai", 0)
    k(.10, .60, "estrela.x .42 estrela.z 1.0", "vai", 0)
    k(1.35, .02, "carta.roda 0", "lin", 0)
    k(1.36, .36, "carta.x -.4 carta.y 3.2 carta.gira -480", "lin", 0)
    k(1.36, .36, "carta.z -3.6", "entra", 0)
    k(1.76, .03, "carta.s 0", "lin", 0)
    k(1.50, .56, "aba.tomba 0 aba.plana 0 aba.s 1 aba.z 0 copa.gira 0", "vai", 0)
    k(1.66, .40, "copa.z 0 copa.longo 0", "entra", 0)
    k(2.06, .12, "corpo.estica -.16", "sai", 0)
    k(1.60, .56, "estrela.x 0 estrela.z 0", "vai", 0)
    A.volta(2.1, "aba.roda", -1080)
    A.fim(2.16, 30)
    return A


def lancar3():
    """Chicote: a copa afina, faz um laco no ar com a carta na ponta, desenrola e estala."""
    A, k = novo(2.8)
    k(0, .02, "carta.presa 1", "lin", 0)
    k(0, .24, "corpo.estica -.10 copa.ponta 20")
    k(.20, .22, "carta.s .9", "sai", 0)
    k(.20, .80, "copa.reta 1 copa.longo -.16 copa.fio 1.30 copa.largo .72 copa.raiz 30 copa.meio -120 copa.ponta -330 copa.fp 26 corpo.x .30 corpo.estica .04", "vai", 1)
    k(.86, .34, "copa.raiz 16 corpo.gira -5", "vai", 0)
    k(0, .26, "estrela.x 1.05 estrela.z -.10", "vai", 0)
    k(1.18, .24, "copa.raiz 4 copa.meio 14 copa.ponta 14 copa.fio .50 copa.fp 0 corpo.gira 5 corpo.x -.25", "entra", .4)
    k(1.46, .02, "carta.presa 0", "lin", 0)
    k(1.47, .36, "carta.y 3.2 carta.gira 300 carta.x .7", "lin", 0)
    k(1.47, .36, "carta.z -3.6", "entra", 0)
    k(1.85, .03, "carta.s 0", "lin", 0)
    k(1.56, .62, "copa.reta 0 copa.longo 0 copa.fio 0 copa.largo 1 copa.raiz 0 copa.meio 0 copa.ponta -10 corpo.gira 0 corpo.x 0 corpo.estica 0", "vai", 1.5)
    A.fim(2.14, 34)
    return A


def dano():
    """A pancada dobra a copa ao meio e vira a aba do avesso, como guarda-chuva no vento; desvira num estalo."""
    A, k = novo(2.7)
    k(.05, .22, "corpo.gira -66 corpo.x -.42 corpo.z .72 copa.reta 1 copa.fio .6 copa.raiz 20 copa.meio 60 copa.ponta 40 aba.sorri -2.6 aba.z -.10", "sai", .4)
    k(.05, .36, "estrela.x .85 estrela.z 1.30 estrela.gira 220", "sai", 0)
    k(.30, .34, "corpo.gira -56 corpo.z .80", "vai", 0)
    k(.62, .30, "corpo.z 0", "entra", 0)
    k(.58, .38, "corpo.gira 6 copa.raiz 0 copa.meio 30 copa.ponta 40 copa.reta 0 copa.fio 0 aba.z 0 corpo.x -.20", "vai", 1)
    k(.92, .12, "corpo.estica -.30 aba.s 1.08", "sai", 0)
    k(1.02, .30, "corpo.estica .04", "vai", 0)
    A.treme(1.0, 1.30, "corpo.x", .016, 12, -1)
    k(1.30, .16, "aba.sorri .9 corpo.estica .12 copa.meio -14 copa.ponta -34", "entra", .5)
    k(1.46, .50, "aba.sorri 0 aba.s 1 copa.meio 0 copa.ponta 14 corpo.x 0 corpo.gira 0 corpo.estica -.04", "vai", 1)
    k(1.06, .70, "estrela.z 0 estrela.gira 360", "vai", 0)
    k(1.40, .60, "estrela.x 0", "vai", 0)
    A.volta(2.04, "estrela.gira", 360)
    A.fim(2.0, 34)
    return A


def j():
    """A copa vira serpente, mergulha na mao de quem joga, volta com a carta laçada, mostra a face e a devolve."""
    A, k = novo(3.9)
    k(0, .24, "copa.ponta -30 corpo.estica -.12")
    k(.18, .52, "copa.reta .92 copa.fio .9 copa.largo .68 copa.raiz -24 copa.meio 10 copa.ponta 100 aba.s .92 aba.sorri .5 corpo.estica .04", "vai", 1)
    k(0, .18, "estrela.x .48", "vai", 0)
    k(.06, .26, "estrela.z 1.7", "vai", 0)
    k(.20, .44, "estrela.x -2.45 estrela.gira -90", "vai", 0)
    k(.44, .40, "estrela.z 1.45", "vai", 0)
    k(.66, .40, "copa.raiz 44 copa.meio 104 copa.ponta 22 copa.fio 1.12 corpo.x -1.15 corpo.gira 6", "vai", .6)
    k(1.00, .04, "carta.presa 1", "lin", 0)
    k(1.02, .06, "carta.s 1", "sai", 0)
    k(1.08, .70, "copa.raiz -34 copa.meio 22 copa.ponta 108 corpo.x .10 corpo.gira -4", "vai", 1)
    k(1.02, .30, "copa.fio .55", "vai", 0)
    k(1.42, .40, "copa.fio .85", "vai", 0)
    k(1.30, .44, "carta.vira 180", "vai", 0)
    k(1.80, .60, "copa.raiz -22 copa.meio 14 copa.ponta 98 corpo.x 0", "vai", 1)
    k(2.28, .28, "copa.fio .55", "vai", 0)
    k(2.60, .26, "copa.fio 1.12", "vai", 0)
    k(2.36, .46, "copa.raiz 44 copa.meio 104 copa.ponta 22 corpo.x -1.15 corpo.gira 6", "vai", .6)
    k(2.80, .06, "carta.s 0", "entra", 0)
    k(2.84, .66, "copa.reta 0 copa.fio 0 copa.raiz 0 copa.meio 0 copa.ponta -8 copa.largo 1 corpo.x 0 corpo.gira 0 aba.s 1 aba.sorri 0", "vai", 1.5)
    k(2.50, .40, "estrela.z 1.9 estrela.gira 0", "vai", 0)
    k(2.74, .52, "estrela.x .55", "vai", 0)
    k(3.04, .44, "estrela.z 0", "vai", 0)
    k(3.40, .32, "estrela.x 0", "vai", 0)
    A.fim(3.36, 28)
    return A


def q():
    """De ponta-cabeca o chapeu e um caldeirao: uma carta mergulha, a estrela mexe pela borda e sai outra carta."""
    A, k = novo(3.9)
    k(0, .28, "corpo.estica -.20 corpo.gira -8 copa.ponta 26")
    k(.24, .40, "corpo.z .95", "sai", 0)
    k(.24, .62, "corpo.gira 180 corpo.eixo 1 corpo.estica 0", "vai", 0)
    k(.40, .50, "copa.raiz -20 copa.meio 20 copa.ponta 10 copa.longo -.22 copa.largo 1.2 aba.tomba -34 aba.plana 1", "vai", .5)
    k(.64, .30, "corpo.z .34", "entra", 0)
    k(.94, .12, "copa.longo -.34 copa.largo 1.28", "sai", 0)
    k(1.06, .24, "copa.longo -.22 copa.largo 1.2", "vai", 0)
    k(0, .30, "estrela.x 1.12 estrela.z .5", "vai", 0)
    k(.62, .46, "estrela.x .50 estrela.z 1.75 estrela.gira 40", "vai", 0)
    k(.40, .04, "carta.x .1 carta.z 3.0", "lin", 0)
    k(.56, .16, "carta.s .95", "sai", 0)
    k(.62, .30, "carta.z 2.45 carta.gira 8", "vai", 0)
    k(1.10, .34, "carta.z .85 carta.gira 0", "entra", 0)
    k(1.38, .08, "carta.s .02", "lin", 0)
    k(1.98, .08, "carta.s .95", "lin", 0)
    # mexe
    k(1.24, .36, "estrela.x -1.55 estrela.z 1.05 estrela.y 1.1 estrela.gira -30", "vai", 0)
    k(1.56, .42, "estrela.x -.30 estrela.z .95 estrela.gira 30", "vai", 0)
    A.treme(1.46, 2.0, "corpo.x", .02, 7, 0)
    k(1.50, .06, "carta.vira 180", "lin", 0)
    k(1.98, .40, "estrela.x .60 estrela.z 1.55 estrela.y 0 estrela.gira 0", "vai", 0)
    k(2.02, .46, "carta.z 1.62 carta.gira -9", "sai", 0)
    k(2.48, .30, "carta.z 1.75", "vai", 0)
    k(2.76, .34, "carta.z 3.7", "entra", 0)
    k(3.10, .03, "carta.s 0", "lin", 0)
    k(2.84, .30, "corpo.z 1.0", "sai", 0)
    k(2.80, .66, "corpo.gira 360", "vai", 0)
    k(2.86, .50, "copa.raiz 0 copa.meio 0 copa.ponta -20 copa.longo 0 copa.largo 1 aba.tomba 0 aba.plana 0", "vai", .5)
    k(3.16, .28, "corpo.z 0", "entra", 0)
    k(2.62, .34, "estrela.x 1.16 estrela.z .7", "vai", 0)
    k(3.30, .44, "estrela.x 0 estrela.z 0", "vai", 0)
    k(3.44, .10, "corpo.estica -.16", "sai", 0)
    A.volta(3.47, "corpo.gira", 360)
    A.fim(3.52, 20)
    return A


def canhao():
    """Deita e vira canhao: a copa e o cano, a aba e a roda, a cauda e o pavio. Seis estrelas e, por ultimo, a dele."""
    A, k = novo(3.9)
    k(0, .26, "corpo.estica -.18 copa.ponta 26")
    k(.22, .62, "copa.gira -132 copa.x .52 copa.z 1.42 copa.reta 1 copa.ponta 96 copa.meio 6 copa.fio .5 copa.bolo .34 copa.bola .52 copa.largo .80 copa.longo .04 corpo.estica 0", "vai", .6)
    k(.26, .54, "aba.anel 1 aba.s .62 aba.x -.08 aba.z .18 aba.y .9", "vai", 0)
    k(0, .18, "estrela.x .48", "vai", 0)
    k(.08, .40, "estrela.z 2.1", "vai", 0)
    k(.26, .44, "estrela.x -.3 estrela.gira -60", "vai", 0)
    k(.56, .30, "estrela.presa 1", "vai", 0)
    q0 = 1.10
    for i in range(7):
        t = q0 + i * .17 + (.36 if i == 6 else 0)
        k(t, .06, "copa.x .38 copa.z 1.28 copa.longo -.12 copa.largo .92", "sai", 0)
        k(t + .06, .11, "copa.x .52 copa.z 1.42 copa.longo .04 copa.largo .80", "vai", 0)
        if i < 6:
            e = "e%d." % (i + 1)
            k(0, .02, e + "x -.30 " + e + "z .95 " + e + "s .3", "lin", 0)
            k(0, .02, e + "s 0", "lin", 0)
            k(t - .02, .12, e + "s 1.15", "sai", 0)
            k(t, .46, e + "x %.2f %sz %.2f %sgira %d" % (1.0 + .22 * (i % 3), e, 2.45 - .30 * (i % 3), e, 260), "lin", 0)
            k(t + .36, .10, e + "s 0", "lin", 0)
    t = q0 + 6 * .17 + .36
    k(2.06, .02, "estrela.x -1.5 estrela.z 2.0", "lin", 0)
    k(2.08, .20, "estrela.presa 0", "vai", 0)
    k(2.12, .34, "estrela.x -.34 estrela.z .95 estrela.gira 0", "vai", 0)
    k(2.30, .16, "estrela.s .5", "entra", 0)
    k(t, .30, "estrela.x .60 estrela.z 2.1 estrela.s 1.5 estrela.gira 300", "sai", 0)
    k(t + .30, .66, "estrela.z 0 estrela.s 1 estrela.gira 360", "vai", 0)
    k(t + .60, .50, "estrela.x 0", "vai", 0)
    A.volta(t + 1.0, "estrela.gira", 360)
    k(t + .22, .60, "copa.gira 0 copa.x 0 copa.z 0 copa.reta 0 copa.ponta -16 copa.meio 0 copa.fio 0 copa.longo 0 copa.largo 1 copa.bolo 0", "vai", .6)
    k(t + .24, .52, "aba.anel 0 aba.s 1 aba.x 0 aba.z 0 aba.y 0", "vai", 0)
    A.fim(t + .80, 28)
    return A


def _par(l):
    """l = -1 o da esquerda, +1 a copia. Os dois comecam e terminam no mesmo desenho; no filme, um sobre o outro."""
    A, k = novo(3.4)
    k(0, .40, "corpo.estica -.46 copa.ponta 44 copa.meio 12 aba.s 1.06", "vai", 1)
    k(0, .16, "estrela.x .46", "vai", 0)
    k(.06, .28, "estrela.z 1.30", "vai", 0)
    k(.18, .30, "estrela.x -1", "vai", 0)
    k(.40, .62, "corpo.x %.2f corpo.y -1.5 corpo.estica 0 aba.s 1 copa.ponta 0 copa.meio 0" % (1.38 * l), "vai", 1)
    k(.44, .60, "estrela.x %.2f estrela.y -1.5 estrela.z 1.70" % (-1 + 1.30 * l), "vai", 0)
    if l > 0:
        k(.46, .56, "copa.reta 2", "vai", 0)
    # se estranham: inclinam a cabeca, um sobe, o outro sobe mais
    k(1.10, .40, "corpo.gira %.1f copa.ponta %.0f copa.raiz %.0f" % (-7 * l, 14 * l, -4 * l), "vai", 1)
    k(1.30 if l < 0 else 1.62, .34, "corpo.estica .22", "vai", 0)
    k(1.96, .26, "corpo.gira %.1f corpo.estica -.10" % (7 * l), "vai", 1)
    k(2.18, .26, "corpo.x 0 corpo.y 0 corpo.gira 0 copa.raiz 0 copa.ponta 0 copa.reta 0 estrela.x -1 estrela.y 0", "entra", 0)
    k(2.40, .14, "corpo.estica -.42 aba.s 1.10 copa.ponta 40", "sai", 0)
    k(2.40, .40, "estrela.x .46", "vai", 0)
    k(2.60, .50, "estrela.z 0", "vai", 0)
    k(3.0, .32, "estrela.x 0", "vai", 0)
    A.fim(2.56, 40)
    return A


def monstro_a():
    return _par(-1)


def monstro_b():
    return _par(1)


CENAS = {f.__name__: f for f in (parado, pensando, lancar1, lancar2, lancar3, dano, j, q, canhao, monstro_a, monstro_b)}


# batidas da Motion Lens que ficam: quadro e quanto sobra na altura (None = o que ela mediu)
BATE = {"lancar1": {80: None}, "dano": {4: None}}


def monta(nome):
    import lente
    lente.limpa(pecas.mago())
    A, arm, arm2 = CENAS[nome](), pecas.mago(), pecas.pecas()
    A.grava(arm, "mv_" + nome)
    if nome in BATE:
        lente.squash(arm, nome, BATE[nome])
        A.amarra(arm, bpy.data.actions["mv_" + nome])
    A.pecas(arm, arm2, "mv_" + nome + "_p")
    fora = {c: round(v, 3) for c, v in A.alvo.items() if abs(v - pecas.ato.PADRAO.get(c, 0.0)) > 1e-6 and not c.startswith(("carta", "e1", "e2", "e3", "e4", "e5", "e6"))}
    print(nome, A.N, "FORA DO ICONE %s" % fora if fora else "")
    return A.N


def olha(nome, passo=9, cel=240, colunas=10):
    import ensaio
    N = monta(nome)
    ensaio.quadros(nome, list(range(1, N + 1, passo)), cel, colunas)


def filma(nome):
    import ensaio
    ensaio.filma(1, monta(nome), "mv_" + nome)
