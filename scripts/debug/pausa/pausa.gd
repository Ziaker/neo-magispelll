extends Node3D
## PROTOTIPO da tela de pausa: tres ideias de como a partida para. Nada aqui e do jogo.
##   demo=pausa opcao=1 rival=1   Mesa virada: a mesa se ergue e vira, e as escolhas estao no verso dela
##   demo=pausa opcao=2 rival=2   Partida na carta: o instante parado encolhe e vira uma carta na sua mao
##   demo=pausa opcao=3 rival=3   Duas barras: o sinal de pausa cai ao lado da mesa, com o oponente no vao
##   curto=1                      so abre a pausa e toca em Continuar
##
## Para a partida parar de verdade sem mexer nos relogios do jogo, param juntos a arvore e o tempo do motor: so a arvore
## deixaria correr os create_timer e o TIME dos desenhos. Tudo o que se move na pausa usa o relogio daqui.

const Quadro := preload("res://scripts/debug/pausa/quadro.gd")
const PECA := preload("res://scripts/debug/pausa/peca_pausa.gdshader")
const STILL := 0.00001        ## quase zero: ha contas do jogo que dividem pelo tempo do quadro
const WORDS := ["Continuar", "Reiniciar", "Sair"]

var demo: Demo
var game: Node3D
var rig: Rig
var way := 1
var now := 0.0                ## o relogio da pausa
var b_pause: Plate
var open := false
var u := 0.0                  ## 0 = no jogo, 1 = pausa aberta
var pieces: Array[MeshInstance3D] = []
var art: Array = []           ## os desenhos; os de escolha tem kind GO, AGAIN e LEAVE
var spots: Array = [null, null, null]   ## por escolha: a peca, o pedaco dela em fracao e o desenho
var touched := -1
var _last := 0
var _was := {}                ## o que foi mexido, para devolver igual
var _moved := []              ## opcao 1: tudo o que vira com a mesa, e onde estava
var _aside := []             ## e o que esta ao lado dela, que se recolhe para tras: no, lugar e quanto anda
var _trail := []             ## o rastro da carta no ar, que some enquanto a lousa esta na frente
var _swing := Transform3D()
var _shot: ImageTexture
var _heard := {}
var _voice := AudioStreamPlayer.new()


func run(d: Demo) -> void:
	demo = d
	game = d.game
	rig = game.rig
	way = int(d.args.get("opcao", "1"))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_voice.volume_db = -10.0
	add_child(_voice)
	b_pause = game._plate("Pausa", 52, true)
	b_pause.place(Rect2(20, 112, 250, 150))
	b_pause.pressed.connect(func() -> void: _open())
	_table()
	[_build_table, _build_card, _build_bars][way - 1].call()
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
	for i in [1, 2]:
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
	if way == 2:
		await RenderingServer.frame_post_draw
		_shot = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
		pieces[0].material_override.set_shader_parameter("face", _shot)
		art[0].shot = _shot
	for p: Control in [b_pause, game.b_options, game.b_glossary, game.pacer, game.toast]:
		_was[p] = p.visible
		p.visible = false
	open = true
	if way == 1:
		_gather()
	if way == 2:
		for n: Node in game.get_children():
			if (n is Node3D or n is CanvasLayer) and n != rig and n != demo:
				_was[n] = n.visible
				n.visible = false
		_was[game.holder] = game.holder.visible
		game.holder.visible = false
	_show(true)
	[_pose_table, _pose_card, _pose_bars][way - 1].call()
	_sound("card-play", 0.8)


func _shut() -> void:
	open = false
	_heard.clear()
	_sound("card-play", 1.1)


