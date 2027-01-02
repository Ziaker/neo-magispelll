class_name Pause
extends Node3D
## A pausa, Duas barras: o sinal de pausa cai dos dois lados do oponente, com Reiniciar e Sair; embaixo ficam Continuar, Opcoes,
## Regras e Personagens, e a mesa continua a vista. Abre pela placa do turno, pelo Voltar do Android e sozinha quando o aplicativo sai da frente.
##
## Para a partida parar de verdade sem mexer nos relogios do jogo, param juntos a arvore e o tempo do motor: so a arvore
## deixaria correr os create_timer e o TIME dos desenhos. Tudo o que se move na pausa usa o relogio daqui.

enum { GO, SETUP, AGAIN, LEAVE, RULES, WHO }

const PIECE := preload("res://shaders/pausa_peca.gdshader")
const STILL := 0.00001        ## quase zero: ha contas do jogo que dividem pelo tempo do quadro
const WORDS := ["Continuar", "Opções", "Reiniciar", "Sair", "Regras", "Personagens"]
const SURE := "Certeza?"      ## Reiniciar e Sair pedem um segundo toque
const SOUNDS := -2            ## a Lista de sons, que nao e uma das placas
const NEXT := "Vale na próxima partida"
const ROWS := {3: "loss", 4: "reactions", 5: "pause", 6: "toss_by", 7: "draw_by"}   ## linha das opcoes -> o que ela muda no jogo
const LOWER := {GO: Rect2(0, 0, 770, 270), SETUP: Rect2(790, 0, 510, 270), RULES: Rect2(0, 290, 640, 270), WHO: Rect2(660, 290, 640, 270)}   ## as de baixo, numa folha de 1300 x 560
const FAR := 10.6             ## onde o chao passa pelo pe das barras

var game: Node3D
var rig: Rig
var now := 0.0                ## o relogio da pausa
var open := false
var u := 0.0                  ## 0 = no jogo, 1 = pausa aberta
var asking := -1              ## a barra que espera o segundo toque
var gone := -1.0              ## Reiniciar ou Sair confirmado: quanto falta para a cena trocar
var pieces: Array[MeshInstance3D] = []
var spots: Array = [null, null, null, null, null, null]   ## por escolha: a peca e o desenho dela
var setup_open := false       ## as opcoes estao abertas por cima da pausa
var reading: Help             ## as Regras ou as fichas, abertas por cima dela
var menu: Options
var back: Plate
var b_sounds: Plate           ## abre a Lista de sons, das opcoes da pausa
var _cracks: Array[MeshInstance3D] = []
var _art: Array[PauseSign] = []
var _sheets: Array[SubViewport] = []
var _last := 0
var _speed := 1.0             ## a velocidade do jogo quando parou: pode ser no meio de uma camera lenta
var _eye := Transform3D()     ## e a camera, com o tremor daquele instante
var _was := {}                ## o que foi escondido, para devolver igual
var _base := {}               ## altura da mao e das placas de baixo, sem a descida da pausa
var _put := {}                ## e a que a pausa pos: diferente dela, foi o jogo que mexeu (a tela mudou de tamanho)
var _voice := AudioStreamPlayer.new()
var _s := 0.0                 ## 1 = opcoes abertas
var _layer := CanvasLayer.new()
var _page := Control.new()
var _dark := ColorRect.new()
var _title := Label.new()
var _note := Label.new()
var _noted := 0.0
var _refill_later := false


