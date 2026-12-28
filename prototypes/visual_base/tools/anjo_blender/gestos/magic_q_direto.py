"""Visao Celestial sem a varredura (pedido do criador em 25/12/2026): o olho abre e ja foca na carta. E o magic_q aprovado,
sem o trecho em que a pupila percorre a mesa: nele o olho sai do centro e volta, entao as duas pontas se encaixam."""
import os
import runpy

G = runpy.run_path(os.path.join(os.path.dirname(__file__), "magic_q.py"), init_globals={"Gesto": Gesto})["G"]
DE, ATE = 32, 72                                       # quadros: olho aberto no centro; comeca a estreitar
for c, ks in G.canais.items():
    novo = {f: k for f, k in ks.items() if f <= DE}
    for f, k in ks.items():
        if f >= ATE:
            novo.setdefault(f - ATE + DE, k)
    G.canais[c] = novo
G.N -= ATE - DE
G.dur -= (ATE - DE) / 60
G.batida -= (ATE - DE) / 60
