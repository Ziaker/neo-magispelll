class_name Enemy
extends Node3D
## A Besta. O modelo 3D nao e desenhado: ele move o icone, preso aos ossos do rosto, e a carta na mao.
## As acoes foram animadas no Blender (tools/animate_besta.py), conferidas com o Motion Lens.

const SCENE := preload("res://assets/models/besta.glb")
const SIZE := 2.1
const FACE := Vector3(0, 1.95, 1.05)   ## centro do icone, no modelo em repouso
const ICON := 0.95
const FACE_BONES := ["EyeR", "EyeL", "Mouth"]
## Um gesto para cada versao de lancar, e o instante em que a carta sai da mao.
const THROWS := ["throw_low", "throw_spin", "throw_high"]
const RELEASE := [0.433, 0.467, 0.50]
const HASTE := 1.5                     ## o gesto corre no mesmo passo do voo da carta
const HELD := 1.45                     ## tamanho da carta na mao dela
const HELD_SIDE := [-1.0, 1.0, -1.0]   ## de que lado do rosto a carta fica em cada gesto
const ANYWHERE := Vector2(-INF, INF)
const SIDES := Vector2(28, 1052)       ## limites dos lados, em pixels

var rig: Rig
var room := ANYWHERE                   ## topo e pe do espaco dela na tela, em pixels
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _model: Node3D
var _mats: Array[ShaderMaterial] = []
var _lines: Array[MeshInstance3D] = []
var _tips := []                        ## pontas do icone: osso e posicao em relacao a ele
var _fit := 1.0                        ## quanto o icone encolheu para caber
var _push := Vector2.ZERO              ## quanto ele andou para caber, em pixels
var _held: Card
var _held_side := -1.0
var _held_off := Vector2.INF           ## da carta ate o rosto, em pixels
var _held_fix := 0.0                   ## e quanto ela subiu ou desceu para caber
var _look := Vector2.ZERO
var _gaze := Vector2.ZERO
var _time := 0.0
var _reveal := 1.25
var _fade: Tween


func setup(camera: Rig) -> Enemy:
	rig = camera
	scale = Vector3.ONE * SIZE
	_model = SCENE.instantiate()
	add_child(_model)
	# Nem como sombra: a mao passando na frente do rosto comia pedacos do sorriso.
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.visible = false
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	_anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	_anim.playback_default_blend_time = 0.15
	for clip in ["idle", "look"]:
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_icon()
	_anim.mixer_applied.connect(_keep_in_room)
	_anim.play("idle")
	return self


## Cada peca do icone segue o seu osso; no repouso o conjunto fica exatamente como no original.
func _icon() -> void:
	var parts := Shapes.beast_icon()
	var fill := Kit.material("icon", {"ink": Kit.ACCENT[1], "paper": Kit.VOID})
	var line := Kit.material("icon", {"ink": Kit.ACCENT[1], "paper": Kit.VOID, "solid": 1.0})
	_mats = [fill, line]
	for i in parts.size():
		var hold := BoneAttachment3D.new()
		_skeleton.add_child(hold)
		hold.bone_name = FACE_BONES[i]
		var part := MeshInstance3D.new()
		part.mesh = Shapes.slab(parts[i], 0.09, -0.09)
		part.material_override = fill
		var bone := _skeleton.find_bone(FACE_BONES[i])
		part.transform = _skeleton.get_bone_global_rest(bone).affine_inverse() \
				* Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * ICON), FACE)
		hold.add_child(part)
		for a in 8:
			var way := Vector2.from_angle(a * PI * 0.25)
			var tip := parts[i][0]
			for p in parts[i]:
				if p.dot(way) > tip.dot(way):
					tip = p
			_tips.append([bone, part.transform * Vector3(tip.x, 0, tip.y)])
		for v in 3:
			var edge := MeshInstance3D.new()
			edge.mesh = Shapes.scribble([Shapes.closed(parts[i])], 0.052, 0.022, 3, 5 + v * 13, 0.10)
			edge.material_override = line
			edge.visible = v == 0
			part.add_child(edge)
			_lines.append(edge)


## Centro do icone no espaco do suporte, para a camera enquadrar.
func anchor() -> Vector3:
	return transform * FACE


## Distancia de um ponto ate a camera.
static func _depth(view: Transform3D, at: Vector3) -> float:
	return -(view.affine_inverse() * at).z


## Contorno do icone na tela, em pixels.
func _span(view: Transform3D) -> Rect2:
	var world := _skeleton.global_transform
	var out := Rect2()
	for i in _tips.size():
		var px := rig.px_from(view, world * _skeleton.get_bone_global_pose(_tips[i][0]) * (_tips[i][1] as Vector3))
		out = out.expand(px) if i > 0 else Rect2(px, Vector2.ZERO)
	return out


