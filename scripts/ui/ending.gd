class_name Ending
extends SpellFx
## A tela de fim, "Mesa Erguida": o tampo inteiro se levanta e vira o placar, com o resumo da partida e tres botoes riscados nele.
## Vitoria: a mesa sobe reta e se inclina para longe, toda na sua cor, e o oponente chora atras dela.
## Derrota: ele a tomba para cima de voce, torta e rachada, na cor dele, e ri por cima.
## Nenhum som de carta toca aqui: so o do fim da partida.
## Na Revanche ela deita de volta e a partida nova comeca; para a escolha de personagem e para o titulo, o giz se apaga.

signal chosen(which: int)
signal landed

enum {REMATCH, CHARACTERS, TITLE}

const LABELS := ["Revanche", "Escolher Personagens", "Voltar ao título"]
const HAND := preload("res://assets/fonts/Giz.ttf")  ## a palavra e sempre a giz, qualquer que seja a fonte equipada
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  ## deitada no tampo, com o alto da letra para longe
const ROWS := [0.68, 1.69, 2.70]       ## o meio de cada botao, no tampo
const BAR := Vector2(2.06, 0.43)
const WORD_Z := -2.76
const DATA := [Vector2(-1.10, -1.86), Vector2(1.10, -1.86), Vector2(-1.10, -0.70), Vector2(1.10, -0.70)]  ## o numero de cada dado; o nome fica embaixo
const NAME_Z := 0.46
const RISE := 0.08                     ## a mesa comeca a subir
const LANDS := [0.62, 0.56]            ## e trava em pe, na vitoria e na derrota
const READY := 2.3                     ## daqui em diante os botoes respondem
const BACK := 0.60                     ## e isto depois do toque, tudo o que era da tela ja saiu
const LIE := 0.60                      ## tempo de a mesa deitar de volta

var won := true
var pressed := -1
var facts := {}                        ## turnos, vidas de quem venceu, combates de cada um e o seu maior golpe
var _pressed_at := INF
var _closing := -1.0                   ## ha quanto tempo a mesa deita; negativo = ainda nao
var _foe: Enemy
var _board: ShaderMaterial
var _hold := Control.new()
var _word: ChalkWord
var _said: Array[ChalkWord] = []       ## numero e nome de cada dado, na ordem em que aparecem
var _texts: Array[ChalkWord] = []
var _home := Vector2.ZERO              ## onde ele estava quando a mesa subiu
var _to_make: Array[Callable] = []     ## as palavras que ainda nao foram montadas
var _faded := {}                       ## as placas, e o quanto cada uma aparecia
var _inks: Array[Color] = []           ## as cores dos quatro montes


## O resumo da partida que acabou, tirado das regras.
static func summary(engine: MatchEngine) -> Dictionary:
	var out := {"turnos": engine.state.turn, "vidas": engine.state.players[engine.state.winner].lives, "combates": [0, 0], "golpe": 0}
	for e: Dictionary in engine.events:
		if e.type == "combat_resolved":
			if e.winner >= 0:
				out.combates[e.winner] += 1
			out.golpe = maxi(out.golpe, e.values[0])
	return out


func open(main: Node3D, winner: int, about: Dictionary) -> int:
	won = winner == 0
	facts = about
	_foe = main.enemy
	_home = main.rig.to_px(main.stand.global_position)
	main._close_menus()
	main.add_child(_hold_layer())
	_take_table(main)
	_write(main.arena)
	_sweep(main)
	_open(main, winner, {"fim": INF, "gesto": 0.05})
	return await chosen


func _hold_layer() -> CanvasLayer:
	var over := CanvasLayer.new()
	over.layer = 2
	_hold.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hold.gui_input.connect(_touch)
	over.add_child(_hold)
	return over


## O tampo ganha o material daqui, igual ao do jogo ate alguem mexer nele.
func _take_table(main: Node3D) -> void:
	var boxes := PackedVector4Array()
	for z: float in ROWS:
		boxes.append(Vector4(0.0, z, BAR.x, BAR.y))
	_board = Kit.material("placar", {"paper": Kit.VOID, "half_size": Arena.HALF, "slot_x": Arena.SLOT_X, "row_z": Arena.ROW_Z, "mark": PackedFloat32Array([0, 0, 0, 0, 0, 0]),
			"boxes": boxes, "box_on": PackedFloat32Array([0, 0, 0]), "box_lit": PackedFloat32Array([0, 0, 0]), "clear_a": Vector4(0.0, -1.65, 2.15, 1.72),
			"ink_near": Kit.PRIMARY[0], "ink_far": Kit.PRIMARY[1]})
	main.arena._whole.material_override = _board
	main.arena._whole.visible = true
	main.arena._broken.visible = false


