class_name SettingsRow
extends Control
## Uma linha da tela de opcoes: o nome ao lado do que se toca.

signal chosen(key: String, value: Variant)

var key := ""
var kind := ""
var label := Label.new()
var plates: Array[Plate] = []
var gauge: Gauge
var toggle: Control
var on := 0.0                 ## a chave: 0 desligada, 1 ligada
var lit := false
var ink := Kit.CREAM
var _beat := -1


func make(row: Array, now: Variant, color: Color) -> SettingsRow:
	key = row[0]
	kind = row[2]
	ink = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = row[1]
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Kit.CREAM)
	add_child(label)
	match kind:
		"esc", "ir":
			for i in row[3].size():
				var p := Plate.new().setup(Rect2(), row[3][i], 44, true)
				p.color = ink
				p.rim = 20.0
				p.pressed.connect(func() -> void: chosen.emit(key, i))
				add_child(p)
				plates.append(p)
		"regua":
			gauge = Gauge.new().setup(Rect2(), "", 44, true)
			gauge.limits(0.0, 1.0)
			gauge.color = ink
			gauge.changed.connect(func(v: float) -> void: chosen.emit(key, v))
			add_child(gauge)
		"lig":
			toggle = Control.new()
			toggle.mouse_filter = Control.MOUSE_FILTER_STOP
			toggle.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
					chosen.emit(key, not lit))
			toggle.draw.connect(_switch)
			add_child(toggle)
	show_value(now)
	on = 1.0 if lit else 0.0
	return self


func show_value(v: Variant) -> void:
	match kind:
		"esc":
			for i in plates.size():
				plates[i].chosen = i == int(v)
				plates[i].queue_redraw()
		"regua":
			gauge.value = v
			gauge.text = "%d%%" % roundi(gauge.value * 100.0)
			gauge.queue_redraw()
		"lig": lit = v


func place(at: Vector2, wide: float, high: float, fs: int) -> void:
	position = at
	size = Vector2(wide, high)
	if key == "language":     # o titulo do assunto ja diz o que e: so as duas escolhas, inteiras
		label.visible = false
		for i in 2:
			plates[i].font_size = int(fs * 1.35)
			plates[i].place(Rect2(Vector2(wide * 0.5 * i, 6), Vector2(wide * 0.5 - (14.0 if i == 0 else 0.0), high - 12.0)))
		return
	var control := Rect2(wide * 0.36, 0, wide * 0.64, high)
	label.size = Vector2(wide - 270.0 if kind == "lig" else wide * 0.36 - 16.0, high)
	label.add_theme_font_override("font", Kit.FONT)
	var said := Kit.FONT.get_string_size(Lang.say(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	label.add_theme_font_size_override("font_size", floori(fs * minf(1.0, label.size.x / maxf(said, 1.0))))
	var step := control.size.x / maxf(plates.size(), 1.0)
	for i in plates.size():
		plates[i].font_size = fs
		plates[i].place(Rect2(control.position + Vector2(step * i, 6), Vector2(step - (14.0 if i < plates.size() - 1 else 0.0), high - 12.0)))
	if gauge != null:
		gauge.font_size = fs - 4
		gauge.place(control)
	if toggle != null:
		toggle.position = Vector2(wide - 250.0, 0)
		toggle.size = Vector2(250, high)


## O centro do que se toca, na tela.
func spot(i := 0) -> Vector2:
	var c: Control = plates[i] if not plates.is_empty() else gauge if gauge != null else toggle
	return c.get_global_transform() * (c.size * 0.5)


func _process(delta: float) -> void:
	if toggle == null:
		return
	var to := 1.0 if lit else 0.0
	var beat := int(Time.get_ticks_msec() * 0.007) if Engine.get_write_movie_path() == "" else Engine.get_process_frames() / 9
	if on != to or beat != _beat:
		_beat = beat
		on = move_toward(on, to, delta / 0.16)
		toggle.queue_redraw()


## A chave: um trilho riscado e uma estrela que corre; ligada, o trilho fica hachurado.
func _switch() -> void:
	draw_switch(toggle, toggle.size * 0.5, on, ink, _beat)


static func draw_switch(c: CanvasItem, mid: Vector2, on: float, ink: Color, beat: int, seen := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = beat % 3
	var half := Vector2(104, 42)
	var rail := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		var side := 1.0 if cos(a) >= 0.0 else -1.0
		rail.append(mid + Vector2(side * (half.x - half.y), 0) + Vector2.from_angle(a) * (half.y + rng.randf_range(-1.2, 1.2)))
	var col := Color(Kit.CREAM, 0.55).lerp(ink, on)
	col.a *= seen
	if on > 0.0:
		var x := mid.x - half.x - half.y * 2.0
		while x < mid.x + half.x:
			for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, mid.y + half.y), Vector2(x + half.y * 2.0, mid.y - half.y)]), rail):
				if part.size() > 1:
					c.draw_polyline(part, Color(ink, 0.6 * on * seen), 5.0, true)
			x += 17.0
	c.draw_polyline(rail, col, 5.0, true)
	var at := mid + Vector2(lerpf(-1.0, 1.0, on) * (half.x - half.y), 0)
	c.draw_circle(at, 31.0, Kit.VOID)
	var star: PackedVector2Array = Transform2D(on * PI * 0.5 + (beat % 3) * 0.06, at) * Shapes.star(33.0, 0.42)
	if on > 0.5:
		c.draw_colored_polygon(star, Color(ink, seen))
	c.draw_polyline(Shapes.closed(star), Color(Kit.CREAM, seen) if on > 0.5 else col, 4.0, true)
