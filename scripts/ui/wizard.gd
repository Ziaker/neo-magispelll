class_name Wizard
extends DrawnFoe
## O Mago do outro lado da mesa: os quinze gestos que o criador aprovou em 25/12/2026, quadro a quadro, como sairam do Blender
## (quadros_mesa.py em prototypes/visual_base/tools/mago_volume, e tools/empacota_mago_mesa.py). O corpo dele se dobra e muda de
## forma; por isso sao quadros, e nao um esqueleto como nos outros tres. O AnimationPlayer so conta o tempo de cada gesto.

const FPS := 60.0
const UNIT := 141.0                    ## pixels do quadro em uma unidade do desenho
const GROW := 0.83                     ## a mesma proporcao com o Anjo que nos videos aprovados: 188 pixels por unidade contra 226
const MID := Vector2(6, 79.5)          ## o meio dele parado, contado do meio do quadro
const OLD := Vector2(-324, -324)       ## o canto dos quadros do Susto e da Gargalha, que ja estavam no jogo (mage.gd)
const SHARDS := [9, 6, 4]              ## em quantos cacos se parte cada peca: copa, aba e estrela
const LETS_GO := [1.35, 1.35, 1.46]    ## quando ele solta a carta em cada lancamento
const HITS := 1.13                     ## quando a estrela arremessada chega em voce
const CUT := 0.12                      ## um gesto largado no meio some neste tempo, enquanto o outro ja comeca

var _clips := {}                       ## gesto -> quadros, canto e, nos lancamentos, a carta
var _sheets: Array[MeshInstance3D] = []  ## a folha do gesto e a do que foi largado
var _tex: Array[ImageTexture] = []
var _cuts := [[], []]                  ## tamanho, canto e escala com que cada folha esta posta
var _play: Resource                    ## so entra na memoria quando ele joga; preso aqui, o proximo Mago nao o le de novo
var _reel := Quadros.new()
var _calm: Image                       ## ele parado, para depois dos cacos
var _stale := false                    ## escondido, a folha ficou para tras
var _clip := ""
var _at := -1
var _gone := INF                       ## ha quanto tempo o outro gesto foi largado


func setup(camera: Rig) -> Enemy:
	rig = camera
	scale = Vector3.ONE * SIZE
	_model = Node3D.new()
	add_child(_model)
	_play = Quadros.fetch(Quadros.MESA)
	for clip in _play.get_meta_list():
		if clip != &"pecas":
			_clips[String(clip)] = _play.get_meta(clip)
	for clip: String in Mage.CLIPS:
		_clips[clip] = {"frames": Mage.film().get_meta(Mage.CLIPS[clip]), "from": OLD, "scale": 1.0, "card": []}
	for i in 2:
		var sheet := MeshInstance3D.new()
		sheet.mesh = QuadMesh.new()
		sheet.material_override = Kit.material("mago", {"ink": Kit.ACCENT[1], "paper": Kit.VOID, "reveal": _reveal})
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.extra_cull_margin = 1000.0
		_model.add_child(sheet)
		_sheets.append(sheet)
		_mats.append(sheet.material_override)
		_tex.append(ImageTexture.new())
	_sheets[1].visible = false
	for piece: Array in _play.get_meta("pecas"):
		var line := PackedVector2Array()
		for p: Array in piece:
			line.append((Vector2(p[0], p[1]) - MID) / UNIT)
		_parts.append(line)
	_box = Rect2(_parts[0][0], Vector2.ZERO)
	for part in _parts:
		for p in part:
			_box = _box.expand(p)
	var book := AnimationLibrary.new()
	for clip: String in _clips:
		var time := Animation.new()
		time.length = (_clips[clip].frames.size() - 1) / FPS
		if clip in ["idle", "look"]:
			time.loop_mode = Animation.LOOP_LINEAR
		book.add_animation(clip, time)
	_anim = AnimationPlayer.new()
	add_child(_anim)
	_anim.add_animation_library("", book)
	_anim.play("idle")
	_show()
	return self


## Recomeca o gesto mesmo que seja o que ja esta tocando.
func _leave_for(clip: String, _time_back: float) -> void:
	_anim.stop(true)
	_anim.clear_queue()
	_anim.play(clip)
	_clip += " "


## O quadro de agora. Quem foi largado no meio se apaga por cima do gesto novo.
func _show() -> void:
	var clip := String(_anim.current_animation)
	if clip == "":
		return
	var frames: Array = _clips[clip].frames
	var at := clampi(int(_anim.current_animation_position * FPS + 0.01), 0, frames.size() - 1)
	if clip == _clip and at == _at:
		return
	if clip != _clip:
		var was := _clip.strip_edges()
		if was != "" and _at > 2 and _at < _clips[was].frames.size() - 3:
			if _stale:
				_draw_now(was)
			_turn_page()
		_clip = clip
	_at = at
	_stale = not is_visible_in_tree()
	if not _stale:
		_draw_now(clip)
		_ask_ahead(clip)


