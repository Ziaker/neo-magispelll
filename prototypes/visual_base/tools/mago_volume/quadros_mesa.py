"""Quadros do Mago como oponente: os 15 gestos aprovados em 25/12/2026, sem mudar nada neles. Roda no Blender aberto, pelo Blender MCP:

    import quadros_mesa; quadros_mesa.comeca()          # volta na hora; termina quando existir debug/out/mago_mesa/FIM

O quadro e mais largo que o de julgamento, na mesma escala, para nada ser cortado na tela do jogo. Nos tres lancamentos a carta do
prototipo nao aparece: carta.json diz onde ela esta, e o jogo poe ali a de verdade. Susto e Gargalha ja estao em mago_quadros.res.
Depois: tools/empacota_mago_mesa.py e tools/empacota_mago_mesa.gd."""
import json
import os
import time

import bpy

import casa
import cenas
import corpo as C
import pecas
import quinze

SAI = os.path.join(casa.AQUI, "../../../../debug/out/mago_mesa")
FILA = ["olho", "golpe_estrela", "poca", "parado", "pensando", "dano", "j", "q", "canhao", "monstro_a", "monstro_b", "lancar1", "lancar2", "lancar3"]


def _prepara(nome):
    arm, arm2 = pecas.mago(), pecas.pecas()
    if nome in quinze.CENAS:
        n = quinze.monta(nome)
    else:
        n = cenas.monta(arm, nome)
        arm2.animation_data_clear()
        for p in arm2.pose.bones:
            p.scale = (0, 0, 0)
    if nome.startswith("lancar"):
        for o in arm2.children:
            if o.name.startswith(("Carta", "Face")):
                o.driver_remove("hide_render")
                o.hide_render = True
    os.makedirs(os.path.join(SAI, nome), exist_ok=True)
    return n


def comeca(fila=FILA):
    dentro = casa.dentro(salva=False)
    sc = dentro.__enter__()
    sc.render.resolution_x = sc.render.resolution_y = 1440
    sc.render.resolution_percentage = 75
    sc.camera.data.lens = 36 * C.DIST / (1440 / C.UNID)
    e, trilha = {"i": -1, "q": 0, "n": 0}, {}

    def passo():
        jan, fim = bpy.context.window_manager.windows[0], time.time() + 1
        with bpy.context.temp_override(window=jan, scene=sc, view_layer=sc.view_layers[0]):
            while time.time() < fim:
                if e["q"] >= e["n"]:
                    e["i"] += 1
                    if e["i"] >= len(fila):
                        json.dump(trilha, open(os.path.join(SAI, "carta.json"), "w"))
                        open(os.path.join(SAI, "FIM"), "w").close()
                        dentro.__exit__(None, None, None)
                        return None
                    e["q"], e["n"] = 0, _prepara(fila[e["i"]])
                e["q"] += 1
                nome = fila[e["i"]]
                sc.frame_set(e["q"])
                trilha.setdefault(nome, []).append([list(r) for r in pecas.pecas().pose.bones["Carta"].matrix])
                sc.render.filepath = os.path.join(SAI, nome, "%04d.png" % e["q"])
                bpy.ops.render.render(write_still=True)
        return .05

    bpy.app.timers.register(passo, first_interval=.5)
