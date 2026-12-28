"""O movimento das cinco magias do Anjo, uma ideia para cada. Cada peca e um osso com os canais x y z sx sy r.
z e quase sempre o caminho (0 = de onde sai, 1 = aonde chega); sx, sy, x, y e r sao tamanho, lugar e giro em volta dele.
Os tempos casam com os gestos dele ja aprovados: "gesto" diz em que instante do efeito o gesto comeca.
A curva escrita numa chave e a da chegada nela. exporta() grava tudo em assets/spells/anjo.json, a 60 quadros por segundo."""
import bpy, json, math, os
from mathutils import Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, *[".."] * 4, "assets", "spells", "anjo.json")
FPS = 60
CANAIS = "x y z sx sy r".split()
CURVA = {"vai": ("SINE", "EASE_IN_OUT"), "vai4": ("CUBIC", "EASE_IN_OUT"), "entra": ("CUBIC", "EASE_IN"), "cai": ("QUAD", "EASE_IN"),
         "sai": ("CUBIC", "EASE_OUT"), "lin": ("LINEAR", "AUTO")}


def T(texto):
    """'t canal valor canal valor curva | t ...' -> chaves"""
    out = []
    for passo in texto.split("|"):
        p = passo.split()
        curva = p.pop() if p[-1] in CURVA else "vai"
        out.append((float(p[0]), {p[i]: float(p[i + 1]) for i in range(1, len(p), 2)}, curva))
    return out


