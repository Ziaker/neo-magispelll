extends "res://scripts/debug/tiros/rajada.gd"
## Rajada Reveladora, ideia 2, Cartas de munição: as descartadas entram na arma e são elas os projéteis.
## Cada uma voa de ponta, vira o alvo no baque e quica para o Cemitério.


func play(main: Node3D, magic: Card, discards: Array[Card], targets: Array[Card]) -> void:
	await start3(main, magic, discards, targets, "municao")


## Na tela, de frente, com o comprimento apontado para "aim".
func dart(at: Vector3, aim: Vector3, big: float) -> Transform3D:
	var way := (px(aim) - px(at)).normalized()
	return Transform3D((rig.goal.basis * Basis(Vector3.BACK, -Vector2.UP.angle_to(way))).scaled_local(Vector3.ONE * big), at)


func step() -> void:
	open_fan()
	arm()
	for i in ammo.size():
		var a: float = SHOTS[i]
		var goal := rest(i).origin
		var c := piece("C%d" % (i + 1))
		if once("tiro%d" % i, a):
			_lines[i] = [mouth(i), goal]
			bang(mouth(i), goal)
			ammo[i].conceal(false)
		var out: Vector3 = mouth(i) if _lines[i].is_empty() else _lines[i][0]
		var big := wide(200.0, depth(out))
		if not buried(i):
			var k := c[2]
			var card := ammo[i]
			if k <= 1.0:
				fly(card, _from[i], dart(out, goal, big), k, 0.0, 0.0, c[3])
				card.stretch(1.0, 1.0)
			elif k <= 2.0:
				var u := k - 1.0
				var at := out.lerp(goal, u)
				card.global_transform = dart(at, goal, wide(lerpf(125.0, 95.0, u), depth(at)))
				card.stretch(0.72, 1.55)
				var back := out.lerp(goal, maxf(u - 0.55, 0.0))
				blade(at, back, 60.0, ink(0.15, 0.55), ABOVE - 3.0)
				blade(at, back, 22.0, ink(0.8), ABOVE - 3.0)
			else:
				if once("solta%d" % i, 0.0):
					card.squash(1.25, 0.70, 0.22)
				var from := dart(goal, out, wide(105.0, depth(goal)))
				fly(card, from, grave_xf(), k - 2.0, c[1] * 0.9, c[5], 1.0)
		bury(i, a + 0.71)
		if once("bate%d" % i, a + 0.12):
			hit(i)
		ping("q%d" % i, a + 0.12, goal, 1.7)
		if landed(i):
			continue
		var v := piece("T%d" % (i + 1))
		var turn: float = v[5] * (1.0 if in_hand(i) else 0.5)
		put(i, v, turn if i < 2 else -turn)
		if turn > (180.0 if in_hand(i) else 1.0) and once("face%d" % i, 0.0):
			show_face(i)
		settle(i, a + 0.12 + 0.58)