## O icone cabe inteiro entre o painel dela, a borda da mesa e os lados da tela: nenhum olho ou presa
## fica cortado. O limite vale na hora e o rosto volta aos poucos, para nao tremer.
func _keep_in_room() -> void:
	var stay_put := exp(-get_process_delta_time() * 11.0)
	var free := room == ANYWHERE
	_model.position = Vector3.ZERO
	_model.scale = Vector3.ONE
	var span := _span(rig.goal)
	var fit := 1.0 if free else minf(1.0, minf((room.y - room.x) / span.size.y, (SIDES.y - SIDES.x) / span.size.x))
	_fit = minf(fit, lerpf(1.0, _fit, stay_put))
	if _fit < 0.999:
		_model.scale = Vector3.ONE * _fit
		span = _span(rig.goal)
	_push *= stay_put
	if not free:
		_push = _push.clamp(Vector2(SIDES.x, room.x) - span.position, Vector2(SIDES.y, room.y) - span.end)
	var face := (_bone("EyeL") + _bone("EyeR") + _bone("Mouth")) / 3.0
	var eye := rig.goal.basis
	_model.global_position += (eye.x * _push.x - eye.y * _push.y) * _depth(rig.goal, face) * Rig.HALF / 540.0


func act(clip: String) -> void:
	_anim.play(clip, 0.05)
	_anim.queue("idle")


## Susto quando a sua carta bate na mesa. Nao corta um lancamento dela no meio.
func react() -> void:
	if not throwing():
		act("react")


## Esta com uma carta na mao ou acabou de soltar.
func throwing() -> bool:
	return THROWS.has(_anim.current_animation)


## Espera ela se recompor do susto antes de jogar.
func calm() -> void:
	while startled():
		await get_tree().process_frame


func startled() -> bool:
	return _anim.current_animation == "react"


## Toca um clipe em laco ate o proximo act().
func stay(clip: String) -> void:
	_anim.play(clip)


## Para onde ela olha: pixels da tela em relacao ao centro, de -1 a 1.
func look(at: Vector2) -> void:
	_look = at.clampf(-1.0, 1.0)


func flash() -> void:
	create_tween().tween_method(func(v: float): _param("flash", v), 1.0, 0.0, 0.25)


## O icone e apagado durante cada golpe; depois e redesenhado, de onde estiver.
func appear(on: bool, time := 0.28) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(func(v: float):
		_reveal = v
		_param("reveal", v), _reveal, 1.25 if on else 0.0, time)


func _param(name: String, v: float) -> void:
	for m in _mats:
		m.set_shader_parameter(name, v)


## Faz o gesto com a carta na mao e volta no instante em que ela deve sair voando.
func wind_up(card: Card, version: int) -> void:
	_held = card
	_held_side = HELD_SIDE[version]
	_held_off = Vector2.INF
	_held_fix = INF
	card.param("reveal", 0.0)
	card.tween_param("reveal", 0.0, 1.0, 0.18 / HASTE, 0.08 / HASTE)
	_anim.play(THROWS[version], 0.12 / HASTE, HASTE)
	_anim.queue("idle")
	await get_tree().create_timer(RELEASE[version] / HASTE).timeout
	_held = null


func _bone(name: String) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(name)).origin


## A carta fica na mao invisivel, com o verso para nos, ao lado do rosto e nunca sobre ele, inteira entre
## o painel e a mesa.
func _place_held(delta: float) -> void:
	var view := rig.here
	var eye := view.basis
	var hand := _bone("RightHand")
	var along := eye.inverse() * (hand - _bone("RightForeArm"))
	var roll := Vector2(along.x, along.y).angle() - PI * 0.5
	var rot := eye.get_rotation_quaternion() * Quaternion(Vector3.BACK, roll) * Quaternion(Vector3.UP, PI)
	var face := (_bone("EyeL") + _bone("EyeR") + _bone("Mouth")) / 3.0
	var depth := _depth(view, face) - 2.2
	var center := rig.px_from(view, face)
	var half := (Vector2(Card.W, Card.H) * absf(cos(roll)) + Vector2(Card.H, Card.W) * absf(sin(roll))) * 0.5 * HELD * 540.0 / (Rig.HALF * depth)
	var icon := _span(view)
	var beside := icon.position.x - half.x - 22.0 if _held_side < 0.0 else icon.end.x + half.x + 22.0
	var at := rig.px_from(view, hand + Basis(rot).y * 0.75)
	at.x = minf(at.x, beside) if _held_side < 0.0 else maxf(at.x, beside)
	_held_off = at - center if _held_off == Vector2.INF else _held_off.lerp(at - center, 1.0 - exp(-delta * 38.0))
	at = center + _held_off
	var fix := clampf(at.y, room.x + half.y, room.y - half.y) - at.y
	_held_fix = fix if _held_fix == INF else lerpf(_held_fix, fix, 1.0 - exp(-delta * 24.0))
	at = Vector2(clampf(at.x, half.x + 12.0, 1068.0 - half.x), at.y + _held_fix)
	_held.global_transform = Transform3D(Basis(rot).scaled(Vector3.ONE * HELD), view * rig.at(at, depth))
	_held.follow(at, -roll, delta)  # de costas, o giro dela e ao contrario


func _process(delta: float) -> void:
	_time += delta
	for i in _lines.size():
		_lines[i].visible = i % 3 == int(_time * 7.0) % 3
	_gaze = _gaze.lerp(_look, 1.0 - exp(-delta * 9.0))
	_model.rotation = Vector3(_gaze.y * 0.16, _gaze.x * 0.42, 0)
	if _held != null:
		_place_held(delta)
