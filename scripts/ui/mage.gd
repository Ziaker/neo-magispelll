class_name Mage
extends Node3D
## O Mago desenhado, quadro a quadro: o icone parado, a Gargalha e o Susto, aprovados em 25/12/2026. Os quadros vem do Blender
## (quadros_jogo.py em prototypes/visual_base/tools/mago_volume, e tools/empacota_mago.gd). Na mesa, como oponente,
## quem o desenha e wizard.gd: aqui, parado, so o giz treme.

const Quadros := preload("res://scripts/ui/quadros.gd")
const SIZE := Vector2(640, 628)
const REST := Rect2(157, 257, 346, 293)    ## o desenho parado, em pixels do quadro
const CLIPS := {"laugh": "ri", "react": "susto"}
const FPS := 60.0

static var _film: Resource
static var _still: Array[ImageTexture] = [null, null, null]   ## os tres desenhos dele parado, abertos uma vez so

var _mat: ShaderMaterial
var _tex: ImageTexture                     ## o quadro do gesto
var _reel := Quadros.new()
var _stale := false                        ## escondido, o quadro do gesto ficou para tras
var _clip := ""
var _t := 0.0
var _time := 0.0
var _shown := ["", -1]


func _ready() -> void:
	_mat = Kit.material("mago", {"paper": Kit.VOID})
	_draw_frame("repouso", 0)
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = SIZE
	mi.material_override = _mat
	mi.extra_cull_margin = 1000.0
	add_child(mi)


## Os quadros, lidos do disco na primeira vez.
static func film() -> Resource:
	if _film == null:
		_film = Quadros.fetch(Quadros.FILM)
	return _film


func _exit_tree() -> void:
	_reel.drop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _stale and is_visible_in_tree():
		_draw_act()


func act(clip: String) -> void:
	_clip = CLIPS.get(clip, "")
	_t = 0.0


func param(name: String, v: Variant) -> void:
	_mat.set_shader_parameter(name, v)


func _draw_frame(clip: String, i: int) -> void:
	if _shown[0] == clip and _shown[1] == i:
		return
	_shown[0] = clip
	_shown[1] = i
	_stale = false
	if clip == "repouso":
		if _still[i] == null:
			_still[i] = ImageTexture.create_from_image(Quadros.decode(film().get_meta(clip)[i]))
		_mat.set_shader_parameter("quadro", _still[i])
	elif is_visible_in_tree():
		_draw_act()
	else:
		_stale = true


## O quadro do gesto, e os proximos ja pedidos.
func _draw_act() -> void:
	_stale = false
	var clip: String = _shown[0]
	var at: int = _shown[1]
	var frames: Array = film().get_meta(clip)
	var image := _reel.take(clip, at, frames[at])
	if _tex == null:
		_tex = ImageTexture.create_from_image(image)
	else:
		_tex.update(image)
	_mat.set_shader_parameter("quadro", _tex)
	var wanted := []
	for n in _reel.next():
		if at + n < frames.size():
			wanted.append([clip, at + n, frames[at + n]])
	_reel.ask(wanted)


func _process(delta: float) -> void:
	_time += delta
	if _clip != "":
		_t += delta
		if _t * FPS < film().get_meta(_clip).size():
			_draw_frame(_clip, int(_t * FPS))
			return
		_clip = ""
	_draw_frame("repouso", int(_time * 7.0) % 3)
