class_name Mage
extends Node3D
## O Mago desenhado, quadro a quadro: o icone parado, a Gargalha e o Susto, aprovados em 25/12/2026. Os quadros vem do Blender
## (quadros_jogo.py em prototypes/visual_base/tools/mago_volume, e tools/empacota_mago.gd). Ele ainda nao tem corpo para ser
## oponente, como os outros tres: parado, so o giz treme.

const FRAMES := preload("res://assets/models/mago_quadros.res")
const SIZE := Vector2(640, 628)
const REST := Rect2(157, 257, 346, 293)    ## o desenho parado, em pixels do quadro
const CLIPS := {"laugh": "ri", "react": "susto"}
const FPS := 60.0

var _mat: ShaderMaterial
var _tex: ImageTexture
var _image := Image.new()
var _clip := ""
var _t := 0.0
var _time := 0.0
var _shown := ["", -1]


func _ready() -> void:
	_mat = Kit.material("mago", {"paper": Kit.VOID})
	_draw_frame("repouso", 0)
	_mat.set_shader_parameter("quadro", _tex)
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = SIZE
	mi.material_override = _mat
	mi.extra_cull_margin = 1000.0
	add_child(mi)


func act(clip: String) -> void:
	_clip = CLIPS.get(clip, "")
	_t = 0.0


func param(name: String, v: Variant) -> void:
	_mat.set_shader_parameter(name, v)


func _draw_frame(clip: String, i: int) -> void:
	if _shown == [clip, i]:
		return
	_shown = [clip, i]
	_image.load_webp_from_buffer(FRAMES.get_meta(clip)[i])
	if _tex == null:
		_tex = ImageTexture.create_from_image(_image)
	else:
		_tex.update(_image)


func _process(delta: float) -> void:
	_time += delta
	if _clip != "":
		_t += delta
		if _t * FPS < FRAMES.get_meta(_clip).size():
			_draw_frame(_clip, int(_t * FPS))
			return
		_clip = ""
	_draw_frame("repouso", int(_time * 7.0) % 3)
