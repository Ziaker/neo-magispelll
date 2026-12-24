"""Desenha as acoes do Mago com o giz da pagina, vistas pela camera do jogo.
Uso: python filma_mago_icone.py <pasta com mago.json> <passo> [acao ...]
Grava <pasta>/mv/<acao>/0000.jpg e a folha de quadros <pasta>/mv/<acao>.jpg"""
import base64, json, math, os, sys
from PIL import Image, ImageDraw
from playwright.sync_api import sync_playwright
HERE = os.path.abspath(sys.argv[1])
SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), *[".."] * 3, "docs", "art-previews", "icone-mago-2026-12-23")
K = .95
data = json.load(open(HERE + "/mago.json", encoding="utf-8"))
step = int(sys.argv[2])
names = sys.argv[3:] or [k for k in data if k != "rest"]

# camera do jogo: em (0,-9.6,2.6), olhando para (0,-1.05,1.75)
C, T = (0, -9.6, 2.6), (0, -1.05, 1.75)
d = [T[i] - C[i] for i in range(3)]
D = math.sqrt(sum(v * v for v in d))
F = [v / D for v in d]
U = [0, -F[2], F[1]]
def proj(p):
    q = [p[i] - C[i] for i in range(3)]
    z = sum(a * b for a, b in zip(q, F))
    return [round(q[0] / z * D / K, 4), round(-(q[1] * U[1] + q[2] * U[2]) / z * D / K, 4)]

def card(clip, f):          # f a partir de 1
    c, rel = data[clip], data[clip]["release"]
    if not rel:
        return None
    if f <= rel:
        v = c["frames"][f - 1]["card"]
        if not v:
            return None
        h, u = v
        # a cabeca do osso fica no centro da carta
        a = math.atan2(-u[0], -u[2])
        return h, a, h[1]
    t = (f - rel) / 8
    if t > 1:
        return None
    h, u = c["frames"][rel - 1]["card"]
    x, sp = c["land"]          # onde cai, em x, e o giro por quadro
    a = math.atan2(-u[0], -u[2]) + math.radians(sp) * (f - rel)
    return [h[0] + (x - h[0]) * t, h[1] - 3.4 * t, h[2] + (-.9 - h[2]) * t * (.35 + .65 * t)], a, h[1] - 3.4 * t

def cardpts(h, a):
    out = []
    for s, pts in ((1, [(-.31, -.44), (.31, -.44), (.31, .44), (-.31, .44)]), (0, [(-.14, .2), (-.14, -.2), (.14, .06), (.14, .2), (.14, -.2), (-.14, .06)])):
        out.append([proj([h[0] + (x * math.cos(a) + y * math.sin(a)) * K, h[1], h[2] + (-x * math.sin(a) + y * math.cos(a)) * K]) for x, y in pts])
    return out

pack = {}
for n in names:
    fr = []
    for i, f in enumerate(data[n]["frames"]):
        items = [{"i": j, "y": sum(v[1] for v in p) / len(p), "p": [proj(v) for v in p]} for j, p in enumerate(f["parts"])]
        c = card(n, i + 1)
        if c:
            o, r = cardpts(c[0], c[1])
            items.append({"i": 9, "y": c[2], "p": o, "r": r})
        fr.append(sorted(items, key=lambda q: -q["y"]))
    pack[n] = fr
rest = [[proj(v) for v in p] for p in data["rest"]]

