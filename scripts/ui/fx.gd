class_name Fx
extends Node3D
## Lascas, aneis, claroes, sons e tempo: o que os lancamentos e o golpe tem em comum.

const SOUNDS := {
	"besta-abre": preload("res://assets/sfx/besta-abre.ogg"),
	"besta-acende": preload("res://assets/sfx/besta-acende.ogg"),
	"besta-agarra": preload("res://assets/sfx/besta-agarra.ogg"),
	"besta-arranca": preload("res://assets/sfx/besta-arranca.ogg"),
	"besta-bate": preload("res://assets/sfx/besta-bate.ogg"),
	"besta-cava": preload("res://assets/sfx/besta-cava.ogg"),
	"besta-choque": preload("res://assets/sfx/besta-choque.ogg"),
	"besta-corre": preload("res://assets/sfx/besta-corre.ogg"),
	"besta-corta": preload("res://assets/sfx/besta-corta.ogg"),
	"besta-cospe": preload("res://assets/sfx/besta-cospe.ogg"),
	"besta-cova": preload("res://assets/sfx/besta-cova.ogg"),
	"besta-crava": preload("res://assets/sfx/besta-crava.ogg"),
	"besta-cresce": preload("res://assets/sfx/besta-cresce.ogg"),
	"besta-dentro0": preload("res://assets/sfx/besta-dentro0.ogg"),
	"besta-dentro1": preload("res://assets/sfx/besta-dentro1.ogg"),
	"besta-dentro2": preload("res://assets/sfx/besta-dentro2.ogg"),
	"besta-disco": preload("res://assets/sfx/besta-disco.ogg"),
	"besta-engole": preload("res://assets/sfx/besta-engole.ogg"),
	"besta-fatia0": preload("res://assets/sfx/besta-fatia0.ogg"),
	"besta-fatia1": preload("res://assets/sfx/besta-fatia1.ogg"),
	"besta-fatia2": preload("res://assets/sfx/besta-fatia2.ogg"),
	"besta-fatia3": preload("res://assets/sfx/besta-fatia3.ogg"),
	"besta-fecha": preload("res://assets/sfx/besta-fecha.ogg"),
	"besta-garrada": preload("res://assets/sfx/besta-garrada.ogg"),
	"besta-gira": preload("res://assets/sfx/besta-gira.ogg"),
	"besta-golpe0": preload("res://assets/sfx/besta-golpe0.ogg"),
	"besta-golpe1": preload("res://assets/sfx/besta-golpe1.ogg"),
	"besta-golpe2": preload("res://assets/sfx/besta-golpe2.ogg"),
	"besta-golpe3": preload("res://assets/sfx/besta-golpe3.ogg"),
	"besta-golpe4": preload("res://assets/sfx/besta-golpe4.ogg"),
	"besta-golpe5": preload("res://assets/sfx/besta-golpe5.ogg"),
	"besta-ida0": preload("res://assets/sfx/besta-ida0.ogg"),
	"besta-ida1": preload("res://assets/sfx/besta-ida1.ogg"),
	"besta-junta": preload("res://assets/sfx/besta-junta.ogg"),
	"besta-k": preload("res://assets/sfx/besta-k.ogg"),
	"besta-leva0": preload("res://assets/sfx/besta-leva0.ogg"),
	"besta-leva1": preload("res://assets/sfx/besta-leva1.ogg"),
	"besta-leva2": preload("res://assets/sfx/besta-leva2.ogg"),
	"besta-marca": preload("res://assets/sfx/besta-marca.ogg"),
	"besta-mergulha": preload("res://assets/sfx/besta-mergulha.ogg"),
	"besta-morde": preload("res://assets/sfx/besta-morde.ogg"),
	"besta-parte0": preload("res://assets/sfx/besta-parte0.ogg"),
	"besta-parte1": preload("res://assets/sfx/besta-parte1.ogg"),
	"besta-pousa0": preload("res://assets/sfx/besta-pousa0.ogg"),
	"besta-pousa1": preload("res://assets/sfx/besta-pousa1.ogg"),
	"besta-prende": preload("res://assets/sfx/besta-prende.ogg"),
	"besta-pulso0": preload("res://assets/sfx/besta-pulso0.ogg"),
	"besta-pulso1": preload("res://assets/sfx/besta-pulso1.ogg"),
	"besta-puxa0": preload("res://assets/sfx/besta-puxa0.ogg"),
	"besta-puxa1": preload("res://assets/sfx/besta-puxa1.ogg"),
	"besta-racha": preload("res://assets/sfx/besta-racha.ogg"),
	"besta-rasga": preload("res://assets/sfx/besta-rasga.ogg"),
	"besta-risca": preload("res://assets/sfx/besta-risca.ogg"),
	"besta-ruge": preload("res://assets/sfx/besta-ruge.ogg"),
	"besta-salta": preload("res://assets/sfx/besta-salta.ogg"),
	"besta-seis0": preload("res://assets/sfx/besta-seis0.ogg"),
	"besta-seis1": preload("res://assets/sfx/besta-seis1.ogg"),
	"besta-seis2": preload("res://assets/sfx/besta-seis2.ogg"),
	"besta-separa": preload("res://assets/sfx/besta-separa.ogg"),
	"besta-sobe": preload("res://assets/sfx/besta-sobe.ogg"),
	"besta-solta": preload("res://assets/sfx/besta-solta.ogg"),
	"besta-tiras0": preload("res://assets/sfx/besta-tiras0.ogg"),
	"besta-tiras1": preload("res://assets/sfx/besta-tiras1.ogg"),
	"besta-tiras2": preload("res://assets/sfx/besta-tiras2.ogg"),
	"besta-unha0": preload("res://assets/sfx/besta-unha0.ogg"),
	"besta-unha1": preload("res://assets/sfx/besta-unha1.ogg"),
	"besta-volta0": preload("res://assets/sfx/besta-volta0.ogg"),
	"besta-volta1": preload("res://assets/sfx/besta-volta1.ogg"),
	"card-play": preload("res://assets/sfx/card-play.ogg"),
	"card-shatter": preload("res://assets/sfx/card-shatter.ogg"),
	"combat-anticipate": preload("res://assets/sfx/combat-anticipate.ogg"),
	"combat-clash": preload("res://assets/sfx/combat-clash.ogg"),
	"combat-tie": preload("res://assets/sfx/combat-tie.ogg"),
	"combat-win": preload("res://assets/sfx/combat-win.ogg"),
	"combat-win-heavy": preload("res://assets/sfx/combat-win-heavy.ogg"),
	"combat-win-light": preload("res://assets/sfx/combat-win-light.ogg"),
	"combat-win-mid": preload("res://assets/sfx/combat-win-mid.ogg"),
	"defeat": preload("res://assets/sfx/defeat.ogg"),
	"inspect-open": preload("res://assets/sfx/inspect-open.ogg"),
	"life-hit": preload("res://assets/sfx/life-hit.ogg"),
	"mosqueteiro-fura": preload("res://assets/sfx/mosqueteiro-fura.ogg"),
	"mosqueteiro-quique0": preload("res://assets/sfx/mosqueteiro-quique0.ogg"),
	"mosqueteiro-quique1": preload("res://assets/sfx/mosqueteiro-quique1.ogg"),
	"mosqueteiro-quique2": preload("res://assets/sfx/mosqueteiro-quique2.ogg"),
	"mosqueteiro-quique3": preload("res://assets/sfx/mosqueteiro-quique3.ogg"),
	"mosqueteiro-rajada0": preload("res://assets/sfx/mosqueteiro-rajada0.ogg"),
	"mosqueteiro-rajada1": preload("res://assets/sfx/mosqueteiro-rajada1.ogg"),
	"mosqueteiro-rajada2": preload("res://assets/sfx/mosqueteiro-rajada2.ogg"),
	"mosqueteiro-certeiro": preload("res://assets/sfx/mosqueteiro-certeiro.ogg"),
	"mosqueteiro-certeiro-bate": preload("res://assets/sfx/mosqueteiro-certeiro-bate.ogg"),
	"mosqueteiro-certeiro-quina": preload("res://assets/sfx/mosqueteiro-certeiro-quina.ogg"),
	"mosqueteiro-extra-bate": preload("res://assets/sfx/mosqueteiro-extra-bate.ogg"),
	"mosqueteiro-extra-conta0": preload("res://assets/sfx/mosqueteiro-extra-conta0.ogg"),
	"mosqueteiro-extra-conta1": preload("res://assets/sfx/mosqueteiro-extra-conta1.ogg"),
	"mosqueteiro-extra-conta2": preload("res://assets/sfx/mosqueteiro-extra-conta2.ogg"),
	"mosqueteiro-extra-conta3": preload("res://assets/sfx/mosqueteiro-extra-conta3.ogg"),
	"mosqueteiro-extra-conta4": preload("res://assets/sfx/mosqueteiro-extra-conta4.ogg"),
	"mosqueteiro-extra-conta5": preload("res://assets/sfx/mosqueteiro-extra-conta5.ogg"),
	"mosqueteiro-extra-conta6": preload("res://assets/sfx/mosqueteiro-extra-conta6.ogg"),
	"mosqueteiro-extra-conta7": preload("res://assets/sfx/mosqueteiro-extra-conta7.ogg"),
	"mosqueteiro-extra-conta8": preload("res://assets/sfx/mosqueteiro-extra-conta8.ogg"),
	"mosqueteiro-extra-conta9": preload("res://assets/sfx/mosqueteiro-extra-conta9.ogg"),
	"mosqueteiro-extra-pousa": preload("res://assets/sfx/mosqueteiro-extra-pousa.ogg"),
	"mosqueteiro-extra-sobe": preload("res://assets/sfx/mosqueteiro-extra-sobe.ogg"),
	"mosqueteiro-extra-vai0": preload("res://assets/sfx/mosqueteiro-extra-vai0.ogg"),
	"mosqueteiro-extra-vai1": preload("res://assets/sfx/mosqueteiro-extra-vai1.ogg"),
	"mosqueteiro-extra-vai2": preload("res://assets/sfx/mosqueteiro-extra-vai2.ogg"),
	"mosqueteiro-recarga-abre": preload("res://assets/sfx/mosqueteiro-recarga-abre.ogg"),
	"mosqueteiro-recarga-bate": preload("res://assets/sfx/mosqueteiro-recarga-bate.ogg"),
	"mosqueteiro-recarga-conta0": preload("res://assets/sfx/mosqueteiro-recarga-conta0.ogg"),
	"mosqueteiro-recarga-conta1": preload("res://assets/sfx/mosqueteiro-recarga-conta1.ogg"),
	"mosqueteiro-recarga-conta2": preload("res://assets/sfx/mosqueteiro-recarga-conta2.ogg"),
	"mosqueteiro-recarga-conta3": preload("res://assets/sfx/mosqueteiro-recarga-conta3.ogg"),
	"mosqueteiro-recarga-conta4": preload("res://assets/sfx/mosqueteiro-recarga-conta4.ogg"),
	"mosqueteiro-recarga-conta5": preload("res://assets/sfx/mosqueteiro-recarga-conta5.ogg"),
	"mosqueteiro-recarga-vai0": preload("res://assets/sfx/mosqueteiro-recarga-vai0.ogg"),
	"mosqueteiro-tiro": preload("res://assets/sfx/mosqueteiro-tiro.ogg"),
	"mosqueteiro-vaga0": preload("res://assets/sfx/mosqueteiro-vaga0.ogg"),
	"mosqueteiro-vaga1": preload("res://assets/sfx/mosqueteiro-vaga1.ogg"),
	"pair-snap": preload("res://assets/sfx/pair-snap.ogg"),
	"phase-change": preload("res://assets/sfx/phase-change.ogg"),
	"reaction-alert": preload("res://assets/sfx/reaction-alert.ogg"),
	"seal-stamp": preload("res://assets/sfx/seal-stamp.ogg"),
	"spell-announce": preload("res://assets/sfx/spell-announce.ogg"),
	"ui-equip": preload("res://assets/sfx/ui-equip.ogg"),
	"ui-ready": preload("res://assets/sfx/ui-ready.ogg"),
	"ui-tap": preload("res://assets/sfx/ui-tap.ogg"),
	"ui-toggle": preload("res://assets/sfx/ui-toggle.ogg"),
	"ui-wheel-tick": preload("res://assets/sfx/ui-wheel-tick.ogg"),
	"victory": preload("res://assets/sfx/victory.ogg"),
}
## Cada acao com a carta tem as suas gravacoes, sorteadas sem repetir a anterior.
const TAKES := {
	"card-deal": [preload("res://assets/sfx/card-deal0.ogg"), preload("res://assets/sfx/card-deal1.ogg"), preload("res://assets/sfx/card-deal2.ogg"), preload("res://assets/sfx/card-deal3.ogg"), preload("res://assets/sfx/card-deal4.ogg")],
	"card-discard": [preload("res://assets/sfx/card-discard0.ogg"), preload("res://assets/sfx/card-discard1.ogg"), preload("res://assets/sfx/card-discard2.ogg"), preload("res://assets/sfx/card-discard3.ogg")],
	"card-flip": [preload("res://assets/sfx/card-flip0.ogg"), preload("res://assets/sfx/card-flip1.ogg"), preload("res://assets/sfx/card-flip2.ogg"), preload("res://assets/sfx/card-flip3.ogg")],
	"card-land-heavy": [preload("res://assets/sfx/card-land-heavy0.ogg"), preload("res://assets/sfx/card-land-heavy1.ogg"), preload("res://assets/sfx/card-land-heavy2.ogg")],
	"card-land-light": [preload("res://assets/sfx/card-land-light0.ogg"), preload("res://assets/sfx/card-land-light1.ogg"), preload("res://assets/sfx/card-land-light2.ogg"), preload("res://assets/sfx/card-land-light3.ogg"), preload("res://assets/sfx/card-land-light4.ogg")],
	"card-return": [preload("res://assets/sfx/card-return0.ogg"), preload("res://assets/sfx/card-return1.ogg"), preload("res://assets/sfx/card-return2.ogg"), preload("res://assets/sfx/card-return3.ogg")],
	"card-throw": [preload("res://assets/sfx/card-throw0.ogg"), preload("res://assets/sfx/card-throw1.ogg"), preload("res://assets/sfx/card-throw2.ogg"), preload("res://assets/sfx/card-throw3.ogg")],
}
static var _took := {}            ## acao -> a ultima gravacao que tocou
const SCRATCH := preload("res://assets/cards/scratch.png")

