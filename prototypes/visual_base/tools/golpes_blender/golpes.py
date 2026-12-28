"""Os golpes que tiram uma vida: tres do Anjo, tres do Mago e tres do Mosqueteiro.
Cada peca e um osso. Lugar: x para o lado, y para cima, em volta do alvo, e z o caminho de quem bate (0) ao alvo (1).
Tamanho e lugar sao em fracoes do alcance do golpe, para o mesmo movimento servir no rosto do oponente e na sua tela.
exporta() grava as curvas em assets/models/golpes.json, a 60 quadros por segundo; o traco de giz e do jogo."""
import bpy, json, math, os
from mathutils import Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
FPS = 60
OSSOS = ["A", "P1", "P2", "P3", "P4", "P5"]
CANAIS = "x y z sx sy r".split()
CURVA = {"vai": ("SINE", "EASE_IN_OUT"), "entra": ("CUBIC", "EASE_IN"), "sai": ("CUBIC", "EASE_OUT"), "lin": ("LINEAR", "AUTO"), "quad": ("QUAD", "EASE_IN")}


def aureola():
    """Sai da mao dele deitada, cresce ate a sua tela, espalma e volta girando pela direita, como no gesto."""
    k = {"A": [(0, dict(z=0, x=0, sx=.10, sy=.04, r=-8), "entra"), (.12, dict(z=1, x=0, sx=1, sy=.97, r=6), "sai"), (.155, dict(sx=1.13, sy=1.07, r=8), "vai"), (.23, dict(z=1, x=0, sx=.98, sy=.96, r=4), "vai"),
               (.34, dict(z=.62, x=.34, sx=.52, sy=.16, r=-24), "vai"), (.46, dict(z=.18, x=.20, sx=.20, sy=.18, r=-60), "sai"), (.58, dict(z=0, x=0, sx=.09, sy=.035, r=0), "lin")]}
    return .12, .80, k


def coluna():
    """Um fio de luz desce, abre num golpe e se recolhe. sx e a largura e sy o quanto ja desceu. P1 e o anel no pe dela."""
    k = {"A": [(0, dict(z=1, sx=.03, sy=0), "entra"), (.10, dict(sx=.05, sy=1), "sai"), (.15, dict(sx=.60), "vai"), (.24, dict(sx=.44), "vai"), (.44, dict(sx=.38), "entra"), (.64, dict(sx=.02), "lin"), (.70, dict(sx=0, sy=1), "lin")],
         "P1": [(0, dict(z=1, sx=0, sy=0), "lin"), (.10, dict(sx=.10, sy=.03), "sai"), (.46, dict(sx=1.05, sy=.30), "lin"), (.66, dict(sx=1.12, sy=.32), "lin")]}
    return .10, .85, k


def penas():
    """Cinco penas saem das asas, cravam uma a uma, vibram e murcham."""
    k = {}
    for i, (x, y, de, tam) in enumerate([(-.46, .30, -.14, .50), (.44, .02, .14, .54), (-.20, -.38, -.12, .52), (.18, .46, .12, .46), (.50, -.46, .14, .48)]):
        t = .045 * i
        gira = math.degrees(math.atan2(-(x - de), y - .9))  # a ponta vai na frente
        c = [(0, dict(z=0, x=de, y=0, sx=.02, sy=.02, r=gira), "lin")] if i else []
        c += [(t, dict(z=0, x=de, y=0, sx=.08, sy=.08, r=gira), "entra"), (t + .115, dict(z=1, x=x, y=y, sx=tam * .90, sy=tam * 1.18, r=gira), "sai"), (t + .150, dict(sx=tam * 1.10, sy=tam * .88, r=gira + 9), "vai"),
              (t + .195, dict(sx=tam * .97, sy=tam * 1.04, r=gira - 6), "vai"), (t + .245, dict(sx=tam, sy=tam, r=gira + 3.5), "vai"), (t + .300, dict(x=x, y=y, r=gira), "vai"),
              (.56 + t * .4, dict(z=1, x=x, y=y, sx=tam, sy=tam, r=gira), "quad"), (.80 + t * .4, dict(x=x * 1.08, y=y - .34, sx=tam * .9, sy=tam * .9, r=gira + (24 if x > 0 else -24)), "lin")]
        k["P%d" % (i + 1)] = c
    return .115, .92, k


