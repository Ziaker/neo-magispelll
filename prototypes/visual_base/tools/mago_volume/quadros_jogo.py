"""Quadros do Mago (desenho e gestos aprovados, cenas.py) para o protótipo da escolha de personagem, sem mudar nada neles.
O Mago ainda nao tem corpo no jogo: a tela mostra estes quadros. Ficam em debug/out/mago/<gesto>/, fora do Git.
    blender-py prototypes/visual_base/tools/mago_volume/quadros_jogo.py ri [primeiro] [ultimo]     gestos: ri, susto
    blender-py prototypes/visual_base/tools/mago_volume/quadros_jogo.py repouso      o icone parado, com os tres tremores do giz"""
import os
import sys

os.environ.setdefault("TEMP", "/tmp")
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, AQUI)
import bpy

bpy.ops.wm.read_factory_settings()
import casa
import cenas

nome = sys.argv[1]
SAI = os.path.join(AQUI, "../../../../debug/out/mago", nome)
os.makedirs(SAI, exist_ok=True)
open(os.path.join(AQUI, "../../../../debug/out/.gdignore"), "a").close()
with casa.dentro(salva=False) as sc:
    arm = next(o for o in sc.objects if o.type == "ARMATURE" and "Copa" in o.data.bones)
    cenas.grava(arm, "ri" if nome == "repouso" else nome)
    fim = cenas.usa(arm, "ri" if nome == "repouso" else nome)
    a, b = (int(sys.argv[2]) if len(sys.argv) > 2 else 1), min(fim, int(sys.argv[3]) if len(sys.argv) > 3 else fim)
    sc.render.resolution_percentage = 75
    sc.render.image_settings.compression = 40
    quais = range(a, b + 1)
    if nome == "repouso":
        sc.frame_set(1)
        arm.animation_data.action = None    # a pose do primeiro quadro fica; so o tremor muda com o tempo
        quais = (1, 10, 19)
    for q in quais:
        sc.frame_set(q)
        sc.render.filepath = os.path.join(SAI, "%04d.png" % q)
        bpy.ops.render.render(write_still=True)
    print("QUADROS", nome, a, b, "de", fim)