## Tudo volta exatamente ao que era, e so entao o tempo anda.
func _closed() -> void:
	for m: Array in _moved + _aside:
		m[0].global_transform = m[1]
	_moved.clear()
	_aside.clear()
	_trail.clear()
	for n: Node in _was:
		n.visible = _was[n]
	_was.clear()
	_slide(0.0)
	rig.global_transform = rig.here
	_show(false)
	_freeze(false)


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
	now += 1.0 / 60.0 if Engine.get_write_movie_path() != "" else minf((tick - _last) / 1000.0, 0.05)
	var step := 1.0 / 60.0 if Engine.get_write_movie_path() != "" else minf((tick - _last) / 1000.0, 0.05)
	_last = tick
	if not open and u <= 0.0:
		return
	u = clampf(u + step / (0.95 if open else -0.70), 0.0, 1.0)
	for a in art:
		a.hit = maxf(0.0, a.hit - step / 0.9)
		a.live(now)
	for p in pieces:
		if p.material_override is ShaderMaterial:
			p.material_override.set_shader_parameter("now", now)
	[_pose_table, _pose_card, _pose_bars][way - 1].call()
	if u <= 0.0:
		_closed()


func _input(e: InputEvent) -> void:
	if not open or u < 1.0 or not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed):
		return
	for i in 3:
		if Geometry2D.is_point_in_polygon(e.position, _outline(i)):
			touched = i
			spots[i][2].hit = 1.0
			_sound("card-flip", 1.0)
			if i == 0:
				_shut()
			get_viewport().set_input_as_handled()
			return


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


# ------------------------------------------------------------------ 1: a mesa virada

func _build_table() -> void:
	var px := Vector2(1210, 1775)
	var all := [Quadro.new().make(Quadro.TITLE, "Pausa", Rect2(105, 50, 1000, 290), 215)]
	all[0].framed = false
	for i in 3:
		all.append(Quadro.new().make(Quadro.GO + i, WORDS[i], Rect2(95, 385 + 445 * i, 1020, 375), 138))
	var board := _slab(Arena.HALF * 2.0, 0.0, _sheet(px, all), Kit.PRIMARY[0])
	board.material_override.set_shader_parameter("frame", 0.012)
	board.material_override.set_shader_parameter("aspect", px.y / px.x)
	for i in 3:
		spots[i] = [board, Rect2(all[i + 1].position / px, all[i + 1].size / px), all[i + 1]]


## A mesa e as cartas deitadas nela. Os montes ao lado e a carta que ficou no ar nao sao da mesa: so se recolhem para tras dela.
func _gather() -> void:
	for pile: Node3D in game.arena.get_children().slice(2):
		_aside.append([pile, pile.global_transform, -pile.global_position.x * 0.45])
	_moved.append([game.arena, game.arena.global_transform])
	for c: Card in get_tree().get_nodes_in_group("field"):
		if absf(c.spot.x) < Arena.HALF.x:
			_moved.append([c, c.global_transform])
		else:
			_aside.append([c, c.global_transform, -c.spot.x * 0.45])
	for n: Node in game.get_children():
		if n is Card and not n.is_in_group("field") and not n in game.foe_hand:
			_aside.append([n, n.global_transform, -n.global_position.x * 0.55])
		elif n is Rounds:
			_aside.append([n._shell, n._shell.global_transform, 2.0])
	for n: Node in game.fx.get_children():
		if n is Node3D and n.visible:
			_trail.append(n)


func _pose_table() -> void:
	var v := _ease(_part(u, 0.08, 0.85))
	var settle := sin(PI * _part(u, 0.80, 1.0)) * 0.035  # passa um pouco e assenta
	_slide(_ease(_part(u, 0.0, 0.35)))
	var end := -(PI * 0.5 + deg_to_rad(Rig.seat[2]) + 0.17)
	var turn := Basis(Vector3.RIGHT, (end - settle) * v)
	var to := rig.here * rig.at(Vector2(540, 1204), 5.24)
	_swing = Transform3D(turn, to * v + rig.here.basis * Vector3(0, -0.5, -2.6) * sin(PI * v))
	for m: Array in _moved:
		m[0].global_transform = _swing * m[1]
	for n: Node3D in _trail:
		n.visible = u < 0.45
	var tuck := _ease(_part(u, 0.30, 0.80))
	for m: Array in _aside:
		m[0].global_transform = (m[1] as Transform3D).translated(Vector3(m[2] * tuck, 0, 0))
	pieces[0].global_transform = _swing * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) , Vector3(0, -Arena.THICK - 0.01, 0))
	for i in art.size():
		art[i].write(_part(u, 0.45 + 0.09 * i, 0.70 + 0.09 * i))
	if _once("bate", 0.82):
		_sound("card-play", 0.6)


