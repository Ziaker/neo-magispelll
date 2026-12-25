class_name Bolt
extends Node3D
## Missil magico: um nucleo de luz e a cauda que ele deixa pelo caminho que fez.

var size := 0.3
var life := 0.26               ## segundos que cada ponto da cauda dura
var _head := MeshInstance3D.new()
var _tail := MeshInstance3D.new()
var _pts: Array[Vector3] = []
var _ages: Array[float] = []
var _open := true


func setup(who: int, big: float, lasts: float, seed_: float) -> Bolt:
	size = big
	life = lasts
	top_level = true
	_head.mesh = QuadMesh.new()
	_head.mesh.size = Vector2.ONE * 2.0
	_head.material_override = Kit.material("orbe", {"ink": Kit.ACCENT[who], "seed": seed_})
	_head.visible = false
	_tail.mesh = ImmediateMesh.new()
	_tail.material_override = Kit.material("cauda", {"ink": Kit.ACCENT[who], "seed": seed_})
	for m: MeshInstance3D in [_tail, _head]:
		m.top_level = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	return self


func go(p: Vector3, big := 1.0) -> void:
	_head.visible = big > 0.01
	var eye := get_viewport().get_camera_3d().global_basis.orthonormalized()
	_head.global_transform = Transform3D(eye.scaled(Vector3.ONE * maxf(size * big, 0.001)), p)
	_pts.append(p)
	_ages.append(0.0)


## O nucleo some; a cauda se apaga sozinha.
func finish() -> void:
	_open = false
	_head.visible = false


func _process(delta: float) -> void:
	for i in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > life:
		_ages.remove_at(0)
		_pts.remove_at(0)
	_draw_tail()
	if _pts.size() < 2 and not _open:
		queue_free()


func _draw_tail() -> void:
	var m: ImmediateMesh = _tail.mesh
	m.clear_surfaces()
	var n := _pts.size()
	if n < 3:
		return
	var total := 0.0
	for i in range(1, n):
		total += _pts[i].distance_to(_pts[i - 1])
	if total < size * 0.8:
		return
	var eye := get_viewport().get_camera_3d().global_position
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var run := 0.0
	for i in range(n - 1, -1, -1):
		if i < n - 1:
			run += _pts[i].distance_to(_pts[i + 1])
		var d := _pts[mini(i + 1, n - 1)] - _pts[maxi(i - 1, 0)]
		var w := d.cross(eye - _pts[i]).normalized() * size * 1.05
		for s: float in [-1.0, 1.0]:
			m.surface_set_color(Color(clampf(run / 24.0, 0.0, 1.0), 0, 0))
			m.surface_set_uv(Vector2(maxf(_ages[i] / life, run / maxf(total, 0.01)), s))
			m.surface_add_vertex(_pts[i] + w * s)
	m.surface_end()
