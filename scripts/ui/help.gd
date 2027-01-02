class_name Help
extends Node3D
## A base das telas de Regras (rulebook.gd) e das fichas dos personagens (profiles.gd): abre por cima do titulo, da escolha de
## personagem ou da pausa, le o toque e volta para de onde veio. Tem camera propria, longe da mesa, para nao mexer em nada do jogo.
## Na pausa a arvore esta parada e o tempo quase tambem: aqui ele volta a andar, e a partida segue presa pela arvore.

signal closed

const TAP := 30.0                 ## ate onde o dedo anda e ainda e um toque
const AWAY := Vector3(0, 300, 0)  ## onde fica a camera daqui
const VEIL := 0.14                ## o escuro entre a tela de antes e esta

var game: Node3D
var rig := Rig.new()
var vs := Vector2(1080, 1920)     ## a largura e sempre 1080; a sobra de uma tela larga fica dos lados
var now := 0.0
var tick := 0
var seen := 0.0                   ## 0 = fechada, 1 = aberta
var open := false
var catcher := Control.new()      ## le todo toque da tela
var frame := Control.new()        ## a faixa de 1080 no meio da tela
var page := Control.new()         ## onde cada tela desenha
var back: Plate
var field: LineEdit               ## a busca; so nas Regras
var clear: Plate
var scroll := 0.0
var speed := 0.0
var _down := Vector2.INF
var _moved := 0.0
var _layer := CanvasLayer.new()
var _veil := ColorRect.new()
var _voice := AudioStreamPlayer.new()
var _hid: Array[Node] = []        ## o que se escondeu, para devolver igual
var _speed := 1.0
var _quits := true
var _painted := []                ## o que a folha mostrava quando foi desenhada


func setup(main: Node3D) -> Help:
	game = main
	process_mode = Node.PROCESS_MODE_ALWAYS
	return self


func _ready() -> void:
	_voice.bus = Prefs.BUS
	add_child(_voice)
	add_child(rig)
	rig.move(Transform3D(Basis(), AWAY), 0.0)
	var sky := MeshInstance3D.new()   # o mesmo vazio da mesa (main.gd)
	sky.mesh = QuadMesh.new()
	sky.mesh.size = Vector2(200, 200)
	sky.material_override = Kit.flat(Kit.VOID)
	sky.position.z = -70.0
	rig.add_child(sky)
	_layer.layer = 6
	add_child(_layer)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.draw.connect(paint)
	catcher.gui_input.connect(_touch)
	for c: Control in [catcher, frame, _veil]:
		_layer.add_child(c)
	frame.add_child(page)
	_veil.color = Color8(6, 6, 6, 0)   # o vazio como a camera o mostra: a cor crua sairia mais clara
	back = plate("Voltar", Rect2(), 60)
	back.pressed.connect(leave)
	frame.visible = false
	get_viewport().size_changed.connect(_place)
	_place()
	_enter()


func _place() -> void:
	var real := get_viewport().get_visible_rect().size
	vs = Vector2(1080, real.y)
	rig.widen(real.x)
	catcher.size = real
	_veil.size = real
	frame.position = Vector2((real.x - 1080.0) * 0.5, 0)
	frame.size = vs
	page.size = vs
	back.place(Rect2(vs.x * 0.5 - 230, vs.y - 160, 460, 126))


func plate(text: String, rect: Rect2, fs: int) -> Plate:
	var p := Plate.new().setup(rect, text, fs, true)
	p.color = Kit.CREAM
	p.modulate.a = 0.0
	frame.add_child(p)
	return p


## A caixa de busca, no alto: o teclado do celular ocupa a metade de baixo.
func search(rect: Rect2) -> void:
	field = LineEdit.new()
	for s in ["normal", "focus", "read_only"]:
		field.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	field.add_theme_font_override("font", Kit.FONT)
	field.add_theme_font_size_override("font_size", 60)
	field.add_theme_color_override("font_color", Kit.CREAM)
	field.add_theme_color_override("caret_color", Kit.CREAM)
	field.add_theme_color_override("font_placeholder_color", Color(Kit.CREAM, 0.55))
	field.placeholder_text = "Buscar"
	field.caret_blink = true
	field.position = rect.position + Vector2(110, 0)
	field.size = rect.size - Vector2(240, 0)
	field.modulate.a = 0.0
	field.set_meta("box", rect)
	field.text_changed.connect(func(t: String) -> void:
		clear.visible = t != ""
		scroll = 0.0
		speed = 0.0
		looked(t))
	frame.add_child(field)
	clear = plate("×", Rect2(rect.end.x - 116, rect.position.y + 12, 104, rect.size.y - 24), 70)
	clear.visible = false
	clear.pressed.connect(func() -> void:
		field.text = ""
		field.text_changed.emit(""))


