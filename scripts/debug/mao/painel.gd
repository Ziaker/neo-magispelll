extends Plate
## O seu painel de sempre, com o limite ao lado da quantidade de cartas: 8/8.

var limit := 8


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.VOID, paper))
	var key := str(_tick % 3, size, color, enabled, chosen, lives, points)
	if not _sketches.has(key):
		if _sketches.size() > 30:
			_sketches.clear()
		_sketches[key] = _sketch()
	draw_mesh(_sketches[key], null)
	_text(Kit.NAMES[player], Vector2(30, size.y * 0.5), _name_size(), color)
	_text(says(), Vector2(_after_name() + 298.0, size.y * 0.5), 42, Kit.CREAM)


func says() -> String:
	return "%d/%d" % [hand, limit]


## Nome comprido encolhe mais, para o limite caber.
func _name_size() -> int:
	return floori(44.0 * minf(1.0, (size.x - 450.0) / _width(Kit.NAMES[player], 44)))
