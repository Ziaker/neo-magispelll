extends MeshInstance3D
## Texto a giz no mundo da mesa. "high" = altura de um algarismo, em metros; "tall" estica o texto deitado, para a perspectiva nao o achatar.

static var _digit := 0.0

var text := ""
var high := 0.5
var wide := 9.0                ## largura maxima: texto maior encolhe
var tall := 1.0
var ink := Kit.CREAM
var goal := 1.0                ## 1 = a vista, 0 = apagado; menos = mais fraco
var size := Vector2.ZERO       ## quanto ele ocupa, em metros
var _now := 0.0
var _pop := 1.0
var _mat := ShaderMaterial.new()


func setup(height: float, most := 9.0, stretch := 1.0, front := 0.3) -> MeshInstance3D:
	high = height
	wide = most
	tall = stretch
	_mat.shader = preload("res://scripts/debug/mesa/letra.gdshader")
	_mat.set_shader_parameter("front", front)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	return self


func lay(at: Vector3) -> void:
	position = at
	quaternion = Quaternion(Vector3.RIGHT, -PI * 0.5)


static func _mesh(t: String) -> TextMesh:
	var m := TextMesh.new()
	m.text = t
	m.font = Kit.FONT
	m.font_size = 96
	m.pixel_size = 0.01
	m.depth = 0.0
	return m


func write(t: String, color: Color = ink, bounce := true) -> void:
	ink = color
	if t == text:
		return
	if _digit == 0.0:
		_digit = _mesh("8").get_aabb().size.y
	text = t
	mesh = _mesh(t)
	var box := mesh.get_aabb().size
	var k := high / _digit
	if box.x * k > wide:
		k = wide / box.x
	size = Vector2(box.x * k, k * _digit)
	_fit = k
	if bounce and _now > 0.0:
		_pop = 1.35


var _fit := 1.0


func _process(delta: float) -> void:
	_now = move_toward(_now, goal, delta / 0.22)
	_pop = move_toward(_pop, 1.0, delta * 2.2)
	visible = _now > 0.01 and text != ""
	scale = Vector3(_fit, _fit * tall, _fit) * _pop
	_mat.set_shader_parameter("shown", 1.0 if goal > 0.0 else _now)
	_mat.set_shader_parameter("ink", Color(ink.lerp(Kit.VOID, 1.0 - clampf(_now, 0.0, 1.0)), 1.0))
