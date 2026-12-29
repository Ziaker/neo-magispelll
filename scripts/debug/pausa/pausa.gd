extends Node3D
## PROTOTIPO da tela de pausa, Duas barras (escolhida em 29/12/2026): o sinal de pausa cai dos dois lados do oponente, e a mesa
## continua a vista. Nada aqui e do jogo.
##   demo=pausa rival=1..3
##   curto=1                      so abre a pausa e toca em Continuar
##
## Para a partida parar de verdade sem mexer nos relogios do jogo, param juntos a arvore e o tempo do motor: so a arvore
## deixaria correr os create_timer e o TIME dos desenhos. Tudo o que se move na pausa usa o relogio daqui.

const Quadro := preload("res://scripts/debug/pausa/quadro.gd")
const PECA := preload("res://scripts/debug/pausa/peca_pausa.gdshader")
const STILL := 0.00001        ## quase zero: ha contas do jogo que dividem pelo tempo do quadro
const WORDS := ["Continuar", "Opções", "Reiniciar", "Sair"]
const ROWS := {3: "loss", 4: "reactions", 5: "pause", 6: "toss_by", 7: "draw_by"}   ## linha das opcoes -> o que ela muda no jogo

var demo: Demo
var game: Node3D
var rig: Rig
var now := 0.0                ## o relogio da pausa
var b_pause: Plate
var open := false
var u := 0.0                  ## 0 = no jogo, 1 = pausa aberta
var pieces: Array[MeshInstance3D] = []
var art: Array = []           ## os desenhos; os de escolha tem kind GO, SETUP, AGAIN e LEAVE
var spots: Array = [null, null, null, null]   ## por escolha: a peca, o pedaco dela em fracao e o desenho
var touched := -1
var _last := 0
var _was := {}                ## o que foi mexido, para devolver igual
var _heard := {}
var _voice := AudioStreamPlayer.new()
var setup := false            ## as opcoes estao abertas por cima da pausa
var s_u := 0.0
var s_layer := CanvasLayer.new()
var s_page := Control.new()
var s_dark := ColorRect.new()
var s_title := Label.new()
var s_menu: Options
var s_back: Plate
var _refill_later := false


func run(d: Demo) -> void:
	demo = d
	game = d.game
	rig = game.rig
	process_mode = Node.PROCESS_MODE_ALWAYS
	_voice.volume_db = -10.0
	_voice.bus = Prefs.BUS
	add_child(_voice)
	b_pause = game._plate("Pausa", 52, true)
	b_pause.place(Rect2(20, 112, 250, 150))
	b_pause.pressed.connect(func() -> void: _open())
	_table()
	_build_bars()
	_build_setup()
	_show(false)
	await _story()


## Uma partida no meio: cartas dos dois lados, um reforco, o Cemiterio com cartas.
func _table() -> void:
	Demo.refill(game, [6, 2, 9, 4, 1, 7])
	while game.foe_hand.size() > 6:
		game.foe_hand.pop_back().queue_free()
		game.engine.state.deck.append(game.engine.state.players[1].hand.pop_back())
	for i in 5:
		demo._to_grave([1, 5, 3, 7, 2][i], i % 2)
	demo._seat(8, 0, 0, false)
	demo._seat(5, 0, 1, true)
	demo._seat(3, 0, 1, true, true)
	demo._seat(6, 1, 0, true)
	game.engine.state.turn = 3
	game.turn = 3
	game.engine.state.players[1].lives = 2
	game.lives[1] = 2
	game._status("Estratégia")
	game._sync()


# ------------------------------------------------------------------ o roteiro

