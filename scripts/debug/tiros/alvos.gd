extends "res://scripts/debug/tiros/rajada.gd"
## Rajada Reveladora, ideia 1, Alvos giratórios: cada bala fura uma descartada, ricocheteia e pega o alvo pela beirada.
## Ele gira solto, como alvo de feira, e para com a face à mostra.


func play(main: Node3D, magic: Card, discards: Array[Card], targets: Array[Card]) -> void:
	await start3(main, magic, discards, targets, "alvos")


func step() -> void:
	open_fan()
	arm()
	for i in ammo.size():
		var a: float = SHOTS[i]
		var hurt := _from[i] * HOLE
		if once("tiro%d" % i, a):
			_lines[i] = [mouth(i), hurt, rest(i) * Vector3(-0.40 if i == 0 else 0.40, 0.22, 0)]
			bang(_lines[i][0], hurt)
		var c := piece("C%d" % (i + 1))
		if not buried(i):
			fly(ammo[i], _from[i], grave_xf(), c[2], c[1] * 1.1, c[5], 1.0)
			if c[2] > 0.5:
				ammo[i].conceal(false)
			if t > a + 0.05:
				hole(ammo[i].global_transform)
		if once("fura%d" % i, a + 0.05):
			ammo[i].tween_param("flash", 0.9, 0.0, 0.14)
		bury(i, a + 0.65)
		if _lines[i].is_empty():
			continue
		ping("p%d" % i, a + 0.05, hurt)
		ping("q%d" % i, a + 0.13, _lines[i][2], 1.3)
		shot("B%d" % (i + 1), _lines[i])
		if once("bate%d" % i, a + 0.13):
			hit(i)
		if landed(i):
			continue
		var v := piece("T%d" % (i + 1))
		var whole := 720.0 if in_hand(i) else 540.0
		var turn: float = v[5] * whole / 720.0
		put(i, v, turn if i < 2 else -turn)
		if turn > (450.0 if in_hand(i) else 360.0) and once("face%d" % i, 0.0):
			show_face(i)
		settle(i, a + 0.13 + 0.80)
