extends "res://scripts/debug/mesa/mesa.gd"
## Opcao 2, Pecas e espiada: a mesa ganha pecas de verdade e as cartas se mexem. Uma plaquinha em pe ao lado de cada monte, uma ficha "1º" que
## escorrega para o lado de quem escolhe primeiro, e a carta fantasma que vale 1 nos slots vazios. Segurar a beirada da mesa levanta todas as suas
## cartas para voce espiar; segurar uma carta a traz com os reforcos dela, e cada uma diz quanto soma.

const CHIP := 0.40
var _signs: Array[MeshInstance3D] = []
var _nums: Array[MeshInstance3D] = []
var _chip := Node3D.new()
var _chip_mat: ShaderMaterial
var _chip_num: MeshInstance3D
var _says: MeshInstance3D
var _hint: MeshInstance3D
var _ghosts := [[], []]
var _side := -1
var _slide := 1.0
var _peek := false
var _homes := {}
var _tags: Array[MeshInstance3D] = []
var _held := 0.0
var _low := false


func _piece(shape: int, half: Vector2, front := 0.2) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = half * 2.0 + Vector2(0.16, 0.16)
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/debug/mesa/placa.gdshader")
	for k: Array in [["ink", Kit.CREAM], ["paper", Kit.VOID], ["half_size", half], ["quad", q.size], ["shape", shape], ["front", front]]:
		mat.set_shader_parameter(k[0], k[1])
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func build() -> void:
	var up: Basis = Basis(Vector3.RIGHT, -deg_to_rad(Rig.seat[2] if not Rig.seat.is_empty() else 37.0) * 0.55)
	for i in 2:
		var half := Vector2(0.43, 0.38) if i == 0 else Vector2(0.43, 0.48)
		var sign_ := _piece(i, half)
		sign_.transform = Transform3D(up, [Arena.DECK, Arena.GRAVE][i] + Vector3([-0.99, 0.99][i], half.y * 0.86, 0.10))
		_signs.append(sign_)
		var l := letra(0.46, 0.68, 1.0, 0.35)
		l.reparent(sign_, false)
		l.position = Vector3(0, [0.0, -0.06][i], 0.01)
		_nums.append(l)
	add_child(_chip)
	var disc := _piece(2, Vector2.ONE * CHIP, 0.25)
	disc.reparent(_chip, false)
	_chip_mat = disc.material_override
	_chip_num = letra(0.36, 0.5, 1.0, 0.35)
	_chip_num.reparent(_chip, false)
	_chip_num.position.z = 0.01
	_chip.basis = up
	_chip.visible = false
	_says = letra(0.28, 2.85, 1.0).wiped()
	_says.basis = up
	_hint = letra(0.21, 3.7, 1.35).wiped()
	_hint.lay(Vector3(0, 0.02, 2.38))
	_hint.write("Segure aqui para espiar as suas cartas", Kit.hot(0, 0.1), false)
	_hint.goal = 0.0
	for side in 2:
		for s in 3:
			var g := _piece(0, Vector2(0.40, 0.56), 0.05)
			g.material_override.set_shader_parameter("dashed", 1.0)
			g.material_override.set_shader_parameter("ink", Kit.hot(side, 0.2))
			g.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Arena.slot_pos(side, s))
			var one := letra(0.52, 0.7, 1.25, 0.1)
			one.lay(Arena.slot_pos(side, s) + Vector3.UP * 0.01)
			one.write("1", Kit.hot(side, 0.35))
			_ghosts[side].append([g, one])
	for s in 3:
		var t := letra(0.30, 0.9, 1.0, 99.2)
		t.goal = 0.0
		_tags.append(t)


func show_counts(_delta: float) -> void:
	_nums[0].write(str(deck_count), Kit.CREAM)
	_nums[1].write(str(grave_count), Kit.CREAM)


func _seat(who: int) -> Vector3:
	return Vector3(-1.72, CHIP * 0.85, 3.12) if who == 0 else Vector3(-1.72, CHIP * 0.85, -2.45)


