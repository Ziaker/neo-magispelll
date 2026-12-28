extends Node3D
## O Mago no prototipo da escolha. Ele ainda nao tem corpo no jogo: aqui passam os quadros do desenho e dos gestos ja aprovados
## (Gargalha e Susto, de 25/12/2026), feitos por quadros_jogo.py em debug/out/mago. Parado, e o icone aprovado: o Parado dele
## ainda nao foi acabado.

const PASTA := "res://debug/out/mago/"
const LADO := 720.0
const REST := Rect2(193, 293, 346, 293)   ## o desenho parado, em pixels do quadro
const CLIPES := {"laugh": "ri", "react": "susto"}

var _mat: ShaderMaterial
var _tex: ImageTexture
var _clip := ""
var _t := 0.0
var _shown := ""
var _parado: Array[Image] = []


static func ha() -> bool:
	return FileAccess.file_exists(PASTA + "repouso/0001.png")


func setup(shader: Shader) -> void:
	for q in [1, 10, 19]:
		_parado.append(Image.load_from_file(ProjectSettings.globalize_path(PASTA + "repouso/%04d.png" % q)))
	_tex = ImageTexture.create_from_image(_parado[0])
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_mat.set_shader_parameter("quadro", _tex)
	_mat.set_shader_parameter("paper", Kit.VOID)
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = Vector2.ONE * LADO
	mi.material_override = _mat
	mi.extra_cull_margin = 1000.0
	add_child(mi)


func act(clip: String) -> void:
	_clip = CLIPES.get(clip, "")
	_t = 0.0


func param(name: String, v: Variant) -> void:
	_mat.set_shader_parameter(name, v)


func _process(delta: float) -> void:
	var file := ""
	if _clip != "":
		_t += delta
		file = PASTA + "%s/%04d.png" % [_clip, int(_t * 60.0) + 1]
		if not FileAccess.file_exists(file):
			_clip = ""
			file = ""
	if file == "":
		var i := int(Time.get_ticks_msec() * 0.007) % 3 if not OS.has_feature("movie") else int(Engine.get_process_frames() / 60.0 * 7.0) % 3
		if _shown != str(i):
			_shown = str(i)
			_tex.update(_parado[i])
	elif file != _shown:
		_shown = file
		_tex.update(Image.load_from_file(ProjectSettings.globalize_path(file)))