func _story() -> void:
	await sleep(0.6)
	demo.mark("jogo")
	await glide(_mid(b_pause), 0.45)
	demo.foe_plays(4, 2)  # sem esperar: a pausa vai pegar esta carta no ar
	var flying: Card = null
	var limit := now + 6.0
	while now < limit:
		await get_tree().process_frame
		for c: Node in game.get_children():
			if c is Card and c.side == 1 and not c in game.foe_hand and not c.is_in_group("field") and c.visible:
				flying = c
		if flying != null and is_instance_valid(flying) and flying.global_position.y > 0.25 and flying.global_position.z > -4.4 and rig.to_px(flying.global_position).y > 600.0:
			break
	if flying == null:
		push_error("a carta do oponente nao foi vista no ar")
	demo.mark("pausa")
	await _tap_here()
	if not open:
		push_error("o toque em Pausa nao abriu a pausa")
	var before := flying.global_transform if flying != null else Transform3D()
	await until_open()
	await sleep(1.6)
	demo.mark("aberta")
	await glide(_center(0), 0.40)
	await _tap_here()
	while u > 0.0:
		await get_tree().process_frame
	demo.mark("volta")
	if not flying.global_transform.is_equal_approx(before) and not flying.is_in_group("field"):
		print("a carta seguiu o voo")
	await sleep(1.3)
	if game.field[1][2] == null or not game.field[1][2].is_in_group("field"):
		push_error("a carta do oponente nao chegou ao slot depois da volta")
	demo.finger.position = Vector2(760, 1540)
	await demo._drag(6, 2)  # e o jogo segue: voce responde
	await sleep(1.2)
	if game.field[0][2] == null:
		push_error("a sua jogada depois da volta nao entrou")
	demo.check(1)
	if demo.args.has("curto"):
		get_tree().quit()
		return
	await glide(_mid(b_pause), 0.40)
	demo.mark("de_novo")
	await _tap_here()
	await until_open()
	await sleep(0.4)
	await glide(_center(1), 0.45)
	demo.mark("opcoes")
	await _tap_here()
	while s_u < 1.0 and setup:
		await get_tree().process_frame
	if not setup:
		push_error("o toque em Opcoes nao abriu as opcoes")
	await sleep(0.8)
	var pick: Plate = s_menu._choices[1][2]
	await glide(pick.get_global_rect().get_center(), 0.45)
	await _tap_here()
	await sleep(0.9)
	if game.reactions != 2:
		push_error("a opcao tocada nao mudou no jogo")
	await glide(_mid(s_back), 0.40)
	await _tap_here()
	while s_u > 0.0:
		await get_tree().process_frame
	if setup or not open:
		push_error("Voltar nao trouxe de volta para a pausa")
	demo.mark("voltou")
	await sleep(0.6)
	for i in [2, 3]:
		await glide(_center(i), 0.45)
		demo.mark("toque%d" % i)
		touched = -1
		await _tap_here()
		if touched != i or not open:
			push_error("o toque em %s nao foi reconhecido" % WORDS[i])
		await sleep(1.3)
	demo.mark("fim")
	print("CONFERE")
	_freeze(false)
	get_tree().quit()


func until_open() -> void:
	while u < 1.0:
		await get_tree().process_frame


func sleep(time: float) -> void:
	var end := now + time
	while now < end:
		await get_tree().process_frame


func glide(to: Vector2, time: float) -> void:
	demo.finger.visible = true
	var from: Vector2 = demo.finger.position
	var start := now
	while now < start + time:
		demo.finger.position = from.lerp(to, smoothstep(0.0, 1.0, (now - start) / time))
		await get_tree().process_frame
	demo.finger.position = to


## Toque de verdade, pela entrada do jogo.
func _tap_here() -> void:
	demo._mouse(demo.finger.position, true)
	await sleep(0.10)
	demo._mouse(demo.finger.position, false)
	demo.finger.visible = false


func _mid(p: Control) -> Vector2:
	return p.position + p.size * 0.5


# ------------------------------------------------------------------ parar e voltar

func _freeze(on: bool) -> void:
	get_tree().paused = on
	Engine.time_scale = STILL if on else 1.0


func _open() -> void:
	if open or u > 0.0 or get_tree().paused:
		return
	demo.finger.visible = false
	b_pause.scale = Vector2.ONE
	_freeze(true)
	_heard.clear()
	for p: Control in [b_pause, game.b_options, game.b_glossary, game.pacer, game.toast]:
		_was[p] = p.visible
		p.visible = false
	open = true
	_show(true)
	_pose_bars()
	_sound("card-play", 0.8)


func _shut() -> void:
	open = false
	_heard.clear()
	_sound("card-play", 1.1)


