extends "res://scripts/debug/tiros/nove.gd"
## Munição Infinita, ideia 1, Laço: os oito tiros entram um atrás do outro numa órbita em ∞ e não param mais. Do laço caem os
## cartuchos, um por carta contada, e cada um abre um lugar na mão.

const WIDE := Vector2(300, 118)

var _drops: Array[float] = []


func play(numeral: Numeral, counted: Array) -> void:
	await begin(numeral, counted, "laco")


func _at(u: float) -> Vector2:
	var big := piece("L")[3]
	return MID + Vector2(sin(TAU * u) * WIDE.x, -sin(TAU * 2.0 * u) * WIDE.y) * big


func step() -> void:
	nines(1.50 * pace)
	quiet(1.60 * pace)
	_track()
	for i in 8:
		if fires(i):
			_lines[i].append(px(_lines[i][0]))
		_run(i)
	if once("fecha", 1.46 * pace):
		fx.sfx("phase-change", 1.5, -9.0)
		rig.shake(0.05, 0.14)
	if once("lugar", 1.72 * pace):
		make_room(total)
	_fall()
	seats()


func _track() -> void:
	var v := piece("L")
	if v[4] <= 0.01 or v[2] >= 0.99:
		return
	var line := PackedVector3Array()
	var last := int(96 * v[4])
	for i in last + (0 if v[4] >= 1.0 else 1):
		line.append(w3(_at(i / 96.0)))
	chalk(line, 8.0, ABOVE - 0.2, v[4] >= 1.0, false, 1.0 - v[2], 0.0)


func _run(i: int) -> void:
	var v := piece("B%d" % (i + 1))
	if v[3] <= 0.02 or not _lines.has(i):
		return
	if v[2] < 1.0:
		var from := px(_lines[i][0])
		blade(w3(from.lerp(MID, v[2])), w3(from.lerp(MID, maxf(0.0, v[2] - 0.6))), 17.0, ink(0.9), ABOVE)
		return
	if once("entra%d" % i, 0.0):
		fx.sfx("combat-tie", 1.9 + 0.08 * i, -13.0)
	var u := v[2] - 1.0
	var tail := PackedVector3Array()
	for k in 9:
		tail.append(w3(_at(maxf(0.0, u - 0.085 * (1.0 - k / 8.0)))))
	ribbon(tail, 13.0 * v[3], ink(0.75), ABOVE, false, true)
	disc(w3(_at(u)), 9.5 * v[3], ABOVE)


## Um cartucho por carta contada, do cruzamento do laço até o lugar dele.
func _fall() -> void:
	var lag := minf(0.13, 0.80 / maxi(total, 1)) * pace
	for i in total:
		var go := 1.86 * pace + lag * i
		var v := piece_at("M", t - go)
		if t >= go + 0.30 and once("abre%d" % i, 0.0):
			open_seat()
			window(i, rig.goal.origin + rig.goal.basis.z * 3.0, 1.0)
		if t < go or t > go + 0.31:
			continue
		if once("sai%d" % i, go):
			fx.sfx("card-play", 1.3 + 0.05 * i, -10.0)
		var to := seat_px(i)
		var bend := MID.lerp(to, 0.45) + Vector2(150.0 if side == 0 else 120.0, 0.0)
		var at := MID.lerp(bend, v[2]).lerp(bend.lerp(to, v[2]), v[2])
		if side == 0 and t < go + 0.30:
			window(i, w3(at), 150.0)
		if v[3] > 0.5:
			cartridge(at, deg_to_rad(v[5]), 74.0 if side == 0 else 56.0, 4.5, 1.0, 0.7)
