"""Monta a pagina de revisao: copia os videos, extrai os quadros e escreve o index.html.

Uso: python build_review.py <pasta com mp4 e log> <pasta com as evidencias do Motion Lens> <pasta da pagina>
"""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

SRC, LENS, OUT = (Path(a) for a in sys.argv[1:4])
FPS = 60
LAUNCHES = [("Rasante", "Bate na ponta da mesa e corre rente a ela, arrancando o giz pelo caminho."),
            ("Giro", "Sai pela lateral, passa do meio da mesa rodopiando e volta."),
            ("Cometa", "Sobe até perto da câmera, trava no ar e despenca no slot.")]
LANDINGS = [("Cravar", "A quina entra na mesa, a carta vibra e tomba."),
            ("Onda", "Bate de chapa. A mesa ondula e as outras cartas pulam."),
            ("Redesenho", "Desfaz-se em giz e é desenhada de novo no slot, traço a traço.")]
HITS = [("golpe03", "Golpe de 3", "Só marca a mesa."), ("golpe10", "Golpe de 10", "A mesa racha."), ("golpe20", "Golpe de 20", "Arrebenta tudo. São 10 + 10, com o reforço.")]
# visao: (marca do turno, segundos depois dela), sempre sem o dedo do roteiro na tela
VIEWS = [("Alta", "reforco", 1.30), ("Inclinada", "foe2", -0.10), ("Baixa", "foe3", -0.10)]
ACTIONS = {"idle": "À espreita", "look": "Pensando", "throw_low": "Lança 1", "throw_spin": "Lança 2", "throw_high": "Lança 3", "react": "Susto", "laugh": "Venceu", "hurt": "Perdeu"}
# legenda: (video, marca do log, segundos depois dela)
STILLS = [("Rasante: o sulco no giz", "par11", "voce", 0.36), ("Giro no ar", "par22", "voce", 0.30), ("Cometa subindo", "par32", "voce", 0.15),
          ("Cometa travado no alto", "par32", "voce", 0.28), ("Cravada na mesa", "par11", "voce", 0.60), ("A onda passa por baixo das cartas", "par22", "voce", 0.70),
          ("A Besta arma o lançamento", "par12", "besta", 0.36), ("O cometa dela", "par32", "besta", 0.74), ("A carta sendo redesenhada", "par33", "voce", 0.77),
          ("O reforço aparece inteiro", "golpe20", "golpe", 0.55), ("O choque", "golpe20", "golpe", 1.42), ("A vencedora trava no alto", "golpe20", "golpe", 1.82),
          ("Quadro de impacto", "golpe20", "golpe", 2.03), ("O estrago de 20", "golpe20", "golpe", 2.40), ("A mesa em pedaços", "golpe20", "golpe", 3.10),
          ("O estrago de 10", "golpe10", "golpe", 1.65), ("O estrago de 3", "golpe03", "golpe", 1.20), ("A mesa volta ao normal", "golpe20", "golpe", 4.40)]

for d in ("video", "img"):
    (OUT / d).mkdir(parents=True, exist_ok=True)
    for old in (OUT / d).iterdir():
        old.unlink()


def ff(*args):
    subprocess.run(["ffmpeg", "-y", "-v", "error", *map(str, args)], check=True)


def marks(name):
    text = (SRC / f"{name}.log").read_text(encoding="utf-8", errors="ignore")
    return {m[0]: int(m[1]) / FPS for m in re.findall(r"MARK (\w+) (\d+)", text)}


def still(name, second, file, width=1080, quality=2):
    ff("-ss", f"{second:.3f}", "-i", SRC / f"{name}.mp4", "-frames:v", 1, "-vf", f"scale={width}:-1:flags=lanczos:in_color_matrix=bt709:out_color_matrix=bt601:out_range=pc,format=yuvj420p", "-q:v", quality, OUT / "img" / file)


def poster(name, second):
    still(name, second, f"{name}.jpg", 540, 3)


for name in ("turno", "besta"):
    shutil.copy2(SRC / f"{name}.mp4", OUT / "video" / f"{name}.mp4")
poster("turno", marks("turno")["lanca1"] + 0.4)
poster("besta", marks("besta")["idle"] + 1.0)
encode = ["-c:v", "libx264", "-preset", "medium", "-movflags", "+faststart"]
for h, _, _ in HITS:
    start = marks(h)["golpe"] - 0.40
    ff("-ss", f"{start:.3f}", "-i", SRC / f"{h}.mp4", *encode, "-crf", 18, "-c:a", "aac", "-b:a", "160k", OUT / "video" / f"{h}.mp4")
    poster(h, marks(h)["golpe"] + 0.45)
