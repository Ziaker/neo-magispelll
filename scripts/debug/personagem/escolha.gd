extends Node3D
## A base da tela de escolha: a mesa, a camera, os quatro personagens, o toque e o dedo dos roteiros.
## So prototipo: nada disto e chamado pelo jogo.

const Figura := preload("figura.gd")
const SORTEIO := 4
const NOMES := ["Mago", "Besta", "Anjo", "Mosqueteiro", "Aleatório"]
const TAP := 40.0

var args := {}
var rig := Rig.new()
var arena := Arena.new()
var fx := Fx.new()
var throws := Throws.new()
var page := Control.new()        ## a tela de 1080 x 1920
var over := CanvasLayer.new()
var finger := Control.new()
var you := -1
var foe := -1                    ## 1 a 3, 0 = Mago, 4 = aleatorio
var ready_at := 0.0
var time := 0.0
var _down := Vector2.INF
var _held := false


func setup(options: Dictionary) -> Node3D:
	args = options
	return self


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Kit.VOID
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(rig)
	var sky := MeshInstance3D.new()
	sky.mesh = QuadMesh.new()
	sky.mesh.size = Vector2(200, 200)
	sky.material_override = Kit.flat(Kit.VOID)
	sky.position.z = -70.0
	rig.add_child(sky)
	Rig.sit("longe")
	Arena.AIR = 0.35
	add_child(arena)
	for i in arena.get_child_count():       # o baralho, o Cemiterio e as Zonas Monstro sao da partida
		if i >= 2:
			arena.get_child(i).visible = false
	add_child(fx.setup(rig))
	throws.fx = fx
	throws.arena = arena
	throws.rig = rig
	add_child(throws)
	over.layer = 2
	add_child(over)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(page)
	get_viewport().size_changed.connect(_fit)
	_fit()
	see(1.0, 0.0)
	build()
	var top := CanvasLayer.new()
	top.layer = 5
	add_child(top)
	finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finger.visible = false
	finger.draw.connect(func() -> void:
		finger.draw_circle(Vector2.ZERO, 44, Color(1, 1, 1, 0.45 if _held else 0.22))
		finger.draw_arc(Vector2.ZERO, 44, 0, TAU, 40, Color(1, 1, 1, 0.9), 4.0, true))
	top.add_child(finger)
	await fx.warm_up()
	await open()
	if args.has("roteiro"):
		await call(args["roteiro"])
		print("CONFERE")
		get_tree().quit()


func _fit() -> void:
	var vs := get_viewport().get_visible_rect().size
	rig.widen(vs.x)
	page.position = (vs - Vector2(1080, 1920)) * 0.5


## A camera da partida, mais perto (menos que 1) e com a mesa um pouco mais para baixo ou para cima, em pixels.
func see(near: float, down: float) -> void:
	var b := Basis(Vector3.RIGHT, -deg_to_rad(Rig.seat[2]))
	var at := Vector3(0, Rig.seat[0], Rig.seat[1])
	at = at * near
	rig.move(Transform3D(b, at + b * Vector3(0, down / 540.0 * Rig.HALF * 7.0, 0)), 0.0)
	throws.desk = 1500.0


func build() -> void:
	pass


func open() -> void:
	pass


## Um toque, na tela de 1080 x 1920.
func touched(_at: Vector2) -> void:
	pass


## Um arraste para o lado que comecou em "at": 1 = direita, -1 = esquerda.
func swiped(_at: Vector2, _way: int) -> void:
	pass


## O dedo anda sem soltar, e depois solta.
func moved(_from: Vector2, _at: Vector2) -> void:
	pass


func dropped() -> void:
	pass


func _process(delta: float) -> void:
	time += delta
	finger.queue_redraw()


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and _down.is_finite():
		moved(_down, e.position - page.position)
		return
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var at: Vector2 = e.position - page.position
	if e.pressed:
		_down = at
		_held = true
	elif _down.is_finite():
		var way := at - _down
		var from := _down
		_down = Vector2.INF
		_held = false
		dropped()
		if absf(way.x) > 90.0 and absf(way.x) > absf(way.y):
			swiped(from, int(signf(way.x)))
		elif way.length() < TAP:
			touched(at)