def estrela():
    """A estrela do chapeu salta, vai em arco girando, espalma no alvo e estoura em quatro pontas e cinco estrelinhas."""
    k = {"A": [(0, dict(z=0, x=0, sx=.04, sy=.04, r=0), "sai"), (.06, dict(z=.02, x=.05, sx=.26, sy=.26, r=-30), "entra"), (.15, dict(z=.52, x=.26, sx=.30, sy=.30, r=-140), "lin"), (.23, dict(z=1, x=0, sx=.36, sy=.36, r=-290), "lin"),
               (.255, dict(sx=.20, sy=.20, r=-296), "sai"), (.31, dict(sx=1.10, sy=1.10, r=-318), "vai"), (.40, dict(sx=.86, sy=.86, r=-324), "vai"), (.64, dict(z=1, sx=.02, sy=.02, r=-352), "lin")]}
    for i in range(5):
        a = math.radians(90 + 72 * i + 20)
        d = [.98, .80, .92, .84, 1.0][i]
        k["P%d" % (i + 1)] = [(0, dict(z=1, x=0, y=0, sx=0, sy=0, r=0), "lin"), (.255, dict(sx=.05, sy=.05, r=0), "sai"), (.40, dict(x=math.cos(a) * d * .85, y=math.sin(a) * d * .85, sx=.17, sy=.17, r=110), "sai"),
                              (.72, dict(z=1, x=math.cos(a) * d, y=math.sin(a) * d - .16, sx=0, sy=0, r=200), "lin")]
    return .23, .80, k


def circulo():
    """O circulo de runas se risca girando, abre um tanto, fecha no alvo e estoura."""
    k = {"A": [(0, dict(z=1, sx=.98, sy=.98, r=0), "lin"), (.20, dict(sx=1, sy=1, r=46), "vai"), (.27, dict(sx=1.12, sy=1.12, r=58), "entra"), (.36, dict(sx=.46, sy=.46, r=150), "sai"), (.39, dict(sx=.42, sy=.42, r=158), "sai"),
               (.62, dict(sx=1.32, sy=1.32, r=196), "lin"), (.80, dict(z=1, sx=1.40, sy=1.40, r=204), "lin")]}
    return .36, .92, k


def raio():
    """Desce em tres quadros, afina, e um segundo raio cai no mesmo lugar. sy e o quanto ja desceu, sx a grossura."""
    k = {"A": [(0, dict(z=1, sx=.6, sy=0), "entra"), (.07, dict(sx=1.15, sy=1), "sai"), (.15, dict(sx=.35), "entra"), (.19, dict(sx=1.30), "sai"), (.28, dict(sx=.70), "vai"), (.52, dict(sx=0, sy=1), "lin")]}
    return .07, .75, k


def chumbo():
    """Uma bala enorme vem girando, se achata no alvo, escorre e cai. A na sua tela; P1 no rosto do oponente, onde ela cai na mesa
    e quica. P2: sx e o quanto esta achatada, sy o quanto o amassado ainda se ve."""
    vem = [(0, dict(z=0, x=0, y=0, sx=.05, sy=.05, r=0), "quad"), (.10, dict(z=1, sx=.60, sy=.60, r=150), "sai")]
    k = {"A": vem + [(.14, dict(sx=1.02, sy=.90, r=156), "vai"), (.22, dict(sx=.84, sy=.80, r=156), "vai"), (.32, dict(z=1, x=0, y=0, sx=.84, sy=.82, r=156), "vai"),
                     (.60, dict(x=.02, y=-.42, sx=.70, sy=.86, r=158), "quad"), (.92, dict(z=1, x=.06, y=-2.3, sx=.60, sy=.66, r=200), "lin")],
         "P1": vem + [(.14, dict(sx=1.02, sy=.90, r=156), "vai"), (.22, dict(sx=.84, sy=.80, r=156), "vai"), (.32, dict(z=1, x=0, y=0, sx=.84, sy=.80, r=156), "vai"),
                      (.54, dict(x=.02, y=-.40, sx=.62, sy=.74, r=160), "quad"), (.72, dict(x=.10, y=-2.88, sx=.40, sy=.46, r=250), "lin"), (.745, dict(y=-2.94, sx=.50, sy=.32), "sai"),
                      (.84, dict(x=.42, y=-2.42, sx=.40, sy=.42), "entra"), (.94, dict(x=.72, y=-2.92, sx=.43, sy=.37), "sai"), (1.12, dict(z=1, x=1.15, y=-2.92, sx=.40, sy=.40, r=560), "lin")],
         "P2": [(0, dict(z=1, sx=0, sy=0), "lin"), (.095, dict(sx=0, sy=0), "sai"), (.13, dict(sx=1, sy=1), "lin"), (.60, dict(sx=1), "vai"), (.72, dict(sx=.35, sy=1), "vai"), (1.12, dict(sx=0, sy=0), "lin")]}
    return .10, 1.14, k


