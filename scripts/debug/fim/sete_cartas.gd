extends "res://scripts/debug/fim/tela.gd"
## PROTOTIPO, opcao 3: SETE CARTAS. A palavra tem sete letras, e cada uma e uma carta da partida.
## Vitoria: elas saem do baralho e se abrem em leque, de pe sobre a mesa, na sua cor.
## Derrota: voce baixa os olhos para a mesa e elas caem de qualquer jeito, uma por uma, na cor dele.
## Os botoes sao tres cartas na sua mao, como na tela de titulo.

const WIDE := 338.0                    ## largura das cartas da mao, em pixels
const NEAR := 2.9
const DEAL := 2.15

var _cards: Array[Card] = []
var _goals: Array[Transform3D] = []
var _starts: Array[Transform3D] = []
var _hand: Array[Card] = []
var _number: MeshInstance3D
var _unit: MeshInstance3D
var _whose: MeshInstance3D
var _from_px: Vector2
var _from_view: Transform3D
var _to_view: Transform3D
var _sum := Vector3.ZERO


func build() -> void:
	_from_px = foe_home()
	_from_view = rig.goal
	foe._param("front", 0.0)
	_to_view = view(36.54, Vector3(0, 0, 0.9), Vector2(540, 1130), 7.3) if won else view(60.0, Vector3(0, 0, -0.35), Vector2(540, 800), 4.35)
	var text := "VITÓRIA" if won else "DERROTA"
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 7:
		var c := _blank(tone, 0 if won else 1)
		var l := word(text[i], 0.98, tone, c.body, 0.80, 0.022, HAND)
		l.position.z = 0.024
		l.draw_to(1.0)
		c.seal(_adopt(l, c))
		_cards.append(c)
		var k := i - 3.0
		if won:
			# Um leque de mao aberta, de pe: as pontas mais baixas e mais perto.
			var a := -k * 0.110
			var px := Vector2(540.0 + sin(-a) * 1262.0, 620.0 + (1.0 - cos(a)) * 1290.0)
			_goals.append(_to_view * Transform3D((Basis(Vector3.BACK, a) * Basis(Vector3.UP, -k * 0.10)).scaled_local(Vector3.ONE * 144.0 * Rig.HALF * 8.0 / 540.0), rig.at(px, 8.0 - absf(k) * 0.02)))
			_starts.append(Transform3D(Basis(Card.lying(false)).scaled(Vector3.ONE * Arena.PILE), Arena.DECK + Vector3.UP * (0.18 + i * 0.01)))
		else:
			var roll: float = [0.16, -0.10, 0.07, -0.19, 0.12, -0.06, -0.24][i]
			var at := Vector3(k * 0.665, 0.05 + 0.012 * i, -0.78 + [0.10, -0.12, 0.08, -0.05, 0.16, -0.08, 0.20][i])
			_goals.append(Transform3D((Basis(Vector3.UP, roll) * Basis(Card.lying(true))).scaled_local(Vector3.ONE * 0.72), at))
			_starts.append(Transform3D())
	var on: Node3D = game.arena
	_sum = Vector3(0, 0.02, 1.35) if won else Vector3(0, 0.02, 0.62)
	_number = _lay(word(str(turns), 1.15 if won else 0.95, Kit.CREAM, on, 0.84, 0.012), -1.78, _sum.z)
	_unit = _lay(word(turn_word(), 0.48 if won else 0.40, Kit.CREAM, on, 1.05), 0.0, _sum.z + 0.04)
	line_up(_number, _unit, -2.04)
	_whose = _lay(word(whose(), 0.42 if won else 0.32, Kit.CREAM, on, 1.80), 1.20, _sum.z + (0.50 if won else 0.40))
	for w: MeshInstance3D in [_number, _unit, _whose]:
		w.scale.y = 1.25 if won else 1.0
	take_table()
	board.set_shader_parameter("clear_a", Vector4(0.0, _sum.z, 2.1, 0.85))
	for i in 3:
		var c := _blank(Kit.CREAM, 0)
		c.front = 9.0  # por cima da mesa, por mais perto que ela esteja
		var said := lines_of(i, 0.24, c.body, 0.80, 0.008)
		for k in said.size():
			var w: MeshInstance3D = said[k]
			w.position = Vector3(0, 0.36 - k * 0.20 - (0.10 if said.size() == 1 else 0.0), 0.024)
			w.draw_to(1.0)
			c.seal(_adopt(w, c))
		c.seal(_star())
		_hand.append(c)
	ready_at = 3.05


## Uma carta so com a moldura, para receber letra.
func _blank(col: Color, side: int) -> Card:
	var c := Card.new().setup(1, 0, side)
	c.revealed = true
	c.param("ink", col)
	c._mats[0].set_shader_parameter("blank", 1.0)
	c.visible = false
	game.add_child(c)
	return c


## seal() a poe no corpo da carta; aqui ela ja esta la.
func _adopt(w: MeshInstance3D, c: Card) -> MeshInstance3D:
	c.body.remove_child(w)
	return w


func _lay(w: MeshInstance3D, x: float, z: float) -> MeshInstance3D:
	w.transform = Transform3D(FLAT, Vector3(x, 0.02, z))
	return w