func _write(on: Node3D) -> void:
	_word = _lay(on, Lang.say("VITÓRIA" if won else "DERROTA"), Vector2(0.0, WORD_Z), 1.62, Kit.ACCENT[0 if won else 1], 4.0, 0.018, HAND)
	var lives: String = ("sua vida" if facts.vidas == 1 else "suas vidas") if won else ["do Mago", "da Besta", "do Anjo", "do Mosqueteiro"][on.get_parent().role(1)]
	var texts := [[str(facts.turnos), "turno" if facts.turnos == 1 else "turnos"], ["", lives],
			[Lang.say("%d a %d") % facts.combates, "combates"], [str(facts.golpe), "seu maior golpe"]]
	for i in 4:
		if texts[i][0] != "":
			_said.append(_lay(on, texts[i][0], DATA[i], 0.72, Kit.CREAM, 1.9, 0.012))
		_said.append(_lay(on, Lang.say(texts[i][1]), DATA[i] + Vector2(0, NAME_Z), 0.36, Kit.CREAM, 1.95, 0.004))
	for i in 3:
		_texts.append(_lay(on, Lang.say(LABELS[i]), Vector2(0.0, ROWS[i]), 0.49, Kit.CREAM, 3.80, 0.006))


func _lay(on: Node3D, text: String, at: Vector2, em: float, ink_: Color, room: float, thick := 0.0, font: Font = null) -> ChalkWord:
	var w := ChalkWord.new()
	w.visible = false
	_to_make.append(w.make.bind(text, em, ink_, font if font != null else Kit.FONT, room, thick))
	on.add_child(w)
	w.transform = Transform3D(FLAT, Vector3(at.x, 0.025, at.y))
	return w


## As placas se apagam; baralho e lugares dos montes tambem, e a Revanche os devolve.
func _sweep(main: Node3D) -> void:
	for n: Node in main.ui.get_children():
		if n is CanvasItem:
			_faded[n] = n.modulate.a
			main.create_tween().tween_property(n, "modulate:a", 0.0, 0.25)
	for m: ShaderMaterial in main.arena._piles:
		_inks.append(m.get_shader_parameter("ink"))
	_piles(main, false)
	main.create_tween().tween_callback(main.ui.hide).set_delay(0.27)  # e com ela o tambor do Mosqueteiro


func _piles(main: Node3D, on: bool) -> void:
	for c: Card in main.tabletop._layers:
		c.tween_param("burn", 1.0 if on else 0.0, 0.0 if on else 1.0, 0.30)
	for i in 4:
		var m: ShaderMaterial = main.arena._piles[i]
		main.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("ink", Kit.VOID.lerp(_inks[i], v)), 0.0 if on else 1.0, 1.0 if on else 0.0, 0.30)
	for n: Node in main.arena.get_children():
		if n is MeshInstance3D and n.material_override in main.arena._piles:
			if on:
				n.visible = true
			else:
				main.create_tween().tween_callback(n.hide).set_delay(0.32)


## O Venceu ou o Perdeu dele.
func gesture() -> void:
	_foe.finale(1 if won else 0)


# --------------------------------------------------------------------- quadro

func _part(from: float, time: float) -> float:
	return clampf((t - from) / time, 0.0, 1.0)


## 1 a 0 depois do toque.
func _left(delay := 0.25, time := 0.35) -> float:
	return 1.0 - clampf((t - _pressed_at - delay) / time, 0.0, 1.0)


## A mesa em pe, de frente para quem ve: "lean" positivo a deita para longe, negativo a traz para cima de voce.
func _standing(at: Vector2, deep: float, lean: float, roll: float) -> Transform3D:
	return rig.goal * Transform3D(Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, deg_to_rad(90.0 - lean)), rig.at(at, deep))


func step() -> void:
	if not _to_make.is_empty():
		_to_make.pop_front().call()  # uma palavra por quadro: juntas travariam a tela, e a primeira so aparece bem depois
	if _closing >= 0.0:
		_closing += get_process_delta_time()
	var back := smoothstep(0.0, 1.0, clampf(_closing / LIE, 0.0, 1.0))
	var stays := _left()
	_foe.room = Enemy.ANYWHERE
	_foe._param("front", 0.0 if back < 1.0 else 99.0)  # ele fica atras da mesa
	_raise(back)
	_paint(back, stays)
	_tell(stays)
	if not won and stays > 0.4:
		_cracks()
	# Ele chora atras da borda, ou ri por cima dela.
	var top := rig.to_px(game.arena.global_transform * Vector3(0, 0, -Arena.HALF.y))
	var tall: bool = game.foe == 3  # o Mosqueteiro e mais alto: menor e mais acima, o mosquete dele nao fica atras da mesa
	var up := (185.0 if tall else 150.0) if won else (275.0 if tall else 235.0)
	var u := smoothstep(0.0, 1.0, _part(RISE, 0.5))
	if pressed < 0 or _closing < 0.0:
		var size := lerpf(1.0, (1.45 if won else 2.25) * (0.78 if tall else 1.0), u)
		game.stand.global_transform = Transform3D(rig.goal.basis.scaled_local(Vector3.ONE * size), rig.goal * rig.at(_home.lerp(Vector2(540, top.y - up), u), 18.0))
	if once("bate", LANDS[0 if won else 1]):  # a mesa trava e a palavra comeca: e aqui que cai o som do fim
		landed.emit()
		fx.sfx("victory" if won else "defeat", 1.0, -2.0)
		if not won:
			rig.shake(0.10, 0.22)


