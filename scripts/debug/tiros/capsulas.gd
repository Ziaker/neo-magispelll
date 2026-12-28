extends "res://scripts/debug/tiros/recarga.gd"
## Recarga Rápida, ideia 2, Cápsulas: o Coringa cospe três cápsulas, que quicam pela mesa até a mão do oponente. Na trava, cada
## carta da mão dele ganha um cartucho riscado: são elas a munição agora.

var _roads := []


func play(main: Node3D, monster: Card) -> void:
	await start_m(main, monster, "capsulas")


func _pick(i: int) -> int:
	return clampi(roundi((row.size() - 1) * [0.82, 0.18, 0.50][i]), 0, row.size() - 1)


func step() -> void:
	pump()
	hop(0.035)
	if _roads.is_empty():
		var there := -1.0 if side == 0 else 1.0   # para onde fica a mão do oponente, na mesa
		for i in 3:
			_roads.append([at_joker(), px(table([1.7, 0.9, 1.9][i], (0.9 if side == 0 else 0.6))), px(Vector3([-0.3, -1.5, 0.4][i], 0.1, there * (1.1 if side == 0 else 1.4))), on(_pick(i), -0.28, -0.18)])
	for i in 3:
		_case(i)
	var left := 1.0 - smoothstep(_plan.fim + stay - 0.25, _plan.fim + stay, t)
	for i in row.size():
		var v := piece_at("I", t - 0.035 * (row.size() - 1 - i))
		cartridge(on(i, -0.29, -0.22), lean(i), 96.0 * big * v[3], 5.0 * lerpf(1.0, big, 0.5), left)
	if once("trava", 1.66 * pace):
		fx.sfx("card-flip", 1.4, -3.0)
		fx.sfx("combat-tie", 1.7, -8.0)
	free_hand()


func _case(i: int) -> void:
	var name := "S%d" % (i + 1)
	var line: Array = _roads[i]
	var v := piece(name)
	for q in [1, 2, 3]:
		if v[3] > 0.0 and v[2] >= q - 0.02 and once("quica%d%d" % [i, q], 0.0):
			var at := w3(line[q])
			fx.sfx("combat-tie", 2.0 + 0.15 * q + 0.1 * i, -10.0)
			fx.burst(at, wide(60.0 if q < 3 else 85.0 * big, NEAR), Kit.hot(side, 0.7), 0.12, false, 7.0, ABOVE)
			motes(at, 5, 45.0, Vector3.UP, ABOVE)
	if side == 1:
		window(i, w3(_path(line, v[2])) if v[3] > 0.5 else rig.goal.origin + rig.goal.basis.z * 3.0, 150.0)
	if v[3] <= 0.5:
		return
	var trail := PackedVector3Array()
	for k in 7:
		var was := piece_at(name, t - 0.10 * (1.0 - k / 6.0))
		if was[3] > 0.5:
			trail.append(w3(_path(line, was[2])))
	ribbon(trail, 9.0, ink(0.2, 0.7), ABOVE, false, true)
	var size := 78.0 * lerpf(1.0, lerpf(0.62, 1.35, float(side)), v[2] / 3.0)
	cartridge(_path(line, v[2]), deg_to_rad(v[5]) * (1.0 if i != 1 else -1.0), size, 4.5, 1.0, 0.7)


## Em saltos: cada quique mais baixo que o anterior, e o último sobe até a mão.
func _path(line: Array, z: float) -> Vector2:
	var i := clampi(int(z), 0, 2)
	var u := clampf(z - i, 0.0, 1.0)
	return (line[i] as Vector2).lerp(line[i + 1], u) + Vector2.UP * sin(PI * u) * [170.0, 120.0, 130.0][i]
