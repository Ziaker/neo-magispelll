extends "res://scripts/debug/fim/tela.gd"
## PROTOTIPO, opcao 1: MESA ERGUIDA. O tampo inteiro se levanta e vira o placar; os botoes sao riscados nele.
## Vitoria: ela sobe e se inclina para longe, toda na sua cor, e ele chora atras dela.
## Derrota: ele a tomba para cima de voce: ela fica torta, rachada, na cor dele, e ele ri por cima.

const ROWS := [0.42, 1.52, 2.62]       ## o meio de cada botao, no tampo
const BAR := Vector2(2.06, 0.46)
const WORD_Z := -2.45
const SUM_Z := -0.95

var _word: MeshInstance3D
var _texts: Array[MeshInstance3D] = []
var _number: MeshInstance3D
var _unit: MeshInstance3D
var _whose: MeshInstance3D
var _from_px: Vector2
var _drop := 0.0


func build() -> void:
	take_table()
	clear_piles()
	_from_px = foe_home()
	foe._param("front", 0.0)
	var on: Node3D = game.arena
	_word = _lay(word("VITÓRIA" if won else "DERROTA", 1.62, tone, on, 4.15, 0.018, HAND), 0.0, WORD_Z)
	_number = _lay(word(str(turns), 1.10, Kit.CREAM, on, 0.84, 0.012), -1.78, SUM_Z - 0.10)
	_unit = _lay(word(turn_word(), 0.46, Kit.CREAM, on, 1.05), 0.0, SUM_Z + 0.02)
	line_up(_number, _unit, -2.04)
	_whose = _lay(word(whose(), 0.38, Kit.CREAM, on, 1.80), 1.18, SUM_Z + 0.42)
	for i in 3:
		_texts.append(_lay(word(LABELS[i], 0.49, Kit.CREAM, on, 3.80, 0.006), 0.0, ROWS[i]))
	var boxes := PackedVector4Array()
	for z: float in ROWS:
		boxes.append(Vector4(0.0, z, BAR.x, BAR.y))
	board.set_shader_parameter("boxes", boxes)
	board.set_shader_parameter("clear_a", Vector4(0.0, WORD_Z, 2.15, 0.62))
	board.set_shader_parameter("clear_b", Vector4(0.0, SUM_Z, 2.15, 0.62))
	ready_at = 2.95


func _lay(w: MeshInstance3D, x: float, z: float) -> MeshInstance3D:
	w.transform = Transform3D(FLAT, Vector3(x, 0.025, z))
	return w


## A mesa em pe, de frente para quem ve: "lean" positivo a deita para longe, negativo a traz para cima de voce.
func _standing(px: Vector2, depth: float, lean: float, roll: float) -> Transform3D:
	return rig.goal * Transform3D(Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, deg_to_rad(90.0 - lean)), rig.at(px, depth))


