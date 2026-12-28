extends "res://scripts/debug/regras/tela.gd"
## Opcao 3, Tambores: cada regra e um tambor encaixado na mesa, que se gira com o dedo.
## Tocar na metade de cima ou de baixo anda um valor; arrastar corre varios.

const DRUM := preload("res://scripts/debug/regras/tambor.gdshader")
const MID := [Vector2(285, 580), Vector2(795, 580), Vector2(285, 1320), Vector2(795, 1320)]  ## centro da face da frente
const WIDE := 400.0              ## largura do tambor
const FACE := 172.0              ## e altura da face, em pixels
const PULL := 107.0              ## quanto o dedo corre para andar um valor
const STEP := PI / 4.0

class Reel:
	var node := Node3D.new()
	var mat := ShaderMaterial.new()
	var words: Array[MeshInstance3D] = []
	var turn := 0.0
	var tilt := 0.0              ## para onde aponta a face da frente
	var spin: Tween
	var ticks := 0

var drums: Array[Reel] = []
var _names: Array[Node3D] = []
var _tells: Array[Node3D] = []
var _held := -1
var _from := Vector2.ZERO
var _was := 0.0
var _moved := false


func build() -> void:
	look(62.0, 0.31)
	table(225, 1735, 530, Kit.PRIMARY[0])
	for r in 4:
		_names.append(Escrita.new().setup(self, MID[r] + Vector2(0, -276 if r < MONSTER else -300), 58, Kit.CREAM, 0, 470))
		_tells.append(Escrita.new().setup(self, MID[r] + Vector2(0, 286), 50, Kit.CREAM, 0, 480))
		drums.append(_drum(r))


func faces(r: int) -> Array:
	return [["Sem\nlimite", "1", "2", "3", "4", "5", "6", "7", "8"], ["4", "5", "6", "7", "8"], ["Ligadas", "Desligadas"], ["Ligado", "Desligado"]][r]


func tell(r: int) -> String:
	var v := value(r)
	match r:
		DRAW: return "Cada um compra\naté encher a mão" if v == 0 else "Cada um compra\naté %s" % cards(v)
		TOSS: return "Cada um descarta\naté %s" % cards(v)
		MONSTER: return "2 Coringas entram\nno baralho" if v else "O baralho fica\nsem Coringas"
	return "Com 20 no Cemitério,\nmetade volta ao baralho" if v else "O Cemitério só volta\nse o baralho acabar"


func _drum(r: int) -> Reel:
	var d := Reel.new()
	var half := Vector2(WIDE, FACE) * 0.5 * unit(MID[r])
	var reach := half.y / tan(STEP * 0.5)      # do eixo ate a face
	var front := floor_at(MID[r], reach * 1.75)
	# Mais alto que a mesa ele fica mais perto da camera: encolhe para ter na tela o tamanho pedido.
	var nearer := (_camera.affine_inverse() * front).z / (_camera.affine_inverse() * floor_at(MID[r])).z
	half *= nearer
	reach *= nearer
	var eye := (_camera.origin - front).normalized()
	d.tilt = atan2(eye.y, eye.z)
	d.node.position = front - Vector3(0, sin(d.tilt), cos(d.tilt)) * reach
	add_child(d.node)
	d.mat.shader = DRUM
	d.mat.set_shader_parameter("ink", Kit.ACCENT[0])
	d.mat.set_shader_parameter("paper", Kit.VOID)
	d.mat.set_shader_parameter("half_size", half)
	d.mat.set_shader_parameter("count", float(faces(r).size()))
	var m := MeshInstance3D.new()
	m.mesh = _prism(half, reach)
	m.material_override = d.mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.node.add_child(m)
	var all := faces(r)
	for i in all.size():
		var t := TextMesh.new()
		t.text = all[i]
		t.font = Kit.FONT
		t.font_size = 96
		t.pixel_size = 1.0
		t.depth = 0.0
		t.curve_step = 1.5
		t.line_spacing = -14.0
		var box := t.get_aabb()
		var w := MeshInstance3D.new()
		w.mesh = t
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = Escrita.SHADER
		mat.set_shader_parameter("box", Vector4(box.position.x, box.position.y, box.size.x, maxf(box.size.y, 60.0)))
		mat.set_shader_parameter("ink", Kit.CREAM)
		w.material_override = mat
		var k := minf(half.y * 2.0 * (0.62 if "\n" in all[i] else 0.70) / box.size.y, half.x * 2.0 * 0.80 / box.size.x)
		var el := -i * STEP
		var normal := Vector3(0, sin(el), cos(el))
		var basis := Basis(Vector3.RIGHT, Vector3(0, cos(el), -sin(el)), normal)
		var mid := box.get_center() * k
		w.transform = Transform3D(basis.scaled_local(Vector3.ONE * k), normal * (reach + 0.008) - basis * Vector3(mid.x, mid.y, 0))
		d.node.add_child(w)
		d.words.append(w)
	_turn(d, values(r).find(value(r)))
	return d


