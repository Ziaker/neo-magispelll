"""Atacar, o bote: afunda para longe com os olhos em fenda, a bocarra toma a sua tela, os dentes fecham na camera e ela arranca um pedaco de lado."""
G = Gesto(dur=1.55, batida=.50, mole=.8)
G.k(.02, "corpo.y 0 corpo.z 0 boca.s 1 boca.fecha 0 olhos.bravo 0 corpo.gira 0 corpo.x 0")
G.k(.28, "corpo.y -3.8 corpo.z -.34 boca.s .55 boca.fecha .95 olhos.bravo 1.15 sob.alta -.06 sob.tilt .06", "vai")
G.k(.37, "corpo.y -4.0 corpo.z -.36 boca.s .55 boca.fecha .95 boca.abre 0")
G.k(.40, "boca.fecha 0", "lin")
G.k(.455, "boca.abre 1.15 boca.s 1.05", "sai")
G.k(.475, "corpo.y 3.7 corpo.z .10 corpo.sz 1.06", "entra")
G.k(.47, "olhos.z .10 sob.alta .12", "vai")
G.k(.51, "boca.abre 1.15 olhos.z .10 sob.alta .12")
# fecha na sua cara e segura
G.k(.55, "boca.abre 0 boca.fecha .55 olhos.z 0 sob.alta -.06 corpo.sz .95", "entra")
G.k(.64, "corpo.y 3.7 corpo.z .06 corpo.x 0 corpo.gira 0 corpo.sz 1 corpo.vira 0")
# arranca de lado
G.k(.80, "corpo.x .62 corpo.gira -24 corpo.vira 16 corpo.y 2.6 corpo.z -.14", "sai")
G.k(.90, "corpo.x .64 corpo.gira -25 corpo.vira 16 corpo.y 2.5 corpo.z -.14 boca.fecha .55 boca.s 1.05")
G.k(1.14, "corpo.x -.03 corpo.gira 3 corpo.vira 0 corpo.y -.2 corpo.z .04 boca.s 1", "vai")
G.k(1.34, "corpo.x 0 corpo.gira 0 corpo.y 0 corpo.z 0 olhos.bravo 1.1 boca.fecha .6 sob.alta -.06 sob.tilt .06")
G.k(1.55, VOLTA + "olhos.bravo 0 boca.fecha 0", "vai")
