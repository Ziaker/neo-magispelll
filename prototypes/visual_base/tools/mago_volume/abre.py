"""Recarrega os modulos do corpo no Blender aberto."""
import sys
P = (__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/mago_volume"
sys.dont_write_bytecode = True
if P in sys.path:
    sys.path.remove(P)
sys.path.insert(0, P)
for m in ("casa", "corpo", "prova", "anima", "ensaio", "dose", "ato", "cenas", "lente", "pecas", "quinze"):
    sys.modules.pop(m, None)
