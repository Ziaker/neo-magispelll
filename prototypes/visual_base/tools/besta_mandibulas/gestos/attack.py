"""Atacar, a armadilha: some no fundo com o olho na fresta, vem rolando de boca aberta e fecha em diagonal na sua cara; arranca de lado e mastiga."""
G = Gesto(1.55, batida=.50, forca=.7, diz=dict(acao=True, golpe=[.40, .60], contatos=[.50, 1.02, 1.18], pausas=[[.50, .68]]))
G.k(0, PARADO)
G.k(.25, "corpo.y -3.7 corpo.x .55 corpo.z .20 corpo.gira 24 corpo.tomba 8 bocas.fecha .55 cima.bravo .7 olho.x -.10 pupila.sx .75", "vai")
G.k(.35, "corpo.y -4.0 corpo.x .62 corpo.z .22 corpo.gira 28 bocas.fecha .60 olho.x -.12"); G.k(.36, "cima.bravo .7")
G.k(.445, "bocas.fecha 0 bocas.abre 1.25 cima.bravo .2 olho.x 0 pupila.sx 1 pupila.abre .8", "sai")
G.k(.483, "corpo.y 3.8 corpo.x 0 corpo.z .02 corpo.gira -20 corpo.tomba 0", "entra"); G.k(.467, "bocas.abre 1.38 bocas.fecha 0")
G.k(.50, "bocas.abre 0 bocas.fecha 1.07", "lin"); G.k(.517, "cima.bravo 0"); G.k(.517, "corpo.y 3.9"); G.k(.583, "corpo.y 3.9 corpo.x 0 corpo.z .02 corpo.gira -20 bocas.fecha 1.07"); G.bate(.50, "contato", .74, (.34, .94))
G.treme(.583, .683, "corpo.x", .025, .034); G.k(.683, "corpo.y 3.85 corpo.z 0 corpo.gira -21 bocas.fecha 1.06 corpo.vira 0")
# arranca
G.k(.80, "corpo.x -.78 corpo.gira 17 corpo.vira -20 corpo.y 2.0 corpo.z .20 bocas.fecha 1.04", "sai"); G.k(.87, "corpo.x -.80 corpo.gira 19 corpo.vira -21 corpo.y 1.7 corpo.z .20 pupila.abre 0")
# mastiga enquanto volta
G.k(.94, "baixo.z -.16 baixo.x .08 bocas.fecha .98", "vai"); G.k(1.02, "baixo.z .02 baixo.x .02 bocas.fecha 1.04", "entra"); G.k(1.10, "baixo.z -.13 baixo.x -.08", "vai"); G.k(1.18, "baixo.z .02 baixo.x 0", "entra")
G.k(1.14, "corpo.x .05 corpo.gira -3 corpo.vira 3 corpo.y 0 corpo.z -.02", "vai"); G.k(1.24, "bocas.fecha 1.02 baixo.z 0 corpo.x 0 corpo.gira 0 corpo.vira 0")
G.k(1.36, "bocas.fecha 0 bocas.bravo .28 olho.bravo .45 pupila.bravo .6 corpo.z .03", "sai"); G.k(1.55, PARADO, "vai")