# Na grade sao 9 videos ao mesmo tempo: metade do tamanho, comecando no lancamento.
for a in range(1, 4):
    for b in range(1, 4):
        n = f"par{a}{b}"
        start = marks(n)["voce"] - 0.45
        ff("-ss", f"{start:.3f}", "-i", SRC / f"{n}.mp4", "-an", "-vf", "scale=540:-2:flags=lanczos", *encode, "-crf", 20, OUT / "video" / f"{n}.mp4")
        poster(n, marks(n)["voce"] + 0.30)


def figure(file, label):
    return f'<figure><a href="img/{file}" target="_blank"><img src="img/{file}" alt="{label}" loading="lazy"></a><figcaption>{label}</figcaption></figure>'


views = []
for label, mark, off in VIEWS:
    file = f"visao-{label.lower()}.jpg"
    still("turno", marks("turno")[mark] + off, file)
    views.append(figure(file, label))
figs = []
for i, (label, video, mark, off) in enumerate(STILLS, 1):
    still(video, marks(video)[mark] + off, f"{i:02d}.jpg")
    figs.append(figure(f"{i:02d}.jpg", label))
summary = json.loads((LENS / "resumo.json").read_text(encoding="utf-8"))
rows = []
for key, name in ACTIONS.items():
    d = summary[key]
    shutil.copy2(LENS / f"{key}_quadros.png", OUT / "img" / f"besta-{key}.png")
    rows.append(f'<tr><td>{name}</td><td>{d["quadros"]}</td><td>{d["chaves_por_osso"]}</td><td>{d["fora_dos_estalos"]}</td><td>{"cumprido" if not d["contrato"] else "; ".join(d["contrato"])}</td>'
                f'<td><a href="img/besta-{key}.png" target="_blank">ver todos</a></td></tr>')


def loop(name):
    return f'<video class="sync" src="video/{name}.mp4" poster="img/{name}.jpg" muted autoplay loop playsinline preload="metadata"></video>'


grid = ['<div></div>'] + [f'<div class="head"><b>Chegar {i}: {n}</b><span>{t}</span></div>' for i, (n, t) in enumerate(LANDINGS, 1)]
for a, (n, t) in enumerate(LAUNCHES, 1):
    grid.append(f'<div class="head side"><b>Lançar {a}: {n}</b><span>{t}</span></div>')
    grid += [f'<figure>{loop(f"par{a}{b}")}<figcaption>Lançar {a} + Chegar {b}</figcaption></figure>' for b in range(1, 4)]
hits = "".join(f'<figure><video class="sync" src="video/{v}.mp4" poster="img/{v}.jpg" controls muted autoplay loop playsinline preload="metadata"></video><figcaption><b>{n}</b><br>{t}</figcaption></figure>' for v, n, t in HITS)
play = '<a class="go" href="jogar/index.html" target="_blank">Jogar no navegador</a>' if (OUT / "jogar" / "index.html").exists() else ""

