class_name Ribbon
extends MeshInstance3D
## Rastro de giz: recebe pontos, afina nas duas pontas e some sozinho.

const STEP := 0.05            ## distancia minima entre dois pontos
const TIP := 0.45             ## comprimento da ponta que vai na frente

var width := 0.06
var life := 0.30
var _pts := PackedVector3Array()
var _ages := PackedFloat32Array()
var _open := true
var _shape := ImmediateMesh.new()


func _init(col: Color, w: float, seconds: float) -> void:
	width = w
	life = seconds
	top_level = true
	mesh = _shape
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = Kit.material("ribbon", {"ink": col})
	RenderingServer.frame_pre_draw.connect(_build)


func add(p: Vector3) -> void:
	if _pts.is_empty() or _pts[-1].distance_to(p) > STEP:
		_pts.append(p)
		_ages.append(0.0)
	else:
		_pts[-1] = p


## Comeca de novo do proximo ponto.
func restart() -> void:
	_pts.clear()
	_ages.clear()


## Nao recebe mais pontos: o que sobrou envelhece e a fita se apaga.
func finish() -> void:
	_open = false


func _process(delta: float) -> void:
	for i in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > life:
		_ages.remove_at(0)
		_pts.remove_at(0)
	if _pts.size() < 2 and not _open:
		queue_free()


## Roda logo antes do desenho, para a fita nao ficar um quadro atras da carta.
func _build() -> void:
	_shape.clear_surfaces()
	if _pts.size() < 2 or not is_inside_tree():
		return
	var eye := get_viewport().get_camera_3d().global_position
	var total := 0.0
	for i in range(1, _pts.size()):
		total += _pts[i].distance_to(_pts[i - 1])
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var run := 0.0
	for i in _pts.size():
		var d := _pts[mini(i + 1, _pts.size() - 1)] - _pts[maxi(i - 1, 0)]
		var n := d.cross(eye - _pts[i]).normalized()
		var left := 1.0 - _ages[i] / life
		if i > 0:
			run += _pts[i].distance_to(_pts[i - 1])
		var w := n * width * sqrt(left * clampf((total - run) / TIP, 0.0, 1.0)) * clampf(eye.distance_to(_pts[i]) / 8.0, 0.25, 1.0)
		for s in [-1.0, 1.0]:
			_shape.surface_set_color(Color(1, 1, 1, left))
			_shape.surface_set_uv(Vector2(run, s))
			_shape.surface_add_vertex(_pts[i] + w * s)
	_shape.surface_end()
