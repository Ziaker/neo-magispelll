"""Grava a Recuperacao Selvagem no jogo (demo=fera), um caso por vez, e monta uma folha de conferencia de cada um.
  python grava.py <pasta> [caso ...] [--cada n] [--a quadro --b quadro] [--larg n] [--col n]"""
import subprocess, sys, os, re, cv2, numpy as np
sys.stdout.reconfigure(encoding="utf-8")
G = __import__("os").path.expanduser("~/AppData/Local/opencode/tools/godot/Godot_v4.7.2-stable_win64_console.exe")
RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), *[".."] * 4))
CASOS = {"dela": "de=1", "dela_uma": "de=1 cartas=1", "dela_fundo": "de=1 onde=fundo", "dela_fora": "de=1 onde=fora", "dela_campo": "de=1 onde=campo", "dela_reage": "de=1 modo=reage",
         "sua": "de=0", "sua_uma": "de=0 cartas=1", "sua_fundo": "de=0 onde=fundo", "sua_reage": "de=0 modo=reage"}


def grava(pasta, caso):
    avi = os.path.join(pasta, caso + ".avi")
    opc = CASOS[caso].split()
    r = subprocess.run([G, "--path", RAIZ, "--rendering-method", "gl_compatibility", "--fixed-fps", "60", "--write-movie", avi, "--", "demo=fera", *opc, "rival=%d" % (1 if "de=1" in opc else 2)],
                       capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=180)
    log = r.stdout + r.stderr
    marcas = dict((a, int(b)) for a, b in re.findall(r"MARK (\w+) (\d+)", log))
    erros = [l for l in log.splitlines() if "ERROR" in l or "error" in l.lower() and "Parse" in l]
    open(avi[:-4] + ".txt", "w", encoding="utf-8").write(log)
    print(caso, marcas, "CONFERE" in log, *dict.fromkeys(erros), sep=" | ", flush=True)
    return avi, marcas


def folha(avi, a, b, cada, larg, col, corte=(.05, .97), saida=None):
    v = cv2.VideoCapture(avi)
    for _ in range(a):
        v.grab()
    L = []
    for i in range(a, b):
        ok, im = v.read()
        if not ok:
            break
        if (i - a) % cada == 0:
            h = im.shape[0]
            im = im[int(h * corte[0]):int(h * corte[1])]
            c = cv2.resize(im, (larg, int(larg * im.shape[0] / im.shape[1])), interpolation=cv2.INTER_AREA)
            cv2.putText(c, str(i), (4, 18), 0, .55, (255, 255, 255), 1)
            L.append(c)
    while len(L) % col:
        L.append(L[0] * 0)
    cv2.imwrite(saida or avi[:-4] + ".jpg", np.vstack([np.hstack(L[k:k + col]) for k in range(0, len(L), col)]), [cv2.IMWRITE_JPEG_QUALITY, 88])


if __name__ == "__main__":
    arg = lambda n, d: type(d)(sys.argv[sys.argv.index(n) + 1]) if n in sys.argv else d
    for q in [x for x in sys.argv[2:] if x in CASOS] or CASOS:
        avi, m = grava(sys.argv[1], q)
        folha(avi, arg("--a", 0) or m.get("magia", 0), arg("--b", 0) or max(m.values(), default=0) + 60, arg("--cada", 12), arg("--larg", 200), arg("--col", 10))
