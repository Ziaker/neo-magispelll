"""Ensaio do corpo: nao e gesto nenhum. Gira, tomba, se separa e vira outras coisas, para julgar o volume antes de animar."""
import os
import subprocess

import bpy

import anima as A
import prova as P

PARTES = [(0, 3.3, "Gira"), (3.3, 6.9, "Tomba"), (6.9, 10.3, "Se separa"), (10.3, 13.1, "Vira olho"), (13.1, 15.9, "Vira serpente"), (15.9, 18.8, "Derrete em poça")]
DUR = 18.8


def monta():
    M = A.Mov(DUR)
    k = M.k
    # ---- gira em volta do proprio eixo, com a estrela em orbita
    k(.35, "giro.vira 0 corpo.tomba 0 corpo.z 0 corpo.estica 0 estrela.orbita 0 copa.ponta 0")
    k(.70, "giro.vira -34 corpo.tomba 6 corpo.z -.06 corpo.estica -.12 copa.ponta 14", "para")
    k(1.15, "corpo.tomba 20 corpo.z .12 corpo.estica .08 copa.ponta -26 copa.fp 10")
    k(1.55, "giro.vira 200 estrela.orbita -120")
    k(2.15, "giro.vira 372 corpo.tomba 16 copa.ponta -10", "para")
    k(2.45, "giro.vira 356 corpo.z -.04 corpo.estica -.07 copa.ponta 16")
    k(2.75, "giro.vira 360 corpo.tomba 0 corpo.z 0 corpo.estica 0 copa.ponta 0 copa.fp 0 estrela.orbita -372", "para")
    k(2.98, "estrela.orbita -360", "para")
    k(3.0, "giro.vira 360")
    k(3.0 + 1 / 60, "giro.vira 0 estrela.orbita 0", "salto")
    # ---- tomba uma volta inteira: topo, ponta-cabeca, lado de baixo
    k(3.35, "corpo.tomba 0 corpo.eixo 0 corpo.z 0 corpo.y 0 estrela.x 0 estrela.z 0")
    k(3.70, "corpo.tomba -24 corpo.z -.05 corpo.estica -.10 corpo.eixo .4 copa.ponta 10", "para")
    k(4.30, "corpo.tomba 74 corpo.eixo 1 corpo.z .10 corpo.estica 0 copa.ponta -8 estrela.x .28 estrela.z .30")
    k(4.85, "corpo.tomba 96")
    k(5.30, "corpo.tomba 200 corpo.z .16 corpo.y -.4")
    k(5.80, "corpo.tomba 258")
    k(6.35, "corpo.tomba 372 corpo.eixo .3 corpo.z -.05 corpo.y 0 corpo.estica -.10 copa.ponta 14", "para")
    k(6.60, "corpo.tomba 356 corpo.z .02 corpo.estica .03 estrela.x 0 estrela.z 0")
    k(6.80, "corpo.tomba 360 corpo.eixo 0 corpo.z 0 corpo.estica 0 copa.ponta 0", "para")
    k(6.80 + 1 / 60, "corpo.tomba 0", "salto")
    # ---- a aba fica de pe como portal, a copa vai ao fundo e atravessa
    k(6.95, "copa.x 0 copa.z 0 copa.y 0 copa.tomba 0 copa.reta 0 copa.longo 0 copa.largo 1 aba.z 0 aba.tomba 0 aba.plana 0 aba.aro 0 aba.s 1 corpo.estica 0")
    k(7.15, "corpo.estica -.18 corpo.z -.08", "para")
    k(7.45, "copa.z 1.05 corpo.estica .06 corpo.z 0 copa.y -.5 copa.longo .10 aba.tomba -12 estrela.x 0 estrela.z 0")
    k(7.95, "copa.y -4.2 copa.tomba 62 copa.reta .6 aba.tomba 80 aba.plana 1 aba.aro .86 aba.z .78 aba.s 1.12 corpo.estica 0 estrela.x .30 estrela.z .70")
    k(8.20, "copa.z .16 copa.y -5.0 copa.tomba 90 copa.reta .9 copa.largo 1.08 copa.longo -.22 aba.s 1.06", "para")
    k(8.42, "copa.y 3.6 copa.largo .72 copa.longo .36 copa.tomba 97 copa.z .88", "entra")
    k(8.45, "aba.s 1.06")
    k(8.55, "copa.y 4.2 copa.largo .84 copa.longo .22 copa.tomba 103 copa.z 1.06 aba.s 1.28", "sai")
    k(8.80, "copa.y 3.4 aba.s 1.08 copa.reta .7 copa.tomba 98 copa.longo .05 copa.largo .95")
    k(9.25, "copa.y .2 copa.z 1.25 copa.tomba 20 copa.reta .1 copa.largo 1 copa.longo .06 aba.tomba 40 aba.aro .4 aba.z .30 aba.s 1")
    k(9.60, "aba.tomba -4 aba.plana 0 aba.aro 0 aba.z -.03 copa.tomba -5 copa.y 0")
    k(9.72, "copa.z -.07 copa.reta 0 corpo.estica -.14 copa.longo 0 estrela.x 0 estrela.z 0", "entra")
    k(9.92, "copa.z .04 corpo.estica .05 aba.tomba 1 aba.z 0 copa.tomba 0")
    k(10.12, "copa.z 0 corpo.estica 0 aba.tomba 0", "para")
    # ---- a aba levanta como palpebra: olho, com a estrela de pupila
    k(10.35, "estrela.x 0 estrela.z 0 estrela.y 0 estrela.s 1 estrela.gira 0 aba.olho 0 aba.tomba 0 aba.plana 0 aba.aro 0 aba.z 0 aba.vira 0 copa.z 0 copa.gira 0 copa.longo 0")
    k(10.75, "estrela.x -1 estrela.z -.72 estrela.y -.3 estrela.s .75 copa.z .12")
    k(11.10, "aba.tomba 84 aba.plana 1 aba.aro .92 aba.olho 1 aba.z .42 copa.z 1.02 copa.longo -.30 copa.gira -7 estrela.z -.50 estrela.y .12 estrela.s 1.7 aba.s 1.12", "para")
    k(11.25, "aba.vira 0 estrela.x -1 estrela.gira 0")
    k(11.45, "aba.vira -34 estrela.x -1.34 aba.s 1.08 estrela.gira -14 copa.gira -11", "para")
    k(11.72, "aba.vira -34 estrela.x -1.34 estrela.gira -14")
    k(11.98, "aba.vira 34 estrela.x -.66 estrela.gira 14 copa.gira 6", "para")
    k(12.20, "aba.vira 34 estrela.x -.66 aba.tomba 84 estrela.s 1.7")
    k(12.28, "aba.tomba 8 estrela.s .5 copa.z .80", "entra")
    k(12.38, "aba.tomba 84 estrela.s 1.75 copa.z 1.05 aba.vira 0 estrela.x -1 estrela.gira 0", "para")
    k(12.60, "aba.tomba 84 estrela.s 1.6 aba.olho 1 aba.aro .92 aba.plana 1 estrela.z -.50 estrela.y .12 copa.z 1.0 copa.gira 0")
    k(12.95, "aba.tomba 0 aba.olho 0 aba.aro 0 aba.plana 0 aba.z 0 copa.z -.03 copa.longo 0 aba.s 1 estrela.x -.2 estrela.z .1 estrela.s 1")
    k(13.10, "estrela.x 0 estrela.z 0 estrela.y 0 copa.z 0", "para")
    # ---- a copa afina e estica: serpente, que vai ao fundo e vem ate a tela
    k(13.10, "copa.onda 0 copa.fase 0 copa.largo 1 copa.longo 0 copa.reta 0 corpo.gira 0 copa.raiz 0 copa.meio 0 copa.fr 0 copa.fm 0 copa.fp 0 corpo.tomba 0")
    k(13.30, "corpo.estica -.16 corpo.tomba 0 copa.bolo 0 copa.bola .86 corpo.y 0 corpo.x 0", "para")
    k(13.70, "copa.largo .42 copa.longo .60 copa.reta .9 copa.onda .8 corpo.estica 0 corpo.tomba 18 copa.raiz -14 copa.meio -10 copa.bolo .30")
    # a serpente roda em volta: direita, frente (grande), esquerda, fundo
    k(13.95, "copa.raiz 34 copa.meio 40 copa.fr -8 copa.fm -20")
    k(14.28, "copa.raiz 22 copa.meio 20 copa.fr 34 copa.fm 44 copa.fp -34 corpo.y .9 corpo.x -.05")
    k(14.52, "copa.raiz -20 copa.meio -24 copa.fr 38 copa.fm 50 copa.fp -46 copa.longo .74 corpo.y 1.3 copa.onda .5")
    k(14.85, "copa.raiz -26 copa.meio -36 copa.fr 0 copa.fm 4 copa.fp 0 corpo.y .2 corpo.x .34 copa.longo .54")
    k(15.12, "copa.raiz -6 copa.meio -6 copa.fr -38 copa.fm -36 copa.fp 24 copa.largo .46 copa.longo .60 copa.reta .9 copa.onda .8 corpo.tomba 14 corpo.y 0 corpo.x .05 copa.bolo .26 copa.bola .86")
    k(15.45, "copa.raiz 4 copa.meio 6 copa.fr 5 copa.fm 6 copa.fp 0 copa.largo 1.06 copa.longo -.08 copa.reta -.10 copa.onda 0 corpo.tomba 0 corpo.x 0 copa.bolo 0")
    k(15.70, "copa.fr 0 copa.fm 0 copa.raiz 0 copa.meio 0 copa.largo 1 copa.longo 0 copa.reta 0", "para")
    k(15.70, "copa.fase 900")
    # ---- derrete numa poca deitada no chao; a estrela puxa a ponta e ele volta
    k(15.95, "aba.onda 0 aba.plana 0 aba.s 1 aba.tomba 0 copa.largo 1 copa.longo 0 copa.z 0 estrela.x 0 estrela.z 0 estrela.y 0 corpo.z 0 copa.meio 0 copa.ponta 0")
    k(16.30, "copa.longo -.25 copa.largo 1.14 copa.ponta 46 copa.meio 26 corpo.tomba 5 aba.onda .3")
    k(16.80, "copa.longo -.88 copa.largo 1.06 copa.z -.24 copa.reta .8 copa.ponta 0 copa.meio 0 aba.plana 1 aba.onda 1.4 aba.s 1.20 aba.tomba 16 corpo.tomba 6 corpo.z .04")
    k(17.10, "estrela.x -.88 estrela.z -.46 estrela.y .5 copa.longo -.91 aba.s 1.22")
    k(17.30, "estrela.x -.94 estrela.z -.62 copa.longo -.91 copa.largo 1.04 aba.onda 1.2 copa.reta .9", "para")
    k(17.80, "estrela.x -1.0 estrela.z 1.86 estrela.y .3 copa.longo .52 copa.largo .52 aba.onda .8 aba.s 1.10 copa.reta .97 copa.z -.2")
    k(18.00, "estrela.z 1.98 copa.longo .57 copa.largo .50", "para")
    k(18.22, "copa.longo -.18 copa.largo 1.10 copa.reta 0 copa.z 0 aba.onda 0 aba.plana 0 aba.s 1 aba.tomba 0 corpo.tomba 0 corpo.z 0", "entra")
    k(18.12, "estrela.x -.95 estrela.z 2.10")
    k(18.38, "copa.longo .06 copa.largo .97")
    k(18.56, "copa.longo 0 copa.largo 1", "para")
    k(18.60, "estrela.x 0 estrela.z 0 estrela.y 0", "para")
    return M


def quadros(nome, lista, cel=320, colunas=8):
    """Folha de quadros da acao, para olhar o movimento."""
    sc = bpy.context.scene
    sc.render.resolution_percentage = round(cel / 960 * 100)
    os.makedirs(P.SAIDA, exist_ok=True)
    for i, f in enumerate(lista):
        sc.frame_set(f)
        sc.render.filepath = os.path.join(P.SAIDA, "_%s_%02d.png" % (nome, i))
        bpy.ops.render.render(write_still=True)
    sc.render.resolution_percentage = 100
    r = subprocess.run(["python", os.path.join(os.path.dirname(os.path.abspath(__file__)), "closes.py"), nome, str(len(lista)), str(colunas)], capture_output=True, text=True)
    print("FOLHA", nome, r.stderr[-300:])


def filma(de, ate, pasta="q"):
    sc = bpy.context.scene
    pasta = os.path.join(P.SAIDA, pasta)
    os.makedirs(pasta, exist_ok=True)
    sc.render.filepath, sc.frame_start, sc.frame_end = os.path.join(pasta, ""), de, ate
    bpy.ops.render.render(animation=True)
