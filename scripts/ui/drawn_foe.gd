class_name DrawnFoe
extends Enemy
## Oponente desenhado so com linhas de giz e animado no Blender: a Besta, o Anjo e o Mosqueteiro. O glb traz o esqueleto, os
## gestos e os pontos das linhas (exporta.py de cada um); aqui eles viram fitas que se abrem ja na tela.

const Quadros := preload("res://scripts/ui/quadros.gd")
const AT := Vector2(540, 501)          ## centro do rosto na tela, em pixels
const PX := 85.7                       ## tamanho de uma unidade do desenho, em pixels
const EYE := 9.0                       ## distancia da camera em que ele foi animado, em unidades
const SOLTA := [0.433, 0.467, 0.50]    ## em cada gesto de lancar, o instante em que ele solta a carta
const CARD := 0.62                     ## largura da carta com ele, em unidades

static var _made := {}                 ## por modelo, o que e igual em todo mundo: pontos, textura, malha e pecas

var _bones: PackedInt32Array = []
var _unrest: Array[Transform3D] = []
var _pose := PackedVector4Array()
var _aids := PackedInt32Array()        ## os ossos de apoio: o lugar deles sao formas do desenho
var _aid_unrest: Array[Transform3D] = []
var _carta := 0
var _unit := 1.0
var _parts: Array[PackedVector2Array] = []   ## as pecas em repouso, para o Estilhaco, com y para baixo
var _box := Rect2()
var _whole := []                       ## e a pose em que elas foram cortadas


func setup(camera: Rig) -> Enemy:
	if not get_parent() is Figure:
		Quadros.forget(Quadros.MESA)  # quem se sentou nao foi o Mago
	return super(camera)


## Os pontos vao para uma textura, e cada linha vira uma fita de dois vertices por ponto.
func _draw_body(data: Dictionary, shader: String, params: Dictionary) -> PackedFloat32Array:
	for b: String in data.ossos:
		_bones.append(_skeleton.find_bone(b))
		_unrest.append(_skeleton.get_bone_global_rest(_bones[-1]).affine_inverse())
	while _skeleton.find_bone("Formas%d" % (_aids.size() + 1)) >= 0:
		_aids.append(_skeleton.find_bone("Formas%d" % (_aids.size() + 1)))
		_aid_unrest.append(_skeleton.get_bone_rest(_aids[-1]).affine_inverse())
	_carta = maxi(_skeleton.find_bone("Carta"), _skeleton.find_bone("Carta1"))
	_pose.resize(_bones.size() * 3)
	var made := _shared()
	if not made.has("mesh"):
		_make(made, data)
	var mat := Kit.material(shader, params.merged({"ink": Kit.ACCENT[1], "paper": Kit.VOID, "reveal": _reveal, "dots": made.tex}))
	_mats = [mat]
	var chalk := MeshInstance3D.new()
	chalk.mesh = made.mesh
	chalk.material_override = mat
	chalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(chalk)
	return made.dots


func _shared() -> Dictionary:
	return _made.get_or_add(_scene().resource_path, {})


## Caro: uma vez so por modelo.
func _make(made: Dictionary, data: Dictionary) -> void:
	var raw := Marshalls.base64_to_raw(data.pontos)
	var deep := int(data.get("filas", 4))  # quantos vec4 cada ponto traz
	var n := raw.size() / (deep * 16)
	var dots := raw.to_float32_array()
	var rows := PackedFloat32Array()
	rows.resize(n * deep * 4)
	var to := 0
	for row in deep:
		for i in n:
			var from := (i * deep + row) * 4
			for k in 4:
				rows[to + k] = dots[from + k]
			to += 4
	made.dots = dots
	made.tex = ImageTexture.create_from_image(Image.create_from_data(n, deep, false, Image.FORMAT_RGBAF, rows.to_byte_array()))
	made.mesh = _ribbons(data.linhas, data.tris, data.get("recuos", [[data.tris.size(), 0.02]]))
	data.erase("pontos")  # ja viraram textura e malha
	data.erase("tris")


