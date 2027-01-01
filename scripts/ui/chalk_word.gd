class_name ChalkWord
extends MeshInstance3D
## Uma palavra a giz no mundo, com o meio na origem.

const FS := 128

var mat := Kit.material("letra")
var wide := 0.0


## "em" e a altura da fonte no mundo; a palavra encolhe para caber em "room".
func make(text: String, em: float, ink: Color, font: Font, room := INF, thick := 0.0) -> ChalkWord:
	var shape := TextMesh.new()
	shape.text = text
	shape.font = font
	shape.font_size = FS
	shape.depth = 0.0
	shape.curve_step = 2.0
	shape.pixel_size = em / FS
	shape.width = 4000.0
	shape.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if shape.get_aabb().size.x > room:
		em *= room / shape.get_aabb().size.x
		shape.pixel_size = em / FS
	mesh = shape
	if thick > 0.0:  # o risco engrossa: a mesma palavra repassada em volta
		mesh = _repassed(shape, thick * em)
	var box := mesh.get_aabb()
	wide = box.size.x
	for p: Array in [["ink", ink], ["em", em], ["box", Vector4(box.position.x, box.end.y, box.size.x, box.size.y)], ["drawn", 0.0]]:
		mat.set_shader_parameter(p[0], p[1])
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	return self


static func _repassed(shape: TextMesh, off: float) -> ArrayMesh:
	var one := shape.surface_get_arrays(0)
	var at := PackedVector3Array()
	var order := PackedInt32Array()
	for i in 6:
		var way := Vector2.from_angle(TAU * i / 6.0) * off
		var first := at.size()
		at.append_array(Transform3D(Basis(), Vector3(way.x, way.y, 0.0)) * (one[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for v: int in one[Mesh.ARRAY_INDEX]:
			order.append(first + v)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = at
	data[Mesh.ARRAY_INDEX] = order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return out


func param(name: String, v: Variant) -> void:
	mat.set_shader_parameter(name, v)


func draw_to(v: float) -> void:
	visible = v > 0.0
	param("drawn", clampf(v, 0.0, 1.0))