# O J vira duas argolas de giz. Uma pousa no baralho e puxa o As; a outra o devolve em cima da mao, e ele desce como pluma.
PORTAL = {
    "J": "0 sx 1 | .09 sx 1.10 sai | .32 sx .55 entra",
    "A": "0 z 0 sx 0 y .1 r 88 | .06 sx .10 | .20 sx 1.20 sai | .22 z -.05 r 80 | .48 z 1 sx .86 y .10 r 0 vai | .54 sx 1.12 sai | .62 sx 1 | .50 y .08 | .74 y 1 sai | .80 y .97 | .96 y 1.02 | 1.06 y 1 | 1.08 sx 1 | 1.13 sx 1.14 sai | 1.27 sx 0 entra",
    "C1": "0 y 0 sx 0 sy 1 | .58 y 0 sx 0 sy 1 | .66 y -.02 sy .94 | .76 sx 1 sy 1.05 | .74 y .22 vai | 1.02 y 1.62 vai | 1.02 sy 1.08",
}
FEITICOS = {
    "bencao": (2.45, 0, {
        **PORTAL,
        "B": "0 z 0 sx 0 r 88 | .06 sx .10 | .22 sx 1.20 sai | .24 z -.05 r 80 | .52 z 1 sx .84 r 15 vai | .59 sx 1.12 sai | .68 sx 1 | .90 sx 1 | .98 sx 1.05 | 1.20 sx 1 | 1.30 sx 1.10 sai | 1.46 sx 0 entra",
        "T1": "0 sy 0 | .56 sy 0 | .63 sy 1.25 sai | .70 sy 1 | 1.26 sy 1 | 1.38 sy 0 entra",
        "T2": "0 sy 0 | .62 sy 0 | .69 sy 1.25 sai | .76 sy 1 | 1.30 sy 1 | 1.42 sy 0 entra",
        "T3": "0 sy 0 | .70 sy 0 | .77 sy 1.25 sai | .84 sy 1 | 1.34 sy 1 | 1.46 sy 0 entra",
        "C2": "0 y 0 z 0 x 0 r 0 sx 1 sy 1 | .84 y 0 lin | 1.20 y 1.22 sai | 1.20 z 0 x 0 r 0 | 1.38 z .16 x .95 r 17 vai | 1.52 z .42 x .10 r 2 lin | 1.65 z .56 x -.72 r -13 sai | 1.78 z .78 x -.02 r -1 lin | 1.90 z .88 x .30 r 6 sai | 2.04 z 1 x 0 r 0 vai | 2.04 sx 1 sy 1 | 2.09 sx 1.07 sy .95 sai | 2.20 sx 1 sy 1",
        "P1": "0 z 0 x 0 r 0 sx 0 | 1.20 z 0 x -.5 r -30 sx 0 | 1.28 sx 1 sai | 1.44 z .18 x -1.15 r -62 | 1.66 z .44 x -.78 r -10 lin | 1.84 z .56 x -.55 r 20 sai | 2.00 sx 1 | 2.06 z .80 x -.85 r 2 | 2.20 sx 0 z .92 x -1.0 r -18",
        "P2": "0 z 0 x 0 r 0 sx 0 | 1.30 z 0 x .55 r 24 sx 0 | 1.38 sx .8 sai | 1.56 z .20 x 1.3 r 58 | 1.76 z .42 x 1.0 r 14 lin | 1.94 z .54 x .78 r -16 sai | 2.04 sx .8 | 2.14 z .74 x 1.02 r 2 | 2.26 sx 0 z .84 x 1.15 r 16"}),
    # Do lado dele quem devolve a carta e a propria aureola: a segunda argola voa ate ela.
    "bencao_dele": (2.95, .42, {
        **PORTAL,
        "B": "0 z 0 sx 0 r 88 | .06 sx .10 | .22 sx 1.20 sai | .24 z -.05 r 80 | .52 z 1 sx .66 r 50 cai | .59 sx .66 r 50 | .60 sx 0 lin",
        "C2": "0 z 0 x 0 r 0 sx .72 sy 1 | 2.30 z 0 r 0 sx .72 lin | 2.50 x -.4 r -10 sx .84 vai | 2.70 z 1 x 0 r 0 sx 1 vai | 2.73 sx 1.08 sy .94 sai | 2.84 sx 1 sy 1"}),
    # O Q vira a argola de um facho, que abre direto na carta certa, fecha o foco nela e a ergue. Se for magia, a aureola desce por ele e a tranca.
    "visao": (2.383, .25, {
        "Q": "0 sx 1 | .09 sx 1.10 sai | .30 sx .50 entra",
        "H": "0 z 0 sx 0 r 0 | .07 sx .10 | .21 sx 1.15 sai | .27 sx 1 z -.05 r 0 | .56 z 1 sx .92 r 1 vai | .67 sx 1.12 sai | .77 sx 1 | .97 sx .74 | 1.03 sx .72 | 1.12 sx 1.24 sai | 1.25 sx 1.08 | 1.63 sx 1.08 | 1.71 sx 1.16 sai | 1.97 sx 0 entra",
        "F": "0 sx .10 sy 0 | .62 sx .10 sy 0 | .74 sx 1 sy 1 sai | .77 sx 1 | .97 sx .50 vai | 1.04 sx .46 | 1.13 sx 1.22 sai | 1.27 sx 1 | 1.35 sy 1 | 1.57 sy 0 vai",
        "C": "0 z 0 sx 0 sy 1 r 0 y 0 | 1.033 z 0 sx 0 r 0 | 1.083 z -.03 | 1.323 z 1 sx 1 r 3 vai | 1.373 z .98 sy 1 r 2 | 1.413 sy .93 r -3 sai | 1.503 sy 1.03 r 1.5 | 1.593 sy 1 r 0 | 1.853 z .98 sx 1 | 1.933 z 1.04 | 2.213 z 0 r 0 cai | 2.263 sy .96 sai | 2.353 sy 1",
        "L": "0 z 0 sx 0 r -12 y 0 | 1.153 z 0 sx .30 r -12 lin | 1.323 z 1 sx 1.42 r 24 vai | 1.383 sx .94 r 10 entra | 1.423 sx .86 r 7 sai | 1.503 sx 1 r 10 | 1.583 sx .96 r 9 | 1.733 sx .96 y 0 r 9 | 1.783 sx 1.02 y 0 sai | 1.903 sx .25 vai | 1.993 sx .21 y 1 r 0 vai"}),
    # O K cria asas e vira a vaga de mais uma carta deitada: encosta em cada slot e fica ao lado da fileira.
    "reforco": (2.35, 0, {
        "V": "0 z 0 y 0 sx 0 sy 1 r 0 | .10 y -.05 sy .95 | .30 y .10 sy 1.03 | .40 y -.04 | .42 z 0 sx 0 r 0 | .68 z 1 sx 1 r 14 vai4 | .55 y .36 sai | .68 y 0 cai | .70 sy .84 sai | .72 z 1.02 r 0 | .78 y .42 sai | .90 z 2 r 0 y 0 cai | .78 sy 1.05 r 10 | .92 sy .84 sai | .94 z 2.02 r 0 | 1.00 y .42 sy 1.05 r 10 sai | 1.12 z 3 r 0 y 0 cai | 1.14 sy .84 sai | 1.16 z 3.02 | 1.24 y .60 sy 1.05 r 12 sai | 1.46 z 4 y 0 r 0 cai | 1.49 sy .78 sai | 1.58 sy 1.07 | 1.68 sy 1",
        "W": "0 x 0 sx 0 sy 1 | .12 sx 0 x -20 | .32 sx 1.12 x 42 sai | .40 sx 1 x 46 | .52 x -30 | .62 x 30 | .75 x -26 | .84 x 32 | .97 x -26 | 1.06 x 32 | 1.20 x -30 | 1.34 x 38 | 1.46 x 24 | 1.52 x -8 sai | 1.62 x 12 sx 1 | 1.86 sx 0 x -34 entra",
        "M1": "0 sy 0 | .67 sy 0 | .68 sy 1 lin | 1.10 sy 0", "M2": "0 sy 0 | .89 sy 0 | .90 sy 1 lin | 1.32 sy 0", "M3": "0 sy 0 | 1.11 sy 0 | 1.12 sy 1 lin | 1.54 sy 0"}),
    # O brasao do gesto, no slot: a aureola e a borda, as asas os portoes, os tres tracos a coroa. Fecha em pe e bate deitado na carta.
    "brasao": (1.76, 0, {
        "M": "0 sx 1 | .08 sx .95 | .17 sx 1.10 sai | .34 sx 1",
        "A": "0 z 0 sx 0 y 1 sy 0 r 0 | .10 z 0 sx .1 lin | .20 sx .62 sai | .14 z 0 | .46 z 1 sx 1.10 vai4 | .53 sx .98 | .60 sx 1 | .67 sx 1.07 sai | .78 sx 1 | .46 y .97 | .60 y 1.05 | .78 y .98 sy 0 | .94 y 1.20 sy -.10 sx 1.05 | 1.11 y 0 sy 1 sx .98 entra | 1.15 sx 1.10 sai | 1.28 sx 1 | 1.46 sx 1",
        "G": "0 x 1 sx 0 r 0 | .24 x 1.1 sx 0 r 30 | .39 x 1 sx 1.06 r 22 sai | .46 x 1.10 sx 1 r 28 | .64 x 0 r 0 entra | .68 x -.05 r -3 sai | .78 x 0 r 0 | 1.11 x 0 | 1.15 x .05 r 3 sai | 1.26 x 0 r 0 | 1.44 sx 1 x 0",
        "T1": "0 y 1 sy 0 | .40 y 1.5 sy 0 | .50 y 1.3 sy 1.1 sai | .65 y 1.4 | .71 y 0 sy 1 entra | .75 y -.12 sy .8 sai | .84 y 0 sy 1 | 1.46 sy 1 | 1.66 sy 0 entra",
        "T2": "0 y 1 sy 0 | .44 y 1.5 sy 0 | .54 y 1.3 sy 1.1 sai | .72 y 1.4 | .78 y 0 sy 1 entra | .82 y -.12 sy .8 sai | .90 y 0 sy 1 | 1.50 sy 1 | 1.70 sy 0 entra",
        "T3": "0 y 1 sy 0 | .48 y 1.5 sy 0 | .58 y 1.3 sy 1.1 sai | .79 y 1.4 | .85 y 0 sy 1 entra | .89 y -.12 sy .8 sai | .96 y 0 sy 1 | 1.54 sy 1 | 1.74 sy 0 entra",
        "B": "0 sy 0 sx 0 | 1.42 sy 0 | 1.43 sy 1 sx .2 lin | 1.66 sx 1 sai"}),
    # Cada 3 solta um pulso, que devolve um slot do outro, e poe um aro no sol. O sol desce na mao e abre mais um lugar.
    "sol": (3.75, -.40, {
        **{"C%d" % (i + 1): "0 y 0 sx 1 sy 0 | %.2f y -.02 sx .96 sy .2 | %.2f y .30 sx 1.08 sy 1 sai | %.2f y .16 sx 1 sy .55 | 1.80 y .16 sy .55 | 2.02 y .34 sy 1" % (t - .12, t + .07, t + .34) for i, t in enumerate((.38, .94, 1.58))},
        **{"P%d" % (i + 1): "0 sx 0 sy 0 | %.2f sx .10 sy 0 | %.2f sy 1 sx .22 lin | %.2f sx 1 sai | %.2f sy 0" % (t - .01, t + .02, t + .52, t + .54) for i, t in enumerate((.38, .94, 1.58))},
        **{"H%d" % (i + 1): "0 z 0 sx 0 | %.2f z 0 sx 0 | %.2f sx %.2f sai | %.2f z 1 sx %.2f vai4 | %.2f sx %.2f sai | %.2f sx %.2f" % (t, t + .10, r * .8, t + .36, r * .92, t + .42, r * 1.14, t + .54, r)
           + (" | 2.00 sx %.2f | 2.18 sx %.2f sai | 2.30 sx %.2f" % (r, junto * 1.03, junto) if junto < 1 else "")  # completo, os aros se juntam na borda: disco, e nao alvo
           for i, (t, r, junto) in enumerate(((.38, .46, .78), (.94, .73, .89), (1.58, 1.0, 1.0)))},
        **{"R%d" % (i + 1): "0 sy 0 | %.2f sy 0 | %.2f sy 1.25 sai | %.2f sy 1 | %.2f sy 1 | %.2f sy 1.55 | %.2f sy 1 | 2.56 sy 1 | 2.80 sy .2 entra" % (1.94 + i * .05, 2.02 + i * .05, 2.10 + i * .05, 2.12 + i * .075, 2.19 + i * .075, 2.31 + i * .075) for i in range(3)},
        "S": "0 z 0 y 0 sx 1 r 0 | 1.94 sx 1 r 0 | 2.02 sx 1.10 sai | 2.14 sx 1 | 2.44 z 0 y 0 sx 1.06 r 0 | 2.54 y -.12 sx 1.12 r -10 sai | 2.86 z 1 y 0 sx .30 r 60 entra | 2.90 sx .30 r 60 | 2.98 sx 0 r 64",
        "V": "0 z 0 sx 0 sy 0 | 2.56 z 0 | 2.86 z 1 vai | 2.85 sy 0 sx .6 | 2.90 sy .3 sx 1.16 sai | 3.02 sx .97 | 3.14 sx 1 sy 1 | 3.42 sy 1 | 3.70 sy 0"}),
}
# O Motion Lens mede um corpo por vez: as pecas que voam de verdade sao medidas uma a uma.
MEDIR = {"bencao": "A B C1 C2 P1", "bencao_dele": "A B C2", "visao": "H F C L", "reforco": "V W", "brasao": "A G T1", "sol": "C1 H1 R1 S"}
ESCALA = {"x": .3, "y": .5, "z": 1.0}  # o quanto cada canal anda no Blender, para o Motion Lens medir um voo de verdade


