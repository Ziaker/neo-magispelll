"""exec(open(...abre.py).read()) no Blender: deixa em C o corpo, em A o animador e em casa a cena propria da Besta Mandibulas."""
import sys
sys.dont_write_bytecode = True
P = (__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_mandibulas"
V = P.replace("besta_mandibulas", "mago_volume")
_antes = {m: sys.modules.pop(m, None) for m in ("casa", "corpo", "anima")}
sys.path[:0] = [P, V]
import casa
import corpo as C
import anima as A
casa.ARQ = P + "/mandibulas.blend"
for _m, _v in _antes.items():
    sys.modules.pop(_m, None)
    if _v:
        sys.modules[_m] = _v
sys.path.remove(P); sys.path.remove(V)
