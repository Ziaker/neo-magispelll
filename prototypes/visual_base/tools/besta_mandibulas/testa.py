"""exec no Blender com GESTOS, CRIA, NOVO (remonta o corpo), LENTE, FOLHA (passo ou 0): cria, confere, mede no Motion Lens e desenha a folha."""
import time, traceback, json, os
exec(open((__import__("os").environ.get("NEO") or __import__("os").path.expanduser("~/.t3/projects/neo-magispelll")).replace("\\", "/") + "/prototypes/visual_base/tools/besta_mandibulas/abre.py").read())
_t = time.time()
with casa.dentro(novo=NOVO, salva=CRIA or NOVO):
    try:
        if NOVO:
            C.monta()
        for _g in GESTOS:
            _t1 = time.time()
            if CRIA:
                g, av = A.cria(_g)
                print("##", _g, g.N, *(av + A.confere(_g)), sep=" | ")
            if CONSERTA:
                print("  conserta", A.conserta(_g, CONSERTA))
            if LENTE:
                r = A.lente(_g)
                os.makedirs(A.SAIDA + "/medidas", exist_ok=True)
                json.dump({"nota": r["nota"], "geral": r["geral"], "alertas": [[a["quadro"], a["nivel"], a["texto"]] for a in r["principios"]["alertas"]], "nao_avaliado": r["principios"]["nao_avaliado"],
                           "squash": [[e.get("tipo"), e.get("pico")] for e in r["squash"]["eventos"]], "golpe": r["golpe"] and r["golpe"]["text"]}, open(A.SAIDA + "/medidas/%s-%s.json" % (_g, LENTE), "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=str)
                print("  nota %.1f" % r["nota"], r["contrato"] or "contrato ok", {k: sorted({f for f, _ in v})[:8] for k, v in r["geral"].items()})
                for a in r["principios"]["alertas"]:
                    print("   ", a["quadro"], a["nivel"], a.get("tipo", a.get("codigo", "")), a["texto"][:150])
                s = r["squash"]
                print("   squash", s["tem_squash_stretch"], [(e.get("tipo"), e.get("pico"), e.get("contato")) for e in s["eventos"]][:8], [a.get("texto", "")[:90] for a in s["alertas"]][:4], "falta", len(s["falta"]))
                if r["golpe"]:
                    print("   golpe", r["golpe"]["contact"], [l for l in r["golpe"]["text"].splitlines() if l.startswith("[")])
            if FOLHA:
                A.folha(_g, passo=FOLHA)
            print("  %.0f s" % (time.time() - _t1))
    except Exception:
        print(traceback.format_exc()[-1800:])
print("%.0f s" % (time.time() - _t))
