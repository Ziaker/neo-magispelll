class_name PaceIcon
extends Plate
## Um dos tres modos do Pace, num circulo de giz.

var glyph := 0
var strong := 1.0              ## 1 = escolhido, menos = apagado
var _unit := 1.0               ## raio / 56, a medida em que os riscos foram feitos
var _mesh: ArrayMesh
var _move: Tween
var _fade: Tween


func make(which: int, r: float) -> PaceIcon:
	glyph = which
	_unit = r / 56.0
	setup(Rect2(Vector2.ZERO, Vector2.ONE * r * 2.0), "", 30, true)
	return self


## Leva o centro dele para "to".
func move(to: Vector2, big: float, time: float) -> void:
	if _move != null:
		_move.kill()
	if time <= 0.0:
		position = to - size * 0.5
		scale = Vector2.ONE * big
		return
	_move = create_tween().set_parallel().set_trans(Tween.TRANS_BACK if big < 1.0 and big > 0.5 else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_move.tween_property(self, "position", to - size * 0.5, time)
	_move.tween_property(self, "scale", Vector2.ONE * big, time)


func fade(to: float, time: float) -> void:
	if _fade != null:
		_fade.kill()
	if time <= 0.0:
		strong = to
		queue_redraw()
		return
	_fade = create_tween()
	_fade.tween_method(func(v: float):
		strong = v
		queue_redraw(), strong, to, time)


## Quem o move e o leque: o toque nao o faz pular.
func press() -> void:
	pressed.emit()


func _has_point(p: Vector2) -> bool:
	return p.distance_to(size * 0.5) <= size.x * 0.5


func _draw() -> void:
	var c := size * 0.5
	var rng := _rng(int(size.x) + glyph * 31)
	draw_circle(c, 56.0 * _unit, Kit.VOID)
	_begin()
	for turn in 2:
		var loop := PackedVector2Array()
		for i in 25:
			loop.append(c + Vector2.from_angle(TAU * i / 24.0 + turn * 2.1) * (53.0 * _unit + rng.randf_range(-1.6, 1.6)))
		_stroke(loop, Color(color, lerpf(0.55, 1.0, strong)), 3.4)
	for line: PackedVector2Array in _strokes():
		for i in line.size():
			line[i] = c + line[i] * _unit + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
		_stroke(line, Color(Kit.CREAM, lerpf(0.58, 1.0, strong)), 3.6)
	_mesh = _finish()  # guardada: o desenho so a le no fim do quadro
	draw_mesh(_mesh, null)


func _strokes() -> Array:
	match glyph:
		Pace.WAIT:  # duas barras
			return _bar(-19, -23, 13, 46) + _bar(6, -23, 13, 46)
		Pace.SKIP:  # duas setas e uma barra
			var arrows := [PackedVector2Array([Vector2(27, -21), Vector2(27, 21)])]
			for x: float in [-29.0, -4.0]:
				arrows.append(PackedVector2Array([Vector2(x, -20), Vector2(x + 23, 0), Vector2(x, 20), Vector2(x, -20)]))
				arrows.append(PackedVector2Array([Vector2(x + 5, -11), Vector2(x + 5, 11), Vector2(x + 11, 6), Vector2(x + 11, -6)]))
			return arrows
	# tres slots, com uma seta para o do meio
	var out := _bar(-11, -26, 22, 32)
	for x: float in [-37.0, 17.0]:
		out.append(PackedVector2Array([Vector2(x, -10), Vector2(x + 20, -10), Vector2(x + 20, 18), Vector2(x, 18), Vector2(x, -10)]))
	out.append(PackedVector2Array([Vector2(-9, 26), Vector2(0, 15), Vector2(9, 26)]))
	out.append(PackedVector2Array([Vector2(0, 16), Vector2(0, 37)]))
	return out


## Retangulo riscado por dentro.
static func _bar(x: float, y: float, w: float, h: float) -> Array:
	var zig := PackedVector2Array()
	var k := y + 5.0
	while k < y + h - 8.0:
		zig.append(Vector2(x + 3, k + 5))
		zig.append(Vector2(x + w - 3, k))
		k += 6.5
	return [PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), Vector2(x, y)]), zig]
