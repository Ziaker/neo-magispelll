extends Node3D
## Maquete parada da tela do jogo de hoje em massinha. "op=A|B|C" depois de --. Tudo vem da planta tirada do jogo (tools/planta.gd).

const AZ := [Color("4A90E2"), Color("6BB6FF")]
const VE := [Color("E24A4A"), Color("FF6B6B")]
const CREME := Color(.90, .83, .68)
var op := "A"
var luz := DirectionalLight3D.new()
var tex := {}
var geo := {}
var ordem: Array


func _ready() -> void:
	seed(6)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("op="):
			op = a.substr(3)
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../../debug/out/maq.json"))
	ordem = JSON.parse_string(FileAccess.get_file_as_string("res://tex/mq_%s_ordem.json" % op))
	for n in ["massa_n", "massa_x"]:
		tex[n] = _tex(n)
	for n in ["cartas_m", "cartas_n", "mesa_m", "mesa_n", "monte_m", "monte_n", "lugar", "ui_c", "ui_n"]:
		tex[n] = _tex("mq_%s_%s" % [op, n])
	var fundo: Color = {"A": Color(.060, .058, .070), "B": Color(.105, .095, .120), "C": Color(.17, .135, .125)}[op]
	var cam := Camera3D.new()
	cam.transform = _xf(plan.cam)
	cam.fov = plan.fov
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.near = .05
	add_child(cam)
	luz.rotation_degrees = Vector3(-50, -42, 0)
	luz.light_color = Color(1.0, .94, .84)
	luz.light_energy = {"A": 2.5, "B": 1.9, "C": 1.55}[op]
	luz.shadow_enabled = true
	luz.shadow_blur = 1.5
	luz.shadow_bias = .02
	luz.shadow_normal_bias = .8
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	luz.directional_shadow_max_distance = 22
	luz.light_cull_mask = 1
	luz.shadow_caster_mask = 1
	add_child(luz)
	var mao: DirectionalLight3D = luz.duplicate()       # a mao tem sombra so entre as proprias cartas
	mao.light_cull_mask = 2
	mao.shadow_caster_mask = 2
	mao.directional_shadow_max_distance = 6
	add_child(mao)
	var fria := DirectionalLight3D.new()
	fria.rotation_degrees = Vector3(-30, 125, 0)
	fria.light_color = Color(.62, .74, 1.0)
	fria.light_energy = .22
	add_child(fria)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = fundo * .62
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.78, .70, .70)
	e.ambient_light_energy = .34
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var chao := _peca(Vector3(60, .3, 60), .2, .6, fundo)
	chao.position = Vector3(0, -.86, -48)
	chao.p("escala", .30)
	chao.p("caroco", .05)
	chao.p("marca", 1.1)
	chao.p("longe", fundo * .62)
	chao.p("some", 1.0)
	# a mesa, do mesmo tamanho
	var hx: float = plan.half[0]
	var hz: float = plan.half[1]
	var mesa := _peca(Vector3(hx, .20, hz), .11, .05, Color.WHITE)
	mesa.position.y = -.215
	mesa.p("mesa", 1.0)
	mesa.p("escala", .17)
	mesa.p("caroco", .03)
	_face(mesa, "mesa", Vector2(0, 1), Vector2(0, 1))
	mesa.p("cova", {"A": .02, "B": .07, "C": .03}[op])
	var tons: Array = {
		"A": [fundo.lightened(.03) + Color(.0, .012, .03), fundo.lightened(.03) + Color(.035, .0, .0), AZ[1], VE[1]],
		"B": [AZ[0].darkened(.42), VE[0].darkened(.40), CREME, CREME],
		"C": [CREME.darkened(.10), CREME.darkened(.10), AZ[0].darkened(.42), VE[0].darkened(.25)]}[op]
	for i in 4:
		mesa.p(["cor", "cor_la", "traco", "traco_la"][i], tons[i])
	for l in [["deck", CREME, .76], ["grave", Color("9BA0B5"), .76], ["m0", AZ[1], .85], ["m1", VE[1], .85]]:
		_lugar(_xf(plan[l[0]]).origin, l[1], l[2])
	# o baralho: cinco placas e o total escrito na de cima
	for i in 6:
		var b := _peca(Vector3(.5, .715, .030), .029, .03, CREME if op != "A" else fundo.lightened(.05))
		b.transform = Transform3D(Basis(Vector3.UP, randf_range(-.03, .03)) * Basis(Vector3.RIGHT, -PI / 2), Vector3(-3.0 + randf_range(-.015, .015), .03 + i * .050, randf_range(-.015, .015))).scaled_local(Vector3.ONE * .76)
		b.p("traco", CREME if op == "A" else Color(.14, .12, .13))
		if i == 5 or op == "A":
			_face(b, "monte", Vector2(0, 1), Vector2(0, 1))
	var cs: Array = plan.cards
	var topo := 0
	for onde in ["campo", "dele", "mao"]:
		var i := 0
		var fila := cs.filter(func(c: Dictionary) -> bool: return c.onde == onde)
		if onde != "campo":
			fila.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.xf[9] < b.xf[9])
		else:
			topo = fila.filter(func(c: Dictionary) -> bool: return c.xf[9] > 2.5).size()
		for c: Dictionary in fila:
			var x := _xf(c.xf)
			if onde == "campo" and c.xf[9] > 2.5:      # no Cemiterio bastam as quatro de cima
				i += 1
				if i <= topo - 4:
					continue
				x.origin.y = .0 + (i - topo + 4) * .035
				if i == topo:
					c.cell = [5, 1]                      # numeral no topo: a maquete e sem magias
			elif onde == "campo":
				x.origin.y += .03 if absf(c.xf[2]) < .5 else .08
				if c.xf[2] == 0.0 and op != "B":
					x.origin.y += .01
			else:
				x.origin += x.basis.z.normalized() * i * (.016 if onde == "mao" else .05)
				i += 1
			_carta(c, x, onde == "mao")
	# a interface
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	var w := 2.0 * tan(deg_to_rad(cam.fov) * .5) * .2
	qm.size = Vector2(w, w * 960.0 / 540.0)
	q.mesh = qm
	q.position.z = -.2
	q.layers = 1
	var m := ShaderMaterial.new()
	m.shader = load("res://maquete_ui.gdshader")
	for n in ["ui_c", "ui_n", "massa_n", "massa_x"]:
		m.set_shader_parameter(n, tex[n])
	m.render_priority = 100
	q.material_override = m
	cam.add_child(q)
	var cl := CanvasLayer.new()
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	var f := ShaderMaterial.new()
	f.shader = load("res://imagem.gdshader")
	f.set_shader_parameter("forca", .75)
	f.set_shader_parameter("pose", 5.0)
	cr.material = f
	cl.add_child(cr)
	add_child(cl)
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../../debug/out/maquete_%s.png" % op)
	get_tree().quit()