## A moldura e a lupa.
func paint_search(ink: Color) -> void:
	var box: Rect2 = field.get_meta("box")
	var rng := rough(5)
	HelpArt.frame(page, box, ink, 5.0 if field.has_focus() else 3.5, rng)
	var c := box.position + Vector2(56, box.size.y * 0.5 - 6)
	page.draw_arc(c, 21.0, 0.0, TAU, 24, ink, 5.0, true)
	HelpArt.line(page, c + Vector2(15, 15), c + Vector2(34, 34), ink, 7.0, rng, 1.0)


func rough(salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = tick % 3 + salt * 13
	return rng


## Na pausa os sons do jogo estao parados: estes tocam daqui.
func sound(name: String, pitch := 1.0) -> void:
	if game.fx.muted or name in Prefs.hushed:
		return
	var it := Fx.voice_of(name, pitch, -6.0)
	if it.is_empty():
		return
	_voice.stream = it[0]
	_voice.pitch_scale = it[1]
	_voice.volume_db = it[2]
	_voice.play()


# ------------------------------------------------------------------ entrar e sair

func _enter() -> void:
	_speed = Engine.time_scale
	Engine.time_scale = 1.0
	_quits = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false
	await _dim(1.0)
	for n: Node in game.find_children("*", "CanvasLayer", true, false):
		if n != _layer and not Kit.is_demo(n) and n.visible:
			_hid.append(n)
			n.visible = false
	rig.make_current()
	await build()
	frame.visible = true
	open = true
	entered()
	await _dim(0.0)


## Voltar.
func leave() -> void:
	if not open:
		return
	open = false
	if field != null:
		field.release_focus()
	while seen > 0.0:
		await get_tree().process_frame
	await _dim(1.0)
	frame.visible = false
	for n in _hid:
		if is_instance_valid(n):
			n.visible = true
	game.rig.make_current()
	await _dim(0.0)
	get_tree().quit_on_go_back = _quits
	Engine.time_scale = _speed
	closed.emit()


func _dim(to: float) -> void:
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", to, VEIL)
	await tw.finished
	if to <= 0.0:
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE


## O Voltar do Android faz o mesmo que o botao daqui.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and open:
		leave()


func _process(delta: float) -> void:
	if not frame.visible:
		return
	now += delta
	seen = clampf(seen + delta / (0.45 if open else -0.32), 0.0, 1.0)
	back.modulate.a = smoothstep(0.4, 1.0, seen)
	if field != null:
		field.modulate.a = back.modulate.a
		clear.modulate.a = back.modulate.a
	if _down == Vector2.INF:
		scroll += speed * delta
		speed *= exp(-4.0 * delta)
		scroll = lerpf(scroll, clampf(scroll, 0.0, last()), 1.0 - exp(-14.0 * delta))
	live(delta)
	tick = int(now * 7.0)
	var own: Variant = looks()
	var key := [tick % 3, seen, vs, Lang.now(), Kit.FONT, field != null and field.has_focus(), own]
	if own == null or key != _painted:
		_painted = key
		page.queue_redraw()


## Corre com o dedo para cima e para baixo; "swiped" e o arraste para os lados.
func _touch(e: InputEvent) -> void:
	if not open:
		_down = Vector2.INF
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = e.position - frame.position
		if e.pressed:
			_down = at
			_moved = 0.0
			speed = 0.0
			if field != null:
				field.release_focus()
		elif _down != Vector2.INF:
			var went := at - _down
			_down = Vector2.INF
			if _moved < TAP:
				speed = 0.0
				tapped(at)
			elif absf(went.x) > absf(went.y) * 1.3 and absf(went.x) > 90.0:
				speed = 0.0
				swiped(-1 if went.x > 0.0 else 1)
	elif e is InputEventMouseMotion and _down != Vector2.INF:
		_moved = maxf(_moved, (e.position - frame.position).distance_to(_down))
		var step: float = -e.relative.y
		if scroll + step < 0.0 or scroll + step > last():
			step *= 0.25
		scroll += step
		speed = lerpf(speed, step * 60.0, 0.5)


# ------------------------------------------------------------------ o que cada tela muda

func build() -> void:
	pass

func entered() -> void:
	pass

func live(_delta: float) -> void:
	pass

func paint() -> void:
	pass

## O que "paint" usa e so aquela tela tem: a folha so e refeita quando isto, o tremor, a abertura, a fonte ou o idioma mudam.
## As listas vao em copia. null = refaz em todo quadro.
func looks() -> Variant:
	return null

func last() -> float:
	return 0.0

func tapped(_at: Vector2) -> void:
	pass

func swiped(_way: int) -> void:
	pass

func looked(_what: String) -> void:
	pass