## A placa do turno, "Turno 3 · Estratégia", com o sinal de pausa na ponta. No golpe ela para de responder, como os outros botoes.
class TurnPlate extends Plate:
	const SIGN := 92.0
	var game: Node3D
	var plain := false              ## com a pausa aberta ela so diz o turno

	func ready_now() -> bool:
		return not game._fighting and game.phase != game.Phase.BUSY

	func still() -> void:
		scale = Vector2.ONE
		queue_redraw()

	func _process(delta: float) -> void:
		button = game.b_glossary.modulate.a > 0.5
		super(delta)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.VOID, paper))
		var hatched := button
		button = button and not plain
		var key := str(_tick % 3, size, color, enabled, chosen, button)
		if not _sketches.has(key):
			if _sketches.size() > 30:
				_sketches.clear()
			_sketches[key] = _sketch()
		button = hatched
		draw_mesh(_sketches[key], null)
		var a: float = 0.0 if plain else game.b_glossary.modulate.a
		var fs := int(font_size * minf(1.0, (size.x - SIGN - rim) / maxf(_width(text, font_size), 1.0)))
		_text(text, Vector2((size.x - SIGN * a - _width(text, fs)) * 0.5, size.y * 0.5), fs, Kit.CREAM)   # sem o sinal, o texto vai para o meio
		if a <= 0.0:
			return
		if not ready_now():
			a *= 0.45
		var rng := _rng(5)
		for i in 2:
			var at := Vector2(size.x - 66.0 + i * 27.0, size.y * 0.5)
			var bar := PackedVector2Array()
			for p: Vector2 in [Vector2(-8, -22), Vector2(8, -22), Vector2(8, 22), Vector2(-8, 22)]:
				bar.append(at + p + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5)))
			draw_colored_polygon(bar, Color(Kit.CREAM, a))


func setup(main: Node3D) -> Pause:
	game = main
	rig = game.rig
	process_mode = Node.PROCESS_MODE_ALWAYS
	return self


func _ready() -> void:
	_voice.bus = Prefs.BUS
	add_child(_voice)
	_build_bars()
	_build_setup()
	_show(false)


# ------------------------------------------------------------------ parar e voltar

## O toque na placa do turno.
func touch() -> void:
	if game.l_phase.ready_now():
		stop()


## Para a partida onde ela estiver. "at_once" = sem a queda das barras: quem volta ao aplicativo ja a encontra parada.
func stop(at_once := false) -> void:
	if not game.playing or gone >= 0.0:
		return
	if not _held():
		_hold()
	if not open:
		open = true
	if at_once:
		u = 1.0
	_pose()


## Continuar.
func resume() -> void:
	if not open or gone >= 0.0 or reading != null:
		return
	_ask(-1)
	if setup_open:
		_close_setup()
	open = false


func _held() -> bool:
	return not _base.is_empty()


func _hold() -> void:
	game.ties.let_go()
	game._let_go()   # o dedo que arrastava nao vai avisar que saiu
	game._close_menus()
	game.spells.vanish()
	_speed = Engine.time_scale
	_eye = rig.global_transform
	get_tree().paused = true
	Engine.time_scale = STILL
	for n: Node in game.ui.get_children() + game.find_children("*", "CanvasLayer", true, false):
		if n != game.ui and n != _layer and not Kit.is_demo(n) and not n in [game.panels[0], game.panels[1], game.l_phase, game.b_ready] and n.visible:
			_was[n] = true
			n.visible = false
	for n: Node3D in [game.keywords._shade, game.keywords._open]:   # a carta que estava sendo lida taparia as barras
		if n != null and n.visible:
			_was[n] = true
			n.visible = false
	game.l_phase.plain = true
	game.l_phase.still()
	for n: Node in [game.holder, game.panels[0], game.b_ready]:
		_base[n] = n.position.y
		_put[n] = n.position.y
	_dress()
	_show(true)
	spots[SETUP][0].visible = game.lesson == 0   # a aula tem as opcoes dela


## Tudo volta exatamente ao que era, e so entao o tempo anda.
func _free_game() -> void:
	_slide(0.0)
	for n: Variant in _was:
		if is_instance_valid(n):
			n.visible = true
	_was.clear()
	_base.clear()
	_put.clear()
	rig.global_transform = _eye
	game.l_phase.plain = false
	game.l_phase.still()
	_show(false)
	get_tree().paused = false
	Engine.time_scale = _speed
	if _refill_later:
		_refill_later = false
		game._refill(0.0)   # de volta a compra automatica, a mao enche