def cena(ossos, nome="MagiasAnjo"):
    sc = bpy.data.scenes.new(nome)
    sc.render.fps = FPS
    arm = bpy.data.objects.new(nome, bpy.data.armatures.new(nome))
    sc.collection.objects.link(arm)
    janela = bpy.context.window
    antes = janela.scene
    try:
        janela.scene = sc
        sc.view_layers[0].objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        for n in ossos:
            b = arm.data.edit_bones.new(n)
            b.head, b.tail = (0, 0, 0), (0, 0, .5)
        bpy.ops.object.mode_set(mode="OBJECT")
    finally:
        janela.scene = antes
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
    return sc, arm


def curvas(act):
    return [c for l in act.layers for s in l.strips for b in s.channelbags for c in b.fcurves]


def anima(arm, nome):
    fim, gesto, pecas = FEITICOS[nome]
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = act = bpy.data.actions.new("magia_" + nome)
    for p in arm.pose.bones:
        p.matrix_basis = Matrix()
        for c in CANAIS:
            p[c] = 0.0
    chegada = {}
    for osso, texto in pecas.items():
        p = arm.pose.bones[osso]
        for t, vals, curva in T(texto):
            for c, v in vals.items():
                p[c] = v
                q = round(t * FPS + 1, 3)
                p.keyframe_insert('["%s"]' % c, frame=q)
                chegada.setdefault((osso, c), {})[q] = curva
    por = {}
    for fc in curvas(act):
        osso, c = fc.data_path.split('"')[1], fc.data_path.split('"')[-2]
        por[(osso, c)] = fc
        ks = fc.keyframe_points
        for a, b in zip(ks, ks[1:]):
            a.interpolation, a.easing = CURVA[chegada[(osso, c)][round(b.co.x, 3)]]
    quadros = int(round(fim * FPS)) + 1
    linhas = {}
    for osso in pecas:
        linhas[osso] = [[round(por[(osso, c)].evaluate(q + 1), 4) if (osso, c) in por else 0.0 for c in CANAIS] for q in range(quadros)]
        posa(arm.pose.bones[osso], linhas[osso])
    act.frame_range = (1, quadros)
    return act, {"fim": fim, "gesto": gesto, "pecas": linhas}