## Escondido, so a conta do gesto anda; ao aparecer, a folha ja mostra o quadro dele.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _stale and _at >= 0 and is_visible_in_tree():
		_draw_now(_clip.strip_edges())


func _exit_tree() -> void:
	_reel.drop()


func _draw_now(clip: String) -> void:
	_stale = false
	_draw_frame(_reel.take(clip, _at, _clips[clip].frames[_at]), _clips[clip].from, _clips[clip].scale)


## Os proximos quadros do gesto; o parado e o de olhar recomecam, e os outros acabam no parado.
func _ask_ahead(clip: String) -> void:
	var loops := clip == "idle" or clip == "look"
	var into := clip if loops else "idle"
	var last: int = _clips[clip].frames.size() - (1 if loops else 0)
	var wanted := []
	for n in _reel.next():
		var i := _at + n
		if i < last:
			wanted.append([clip, i, _clips[clip].frames[i]])
		else:
			wanted.append([into, i - last, _clips[into].frames[i - last]])
	_reel.ask(wanted)


func _draw_frame(image: Image, corner: Vector2, shrunk := 1.0) -> void:
	var size := Vector2(image.get_size())
	if Vector2(_tex[0].get_size()) != size:
		_tex[0].set_image(image)
	else:
		_tex[0].update(image)
	var old: Array = _cuts[0]
	if old.size() == 3 and old[0] == size and old[1] == corner and old[2] == shrunk:
		return
	_cuts[0] = [size, corner, shrunk]
	var from := (corner - MID) / UNIT
	size /= UNIT * shrunk
	_sheets[0].mesh.size = size
	_sheets[0].position = Vector3(from.x + size.x * 0.5, -from.y - size.y * 0.5, 0)
	_sheets[0].material_override.set_shader_parameter("quadro", _tex[0])
	_sheets[0].material_override.set_shader_parameter("part", Vector4(from.x / 2.6 + 0.5, from.y / 2.6 + 0.5, size.x / 2.6, size.y / 2.6))


## A folha de agora passa a ser a que se apaga, por cima de uma nova.
func _turn_page() -> void:
	_sheets.reverse()
	_tex.reverse()
	_cuts.reverse()
	for i in 2:
		_sheets[i].material_override.render_priority = i
		_sheets[i].material_override.set_shader_parameter("fade", 1.0)
		_sheets[i].visible = true
	_gone = 0.0


## Os cacos remontam o chapeu parado; dali ele entra no gesto que ja esta tocando.
func mended() -> void:
	if _calm == null:
		_calm = Quadros.decode(Mage.film().get_meta("repouso")[0])
	_draw_frame(_calm, OLD)
	_turn_page()
	_at = -1
	_show()


## Ele olha com o gesto, e nao virando: uma folha virada pareceria papelao.
func _keep_in_room() -> void:
	var stage := (get_parent() as Node3D).global_transform
	var eye := rig.goal
	var home := eye.affine_inverse() * stage.origin
	_unit = PX * _size() * Rig.HALF * -home.z / 540.0
	var squash := stage.basis.get_scale()
	_model.global_transform = Transform3D(eye.basis.orthonormalized() * Basis.from_scale(Vector3(_unit * squash.x, _unit * squash.y, _unit)), stage.origin)


func _process(delta: float) -> void:
	_show()
	_keep_in_room()
	if _gone < CUT:
		_gone += delta
		_sheets[1].material_override.set_shader_parameter("fade", clampf(1.0 - _gone / CUT, 0.0, 1.0))
		_sheets[1].visible = _gone < CUT
	if _held != null:
		_place_held(delta)


func _span(view: Transform3D) -> Rect2:
	var world := _model.global_transform
	var out := Rect2(rig.px_from(view, world * Vector3(_box.position.x, -_box.position.y, 0)), Vector2.ZERO)
	return out.expand(rig.px_from(view, world * Vector3(_box.end.x, -_box.end.y, 0)))


func _release(version: int) -> float:
	return LETS_GO[version]


## A carta vai na ponta da copa ou na borda da aba, onde o desenho a tinha.
func _place_held(delta: float) -> void:
	var track: Array = _clips[_clip.strip_edges()].card
	if track.is_empty():
		return
	var at: Array = track[_at]
	var spot := _model.global_transform * Vector3((at[0] - MID.x) / UNIT, -(at[1] - MID.y) / UNIT, 0)
	var size := maxf(at[2], 0.001) * CARD * _unit
	_held.global_transform = Transform3D((rig.goal.basis * Basis(Vector3.BACK, at[3]) * Basis(Vector3.UP, PI)).scaled_local(Vector3.ONE * size), spot)
	_held.follow(rig.px_from(rig.goal, spot), -at[3], delta)


func shards(part: PackedVector2Array) -> int:
	return SHARDS[_parts.find(part)]


func _size() -> float:
	return GROW


func blow(side: int) -> Array:
	return ["damage", 0.05] if side == 1 else ["attack", HITS]