var rig: Rig
var rng := RandomNumberGenerator.new()
var muted := OS.has_feature("web")  ## o navegador so libera o som no primeiro toque: ate la, nada de acumular
var no_cards := false            ## durante uma magia com som proprio, a carta nao faz som
var only := ""                   ## preenchido: so tocam os sons com este comeco, o anuncio e o selo
var _focus := ColorRect.new()
var _invert := ColorRect.new()
var _slow: Tween
var _idle: Array[MeshInstance3D] = []  ## lascas que ja se apagaram, prontas para outra vez
var _chores: Array[Callable] = []      ## o que falta preparar, um por quadro
static var _warmed := false            ## so na primeira abertura: o que se prepara aqui dura ate o jogo fechar


func setup(camera: Rig) -> Fx:
	rig = camera
	rng.seed = 21
	# Um golpe forte soma varios sons: o limitador segura o volume.
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	if muted:
		AudioServer.set_bus_volume_db(0, -5.0)  # no navegador o limitador nao age
	var screen := CanvasLayer.new()
	screen.layer = 0
	add_child(screen)
	for r in [[_focus, "focus"], [_invert, "invert"]]:
		r[0].material = Kit.material(r[1])
		r[0].set_anchors_preset(Control.PRESET_FULL_RECT)
		r[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
		r[0].visible = false
		screen.add_child(r[0])
	return self


## No navegador e no celular cada shader so e compilado na primeira vez em que aparece, e o primeiro lancamento
## travaria no meio do voo. Aqui todos aparecem uma vez, minusculos e da cor do vazio, antes do jogo.
func warm_up() -> void:
	var at := rig.goal * Vector3(0, 0, -4)
	for n in [24, 48, 96, 160]:
		sparks(n, Kit.VOID, {"from": at, "speed": 0.0, "size": Vector2(0.001, 0.0), "life": 0.15})
	ring(at, 0.001, Kit.VOID, 0.15, false)
	burst(at, 0.001, Kit.VOID, 0.15, false)
	var line := ribbon(Kit.VOID, 0.001, 0.15)
	line.add(at)
	line.add(at + Vector3.RIGHT * 0.06)
	line.finish()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.001
	var mark := _mesh(quad, Kit.material("scratch", {"mask": SCRATCH, "ink": Kit.VOID, "progress": 1.0}), Transform3D(rig.goal.basis, at))
	var rune := _mesh(quad, Kit.material("rune", {"atlas": Kit.ATLAS, "ink": Kit.VOID}), Transform3D(rig.goal.basis, at))
	var small: Array[Node] = []
	for shader: Shader in Kit.SHADERS.values() + [SpellFx.CHALK, Mirror.SHEET]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		for p: String in ["ink", "paper"]:
			mat.set_shader_parameter(p, Kit.VOID)
		if shader.get_mode() == Shader.MODE_SPATIAL:
			for shape: Mesh in [quad] + _shapes_of(shader):
				small.append(_mesh(shape, mat, Transform3D(rig.goal.basis, at)))
		else:
			var dot := ColorRect.new()
			dot.size = Vector2.ONE
			dot.color = Kit.VOID
			dot.material = mat
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_focus.get_parent().add_child(dot)
			small.append(dot)
	for r: ColorRect in [_focus, _invert]:
		r.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		r.size = Vector2.ONE
		r.visible = true
	for i in 3:
		await get_tree().process_frame
	mark.queue_free()
	rune.queue_free()
	for n in small:
		n.queue_free()
	for r: ColorRect in [_focus, _invert]:
		r.visible = false
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not _warmed:
		_line_up()


## O que so nascia no meio da partida, um pouco por quadro e sem ninguem esperar: as malhas feitas em codigo e, para cada
## shader, uma amostra minuscula no formato de malha em que ele e usado.
func _line_up() -> void:
	for i in Scrawl.POSES:
		_chores.append(func() -> void: Scrawl.prepare())
	_chores.append(func() -> void: Swarm._sheet())
	_chores.append(func() -> void: _sample(Crumple.paper(), "dobra"))
	_chores.append(func() -> void: Glider.folded(ArrayMesh.new(), 0.0, 0.0, 0.0))
	_chores.append(_sample_tail)
	# as quantidades de lasca que as magias, as batidas e as telas pedem
	for n: int in [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 18, 22, 26, 29, 30, 33, 43, 54, 60, 64, 70, 75, 85, 100, 110, 150]:
		_chores.append(func() -> void: Shapes.sparks(n))
	_chores.append(func() -> void: _warmed = true)  # so no fim: a partida que recomeca antes disso prepara o que faltou
	set_process(true)


func _process(_delta: float) -> void:
	if _chores.is_empty():
		set_process(false)
		return
	var next: Callable = _chores.pop_front()
	next.call()


## Deixa na memoria os sons das magias deste personagem, um arquivo por quadro, para nao serem lidos do disco no meio dela.
func keep_tunes(hero: int, styles: Array) -> void:
	for path in Tune.files(hero, styles):
		_chores.append(func() -> void: Tune.sound(path))
	set_process(true)


## Menor que um pixel e da cor do vazio, so para a placa conhecer o shader com esta malha.
func _sample(shape: Mesh, shader: String) -> void:
	_show_once(shape, Kit.material(shader, {"ink": Kit.VOID, "paper": Kit.VOID}))


func _show_once(shape: Mesh, mat: ShaderMaterial) -> void:
	var m := _mesh(shape, mat, Transform3D(rig.goal.basis.scaled_local(Vector3.ONE * 0.0001), rig.goal * Vector3(0, 0, -4)))
	get_tree().create_timer(0.1).timeout.connect(m.queue_free)


## A cauda dos misseis (Bolt).
func _sample_tail() -> void:
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.UP]:
		shape.surface_set_color(Color.BLACK)
		shape.surface_set_uv(Vector2.ZERO)
		shape.surface_add_vertex(p)
	shape.surface_end()
	_sample(shape, "cauda")