# ------------------------------------------------------------------ 2: a partida na carta

const CARD_PX := Vector2(800, 1144)

func _build_card() -> void:
	var first := _slab(Vector2.ONE, 0.0, null, Kit.ACCENT[0])
	first.material_override.set_shader_parameter("aspect", 16.0 / 9.0)
	var px := CARD_PX * 1.25
	var go: Control = Quadro.new().make(Quadro.GO, WORDS[0], Rect2(0, px.y - 350, px.x, 320), 150)
	go.framed = false
	var view: Control = Quadro.new().make(Quadro.TITLE, "", Rect2(Vector2.ZERO, px), 10)
	view.framed = false
	view.shot_to = Rect2(0, 0, px.x, px.y - 365)
	var sheet := _sheet(px, [view, go])
	var mine := _slab(Vector2(1, 1.43), 0.0, sheet, Kit.ACCENT[0])
	mine.material_override.set_shader_parameter("frame", 0.016)
	mine.material_override.set_shader_parameter("aspect", 1.43)
	spots[0] = [mine, Rect2(0, 0, 1, 1), go]
	var back := MeshInstance3D.new()
	back.mesh = QuadMesh.new()
	back.material_override = Kit.card(52, 0)
	back.material_override.set_shader_parameter("front", 30.0)
	add_child(back)
	pieces.append(back)
	for i in [1, 2]:
		var size := Vector2(500, 400)
		var q: Control = Quadro.new().make(Quadro.GO + i, WORDS[i], Rect2(Vector2.ZERO, size * 1.25), 118, true)
		q.edge = Kit.CREAM
		var c := _slab(Vector2(1, 0.8), 0.02, _sheet(size * 1.25, [q]), Kit.CREAM)
		spots[i] = [c, Rect2(0, 0, 1, 1), q]


func _pose_card() -> void:
	var vs: Vector2 = game.vs
	var v := _ease(_part(u, 0.0, 0.80))
	var turn := TAU * _ease(_part(u, 0.10, 0.80))
	var depth := 2.6
	var unit := 2.0 * Rig.HALF * depth / 1080.0   # um pixel, em metros, aqui
	var size := Vector2(1080, vs.y).lerp(CARD_PX, _ease(_part(u, 0.0, 0.55)))
	if u >= 0.55:
		size = CARD_PX
	var at := Vector2(540, 960).lerp(Vector2(540, 670), v)
	var sway := v * Vector2(sin(now * 1.3) * 0.045, cos(now * 1.1) * 0.03 - 0.10)
	var place := rig.here * Transform3D(Basis(Vector3.UP, turn + sway.x) * Basis(Vector3.RIGHT, sway.y), rig.at(at, depth + 1.0 * sin(PI * _part(u, 0.05, 0.80))))
	# O pedaco da tela que fica na carta: o oponente e a mesa.
	var crop := _ease(_part(u, 0.0, 0.45))
	var tall := lerpf(1.0, 1080.0 * 1.43 / vs.y, crop)
	var top := lerpf(0.0, 0.085, crop)
	var first := pieces[0]
	first.material_override.set_shader_parameter("region", Vector4(0, top, 1, tall))
	first.material_override.set_shader_parameter("frame", 0.016 * _part(u, 0.0, 0.15))
	first.material_override.set_shader_parameter("aspect", size.y / size.x)
	var shot_h: float = 1080.0 * art[0].shot_to.size.y / art[0].shot_to.size.x
	art[0].shot_from = Rect2(0, 272.0 + (vs.y - 1920.0) * 0.5, 1080, shot_h)
	if _shot != null:  # a foto tem o tamanho da janela, e nao o da tela de 1080
		var k := _shot.get_width() / vs.x
		art[0].shot_from = Rect2(art[0].shot_from.position * k, art[0].shot_from.size * k)
	first.global_transform = place * Transform3D(Basis.from_scale(Vector3(size.x * unit, size.y * unit, 1)), Vector3.ZERO)
	first.visible = turn < PI
	pieces[1].global_transform = place.scaled_local(Vector3.ONE * size.x * unit)
	pieces[1].visible = turn >= PI
	var back := pieces[2]
	back.global_transform = place * Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(size.x * unit, size.y * unit, 1)), Vector3.ZERO)
	back.visible = cos(turn) < 0.0
	for i in 2:
		var e := 1.0 - pow(1.0 - _part(u, 0.55 + 0.12 * i, 0.88 + 0.12 * i), 3.0)
		var side := -1.0 if i == 0 else 1.0
		var hit: float = spots[i + 1][2].hit
		var px := Vector2(540 + side * 250, lerpf(2300, 1580, e) + sin(now * 1.6 + i * 1.4) * 5.0)
		var turn2 := Basis(Vector3.BACK, -side * 0.035) * Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.UP, -side * 0.10)
		pieces[3 + i].global_transform = rig.here * Transform3D(turn2, rig.at(px, depth)).scaled_local(Vector3.ONE * 455.0 * unit * (1.0 - 0.10 * pow(hit, 3.0)))
	if _once("vira", 0.35):
		_sound("card-flip", 0.9)
	if _once("cartas", 0.62):
		_sound("card-flip", 1.2)


