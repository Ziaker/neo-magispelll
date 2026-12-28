extends "res://scripts/debug/fim/tela.gd"
## PROTOTIPO, opcao 2: CARA A CARA. Quem conta o resultado e o tamanho dele, visto da altura em que voce ficou.
## Vitoria: voce se levanta e olha a mesa do alto; ele encolhe e chora la no fundo, e a palavra fica de pe na frente dele.
## Derrota: voce afunda na cadeira; ele cresce por cima da mesa e ri, e a palavra e dele.
## Os botoes sao os seus tres slots, que chegam perto da mao.

const SLOT := 1.54
const HALF_BOX := Vector2(0.72, 0.86)

var _letters: Array[MeshInstance3D] = []
var _lines := [[], [], []]
var _number: MeshInstance3D
var _unit: MeshInstance3D
var _whose: MeshInstance3D
var _from_px: Vector2
var _from_view: Transform3D
var _to_view: Transform3D
var _row := 1.16                       ## onde ficam os botoes no tampo
var _deep := 0.86


func build() -> void:
	take_table()
	clear_piles()
	_from_px = foe_home()
	_from_view = rig.goal
	foe._param("front", 0.0)
	_deep = 0.80 if won else 0.98
	_row = 1.05 if won else 1.22
	_to_view = view(50.0, Vector3(0, 0, _row), Vector2(540, 1560), 4.36) if won else view(30.0, Vector3(0, 0, _row), Vector2(540, 1640), 4.75)
	var text := "VITÓRIA" if won else "DERROTA"
	var em := 1.45 if won else 1.60
	var total := 0.0
	for ch in text:
		var l := word(ch, em, tone, game, INF, 0.018, HAND)
		_letters.append(l)
		total += l.wide + 0.17
	var x := -total * 0.5
	for l in _letters:
		l.position.x = x + (l.wide + 0.17) * 0.5   # por ora so o lugar na fila; a curva vem em frame()
		x += l.wide + 0.17
	var on: Node3D = game.arena
	var z := -0.95 if won else -1.02
	_number = _lay(word(str(turns), 1.10 if won else 1.40, Kit.CREAM, on, 0.84, 0.012), -1.80, z)
	_unit = _lay(word(turn_word(), 0.48 if won else 0.60, Kit.CREAM, on, 1.05), 0.0, z + 0.05)
	line_up(_number, _unit, -2.04)
	_whose = _lay(word(whose(), 0.40 if won else 0.44, Kit.CREAM, on, 1.80), 1.20, z + (0.42 if won else 0.57))
	for w: MeshInstance3D in [_number, _unit, _whose]:
		w.scale.y = 1.0 if won else 1.3
	var boxes := PackedVector4Array()
	for i in 3:
		boxes.append(Vector4((i - 1) * SLOT, _row, HALF_BOX.x, _deep))
		_lines[i] = lines_of(i, 0.40, on, 1.27, 0.006)
		for k: int in _lines[i].size():
			var w: MeshInstance3D = _lay(_lines[i][k], (i - 1) * SLOT, _row + (k - (_lines[i].size() - 1) * 0.5) * (0.42 if won else 0.60))
			w.scale.y = 1.25 if won else 1.5  # vista tao de baixo, a letra seria achatada
	board.set_shader_parameter("boxes", boxes)
	board.set_shader_parameter("clear_a", Vector4(0.0, z, 2.2, 0.72))
	ready_at = 2.9


func _lay(w: MeshInstance3D, x: float, z: float) -> MeshInstance3D:
	w.transform = Transform3D(FLAT, Vector3(x, 0.02, z))
	return w


