extends "res://scripts/debug/tiros/tiro.gd"
## Tiro de Cobertura, ideia 1, Ricochete: o J atira na carta escolhida; a bala a fura e segue quicando nas bordas da mesa até
## riscar metade da vaga. O segundo tiro quica pelo outro lado e risca a outra metade.

var _one: Array
var _two: Array


func play(main: Node3D, magic: Card, chosen: Card) -> void:
	await start(main, magic, chosen, "ricochete" if magic.side == 0 else "ricochete_dele")


func step() -> void:
	var hit := home_prey * HOLE
	var end := park().origin
	var a := 0.53 if side == 0 else 0.60
	if side == 0:
		gun("J", hit if t < 0.95 else table(0.9, -0.1))
		if t < 0.46:
			_one = [muzzle(hit), hit, table(2.42, 0.5), table(-2.42, -0.7), end]
		if t < 1.14:
			_two = [muzzle(table(0.9, -0.1)), table(0.9, -0.1), table(-2.42, 0.25), end]
		fade(1.42)
	else:
		melt_gun()
		if t < 0.46:
			_one = [muzzle(hit), wall(), hit, table(2.42, 0.4), end]
		if t < 1.14:
			_two = [muzzle(hit), wall(), table(0.6, -0.5), end]
	if once("um", 0.45):
		bang(_one[0], _one[1])
	if once("dois", 1.13):
		bang(_two[0], _two[1])
	var c := piece("C")
	toss(home_prey, c[2], c[1] * 1.1, c[5])
	drop(1.15 if side == 0 else 1.22)
	if once("fura", a):
		_holed = true
		prey.tween_param("flash", 0.9, 0.0, 0.14)
	if _holed:
		hole(prey.global_transform)
	if side == 1:
		ping("p0", 0.51, _one[1])
	ping("p1", a, hit, 1.3)
	ping("p2", 0.67 if side == 0 else 0.72, _one[-2] if side == 1 else _one[2])
	if side == 0:
		ping("p3", 0.80, _one[3])
	ping("p4", 0.90, end)
	ping("p5", 1.23 if side == 0 else 1.19, _two[1])
	ping("p6", 1.35 if side == 0 else 1.31, _two[2])
	ping("p7", 1.45, end, 1.3)
	shot("B1", _one)
	shot("B2", _two)
	stamp(1.52)
	ticket(parked(), piece("V")[4], piece("N")[3])


## Do lado dele quem atira é o mosquete: a carta da magia só se acende e se desfaz.
func melt_gun() -> void:
	melt(spell, home_spell, piece("J")[3])
	if once("deita", 0.60):
		lay(spell)