def posa(p, linhas):
    """Os canais viram a pose do osso, quadro a quadro, para ver e medir no Blender."""
    for q, (x, y, z, sx, sy, r) in enumerate(linhas):
        p.location = (x * ESCALA["x"], y * ESCALA["y"] + z * ESCALA["z"], 0)
        p.scale = (max(sx, .001), max(sy if sy > 0 else 1, .001), max(sx, .001))
        p.rotation_euler = (0, 0, math.radians(r))
        for d in ("location", "scale", "rotation_euler"):
            p.keyframe_insert(d, frame=q + 1)


def lente(sc, arm, act):
    import motion_lens as L
    arm.animation_data.action = act
    if act.slots:
        arm.animation_data.action_slot = act.slots[0]
    janela = bpy.context.window
    antes = janela.scene
    try:
        janela.scene = sc
        sc.frame_start, sc.frame_end = 1, int(act.frame_range[1])
        sc.motion_lens_ground_z = -10.0
        sc.motion_lens_analyze_color = False
        sc.motion_lens_output_dir = os.path.join(bpy.app.tempdir, "magias_anjo")
        os.makedirs(sc.motion_lens_output_dir, exist_ok=True)
        sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": sc.frame_end})
        r = L.analyze_motion(bpy.context, armature_name=arm.name, profile="STYLIZED_CARTOON", use_cache=False, max_issues=200)
    finally:
        janela.scene = antes
    al = {}
    for i in r.all_issues:
        if i.severity in ("ALTO", "MEDIO"):
            al.setdefault("%s %s" % (i.severity, i.kind), []).append((i.frame, i.bone))
    return r.overall_score and round(r.overall_score, 1), al