func frame(_delta: float) -> void:
	var u := smoothstep(0.0, 1.0, part(0.25, 1.05))
	rig.move(_from_view.interpolate_with(_to_view, u), 0.0)
	var on := fading()
	# Vitoria: a metade dele perde o giz. Derrota: a cor dele escorre para a sua.
	var take := part(0.35, 0.8)
	board.set_shader_parameter("old_slots", 1.0 - part(0.10, 0.45))
	board.set_shader_parameter("cleared", part(0.7, 0.4))
	board.set_shader_parameter("ink_far", Kit.PRIMARY[1].lerp(Kit.PRIMARY[0], take) if won else Kit.PRIMARY[1])
	board.set_shader_parameter("ink_near", Kit.PRIMARY[0] if won else Kit.PRIMARY[0].lerp(Kit.PRIMARY[1], take))
	board.set_shader_parameter("focus", (1.0 if won else 0.55) * lerpf(0.25, 1.0, on))
	var shown := PackedFloat32Array()
	var lit := PackedFloat32Array()
	for i in 3:
		var keeps := on if i != pressed else 1.0 - part(pressed_at + 0.55, 0.3)
		shown.append(part(2.00 + i * 0.14, 0.35) * (1.0 if keeps > 0.5 else 0.0))
		lit.append(1.0 if i == pressed else 0.0)
		for w: MeshInstance3D in _lines[i]:
			w.draw_to(part(2.12 + i * 0.14, 0.40))
			w.param("gone", 1.0 - keeps)
	board.set_shader_parameter("box_on", shown)
	board.set_shader_parameter("box_lit", lit)
	_number.draw_to(part(1.60, 0.15))
	_unit.draw_to(part(1.68, 0.22))
	_whose.draw_to(part(1.86, 0.25))
	for w: MeshInstance3D in [_number, _unit, _whose]:
		w.param("gone", 1.0 - on)
	var z := _number.position.z
	for i in 3:
		if on > 0.4:
			pen.heart(Transform3D(FLAT * Basis.from_scale(Vector3(1.0, 1.0 if won else 1.35, 1.0)), Vector3(0.54 + i * 0.66, 0.02, z - 0.16)), 0.29, i < left, 5.0, part(1.66 + i * 0.12, 0.30), i)
	_stand_letters(on)
	# O tamanho dele e o recado.
	var big := lerpf(1.0, (0.9 if won else 3.55) * (1.0 if won else [1.0, 1.0, 0.98, 0.70][game.foe]), u)
	seat_foe(_from_px.lerp(Vector2(540, 490) if won else Vector2(540, [0, 455, 540, 470][game.foe]), u), big, 18.0)
	if once("sobe", 0.25):
		game.fx.sfx("card-flip", 0.6 if won else 0.45, -7.0)
	for i in 7:
		if once("letra%d" % i, 1.05 + i * 0.07):
			game.fx.sfx("card-play", 1.0 + 0.04 * i if won else 0.8 - 0.03 * i, -14.0)


## De pe na borda de la, em curva: aberta para voce na vitoria, empurrada contra voce na derrota.
func _stand_letters(on: float) -> void:
	var r := 7.5
	for i in _letters.size():
		var l := _letters[i]
		if not l.has_meta("x"):
			l.set_meta("x", l.position.x)
		var a: float = l.get_meta("x") / r
		var born := part(1.05 + i * 0.07, 0.28)
		var bow := (1.0 - cos(a)) * r * (1.0 if won else -1.0)
		var hop := sin(PI * born) * 0.35 if won else 0.0
		var foot := Vector3(sin(a) * r, 1.15 + hop, -2.95 + bow) if won else Vector3(sin(a) * r, 0.98, -2.70 + bow)
		var turn := Basis(Vector3.UP, -a if won else a) * Basis(Vector3.RIGHT, deg_to_rad(-34.0 if won else -14.0))
		l.global_transform = Transform3D(turn, foot)
		l.draw_to(born * 1.2)
		l.param("gone", 1.0 - on)


func corners(i: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(Vector3((i - 1) * SLOT + c.x * SLOT * 0.5, 0.0, _row + c.y * (_deep + 0.08)))
	return out


func leave(_which: int) -> void:
	dismiss(0.30)
	create_tween().tween_callback(func() -> void: gone.emit()).set_delay(0.95)
