class_name Gauge
extends Plate
## Regua riscada das opcoes: arraste a estrela. O valor e uma escala, e 1 vira "100%".

signal changed(value: float)
signal released               ## o dedo saiu da regua

const LABEL := 120.0           ## espaco do numero, a direita

var low := 0.0
var high := 1.0
var value := 1.0


func limits(from: float, to: float) -> Gauge:
	low = from
	high = to
	return self


func _end() -> float:
	return size.x - LABEL


func _knob() -> Vector2:
	return Vector2(lerpf(26.0, _end() - 26.0, inverse_lerp(low, high, value)), size.y * 0.5)


func _gui_input(e: InputEvent) -> void:
	var held: bool = e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT
	if held or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed):
		value = lerpf(low, high, clampf(inverse_lerp(26.0, _end() - 26.0, e.position.x), 0.0, 1.0))
		if absf(value - 1.0) < 0.03:
			value = 1.0  # o meio de fabrica e facil de reencontrar
		text = "%d%%" % roundi(value * 100.0)
		queue_redraw()
		changed.emit(value)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		released.emit()


func _draw() -> void:
	var key := str(_tick % 3, size, color, low, high, value)
	if not _sketches.has(key):
		if _sketches.size() > 30:
			_sketches.clear()
		_sketches[key] = _sketch()
	draw_mesh(_sketches[key], null)
	_text(text, Vector2(_end() + 14.0, size.y * 0.5), font_size, Kit.CREAM)


func _sketch() -> ArrayMesh:
	_begin()
	var rng := _rng(int(size.x))
	var y := size.y * 0.5
	var at := _knob()
	_line(Vector2(8, y), Vector2(_end() - 8.0, y), Color(color, 0.45), 3.0, rng, 3.0)
	_line(Vector2(8, y), at, color, 5.0, rng, 3.0)
	var rest := lerpf(26.0, _end() - 26.0, inverse_lerp(low, high, 1.0))
	_line(Vector2(rest, y - 15.0), Vector2(rest, y + 15.0), Color(color, 0.7), 3.0, rng, 1.5)
	var star: PackedVector2Array = Transform2D(_tick % 3 * 0.08, at) * Shapes.star(27.0, 0.42)
	_fill(star, color)
	_stroke(Shapes.closed(star), Kit.CREAM, 3.0)
	return _finish()