func show_first(who: int, _picking: bool, bright: bool) -> void:
	var delta := get_process_delta_time()
	var spot: bool = who >= 0 and (who == 1 or not game.b_toss.visible and not game.casting.b_go.visible)
	_chip.visible = spot and not _peek
	_says.goal = 0.0 if not spot or _slide < 1.0 or _peek else 1.0 if bright else 0.88
	if who < 0:
		return
	if who != _side:
		_slide = 0.0 if _side >= 0 else 1.0
		_side = who
		_chip_num.write("1º", Kit.hot(who, 0.35))
		_chip_mat.set_shader_parameter("ink", Kit.hot(who, 0.15))
		if _slide == 0.0:
			game.fx.sfx("card-play", 1.5, -9.0)
	_slide = minf(1.0, _slide + delta / 0.75)
	var e := smoothstep(0.0, 1.0, _slide)
	var a := _seat(1 - who)
	var b := _seat(who)
	_chip.position = a.lerp(b, e) + Vector3(-0.35 * sin(PI * e), 0.30 * sin(PI * e), 0)
	if bright:
		_chip.position.y += 0.05 + 0.05 * sin(game._time * 5.0)
	_chip.scale = Vector3.ONE * lerpf(1.0 if who == 1 else 1.3, 1.3 if who == 1 else 1.0, e)
	var mine: bool = who == 1 and bright and game.phase == game.Phase.PICK  # ele ja escolheu: o recado e para voce, do seu lado
	_says.high = 0.28 if who == 0 or mine else 0.48  # do lado de la tudo encolhe com a distancia
	_says.write("Escolhe primeiro" if who == 1 and not mine else first_line(who, bright), Kit.hot(who, 0.15), false)
	_says.position = Vector3(0, CHIP * 0.85, 3.12) if mine else b + Vector3(CHIP * (1.3 if who == 1 else 1.0) + 0.16 + _says.size.x * 0.5, 0.0, 0.0)


func show_slots(delta: float) -> void:
	for side in 2:
		for s in 3:
			var on := is_empty(side, s) and not (_peek and side == 0)
			var g: Array = _ghosts[side][s]
			g[0].visible = on
			g[0].material_override.set_shader_parameter("shown", 1.0 if in_combat() else 0.45)
			g[1].goal = 0.0 if not on else 1.0 if in_combat() else 0.45
	var any: bool = [0, 1, 2].any(func(s: int) -> bool: return game.field[0][s] != null and game.field[0][s].is_in_group("field"))
	_hint.goal = 0.8 if any and may_read() and strip_free() and not _peek and reader.held == null else 0.0
	# O dedo parado na beirada levanta as cartas.
	if _pending and reader.held == null and grabs(_from) and game._held.is_empty() and may_read() and any and not game._acting and game._flying == 0:
		_held += delta
		if _held >= 0.16 and not _peek and game.drag_pos.distance_to(_from) < MOVED:
			_taken = true
			_rise()
	else:
		_held = 0.0


func grabs(p: Vector2) -> bool:
	return on_strip(p) and strip_free()


func gesture_end() -> void:
	if _peek:
		_fall()


## Todas as suas cartas se levantam de face para voce, com os reforcos embaixo e o total em cima.
func _rise() -> void:
	_peek = true
	_homes.clear()
	game.arena.dim(0.40, 0.16)
	game.fx.sfx("card-flip", 1.0, -7.0)
	for s in 3:
		var main: Card = game.field[0][s]
		if main == null or not main.is_in_group("field"):
			continue
		var x := 540.0 + (s - 1) * 252.0
		var d: float = game.HAND_DEPTH * 0.62
		var unit := Rig.HALF * d / 540.0
		var rows: Array = [[main, Vector2(x, 1052), 0.0, 214.0]]
		var over: Array[Card] = game.pile(0, s)
		for i in over.size():
			if over.size() == 1:
				rows.append([over[i], Vector2(x, 1273), PI * 0.5, 160.0])
			else:  # em leque, com os numeros todos a vista e sem chegar ao seu painel
				rows.append([over[i], Vector2(x, 1254 + 60 * i), -PI * 0.5, 118.0])
		for i in rows.size():
			var c: Card = rows[i][0]
			_homes[c] = [c.global_transform, c.front, c.concealed]
			game._held[c] = true
			c.conceal(false)
			c.front = 0.0
			var to: Transform3D = game.rig.goal * Transform3D(Basis(Vector3.BACK, rows[i][2]).scaled(Vector3.ONE * rows[i][3] * unit), game.rig.at(rows[i][1], d - 0.02 * i))
			_move(c, to, 0.22, 0.03 * s)
		var it := sum(0, s)
		var t := _tags[s]
		t.transform = game.rig.goal * Transform3D(Basis(), game.rig.at(Vector2(x, 850), d))
		t.high = 92.0 * unit
		t.text = ""
		t.write(number(it.total), tone(it), false)
		t.goal = 1.0


