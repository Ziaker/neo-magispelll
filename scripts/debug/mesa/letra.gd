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
var _tight := false
var box := Vector2.ZERO         ## tamanho do fundo escuro, em metros, quando ele tem de cobrir um desenho certo
var _back: MeshInstance3D      ## o giz da mesa apagado atras do texto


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


## Apaga o que esta atras, para a hachura da mesa nao atrapalhar a leitura.
func wiped() -> MeshInstance3D:
	_back = MeshInstance3D.new()
	_back.mesh = QuadMesh.new()
	_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/debug/mesa/apagado.gdshader")
	m.render_priority = -1
	_back.material_override = m
	_back.position.z = -0.002
	add_child(_back)
	return self


## Um fundo escuro justo, para o numero ser lido por cima do desenho de uma carta.
func halo() -> void:
	wiped()
	_back.material_override.set_shader_parameter("front", 1.38)
	_tight = true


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
	if _back != null:
		var full := mesh.get_aabb()
		_back.mesh.size = Vector2(full.size.x + (0.30 if _tight else 0.45), _digit * (1.45 if _tight else 1.75))
		_back.position = Vector3(full.get_center().x, full.get_center().y if _tight else _digit * 0.45, -0.002)
		_back.material_override.set_shader_parameter("quad", _back.mesh.size)
	if bounce and _now > 0.0:
		_pop = 1.35


var _fit := 1.0


func _process(delta: float) -> void:
	_now = move_toward(_now, goal, delta / 0.22)
	_pop = move_toward(_pop, 1.0, delta * 2.2)
	visible = _now > 0.01 and text != ""
	scale = Vector3(_fit, _fit * tall, _fit) * _pop
	if _back != null:
		_back.material_override.set_shader_parameter("shown", _now)
	if _back != null and box != Vector2.ZERO:
		_back.mesh.size = box / Vector2(_fit, _fit * tall)
		_back.position = Vector3(0, 0, -0.002)
		_back.material_override.set_shader_parameter("crisp", 1.0)
		_back.material_override.set_shader_parameter("quad", _back.mesh.size)
	_mat.set_shader_parameter("shown", 1.0 if goal > 0.0 else _now)
	_mat.set_shader_parameter("ink", Color(ink.lerp(Kit.VOID, 1.0 - clampf(_now, 0.0, 1.0)), 1.0))
