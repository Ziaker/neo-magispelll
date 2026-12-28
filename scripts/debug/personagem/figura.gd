extends Node3D
## Um dos quatro personagens, ou o "?" do sorteio, em qualquer lugar e tamanho da tela. O desenho e os gestos sao os aprovados.

const Mago := preload("mago.gd")
const SORTEIO := 4
const MAGO_SHADER := preload("mago.gdshader")

var rig: Rig
var who := 0
var px := Vector2(540, 600)     ## centro dele parado, na tela de 1080 x 1920
var high := 300.0               ## altura dele parado, em pixels
var depth := 9.0
var dark := 0.0                 ## 0 = aceso, 1 = quase apagado
var white := false              ## todo branco, para virar desenho de carta
var foe: DrawnFoe
var mago: Mago
var ponto: Label3D
var _box := Rect2()             ## contorno parado, em pixels por unidade de tamanho
var _reveal := 0.0
var _fade: Tween
var _time := 0.0


func setup(camera: Rig, whom: int) -> Node3D:
	rig = camera
	who = whom
	if who == SORTEIO:
		ponto = Label3D.new()
		ponto.text = "?"
		ponto.font = Title.HAND
		ponto.font_size = 400
		ponto.outline_size = 14
		ponto.outline_modulate = Kit.CREAM
		ponto.shaded = false
		ponto.no_depth_test = true
		ponto.render_priority = 20
		ponto.outline_render_priority = 20
		ponto.pixel_size = 1.0
		add_child(ponto)
		_box = Rect2(-95, -150, 190, 300)
	elif who == 0:
		mago = Mago.new()
		add_child(mago)
		mago.setup(MAGO_SHADER)
		_box = Rect2(Mago.REST.position - Vector2.ONE * Mago.LADO * 0.5, Mago.REST.size)
	else:
		foe = [null, Beast, Angel, Musketeer][who].new()
		add_child(foe)
		foe.setup(rig)
		var k: float = DrawnFoe.PX * foe._size()
		_box = Rect2(foe.box().position * k, foe.box().size * k)
		RenderingServer.frame_pre_draw.connect(_thick)
	_set_reveal(0.0)
	return self


func _exit_tree() -> void:
	if foe != null:
		RenderingServer.frame_pre_draw.disconnect(_thick)


## Quanto o desenho cresce em relacao ao tamanho em que foi feito. O limite de largura segura o Anjo e a aba do Mago.
func grow() -> float:
	return minf(high / _box.size.y, high * 1.12 / _box.size.x) * (0.88 if who == 3 else 1.0)   # o mosquete em pe passa do contorno


## O contorno dele na tela.
func span() -> Rect2:
	var s := _box.size * grow()
	return Rect2(px - s * 0.5, s)


func place(at: Vector2, tall: float) -> void:
	px = at
	high = tall


func slide(at: Vector2, tall: float, time: float) -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "px", at, time)
	tw.tween_property(self, "high", tall, time)


func shade(to: float, time := 0.25) -> void:
	create_tween().tween_property(self, "dark", to, time)


func act(clip: String) -> void:
	if foe != null:
		foe.act(clip)
	elif mago != null:
		mago.act(clip)


func look(at: Vector2) -> void:
	if foe != null:
		foe.look(at)


func appear(on: bool, time := 0.35) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_reveal, _reveal, 1.25 if on else 0.0, time)


func shown() -> bool:
	return _reveal > 0.05


func _set_reveal(v: float) -> void:
	_reveal = v
	visible = v > 0.0
	if foe != null:
		foe._reveal = v
		foe._param("reveal", v)
	elif mago != null:
		mago.param("reveal", v)


## O traco engrossa e afina com ele.
func _thick() -> void:
	foe._param("unit", foe._unit * grow())


func _process(delta: float) -> void:
	_time += delta
	var s := grow()
	var at := px - Vector2(0, high * 0.06 if who == 3 else 0.0) - (_box.position + _box.size * 0.5) * s
	var ink: Color = (Kit.CREAM if who == SORTEIO else Kit.TONES[who][1]).lerp(Kit.VOID, dark * 0.72)
	if white:
		ink = Color.WHITE
	var unit := Rig.HALF * depth / 540.0   # um pixel, a esta distancia
	if foe != null:
		global_transform = Transform3D(Basis.from_scale(Vector3.ONE * s), rig.goal * rig.at(at, depth))
		foe._param("ink", ink)
		return
	if ponto != null:
		at.y += sin(_time * 1.7) * 6.0
	var turn := Basis(Vector3.BACK, sin(_time * 1.1) * 0.05) if ponto != null else Basis()
	global_transform = rig.goal * Transform3D(turn * Basis.from_scale(Vector3.ONE * s * unit), rig.at(at, depth))
	if mago != null:
		mago.param("ink", ink)
	else:
		var a := clampf(_reveal, 0.0, 1.0)
		ponto.modulate = Color(ink, a)
		ponto.outline_modulate = Color(ink, a)