html = open(SRC + r"\index.html", encoding="utf-8").read()
js = html[html.index("const ME="):html.index("// O rosto da Besta")] + html[html.index("// Contorno passado"):html.index("function icon(")]
js = js.replace("const p=put([u*ca-v*sa,u*sa+v*ca]);", "const p=put(q.m([u*ca-v*sa,u*sa+v*ca]));")
# numero de pontos do contorno sempre igual ao do repouso: o tremor nao muda com a pose
js = js.replace("s=Math.max(1,Math.round(d/(k*.07)))", "s=q.n[i]")
js += """
const R=__REST__,D=__DATA__,S=720,Kp=124;
const segs=P=>P.map((p,i)=>{const n=P[(i+1)%P.length];return Math.max(1,Math.round(Math.hypot(n[0]-p[0],n[1]-p[1])/.07))});
const N=R.map(segs),CARD=[[-.31,.44],[.31,.44],[.31,-.44],[-.31,-.44]];
function affine(A,B){ // melhor transformacao afim de A para B
 let n=A.length,ax=0,ay=0,bx=0,by=0;A.forEach((p,i)=>{ax+=p[0]/n;ay+=p[1]/n;bx+=B[i][0]/n;by+=B[i][1]/n});
 let xx=1e-6,xy=0,yy=1e-6,ux=0,uy=0,vx=0,vy=0;A.forEach((p,i)=>{const x=p[0]-ax,y=p[1]-ay,u=B[i][0]-bx,v=B[i][1]-by;xx+=x*x;xy+=x*y;yy+=y*y;ux+=u*x;uy+=u*y;vx+=v*x;vy+=v*y});
 const q=xx*yy-xy*xy,a=(ux*yy-uy*xy)/q,b=(uy*xx-ux*xy)/q,c=(vx*yy-vy*xy)/q,e=(vy*xx-vx*xy)/q;
 return([x,y])=>[a*(x-ax)+b*(y-ay)+bx,c*(x-ax)+e*(y-ay)+by]}
const cv=document.createElement('canvas');cv.width=cv.height=S;const g=cv.getContext('2d');
window.quadro=(n,f)=>{const boil=Math.floor(f/30*7)%3;g.fillStyle=VOID;g.fillRect(0,0,S,S);g.save();g.translate(S/2,S/2+62);
 for(const q of D[n][f]){
  if(q.i===9){part(g,{p:q.p,m:affine(CARD,q.p),n:segs(CARD)},Kp,'#efe7d6',boil,9);
   g.save();g.beginPath();q.r.forEach((p,i)=>i?g.lineTo(p[0]*Kp,p[1]*Kp):g.moveTo(p[0]*Kp,p[1]*Kp));g.strokeStyle=VOID;g.lineWidth=17;g.stroke();g.strokeStyle='#efe7d6';g.lineWidth=6;g.stroke();g.restore()}
  else{
   // respiro escuro em volta da estrela, para ela nao sumir no riscado do chapeu
   if(q.i===2){g.beginPath();q.p.forEach((p,i)=>i?g.lineTo(p[0]*Kp,p[1]*Kp):g.moveTo(p[0]*Kp,p[1]*Kp));g.closePath();g.fillStyle=g.strokeStyle=VOID;g.lineWidth=26;g.lineJoin='round';g.fill();g.stroke()}
   part(g,{p:q.p,m:affine(R[q.i],q.p),n:N[q.i]},Kp,ME,boil,q.i+1)}}
 g.restore();return cv.toDataURL('image/jpeg',.94)};
"""
js = js.replace("__REST__", json.dumps(rest)).replace("__DATA__", json.dumps(pack))
tmp = f"{HERE}/_{names[0]}.html"
open(tmp, "w", encoding="utf-8").write(f"<!DOCTYPE html><meta charset=utf-8><script>{js}</script>")
with sync_playwright() as p:
    br = p.chromium.launch(channel="msedge", headless=True)
    pg = br.new_page()
    pg.on("pageerror", lambda e: print("ERRO", e))
    pg.set_default_timeout(90000)
    pg.goto("file:///" + tmp.replace("\\", "/"))
    for n in names:
        os.makedirs(f"{HERE}/mv/{n}", exist_ok=True)
        ims = []
        for f in range(0, len(pack[n]), step):
            u = pg.evaluate("([n,f])=>quadro(n,f)", [n, f])
            path = f"{HERE}/mv/{n}/{f:04d}.jpg"
            open(path, "wb").write(base64.b64decode(u.split(",")[1]))
            im = Image.open(path).resize((230, 230))
            ImageDraw.Draw(im).text((6, 4), str(f + 1), fill=(255, 215, 107))
            ims.append(im)
        cols = 8
        sh = Image.new("RGB", (cols * 230, -(-len(ims) // cols) * 230))
        for i, im in enumerate(ims):
            sh.paste(im, (i % cols * 230, i // cols * 230))
        sh.save(f"{HERE}/mv/{n}.jpg", quality=88)
    print("ok", names, flush=True)
    os._exit(0)
print("ok", names)
