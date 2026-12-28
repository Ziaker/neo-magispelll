extends Node3D
## Uma palavra a giz deitada na mesa. Trocar o texto apaga a velha em graos e escreve a nova.
## O lugar e o tamanho sao dados em pixels da tela de 1080 x 1920.

const SHADER := preload("res://scripts/debug/regras/escrita.gdshader")
const EM := 96                   ## tamanho da fonte na malha

var text := ""
var fs := 60.0                   ## altura da letra, em pixels
var room := INF                  ## a letra encolhe para caber nesta largura
var align := 0                   ## -1 = comeca no ponto dado, 0 = centrada nele, 1 = termina nele
var ink := Kit.CREAM
var under := false               ## sublinhada: pode ser tocada
var tela: Node3D
var _now: Array[MeshInstance3D] = []


func setup(screen: Node3D, at: Vector2, size: float, col := Kit.CREAM, how := 0, wide := INF) -> Node3D:
	tela = screen
	fs = size
	ink = col
	align = how
	room = wide
	screen.add_child(self)
	put(at)
	return self


static func measure(t: String, size: float) -> float:
	var wide := 0.0
	for line in t.split("\n"):
		wide = maxf(wide, Kit.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, EM).x)
	return wide * size / EM


func width() -> float:
	return minf(measure(text, fs), room)


func put(at: Vector2) -> void:
	var u: float = tela.unit(at)
	var here: Vector3 = tela.floor_at(at)
	# Deitada longe, a letra se achataria: ela e escrita mais comprida, como a pintada no asfalto.
	var flat: float = (tela.px(here).y - tela.px(here + Vector3.FORWARD * u * 10.0).y) / 10.0
	global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3(u, u * lerpf(1.0, 1.0 / flat, 0.8), u)), here + Vector3.UP * 0.012)


func write(t: String, col := ink, time := 0.30, delay := 0.0) -> void:
	if t == text and col == ink and (t == "" or not _now.is_empty()):
		return
	var same := t == text and not _now.is_empty()
	text = t
	ink = col
	if same:
		for m in _now:
			m.material_override.set_shader_parameter("ink", col)
		return
	var wait := delay
	if not _now.is_empty():
		wait += 0.08
	wipe()
	if t == "":
		return
	var shape := TextMesh.new()
	shape.text = t
	shape.font = Kit.FONT
	shape.font_size = EM
	shape.pixel_size = 1.0
	shape.depth = 0.0
	shape.curve_step = 1.5
	shape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shape.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var full := measure(t, fs)
	var k := fs / EM * minf(1.0, room / maxf(full, 1.0))
	var shift := -align * minf(full, room) * 0.5
	_now.append(_piece(shape, Vector3(shift, 0, 0), k, time, wait))
	if under:
		_now.append(_piece(_line(minf(full, room)), Vector3(shift, -fs * 0.52, 0), 1.0, time, wait + 0.10))


func _piece(shape: Mesh, at: Vector3, k: float, time: float, wait: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := shape.get_aabb()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("ink", ink)
	mat.set_shader_parameter("box", Vector4(box.position.x, box.position.y, box.size.x, maxf(box.size.y, EM * 0.5)))
	mat.set_shader_parameter("drawn", 0.0)
	m.material_override = mat
	m.position = at
	m.scale = Vector3.ONE * k
	add_child(m)
	m.create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("drawn", v), 0.0, 1.0, time).set_delay(wait)
	return m


## Risco duplo debaixo da palavra.
func _line(wide: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(wide)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lap in 2:
		var pts := []
		var steps := maxi(4, int(wide / 34.0))
		for i in steps + 1:
			pts.append(Vector2(lerpf(-wide * 0.5 - 6.0 + lap * 14.0, wide * 0.5 + 6.0 - lap * 22.0, float(i) / steps), -lap * 9.0 + rng.randf_range(-2.2, 2.2)))
		for i in steps:
			var h := rng.randf_range(2.2, 3.4)
			for v: Vector2 in [pts[i] + Vector2(0, h), pts[i + 1] + Vector2(0, h), pts[i + 1] - Vector2(0, h), pts[i] + Vector2(0, h), pts[i + 1] - Vector2(0, h), pts[i] - Vector2(0, h)]:
				st.add_vertex(Vector3(v.x, v.y, 0))
	return st.commit()


func wipe(time := 0.18) -> void:
	for m in _now:
		var mat: ShaderMaterial = m.material_override
		var tw := m.create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("gone", v), 0.0, 1.0, time)
		tw.tween_callback(m.queue_free)
	_now.clear()


func shade(name: String, v: float) -> void:
	for m in _now:
		m.material_override.set_shader_parameter(name, v)


## Um tranco pequeno, em resposta ao toque.
func pop() -> void:
	for m in _now:
		var home := m.scale
		m.create_tween().tween_property(m, "scale", home, 0.30).from(home * 1.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
