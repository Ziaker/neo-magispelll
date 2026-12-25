"""Lancar 2, bambole: a carta salta de dentro da aureola e gira em volta dela, uma volta e meia, cada vez mais depressa, por
tras e pela frente. Os tracos pulam corda cada vez que ela passa por tras; as asas abrem espaco. Ela escapa pela direita, a
aureola segue rebolando, tonta, ate as asas a segurarem pelos dois lados; ai ela abre os bracos e sorri, como se fosse tudo de proposito."""
import math

from corpo import E0, REST, curve, smooth

SAI = 4.5                                                # a carta deixa a boca da aureola e entra na roda
FI = [(SAI, 215, "c"), (7.2, 318, "c"), (9.6, 440, "c"), (11.8, 590, "c"), (13, 694, "c"), (14, 736, "s")]


def _fi(t):
    """Volta da carta em graus: 0 = na frente, 90 = na direita, 180 = atras."""
    return float(curve(FI, [t])[0])


def _card(t, p):
    if t < 2:
        return None
    h = p["halo"]
    f = math.radians(_fi(max(t, SAI)))
    x, u, z = .92 * math.sin(f), .09 - .67 * math.cos(f), 1.25 * math.cos(f)
    g = math.radians(p["hr"] * .6)
    x, u = x * math.cos(g) + u * math.sin(g), u * math.cos(g) - x * math.sin(g)
    giro = 100 + math.degrees(f) - 400
    if t < SAI:                                          # sobe de dentro da boca
        w = float(smooth((t - 2) / (SAI - 2)))
        k = min(1, max(0, (t - 3.4) / 1.1)) ** 1.5
        return h[0] + x * k, h[1] - .62 * (1 - w) + w * u, z * k, giro * k - 4 * (1 - k), 1, 1 if t < 3.75 else 0
    return h[0] + x, h[1] + u, z, giro, 1, 0


def _roda():
    """O rebolado: segue a carta e, depois que ela escapa, sobra, tonto."""
    out = []
    t = 5.0
    while t < 24:
        if t <= 14:
            f, a = _fi(t), min(1, (t - 4) / 3)
        else:
            f, a = 736 + 62 * (t - 14) - 1.3 * (t - 14) ** 2, 1.5 - .055 * (t - 14)
        r = math.radians(f)
        out.append((t, dict(hr=17 * a * math.sin(r), hx=.17 * a * math.sin(r - .7), ho=29 + 9 * a * math.cos(r), hup=.10 + .04 * a * math.cos(r))))
        t += .8
    return out


CLIP = {
    "n": 42, "release": 14, "land": (1.7, 30), "card": _card,
    "keys": [
        (0, dict(REST)),
        # fecha o olho e se encolhe, asas juntas
        (2, dict(ho=5, hup=-.10, st=-.12, up=-.05, sg=-.04, wx=-.02, wf=-16, wb=-14)),
        # abre a boca: a carta salta
        (4, dict(ho=33, hup=.10, st=.10, up=0)), (6, dict(st=0)),
        # as asas abrem espaco
        (5, dict(wx=.76, wf=26, wb=16, wn=12, wup=.02)), (14, dict(wx=.76, wf=34, wb=10, wn=10)),
        # pulam corda: ela passa por tras em 4 e em 11
        (2.6, dict(aup=0, bup=0, cup=0)),
        (4.6, dict(aup=.72, bup=.80, cup=.72, ax=-.10, cx=.10)), (7.6, dict(aup=.28, bup=.32, cup=.30)),
        (10.6, dict(aup=.80, bup=.86, cup=.74)), (14.5, dict(aup=.20, bup=.24, cup=.40)),
        *_roda(),
        (16, dict(aup=.12, bup=.14, cup=.30, ax=-.04, cx=.10, sg=0)), (18, dict(sg=.12)),
        # as asas a seguram pelos dois lados: para de uma vez, de olho fechado
        (19.5, dict(wx=.72, wf=30, wt=0, wn=10, wb=10)),
        (24, dict(wx=.21, wf=20, wt=170, wn=0, wb=0, wup=0), "i"),
        (24.4, dict(hr=0, hx=0, ho=4, hup=0, hq=0), "i"), (25.2, dict(hq=-.05)), (27.5, dict(hq=0)),
        (23.4, dict(aup=.20, bup=.24, ax=.07, cup=.36, cx=.10)), (26, dict(aup=0, ax=0), "y"), (27, dict(bup=0), "y"), (24.4, dict(cup=.36, cx=.10)), (29, dict(cup=0, cx=0), "y"), (24.4, dict(sg=.10)),
        (30, dict(wx=.21, wf=20, wt=170, wb=0, ho=4, hb=0, sg=.10, hup=0, st=0, wn=0)),
        # pronto: abre os bracos e sorri para a plateia
        (31, dict(st=-.05)), (33.4, dict(wx=.30, wf=-22, wt=0, wb=14, wn=14, ho=E0 + 6, hb=.12, hup=.05, sg=.14, st=.05)),
        (37, dict(wx=.28, wf=-20, wb=12, wn=12, ho=E0 + 5, hb=.11, hup=.04, sg=.12, st=0)),
        (42, dict(REST)),
    ],
}
