class_name Plate
extends Control
## Placa riscada da interface: botao, aviso ou painel de jogador.
##
## Os riscos viram uma malha so por placa, guardada enquanto nada muda. Desenhados um a um seriam
## centenas de chamadas por quadro, mais que o jogo inteiro.

signal pressed

const SOFT := 1.2              ## borda esfumada dos tracos, em pixels

var text := ""
var font_size := 40
var rim := 44.0                ## folga do texto, somados os dois lados
var color: Color = Kit.ACCENT[0]
var enabled := true
var button := false
var paper := 0.92              ## quanto o fundo tapa o que esta atras
var chosen := true             ## numa fila de opcoes, so a escolhida fica preenchida
var player := -1               ## 0/1: vira painel com vidas, pontos e mao
var lives := 3
var points := 0
var hand := 8
var limit := 0                  ## o limite de cartas, ao lado delas: 8/8. 0 = so a quantidade
var _acc := 0.0
var _tick := 0
var _sketches := {}            ## malhas prontas: os 3 tremores de cada estado
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func setup(rect: Rect2, t := "", fs := 40, is_button := false) -> Plate:
	text = t
	font_size = fs
	button = is_button
	mouse_filter = Control.MOUSE_FILTER_STOP if button else Control.MOUSE_FILTER_IGNORE
	place(rect)
	return self


func place(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	pivot_offset = rect.size * 0.5


func _process(delta: float) -> void:
	_acc += delta
	if int(_acc * 7.0) != _tick:
		_tick = int(_acc * 7.0)
		if modulate.a > 0.0:
			queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if button and enabled and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		press()
		accept_event()


func press() -> void:
	pop()
	pressed.emit()


func pop(k := 0.90) -> void:
	scale = Vector2.ONE * k
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.VOID, paper))
	var key := str(_tick % 3, size, color, enabled, chosen, lives, points)
	if not _sketches.has(key):
		if _sketches.size() > 30:
			_sketches.clear()
		_sketches[key] = _sketch()
	draw_mesh(_sketches[key], null)
	if player < 0:
		# Texto mais largo que a placa encolhe ate caber.
		var said := Lang.say(text)
		var fs := int(font_size * minf(1.0, (size.x - rim) / maxf(_width(said, font_size), 1.0)))
		_text(said, size * 0.5 - Vector2(_width(said, fs) * 0.5, 0), fs, Color(Kit.CREAM, 1.0 if enabled and chosen else 0.45 if not enabled else 0.70))
	else:
		_text(Lang.say(Kit.NAMES[player]), Vector2(30, size.y * 0.5), _name_size(), color)
		_text(count(), Vector2(_after_name() + 298.0, size.y * 0.5), 42 if limit > 0 else 38, Kit.CREAM)


func count() -> String:
	return "%d/%d" % [hand, limit] if limit > 0 else str(hand)


## Risca tudo de novo no proximo quadro.
func redo() -> void:
	_sketches.clear()
	queue_redraw()


