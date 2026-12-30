class_name PauseSign
extends Control
## Um desenho da pausa, riscado a giz: a palavra, o sinal dela e a moldura. Tem relogio proprio, porque a partida esta parada.

const CHALK := preload("res://shaders/pausa_giz.gdshader")
enum { GO, SETUP, AGAIN, LEAVE, RULES, WHO, CRACK }

var kind := GO
var text := ""
var fs := 120
var ink := Kit.CREAM
var edge := Kit.CREAM
var tall := false             ## o sinal em cima da palavra, em vez de ao lado
var hit := 0.0                ## 1 = acabou de ser tocado
var asking := false           ## a palavra e uma pergunta: ela fica acesa ate a resposta
var _tick := -1


func make(what: int, word: String, area: Rect2, letters: int, upright := false) -> PauseSign:
	kind = what
	text = word
	position = area.position
	size = area.size
	fs = letters
	tall = upright
	edge = Kit.ACCENT[0]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = CHALK
	return self


func live(now: float) -> void:
	material.set_shader_parameter("now", now)
	if int(now * 7.0) != _tick or hit > 0.0:
		_tick = int(now * 7.0)
		queue_redraw()


func _draw() -> void:
	if kind == CRACK:
		_crack()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _tick % 3 + kind * 7
	var lit := maxf(hit, 0.35 if asking else 0.0)
	var c := PackedVector2Array([Vector2(14, 14), Vector2(size.x - 14, 14), size - Vector2(14, 14), Vector2(14, size.y - 14)])
	_fill(c, Color(edge, 0.20 + 0.60 * lit), 34.0 - 14.0 * lit, 5.0)
	for p in 2:
		for i in 4:
			_rough(c[i], c[(i + 1) % 4], edge.lerp(Color.WHITE, lit * 0.7), 6.0, rng)
	var said := Lang.say(text)
	var r := minf(size.x * 0.25, size.y * 0.22) if tall else size.y * 0.27
	var gap := r * 0.75
	var room := size.x - 84.0 - (0.0 if tall else 2.0 * r + gap)
	var px := int(fs * minf(1.0, room / _wide(said, fs)))   # palavra ou fonte mais larga encolhe ate caber
	var w := _wide(said, px)
	var up := (Kit.FONT.get_ascent(px) - Kit.FONT.get_descent(px)) * 0.5
	var at := Vector2(size.x * 0.5 - w * 0.5, size.y * 0.76 + up)
	if tall:
		_sign(Vector2(size.x * 0.5, size.y * 0.36), r)
	else:
		var left := (size.x - w - gap - 2.0 * r) * 0.5
		_sign(Vector2(left + r, size.y * 0.5), r)
		at = Vector2(left + 2.0 * r + gap, size.y * 0.5 + up)
	draw_string_outline(Kit.FONT, at, said, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * 0.20), Kit.VOID)  # a hachura nao encosta na letra
	draw_string_outline(Kit.FONT, at, said, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * 0.03), ink)
	draw_string(Kit.FONT, at, said, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _wide(said: String, px: int) -> float:
	return Kit.FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _rough(a: Vector2, b: Vector2, col: Color, w: float, rng: RandomNumberGenerator) -> void:
	var line := PackedVector2Array()
	var n := maxi(2, int(a.distance_to(b) / 60.0))
	for i in n + 1:
		line.append(a.lerp(b, float(i) / n) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)))
	draw_polyline(line, col, w, true)


## Hachura cortada na forma.
func _fill(poly: PackedVector2Array, col: Color, gap: float, w: float) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var x := box.position.x - box.size.y
	while x < box.end.x:
		for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, box.end.y), Vector2(x + box.size.y, box.position.y)]), poly):
			if part.size() > 1:
				draw_polyline(part, col, w, true)
		x += gap