func _raise(back: float) -> void:
	var goal: Transform3D
	var k: float
	if won:
		k = smoothstep(0.0, 1.0, _part(RISE, 0.58))
		goal = _standing(Vector2(540, 1178), 5.22, 15.0 - sin(PI * _part(RISE + 0.46, 0.45)) * 2.5 + sin(t * 0.9) * 0.4, 0.0)
	else:
		k = pow(_part(RISE, 0.48), 2.2)  # cai com o peso dela
		var after := t - RISE - 0.48
		var rock := sin(after * 9.0) * 5.0 * exp(-after * 4.2) if after > 0.0 else 0.0
		goal = _standing(Vector2(540, 1296), 4.98, -11.0 - rock, deg_to_rad(-2.6))
	k *= 1.0 - back
	var lift := sin(PI * k) * (0.5 if won else 0.2)
	game.arena.global_transform = Transform3D(Basis(Quaternion.IDENTITY.slerp(goal.basis.get_rotation_quaternion(), k)), Vector3.ZERO.lerp(goal.origin, k) + Vector3.UP * lift)


## A cor de quem venceu toma a metade do outro, os slots se apagam e os botoes sao riscados. "back" desfaz tudo.
func _paint(back: float, stays: float) -> void:
	var take := _part(RISE, 0.40) * (1.0 - back)
	var clean := _part(0.0, 0.30) * (1.0 - back)
	for side in 2:
		_board.set_shader_parameter(["ink_near", "ink_far"][side], Kit.PRIMARY[side].lerp(Kit.PRIMARY[0 if won else 1], take))
	_board.set_shader_parameter("old_slots", 1.0 - clean)
	_board.set_shader_parameter("mid", 1.0 - clean)
	_board.set_shader_parameter("cleared", _part(0.35, 0.3) * (1.0 - back))
	_board.set_shader_parameter("focus", lerpf(lerpf(0.25, 1.0 if won else 0.62, stays), 1.0, back))
	_board.set_shader_parameter("shade_near", maxf(1.0 - _part(RISE, 0.45), back))
	_board.set_shader_parameter("gone", 1.0 - _left(BACK, 0.35) if pressed in [CHARACTERS, TITLE] else 0.0)
	var on := PackedFloat32Array()
	var lit := PackedFloat32Array()
	for i in 3:
		var keeps := stays if i != pressed else _left(0.55, 0.30)
		on.append(_part(1.55 + i * 0.14, 0.35) if keeps > 0.5 else 0.0)
		lit.append(1.0 if i == pressed else 0.0)
		_texts[i].draw_to(_part(1.65 + i * 0.14, 0.40))
		_texts[i].param("gone", 1.0 - keeps)
	_board.set_shader_parameter("box_on", on)
	_board.set_shader_parameter("box_lit", lit)


func _tell(stays: float) -> void:
	_word.draw_to(_part(LANDS[0 if won else 1], 0.50))
	_word.param("gone", 1.0 - stays)
	for i in _said.size():
		_said[i].draw_to(_part(1.0 + i * 0.08, 0.20))
		_said[i].param("gone", 1.0 - stays)
	if stays > 0.4:
		for i in 3:
			_heart(Vector2(DATA[1].x + (i - 1) * 0.60, DATA[1].y - 0.04), 0.25, i < facts.vidas, _part(1.08 + i * 0.10, 0.28), i)


