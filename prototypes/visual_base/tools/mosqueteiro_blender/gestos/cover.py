"""Reforco extra: a carta sobe ao lado dele, ele a segue com os olhos, vira o mosquete e atira nela; o tranco o empurra para o outro lado."""
G = Gesto(dur=1.20, batida=.45)
G.k(.12, "corpo.z -.06 chapeu.z .03 olhos.x -.09 olhos.z .04", "vai")
G.k(.36, "cano.x -.02 cano.z -.13 cano.gira 80 cano.mira 0 corpo.gira 4 corpo.z .03 olhoE.fecha 0", "vai")
G.k(.42, "olhoE.fecha .9 chapeu.gira 3 chapeu.z -.05 olhos.x -.10 olhos.z .04", "vai")
G.k(.44, "cano.x -.04 cano.gira 80 cano.z -.13 cano.mira 0 corpo.gira 4 corpo.z .02 corpo.x 0")
G.tiro(.45, 1.0)
# tranco para a direita
G.k(.52, "cano.x .24 cano.z -.08 cano.gira 70 corpo.x .13 corpo.gira -7 corpo.z .05", "sai")
G.k(.57, "chapeu.z .16 chapeu.gira -13", "sai")
G.k(.62, "olhoE.fecha .9 olhos.x -.10 olhos.z .04")
G.k(.76, "cano.x .08 cano.z -.13 cano.gira 84 corpo.x .03 corpo.gira -1 corpo.z -.03 chapeu.z -.05 chapeu.gira 2 olhoE.fecha 0", "vai")
# acompanha a carta ate a mesa
G.k(.86, "olhos.x .07 olhos.z -.05", "vai")
G.k(.88, "chapeu.z .01 chapeu.gira 0")
G.k(1.04, "cano.x 0 cano.z 0 cano.gira 149 cano.mira 63 corpo.x 0 corpo.gira 0 corpo.z .01 olhos.x .04 olhos.z -.04", "vai")
G.k(1.20, "cano.gira 152 corpo.z 0 chapeu.z 0 olhos.x 0 olhos.z 0", "vai")
