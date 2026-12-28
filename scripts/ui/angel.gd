class_name Angel
extends DrawnFoe
## O Anjo: aureola, tres tracos e duas asas. Os quinze gestos foram animados no Blender e conferidos no Motion Lens
## (prototypes/visual_base/tools/anjo_blender). O glb traz o esqueleto, os gestos e os pontos das linhas; o giz e daqui.

const MODEL := preload("res://assets/models/anjo.glb")
const VISION := preload("res://assets/models/anjo_visao.glb")   ## so o gesto da Visao Celestial, no mesmo esqueleto

var _gift: Card                        ## a carta que desce do portal na Bencao Divina


func _scene() -> PackedScene:
	return MODEL


func _icon() -> void:
	var data := _data()
	var dots := _draw_body(data, "anjo", {"ring": Vector4(data.aro.raio, data.aro.inclina, data.aro.centro[1], 0)})
	_cut_out(data.linhas, dots)
	var more := VISION.instantiate()
	var clips: AnimationPlayer = more.find_children("*", "AnimationPlayer", true, false)[0]
	_anim.get_animation_library("").add_animation("magic_q_direto", clips.get_animation(clips.get_animation_list()[0]))
	more.free()
	for b in ["Pena1bE", "Pena1bD", "TracoM3", "Pena3bE", "Pena3bD", "TracoE3", "TracoD3"]:
		_tips.append([_skeleton.find_bone(b), Vector3(0, 0.12, 0)])
	for a in 4:
		var ring := Vector3(cos(a * PI * 0.5), 0, sin(a * PI * 0.5)) * float(data.aro.raio) + Vector3(0, data.aro.centro[1], 0)
		_tips.append([_bones[0], _unrest[0] * ring])


## As pecas em repouso, para o Estilhaco, com y para baixo: a aureola ja vem em pedacos, porque e um aro.
func _cut_out(lines: Array, dots: PackedFloat32Array) -> void:
	for line: Array in lines:
		if line[3] == 0.0:  # so as linhas com contorno vazio sao de peca
			continue
		var mid := PackedVector2Array()
		var up := PackedVector2Array()
		var down := PackedVector2Array()
		for i in range(int(line[0]), int(line[0]) + int(line[1])):
			mid.append(Vector2(dots[i * 16], -dots[i * 16 + 1]))
		var wing: bool = int(line[2]) == 1 and int(line[0]) > 0
		if wing:
			_parts.append(mid)
			continue
		if int(line[2]) == 1:
			mid.append(mid[0])
		for i in mid.size():
			var n := (mid[mini(i + 1, mid.size() - 1)] - mid[maxi(i - 1, 0)]).normalized().orthogonal() * 0.045
			up.append(mid[i] + n)
			down.append(mid[i] - n)
		var step := 8 if int(line[2]) == 1 else mid.size() - 1
		for i in range(0, mid.size() - 1, step):
			var piece := up.slice(i, i + step + 1)
			var back := down.slice(i, i + step + 1)
			back.reverse()
			piece.append_array(back)
			_parts.append(piece)
	_box = Rect2(_parts[0][0], Vector2.ZERO)
	for part in _parts:
		for p in part:
			_box = _box.expand(p)


## A forma da aureola e a grossura dos tracos.
func _shape(aid: PackedVector3Array) -> void:
	_param("smile", aid[0])
	_param("bend", aid[1])
	_param("fat", aid[2] + Vector3.ONE)


func _keep_in_room() -> void:
	super()
	if _gift != null:
		if _anim.current_animation == "magic_j":
			_place_gift()
		else:
			_gift.queue_free()
			_gift = null


func act(clip: String, skip := 0.0) -> void:
	super(clip, skip)
	if clip == "magic_j" and _gift == null:
		_gift = Card.new().setup(0, 0, 1)
		_gift.conceal(true)
		_gift.scale = Vector3.ONE * 0.001
		add_child(_gift)


## Desce como pluma: alem do giro, ela vira de um lado para o outro.
func _place_gift() -> void:
	var at := _skeleton.get_bone_global_pose(_carta)
	var size := maxf(at.basis.x.length(), 0.001) * CARD * _unit
	_gift.global_transform = Transform3D((rig.goal.basis * at.basis.orthonormalized() * Basis(Vector3.UP, PI)).scaled_local(Vector3.ONE * size), _skeleton.global_transform * at.origin)


func shards(part: PackedVector2Array) -> int:
	return 8 if part == _parts[-1] or part == _parts[-2] else 2  # as asas, e as pecas finas
