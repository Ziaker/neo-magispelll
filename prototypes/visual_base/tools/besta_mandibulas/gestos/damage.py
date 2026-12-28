"""Receber dano: o golpe desencaixa a mandibula. Ela cambaleia de queixo torto e poe tudo no lugar com um tranco."""
G = Gesto(1.95, batida=.05, forca=.8, diz=dict(acao=True, contatos=[.05, 1.26]))
G.k(0, PARADO)
G.k(.05, "corpo.z -.06 corpo.sz .90 corpo.sx 1.06 corpo.x -.05 olho.fecha .7 pupila.sz .4", "entra"); G.bate(.05, "contato", .74, (.5, .86))
G.k(.17, "corpo.y -1.9 corpo.x .62 corpo.z .36 corpo.gira 22 corpo.vira 18 corpo.tomba -14 corpo.sz 1 corpo.sx 1 cima.x -.10 cima.gira -6 baixo.x .30 baixo.z -.14 baixo.gira 17 bocas.abre .45 olho.fecha 1 pupila.sz .05 pupila.sx .05 pupila.z -.02", "sai")
G.k(.36, "corpo.y -2.7 corpo.x .40 corpo.z -.12 corpo.gira 10 corpo.vira 8 corpo.tomba 6", "vai")
# tonta, de queixo pendurado
G.k(.50, "olho.fecha 1 pupila.sz .05 pupila.sx .05 pupila.z -.02"); G.k(.60, "olho.fecha .1 pupila.sz 1 pupila.sx 1 olho.bravo 0 corpo.gira -9 corpo.x -.12 corpo.z -.18 corpo.y -1.6 corpo.vira -4 corpo.tomba 8 baixo.x .24 baixo.gira 21 baixo.z -.18", "vai")
G.k(.64, "pupila.x -.08 pupila.z .06 pupila.ponto .5"); G.k(.74, "pupila.x .08 pupila.z .08", "vai"); G.k(.84, "pupila.x .08 pupila.z -.08", "vai"); G.k(.94, "pupila.x -.08 pupila.z -.08", "vai"); G.k(1.02, "pupila.x 0 pupila.z 0", "vai")
G.k(.86, "corpo.gira 6 corpo.x .10 corpo.z -.14 baixo.gira 13 baixo.x .30", "vai"); G.k(1.02, "corpo.gira 2 corpo.x .04 corpo.y -1.2 cima.x -.10 cima.gira -6 bocas.abre .45")
# prepara e encaixa
G.k(1.17, "corpo.gira -15 corpo.x -.16 corpo.z -.08 baixo.x .36 baixo.z -.24 baixo.gira 22 bocas.abre .8 bocas.fecha 0 pupila.ponto 0 olho.fecha .5 pupila.sz .45", "vai")
G.k(1.27, "corpo.gira 8 corpo.x .06 corpo.z .06 baixo.x 0 baixo.z 0 baixo.gira 0 cima.x 0 cima.gira 0 bocas.abre 0 bocas.fecha 1.05 corpo.y -.6", "entra"); G.bate(1.27, "contato", .85, (0, 1))
G.k(1.35, "bocas.fecha 1.05 corpo.gira 3 corpo.x 0 corpo.z -.03 olho.fecha 0 pupila.sz 1", "vai"); G.k(1.42, "bocas.fecha 1.02 bocas.bravo 0 olho.bravo 0")
# braba
G.k(1.52, "bocas.fecha 0 bocas.bravo .30 olho.bravo .8 pupila.bravo .8 pupila.sx .8 corpo.y .5 corpo.tomba 7 corpo.gira 0", "sai"); G.k(1.70, "bocas.bravo .30 olho.bravo .8 pupila.bravo .8 corpo.y .5 corpo.tomba 7"); G.k(1.95, PARADO, "vai")