func _sign(c: Vector2, r: float) -> void:
	var w := r * 0.13
	match kind:
		GO:
			var tri := PackedVector2Array([c + Vector2(-0.62, -0.86) * r, c + Vector2(0.92, 0) * r, c + Vector2(-0.62, 0.86) * r])
			draw_colored_polygon(tri, Kit.VOID)
			_fill(tri, ink, r * 0.21, w * 0.6)
			draw_polyline(tri + PackedVector2Array([tri[0], tri[1]]), ink, w, true)
		SETUP:                       # a engrenagem
			draw_circle(c, r * 1.05, Kit.VOID)
			var cog := PackedVector2Array()
			for i in 8:
				for k: Array in [[-0.30, 0.68], [-0.19, 0.98], [0.19, 0.98], [0.30, 0.68]]:
					cog.append(c + Vector2.from_angle(TAU * i / 8.0 + float(k[0])) * r * float(k[1]))
			_fill(cog, ink, r * 0.21, w * 0.5)
			draw_polyline(cog + PackedVector2Array([cog[0], cog[1]]), ink, w, true)
			draw_circle(c, r * 0.30, Kit.VOID)
			draw_arc(c, r * 0.30, 0.0, TAU, 25, ink, w, true)
		AGAIN:
			draw_circle(c, r * 1.05, Kit.VOID)
			var line := PackedVector2Array()
			for i in 33:
				line.append(c + Vector2.from_angle(-0.95 + i / 32.0 * 5.15) * r * (0.80 + 0.02 * sin(i * 1.3)))
			draw_polyline(line, ink, w, true)
			var tip := line[0]  # a seta fecha a volta
			var back := Vector2.from_angle(-0.95 - PI * 0.5)
			var out := Vector2.from_angle(-0.95)
			var head := PackedVector2Array([tip + back * r * 0.52, tip + out * r * 0.36, tip - out * r * 0.36])
			draw_colored_polygon(head, ink)
		LEAVE:                       # a porta aberta e a seta que sai por ela
			var door := PackedVector2Array([c + Vector2(0.10, -0.52) * r, c + Vector2(0.10, -0.90) * r, c + Vector2(-0.80, -0.88) * r, c + Vector2(-0.78, 0.90) * r,
					c + Vector2(0.10, 0.88) * r, c + Vector2(0.10, 0.52) * r])
			var shaft := PackedVector2Array([c + Vector2(-0.38, 0) * r, c + Vector2(0.90, 0.02) * r])
			var head := PackedVector2Array([c + Vector2(0.50, -0.40) * r, c + Vector2(0.95, 0.02) * r, c + Vector2(0.50, 0.42) * r])
			draw_colored_polygon(door, Kit.VOID)
			for line: PackedVector2Array in [door, shaft, head]:   # a hachura nao encosta no sinal
				draw_polyline(line, Kit.VOID, w * 3.2, true)
			draw_colored_polygon(PackedVector2Array([head[0], head[1], head[2], c + Vector2(0.10, 0.42) * r, c + Vector2(0.10, -0.40) * r]), Kit.VOID)
			for line: PackedVector2Array in [door, shaft, head]:
				draw_polyline(line, ink, w, true)
		RULES:                       # o livro aberto
			var leaf := func(side: float) -> PackedVector2Array:
				var out := PackedVector2Array()
				for p: Vector2 in [Vector2(0, -0.55), Vector2(0.45, -0.80), Vector2(1.10, -0.68), Vector2(1.10, 0.62), Vector2(0.45, 0.52), Vector2(0, 0.80)]:
					out.append(c + Vector2(p.x * side, p.y) * r)
				return out
			for side: float in [-1.0, 1.0]:
				var one: PackedVector2Array = leaf.call(side)
				draw_colored_polygon(one, Kit.VOID)
				draw_polyline(one + PackedVector2Array([one[0], one[1]]), ink, w, true)
				for k in 3:
					draw_polyline(PackedVector2Array([c + Vector2(side * 0.28, -0.24 + k * 0.28) * r, c + Vector2(side * 0.86, -0.36 + k * 0.28) * r]), ink, w * 0.6, true)
		WHO:                         # tres cartas em leque, com alguem na do meio
			for k: float in [-1.0, 1.0, 0.0]:
				var turn := Transform2D(k * 0.30, c + Vector2(k * 0.72, 0.10 * absf(k)) * r)
				var card := turn * PackedVector2Array([Vector2(-0.50, -0.86) * r, Vector2(0.50, -0.86) * r, Vector2(0.50, 0.86) * r, Vector2(-0.50, 0.86) * r])
				draw_colored_polygon(card, Kit.VOID)
				draw_polyline(card + PackedVector2Array([card[0], card[1]]), ink, w, true)
			draw_arc(c + Vector2(0, -0.26) * r, r * 0.20, 0.0, TAU, 17, ink, w * 0.8, true)
			draw_arc(c + Vector2(0, 0.48) * r, r * 0.32, -PI, 0.0, 13, ink, w * 0.8, true)


## A marca que a barra deixa no chao: rachaduras curtas que saem do pe dela.
func _crack() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var c := size * 0.5
	for i in 13:
		var dir := Vector2.from_angle(TAU * i / 13.0 + rng.randf_range(-0.12, 0.12))
		var line := PackedVector2Array()
		var from := rng.randf_range(0.50, 0.58)
		var far := rng.randf_range(0.66, 0.80)
		for k in 5:
			line.append(c + dir.rotated(rng.randf_range(-0.07, 0.07)) * c * lerpf(from, far, k / 4.0))
		draw_polyline(line, ink, 9.0, true)