def corrente():
    """Duas balas presas por uma corrente vem girando; ela pega o alvo pelo meio e as balas dao a volta por tras, cada uma por
    um lado, ate se chocarem na frente. Aperta, e arrebenta. A: o voo. P1: r e o angulo da volta. P2: sx e o quanto apertou.
    P3: sx e o quanto ja arrebentou."""
    k = {"A": [(0, dict(z=0, x=0, y=0, sx=.06, sy=.06, r=0), "quad"), (.10, dict(z=1, sx=1, sy=1, r=360), "lin"), (.12, dict(z=1, sx=1, sy=1, r=360), "lin")],
         "P1": [(0, dict(z=1, r=90, sx=1), "lin"), (.10, dict(r=90), "vai"), (.44, dict(r=712, sx=1), "lin"), (.62, dict(z=1, r=712, sx=1), "lin")],
         "P2": [(0, dict(z=1, sx=0), "lin"), (.40, dict(sx=0), "entra"), (.47, dict(sx=1), "sai"), (.51, dict(sx=.72), "vai"), (.60, dict(sx=.92), "entra"), (.64, dict(z=1, sx=1.12), "lin")],
         "P3": [(0, dict(z=1, sx=0), "lin"), (.64, dict(sx=0), "sai"), (1.10, dict(z=1, sx=1), "lin")]}
    return .10, 1.12, k


def picote():
    """Uma carga de chumbo fura o contorno de uma carta em volta do alvo; o rasgo liga os furos e a carta tomba deitada na mesa.
    A: a carga no ar. P1: sx e o rasgo. P2: r e o tombo (0 de pe, 90 deitada), sy o quanto ela ja caiu, sx o sumico."""
    k = {"A": [(0, dict(z=0, x=0, y=0, sx=.02, sy=.02, r=0), "lin"), (.08, dict(z=1, sx=1, sy=1), "lin")],
         "P1": [(0, dict(z=1, sx=0), "lin"), (.13, dict(sx=0), "entra"), (.30, dict(z=1, sx=1), "lin")],
         "P2": [(0, dict(z=1, r=0, sy=0, sx=0), "lin"), (.26, dict(r=0, sy=0), "vai"), (.33, dict(r=-7, sy=-.02), "entra"), (.60, dict(r=90, sy=1), "sai"), (.67, dict(r=80, sy=1), "entra"),
                (.74, dict(r=90, sy=1), "lin"), (.94, dict(sx=0, r=90, sy=1), "vai"), (1.18, dict(z=1, sx=1), "lin")]}
    return .08, 1.20, k


GOLPES = {f.__name__: f for f in (aureola, coluna, penas, estrela, circulo, raio, chumbo, corrente, picote)}
TIRO = {"chumbo": 0, "corrente": 0, "picote": 0}  # estes comecam no clarao do mosquete, e e ele que cai junto com o gesto Atacar


def cena():
    sc = bpy.data.scenes.get("Golpes")
    if sc:
        return sc, sc.objects["Golpes"]
    sc = bpy.data.scenes.new("Golpes")
    sc.render.fps = FPS
    arm = bpy.data.objects.new("Golpes", bpy.data.armatures.new("Golpes"))
    sc.collection.objects.link(arm)
    with bpy.context.temp_override(window=bpy.context.window, scene=sc):
        antes = bpy.context.window.scene
        bpy.context.window.scene = sc
        sc.view_layers[0].objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        for n in OSSOS:
            b = arm.data.edit_bones.new(n)
            b.head, b.tail = (0, 0, 0), (0, 0, .5)
        bpy.ops.object.mode_set(mode="OBJECT")
        bpy.context.window.scene = antes
    for p in arm.pose.bones:
        p.rotation_mode = "XYZ"
    return sc, arm


def curvas(act):
    return [c for l in act.layers for s in l.strips for b in s.channelbags for c in b.fcurves]


