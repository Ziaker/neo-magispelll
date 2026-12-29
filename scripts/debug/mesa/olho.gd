extends PaceIcon
## O botao que mostra as suas cartas: um olho num circulo de giz, igual ao do ritmo do combate. Aberto = as cartas estao a mostra.

var awake := false


func _strokes() -> Array:
	var out := []
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 13:
		var x := lerpf(-36.0, 36.0, i / 12.0)
		var y := 21.0 * (1.0 - pow(x / 36.0, 2.0))
		top.append(Vector2(x, -y if awake else y * 0.55))
		low.append(Vector2(x, y))
	if awake:
		var ring := PackedVector2Array()
		for i in 17:
			ring.append(Vector2.from_angle(TAU * i / 16.0) * 12.0)
		out = [top, low, ring, PackedVector2Array([Vector2(-4, 3), Vector2(4, -4)])]
	else:
		out = [top]
		for x: float in [-24.0, -8.5, 8.5, 24.0]:  # as pestanas
			var y := 21.0 * 0.55 * (1.0 - pow(x / 36.0, 2.0))
			out.append(PackedVector2Array([Vector2(x, y + 3.0), Vector2(x * 1.28, y + 16.0)]))
	return out


## A area de toque passa um pouco do circulo.
func _has_point(p: Vector2) -> bool:
	return p.distance_to(size * 0.5) <= size.x * 0.5 + 16.0


func press() -> void:
	pop()
	pressed.emit()