## A placa de video prepara cada shader outra vez para cada formato de malha: aqui, os que o jogo monta a mao.
static func _shapes_of(shader: Shader) -> Array[Mesh]:
	var has: Array = {SpellFx.CHALK: [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX], Kit.SHADERS.rabisco: [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV],
			Kit.SHADERS.laje: [Mesh.ARRAY_TEX_UV], Kit.SHADERS.tira: [Mesh.ARRAY_TEX_UV], Kit.SHADERS.card: [Mesh.ARRAY_TEX_UV],
			Kit.SHADERS.letra: [Mesh.ARRAY_INDEX], Kit.SHADERS.tampo: []}.get(shader, [-1])
	if has == [-1]:
		return []
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT * 0.001, Vector3.UP * 0.001])
	for what: int in has:
		data[what] = {Mesh.ARRAY_COLOR: PackedColorArray([Color(0, 1, 0), Color(0, 1, 0), Color(0, 1, 0)]), Mesh.ARRAY_INDEX: PackedInt32Array([0, 1, 2])}.get(what, PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]))
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return [out]


## O navegador libera o som quando o dedo solta a tela pela primeira vez.
func _input(e: InputEvent) -> void:
	if muted and e is InputEventMouseButton and not e.pressed:
		muted = false


func wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


## O som pedido: a gravacao, o tom e o volume; vazio se as gravacoes dele estao todas desligadas.
static func voice_of(name: String, pitch: float, db: float) -> Array:
	if not name in TAKES:
		return [SOUNDS[name], pitch, db]
	var left := range(TAKES[name].size()).filter(func(i: int) -> bool: return not name + str(i) in Prefs.hushed)  # as que o jogador deixou ligadas
	if left.size() > 1:
		left.erase(_took.get(name, -1))
	if left.is_empty():
		return []
	_took[name] = left.pick_random()
	return [TAKES[name][_took[name]], pitch * randf_range(0.97, 1.03), db]


