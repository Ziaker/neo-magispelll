"""exec no Blender com GESTOS, CRIA, NOVO (remonta o corpo), CONSERTA (segundos ou 0), LENTE (nome da medida ou ""), FOLHA (passo ou 0): cria, confere, mede no Motion Lens e desenha a folha."""
import json, os, time, traceback
exec(open((os.environ.get("NEO") or os.path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/glacial_blender/abre.py").read())
_t = time.time()
with casa.dentro(novo=NOVO, salva=CRIA or NOVO):
    try:
        if NOVO:
            C.monta()
        for _g in GESTOS:
            _t1 = time.time()
            if CRIA:
                g, av = A.cria(_g)
                erros, quietos = A.confere(_g)
                print("##", _g, g.N, *(av + erros), "parado " + str(quietos), sep=" | ")
                juntos = {}
                for f, a, b, p in A.choques(g.N):
                    juntos.setdefault(a + "+" + b, []).append((f, round(p, 2)))
                for par, v in juntos.items():
                    print("   encosta", par, v[0][0], "a", v[-1][0], "em %d quadros, ate %.2f" % (len(v), max(p for _, p in v)))
            if CONSERTA:
                print("  conserta", A.conserta(_g, CONSERTA))
            if LENTE:
                r = A.lente(_g)
                os.makedirs(A.SAIDA + "/medidas", exist_ok=True)
                json.dump({"nota": r["nota"], "geral": r["geral"], "alertas": [[a["quadro"], a["nivel"], a["texto"]] for a in r["principios"]["alertas"]], "nao_avaliado": r["principios"]["nao_avaliado"]},
                          open(A.SAIDA + "/medidas/%s-%s.json" % (_g, LENTE), "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=str)
                print("  nota %.1f" % r["nota"], r["contrato"] or "contrato ok")
                for k, v in r["geral"].items():
                    print("   ", k, sorted(set(v))[:12])
                for a in r["principios"]["alertas"]:
                    print("   ", a["quadro"], a["nivel"], a.get("tipo", a.get("codigo", "")), a["texto"][:170])
            if FOLHA:
                print("  folha", A.folha(_g, passo=FOLHA))
            print("  %.0f s" % (time.time() - _t1))
    except Exception:
        print(traceback.format_exc()[-1800:])
print("%.0f s" % (time.time() - _t))
