"""Segundo ensaio, na dose do Anjo: copa e estrela sao desenho plano; so a aba muda de angulo; perspectiva inteira so no golpe."""
import anima as A

PARTES = []


class Bloco:
    """Um trecho do ensaio. Todo canal usado sai do repouso e volta a ele."""

    def __init__(self, M, dur, nome, titulo, par):
        self.M, self.t0, self.t1, self.usa = M, M.fim, M.fim + dur, set()
        PARTES.append((nome, self.t0, self.t1, titulo, par))
        M.fim = self.t1

    def k(self, t, txt, chega=""):
        self.usa |= set(txt.split()[::2])
        self.M.k(self.t0 + t, txt, chega)

    def fecha(self):
        for c in self.usa:
            v, ks = A.PADRAO.get(c, 0.0), self.M.c[c]
            ks.setdefault(self.t0 + .10, (v, ""))
            ks.setdefault(self.t1 - .10, (v, "para"))


def monta():
    PARTES.clear()
    M = A.Mov(30)
    M.fim = 0.0
    # ---- plano: balanca, pula e cai, so com curva, estica e amassa
    b = Bloco(M, 3.2, "pula", "Pula · desenho plano", "throw_low")
    k = b.k
    k(.55, "corpo.gira -13 corpo.x -.10 corpo.estica -.10 copa.raiz -6 copa.meio -12 copa.ponta -24")
    k(.95, "corpo.gira 9 corpo.x .06 corpo.z -.08 corpo.estica -.26 copa.raiz 8 copa.meio 14 copa.ponta 40 estrela.z -.05", "para")
    k(1.18, "corpo.gira -5 corpo.z .62 corpo.estica .24 copa.raiz -6 copa.meio -18 copa.ponta -52 copa.reta .35")
    k(1.38, "corpo.gira -9 corpo.z .78 corpo.estica .04 copa.ponta -30 copa.reta .1 estrela.z .85 estrela.gira 180")
    k(1.62, "corpo.gira 2 corpo.z .05 corpo.estica .16 copa.raiz 4 copa.meio 10 copa.ponta -40 copa.reta .3", "entra")
    k(1.72, "corpo.z -.12 corpo.estica -.34 copa.ponta 50 copa.meio 22 copa.reta 0 corpo.gira 4", "sai")
    k(1.96, "corpo.z .04 corpo.estica .09 copa.ponta -20 copa.meio -8 corpo.gira -3 estrela.z -.10 estrela.gira 360 corpo.x 0")
    k(2.22, "corpo.z 0 corpo.estica -.04 copa.ponta 9 copa.meio 3 corpo.gira 1 copa.raiz 0 estrela.z .05")
    k(2.60, "corpo.gira 0 corpo.estica 0 copa.ponta 0 copa.meio 0 estrela.z 0", "para")
    k(2.80, "estrela.gira 360")
    k(2.80 + 1 / 60, "estrela.gira 0", "salto")
    b.fecha()
    # ---- plano: a aba e a boca
    b = Bloco(M, 3.0, "ri", "Gargalha · desenho plano", "laugh")
    k = b.k
    k(.40, "aba.sorri .7 aba.abre .05 corpo.estica -.14 corpo.gira 4 copa.ponta 14")
    for i, t in enumerate((.72, 1.16, 1.60)):
        f = (1, .92, .80)[i]
        k(t, "aba.abre %.2f aba.sorri .5 copa.z %.2f copa.gira %.1f corpo.estica .08 corpo.z %.2f copa.ponta -26 estrela.z %.2f estrela.gira %d" % (.95 * f, .17 * f, -9 * f, .10 * f, .34 * f, -20 + 40 * (i % 2)))
        k(t + .22, "aba.abre %.2f aba.sorri .8 copa.z .02 copa.gira -2 corpo.estica -.12 corpo.z -.06 copa.ponta 22 estrela.z -.04" % (.36 * f))
    k(2.20, "aba.abre .12 aba.sorri .9 corpo.gira -5 copa.gira 0 copa.z 0 corpo.estica 0 corpo.z 0 copa.ponta 6 estrela.gira 0 estrela.z 0")
    k(2.50, "aba.sorri .85 aba.abre .06 corpo.gira -4")
    b.fecha()
    # ---- so a aba muda de angulo, embaixo da copa plana
    b = Bloco(M, 2.8, "susto", "Susto · só a aba vira", "react")
    k = b.k
    k(.34, "corpo.estica -.24 corpo.z -.06 copa.ponta 20", "para")
    k(.56, "corpo.estica .05 corpo.z .10 copa.z .92 copa.longo .22 copa.largo .92 copa.reta .55 copa.ponta -20 aba.tomba 78 aba.plana 1 aba.aro .72 aba.z .34 aba.s .92 estrela.x .28 estrela.z .62 estrela.gira 45")
    k(.70, "copa.z 1.0 copa.longo .10 copa.reta .3 aba.tomba 86 aba.s 1.0")
    k(1.10, "copa.z .96 copa.longo .04 copa.reta .25 aba.tomba 84 aba.s .97 aba.aro .72 aba.z .34 aba.plana 1 estrela.x .30 estrela.z .58 corpo.estica 0")
    k(1.42, "aba.tomba 0 aba.plana 0 aba.aro 0 aba.z 0 aba.s 1 copa.z .30 copa.gira 10 copa.longo .08 copa.reta 0")
    k(1.54, "copa.z -.06 copa.gira 13 corpo.estica -.16 corpo.z 0 copa.longo 0 copa.largo 1", "entra")
    k(1.60, "copa.ponta 26")
    k(1.78, "copa.z .05 copa.gira 9 corpo.estica .04 estrela.x .05 estrela.z .05 estrela.gira 0")
    k(1.92, "copa.ponta -6")
    k(2.18, "copa.ponta 0")
    k(2.10, "copa.gira 11 copa.z 0 corpo.estica 0 estrela.x 0 estrela.z 0")
    k(2.38, "copa.gira -4 copa.z .06")
    b.fecha()
    # ---- so a aba: olho
    b = Bloco(M, 3.0, "olho", "Vira olho · só a aba vira", "magic_q")
    k = b.k
    k(.50, "estrela.x -1 estrela.z -.72 estrela.y -.3 estrela.s .75 copa.z .12")
    k(.86, "aba.tomba 86 aba.plana 1 aba.aro .92 aba.olho 1 aba.z .42 copa.z 1.02 copa.longo -.30 copa.gira -7 estrela.z -.50 estrela.y .12 estrela.s 1.7 aba.s 1.12", "para")
    k(1.02, "aba.vira 0 aba.x 0 estrela.x -1 estrela.gira 0")
    k(1.22, "aba.vira -12 aba.x -.05 estrela.x -1.40 estrela.gira -14 copa.gira -11", "para")
    k(1.50, "aba.vira -12 aba.x -.05 estrela.x -1.40 estrela.gira -14")
    k(1.76, "aba.vira 12 aba.x .05 estrela.x -.60 estrela.gira 14 copa.gira 6", "para")
    k(2.00, "aba.vira 12 aba.x .05 estrela.x -.60 aba.tomba 86 estrela.s 1.7")
    k(2.08, "aba.tomba 8 estrela.s .5 copa.z .80", "entra")
    k(2.18, "aba.tomba 86 estrela.s 1.75 copa.z 1.05 aba.vira 0 aba.x 0 estrela.x -1 estrela.gira 0", "para")
    k(2.40, "aba.olho 1 aba.aro .92 aba.plana 1 aba.z .42 aba.tomba 86 estrela.s 1.6 estrela.z -.50 estrela.y .12 copa.z 1.0 copa.gira 0")
    k(2.75, "aba.tomba 0 aba.olho 0 aba.aro 0 aba.plana 0 aba.z 0 copa.z -.03 copa.longo 0 aba.s 1 estrela.x -.2 estrela.z .1 estrela.s 1 estrela.y .5")
    k(2.60, "estrela.y .75")
    b.fecha()
    # ---- plano: serpente que tenta pegar a estrela
    b = Bloco(M, 3.0, "serpente", "Vira serpente · desenho plano", "magic_k")
    k = b.k
    k(.34, "corpo.estica -.18 copa.onda 0 copa.fase 0", "para")
    k(.78, "copa.largo .44 copa.longo .58 copa.reta .9 copa.onda .9 corpo.estica 0 copa.raiz -26 copa.meio -30")
    k(1.10, "copa.raiz -30 copa.meio -46 copa.ponta -20 estrela.z 0 estrela.x 0", "para")
    k(1.34, "copa.raiz 34 copa.meio 74 copa.ponta 40 copa.onda .3 copa.longo .66")
    k(1.40, "estrela.x .06 estrela.z -.03 estrela.gira 0")
    k(1.52, "copa.raiz 38 copa.meio 84 copa.ponta 30 estrela.x .12 estrela.z .74 estrela.gira 90 estrela.s .85 estrela.y .5")
    k(1.80, "copa.raiz 22 copa.meio 34 copa.ponta -40 estrela.x -.10 estrela.z 1.02 estrela.gira 180 estrela.s 1 estrela.y .5 copa.onda .8")
    k(2.10, "copa.raiz -8 copa.meio -6 copa.ponta 10 copa.largo .46 copa.longo .55 copa.reta .9 copa.onda .8 estrela.x .10 estrela.z .60")
    k(2.46, "copa.raiz 4 copa.meio 6 copa.ponta 0 copa.largo 1.06 copa.longo -.08 copa.reta -.10 copa.onda 0 estrela.x 0 estrela.z 0 estrela.gira 360")
    k(2.80, "estrela.gira 360 copa.fase 700")
    k(2.80 + 1 / 60, "estrela.gira 0", "salto")
    b.fecha()
    # ---- poca: so a aba deita
    b = Bloco(M, 3.0, "poca", "Derrete · só a aba deita", "hurt")
    k = b.k
    k(.50, "copa.longo -.25 copa.largo 1.14 copa.ponta 46 copa.meio 26 aba.onda .3")
    k(1.00, "copa.longo -.86 copa.largo 1.06 copa.z -.24 copa.reta .8 copa.ponta 0 copa.meio 0 aba.plana 1 aba.onda 1.0 aba.s 1.20 aba.tomba 15 corpo.z .04")
    k(1.30, "estrela.x -.88 estrela.z -.46 estrela.y .5 copa.longo -.90 aba.s 1.22")
    k(1.50, "estrela.x -.94 estrela.z -.62 copa.longo -.90 copa.largo 1.04 aba.onda .9 copa.reta .9", "para")
    k(2.00, "estrela.x -1.0 estrela.z 1.86 estrela.y .3 copa.longo .52 copa.largo .52 aba.onda .6 aba.s 1.10 copa.reta .97 copa.z -.2")
    k(2.20, "estrela.z 1.98 copa.longo .57 copa.largo .50", "para")
    k(2.32, "estrela.x -.95 estrela.z 2.10")
    k(2.42, "copa.longo -.18 copa.largo 1.10 copa.z 0 aba.onda 0 aba.plana 0 aba.s 1 aba.tomba 0 corpo.z 0", "entra")
    k(2.56, "copa.reta 0")
    k(2.58, "copa.longo .06 copa.largo .97")
    k(2.76, "copa.longo 0 copa.largo 1", "para")
    k(2.68, "estrela.y .5")
    k(2.82, "estrela.x 0 estrela.z 0 estrela.y 0", "para")
    b.fecha()
    # ---- o golpe: a unica hora de perspectiva inteira
    b = Bloco(M, 3.4, "golpe", "Golpe · perspectiva inteira", "attack")
    k = b.k
    k(.25, "corpo.estica -.18 corpo.z -.08", "para")
    k(.55, "copa.z 1.05 corpo.estica .06 corpo.z 0 copa.y -.5 copa.longo .10 aba.tomba 0")
    k(1.05, "copa.y -4.2 copa.tomba 62 copa.reta .6 aba.tomba 80 aba.plana 1 aba.aro .86 aba.z .78 aba.s 1.12 corpo.estica 0 estrela.x .30 estrela.z .70")
    k(1.30, "copa.z .16 copa.y -5.0 copa.tomba 90 copa.reta .9 copa.largo 1.08 copa.longo -.22 aba.s 1.06", "para")
    k(1.52, "copa.y 3.6 copa.largo .72 copa.longo .36 copa.tomba 97 copa.z .88", "entra")
    k(1.55, "aba.s 1.06 estrela.x .30 estrela.z .74")
    k(1.65, "copa.y 4.2 copa.largo .84 copa.longo .22 copa.tomba 103 copa.z 1.06 aba.s 1.28", "sai")
    k(1.90, "estrela.x .34 estrela.z 1.16 copa.y 3.4 aba.s 1.08 copa.reta .7 copa.tomba 98 copa.longo .05 copa.largo .95")
    k(2.35, "estrela.x .24 estrela.z .80 copa.y .2 copa.z 1.25 copa.tomba 20 copa.reta .1 copa.largo 1 copa.longo .06 aba.tomba 40 aba.aro .4 aba.z .30 aba.s 1")
    k(2.70, "aba.tomba 0 aba.plana 0 aba.aro 0 aba.z 0 copa.tomba 0 copa.y 0 copa.reta 0")
    k(2.82, "copa.z -.07 corpo.estica -.14 copa.longo 0 estrela.x 0 estrela.z 0", "entra")
    k(3.02, "copa.z .04 corpo.estica .05")
    k(3.22, "copa.z 0 corpo.estica 0", "para")
    b.fecha()
    M.N = int(round(M.fim * 60)) + 1
    return M
