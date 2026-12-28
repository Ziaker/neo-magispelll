extends "res://scripts/debug/tiros/nove.gd"
## Munição Infinita, ideia 2, Tambor: cada tiro acerta a borda de um tambor de nove câmaras e o gira um dente. As cartas contadas
## saem do Cemitério como cartuchos e o enchem. Ele dispara a girar, trava e rola pela mão, abrindo um lugar por câmara cheia.

const BIG := 172.0


func play(numeral: Numeral, counted: Array) -> void:
	await begin(numeral, counted, "tambor")


## Em que tiro a câmara "i" recebe o cartucho: espalhados, do segundo ao último.
func _slot(i: int) -> int:
	return 1 + i if total >= 7 else 1 + roundi(i * 6.0 / maxi(total - 1, 1))


func _where() -> Vector2:
	var z := piece("D")[2]
	if z <= 0.0 or _rooms.is_empty():
		return MID
	var a := seat_px(0) - Vector2(80.0 if side == 0 else 60.0, 0.0)
	var b := seat_px(_rooms.size() - 1) + Vector2(110.0 if side == 0 else 60.0, 0.0)
	if z <= 1.0:
		var bend := MID.lerp(a, 0.5) + Vector2(-170, -60)
		return MID.lerp(bend, z).lerp(bend.lerp(a, z), z)
	return a.lerp(b, z - 1.0)


func step() -> void:
	nines(1.50 * pace)
	quiet(1.75 * pace)
	seats()
	for i in 8:
		_bullet(i)
	for i in total:
		_load(i)
	_drum()
	if once("corre", 1.56 * pace):
		fx.sfx("card-flip", 1.8, -6.0)
	if once("trava", 1.99 * pace):
		fx.sfx("combat-tie", 0.9, -3.0)
		fx.sfx("card-play", 1.5, -5.0)
		rig.shake(0.06, 0.15)
		fx.burst(w3(MID), wide(300.0, NEAR), Kit.hot(side, 0.6), 0.14, false, 14.0, ABOVE - 0.3)
	if once("lugar", 2.10 * pace):
		make_room(total)
	if once("pousa", 2.49 * pace):
		fx.sfx("card-play", 0.8, -4.0)
	if piece("D")[2] > 1.0:
		var x := _where().x
		while open_at.size() < total and x > seat_px(open_at.size()).x + 10.0:
			open_seat()


## O tiro acerta a borda de raspão e ricocheteia para fora da tela.
func _bullet(i: int) -> void:
	if fires(i):
		var from := px(_lines[i][0])
		var rim_ := MID + (Vector2(-120, -124) if side == 1 else Vector2([-124, -150, 150][i % 3], [120, 84, 84][i % 3]))
		var out := Vector2(-40, rim_.y + [-60, 40, -150][i % 3]) if rim_.x < 540.0 else Vector2(1120, rim_.y + [-60, 40, -150][i % 3])
		_lines[i] = [w3(from), w3(rim_), w3(out)]
	if not _lines.has(i):
		return
	shot("A%d" % (i + 1), _lines[i])
	if once("raspa%d" % i, SHOTS[i] * pace + 0.055):
		fx.burst(_lines[i][1], wide(70.0, NEAR), Kit.hot(side, 0.7), 0.12, false, 7.0, ABOVE)
		motes(_lines[i][1], 5, 50.0, Vector3.UP, ABOVE)
		fx.sfx("combat-tie", 2.1, -13.0)


func _load(i: int) -> void:
	var lands := SHOTS[_slot(i) % 8] * pace + 0.035
	var start_ := lands - 0.26
	if t < start_ or t >= lands:
		return
	var v := piece_at("C", t - start_)
	var from := px(Arena.GRAVE + Vector3.UP * 0.2)
	var to := MID + Vector2(0, -BIG * 0.63)
	var bend := Vector2(lerpf(from.x, to.x, 0.45), minf(from.y, to.y) - 190.0)
	var at := from.lerp(bend, v[2]).lerp(bend.lerp(to, v[2]), v[2])
	var ahead := bend.lerp(to, minf(v[2] + 0.1, 1.0)) - from.lerp(bend, minf(v[2] + 0.1, 1.0))
	if once("sobe%d" % i, start_):
		motes(w3(from), 4, 45.0, Vector3.UP, ABOVE)
	cartridge(at, ahead.angle() + PI * 0.5, 84.0 * v[3], 4.5, 1.0, 0.7)


func _circle(at: Vector2, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 28:
		out.append(w3(at + Vector2.from_angle(TAU * i / 28.0) * r))
	return out


func _drum() -> void:
	var v := piece("D")
	if v[3] < 0.10:
		return
	var at := _where()
	var r := BIG * v[3] * (1.0 if side == 0 or v[2] <= 0.0 else lerpf(1.0, 0.66, minf(v[2], 1.0)))
	var w := clampf(r * 0.055, 3.0, 9.0)
	var spin := deg_to_rad(v[5])
	if side == 0:
		window(0, w3(at) if v[2] > 0.0 else rig.goal.origin + rig.goal.basis.z * 3.0, r * 1.9)
	# a borda tem um dente entre cada câmara
	var edge := PackedVector3Array()
	for i in 72:
		var a := TAU * i / 72.0
		edge.append(w3(at + Vector2.from_angle(a + spin - PI * 0.5 + PI / 9.0) * r * (1.0 - 0.10 * pow(maxf(0.0, cos(a * 9.0)), 6.0))))
	fill(edge, hollow(0.97), ABOVE)
	chalk(edge, w, ABOVE, true)
	var full := {}
	for i in total:
		if t >= SHOTS[_slot(i) % 8] * pace + 0.035:
			full[_slot(i) % 9] = true
	var fast := smoothstep(1.60, 1.72, t / pace) * (1.0 - smoothstep(1.86, 1.96, t / pace))
	if fast > 0.0:  # correndo, as câmaras viram riscos em volta
		for i in 9:
			var a := spin + TAU * i / 9.0
			var line := PackedVector3Array()
			for k in 7:
				line.append(w3(at + Vector2.from_angle(a + k * 0.09) * r * 0.63))
			ribbon(line, w * (1.6 if full.has(i) else 0.8), ink(0.5 if full.has(i) else 0.1, fast), ABOVE, false, true)
	if fast < 0.99:
		for i in 9:
			var hole_ := at + Vector2.from_angle(spin - PI * 0.5 - TAU * i / 9.0) * r * 0.63
			if full.has(i):
				fill(_circle(hole_, r * 0.165), ink(0.55, 1.0 - fast), ABOVE)
				fill(_circle(hole_, r * 0.075), hollow(1.0 - fast), ABOVE)
			ribbon(_circle(hole_, r * 0.175), w * 0.7, ink(0.35, 1.0 - fast), ABOVE, true)
	ribbon(_circle(at, r * 0.20), w * 0.7, ink(0.2), ABOVE, true)
