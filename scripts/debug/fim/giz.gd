extends SpellFx
## PROTOTIPO da tela de fim. O giz solto das magias, numa cor qualquer: quem usa chama begin(), risca e chama flush() a cada quadro.


func open(main: Node3D, col: Color, order := 20) -> SpellFx:
	game = main
	rig = main.rig
	fx = main.fx
	_shell.mesh = _shape
	_shell.top_level = true
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
	var m := ShaderMaterial.new()
	m.shader = CHALK
	m.render_priority = order
	m.set_shader_parameter("ink", col)
	m.set_shader_parameter("paper", Kit.VOID)
	_shell.material_override = m
	add_child(_shell)
	main.add_child(self)
	set_process(false)
	return self


func begin(time: float) -> void:
	_tick = int(time * 7.0)
	_pts.clear()
	_cols.clear()
	_uv.clear()
	_more.clear()
	_idx.clear()


func flush() -> void:
	_build()


## Coracao de raio "r" no plano xy de "xf". Cheio = contorno e riscos; vazio = so o contorno, apagado e rasurado.
func heart(xf: Transform3D, r: float, full: bool, w: float, drawn: float, salt := 0, front := 2.0) -> void:
	if drawn <= 0.0:
		return
	var rng := dice(salt * 9 + 1)
	var line := PackedVector3Array()
	var shape := Shapes.heart(r, 36)
	for i in int(36 * minf(drawn * 1.6, 1.0)) + 1:
		var p: Vector2 = shape[i % 36]
		line.append(xf * Vector3(p.x + rng.randf_range(-0.02, 0.02) * r, -p.y + rng.randf_range(-0.02, 0.02) * r, 0.0))
	ribbon(line, w, ink(0.1 if full else 0.0, 1.0 if full else 0.42), front)
	var more := clampf(drawn * 2.0 - 1.0, 0.0, 1.0)
	if full:
		for k in int(7 * more):  # riscos em diagonal, presos no contorno
			var o := (-0.72 + k * 0.24) * r
			var a := Vector2(o - 0.45 * r, -0.45 * r)
			var b := Vector2(o + 0.45 * r, 0.45 * r)
			var cut := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a * 1.8, b * 1.8]), shape)
			for piece: PackedVector2Array in cut:
				ribbon(PackedVector3Array([xf * Vector3(piece[0].x, -piece[0].y, 0), xf * Vector3(piece[-1].x, -piece[-1].y, 0)]), w * 0.9, ink(0.1), front)
	elif more > 0.0:
		ribbon(PackedVector3Array([xf * Vector3(-r * 0.9, -r * 0.7, 0), xf * Vector3(r * 0.9, r * 0.75, 0)]), w * 0.9, ink(0.0, 0.42), front)