## O desenho guardado no glb. E o mesmo para todos do mesmo modelo: so de leitura.
func _data() -> Dictionary:
	var made := _shared()
	if not made.has("data"):
		made.data = JSON.parse_string(_model.find_children("Giz", "", true, false)[0].get_meta("extras")["giz"])
	return made.data


## O que os ossos de apoio mudam no desenho.
func _shape(_aid: PackedVector3Array) -> void:
	pass


## "backs": ate que indice de "tris" vale cada recuo do recheio; negativo vem para a frente.
func _ribbons(lines: Array, tris: Array, backs: Array) -> ArrayMesh:
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var extra := PackedFloat32Array()
	var idx := PackedInt32Array()
	var step := 0
	var seen := {}
	for v: float in tris:  # o recheio vazio das pecas, um fio atras do riscado
		while idx.size() >= int(backs[step][0]):
			step += 1
		var key := Vector2(v, backs[step][1])
		if seen.has(key):
			idx.append(seen[key])
			continue
		seen[key] = pos.size()
		idx.append(pos.size())
		pos.append(Vector3.ZERO)
		uv.append(Vector2(v, 0))
		uv2.append(Vector2.ZERO)
		extra.append_array([0.0, backs[step][1], 0.0, 0.0])
	for line: Array in lines:
		var first := int(line[0])
		var count := int(line[1])
		var closed := int(line[2]) == 1
		for ghost in [true, false]:  # por tras, o contorno vazio que separa as pecas
			if ghost and line[3] == 0.0:
				continue
			var from := pos.size()
			for i in count + 1 if closed else count:
				var at := i % count
				for way in [-1.0, 1.0]:
					pos.append(Vector3.ZERO)
					uv.append(Vector2(first + at, way))
					uv2.append(Vector2(first + posmod(at - 1, count), first + (at + 1) % count) if closed else Vector2(first + maxi(at - 1, 0), first + mini(at + 1, count - 1)))
					extra.append_array([line[3] if ghost else 0.0, line[4] if ghost else -line[5], 0.0 if ghost else 1.0, 0.0])
				if i > 0:
					var q := from + i * 2
					idx.append_array([q - 2, q - 1, q, q - 1, q + 1, q])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_CUSTOM0] = extra
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
	return mesh


## Os contornos que o Estilhaco parte em cacos: primeiro ponto e quantos. "wide": quantos numeros cada ponto traz.
func _cut_pieces(pieces: Array, dots: PackedFloat32Array, wide := 16) -> void:
	_anim.play("idle")
	_anim.advance(0.0)  # ha pecas que so tem forma de rosto na pose de repouso
	_whole = _posed()
	var made := _shared()
	if made.has("parts"):
		_parts.assign(made.parts)
		_box = made.box
		return
	for piece: Array in pieces:
		var line := PackedVector2Array()
		for i in range(int(piece[0]), int(piece[0]) + int(piece[1])):
			var d := i * wide
			var spot := Vector3.ZERO
			for k in 4:
				var b := int(dots[d + 8 + k])
				spot += _skeleton.get_bone_global_pose(_bones[b]) * _unrest[b] * Vector3(dots[d], dots[d + 1], dots[d + 2]) * dots[d + 4 + k]
			line.append(Vector2(spot.x, -spot.y))
		_parts.append(line)
	_box = Rect2(_parts[0][0], Vector2.ZERO)
	for part in _parts:
		for p in part:
			_box = _box.expand(p)
	made.parts = _parts.duplicate()
	made.box = _box


## O lugar do rosto parado na tela, para o golpe cair sempre nele e nao achatar os cacos.
func _rest_span(view: Transform3D) -> Rect2:
	var world := _skeleton.global_transform
	var out := Rect2(rig.px_from(view, world * Vector3(_box.position.x, -_box.position.y, 0)), Vector2.ZERO)
	return out.expand(rig.px_from(view, world * Vector3(_box.end.x, -_box.end.y, 0)))


func mended() -> void:
	if _held != null:  # a carta na boca ou na mao segue o gesto, que nao pode voltar ao repouso
		return
	_from = _whole.duplicate()
	_back = 0.0
	_into = _anim.current_animation
	_back_time = 0.22
	for b in _whole.size():  # ja neste quadro, que o AnimationPlayer passou por ele
		_skeleton.set_bone_pose_position(b, _whole[b][0])
		_skeleton.set_bone_pose_rotation(b, _whole[b][1])
		_skeleton.set_bone_pose_scale(b, _whole[b][2])
	_keep_in_room()