func _tex(n: String) -> Texture2D:
	var im := Image.load_from_file("res://tex/%s.png" % n)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _xf(v: Array) -> Transform3D:
	return Transform3D(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3(v[6], v[7], v[8]), Vector3(v[9], v[10], v[11]))


class Massa extends MeshInstance3D:
	var mat := ShaderMaterial.new()
	func p(n: String, v: Variant) -> void:
		mat.set_shader_parameter(n, v)


func _peca(m: Vector3, r: float, passo: float, cor: Color) -> Massa:
	var q := Massa.new()
	q.mesh = Caixa.faz(m, r, passo, geo)
	q.mat.shader = load("res://maquete.gdshader")
	q.material_override = q.mat
	q.p("massa_n", tex.massa_n)
	q.p("massa_x", tex.massa_x)
	q.p("cor", cor)
	q.p("meia", m)
	q.p("semente", randf() * 50.0)
	add_child(q)
	return q


func _face(q: Massa, folha: String, frente: Vector2, atras: Vector2) -> void:
	q.p("face_m", tex[folha + "_m"])
	q.p("face_n", tex[folha + "_n"])
	q.p("com_face", 1.0)
	q.p("casa", frente)
	q.p("verso", atras)
	q.p("relevo", {"A": .034, "B": .040, "C": .018}[op])


func _carta(c: Dictionary, x: Transform3D, na_mao: bool) -> void:
	var q := _peca(Vector3(.5, .715, {"A": .024, "B": .040, "C": .030}[op]), {"A": .0235, "B": .039, "C": .029}[op], .022, Color.WHITE)
	q.transform = x
	var lado := int(c.side)
	var dono: Array = [AZ, VE][lado]
	q.p("cor", {"A": Color(.085, .083, .098), "B": dono[0].darkened(.06), "C": CREME}[op])
	q.p("traco", {"A": dono[1], "B": CREME.lightened(.15), "C": dono[0].darkened(.42 if lado == 0 else .22)}[op])
	var onde := func(k: Array) -> Vector2:
		for i in ordem.size():
			if int(ordem[i][0]) == int(k[0]) and int(ordem[i][1]) == int(k[1]):
				return Vector2(float(i) / ordem.size(), 1.0 / ordem.size())
		return Vector2(0, 1)
	_face(q, "cartas", onde.call(c.cell), onde.call(c.back))
	q.p("caroco", .022)
	q.p("marca", 2.4)
	q.p("escala", .21)
	if na_mao:
		q.layers = 2


func _lugar(onde: Vector3, cor: Color, t: float) -> void:
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.2, 1.6) * t * 1.06
	q.mesh = pm
	q.position = onde + Vector3(0, -.02, 0)
	var s := Shader.new()
	s.code = """shader_type spatial; render_mode cull_disabled;
uniform sampler2D f : filter_linear_mipmap_anisotropic; uniform sampler2D massa_n : repeat_enable; uniform vec3 cor : source_color;
void fragment() { vec4 t = texture(f, UV); vec2 k = (t.xy * 2.0 - 1.0) * 1.4 + (texture(massa_n, UV * .4).xy * 2.0 - 1.0) * 1.5;
NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(k.x, 1.0, -k.y)), 0.0)).xyz); ALBEDO = cor * .9; ROUGHNESS = .5; SPECULAR = .3; ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = .5; }"""
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("f", tex.lugar)
	m.set_shader_parameter("massa_n", tex.massa_n)
	m.set_shader_parameter("cor", cor)
	q.material_override = m
	add_child(q)
