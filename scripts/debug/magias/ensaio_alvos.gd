extends Node
## Os alvos da magia levantada, para comparar: demo=alvos destaque=0 (so o contorno), 1 (chegam perto) ou 2 (e o resto escurece).
## O J do Mago e levantado e desistido; depois o Q escolhe a numeral e o slot.

func run(d: Demo) -> void:
	var g: Node3D = d.game
	Demo.refill(g, [2, 10, 6, 11, 1, 9, 4, 3])
	Demo.rig(g.engine, 1, [5, 11, 2, 9, 3, 1, 4, 6])
	var goal: Card = d._seat(8, 1, 1, true)
	d._seat(5, 1, 0, false)
	d._seat(7, 0, 2, false)
	d._seat(3, 0, 0, false)
	d._seat(4, 0, 0, false, true)
	await d.wait(1.0)
	d.mark("jota")
	d.finger.visible = true
	await d._tap(d._hand_point(10))
	await d.wait(1.5)
	await d._tap(d._hand_point(10))   # desiste: elas voltam
	await d.wait(0.8)
	d.mark("rainha")
	await d._tap(d._hand_point(11))
	await d.wait(1.2)
	await d._tap(d._hand_point(4))
	await d.wait(1.5)
	await d._tap(g.rig.unproject_position(goal.global_position))
	await d.wait(1.8)
	d.mark("fim")
	print("CONFERE" if g._spell != null and g.reach._near.is_empty() else "FALHOU: sobrou alvo levantado ou a magia nao saiu")
	get_tree().quit()
