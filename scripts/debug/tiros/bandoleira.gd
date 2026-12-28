extends "res://scripts/debug/tiros/recarga.gd"
## Recarga Rápida, ideia 1, Bandoleira: uma cinta de cartuchos sai do Coringa em três puxões, atravessa a mão do oponente e aperta.


func play(main: Node3D, monster: Card) -> void:
	await start_m(main, monster, "bandoleira")


func step() -> void:
	pump()
	hop(0.0)
	var b := piece("B")
	var line := road(-0.22)
	var run := measure(line)
	var enters := run[14 * 4]
	var head := b[2] * run[-1]
	var tail := b[0] * enters
	if once("aperta", 1.66 * pace):
		fx.sfx("combat-tie", 1.6, -6.0)
		fx.sfx("card-flip", 0.6, -3.0)
		rig.shake(0.04, 0.14)
		for i in row.size():
			motes(w3(on(i, 0.0, -0.22)), 4, 60.0 * big, Vector3.UP, ABOVE)
	open_plate(line, run, tail, head)
	if head - tail > 4.0:
		var left := 1.0 - smoothstep(_plan.fim + stay - 0.25, _plan.fim + stay, t)
		_belt(line, run, tail, head, b[4], left)
	free_hand()


func _belt(line: PackedVector2Array, run: PackedFloat32Array, tail: float, head: float, tight: float, left: float) -> void:
	var gap := 78.0 * big
	var enters := run[14 * 4]
	var edges := [PackedVector3Array(), PackedVector3Array()]
	var n := maxi(2, int((head - tail) / 14.0))
	for i in n + 1:
		var d := lerpf(tail, head, float(i) / n)
		var at := along(line, run, d)
		var off := Vector2.from_angle(at[1] + PI * 0.5) * 17.0 * big * tight * _grow(d, enters)
		edges[0].append(w3(at[0] + off))
		edges[1].append(w3(at[0] - off))
	var spots := []
	var d := ceilf(tail / gap) * gap
	while d < head - gap * 0.3:
		spots.append(d)
		d += gap
	for at_: float in spots:
		var at := along(line, run, at_)
		cartridge(at[0], _tip_up(at[1]), 128.0 * big * lerpf(1.0, tight, 0.3) * _grow(at_, enters), 5.0 * lerpf(1.0, big, 0.6), left, 0.6)
	# a tira de couro passa por cima do meio dos cartuchos
	for i in n:
		fill(PackedVector3Array([edges[0][i], edges[0][i + 1], edges[1][i + 1], edges[1][i]]), hollow(left), ABOVE)
	for e: PackedVector3Array in edges:
		chalk(e, 5.0 * lerpf(1.0, big, 0.6), ABOVE, false, false, left)


## Perto do Coringa a cinta ainda e pequena.
func _grow(d: float, enters: float) -> float:
	return lerpf(0.5 if side == 1 else 1.0, 1.0, smoothstep(0.0, enters, d))


## O giro que deixa o cartucho atravessado na cinta, com a ponta para cima.
func _tip_up(way: float) -> float:
	var a := way
	if cos(a) < 0.0:
		a += PI
	return a