func _fall() -> void:
	game.fx.sfx("card-flip", 0.9, -9.0)
	game.arena.dim(1.0, 0.2)
	for t in _tags:
		t.goal = 0.0
	var all := _homes.duplicate()
	_homes.clear()
	for c: Card in all:
		_move(c, all[c][0], 0.20, 0.0)
	await game.fx.wait(0.22)
	for c: Card in all:
		if is_instance_valid(c):
			c.global_transform = all[c][0]
			c.front = all[c][1]
			c.conceal(all[c][2])
			game._held.erase(c)
	_peek = false


func _move(c: Card, to: Transform3D, time: float, delay: float) -> void:
	var a := c.global_transform
	var tw := c.create_tween()
	tw.tween_interval(delay + 0.001)
	tw.tween_method(func(u: float) -> void:
		var e := 1.0 - pow(1.0 - u, 3.0)
		c.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), e)).scaled_local(a.basis.get_scale().lerp(to.basis.get_scale(), e)), a.origin.lerp(to.origin, e)), 0.0, 1.0, time)


## A placa do Combate e, pendurada nela, uma menor com a frase.
func announce(aviso: Control, title: String, phrase: String) -> void:
	var p: Plate = aviso.plate(game, title)
	p.pop(0.6)
	var low: Plate = aviso.plate(game, phrase, 138.0, 44, 92.0)
	var ropes := Control.new()
	ropes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso.add_child(ropes)
	aviso.move_child(ropes, 0)
	var top: float = p.position.y + 104.0
	ropes.draw.connect(func() -> void:
		for x: float in [-250.0, 250.0]:
			for i in 2:
				ropes.draw_line(Vector2(game.vs.x * 0.5 + x + 7.0 * i, top), low.get_transform() * Vector2(380.0 + x + 7.0 * i, 0.0), Kit.CREAM, 3.0, true))
	low.pivot_offset = Vector2(380, -34)
	low.visible = false
	ropes.visible = false
	await game.fx.wait(0.10)
	if not is_instance_valid(low):
		return
	low.visible = true
	ropes.visible = true
	var tw := low.create_tween()
	tw.tween_method(func(u: float) -> void:
		low.rotation = 0.07 * cos(u * 9.0) * (1.0 - u)
		ropes.queue_redraw(), 0.0, 1.0, 0.75)