# ------------------------------------------------------------------ pecas

func figure(who: int, at: Vector2, high: float) -> Figura:
	var f: Figura = Figura.new()
	add_child(f)
	f.setup(rig, who)
	f.place(at, high)
	return f


func word(text: String, at: Vector2, fs: int, ink: Color, room := INF) -> Gear.Word:
	var w := Gear.Word.new()
	w.text = text
	w.fs = fs
	w.ink = ink
	w.room = room
	w.position = at
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(w)
	return w


func plate(text: String, rect: Rect2, fs: int, ink: Color) -> Plate:
	var p := Plate.new().setup(rect, text, fs, true)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE     # quem le o toque e esta tela
	p.color = ink
	page.add_child(p)
	return p


func hit(p: Plate, at: Vector2) -> bool:
	return p.visible and p.enabled and p.modulate.a > 0.5 and Rect2(p.position, p.size).grow(14.0).has_point(at)


## Texto deitado na mesa.
func laid(text: String, at: Vector3, tall: float, ink: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Title.HAND
	l.font_size = 200
	l.outline_size = 40
	l.outline_modulate = Kit.VOID
	l.outline_render_priority = 2
	l.pixel_size = tall / 200.0
	l.modulate = ink
	l.render_priority = 3
	l.position = at
	l.rotation.x = -PI * 0.5
	add_child(l)
	return l


## Casa deitada na mesa, vazia por dentro para o que esta nela se ler.
func tray(at: Vector3, half: Vector2, ink: Color, bold := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = half * 2.0 + Vector2(0.14, 0.14)
	mi.mesh = quad
	mi.material_override = Kit.material("pile", {"ink": ink, "paper": Kit.VOID, "half_size": half, "quad": quad.size, "seed": at.x + at.z, "mark": bold})
	mi.position = at
	add_child(mi)
	return mi


func ink_of(who: int, bright := 1) -> Color:
	return Kit.CREAM if who == SORTEIO or who < 0 else Kit.TONES[who][bright]


## A metade da mesa de um lado toma a cor de quem esta nela.
func tint(side: int, who: int, seconds := 0.30) -> void:
	var name: String = ["ink_near", "ink_far"][side]
	var from: Color = arena._mat.get_shader_parameter(name)
	var to := ink_of(who, 0).darkened(0.35) if who < 0 or who == SORTEIO else ink_of(who, 0)
	create_tween().tween_method(func(v: Color) -> void: arena._mat.set_shader_parameter(name, v), from, to, seconds)


func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func fade(node: CanvasItem, to: float, seconds := 0.2) -> void:
	node.create_tween().tween_property(node, "modulate:a", to, seconds)


# ---------------------------------------------------------------- roteiros

func mark(what: String) -> void:
	print("MARK %s %d" % [what, Engine.get_process_frames()])


func glide(to: Vector2, seconds: float) -> void:
	if not finger.visible:
		finger.position = page.position + to + Vector2(120, 260)
		finger.visible = true
	await create_tween().tween_property(finger, "position", page.position + to, seconds).set_trans(Tween.TRANS_SINE).finished


func _mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = get_viewport().get_final_transform() * (at + page.position)
	e.global_position = e.position
	e.pressed = down
	Input.parse_input_event(e)


func tap(at: Vector2) -> void:
	await glide(at, 0.34)
	_mouse(at, true)
	await wait(0.09)
	_mouse(at, false)
	await wait(0.10)
	finger.visible = false


func drag(a: Vector2, b: Vector2, seconds: float) -> void:
	await glide(a, 0.30)
	_mouse(a, true)
	await create_tween().tween_method(func(p: Vector2) -> void:
		finger.position = page.position + p
		var e := InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.position = get_viewport().get_final_transform() * (p + page.position)
		Input.parse_input_event(e), a, b, seconds).finished
	_mouse(b, false)
	await wait(0.10)
	finger.visible = false