def apaga(sc, arm):
    d = arm.data
    bpy.data.objects.remove(arm)
    bpy.data.armatures.remove(d)
    bpy.data.scenes.remove(sc)


def tudo(medir=True):
    """Cria a cena, anima, mede, exporta e apaga tudo o que criou: o arquivo aberto fica como estava."""
    antes = set(bpy.data.actions)
    sc, arm = cena(sorted({p for _, _, ps in FEITICOS.values() for p in ps}))
    so, um = cena(["Hips"], "MagiasAnjoUma")
    dados, notas = {}, {}
    try:
        for n in FEITICOS:
            dados[n] = anima(arm, n)[1]
            for peca in MEDIR[n].split() if medir else []:
                ad = um.animation_data or um.animation_data_create()
                ad.action = act = bpy.data.actions.new("uma_" + n + "_" + peca)
                linhas = dados[n]["pecas"][peca]
                viva = [q for q, l in enumerate(linhas) if l[3] > .05 or l[4] > .05]  # antes de nascer e depois de sumir nao ha o que medir
                posa(um.pose.bones["Hips"], linhas[viva[0]:viva[-1] + 1])
                act.frame_range = (1, viva[-1] - viva[0] + 1)
                notas[n + "." + peca] = (viva[0],) + lente(so, um, act)
        with open(SAIDA, "w", encoding="utf-8") as h:
            json.dump(dados, h, separators=(",", ":"))
    finally:
        apaga(sc, arm)
        apaga(so, um)
        for a in set(bpy.data.actions) - antes:
            bpy.data.actions.remove(a)
    return notas