## Prisma deitado de oito faces, com as duas tampas.
func _prism(half: Vector2, reach: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in 8:
		var el := -f * STEP
		var n := Vector3(0, sin(el), cos(el))
		var up := Vector3(0, cos(el), -sin(el))
		var at := func(x: float, y: float) -> Vector3: return n * reach + up * y * half.y + Vector3.RIGHT * x * half.x
		for v: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			st.set_uv(v * half)
			st.set_uv2(Vector2(f, 0))
			st.add_vertex(at.call(v.x, v.y))
		for s: float in [-1.0, 1.0]:
			var tri := [[Vector3.RIGHT * s * half.x, Vector2(0, reach)], [at.call(s, 1), Vector2(half.y, 0)], [at.call(s, -1), Vector2(-half.y, 0)]]
			if s < 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for v: Array in tri:
				st.set_uv(v[1])
				st.set_uv2(Vector2(-1, 0))
				st.add_vertex(v[0])
	return st.commit()


func _turn(d: Reel, v: float) -> void:
	d.turn = v
	d.node.rotation.x = -(d.tilt + v * STEP)
	d.mat.set_shader_parameter("turn", v)
	for i in d.words.size():
		var off := absf(i - v)
		d.words[i].visible = off < 2.4
		d.words[i].material_override.set_shader_parameter("dim", clampf(off, 0.0, 1.0) * 0.72)


func enter() -> void:
	for r in 4:
		var d := drums[r]
		var home: float = d.turn
		_turn(d, home + 2.0)
		d.mat.set_shader_parameter("drawn", 0.0)
		for w in d.words:
			w.material_override.set_shader_parameter("drawn", 0.0)
	await fx.wait(0.55)
	for r in 4:
		var d := drums[r]
		_names[r].write(NAMES[r] if r < SHUFFLE else "Embaralhamento\nautomático", Kit.CREAM, 0.35)
		create_tween().tween_method(func(v: float) -> void:
			d.mat.set_shader_parameter("drawn", v)
			for w in d.words:
				w.material_override.set_shader_parameter("drawn", v), 0.0, 1.0, 0.30)
		_roll(r, 0.5)
		_tells[r].write(tell(r), Kit.CREAM, 0.35, 0.25)
		fx.sfx("card-flip", 0.9 + r * 0.06, -12.0)
		await fx.wait(0.12)
	await fx.wait(0.45)


func _roll(r: int, time := 0.28) -> void:
	var d := drums[r]
	if d.spin != null:
		d.spin.kill()
	d.spin = create_tween()
	d.spin.tween_method(func(v: float) -> void: _turn(d, v), d.turn, float(values(r).find(value(r))), time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_rule(r: int) -> void:
	_tells[r].write(tell(r), Kit.CREAM, 0.22)
	fx.sfx("card-play", 1.7, -10.0)
	if _held != r or not _moved:
		_roll(r)


func down(p: Vector2) -> void:
	_held = -1
	for r in 4:
		var off: Vector2 = (p - MID[r]).abs()
		if off.x < WIDE * 0.5 + 40.0 and off.y < 250.0:
			_held = r
			_from = p
			_was = drums[r].turn
			_moved = false


func move(p: Vector2) -> void:
	if _held < 0 or not _moved and p.distance_to(_from) < TAP:
		return
	var d := drums[_held]
	if not _moved:
		_moved = true
		_from = p
		if d.spin != null:
			d.spin.kill()
	var last := values(_held).size() - 1
	var v := _was + (_from.y - p.y) / PULL
	var over := v - clampf(v, 0.0, last)
	_turn(d, clampf(v, 0.0, last) + 0.30 * tanh(over))  # na ponta o tambor cede um pouco e segura
	put(_held, values(_held)[clampi(roundi(v), 0, last)])


func up(p: Vector2) -> void:
	var r := _held
	_held = -1
	if r < 0:
		return
	if _moved:
		_roll(r)
		return
	var all := values(r)
	var i := all.find(value(r))
	var to := i + (1 if p.y > MID[r].y else -1)
	if all.size() == 2:
		to = 1 - i
	if to < 0 or to >= all.size():  # nao ha mais: um tranco
		_turn(drums[r], i + (to - i) * 0.22)
		_roll(r, 0.30)
		fx.sfx("card-flip", 0.6, -12.0)
	else:
		put(r, all[to])


func way(r: int, v: int) -> Array:
	var gap: int = values(r).find(v) - values(r).find(value(r))
	if gap == 0:
		return []
	if absi(gap) == 1:
		return ["tap", MID[r] + Vector2(60, 105 * signi(gap))]
	var pull: float = gap * PULL + TAP * signi(gap)
	return ["drag", MID[r] + Vector2(60, 200.0 * signi(gap)), MID[r] + Vector2(60, 200.0 * signi(gap) - pull)]
