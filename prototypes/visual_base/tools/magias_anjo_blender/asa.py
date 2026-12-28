"""Tira do modelo aprovado do Anjo o desenho da asa direita dele, em 2D, para os efeitos usarem a mesma asa.
Raiz em (0, 0), altura 1, y para cima. Cada ponto traz os pesos das sete juntas: braco, tres penas e as pontas delas."""
import base64, json, os, struct
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), *[".."] * 4)
JUNTAS = ["BracoD", "Pena1D", "Pena1bD", "Pena2D", "Pena2bD", "Pena3D", "Pena3bD"]
b = open(os.path.join(RAIZ, "assets/models/anjo.glb"), "rb").read()
j = json.loads(b[20:20 + struct.unpack("<I", b[12:16])[0]])
g = [json.loads(n["extras"]["giz"]) for n in j["nodes"] if "giz" in n.get("extras", {})][0]
d = np.frombuffer(base64.b64decode(g["pontos"]), dtype="<f4").reshape(-1, 16)
pai = {c: i for i, n in enumerate(j["nodes"]) for c in n.get("children", [])}


def mundo(i):
    n = j["nodes"][i]
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m if i not in pai else mundo(pai[i]) @ m


lugar = {n["name"]: mundo(i)[:2, 3] for i, n in enumerate(j["nodes"]) if n.get("name") in JUNTAS}
raiz = lugar["BracoD"]
contorno = [l for l in g["linhas"] if l[2] == 1 and l[3] > 0 and d[l[0], 0] > .7][0]
alto = np.ptp(d[contorno[0]:contorno[0] + contorno[1], 1])
quem = {g["ossos"].index(n): i for i, n in enumerate(JUNTAS)}
linhas = []
for l in g["linhas"]:
    p = d[l[0]:l[0] + l[1]]
    if p[:, 0].min() < .7 or (l[2] == 1 and l[3] == 0):
        continue
    passo = 2 if l[2] == 1 else 1
    pts = []
    for q in p[::passo]:
        x, y = (q[:2] - raiz) / alto
        pesos = [[quem[int(o)], round(float(w), 3)] for w, o in zip(q[4:8], q[8:12]) if w > .01]
        pts.append([round(float(x), 4), round(float(y), 4), pesos])
    linhas.append({"fecha": l[2] == 1, "pts": pts})
json.dump({"juntas": [[round(float(v), 4) for v in (lugar[n] - raiz) / alto] for n in JUNTAS], "linhas": linhas},
          open(os.path.join(RAIZ, "assets/spells/asa_do_anjo.json"), "w"), separators=(",", ":"))
print(len(linhas), sum(len(l["pts"]) for l in linhas))
