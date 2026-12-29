extends Node3D
## PROTOTIPO: a base das telas de Regras (demo=ajuda) e de fichas (demo=fichas). Esconde a partida, desenha o titulo, o botao
## Voltar e a busca, e le o toque. Cada opcao e um script que muda "build", "live", "paint", "tapped" e "story".

const Textos := preload("res://scripts/debug/ajuda/textos.gd")
const Desenho := preload("res://scripts/debug/ajuda/desenho.gd")
const TAP := 30.0                 ## ate onde o dedo anda e ainda e um toque

var demo: Demo
var game: Node3D
var rig: Rig
var vs := Vector2(1080, 1920)
var now := 0.0
var tick := 0
var seen := 0.0                   ## 0 = fechada, 1 = aberta
var open := false
var layer := CanvasLayer.new()
var catcher := Control.new()      ## le todo toque da tela
var page := Control.new()         ## onde a opcao desenha
var list_page: Control            ## o que corre, cortado entre o alto e o pe da tela; mesmas medidas da pagina
var back: Plate
var field: LineEdit               ## a busca; so nas Regras
var clear: Plate
var opener: Plate
var scroll := 0.0
var speed := 0.0
var _down := Vector2.INF
var _moved := 0.0
var _first := true


func run(d: Demo) -> void:
	demo = d
	game = d.game
	rig = game.rig
	vs = game.vs
	layer.layer = 3
	add_child(layer)
	for n: Node in game.get_children():
		if (n is Node3D or n is CanvasLayer) and n != rig and n != demo and not n in keep():
			n.visible = false
	game.holder.visible = game.holder in keep()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.draw.connect(paint)
	catcher.gui_input.connect(_touch)
	for c: Control in [catcher, page]:
		c.size = vs
		layer.add_child(c)
		c.visible = false
	back = plate("Voltar", Rect2(vs.x * 0.5 - 230, vs.y - 160, 460, 126), 60)
	back.pressed.connect(leave)
	opener = plate("Regras" if d.args["demo"] == "ajuda" else "Personagens", Rect2(vs.x * 0.5 - 260, vs.y * 0.5 - 80, 520, 160), 76)
	opener.pressed.connect(enter)
	opener.modulate.a = 1.0
	await build()
	await demo.wait(0.6)
	demo.mark("fechada")
	await touch(opener.position + opener.size * 0.5)
	if not open:
		push_error("o toque nao abriu a tela")
	await demo.wait(1.0)
	demo.mark("aberta")
	await story()
	await touch(back.position + back.size * 0.5)
	await demo.wait(0.7)
	if open or seen > 0.0:
		push_error("o botao Voltar nao fechou a tela")
	demo.mark("fim")
	print("CONFERE")
	get_tree().quit()


func keep() -> Array:
	return []


func plate(text: String, rect: Rect2, fs: int) -> Plate:
	var p := Plate.new().setup(rect, text, fs, true)
	p.color = Kit.CREAM
	p.modulate.a = 0.0
	layer.add_child(p)
	return p


func cut_list(top: float, low: float) -> void:
	var hole := Control.new()
	hole.clip_contents = true
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hole.position = Vector2(0, top)
	hole.size = Vector2(vs.x, low - top)
	page.add_child(hole)
	list_page = Control.new()
	list_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_page.position = Vector2(0, -top)
	list_page.size = vs
	list_page.draw.connect(paint_list)
	hole.add_child(list_page)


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
	field.visible = false
	field.set_meta("box", rect)
	field.text_changed.connect(func(t: String) -> void:
		clear.visible = t != ""
		scroll = 0.0
		speed = 0.0
		looked(t))
	layer.add_child(field)
	clear = plate("×", Rect2(rect.end.x - 116, rect.position.y + 12, 104, rect.size.y - 24), 70)
	clear.visible = false
	clear.pressed.connect(func() -> void:
		field.text = ""
		field.text_changed.emit(""))


## A moldura e a lupa.
func paint_search(ink: Color) -> void:
	var box: Rect2 = field.get_meta("box")
	var rng := rough(5)
	Desenho.frame(page, box, ink, 5.0 if field.has_focus() else 3.5, rng)
	var c := box.position + Vector2(56, box.size.y * 0.5 - 6)
	page.draw_arc(c, 21.0, 0.0, TAU, 24, ink, 5.0, true)
	Desenho.line(page, c + Vector2(15, 15), c + Vector2(34, 34), ink, 7.0, rng, 1.0)