html = f'''<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Magispelll em rabisco: lançar, chegar e golpear</title><link rel="icon" href="data:,">
<style>
:root{{--bg:#08090B;--panel:#0F1116;--line:#262b36;--blue:#6BB6FF;--red:#FF6B6B;--text:#EFE7D6;--muted:#a9a498}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:17px/1.5 Georgia,serif}}
main{{max-width:1240px;margin:0 auto;padding:36px 22px 60px}}h1{{font-size:38px;margin:0 0 8px;color:var(--blue);text-wrap:balance}}
h2{{font-size:29px;margin:54px 0 6px;padding-top:22px;border-top:1px solid var(--line);color:var(--blue)}}h3{{font-size:23px;margin:0 0 8px;color:var(--red)}}
p{{margin:6px 0 14px;max-width:76ch}}.muted,figcaption{{color:var(--muted)}}figcaption{{font-size:14px;margin-top:6px}}figure{{margin:0}}
a{{color:var(--blue)}}video,img{{width:100%;display:block;border-radius:8px;background:#000}}video{{aspect-ratio:9/16}}
.hero{{display:grid;grid-template-columns:minmax(0,430px) minmax(0,1fr);gap:34px;margin-top:22px}}li{{margin:0 0 9px}}ul{{padding-left:20px;margin:0}}
.three{{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:22px}}.stills{{display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:14px}}
.grid{{display:grid;grid-template-columns:190px repeat(3,minmax(0,1fr));gap:16px 18px;align-items:center}}.head b{{display:block;color:var(--red);font-size:18px}}.head span{{font-size:14px;color:var(--muted)}}
.bar{{position:sticky;top:0;z-index:3;display:flex;flex-wrap:wrap;gap:10px;align-items:center;background:var(--bg);border-bottom:1px solid var(--line);padding:10px 0;margin-bottom:16px}}
button,.go{{font:inherit;font-size:15px;color:var(--text);background:var(--panel);border:1px solid var(--line);border-radius:8px;padding:8px 14px;cursor:pointer;text-decoration:none}}
button[aria-pressed=true]{{border-color:var(--blue);color:var(--blue)}}.go{{display:inline-block;background:var(--blue);color:#08090B;font-weight:bold;border:0;margin-top:12px}}
button:focus-visible,a:focus-visible{{outline:2px solid var(--blue);outline-offset:2px}}
.wrap{{overflow-x:auto}}table{{border-collapse:collapse;font-size:15px;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:7px 12px 7px 0;text-align:left}}th{{color:var(--muted);font-weight:normal}}
@media(max-width:820px){{.hero{{grid-template-columns:minmax(0,1fr)}}.stills{{grid-template-columns:repeat(auto-fill,minmax(130px,1fr))}}.head b{{font-size:15px}}.head span{{font-size:12px}}.grid{{grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}}.grid>div:first-child{{display:none}}.head.side{{grid-column:1/-1;margin-top:14px}}.three{{gap:10px}}h1{{font-size:30px}}}}
</style></head><body><main>
<h1>Lançar, chegar e golpear</h1>
<p>Gravado no protótipo em Godot, em rabisco, a 60 quadros por segundo. Você é o Mago, contra a Besta. Aguarda o seu julgamento.</p>
<div class="hero"><figure><video src="video/turno.mp4" poster="img/turno.jpg" controls playsinline preload="metadata"></video><figcaption>Turno completo, com som. Passa pelas 3 visões, pelas 3 + 3 versões e pelos golpes de 3, 10 e 20.</figcaption></figure>
<div><h3>O que mudou com o seu retorno</h3><ul>
<li>Só o rabisco ficou. Os outros três estilos saíram do protótipo.</li>
<li>As duas fileiras estão à mesma distância do meio da mesa.</li>
<li>Da mão até tocar a mesa, a carta leva de 0,50 a 0,60 s. Vale para você e para a Besta.</li>
<li>Da Besta só aparece o ícone. O modelo 3D, invisível, move os olhos, a boca e a carta na mão dela.</li>
<li>No combate não há ícone nenhum: só cartas e números.</li>
<li>As cartas se chocam no meio da mesa. O estrago cresce com o valor de quem vence e some quando o golpe acaba.</li>
<li>A câmera se aproxima no choque, treme no impacto e volta para a sua visão.</li>
<li>Carta oculta tem verso dos dois lados. Ela nunca mostra o valor, nem voando com os cacos.</li>
</ul>{play}</div></div>
<h2>Lançar e chegar</h2>
<p>Cada linha é um jeito de lançar e cada coluna é um jeito de chegar. Primeiro você, depois a Besta.</p>
<div class="bar"><span class="muted">Velocidade</span><button data-rate="1" aria-pressed="true">Normal</button><button data-rate="0.5" aria-pressed="false">Metade</button><button data-rate="0.25" aria-pressed="false">Um quarto</button><button id="again">Do começo</button></div>
<div class="grid">{"".join(grid)}</div>
<h2>O golpe</h2>
<p>O mesmo golpe com três valores. A velocidade escolhida acima vale aqui também.</p>
<div class="three">{hits}</div>
<h2>As 3 visões</h2>
<p>O botão "Visão" troca de uma para outra durante a partida.</p>
<div class="three">{"".join(views)}</div>
<h2>A Besta</h2>
<div class="hero"><figure><video src="video/besta.mp4" poster="img/besta.jpg" controls playsinline preload="metadata"></video><figcaption>As oito ações, com o nome no painel.</figcaption></figure>
<div><h3>Motion Lens e Direction Lines</h3>
<p>Cada ação usa poucas poses fortes, com estalos de 2 a 4 quadros. O Motion Lens sempre acusa esses estalos, que são de propósito. A coluna "fora dos estalos" conta o que sobrou de alerta alto ou médio no resto da ação.</p>
<div class="wrap"><table><tr><th>Ação</th><th>Duração (quadros)</th><th>Chaves por osso</th><th>Fora dos estalos</th><th>Contrato</th><th>Folha</th></tr>{"".join(rows)}</table></div>
<p class="muted">Contrato: duração certa, laço fechado e a mão no pico de velocidade no quadro em que solta a carta. Nas folhas, o corpo aparece em cinza só para conferência.</p></div></div>
<h2>Quadros</h2><div class="stills">{"".join(figs)}</div>
</main><script>
const vids=[...document.querySelectorAll('video.sync')],rates=[...document.querySelectorAll('[data-rate]')];
rates.forEach(b=>b.onclick=()=>{{rates.forEach(o=>o.setAttribute('aria-pressed',o===b));vids.forEach(v=>v.playbackRate=+b.dataset.rate)}});
document.getElementById('again').onclick=()=>vids.forEach(v=>{{v.currentTime=0;v.play()}});
// So toca o que esta na tela.
const io=new IntersectionObserver(es=>es.forEach(e=>e.isIntersecting?e.target.play():e.target.pause()),{{rootMargin:'200px'}});
vids.forEach(v=>io.observe(v));
</script></body></html>'''
(OUT / "index.html").write_text(html, encoding="utf-8")
print("ok", OUT / "index.html")