## Tudo volta exatamente ao que era, e so entao o tempo anda.
func _closed() -> void:
	for n: Node in _was:
		n.visible = _was[n]
	_was.clear()
	_slide(0.0)
	rig.global_transform = rig.here
	_show(false)
	_freeze(false)
	if _refill_later:
		_refill_later = false
		game._refill(0.0)


func _show(on: bool) -> void:
	for p in pieces:
		p.visible = on


func _sound(name: String, pitch := 1.0) -> void:
	_voice.stream = Fx.SOUNDS[name]
	_voice.pitch_scale = pitch
	_voice.play()


func _once(key: String, at: float) -> bool:
	if u < at or _heard.has(key) or not open:
		return false
	_heard[key] = true
	return true


func _process(_delta: float) -> void:
	var tick := Time.get_ticks_msec()
	var step := 1.0 / 60.0 if Engine.get_write_movie_path() != "" or DisplayServer.get_name() == "headless" or demo.args.has("foto") else minf((tick - _last) / 1000.0, 0.05)
	now += step
	_last = tick
	_pose_setup(step)
	if not open and u <= 0.0:
		return
	u = clampf(u + step / (0.95 if open else -0.70), 0.0, 1.0)
	for a in art:
		a.hit = maxf(0.0, a.hit - step / 0.9)
		a.live(now)
	for p in pieces:
		if p.material_override is ShaderMaterial:
			p.material_override.set_shader_parameter("now", now)
	_pose_bars()
	if u <= 0.0:
		_closed()


func _input(e: InputEvent) -> void:
	if setup or s_u > 0.0 or not open or u < 1.0 or not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed):
		return
	for i in 4:
		if Geometry2D.is_point_in_polygon(e.position, _outline(i)):
			touched = i
			spots[i][2].hit = 1.0
			_sound("card-flip", 1.0)
			if i == 0:
				_shut()
			elif i == 1:
				setup = true
				_show_setup()
			get_viewport().set_input_as_handled()
			return


# ------------------------------------------------------------------ as opcoes, por cima da pausa

## As mesmas linhas das Opcoes da partida, em tamanho maior. Trocar uma delas vale na hora em que a partida volta.
func _build_setup() -> void:
	s_layer.layer = 5
	add_child(s_layer)
	s_layer.add_child(s_page)
	s_page.mouse_filter = Control.MOUSE_FILTER_STOP
	s_dark.color = Color(Kit.VOID, 0.94)
	s_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_page.add_child(s_dark)
	s_title.text = WORDS[1]
	s_title.add_theme_font_override("font", Kit.FONT)
	s_title.add_theme_font_size_override("font_size", 130)
	s_title.add_theme_color_override("font_color", Kit.CREAM)
	s_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_page.add_child(s_title)
	s_menu = Options.new().build([[3, "Perder vida", Wound.NAMES], [4, "Reações", ["Desligadas", "1", "2", "3"]],
			[5, "Pausa", ["Não", "1 s", "2 s", "3 s", "4 s", "5 s"]], [6, "Descarte", ["Tocar", "Arrastar"]], [7, "Compra", ["Automática", "Manual"]]], [])
	for l in s_menu._labels:
		l.add_theme_font_size_override("font_size", 42)
	for line: Array in s_menu._choices:
		for b: Plate in line:
			b.font_size = 42
	s_menu.picked.connect(_on_setup)
	s_page.add_child(s_menu)
	s_back = Plate.new().setup(Rect2(), "Voltar", 64, true)
	s_back.color = Kit.CREAM
	s_back.pressed.connect(func() -> void:
		setup = false
		game._save()
		_sound("card-flip", 0.9))
	s_page.add_child(s_back)
	s_page.visible = false


func _show_setup() -> void:
	s_menu.show_values([game.view, game.launch, game.landing, game.loss, game.reactions, game.pause, game.toss_by, game.draw_by], [])


func _on_setup(row: int, choice: int) -> void:
	game.set(ROWS[row], choice)
	if row == 7 and game.phase == game.Phase.DRAW:
		_refill_later = true
	_show_setup()
	game._show_options()
	_sound("card-flip", 1.2)


