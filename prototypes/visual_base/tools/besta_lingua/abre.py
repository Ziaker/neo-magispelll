"""exec(open(...abre.py).read()) no Blender: recarrega os modulos da lingua e deixa em A o besta_anima, sem sujar os modulos do Mago."""
import sys
import types
sys.dont_write_bytecode = True
P = (__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_lingua"
MEUS = ("casa", "besta_anima", "lingua", "giz")
for m in MEUS:
    sys.modules.pop(m, None)
sys.path[:] = [P] + [p for p in sys.path if p != P]
try:
    import cv2
except ImportError:                       # giz.py so usa o OpenCV para desenhar, o que nao acontece aqui
    sys.modules["cv2"] = c = types.ModuleType("cv2")
    c.setNumThreads, c.LINE_AA, c.falso = lambda n: None, 16, True
import besta_anima as A
import lingua, giz
sys.path.remove(P)
if getattr(sys.modules["cv2"], "falso", False):
    del sys.modules["cv2"]