func parts() -> Array[PackedVector2Array]:
	return _parts


func box() -> Rect2:
	return _box


## O centro dele fica no ponto da tela em que os gestos foram aprovados.
func seat(_at: Vector2) -> Vector2:
	return AT


## Quantas vezes maior que na animacao ele aparece.
func _size() -> float:
	return 1.0


func anchor() -> Vector3:
	return Vector3.ZERO


## De frente para a camera, com a perspectiva em que foi animado: o que vem para ca vem na direcao dos olhos de quem ve.
func _keep_in_room() -> void:
	var stage := (get_parent() as Node3D).global_transform
	var eye := rig.goal
	var home := eye.affine_inverse() * stage.origin
	_unit = PX * _size() * Rig.HALF * -home.z / 540.0
	var ray := -home / -home.z  # um passo para perto da camera
	var turn := Basis(Vector3.UP, _gaze.x * 0.30) * Basis(Vector3.RIGHT, _gaze.y * 0.12)
	var squash := stage.basis.get_scale()
	var flat := Basis(Vector3.RIGHT * _unit * squash.x, Vector3.UP * _unit * squash.y, ray * -home.z / EYE)
	_model.global_transform = Transform3D(eye.basis * flat * turn, stage.origin)
	if is_visible_in_tree():
		_send_pose()
	if _held != null:
		_place_held(get_process_delta_time())


## A pose de agora, para o desenho. Escondido ela nao vai; ao aparecer, vai na hora.
func _send_pose() -> void:
	for i in _bones.size():
		var m := _skeleton.get_bone_global_pose(_bones[i]) * _unrest[i]
		for r in 3:
			_pose[i * 3 + r] = Vector4(m.basis.x[r], m.basis.y[r], m.basis.z[r], m.origin[r])
	var aid := PackedVector3Array()
	for i in _aids.size():
		aid.append((_aid_unrest[i] * _skeleton.get_bone_pose(_aids[i])).origin)
	_param("pose", _pose)
	_param("unit", _unit)
	_shape(aid)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not _pose.is_empty() and not _mats.is_empty() and is_visible_in_tree():
		_send_pose()


func _process(delta: float) -> void:
	_gaze = _gaze.lerp(_look, 1.0 - exp(-delta * 9.0))


## Em que instante de cada gesto de lancar a carta sai.
func _release(version: int) -> float:
	return SOLTA[version]


## A carta vai na mao de quem lanca, no lugar e no giro em que foi animada.
func wind_up(card: Card, version: int) -> void:
	_held = card
	card.scale = Vector3.ONE * 0.001
	act(THROWS[version])
	await get_tree().create_timer(_release(version), false).timeout
	_held = null


func _place_held(delta: float) -> void:
	var at := _skeleton.get_bone_global_pose(_carta)
	var roll := Vector2(at.basis.y.x, at.basis.y.y).angle() - PI * 0.5
	var size := maxf(at.basis.x.length(), 0.001) * CARD * _unit
	var spot := _skeleton.global_transform * at.origin
	_held.global_transform = Transform3D((rig.goal.basis * Basis(Vector3.BACK, roll) * Basis(Vector3.UP, PI)).scaled_local(Vector3.ONE * size), spot)
	_held.follow(rig.px_from(rig.goal, spot), -roll, delta)


## Atacar quando tira uma vida sua, Receber dano quando perde a dele. O segundo numero e quando o golpe cai no gesto.
func blow(side: int) -> Array:
	return ["damage", 0.05] if side == 1 else ["attack", 0.50]


## No fim da partida ele comemora ou chora, por inteiro.
func finale(side: int) -> bool:
	while _anim.current_animation != "idle":
		await get_tree().process_frame
	appear(true)
	act("hurt" if side == 1 else "laugh")
	await get_tree().process_frame
	while _anim.current_animation != "idle":
		await get_tree().process_frame
	return true