func frame(_delta: float) -> void:
	var u := smoothstep(0.0, 1.0, part(0.20, 0.95))
	rig.move(_from_view.interpolate_with(_to_view, u), 0.0)
	var on := fading(0.10, 0.35)
	board.set_shader_parameter("old_slots", 1.0 - part(0.30, 0.45))
	board.set_shader_parameter("cleared", part(0.7, 0.4))
	board.set_shader_parameter("focus", lerpf(1.0, 0.8 if won else 0.55, u))
	if once("montes", 0.05 if not won else 1.35):
		clear_piles(_cards + _hand)
	for i in 7:
		_fly(i, on)
	_number.draw_to(part(1.75, 0.15))
	_unit.draw_to(part(1.82, 0.22))
	_whose.draw_to(part(2.00, 0.25))
	for w: MeshInstance3D in [_number, _unit, _whose]:
		w.param("gone", 1.0 - on)
	for i in 3:
		if on > 0.4:
			var s := 1.0 if won else 0.78
			pen.heart(Transform3D(FLAT, Vector3(1.20 + (i - 1) * 0.68 * s, 0.02, _sum.z - 0.16)), 0.29 * s, i < left, 5.0, part(1.80 + i * 0.12, 0.30), i)
	for i in 3:
		var c := _hand[i]
		if i == pressed:
			continue
		c.visible = t > DEAL + i * 0.12 and t < pressed_at + 0.5
		c.global_transform = rig.goal * _in_hand(i)
		if once("mao%d" % i, DEAL + i * 0.12):
			game.fx.sfx("card-flip", 1.0 + 0.1 * i, -10.0)
	seat_foe(_from_px.lerp(Vector2(540, 335 if game.foe != 3 else 290) if won else Vector2(540, 270 if game.foe != 3 else 255), u), lerpf(1.0, (1.5 if won else 1.7) * trim(), u), 18.0)


func _fly(i: int, on: float) -> void:
	var c := _cards[i]
	var from := 0.55 + i * (0.075 if won else 0.12)
	c.param("burn", 1.0 - on)
	c.visible = t > from and on > 0.0
	if won:
		var p := smoothstep(0.0, 1.0, part(from, 0.55))
		var a := _starts[i]
		var b := _goals[i]
		var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), p)
		var s := lerpf(a.basis.get_scale().x, b.basis.get_scale().x, p)
		var bob := sin(t * 1.5 + i * 0.7) * 0.018 * part(from + 0.6, 0.5)
		c.front = Card.FLYING
		c.global_transform = Transform3D(Basis(q).scaled(Vector3.ONE * s), a.origin.lerp(b.origin, p) + Vector3.UP * (sin(PI * p) * 0.9 + bob))
		if once("voa%d" % i, from):
			game.fx.sfx("card-flip", 0.95 + 0.05 * i, -11.0)
		return
	# Cai, bate e assenta torta.
	var p := part(from, 0.34)
	var b := _goals[i]
	var tumble := Basis(Vector3(1, 0, 0.4 * (1.0 if i % 2 == 0 else -1.0)).normalized(), (1.0 - p) * 0.8) * Basis(Vector3.UP, (1.0 - p) * (1.2 if i % 2 == 0 else -1.2) * 0.6)
	var after := maxf(t - from - 0.34, 0.0)
	var tilt := Basis(Vector3.RIGHT, 0.20 * exp(-after * 9.0) * absf(cos(after * 16.0)) * (1.0 if p >= 1.0 else 0.0))
	c.front = Card.ON_TABLE + i * 0.03
	c.global_transform = Transform3D((tumble * tilt) * b.basis, b.origin + Vector3.UP * (1.2 * (1.0 - p * p) + 0.10 * exp(-after * 9.0) * absf(sin(after * 16.0))))
	if once("cai%d" % i, from + 0.34):
		game.fx.sfx("card-play", 0.80 - 0.03 * i, -8.0)
		rig.shake(0.02, 0.10)


func _in_hand(i: int) -> Transform3D:
	var s := t - DEAL - i * 0.12
	var e := 1.0 - pow(1.0 - clampf(s / 0.50, 0.0, 1.0), 3.0)
	var way := i - 1.0
	var px := Vector2(540.0 + way * lerpf(200.0, 348.0, e), lerpf(2560.0, 1630.0 + absf(way) * 16.0, e) + sin(t * 1.6 + i * 1.4) * 5.0 * smoothstep(0.5, 1.4, s))
	px.y += 1250.0 * pow(clampf((t - pressed_at) / 0.40, 0.0, 1.0), 2.0)
	var turn := Basis(Vector3.BACK, -way * (0.045 + 0.4 * (1.0 - e)))
	return Transform3D(turn.scaled_local(Vector3.ONE * WIDE * Rig.HALF * NEAR / 540.0), rig.at(px, NEAR))


## A estrela das cartas do titulo, riscada e presa na carta.
func _star() -> MeshInstance3D:
	var shape := Shapes.star(0.23, 0.30)
	var lines := [Shapes.closed(shape)]
	for k in 9:
		var o := (k - 4) * 0.055
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(o - 0.3, 0.3), Vector2(o + 0.3, -0.3)]), shape):
			lines.append(piece)
	var st := SurfaceTool.new()
	st.append_from(Shapes.scribble(lines, 0.015, 0.002, 2, 4), 0, Transform3D(FLAT.inverse(), Vector3.ZERO))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.position = Vector3(0, -0.30, 0.024)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = Letra.SHADER
	for p: Array in [["ink", Kit.CREAM], ["em", 0.24], ["box", Vector4(-0.25, 0.25, 0.5, 0.5)]]:
		mat.set_shader_parameter(p[0], p[1])
	m.material_override = mat
	return m


func corners(i: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Vector3 in Card.CORNERS:
		out.append(_hand[i].global_transform * p)
	return out


## A tocada voa para a mesa com o Giro, como no titulo.
func leave(which: int) -> void:
	var c := _hand[which]
	c.param("glow", 0.6)
	dismiss(0.45)
	await game.throws.play(c, game.slot_xf(0, 1, false, true), 1, 1)
	await game.fx.wait(0.35)
	gone.emit()
