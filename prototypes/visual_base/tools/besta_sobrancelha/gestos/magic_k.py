"""K, Roubo Brutal: morde a propria carta, recua e dispara ate o seu campo; larga a dela no ar, crava os dentes na sua e arranca; a dela cai no lugar, como troco."""
G = Gesto(dur=3.40, batida=1.30, mesa=True, azul=(2,)).gruda(1, .42, 1.00, em=(0, -.52), entra=5, y=-.02).gruda(2, 1.10, 2.46, em=(0, -.52), entra=4, y=-.02)
G.carta(0, 1, "campo")
G.carta(0, 2, "seu")
G.carta(.40, 1, "campo")
G.carta(1.08, 2, "seu")
G.k(.02, "corpo.x 0 corpo.y 0 corpo.z 0 boca.abre 0")
# morde a dela
G.k(.30, "boca.abre .45", "vai")
G.k(.40, "corpo.z -2.95 corpo.y 2 corpo.tomba 10 olhos.bravo 1 sob.alta -.05 sob.tilt .07", "vai4")
G.k(.45, "boca.abre 0 boca.fecha .3", "entra")
G.k(.48, "corpo.z -2.95 corpo.y 2 corpo.tomba 10")
# recua, mira
G.k(.72, "corpo.z .10 corpo.y -2.2 corpo.tomba -6", "vai")
G.k(.84, "corpo.z .12 corpo.y -2.4 corpo.tomba -6 corpo.x 0")
# dispara ate o seu campo; a dela escapa para o alto
G.k(1.00, "corpo.z -3.10 corpo.y 3.2 corpo.tomba 12 boca.fecha .3 boca.abre 0", "entra")
G.k(1.05, "boca.fecha 0 boca.abre .7", "sai")
G.solta_s(1.00, 1, 1)
G.k(1.24, "carta1.x 1.25 carta1.z -2.30 carta1.y 3.6 carta1.gira -60 carta1.s 1.25 carta1.sz 1.25", "sai")
G.k(1.10, "corpo.z -3.42 boca.abre .7", "vai")
G.k(1.15, "boca.abre 0 boca.fecha .3", "entra")
# dois puxoes e arranca
G.k(1.20, "corpo.z -3.42 corpo.y 3.2 corpo.gira 0")
G.k(1.27, "corpo.z -3.22 corpo.gira 9", "vai")
G.k(1.34, "corpo.z -3.36 corpo.gira 4", "vai")
G.k(1.40, "corpo.z -3.34 corpo.gira 4 corpo.y 3.2 corpo.tomba 12")
G.k(1.60, "corpo.z .10 corpo.y -1.6 corpo.gira -7 corpo.tomba -8", "sai")
# a dela cai no lugar da sua
G.k(1.46, "carta1.x 1.15 carta1.z -2.34 carta1.y 3.6 carta1.gira -84 carta1.s 1.25 carta1.sz 1.25")
G.carta(1.72, 1, "seu", "entra", gira=-180)
G.carta(3.40, 1, "seu", gira=-180)
# de longe, encara com a sua nos dentes
G.k(2.06, "corpo.z .08 corpo.y -1.5 corpo.gira -5 corpo.tomba -8 olhos.bravo 1.1 sob.alta -.05 sob.tilt .07")
# e a poe no campo dela
G.k(2.36, "corpo.z -2.20 corpo.y 2 corpo.gira 0 corpo.tomba 8", "vai")
G.k(2.48, "corpo.z -2.62 boca.fecha .3 boca.abre 0", "entra")
G.solta_s(2.46, 2, 1)
G.carta(2.60, 2, "campo", "entra")
G.k(2.54, "boca.fecha 0 boca.abre .35", "sai")
G.k(2.68, "boca.abre 0 boca.fecha .9", "entra")
# queixo sobre a presa: e minha
G.k(2.96, "corpo.z -2.60 corpo.y 2 corpo.tomba 10 boca.fecha .9 olhos.bravo 1.1 sob.alta -.05 sob.tilt .07")
G.k(3.40, VOLTA + "corpo.z 0 corpo.y 0 corpo.tomba 0 boca.fecha 0 olhos.bravo 0", "vai")
