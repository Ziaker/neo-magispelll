"""Lancar 1, o disparo: a carta entra na boca do mosquete, ele mira a mesa e atira; o tranco joga o chapeu para cima."""
G = Gesto(dur=1.15, solta=.433).carta("Boca", .06, alvo=0, volta=360, frente=.16)
# ergue e engatilha
G.k(.06, "corpo.z -.05", "vai")
G.k(.19, "cano.x -.02 cano.z .02 cano.gira 74 cano.mira 22 corpo.z .06 corpo.gira -5 olhoE.fecha .3", "vai")
# aponta para a mesa e trava a mira
G.k(.385, "cano.x -.20 cano.z -.02 cano.gira 172 cano.mira 40 corpo.z -.06 corpo.gira 4 chapeu.z -.04", "vai")
G.k(.36, "olhoE.fecha 1", "vai")
G.k(.42, "cano.z -.05 cano.gira 173 corpo.z -.07")
G.tiro(.433)
# tranco
G.k(.42, "chapeu.z -.04 chapeu.gira 0 corpo.gira 4")
G.k(.49, "cano.z .22 cano.gira 158 cano.x -.14 corpo.z .13 corpo.gira -5", "sai")
G.k(.54, "chapeu.z .26 chapeu.gira -10", "sai")
G.k(.60, "cano.z .23 cano.gira 156 corpo.z .13")
G.k(.74, "chapeu.z -.05 chapeu.gira 3 corpo.z -.05 corpo.gira 1", "vai")
G.k(.62, "olhoE.fecha 1")
G.k(.76, "olhoE.fecha 0 olhos.feliz 0", "vai")
G.k(.84, "chapeu.z 0 chapeu.gira 0")
G.k(.96, "cano.x 0 cano.z 0 cano.gira 150 cano.mira 63 corpo.z .02 corpo.gira 0", "vai")
G.k(1.15, "cano.gira 152 corpo.z 0")