func _pose_setup(step: float) -> void:
	s_u = clampf(s_u + step / (0.26 if setup else -0.20), 0.0, 1.0)
	s_page.visible = s_u > 0.0
	if not s_page.visible:
		return
	var vs: Vector2 = game.vs
	var e := smoothstep(0.0, 1.0, s_u)
	s_page.size = vs
	s_page.modulate.a = e
	s_dark.size = vs
	var rise := (1.0 - e) * 90.0
	s_title.position = Vector2(0, vs.y * 0.5 - 720 + rise)
	s_title.size = Vector2(vs.x, 180)
	s_menu.place(Rect2(20, vs.y * 0.5 - 480 + rise, vs.x - 40, 830))
	var row: Array = s_menu._choices[1]         # "Desligadas" pede mais largura que os numeros
	var wide: float = (row[3].position.x + row[3].size.x - row[0].position.x + 14.0) / 5.0
	for i in 4:
		row[i].place(Rect2(row[0].position.x if i == 0 else row[0].position.x + wide * (i + 1), row[i].position.y, wide * (2.0 if i == 0 else 1.0) - 14.0, row[i].size.y))
	s_back.place(Rect2(vs.x * 0.5 - 260, vs.y * 0.5 + 440 + rise, 520, 170))
	for line: Array in s_menu._choices + [[s_back]]:   # o tempo do jogo esta parado: o botao apertado volta por aqui
		for b: Plate in line:
			b.scale = b.scale.lerp(Vector2.ONE, 1.0 - exp(-12.0 * step))


# ------------------------------------------------------------------ pecas

## Uma folha desenhada fora da tela, que veste a frente de uma peca.
func _sheet(px: Vector2, drawings: Array, clear := false) -> Texture2D:
	var v := SubViewport.new()
	v.size = px
	v.disable_3d = true
	v.transparent_bg = clear
	v.msaa_2d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	if not clear:
		var back := ColorRect.new()
		back.color = Kit.VOID
		back.size = px
		v.add_child(back)
	for d in drawings:
		v.add_child(d)
		art.append(d)
	return v.get_texture()


## Placa grossa, centrada na frente dela, que olha para +Z.
func _slab(size: Vector2, thick: float, face: Texture2D, ink: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size * 0.5
	var c := [Vector3(-h.x, h.y, 0), Vector3(h.x, h.y, 0), Vector3(h.x, -h.y, 0), Vector3(-h.x, -h.y, 0)]
	var quad := func(p: Array, uv: Array, side: float) -> void:
		var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(side, 0, 0))
			st.set_uv(uv[i])
			st.set_uv2(corners[i])
			st.add_vertex(p[i])
	quad.call(c, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], 0.0)
	if thick > 0.0:
		var deep := Vector3(0, 0, -thick)
		for i in 4:
			var a: Vector3 = c[(i + 1) % 4]
			var b: Vector3 = c[i]
			var long := a.distance_to(b)
			quad.call([a, b, b + deep, a + deep], [Vector2(0, 0), Vector2(long, 0), Vector2(long, thick), Vector2(0, thick)], 1.0)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = PECA
	m.material_override.set_shader_parameter("face", face)
	m.material_override.set_shader_parameter("ink", ink)
	m.material_override.set_shader_parameter("paper", Kit.VOID)
	m.set_meta("size", size)
	add_child(m)
	pieces.append(m)
	return m


## O contorno de uma escolha, na tela.
func _outline(i: int) -> PackedVector2Array:
	var m: MeshInstance3D = spots[i][0]
	var part: Rect2 = spots[i][1]
	var size: Vector2 = m.get_meta("size")
	var out := PackedVector2Array()
	for p: Vector2 in [part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]:
		out.append(rig.unproject_position(m.global_transform * Vector3((p.x - 0.5) * size.x, (0.5 - p.y) * size.y, 0)))
	return out


func _center(i: int) -> Vector2:
	var o := _outline(i)
	return (o[0] + o[1] + o[2] + o[3]) * 0.25


## A sua mao e as placas de baixo saem pelo pe da tela.
func _slide(v: float) -> void:
	game.holder.position.y = -1.3 * v
	var y: float = game.vs.y - game.PANEL + 620.0 * v
	game.panels[0].position.y = y
	game.b_ready.position.y = y