func _width(s: String, fs: int) -> float:
	return Kit.FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _text(s: String, pos: Vector2, fs: int, col: Color) -> void:
	draw_string(Kit.FONT, pos + Vector2(0, (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Onde comecam os coracoes, logo depois do nome.
func _after_name() -> float:
	return 56.0 + _width(Lang.say(Kit.NAMES[player]), _name_size())


## Nome comprido encolhe, para o numero de cartas nao sair da placa.
func _name_size() -> int:
	return floori(44.0 * minf(1.0, (size.x - (450.0 if limit > 0 else 390.0)) / _width(Lang.say(Kit.NAMES[player]), 44)))


# ---------------------------------------------------------------------- riscos

func _begin() -> void:
	_pts.clear()
	_cols.clear()
	_idx.clear()


func _sketch() -> ArrayMesh:
	_begin()
	var edge := color if enabled and chosen else color.darkened(0.55)
	var rng := _rng(int(size.x))
	var pts := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y), Vector2.ZERO]
	for p in 2:
		for i in 4:
			_line(pts[i], pts[i + 1], edge, 3.5, rng, 4.0)
	if button and enabled and chosen:
		var x := -size.y
		while x < size.x:
			var a := Vector2(maxf(x, 0.0), size.y + minf(x, 0.0))
			var b := Vector2(minf(x + size.y, size.x), maxf(x + size.y - size.x, 0.0))
			_line(a, b, Color(edge, 0.30), 2.5, rng, 2.0)
			x += 20.0
	if player >= 0:
		var x := _after_name()
		for i in 3:
			_heart(Vector2(x + 20.0 + i * 50.0, size.y * 0.5), 21.0, i < lives, i)
		for i in 2:
			_pip(Vector2(x + 177.0 + i * 38.0, size.y * 0.5), i < points)
		_fan(Vector2(x + 270.0, size.y * 0.5 + 2.0))
	return _finish()


func _finish() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _pts
	data[Mesh.ARRAY_COLOR] = _cols
	data[Mesh.ARRAY_INDEX] = _idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh


func _rng(salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = _tick % 3 + salt
	return rng


## Linha quebrada, com as bordas esfumadas.
func _stroke(line: PackedVector2Array, col: Color, w: float) -> void:
	var clear := Color(col, 0.0)
	for i in line.size() - 1:
		var n := (line[i + 1] - line[i]).normalized().orthogonal()
		var first := _pts.size()
		for p: Vector2 in [line[i], line[i + 1]]:
			for d: float in [-w * 0.5 - SOFT, -w * 0.5, w * 0.5, w * 0.5 + SOFT]:
				_pts.append(p + n * d)
		_cols.append_array([clear, col, col, clear, clear, col, col, clear])
		for k in 3:
			for v in [0, 4, 1, 1, 4, 5]:
				_idx.append(first + k + v)


func _fill(poly: PackedVector2Array, col: Color) -> void:
	var first := _pts.size()
	_pts.append_array(poly)
	for p in poly:
		_cols.append(col)
	for v in Geometry2D.triangulate_polygon(poly):
		_idx.append(first + v)


func _line(a: Vector2, b: Vector2, col: Color, w: float, rng: RandomNumberGenerator, j: float) -> void:
	var n := maxi(2, int(a.distance_to(b) / 45.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(a.lerp(b, float(i) / n) + Vector2(rng.randf_range(-j, j), rng.randf_range(-j, j)))
	_stroke(pts, col, w)


func _heart(c: Vector2, r: float, full: bool, i: int) -> void:
	var rng := _rng(i * 9)
	var line := Shapes.closed(Shapes.heart(r))
	for k in line.size():
		line[k] += c + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
	_stroke(line, color if full else Color(color, 0.5), 3.0)
	for k in 6 if full else 5:
		if full:
			var o := -r + 4 + k * r * 0.36
			_stroke([c + Vector2(o * 0.75 - 6, 7), c + Vector2(o * 0.75 + 8, -9)], color, 3.0)
		else:
			# Vida perdida: rasurada na cor de quem tirou.
			_line(c + Vector2(-r, -r + k * 9), c + Vector2(r, -r + k * 9 + 8), Kit.ACCENT[1 - player], 3.0, rng, 3.0)


## Ponto da disputa.
func _pip(c: Vector2, full: bool) -> void:
	var poly: PackedVector2Array = Transform2D(0.0, c) * Shapes.star(17.0, 0.38)
	if full:
		_fill(poly, color)
	_stroke(Shapes.closed(poly), color if full else Color(color, 0.6), 3.0)


## Cartas na mao: duas cartas em leque, a da frente com a estrela do verso.
func _fan(c: Vector2) -> void:
	var xf := Transform2D()
	for turn: float in [-0.24, 0.16]:
		xf = Transform2D(turn, c + Vector2(turn * 26.0, 0))
		var card: PackedVector2Array = xf * PackedVector2Array([Vector2(-12, -18), Vector2(12, -18), Vector2(12, 18), Vector2(-12, 18)])
		_fill(card, Kit.VOID)
		_stroke(Shapes.closed(card), color, 3.0)
	_stroke(Shapes.closed(xf * Shapes.star(9.0, 0.34)), color, 2.5)