## Cheio = contorno e riscos; vazio = so o contorno, apagado e rasurado.
func _heart(at: Vector2, r: float, full: bool, drawn: float, salt: int) -> void:
	if drawn <= 0.0:
		return
	var xf: Transform3D = game.arena.global_transform * Transform3D(FLAT, Vector3(at.x, 0.03, at.y))
	var rng := dice(salt * 9 + 1)
	var shape := Shapes.heart(r, 36)
	var line := PackedVector3Array()
	for i in int(36 * minf(drawn * 1.6, 1.0)) + 1:
		var p := shape[i % 36]
		line.append(xf * Vector3(p.x + rng.randf_range(-0.02, 0.02) * r, -p.y + rng.randf_range(-0.02, 0.02) * r, 0.0))
	ribbon(line, 5.0, ink(0.1 if full else 0.0, 1.0 if full else 0.42), 2.0)
	var more := clampf(drawn * 2.0 - 1.0, 0.0, 1.0)
	if full:
		for k in int(7 * more):  # riscos em diagonal, presos no contorno
			var o := (-0.72 + k * 0.24) * r
			for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(o - 0.45 * r, -0.45 * r) * 1.8, Vector2(o + 0.45 * r, 0.45 * r) * 1.8]), shape):
				ribbon(PackedVector3Array([xf * Vector3(piece[0].x, -piece[0].y, 0), xf * Vector3(piece[-1].x, -piece[-1].y, 0)]), 4.5, ink(0.1), 2.0)
	elif more > 0.0:
		ribbon(PackedVector3Array([xf * Vector3(-r * 0.9, -r * 0.7, 0), xf * Vector3(r * 0.9, r * 0.75, 0)]), 4.5, ink(0.0, 0.42), 2.0)


## A rachadura desce pelos cantos de onde ele a segurou, sem passar pelas letras.
func _cracks() -> void:
	var grown := 1.0 - pow(1.0 - _part(LANDS[1], 0.35), 3.0)
	for path: Array in [[-1.05, -3.52, -1.22, -3.38, -1.08, -3.28, -1.34, -3.18], [-1.22, -3.38, -1.60, -3.30], [1.35, -3.52, 1.52, -3.36, 1.38, -3.24, 1.72, -3.14, 2.02, -3.20], [2.38, 3.02, 2.24, 3.18, 2.30, 3.34, 2.02, 3.52]]:
		var line := PackedVector3Array()
		var n := path.size() / 2
		for i in n:
			if i <= grown * n:
				line.append(game.arena.global_transform * Vector3(path[i * 2], 0.02, path[i * 2 + 1]))
		ribbon(line, 9.0, hollow(), 1.0)
		ribbon(line, 4.5, ink(0.45), 1.0, false, true)


# ---------------------------------------------------------------------- toque

## Os quatro cantos de um botao na tela de verdade.
func corners(i: int) -> PackedVector2Array:
	var off := (get_viewport().get_visible_rect().size - Vector2(1080, 1920)) * 0.5
	var out := PackedVector2Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(rig.to_px(game.arena.global_transform * Vector3(c.x * BAR.x, 0.0, ROWS[i] + c.y * (BAR.y + 0.05))) + off)
	return out


func _touch(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or t < READY or pressed >= 0:
		return
	for i in 3:
		if Geometry2D.is_point_in_polygon(e.position, corners(i)):
			pressed = i
			_pressed_at = t
			await fx.wait(0.30)
			_foe.appear(false, 0.28)
			await fx.wait(0.27)
			game.stand.visible = false  # apagado, dele ainda sobrariam uns riscos do alto
			await fx.wait(BACK - 0.32)
			chosen.emit(i)
			return


# ---------------------------------------------------------------------- saida

## A tela acabou: na Revanche a mesa deita e tudo volta ao lugar; para as outras ela ja se apagou, e quem redesenha e a proxima.
func close() -> void:
	game.stand.global_transform = game._stand_xf()
	game.stand.visible = true
	if pressed == REMATCH:
		_closing = 0.0
		game.enemy.appear(true, 0.40)
		await fx.wait(LIE * 0.6)
		_piles(game, true)
		game.ui.visible = true
		for n: CanvasItem in _faded:
			game.create_tween().tween_property(n, "modulate:a", _faded[n], 0.25)
		await fx.wait(LIE * 0.4 + 0.05)
	else:
		for i in 4:  # na hora: o titulo ja vai pinta-los com a cor de quem ele sortear
			game.arena._piles[i].set_shader_parameter("ink", _inks[i])
		for n: Node in game.arena.get_children():
			if n is MeshInstance3D and n.material_override in game.arena._piles:
				n.visible = true
		for c: Card in game.tabletop._layers:
			c.param("burn", 0.0)
		game.arena.visible = false
		for n: CanvasItem in _faded:
			n.modulate.a = _faded[n]
		game.ui.visible = false
	set_process(false)
	_foe._param("front", 99.0)
	game.arena.global_transform = Transform3D.IDENTITY
	game.arena._whole.material_override = game.arena._mat
	game._give_room(true)
	for w: ChalkWord in [_word] + _said + _texts:
		w.queue_free()
	_hold.get_parent().queue_free()
	queue_free()