func _show(on: bool) -> void:
	for p in pieces:
		p.visible = on
	for v in _sheets:  # com a pausa fechada as folhas quase nao ocupam memoria
		var px: Vector2i = v.get_meta("px")
		v.size = px if on else Vector2i(2, 2)
		v.msaa_2d = Viewport.MSAA_4X if on else Viewport.MSAA_DISABLED
	if on:  # as texturas delas acabam de ser refeitas: os materiais pegam as novas
		for p in pieces:
			if p.material_override is ShaderMaterial:
				p.material_override.set_shader_parameter("face", p.material_override.get_shader_parameter("face"))
			else:
				p.material_override.albedo_texture = p.material_override.albedo_texture
	_paint_sheets(on)


## Cada folha se desenha uma vez e fica: quem muda o desenho pede outra.
func _paint_sheets(on: bool) -> void:
	for v in _sheets:
		v.render_target_update_mode = SubViewport.UPDATE_ONCE if on else SubViewport.UPDATE_DISABLED


## A cor e a fonte de agora: o personagem e escolhido depois de a pausa existir.
func _dress() -> void:
	for a in _art:
		a.edge = Kit.ACCENT[0]
		if a.kind == PauseSign.CRACK:
			a.ink = Kit.ACCENT[0]
		a.queue_redraw()
	for p in pieces:
		if p.material_override is ShaderMaterial:
			p.material_override.set_shader_parameter("ink", Kit.ACCENT[0])
	for line: Array in menu._choices:
		for b: Plate in line:
			b.color = Kit.ACCENT[0]
			b.redo()
	b_sounds.color = Kit.ACCENT[0]
	b_sounds.redo()
	menu.color = Kit.ACCENT[0]
	menu.redo()
	menu.wear_font()
	for l: Label in [_title, _note]:
		l.add_theme_font_override("font", Kit.FONT)


func _sound(name: String, pitch := 1.0) -> void:
	if game.fx.muted or name in Prefs.hushed:
		return
	var it := Fx.voice_of(name, pitch, -4.0)   # os da interface, na altura em que o jogo os toca
	if it.is_empty():
		return
	_voice.stream = it[0]
	_voice.pitch_scale = it[1]
	_voice.volume_db = it[2]
	_voice.play()


func _process(_delta: float) -> void:
	var tick := Time.get_ticks_msec()
	var step := 1.0 / 60.0 if Engine.get_write_movie_path() != "" or DisplayServer.get_name() == "headless" else minf((tick - _last) / 1000.0, 0.05)
	_last = tick
	if not _held():
		return
	now += step
	_pose_setup(step)
	u = clampf(u + step / (0.95 if open else -0.70), 0.0, 1.0)
	var beat := int(now * 7.0)
	for i in _art.size():  # o giz so muda 7 vezes por segundo, ou enquanto o toque brilha
		var a := _art[i]
		a.hit = maxf(0.0, a.hit - step / 0.9)
		if beat != a._tick or a.hit > 0.0:
			a.live((beat + 0.5) / 7.0)
			if reading == null:
				_sheets[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	for p in pieces:
		if p.material_override is ShaderMaterial:
			p.material_override.set_shader_parameter("now", now)
	_pose()
	if gone >= 0.0:
		gone -= step
		if gone < 0.0:
			game.start_over(asking == AGAIN)
			set_process(false)
	elif u <= 0.0 and not open:
		_free_game()


## O Voltar do Android pausa e, na pausa, continua. Sair do aplicativo pausa; no navegador, sair da aba.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if open:
				resume()
			else:
				stop()
		NOTIFICATION_APPLICATION_PAUSED:
			stop(true)
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if OS.has_feature("web"):
				stop(true)


func _input(e: InputEvent) -> void:
	if setup_open or _s > 0.0 or reading != null or not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed):
		return
	if not _held():
		if game.tabletop.locked and game.l_phase.get_global_rect().has_point(e.position):   # o anuncio da fase segura os toques, menos este
			get_viewport().set_input_as_handled()
			touch()
		return
	get_viewport().set_input_as_handled()
	if not open or u < 1.0 or gone >= 0.0:
		return
	for i in spots.size():
		if spots[i][0].visible and Geometry2D.is_point_in_polygon(e.position, _outline(i)):
			_choose(i)
			return
	_ask(-1)


