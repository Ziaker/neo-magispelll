"""Parado: vigia como crocodilo, com um olho fechado e o outro aberto; troca de lado, o sono pesa, boceja mostrando as presas e acorda no lugar."""
G = Gesto(dur=6.0, laco=True)
G.k(0, VOLTA + "corpo.z 0 corpo.vira 0 corpo.gira 0 corpo.tomba 0 corpo.sz 1 boca.abre 0 boca.fecha 0 olhos.fecha 0 olhos.arregala 0")
G.k(.55, "corpo.z .05")
G.k(1.05, "corpo.z 0 corpo.vira 0 corpo.gira 0 olhoE.fecha 0 sob.alta 0")
# um olho fecha, o outro vigia: o rosto vira para o lado dele
G.k(1.32, "olhoE.fecha 1", "vai")
G.k(1.45, "corpo.vira 17 corpo.gira -4 sobE.alta -.06 sobD.alta .08", "vai")
G.k(2.35, "corpo.vira 14 corpo.gira -3 corpo.z .03 olhoE.fecha 1 olhoD.fecha 0 sobE.alta -.06 sobD.alta .08")
G.k(2.55, "olhoE.fecha 0", "vai")
G.k(2.68, "olhoD.fecha 1", "vai")
G.k(2.80, "corpo.vira -17 corpo.gira 4 corpo.z -.02 sobE.alta .08 sobD.alta -.06", "vai")
G.k(3.50, "corpo.vira -14 corpo.gira 3 corpo.z -.02 olhoE.fecha 0 olhoD.fecha 1 sobE.alta .08 sobD.alta -.06 corpo.tomba 0")
# o sono pesa
G.k(3.85, "olhoE.fecha 1 corpo.vira 0 corpo.gira 0 corpo.z -.12 corpo.tomba 8 sob.alta -.05 corpo.sz 1 boca.abre 0", "vai")
G.k(4.02, "corpo.z -.13 corpo.tomba 8 olhos.fecha 1 sob.alta -.05 corpo.sz 1 boca.abre 0")
# boceja
G.k(4.46, "boca.abre .78 corpo.z .08 corpo.tomba -9 corpo.sz 1.05 sob.alta .10", "vai")
G.k(4.72, "boca.abre .74 corpo.z .08 corpo.tomba -9 corpo.sz 1.05 sob.alta .10 olhos.fecha 1 boca.fecha 0")
# acorda seco
G.k(4.86, "boca.abre 0 corpo.z -.07 corpo.tomba 4 corpo.sz .97 sob.alta -.04", "entra")
G.k(4.90, "olhos.fecha 1 olhos.arregala 0")
G.k(4.99, "olhos.fecha 0 olhos.arregala .35 corpo.z .04 corpo.sz 1.01 corpo.tomba 0 sob.alta .08", "sai")
G.k(5.30, "olhos.arregala .3 corpo.z .02 sob.alta .06")
G.k(5.65, "olhos.arregala 0 corpo.z 0 corpo.sz 1 sob.alta 0", "vai")
