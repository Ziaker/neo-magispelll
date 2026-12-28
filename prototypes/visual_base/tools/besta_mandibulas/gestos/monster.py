"""Monstro, Furia Selvagem: prende a propria carta nos dentes e sopra: a cada sopro a Besta murcha e a carta cresce, ate dobrar e a empurrar para tras."""
G = Gesto(3.20, batida=1.56, mesa=True, forca=.8, diz=dict(acao=True, contatos=[.55, 1.02, 1.56]))
G.k(0, PARADO)
G.carta(0, 1, "campo").carta(.72, 1, "campo")
G.k(.10, "olho.z 0 pupila.z 0"); G.k(.22, "olho.z -.10 pupila.z -.10 pupila.abre .5", "sai")
G.k(.24, "corpo.x 0 corpo.gira 0 bocas.abre .2 corpo.sz 1 corpo.sx 1", "vai"); G.k(.12, "corpo.z 0 corpo.y 0"); G.k(.20, "corpo.z .10 corpo.y -.1", "vai"); G.k(.36, "corpo.x -.30 corpo.gira -10", "vai"); G.k(.50, "corpo.x 0 corpo.gira 0", "vai"); G.k(.52, "corpo.z -2.93 corpo.y 3.165", "cai"); G.k(.49, "bocas.abre .8", "vai"); G.k(.55, "bocas.abre 0 bocas.fecha .78 corpo.z -2.95", "entra"); G.bate(.55, "contato", .84)
# puxa o ar, de olho fechado
G.k(.50, "olho.sz 1"); G.k(.57, "olho.sz 0", "entra"); G.k(1.58, "olho.sz 0"); G.k(1.66, "olho.sz 1", "sai")
G.k(.64, "corpo.sx 1 corpo.sz 1 corpo.z -2.95 corpo.y 3.165"); G.k(.84, "corpo.sx 1.12 corpo.sz 1.14 corpo.z -2.86", "vai"); G.carta(.86, 1, "campo", "vai", s=.88); G.k(.88, "corpo.sx 1.13 corpo.sz 1.15 corpo.z -2.85")
# sopro 1
G.k(1.02, "corpo.sx .96 corpo.sz .90 corpo.z -2.88", "corre"); G.carta(1.04, 1, "campo", "sai", s=1.45, dz=-.02); G.carta(1.14, 1, "campo", "vai", s=1.34)
G.k(1.12, "corpo.sx .97 corpo.sz .92 corpo.z -2.88")
# mais ar ainda
G.k(1.38, "corpo.sx 1.20 corpo.sz 1.22 corpo.z -2.72 bocas.fecha .80", "vai"); G.carta(1.38, 1, "campo", "vai", s=1.22); G.treme(1.38, 1.46, "corpo.x", .025, .035, cai=False); G.k(1.46, "corpo.sx 1.21 corpo.sz 1.23 corpo.z -2.70 corpo.y 3.165 corpo.tomba 0")
# sopro 2: dobra
G.k(1.56, "corpo.sx .92 corpo.sz .80 corpo.z -2.55 bocas.fecha .78", "corre"); G.carta(1.58, 1, "campo", "sai", s=2.28, dz=.05); G.carta(1.70, 1, "campo", "vai", s=1.90, dz=.05); G.carta(1.82, 1, "campo", "vai", s=2.05, dz=.05); G.carta(1.94, 1, "campo", "vai", s=2.0, dz=.05)
# empurrada, sem folego
G.k(1.72, "corpo.z -.18 corpo.y -1.2 corpo.sx .97 corpo.sz 1.0 corpo.tomba -15 corpo.gira -8 bocas.fecha 0 bocas.abre 1.15 olho.z 0 pupila.z 0 pupila.abre 0 pupila.ponto .9", "sai")
G.k(1.90, "corpo.z -.40 corpo.y -1.1 corpo.gira -3 corpo.tomba -5 bocas.abre .9", "vai")
for t in (2.02, 2.30):
    G.k(t, "corpo.x -.05 corpo.sx .98 corpo.sz .95 corpo.z -.42 bocas.abre .55 corpo.tomba 3", "vai"); G.k(t + .14, "corpo.x .03 corpo.sx 1.02 corpo.sz 1.05 corpo.z -.32 bocas.abre .95 corpo.tomba -4", "vai")
# olha o tamanho dela e gosta
G.k(2.46, "pupila.ponto .9 olho.z 0 pupila.z 0"); G.k(2.58, "corpo.x 0 olho.z -.12 pupila.z -.09 pupila.ponto 0 pupila.abre .8 bocas.abre .3 corpo.sx 1 corpo.sz 1 corpo.z -.30 corpo.tomba 8 corpo.gira 0 corpo.y -.6", "vai")
G.k(2.74, "bocas.abre 0 bocas.ri .9 corpo.z -.18 corpo.tomba 5", "vai"); G.k(2.92, "bocas.ri .9 corpo.z -.18 corpo.y -.5 corpo.tomba 5 pupila.abre .8 olho.z -.12 pupila.z -.09"); G.k(3.20, PARADO, "vai")
G.carta(3.20, 1, "campo", s=2.0, dz=.05)