## Um clipe da Lista de sons, para ouvir ali: a gravacao e o volume.
static func sample(clip: String) -> Array:
	if clip in TAKES:
		return [TAKES[clip].pick_random(), 0.0]
	if clip.left(-1) in TAKES:
		return [TAKES[clip.left(-1)][int(clip.right(1))], 0.0]
	if clip in SOUNDS:
		return [SOUNDS[clip], 0.0 if clip.begins_with("besta") or clip.begins_with("mosqueteiro") else -4.0]
	return [load("res://assets/sfx/magias/%s.ogg" % clip), 0.0]


func sfx(name: String, pitch := 1.0, db := -6.0) -> void:
	if muted or name in Prefs.hushed or (no_cards and (name in TAKES or name == "card-play")):
		return
	if only != "" and not (name.begins_with(only) or name in ["spell-announce", "seal-stamp"]):
		return
	var it := voice_of(name, pitch, db)
	if not it.is_empty():
		play.callv(it)


func play(stream: AudioStream, pitch := 1.0, db := 0.0, from := 0.0) -> AudioStreamPlayer:
	if muted:
		return null
	var p := AudioStreamPlayer.new()
	p.bus = Prefs.BUS
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = db
	add_child(p)
	p.play(from)
	p.finished.connect(p.queue_free)
	return p


