"""A lanca do ataque: as quatro pedras em fila sao o cabo e o nariz e a ponta. Tudo no mundo: (direita, para cima, para quem ve), em unidades da cena.

L = Lanca(G, corpo)            corpo(t) -> (direita, cima, perto, gira, vira, tomba) do rosto
L.poe(ponta, rumo, ...)        escreve o nariz e as pedras; cada peca vai de casa para a lanca conforme preso(peca, t), de 0 a 1"""
from mathutils import Matrix, Vector

RAD, COMP = math.pi / 180, 1.24 * C.K                                # comprimento do nariz
PASSO = .245                                                         # de uma pedra a outra, no cabo
FILA = ("Carvao2", "Carvao3", "Carvao1", "Carvao4")                  # da ponta para o cabo
curvas = lambda tab: [liso({t: p[i] for t, p in tab.items()}) for i in range(len(next(iter(tab.values()))))]
passo = lambda t, a, b: (lambda u: u * u * (3 - 2 * u))(min(max((t - a) / (b - a), 0), 1))


def vetor(tab):
    f = curvas(tab)
    return lambda t: np.array([g(t) for g in f])


def olhos(G, tab):
    """{t: (x, z, gira, sx, sz, forma, quanto)} de cada olho"""
    for o, chaves in tab.items():
        for t, x, z, gira, sx, sz, forma, quanto in chaves:
            G.k(t, "%s.x %g %s.z %g %s.gira %g %s.sx %g %s.sz %g " % (o, x, o, z, o, gira, o, sx, o, sz) + " ".join("%s.%s %g" % (o, f, quanto if f == forma else 0) for f in ("fecha", "arregala", "bravo", "triste", "feliz")), "vai")


class Lanca:
    def __init__(self, G, corpo):
        self.G, self.corpo = G, corpo
        G.solto = {**{"Carvao%d" % i: 0 for i in (1, 2, 3, 4)}, "Nariz": 0, **G.solto}
        for j, c in enumerate("x z y gira vira tomba".split()):
            G.amostra("corpo." + c, 0, G.dur, lambda t, j=j: corpo(t)[j])

    def base(self, t):
        x, z, y, g, v, b = self.corpo(t)
        return np.array((x, z, y)), np.array(Matrix.Rotation(-g * RAD, 3, "Z") @ Matrix.Rotation(v * RAD, 3, "Y") @ Matrix.Rotation(b * RAD, 3, "X"))

    def casa(self, o, t):
        """onde a peca fica no rosto, no mundo"""
        p, R = self.base(t)
        x, y = C.CASA[o]
        return p + R @ np.array((x * C.K, -y * C.K, 0))

    def poe(self, ponta, rumo, preso, longo=lambda t: 1.0, grosso=lambda t: 1.0, junto=lambda t: 1.0, desvio=None, tam=None):
        """ponta(t): a ponta do nariz; rumo(t): do cabo para a ponta; longo e grosso: do nariz; junto: folga entre as pedras; desvio(o, t): soma ao lugar da peca; tam(o, t): tamanho da pedra"""
        G, N = self.G, self.G.N
        desvio, tam = desvio or (lambda o, t: 0), tam or (lambda o, t: 1.0)
        unit = lambda v: np.asarray(v, float) / max(np.linalg.norm(v), 1e-9)
        D, pos, dirs = [unit(rumo(f / FPS)) for f in range(N)], [], []
        for f in range(N):
            t, d = f / FPS, D[f]
            _, R = self.base(t)
            v = min(max(preso("Nariz", t), 0), 1)
            h = R @ np.array((0, -1.0, 0))
            a = math.acos(max(-1, min(1, float(h @ d))))                # do rumo de casa ao da lanca pelo caminho curto
            d2 = h if a < 1e-4 else unit(math.sin((1 - v) * a) * h + math.sin(v * a) * d) if a < 3.1 else unit(h * (1 - v) + d * v + np.array((.001, 0, .001)))
            pb = np.array(ponta(t)) - d * COMP * longo(t)
            pos.append(self.casa("Nariz", t) * (1 - v) + pb * v + desvio("Nariz", t))
            dirs.append(d2)
        # o nariz roda no proprio eixo so o preciso para manter a frente da hachura virada para quem ve (de costas ela e igual, entao meia volta serve)
        R_, M, rola, x = Matrix.Identity(3), [], [], 0.0
        for f in range(N):
            a = Vector(dirs[f - 1]) if f else Vector((0, -1, 0))
            R_ = a.rotation_difference(Vector(dirs[f])).to_matrix() @ R_
            M.append(R_.copy())
            d, z = dirs[f], np.array(R_.col[2])
            livre = 1 - d[2] ** 2                                         # apontado direto para quem ve nao ha frente: espera
            quer = np.array((0, 0, 1.0)) - d * d[2]
            delta = math.atan2(np.cross(z, quer) @ d, z @ quer)
            x += math.remainder(delta - x, math.pi) * min(1, livre * 1.2) * .5
            rola.append(x)
        sobra, n = math.remainder(delta - x, math.tau), 22
        rola = [r + sobra * (lambda u: u * u * (3 - 2 * u))(min(max((f - (N - 1 - n - 14)) / n, 0), 1)) for f, r in enumerate(rola)]
        ant = None
        for f in range(N):
            t = f / FPS
            pc, Rc = self.base(t)
            m = Matrix(Rc.T.tolist()) @ Matrix.Rotation(rola[f], 3, Vector(dirs[f])) @ M[f]
            e = m.to_euler("XYZ", ant) if ant else m.to_euler("XYZ")
            ant = e
            l = Rc.T @ (pos[f] - pc) - np.array((C.CASA["Nariz"][0] * C.K, -C.CASA["Nariz"][1] * C.K, 0))
            w = grosso(t)
            for c, v in (("x", l[0]), ("z", l[1]), ("y", l[2]), ("gira", -e.z / RAD), ("vira", e.y / RAD), ("tomba", e.x / RAD), ("s", w), ("sz", longo(t))):
                G.poe("nariz." + c, f + 1, v, "lin")
            for i, o in enumerate(FILA):
                v = min(max(preso(o, t), 0), 1)
                lugar = np.array(ponta(t)) - D[f] * (COMP * longo(t) + .10 + PASSO * i * junto(t))
                p = self.casa(o, t) * (1 - v) + lugar * v + desvio(o, t)
                l = Rc.T @ (p - pc) - np.array((C.CASA[o][0] * C.K, -C.CASA[o][1] * C.K, 0))
                k = o.lower()
                for c, x in (("x", l[0]), ("z", l[1]), ("y", l[2]), ("s", tam(o, t))):
                    G.poe(k + "." + c, f + 1, x, "lin")
