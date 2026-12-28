extends "res://scripts/debug/tiros/nove.gd"
## Munição Infinita, ideia 3, Contagem: cada 9 é um dos três últimos turnos. Eles se levantam e levam um furo por carta contada
## naquele turno; o último tiro atravessa os três, sobra só a conta, e a soma cai na mão e abre os lugares de uma vez.

const BIG := 218.0
const SPOTS: Array[Vector2] = [Vector2(0.10, 0.06), Vector2(-0.18, -0.18), Vector2(0.20, -0.30), Vector2(-0.10, 0.30), Vector2(-0.24, 0.06), Vector2(0.02, -0.44), Vector2(0.26, 0.22), Vector2(0.0, -0.12)]

var _marks := [[], [], []]             ## os furos de cada 9
var _turn: Array[int] = []             ## de que turno é cada carta contada


func play(numeral: Numeral, counted: Array) -> void:
	for i in 3:
		for k in counted[i]:
			_turn.append(i)
	await begin(numeral, counted, "contagem")


func _place(i: int) -> Vector2:
	return MID + Vector2((i - 1) * 262.0, 0)


## Em que tiro cai o furo "i": do segundo ao sétimo. Se forem mais de seis cartas, um tiro leva mais de uma.
func _slot(i: int) -> int:
	return 1 + (roundi(i * 5.0 / maxi(total - 1, 1)) if total <= 6 else i * 6 / total)


func step() -> void:
	quiet(1.75 * pace)
	for i in 3:
		_stand(i)
	for i in 8:
		_bullet(i)
	if once("deita", 1.76 * pace):
		n.bury()
	if once("lugar", 2.42 * pace):
		make_room(total)
	_digits()
	seats()


func _stand(i: int) -> void:
	if _done.has("deita"):
		return
	var card := n.nines[i]
	var v := piece("T%d" % (i + 1))
	var u := v[2]
	var seat := n._to_slot[i]
	var up := facing(_place(i), DEEP, BIG, deg_to_rad(-v[5]))
	var gone := smoothstep(1.42 * pace, 1.70 * pace, t)
	card.front = 90.0 + i
	card.global_transform = Transform3D(Basis(seat.basis.get_rotation_quaternion().slerp(up.basis.get_rotation_quaternion(), clampf(u, 0.0, 1.0))).scaled_local(
			Vector3.ONE * lerpf(seat.basis.get_scale().x, up.basis.get_scale().x, u) * v[3]), seat.origin.lerp(up.origin, u) + rig.goal.basis.y * v[1] * 0.4)
	card.param("glow", 0.35)
	card.param("burn", gone)
	card.visible = gone < 1.0
	if gone >= 0.35:
		return
	for k: int in _marks[i]:
		_bore(card.global_transform, SPOTS[k % SPOTS.size()], k)


func _bore(xf: Transform3D, p: Vector2, salt: int) -> void:
	var edge := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + salt
	for i in 11:
		var a := TAU * i / 11.0
		edge.append(xf * Vector3(p.x + cos(a) * 0.075 * rng.randf_range(0.8, 1.2), p.y + sin(a) * 0.075 * rng.randf_range(0.8, 1.2), 0.03))
	fill(edge, hollow(), ABOVE)
	ribbon(edge, 5.0, ink(0.7), ABOVE, true)
	for k in 4:
		var way := Vector3(cos(0.5 + k * 1.6 + salt), sin(0.5 + k * 1.6 + salt), 0) * 0.075
		ribbon(PackedVector3Array([xf * (Vector3(p.x, p.y, 0.03) + way * 1.2), xf * (Vector3(p.x, p.y, 0.03) + way * 2.6)]), 3.2, ink(0.6), ABOVE, false, true)


func _bullet(i: int) -> void:
	if fires(i):
		_aim(i)
	if not _lines.has(i):
		return
	shot("A%d" % (i + 1), _lines[i])
	if once("acerta%d" % i, SHOTS[i] * pace + 0.055):
		_hit(i)


func _aim(i: int) -> void:
	var from: Vector3 = _lines[i][0]
	var start_ := px(from)
	if i == 7:  # de raspão nos três, da esquerda para a direita
		_lines[i] = [from, w3(_place(0)), w3(_place(1) + Vector2(0, 34)), w3(_place(2)), w3(Vector2(1130, 820))]
		return
	var to := px(n._to_slot[1].origin)
	for k in total:
		if _slot(k) == i:
			var row_ := _turn.slice(0, k).count(_turn[k])
			to = px(n.nines[_turn[k]].global_transform * Vector3(SPOTS[row_].x, SPOTS[row_].y, 0.0))
			break
	if i > 0 and not range(total).any(func(k: int) -> bool: return _slot(k) == i):
		to = Vector2(24.0 if i % 2 == 0 else 1056.0, 900.0)  # sem carta para contar, o tiro vai embora
	var away := (to - start_).normalized()
	_lines[i] = [from, w3(to), w3(to + Vector2(signf(away.x + 0.01) * 700.0, -420.0))]


func _hit(i: int) -> void:
	fx.burst(_lines[i][1], wide(80.0, NEAR), Kit.hot(side, 0.7), 0.12, false, 7.0, ABOVE)
	motes(_lines[i][1], 6, 50.0, Vector3.UP, ABOVE)
	fx.sfx("combat-tie", 1.8 + 0.06 * i, -11.0)
	if i == 0:
		fx.sfx("card-flip", 0.8, -4.0)
	if i == 7:
		rig.shake(0.07, 0.18)
		fx.sfx("card-shatter", 1.2, -7.0)
	for k in total:
		if _slot(k) == i:
			var who := _turn[k]
			_marks[who].append(_marks[who].size())
			n.nines[who].tween_param("flash", 0.9, 0.0, 0.14)


func _digits() -> void:
	var v := piece("N")
	if v[3] > 0.02 and v[2] < 0.98:
		for i in 3:
			if int(turns[i]) > 0:
				write(str(turns[i]), _place(i).lerp(MID, v[2]), 190.0 * v[3])
	var s := piece("S")
	if s[3] < 0.02 or t < 2.08 * pace or _done.has("abre"):
		return
	if once("soma", 2.08 * pace):
		fx.sfx("card-play", 1.0, -3.0)
		rig.shake(0.05, 0.14)
		fx.burst(w3(MID), wide(260.0, NEAR), Kit.hot(side, 0.6), 0.14, false, 12.0, ABOVE - 0.3)
	var goal := MID if _rooms.is_empty() else (seat_px(0) + seat_px(_rooms.size() - 1)) * 0.5
	var at := MID.lerp(goal, s[2]) - Vector2(0, s[1] * 240.0)
	if side == 0:
		window(0, w3(at), 330.0)
	plus(at, 210.0 * s[3] * lerpf(1.0, 1.15 if side == 0 else 0.6, s[2]), total, 1.0)
	if s[2] >= 0.99 and once("abre", 0.0):
		rig.shake(0.06, 0.16)
		fx.sfx("card-play", 0.7, -2.0)
		for k in total:
			open_seat()