func rough(salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = tick % 3 + salt * 13
	return rng


func enter() -> void:
	if open:
		return
	open = true
	catcher.visible = true
	page.visible = true
	if field != null:
		field.visible = true
	game.fx.sfx("card-flip", 0.9)
	entered()


func leave() -> void:
	if not open:
		return
	open = false
	if field != null:
		field.release_focus()
	game.fx.sfx("card-flip", 1.1)


func _process(delta: float) -> void:
	if page.get_parent() == null or back == null:
		return
	now += delta
	seen = clampf(seen + delta / (0.45 if open else -0.32), 0.0, 1.0)
	catcher.visible = seen > 0.0
	page.visible = seen > 0.0
	back.visible = seen > 0.0
	back.modulate.a = smoothstep(0.4, 1.0, seen)
	opener.modulate.a = 1.0 - smoothstep(0.0, 0.5, seen)
	opener.visible = seen < 0.5
	if field != null:
		field.visible = seen > 0.0
		field.modulate.a = back.modulate.a
		clear.modulate.a = back.modulate.a
	if _down == Vector2.INF:
		scroll += speed * delta
		speed *= exp(-4.0 * delta)
		scroll = lerpf(scroll, clampf(scroll, 0.0, last()), 1.0 - exp(-14.0 * delta))
	live(delta)
	if int(now * 7.0) != tick or moving():
		tick = int(now * 7.0)
		page.queue_redraw()
		if list_page != null:
			list_page.queue_redraw()


## Corre com o dedo para cima e para baixo; "swiped" e o arraste para os lados.
func _touch(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down = e.position
			_moved = 0.0
			speed = 0.0
			if field != null:
				field.release_focus()
		elif _down != Vector2.INF:
			var went: Vector2 = e.position - _down
			_down = Vector2.INF
			if _moved < TAP:
				speed = 0.0
				tapped(e.position)
			elif absf(went.x) > absf(went.y) * 1.3 and absf(went.x) > 90.0:
				speed = 0.0
				swiped(-1 if went.x > 0.0 else 1)
	elif e is InputEventMouseMotion and _down != Vector2.INF:
		_moved = maxf(_moved, e.position.distance_to(_down))
		var step: float = -e.relative.y
		if scroll + step < 0.0 or scroll + step > last():
			step *= 0.25
		scroll += step
		speed = lerpf(speed, step * 60.0, 0.5)


# ---- o que cada opcao muda

func build() -> void:
	pass

func entered() -> void:
	pass

func live(_delta: float) -> void:
	pass

func paint() -> void:
	pass

func paint_list() -> void:
	pass

func moving() -> bool:
	return true

func last() -> float:
	return 0.0

func tapped(_at: Vector2) -> void:
	pass

func swiped(_way: int) -> void:
	pass

func looked(_what: String) -> void:
	pass

func story() -> void:
	pass


# ---- o dedo do roteiro

func touch(p: Vector2) -> void:
	await demo._glide(p, 0.40)
	demo._mouse(p, true)
	await demo.wait(0.10)
	demo._mouse(p, false)
	await get_tree().process_frame
	demo.finger.visible = false


func swipe(a: Vector2, b: Vector2) -> void:
	await demo._glide(a, 0.25)
	demo._mouse(a, true)
	var was := a
	for i in 16:
		var p := a.lerp(b, (i + 1) / 16.0)
		var e := InputEventMouseMotion.new()
		e.position = get_viewport().get_final_transform() * p
		e.global_position = e.position
		e.relative = (p - was) * get_viewport().get_final_transform().get_scale()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		demo.finger.position = p
		was = p
		await get_tree().process_frame
	demo._mouse(b, false)
	demo.finger.visible = false


## Toca na busca e digita letra por letra.
func write(text: String) -> void:
	await touch(field.position + field.size * Vector2(0.3, 0.5))
	if not field.has_focus():
		push_error("a busca nao aceitou o toque")
	for ch in text:
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.keycode = OS.find_keycode_from_string(ch.to_upper())
		e.pressed = true
		Input.parse_input_event(e)
		await demo.wait(0.14)
	if field.text != text:
		push_error("a busca ficou com '%s' em vez de '%s'" % [field.text, text])