def anima(nome):
    """Uma acao por golpe. No osso, x e o lado, y o alto do alvo mais o caminho andado (z), para o Motion Lens ver o voo inteiro."""
    sc, arm = cena()
    hit, fim, pecas = GOLPES[nome]()
    velha = bpy.data.actions.get("golpe_" + nome)
    if velha:
        bpy.data.actions.remove(velha)
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = act = bpy.data.actions.new("golpe_" + nome)
    act.use_fake_user = True
    for p in arm.pose.bones:
        p.matrix_basis = Matrix()
        for c in CANAIS:
            p[c] = 0.0
    tipos = {}
    for osso, chaves in pecas.items():
        p = arm.pose.bones[osso]
        for t, vals, curva in chaves:
            for c, v in vals.items():
                p[c] = float(v)
                p.keyframe_insert('["%s"]' % c, frame=t * FPS + 1)
                tipos[(osso, c, round(t * FPS + 1, 3))] = curva
    for fc in curvas(act):
        osso, c = fc.data_path.split('"')[1], fc.data_path.split('"')[-2]
        for kp in fc.keyframe_points:
            kp.interpolation, kp.easing = CURVA[tipos[(osso, c, round(kp.co.x, 3))]]
    # os canais viram a pose, para ver e medir no Blender
    quadros = int(round(fim * FPS)) + 1
    linhas = {}
    por = {(fc.data_path.split('"')[1], fc.data_path.split('"')[-2]): fc for fc in curvas(act)}
    for osso in pecas:
        linhas[osso] = [[round(por[(osso, c)].evaluate(q + 1), 4) if (osso, c) in por else 0.0 for c in CANAIS] for q in range(quadros)]
        p = arm.pose.bones[osso]
        for q, (x, y, z, sx, sy, r) in enumerate(linhas[osso]):
            p.location = (x, y + (z - 1) * 1.2, 0)
            p.scale = (max(sx, .001), max(sy, .001), max(sx, .001))
            p.rotation_euler = (0, 0, math.radians(r))
            for d in ("location", "scale", "rotation_euler"):
                p.keyframe_insert(d, frame=q + 1)
    act.frame_range = (1, quadros)
    return {"hit": hit, "fim": fim, "pecas": linhas}


def lente(nome):
    import motion_lens as L
    sc, arm = cena()
    act = bpy.data.actions["golpe_" + nome]
    arm.animation_data.action = act
    if act.slots:
        arm.animation_data.action_slot = act.slots[0]
    antes = bpy.context.window.scene
    bpy.context.window.scene = sc
    try:
        sc.frame_start, sc.frame_end = 1, int(act.frame_range[1])
        sc.motion_lens_ground_z = -10.0
        sc.motion_lens_analyze_color = False
        sc.motion_lens_output_dir = os.path.join(bpy.app.tempdir, "golpes")
        os.makedirs(sc.motion_lens_output_dir, exist_ok=True)
        sc.motion_lens_contract = json.dumps({"frame_start": 1, "frame_end": sc.frame_end})
        r = L.analyze_motion(bpy.context, armature_name="Golpes", profile="STYLIZED_CARTOON", use_cache=False, max_issues=200)
    finally:
        bpy.context.window.scene = antes
    al = {}
    for i in r.all_issues:
        if i.severity in ("ALTO", "MEDIO"):
            al.setdefault("%s %s" % (i.severity, i.kind), []).append((i.frame, i.bone))
    return round(r.overall_score, 1), al


def exporta():
    tudo = {n: anima(n) for n in GOLPES}
    for n, t in TIRO.items():
        tudo[n]["tiro"] = t
    with open(os.path.join(AQUI, *[".."] * 4, "assets", "models", "golpes.json"), "w", encoding="utf-8") as h:
        json.dump(tudo, h, separators=(",", ":"))
    return {n: (d["hit"], len(next(iter(d["pecas"].values())))) for n, d in tudo.items()}


def guarda():
    """So a cena dos golpes vai para golpes.blend; o arquivo do Anjo nao muda."""
    bpy.data.libraries.write(os.path.join(AQUI, "golpes.blend"), {bpy.data.scenes["Golpes"]} | {bpy.data.actions["golpe_" + n] for n in GOLPES}, fake_user=True)


def limpa():
    sc = bpy.data.scenes.get("Golpes")
    if sc:
        arm = sc.objects["Golpes"]
        d = arm.data
        bpy.data.objects.remove(arm)
        bpy.data.armatures.remove(d)
        bpy.data.scenes.remove(sc)
    for n in GOLPES:
        a = bpy.data.actions.get("golpe_" + n)
        if a:
            bpy.data.actions.remove(a)
