"""Susto: pula para longe de boca escancarada, se tranca atras dos proprios dentes e espia pela fresta antes de abrir."""
G = Gesto(1.70, diz=dict(acao=True, contatos=[.16, .62]))
G.k(0, PARADO)
G.k(.05, "corpo.z -.05 bocas.fecha .25 corpo.sz .95", "vai")
G.k(.17, "corpo.y -2.1 corpo.z .46 corpo.tomba -13 corpo.gira 5 corpo.sz 1.05 bocas.fecha 0 bocas.abre 1.30 pupila.ponto 1 olho.sx 1.12 olho.sz 1.12", "sai")
G.k(.30, "corpo.y -2.4 corpo.z .40 corpo.sz 1 bocas.abre 1.20", "vai"); G.treme(.30, .54, "olho.x", .018); G.k(.54, "bocas.fecha 0 bocas.abre 1.15 corpo.y -2.4 corpo.z .34 corpo.tomba -11")
# tranca
G.k(.62, "bocas.abre 0 bocas.fecha 1.04 corpo.z .02 corpo.tomba 8 corpo.gira -3 olho.sx 1 olho.sz 1", "entra"); G.bate(.62, "contato", .86)
G.treme(.68, .92, "corpo.x", .020); G.k(.92, "bocas.fecha 1.04 corpo.y -2.2 corpo.z 0 corpo.tomba 8 olho.x -.24 pupila.x -.08")
# espia de um lado, do outro
G.k(1.00, "bocas.fecha .34 corpo.gira -6", "sai"); G.k(1.10, "olho.x -.24 pupila.x -.08 bocas.fecha .34"); G.k(1.20, "olho.x .24 pupila.x .08 corpo.gira 5", "vai"); G.k(1.31, "olho.x .22 bocas.fecha .32 corpo.gira 5 pupila.ponto 1 corpo.y -2.0 corpo.tomba 6")
G.k(1.44, "bocas.fecha 0 bocas.abre .30 olho.x 0 pupila.x 0 pupila.ponto 0", "sai"); G.k(1.54, "corpo.y .10 corpo.z .03 corpo.tomba -2 corpo.gira 0", "vai"); G.k(1.70, PARADO, "vai")