# ------------------------------------------------------------------- formas

func _mesh(shape: Mesh, mat: Material, xf := Transform3D()) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	add_child(m)
	m.global_transform = xf
	return m


## Lascas de giz. "params" vai direto para o shader spark: from, to, sweep, aim, speed...
func sparks(count: int, ink: Color, params: Dictionary) -> void:
	if not Prefs.particles:
		return
	params["ink"] = ink
	if not params.has("to"):
		params["to"] = params["from"]
	var m: MeshInstance3D
	var mat: ShaderMaterial
	if _idle.is_empty():
		mat = Kit.material("spark", params)
		m = _mesh(Shapes.sparks(count), mat)
	else:
		m = _idle.pop_back()
		mat = m.material_override
		for key: String in m.get_meta("used"):  # o que a vez anterior pediu e esta nao volta ao valor do shader
			if not params.has(key):
				mat.set_shader_parameter(key, null)
		for key: String in params:
			mat.set_shader_parameter(key, params[key])
		m.mesh = Shapes.sparks(count)
		m.visible = true
	m.set_meta("used", params.keys() + ["time"])
	var total: float = params.get("life", 0.6) + params.get("sweep", 0.0)
	var tw := create_tween()
	tw.tween_method(func(t: float): mat.set_shader_parameter("time", t), 0.0, total, total)
	tw.tween_callback(func() -> void:
		m.visible = false
		_idle.append(m))


