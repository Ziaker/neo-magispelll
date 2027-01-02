class_name Eye
extends Plate
## O botao que mostra as suas cartas de perto: um olho num circulo de giz. Aberto = elas estao a mostra.

const R := 56.0

var awake := false


func make() -> Eye:
	setup(Rect2(Vector2.ZERO, Vector2.ONE * R * 2.0), "", 30, true)
	return self


## A area de toque passa um pouco do circulo.
func _has_point(p: Vector2) -> bool:
	return p.distance_to(size * 0.5) <= R + 14.0


func _draw() -> void:
	draw_circle(size * 0.5, R, Kit.VOID)
	var key := str(_tick % 3, size, color, awake)
	if not _sketches.has(key):
		if _sketches.size() > 30:
			_sketches.clear()
		_sketches[key] = _sketch()
	draw_mesh(_sketches[key], null)


func _sketch() -> ArrayMesh:
	var c := size * 0.5
	var rng := _rng(int(size.x))
	_begin()
	for turn in 2:
		var loop := PackedVector2Array()
		for i in 25:
			loop.append(c + Vector2.from_angle(TAU * i / 24.0 + turn * 2.1) * (R - 3.0 + rng.randf_range(-1.6, 1.6)))
		_stroke(loop, color, 3.4)
	for line: PackedVector2Array in _shape():
		for i in line.size():
			line[i] = c + line[i] + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
		_stroke(line, Kit.CREAM, 3.6)
	return _finish()


func _shape() -> Array:
	var lids := [PackedVector2Array(), PackedVector2Array()]
	for i in 13:
		var x := lerpf(-36.0, 36.0, i / 12.0)
		var y := 21.0 * (1.0 - pow(x / 36.0, 2.0))
		lids[0].append(Vector2(x, -y if awake else y * 0.55))
		lids[1].append(Vector2(x, y))
	if awake:
		var ring := PackedVector2Array()
		for i in 17:
			ring.append(Vector2.from_angle(TAU * i / 16.0) * 12.0)
		return lids + [ring, PackedVector2Array([Vector2(-4, 3), Vector2(4, -4)])]
	var out := [lids[0]]
	for x: float in [-24.0, -8.5, 8.5, 24.0]:  # as pestanas
		var y := 21.0 * 0.55 * (1.0 - pow(x / 36.0, 2.0))
		out.append(PackedVector2Array([Vector2(x, y + 3.0), Vector2(x * 1.28, y + 16.0)]))
	return out
