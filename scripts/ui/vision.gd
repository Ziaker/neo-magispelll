class_name Vision
extends Node3D
## Visao Arcana, a Magia Numeral do Mago: as tres cartas se fundem num olho gravado, que se abre, manda o campo do outro
## de volta para a mao dele e percorre a mao, revelando cada carta que ve.

var n: Numeral
var game: Node3D
var side := 0
var _page := Control.new()
var _sheet := CanvasLayer.new()
var _clock := 0.0
var _said := {}                 ## os sons que ja tocaram
var _lines := Callable()        ## as linhas de visao


func _open_page() -> void:
	_sheet.layer = 3
	add_child(_sheet)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(func() -> void:
		if _lines.is_valid():
			_lines.call())
	_sheet.add_child(_page)


func _process(delta: float) -> void:
	_clock += delta
	_sheet.offset = (game.vs - Vector2(1080, 1920)) * 0.5
	_page.queue_redraw()
	if side == 0:
		game.foe_open = maxf(game.foe_open, 1.0)  # o leque dele fica aberto ate o fim


## Um som proprio, daqui a "after" segundos.
func _say(sound: String, after := 0.0) -> void:
	if n.tune == null:
		return
	if after > 0.0:
		await get_tree().create_timer(after, false).timeout
	_said[sound] = n.tune.say(sound)