## Anel que se abre (ou se fecha, se "from" for maior que "to"). flat_on = deitado na mesa.
## Em params: "width" e a espessura no mundo (anel grande continua sendo um traco), "front" o poe por
## cima do que esta na frente dele, "border" acaba com ele na borda da mesa e "across" o deita atravessado.
func ring(at: Vector3, size: float, ink: Color, time: float, flat_on: bool, from := 0.10, to := 0.92, params := {}) -> void:
	_shape(at, size, ink, time, flat_on, from, to, params)


## Clarao em estrela, a forma dos quadros de impacto desenhados a mao.
func burst(at: Vector3, size: float, ink: Color, time: float, flat_on: bool, points := 13.0, front := 0.0) -> void:
	_shape(at, size, ink, time, flat_on, 0.45, 0.98, {"star": points, "front": front})


func _shape(at: Vector3, size: float, ink: Color, time: float, flat_on: bool, from: float, to: float, params: Dictionary) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	params["ink"] = ink
	params["radius"] = from
	params["width"] = params.get("width", 0.09) / size
	params["seed"] = rng.randf() * 10.0
	var mat := Kit.material("ring", params)
	var b := Basis(Vector3.UP, PI * 0.5 if params.get("across", false) else 0.0) * Basis(Vector3.RIGHT, -PI * 0.5) if flat_on else rig.goal.basis
	var m := _mesh(quad, mat, Transform3D(b.scaled_local(Vector3.ONE * size), at))
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float): mat.set_shader_parameter("radius", v), from, to, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tw.tween_method(func(v: float): mat.set_shader_parameter("life", v), 1.0, 0.0, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(m.queue_free)


func ribbon(ink: Color, width: float, seconds: float) -> Ribbon:
	var r := Ribbon.new(ink, width, seconds)
	add_child(r)
	return r


## Rasura sobre a carta perdedora.
func scratch(card: Card, ink: Color) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(Card.W, Card.H) * 1.06
	var mat := Kit.material("scratch", {"mask": SCRATCH, "ink": ink})
	mat.render_priority = 5
	for z in [0.03, -0.03]:
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat
		mi.position.z = z
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.add_scratch(mi)
	create_tween().tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.16)