func _choose(i: int) -> void:
	spots[i][1].hit = 1.0
	if i == asking:
		gone = 0.30
		return
	_ask(i if i in [AGAIN, LEAVE] else -1)
	if i == GO:
		resume()
		return
	if i in [RULES, WHO]:
		_read(i)
		return
	_sound("inspect-open" if i == SETUP else "ui-tap")
	if i == SETUP:
		setup_open = true
		_show_setup()


## As Regras e as fichas, que abrem em quem voce e. A partida segue parada, e a pausa espera por baixo.
func _read(i: int) -> void:
	reading = SoundList.new().setup(game) if i == SOUNDS else Rulebook.new().setup(game) if i == RULES else Profiles.new().of(game.role(0)).setup(game)
	game.add_child(reading)
	_paint_sheets(false)
	await reading.closed
	_paint_sheets(true)
	reading.queue_free()
	reading = null


## A palavra da barra tocada vira a pergunta; -1 desfaz.
func _ask(i: int) -> void:
	asking = i
	for k: int in [AGAIN, LEAVE]:
		var q: PauseSign = spots[k][1]
		q.asking = k == i
		q.text = SURE if k == i else WORDS[k]
		q.queue_redraw()
		_sheets[_art.find(q)].render_target_update_mode = SubViewport.UPDATE_ONCE


# ------------------------------------------------------------------ as opcoes, por cima da pausa

