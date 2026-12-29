class_name JournalSheet
extends Control
## As linhas do registro, riscadas a giz e cortadas na largura da folha. So desenha o que esta a vista.

const PAD := 26.0

var fs := 50
var scroll := 0.0
var tall := 0.0                   ## altura de tudo
var _rows: Array[Dictionary] = []
var _tick := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func fill(lines: Array) -> void:
	_rows.clear()
	tall = PAD
	var turn := -1
	for l: Dictionary in lines:
		if int(l.turn) != turn:
			turn = int(l.turn)
			_rows.append({"y": tall, "h": fs * 1.9, "turn": turn})
			tall += fs * 1.9
		var wide := size.x - 2.0 * PAD - 46.0
		var box := Kit.FONT.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, wide, fs)
		var high := box.y + 22.0
		_rows.append({"y": tall, "h": high, "wide": wide, "line": l})
		tall += high + 8.0
	if lines.is_empty():
		_rows.append({"y": tall + 60.0, "h": fs * 1.5, "none": true})
		tall += 200.0
	tall += PAD
	queue_redraw()


func last() -> float:
	return maxf(0.0, tall - size.y)


func live(now: float) -> void:
	if int(now * 7.0) != _tick:
		_tick = int(now * 7.0)
		queue_redraw()


func _draw() -> void:
	var up := Kit.FONT.get_ascent(fs)
	var rng := RandomNumberGenerator.new()
	for i in _rows.size():
		var r := _rows[i]
		var y: float = r.y - scroll
		if y > size.y or y + r.h < 0.0:
			continue
		rng.seed = _tick % 3 + i * 7
		if r.has("none"):
			draw_string(Kit.FONT, Vector2(0, y + up), Lang.say("Nada com esses filtros"), HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(Kit.CREAM, 0.7))
			continue
		if r.has("turn"):
			var t := Lang.say("Turno %d") % r.turn
			var big := int(fs * 1.25)
			var w := Kit.FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
			var x := PAD
			draw_string(Kit.FONT, Vector2(x, y + r.h * 0.72), t, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Kit.CREAM)
			_rough(Vector2(x + w + 24.0, y + r.h * 0.55), Vector2(size.x - PAD, y + r.h * 0.55), Color(Kit.CREAM, 0.55), rng)
			continue
		var side: int = r.line.side
		var ink: Color = Kit.CREAM if side < 0 else Kit.ACCENT[side]
		if side >= 0:
			_rough(Vector2(PAD + 10.0, y + 12.0), Vector2(PAD + 10.0, y + r.h - 6.0), ink, rng, 9.0)
		draw_multiline_string(Kit.FONT, Vector2(PAD + 46.0, y + 10.0 + up), r.line.text, HORIZONTAL_ALIGNMENT_LEFT, r.wide, fs, -1, ink.lerp(Color.WHITE, 0.25) if side >= 0 else Color(ink, 0.72))


func _rough(a: Vector2, b: Vector2, col: Color, rng: RandomNumberGenerator, w := 4.0) -> void:
	var line := PackedVector2Array()
	var n := maxi(2, int(a.distance_to(b) / 60.0))
	for i in n + 1:
		line.append(a.lerp(b, float(i) / n) + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5)))
	draw_polyline(line, col, w, true)