# --------------------------------------------------------------------- tela

## Linhas de foco ate a intensidade pedida. 0 apaga.
func focus(amount: float, ink: Color, time: float) -> void:
	var mat: ShaderMaterial = _focus.material
	var now: float = mat.get_shader_parameter("amount") if _focus.visible else 0.0
	mat.set_shader_parameter("ink", ink)
	mat.set_shader_parameter("aspect", _focus.size.y / maxf(_focus.size.x, 1.0))
	_focus.visible = true
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("amount", v), now, amount, time)
	if amount <= 0.0:
		tw.tween_callback(_focus.hide)


func aim_focus(at: Vector3) -> void:
	_focus.material.set_shader_parameter("center", rig.unproject_position(at) / _focus.size)


## Quadro de impacto: o vazio vira cor e o desenho vira preto por um instante.
func invert(ink: Color, seconds: float) -> void:
	if not Prefs.flash:
		return
	_invert.material.set_shader_parameter("ink", ink)
	_invert.visible = true
	await get_tree().create_timer(seconds, false, false, true).timeout
	_invert.visible = false


## Camera lenta: segura em "speed" por "hold" segundos reais e volta ao normal.
func slow(speed: float, hold: float, back := 0.16) -> void:
	if _slow != null:
		_slow.kill()
	Engine.time_scale = speed
	_slow = create_tween().set_ignore_time_scale()
	_slow.tween_interval(hold)
	_slow.tween_method(func(v: float): Engine.time_scale = v, speed, 1.0, back)