## O maco inteiro sai do Cemiterio, abre em leque no meio do caminho e fecha em cima do baralho.
func carry(cards: Array[Card]) -> void:
	var n := cards.size()
	game.fx.sfx("card-play", 0.8, -6.0)
	var from: Array = cards.map(func(c: Card) -> Transform3D: return c.global_transform)
	for i in n:
		cards[i].front = Card.FLYING + 0.02 * i
	var step := func(u: float) -> void:
		var e := u * u * (3.0 - 2.0 * u)
		var open := sin(PI * clampf((u - 0.12) / 0.76, 0.0, 1.0))
		var b := deck_xf()
		for i in n:
			var c := cards[i]
			var k := i - (n - 1) * 0.5
			var at: Vector3 = Arena.GRAVE.lerp(Arena.DECK, e)
			var fan := -k * minf(0.13, 1.5 / n) * open
			var turn := smoothstep(0.30, 0.62, u)
			var q := Quaternion(Vector3.UP, fan) * Card.lying(true) * Quaternion(Vector3.UP, PI * turn)
			var lift: float = lerpf(from[i].origin.y, b.origin.y, e) + 0.75 * sin(PI * e) + 0.012 * (i if turn < 0.5 else n - i)
			var swing := Basis(Vector3.UP, fan) * Vector3(0, 0, -0.55) + Vector3(0, 0, 0.55)
			c.global_transform = Transform3D(Basis(q).scaled(Vector3.ONE * Arena.PILE), Vector3(at.x, lift, 0) + swing * open)
	for c in cards:
		leaves(c)
	var tw := create_tween()
	tw.tween_method(step, 0.0, 1.0, 1.05)
	await get_tree().create_timer(0.45).timeout
	game.fx.sfx("card-flip", 0.8, -7.0)
	if tw.is_running():
		await tw.finished
	for c in cards:
		arrives(c)
	game.fx.sfx("card-play", 0.7, -5.0)


## A principal vem com os reforcos dela, atravessados embaixo, como no combate.
func crew(c: Card, side: int, s: int) -> Array:
	var out := []
	var all: Array = [game.field[side][s]] + game.pile(side, s)
	if c != all[0]:
		return out  # segurou o reforco: so ele vem, como hoje
	var d: float = game.HAND_DEPTH * Keywords.DEEP
	var unit := Rig.HALF * d / 540.0
	for i in range(1, all.size()):
		if side == 1 and all[i].concealed:
			continue
		out.append([all[i], Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled(Vector3.ONE * _tall(all.size() - 1) * unit), game.rig.at(Vector2(262, _row(i - 1, all.size() - 1)), d - 0.01 * i))])
	_low = out.size() > 1
	return out


## Os reforcos cabem todos inteiros entre a carta e o pe da tela.
func _tall(n: int) -> float:
	return minf(214.0, 600.0 / n - 12.0)


func _row(i: int, n: int) -> float:
	return 1299.0 + _tall(n) * 0.5 + (_tall(n) + 12.0) * i


func reading(on: bool) -> void:
	super(on)
	if _low:  # com dois reforcos ou mais, a mao desce para dar lugar
		create_tween().tween_property(game.holder, "position:y", -1.3 if on else 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_low = on
	for b: CanvasItem in [game.panels[0], game.b_ready]:
		b.create_tween().tween_property(b, "modulate:a", 0.0 if on else 1.0, 0.12)


## Cada peca diz quanto soma: os efeitos no canto vazio da propria carta, os reforcos ao lado deles e o total em cima.
func account(r: Keywords, it: Dictionary, c: Card, _round: int) -> void:
	var last := "?" if not it.known else number(it.total)
	r.note(last, 210, Vector2(330, 505), tone(it), 0.24)
	var place := Vector2(446, 730)
	var held: bool = c == game.field[0][r._place_of(c)[1]] or c == game.field[1][r._place_of(c)[1]]
	var extra := 0
	var many: int = maxi(1, game.pile(r._place_of(c)[0], r._place_of(c)[1]).size())
	for i in it.terms.size():
		var t: Array = it.terms[i]
		if i == 0:
			if t[1].begins_with("era"):
				r.note(t[1], 44, place, Kit.CREAM)
				place.y += 74.0
		elif t[1].begins_with("reforço"):
			if held:
				var known: bool = t[0] != "+?"
				r.note(t[0] if known else "reforço oculto  +?", 104 if known else 52, Vector2(492 if known else 330, _row(extra, many)), t[2], 0.08 * i)
			else:
				r.note(t[0], 74, Vector2(150 + 150 * extra, 1360), t[2], 0.08 * i)
			extra += 1
		else:
			r.note(t[0], 100, place, t[2], 0.08 * i)
			r.note(t[1].replace("\n", " "), 24, place + Vector2(-14, 58), Kit.CREAM, 0.08 * i)
			place.y += 128.0
