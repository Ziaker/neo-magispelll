extends "res://scripts/debug/tiros/certeiro.gd"
## Tiro Certeiro, ideia 2, Bala que volta: uma bala só, que atravessa a carta uma vez por carta contada, quicando nas beiradas da
## mesa. A cada passagem o número é riscado de novo, maior.

const HOLES := [[-0.22, -0.12], [0.20, -0.36], [-0.16, 0.22]]


func play(main: Node3D, magic: Card, target: Card, counted: int) -> void:
	await start_k(main, magic, target, counted, "volta")


func step() -> void:
	arm()
	jolt()
	var z := home_prey.origin.z * Arena.toward(side)
	var line := [mouth()]
	for i in 3:
		line.append(home_prey.origin + Vector3(HOLES[i][0], 0.06, HOLES[i][1]))
		if i < 2:
			line.append(table(2.42 if i == 0 else -2.42, z + (0.5 if i == 0 else -0.4)))
	fire(line)
	if not _line.is_empty():
		shot("B", _line)
	var hits := 0
	for i in 3:
		var when := at_shot + 0.06 + 0.22 * i
		if struck("bate%d" % i, when, home_prey.origin + Vector3(HOLES[i][0], 0.06, HOLES[i][1]), 0.95 + 0.2 * i):
			fx.sfx("combat-tie", 1.5 + 0.2 * i, -6.0)
		if i < 2:
			ping("quina%d" % i, when + 0.11, table(2.42 if i == 0 else -2.42, z + (0.5 if i == 0 else -0.4)))
		if t >= when:
			hits = i + 1
			bore(on_card(HOLES[i][0], HOLES[i][1]), 0.062, i)
	settle_prey(at_shot + 0.06 + 0.44 + 0.42)
	if hits > 0:
		var n := piece("N")
		minus(leaned(on_card(0.26, 0.46), (0.36 + 0.03 * hits) * far() * n[3]), hits, 10.0, 1.0, ABOVE)
