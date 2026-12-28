extends "res://scripts/debug/tiros/recarga.gd"
## Recarga Rápida, ideia 3, Rastro de pólvora: três punhados riscam um rastro do Coringa à mão do oponente. A chama corre por ele e
## acende um pavio em cada carta: qualquer uma pode ser o próximo tiro.


var _lit := {}                         ## quando a chama passou por cada carta


func play(main: Node3D, monster: Card) -> void:
	await start_m(main, monster, "polvora")


func step() -> void:
	pump()
	var line := road(0.74, 0.30)
	var run := measure(line)
	var poured := piece("P")[2] * run[-1]
	var f := piece("F")
	var burnt := f[2] * run[-1]
	open_plate(line, run, burnt, poured)
	var clock := []
	for i in row.size():
		if not _lit.has(i) and f[3] > 0.0 and burnt >= run[(14 + row.size() - i) * 4] - 4.0:
			_lit[i] = t
		clock.append(1.66 * pace + t - _lit[i] if _lit.has(i) else 0.0)
	hop(0.0, clock)
	_powder(line, run, burnt, poured)
	if once("acende", 1.29 * pace):
		fx.sfx("card-shatter", 2.2, -10.0)
	if f[3] > 0.02:
		var at: Vector2 = along(line, run, burnt)[0]
		_flame(at, 46.0 * f[3])
		if once("faisca%d" % int(t * 30.0), 0.0):
			motes(w3(at), 3, 45.0, Vector3.UP, ABOVE)
	var left := 1.0 - smoothstep(_plan.fim + stay - 0.25, _plan.fim + stay, t)
	for i in row.size():
		var v := piece_at("I", clock[i])
		if v[3] <= 0.02:
			continue
		if once("pavio%d" % i, 0.0):
			fx.sfx("card-shatter", 2.0 + 0.05 * i, -14.0)
		var foot := on(i, -0.18, 0.69)
		var a := lean(i)
		var high := (36.0 if side == 1 else 46.0) * v[3]  # cabe entre a mao e a placa
		var fuse := PackedVector3Array()
		var tip := Vector2.ZERO
		for k in 7:
			var u := k / 6.0
			tip = foot + Vector2(sin(u * 4.6) * 0.16, -u).rotated(a) * high
			fuse.append(w3(tip))
		chalk(fuse, 6.0 * lerpf(1.0, big, 0.6), ABOVE, false, false, left)
		_flame(tip, 20.0 * v[3] * left, i)
	free_hand()


## Grãos soltos, mais juntos no meio do rastro. O que a chama já passou vira um risco apagado.
func _powder(line: PackedVector2Array, run: PackedFloat32Array, from: float, to: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var k := lerpf(1.0, big, 0.5)
	var d := 0.0
	while d < to:
		var side_ := rng.randfn(0.0, 8.5 * k)
		var r := rng.randf_range(3.4, 7.0) * k
		if d > from:
			var at := along(line, run, d)
			disc(w3(at[0] + Vector2.from_angle(at[1] + PI * 0.5) * side_), r, ABOVE, ink(0.35))
		d += 5.5 * k
	var fade_ := 1.0 - smoothstep(1.75 * pace, 2.35 * pace, t)
	if from > 8.0 and fade_ > 0.0:
		var ash := PackedVector3Array()
		for i in 40:
			ash.append(w3(along(line, run, from * i / 39.0)[0]))
		ribbon(ash, 3.0, ink(0.0, 0.5 * fade_), ABOVE)


## Uma chama pequena: pontas que mudam sete vezes por segundo.
func _flame(at: Vector2, r: float, salt := 0) -> void:
	if r < 2.0:
		return
	var rng := dice(40 + salt)
	var star := PackedVector3Array()
	for i in 14:
		var long := r * (rng.randf_range(0.7, 1.15) if i % 2 == 0 else 0.36)
		star.append(w3(at + Vector2.from_angle(TAU * i / 14.0 + salt) * long))
	fill(star, ink(0.85), ABOVE)