static func _ease(v: float) -> float:
	v = clampf(v, 0.0, 1.0)
	return v * v * v * (v * (v * 6.0 - 15.0) + 10.0)


static func _part(v: float, a: float, b: float) -> float:
	return clampf((v - a) / (b - a), 0.0, 1.0)


# ------------------------------------------------------------------ as duas barras

const FAR := 10.6             ## onde o chao passa pelo pe delas

func _build_bars() -> void:
	var unit := 2.0 * Rig.HALF * FAR / 1080.0
	for i in [2, 3]:
		var size := Vector2(322, 570)
		var q: Control = Quadro.new().make(Quadro.GO + i, WORDS[i], Rect2(Vector2.ZERO, size * 1.4), 106, true)
		var bar := _slab(size * unit, 0.9, _sheet(size * 1.4, [q]), Kit.ACCENT[0])
		bar.material_override.set_shader_parameter("front", 0.0)  # a carta que ficou no ar passa por cima
		spots[i] = [bar, Rect2(0, 0, 1, 1), q]
	for i in 2:               # Continuar e, menor, Opcoes ao lado
		var px := Vector2([770, 510][i], 560)
		var q: Control = Quadro.new().make(Quadro.GO + i, WORDS[i], Rect2(Vector2.ZERO, px), [150, 122][i], true)
		spots[i] = [_slab(Vector2(px.x / px.y, 1.0), 0.07, _sheet(px, [q]), Kit.ACCENT[0]), Rect2(0, 0, 1, 1), q]
	for i in 2:
		var crack: Control = Quadro.new().make(Quadro.CRACK, "", Rect2(0, 0, 900, 500), 10)
		crack.ink = Kit.ACCENT[0]
		var m := MeshInstance3D.new()
		m.mesh = PlaneMesh.new()
		m.mesh.size = Vector2(900, 500) * unit * 0.62
		var mat := Kit.flat(Color.WHITE)
		mat.albedo_texture = _sheet(Vector2(900, 500), [crack], true)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		add_child(m)
		pieces.append(m)


func _pose_bars() -> void:
	_slide(_ease(_part(u, 0.0, 0.40)))
	var jolt := 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var fall := _part(u, 0.10 + 0.20 * i, 0.42 + 0.20 * i)
		var high := 11.0 * (1.0 - fall * fall)
		var size: Vector2 = pieces[i].get_meta("size")
		var hit: float = spots[i + 2][2].hit
		var foot := rig.here * rig.at(Vector2(540 + side * 290, 768), FAR)
		# De pe no chao, um pouco viradas para o meio e pendendo para tras.
		var b := Basis(Vector3.UP, -side * 0.16) * Basis(Vector3.RIGHT, -0.60 - 0.05 * pow(hit, 3.0))
		pieces[i].global_transform = Transform3D(b, foot + Vector3.UP * high + b.y * size.y * 0.5)
		pieces[4 + i].global_position = foot + Vector3(0, 0.02, -0.4)
		pieces[4 + i].visible = fall >= 1.0
		if fall >= 1.0 and open:
			jolt += 0.05 * exp(-(u - 0.42 - 0.20 * i) * 22.0)
		if _once("barra%d" % i, 0.42 + 0.20 * i):
			_sound("card-play", 0.55 + 0.05 * i)
	rig.global_transform = rig.here * Transform3D(Basis(), Vector3(0, jolt, 0))
	var e := 1.0 - pow(1.0 - _part(u, 0.55, 1.0), 3.0)
	var depth := 3.0
	var wide := 840.0 / 1080.0 * 2.0 * Rig.HALF * depth / (1300.0 / 560.0)
	var lower := rig.here * Transform3D(Basis(Vector3.RIGHT, lerpf(-1.35, -0.42, e)), rig.at(Vector2(540, lerpf(2350, 1640, e)), depth)).scaled_local(Vector3.ONE * wide)
	for i in 2:
		var press: float = pow(spots[i][2].hit, 3.0)
		var off: float = [385.0 - 650.0, 1045.0 - 650.0][i] / 560.0
		pieces[2 + i].global_transform = lower.translated_local(Vector3(off, 0, 0)).scaled_local(Vector3.ONE * (1.0 - 0.06 * press))