func frame(_delta: float) -> void:
	var begin := 0.30
	var goal: Transform3D
	var k: float
	if won:
		k = smoothstep(0.0, 1.0, part(begin, 0.85))
		var over := sin(PI * part(begin + 0.70, 0.45)) * 2.5
		goal = _standing(Vector2(540, 1178), 5.22, 15.0 - over + sin(t * 0.9) * 0.4, 0.0)
	else:
		k = pow(part(begin, 0.62), 2.2)            # cai com o peso dela
		var rock := sin((t - begin - 0.62) * 9.0) * 5.0 * exp(-(t - begin - 0.62) * 4.2) if t > begin + 0.62 else 0.0
		goal = _standing(Vector2(540, 1296), 4.98, -11.0 - rock, deg_to_rad(-2.6))
	var a := Quaternion.IDENTITY.slerp(goal.basis.get_rotation_quaternion(), k)
	var lift := sin(PI * k) * (0.5 if won else 0.2)
	game.arena.global_transform = Transform3D(Basis(a), Vector3.ZERO.lerp(goal.origin, k) + Vector3.UP * lift)
	var left_on := fading()
	# A cor de quem venceu toma a metade do outro.
	var take := part(begin, 0.55)
	board.set_shader_parameter("ink_near", Kit.PRIMARY[0].lerp(Kit.PRIMARY[0 if won else 1], take))
	board.set_shader_parameter("ink_far", Kit.PRIMARY[1].lerp(Kit.PRIMARY[0 if won else 1], take))
	board.set_shader_parameter("old_slots", 1.0 - part(0.10, 0.40))
	board.set_shader_parameter("mid", 1.0 - part(0.10, 0.40))
	board.set_shader_parameter("cleared", part(0.7, 0.4))
	board.set_shader_parameter("focus", (1.0 if won else 0.62) * lerpf(0.25, 1.0, left_on))
	board.set_shader_parameter("shade_near", 0.0 if t > 0.9 else 1.0 - part(0.3, 0.6))
	var on := PackedFloat32Array()
	var lit := PackedFloat32Array()
	for i in 3:
		var keeps := left_on if i != pressed else 1.0 - part(pressed_at + 0.55, 0.3)
		var came := part(2.05 + i * 0.16, 0.35)
		on.append(came * (1.0 if keeps > 0.5 else 0.0))
		lit.append(1.0 if i == pressed else 0.0)
		_texts[i].draw_to(part(2.15 + i * 0.16, 0.40))
		_texts[i].param("gone", 1.0 - keeps)
	board.set_shader_parameter("box_on", on)
	board.set_shader_parameter("box_lit", lit)
	_word.draw_to(part(1.15, 0.55))
	_number.draw_to(part(1.70, 0.15))
	_unit.draw_to(part(1.78, 0.22))
	_whose.draw_to(part(1.95, 0.25))
	for w: MeshInstance3D in [_word, _number, _unit, _whose]:
		w.param("gone", 1.0 - left_on)
	for i in 3:
		var at: Transform3D = game.arena.global_transform * Transform3D(FLAT, Vector3(0.52 + i * 0.66, 0.03, SUM_Z - 0.16))
		if left_on > 0.4:
			pen.heart(at, 0.29, i < left, 5.0, part(1.75 + i * 0.12, 0.30), i)
	if not won:
		_cracks(left_on)
	# Ele: chora atras da borda, ou ri por cima dela.
	var top := rig.to_px(game.arena.global_transform * Vector3(0, 0, -Arena.HALF.y))
	var u := smoothstep(0.0, 1.0, part(begin, 0.8))
	var spot := Vector2(540, top.y - (150.0 if game.foe != 3 else 185.0)) if won else Vector2(540, top.y - (235.0 if game.foe != 3 else 275.0))
	seat_foe(_from_px.lerp(spot, u), lerpf(1.0, (1.45 if won else 2.25) * trim(), u), 18.0)
	if once("ergue", begin):
		game.fx.sfx("card-flip", 0.6, -6.0)
	if once("bate", begin + (0.80 if won else 0.62)):
		game.fx.sfx("card-play", 0.55, -3.0)
		if not won:
			rig.shake(0.10, 0.22)
	for i in 3:
		if once("botao%d" % i, 2.05 + i * 0.16):
			game.fx.sfx("card-flip", 1.0 + 0.1 * i, -12.0)


## A rachadura desce de onde ele a segurou, pelos cantos, sem passar pelas letras.
func _cracks(alive: float) -> void:
	if alive < 0.4:
		return
	var grown := ease_out(0.92, 0.35)
	for path: Array in [[-1.05, -3.52, -1.22, -3.30, -1.02, -3.16, -1.34, -3.02], [-1.22, -3.30, -1.60, -3.18], [1.35, -3.52, 1.52, -3.28, 1.36, -3.12, 1.72, -2.98, 2.02, -3.06], [2.38, 3.02, 2.24, 3.18, 2.30, 3.34, 2.02, 3.52]]:
		var line := PackedVector3Array()
		var n := path.size() / 2
		for i in n:
			if i <= grown * n:
				line.append(game.arena.global_transform * Vector3(path[i * 2], 0.02, path[i * 2 + 1]))
		pen.ribbon(line, 9.0, pen.hollow(), 1.0)
		pen.ribbon(line, 4.5, pen.ink(0.45), 1.0, false, true)


func corners(i: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(game.arena.global_transform * Vector3(c.x * BAR.x, 0.0, ROWS[i] + c.y * (BAR.y + 0.05)))
	return out


func leave(_which: int) -> void:
	dismiss(0.30)
	create_tween().tween_callback(func() -> void: gone.emit()).set_delay(0.95)