func play(numeral: Numeral) -> void:
	n = numeral
	game = n.game
	side = n.side
	game.add_child(self)
	_open_page()
	var px := Vector2(540, 1050 if side == 0 else 880)
	var depth := 3.0
	var half := 330.0 if side == 0 else 300.0
	var goal := n.spot(px, depth)
	_feed(goal, 0.40)
	game.fx.sfx("phase-change", 0.7, -8.0)
	_say("junta", 0.08)
	await n.wait(0.30)
	_say("linha")
	if n.tune != null:
		_say("abre", n.tune.at["abre"] - n.tune.at["linha"])
	var eye := _panel(Transform3D(n._view.basis, goal), n.wide(half, depth))
	_knob(eye, "draw", 0.0, 1.0, 0.24)
	await n.wait(0.26)
	# Abre de uma vez, com a pupila pequena, e dilata.
	_knob(eye, "open", 0.0, 1.0, 0.24, Tween.TRANS_BACK, Tween.EASE_OUT)
	_knob(eye, "rays", 0.0, 1.0, 0.30, Tween.TRANS_BACK, Tween.EASE_OUT, 0.04)
	_knob(eye, "wide", 0.45, 1.0, 0.40, Tween.TRANS_SINE, Tween.EASE_OUT, 0.10)
	game.fx.sfx("combat-win", 0.6, -9.0)
	game.rig.shake(0.05, 0.16)
	await n.wait(0.34)
	var state := {"at": px, "on": 0.0}
	var pupil := func() -> Vector2:
		var d: Vector2 = state["at"] - px
		return Vector2(clampf(d.x / 420.0, -1.0, 1.0), clampf(-d.y / 260.0, -1.0, 1.0))
	var gaze := func(to: Vector2, time: float) -> void:
		var a: Vector2 = state["at"]
		create_tween().tween_method(func(t: float) -> void:
			state["at"] = a.lerp(to, t)
			eye.material_override.set_shader_parameter("look", pupil.call()), 0.0, 1.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_lines = func() -> void:
		var on: float = state["on"]
		if on <= 0.0:
			return
		var look: Vector2 = pupil.call()
		var from := px + Vector2(look.x * 0.20, -0.035 - look.y * 0.10) * half
		_sight(from, state["at"], 34.0 if side == 0 else 80.0, on)
	_say("olha")
	if range(3).any(func(s: int) -> bool: return not n.beside(s).is_empty()):
		_say("recolhe", 0.13)
	# O campo dele, slot por slot.
	for s in 3:
		var there: Vector2 = game.rig.to_px(Arena.slot_pos(1 - side, s))
		gaze.call(there, 0.12 if s == 0 else 0.10)
		await n.wait(0.12)
		state["on"] = 1.0
		for c in n.beside(s):
			c.tween_param("glow", 1.0, 0.0, 0.3)
			n.fly_home(c, 0.03, 0.44, 0.9 if side == 1 else 0.35, 1)
	await n.wait(0.16)
	state["on"] = 0.0
	await n.wait(0.14)
	# E a mao, carta por carta.
	var row := n.row().duplicate()
	if not row.is_empty():  # sem carta nenhuma, nao ha o que ver
		_say("vira")
		gaze.call(_px(row[0]), 0.16)
		await n.wait(0.17)
		state["on"] = 1.0
		_say("varre")
		var step := 0.075
		gaze.call(_px(row[-1]), step * row.size())
		for i in row.size():
			_behold(row[i], 0.001 + step * i)
		await n.wait(step * row.size() + 0.10)
		state["on"] = 0.0
		if row.size() < 7 and is_instance_valid(_said.get("varre")):  # mao pequena: o olhar para antes do som
			Tune.fade(_said["varre"])
	gaze.call(px, 0.14)
	await n.wait(0.20)
	_say("fecha")
	_knob(eye, "rays", 1.0, 0.0, 0.16)
	_knob(eye, "open", 1.0, 0.0, 0.16, Tween.TRANS_QUAD, Tween.EASE_IN)
	await n.wait(0.18)
	_knob(eye, "gone", 0.0, 1.0, 0.26)
	n.bury()
	await n.wait(0.28)
	eye.queue_free()


## Linhas de visao, tracejadas, como nos tratados de optica: da pupila ate as bordas do que ela ve.
func _sight(from: Vector2, to: Vector2, half: float, on: float) -> void:
	var side_way := (to - from).orthogonal().normalized()
	var beat := floorf(_clock * 14.0)
	for w in [-1.0, 0.0, 1.0]:
		var end: Vector2 = to + side_way * half * w
		var count := maxi(4, int(from.distance_to(end) / 26.0))
		for j in range(1, count):
			var a := from.lerp(end, (j + 0.10 + 0.15 * sin(beat * 2.0 + j)) / count)
			var b := from.lerp(end, (j + 0.72) / count)
			_page.draw_line(a, b, Color(Kit.hot(side, 0.75), on), 4.0 if w != 0.0 else 2.5, true)


## As tres se recolhem num ponto e viram po.
func _feed(goal: Vector3, time: float) -> void:
	for i in 3:
		var c := n.nines[i]
		game.field[side][i] = null
		c.pick_up()
		c.front = 88.0 + i
		var p0 := c.global_position
		var b0 := c.global_basis
		c.tween_param("glow", 0.0, 1.0, time * 0.6)
		c.tween_param("burn", 0.0, 1.0, time * 0.34, time * 0.66)
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			var u := t * t
			var q := b0.get_rotation_quaternion().slerp(n._view.basis.get_rotation_quaternion(), smoothstep(0.0, 0.8, t))
			c.global_transform = Transform3D(Basis(q).scaled(Vector3.ONE * b0.get_scale().x * lerpf(1.0, 0.45, u)),
					p0.lerp(goal, u) + n._view.basis.y * sin(PI * t) * 0.22), 0.0, 1.0, time)
		tw.tween_callback(func() -> void: c.visible = false)


## A visao desenha a face da carta, traco por traco, no proprio lugar.
func _behold(c: Card, delay := 0.0) -> void:
	if delay > 0.0:
		await n.wait(delay)
	c.tween_param("reveal", 1.0, 0.0, 0.07)
	await n.wait(0.08)
	c.revealed = true
	c.conceal(false)
	c.tween_param("reveal", 0.0, 1.0, 0.34)
	c.tween_param("glow", 1.0, 0.0, 0.55)
	game.fx.sfx("card-flip", 1.5, -14.0)


func _panel(at: Transform3D, size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	m.mesh = quad
	m.material_override = Kit.material("olho", {"front": 90.0, "draw": 0.0, "ink": Kit.hot(side, 0.45)})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_transform = at.scaled_local(Vector3.ONE * size)
	return m


func _knob(m: MeshInstance3D, name: String, a: Variant, b: Variant, time: float, trans := Tween.TRANS_SINE, ease := Tween.EASE_IN_OUT, delay := 0.0) -> void:
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_method(func(v: Variant) -> void: m.material_override.set_shader_parameter(name, v), a, b, time).set_trans(trans).set_ease(ease)


func _px(c: Card) -> Vector2:
	return game.rig.to_px(c.global_position)