# ------------------------------------------------------------------ 3: as duas barras

const FAR := 10.6             ## onde o chao passa pelo pe delas

func _build_bars() -> void:
	var unit := 2.0 * Rig.HALF * FAR / 1080.0
	for i in [1, 2]:
		var size := Vector2(322, 570)
		var q: Control = Quadro.new().make(Quadro.GO + i, WORDS[i], Rect2(Vector2.ZERO, size * 1.4), 106, true)
		var bar := _slab(size * unit, 0.9, _sheet(size * 1.4, [q]), Kit.ACCENT[0])
		bar.material_override.set_shader_parameter("front", 0.0)  # a carta que ficou no ar passa por cima
		spots[i] = [bar, Rect2(0, 0, 1, 1), q]
	var px := Vector2(1300, 560)
	var go: Control = Quadro.new().make(Quadro.GO, WORDS[0], Rect2(Vector2.ZERO, px), 168)
	var slab := _slab(Vector2(px.x / px.y, 1.0), 0.07, _sheet(px, [go]), Kit.ACCENT[0])
	spots[0] = [slab, Rect2(0, 0, 1, 1), go]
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
		var hit: float = spots[i + 1][2].hit
		var foot := rig.here * rig.at(Vector2(540 + side * 290, 768), FAR)
		# De pe no chao, um pouco viradas para o meio e pendendo para tras.
		var b := Basis(Vector3.UP, -side * 0.16) * Basis(Vector3.RIGHT, -0.60 - 0.05 * pow(hit, 3.0))
		pieces[i].global_transform = Transform3D(b, foot + Vector3.UP * high + b.y * size.y * 0.5)
		pieces[3 + i].global_position = foot + Vector3(0, 0.02, -0.4)
		pieces[3 + i].visible = fall >= 1.0
		if fall >= 1.0 and open:
			jolt += 0.05 * exp(-(u - 0.42 - 0.20 * i) * 22.0)
		if _once("barra%d" % i, 0.42 + 0.20 * i):
			_sound("card-play", 0.55 + 0.05 * i)
	rig.global_transform = rig.here * Transform3D(Basis(), Vector3(0, jolt, 0))
	var e := 1.0 - pow(1.0 - _part(u, 0.55, 1.0), 3.0)
	var depth := 3.0
	var wide := 840.0 / 1080.0 * 2.0 * Rig.HALF * depth / (1300.0 / 560.0)
	var press: float = pow(spots[0][2].hit, 3.0)
	pieces[2].global_transform = rig.here * Transform3D(Basis(Vector3.RIGHT, lerpf(-1.35, -0.42, e)), rig.at(Vector2(540, lerpf(2350, 1640, e)), depth)).scaled_local(Vector3.ONE * wide * (1.0 - 0.06 * press))