func _build_setup() -> void:
	_layer.layer = 5
	add_child(_layer)
	_layer.add_child(_page)
	_page.mouse_filter = Control.MOUSE_FILTER_STOP
	_dark.color = Color(Kit.VOID, 0.94)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_dark)
	for l: Label in [_title, _note]:
		l.add_theme_color_override("font_color", Kit.CREAM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_page.add_child(l)
	_title.text = WORDS[SETUP]
	_title.add_theme_font_size_override("font_size", 130)
	_note.text = NEXT
	_note.add_theme_font_size_override("font_size", 44)
	menu = Options.new().build([[3, "Perder vida", Wound.NAMES], [4, "Reações", ["Desligadas", "1", "2", "3"]],
			[5, "Pausa", ["Não", "1 s", "2 s", "3 s", "4 s", "5 s"]], [6, "Descarte", ["Tocar", "Arrastar"]], [7, "Compra", ["Automática", "Manual"]]])
	for l in menu._labels:
		l.add_theme_font_size_override("font_size", 42)
	for line: Array in menu._choices:
		for b: Plate in line:
			b.font_size = 42
	menu.picked.connect(_on_setup)
	_page.add_child(menu)
	back = Plate.new().setup(Rect2(), "Voltar", 64, true)
	back.color = Kit.CREAM
	back.pressed.connect(func() -> void:
		_close_setup()
		_sound("ui-tap", 0.92))
	_page.add_child(back)
	b_sounds = Plate.new().setup(Rect2(), "Lista de sons", 64, true)
	b_sounds.pressed.connect(func() -> void:
		if reading == null and setup_open:
			_read(SOUNDS))
	_page.add_child(b_sounds)
	_page.visible = false


func _close_setup() -> void:
	setup_open = false
	game._save()


func _show_setup() -> void:
	var values := {}
	for row: int in ROWS:
		values[row] = game.get(ROWS[row])
	menu.show_values(values)


func _on_setup(row: int, choice: int) -> void:
	if not setup_open:
		return
	if row == 6 and choice != game.toss_by:
		game.unmark()
	game.set(ROWS[row], choice)
	if row == 4:
		_noted = 1.6
	if row == 7:
		_refill_later = game.phase == game.Phase.DRAW
	_show_setup()
	_sound("ui-toggle")


func _pose_setup(step: float) -> void:
	_s = clampf(_s + step / (0.26 if setup_open else -0.20), 0.0, 1.0)
	_page.visible = _s > 0.0
	if not _page.visible:
		_noted = 0.0
		return
	var vs: Vector2 = game.vs
	var e := smoothstep(0.0, 1.0, _s)
	_page.size = vs
	_page.modulate.a = e
	_dark.size = vs
	var rise := (1.0 - e) * 90.0
	_title.position = Vector2(0, vs.y * 0.5 - 720 + rise)
	_title.size = Vector2(vs.x, 180)
	menu.place(Rect2(20, vs.y * 0.5 - 480 + rise, vs.x - 40, 830))
	var row: Array = menu._choices[1]         # "Desligadas" pede mais largura que os numeros
	var wide: float = (row[3].position.x + row[3].size.x - row[0].position.x + 14.0) / 5.0
	var left: float = row[0].position.x
	for i in 4:
		row[i].place(Rect2(left if i == 0 else left + wide * (i + 1), row[i].position.y, wide * (2.0 if i == 0 else 1.0) - 14.0, row[i].size.y))
	_noted = maxf(0.0, _noted - step)
	_note.modulate.a = minf(1.0, _noted / 0.25)
	_note.position = Vector2(0, vs.y * 0.5 + 362 + rise)
	_note.size = Vector2(vs.x, 70)
	back.place(Rect2(vs.x * 0.5 - 260, vs.y * 0.5 + 640 + rise, 520, 170))
	b_sounds.place(Rect2(vs.x * 0.5 - 360, vs.y * 0.5 + 446 + rise, 720, 160))
	for line: Array in menu._choices + [[back, b_sounds]]:   # o tempo do jogo esta parado: o botao apertado volta por aqui
		for b: Plate in line:
			b.scale = b.scale.lerp(Vector2.ONE, 1.0 - exp(-12.0 * step))


# ------------------------------------------------------------------ pecas

## Uma folha desenhada fora da tela, que veste a frente de uma peca.
func _sheet(px: Vector2, drawing: PauseSign, clear := false) -> Texture2D:
	var v := SubViewport.new()
	v.set_meta("px", Vector2i(px))  # o tamanho e o alisamento dela so valem com a pausa aberta: _show
	v.size = Vector2i(2, 2)
	v.disable_3d = true
	v.transparent_bg = clear
	add_child(v)
	if not clear:
		var paper := ColorRect.new()
		paper.color = Kit.VOID
		paper.size = px
		v.add_child(paper)
	v.add_child(drawing)
	_art.append(drawing)
	_sheets.append(v)
	return v.get_texture()


## Placa grossa, centrada na frente dela, que olha para +Z.
func _slab(size: Vector2, thick: float, face: Texture2D) -> MeshInstance3D:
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
	m.material_override.shader = PIECE
	m.material_override.set_shader_parameter("face", face)
	m.material_override.set_shader_parameter("paper", Kit.VOID)
	m.set_meta("size", size)
	add_child(m)
	pieces.append(m)
	return m


func _build_bars() -> void:
	var unit := 2.0 * Rig.HALF * FAR / 1080.0
	for i: int in [AGAIN, LEAVE]:
		var size := Vector2(322, 570)
		var q := PauseSign.new().make(PauseSign.GO + i, WORDS[i], Rect2(Vector2.ZERO, size * 1.4), 106, true)
		var bar := _slab(size * unit, 0.9, _sheet(size * 1.4, q))
		bar.material_override.set_shader_parameter("front", 0.0)  # a carta que ficou no ar passa por cima
		spots[i] = [bar, q]
	for i: int in LOWER:
		var px: Vector2 = LOWER[i].size
		var q := PauseSign.new().make(PauseSign.GO + i, WORDS[i], Rect2(Vector2.ZERO, px), 112 if i == GO else 94, true)
		spots[i] = [_slab(px / 560.0, 0.07, _sheet(px, q)), q]
	for i in 2:
		var crack := PauseSign.new().make(PauseSign.CRACK, "", Rect2(0, 0, 900, 500), 10)
		var m := MeshInstance3D.new()
		m.mesh = PlaneMesh.new()
		m.mesh.size = Vector2(900, 500) * unit * 0.62
		var mat := Kit.flat(Color.WHITE)
		mat.albedo_texture = _sheet(Vector2(900, 500), crack, true)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		add_child(m)
		pieces.append(m)
		_cracks.append(m)


## O contorno de uma escolha, na tela.
func _outline(i: int) -> PackedVector2Array:
	var m: MeshInstance3D = spots[i][0]
	var h: Vector2 = m.get_meta("size") * 0.5
	var out := PackedVector2Array()
	for p: Vector2 in [Vector2(-h.x, h.y), h, Vector2(h.x, -h.y), -h]:
		out.append(rig.unproject_position(m.global_transform * Vector3(p.x, p.y, 0)))
	return out


func center(i: int) -> Vector2:
	var o := _outline(i)
	return (o[0] + o[1] + o[2] + o[3]) * 0.25


## A sua mao e as placas de baixo saem pelo pe da tela, de onde estiverem.
func _slide(v: float) -> void:
	for n: Node in _base:
		if absf(n.position.y - _put[n]) > 0.0001:
			_base[n] = n.position.y
		n.position.y = _base[n] + v * (-1.3 if n == game.holder else 620.0)
		_put[n] = n.position.y


static func _ease(v: float) -> float:
	v = clampf(v, 0.0, 1.0)
	return v * v * v * (v * (v * 6.0 - 15.0) + 10.0)


static func _part(v: float, a: float, b: float) -> float:
	return clampf((v - a) / (b - a), 0.0, 1.0)


func _pose() -> void:
	_slide(_ease(_part(u, 0.0, 0.40)))
	var view: Transform3D = game._view_xf()
	var jolt := 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var fall := _part(u, 0.10 + 0.20 * i, 0.42 + 0.20 * i)
		var high := 11.0 * (1.0 - fall * fall)
		var size: Vector2 = pieces[i].get_meta("size")
		var hit: float = spots[i + 2][1].hit
		var foot := view * rig.at(Vector2(540 + side * 290, 768), FAR)
		# De pe no chao, um pouco viradas para o meio e pendendo para tras.
		var b := Basis(Vector3.UP, -side * 0.16) * Basis(Vector3.RIGHT, -0.60 - 0.05 * pow(hit, 3.0))
		pieces[i].global_transform = Transform3D(b, foot + Vector3.UP * high + b.y * size.y * 0.5)
		_cracks[i].global_position = foot + Vector3(0, 0.02, -0.4)
		_cracks[i].visible = fall >= 1.0
		if fall >= 1.0 and open:
			jolt += 0.05 * exp(-(u - 0.42 - 0.20 * i) * 22.0)
	# No golpe a camera esta perto da mesa: ela recua ate o lugar de sempre, e volta ao continuar.
	var eye := view if rig.here.is_equal_approx(view) else rig.here.interpolate_with(view, _ease(_part(u, 0.0, 0.40)))
	rig.global_transform = eye * Transform3D(Basis(), Vector3(0, jolt if Prefs.shake else 0.0, 0))
	var e := 1.0 - pow(1.0 - _part(u, 0.55, 1.0), 3.0)
	var depth := 3.0
	var wide := 840.0 / 1080.0 * 2.0 * Rig.HALF * depth / (1300.0 / 560.0)
	var lower := eye * Transform3D(Basis(Vector3.RIGHT, lerpf(-1.35, -0.42, e)), rig.at(Vector2(540, lerpf(2350, 1640, e)), depth)).scaled_local(Vector3.ONE * wide)
	for i: int in LOWER:
		var press: float = pow(spots[i][1].hit, 3.0)
		var off: Vector2 = (LOWER[i].get_center() - Vector2(650, 280)) / 560.0
		if i == GO and game.lesson > 0:
			off.x = 0.0
		spots[i][0].global_transform = lower.translated_local(Vector3(off.x, -off.y, 0)).scaled_local(Vector3.ONE * (1.0 - 0.06 * press))
