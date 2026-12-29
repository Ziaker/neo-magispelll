class_name Keywords
extends Node3D
## Palavras-chave: selos coloridos na borda da carta dizem em que estado ela esta. Segurar a carta a traz para perto
## e explica cada um. Uma palavra nova e so mais uma linha em WORDS, um desenho na folha e um caso em _words_of.

enum {REVEALED, ACE, LOCKED, PROTECTED, FUSED, SPOT_UP, SPOT_DOWN, FURY}
## Nome, explicacao e cor. A ordem e a dos desenhos em selos.png.
const WORDS := [
	["Revelada", "O oponente também vê esta carta.", Color("3FE0D0")],
	["Ás Transformado", "Este valor foi copiado de outra carta.", Color("6CD67A")],
	["Trancada", "Esta magia não pode ser ativada até a próxima Compra.", Color("F0A92E")],
	["Proteção Divina", "Magias do oponente não podem mirar esta carta.", Color("FF9BD5")],
	["Fusão", "Nasceu da soma de duas cartas da mão.", Color("B184FF")],
	["Spotlight +", "O número está em destaque: vale ×3.", Color("F4EC4A")],
	["Spotlight –", "O número está em destaque: vale 1.", Color("9BA0B5")],
	["Fúria Selvagem", "O valor desta carta dobra neste turno.", Color("FF7A2F")]]
## Sem regra no jogo ainda: o Glossario nao as mostra. Quando a regra existir, basta tirar a palavra daqui.
const WAITING := [FUSED, SPOT_UP, SPOT_DOWN]
const SHEET := preload("res://assets/cards/selos.png")
const HOLD := 0.30             ## segundos com o dedo parado ate a carta vir
const DEEP := 0.42             ## a que distancia da camera, em maos, ela fica
const SHADE := 0.93
const BIG := 1.30              ## na mesa os selos sao maiores, porque a carta esta longe

var later := Callable()        ## o que um toque curto nesta carta faria: espera o dedo sair, para ver se nao e um toque longo
var rows := {}                 ## poses da carta em cada trecho, para o Motion Lens
var recording := false

var _game: Node3D
var _worn := {}                ## carta: {words, seals, face, big, back}
var _notes: Array[Control] = []
var _sheet := CanvasLayer.new()
var _shade := MeshInstance3D.new()
var _open: Card
var _home: Transform3D
var _front := 0.0
var _busy := false             ## a carta esta indo ou vindo
var _down := 0.0               ## ha quanto tempo o dedo esta parado
var _used := false             ## este toque ja abriu uma carta
var _heard := -1               ## quadro do ultimo som: varios selos juntos fazem um so
var _leg := ""


func setup(main: Node3D) -> Keywords:
	_game = main
	return self


func _ready() -> void:
	_sheet.layer = 4
	add_child(_sheet)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(Kit.VOID, 0.0)
	m.render_priority = 100
	_shade.mesh = QuadMesh.new()
	_shade.mesh.size = Vector2(20, 20)
	_shade.material_override = m
	_shade.position.z = -_game.HAND_DEPTH * (DEEP + 0.10)
	_shade.visible = false
	_game.rig.add_child(_shade)


func _process(delta: float) -> void:
	for c: Variant in _worn.keys():
		if not is_instance_valid(c):
			_worn.erase(c)
	if _game._spell == null and not _game.numeral.busy:  # quem esta no meio de uma magia ganha o selo quando ela acaba
		_look()
	if _leg != "" and recording:
		rows.get_or_add(_leg, []).append(_open.global_transform)
	if not _game.pointer_down:
		_down = 0.0
		_used = false
		if _open != null and not _busy:
			_close()
		return
	_down = 0.0 if _game.drag_pos.distance_to(_game.press_pos) > 24.0 else _down + delta
	if _down >= HOLD and not _used and _open == null and _free():
		var c := _card_at(_game.press_pos)
		if c != null:
			_used = true
			_bring(c)


## Nada pode estar acontecendo com as cartas enquanto uma e explicada.
func _free() -> bool:
	return _game.phase in [_game.Phase.STRATEGY, _game.Phase.PICK, _game.Phase.DRAW] and _game._spell == null and _game._held.is_empty() and _game._raised.is_empty() \
			and not _game._acting and _game._flying == 0 and _game._deals.is_empty() and not _game.numeral.busy


## Com selo, a carta so responde ao toque quando o dedo sai.
func after(c: Card, what: Callable) -> void:
	if has(c):
		later = what
	else:
		what.call()


## O dedo saiu sem abrir nada.
func tap() -> void:
	var what := later
	later = Callable()
	if what.is_valid():
		what.call()


## A carta volta do Cemiterio, onde perdeu os selos: eles se carimbam de novo.
func forget(c: Card) -> void:
	_worn.erase(c)


func has(c: Card) -> bool:
	return _worn.has(c)


## As palavras que o jogador ve agora em alguma carta, nas duas maos e nos dois campos.
func in_sight() -> Array[int]:
	var out: Array[int] = []
	var rows: Array = [_game.hand, _game.foe_hand] + _game.field + _game.extra
	for row: Array in rows:
		for c: Card in row:
			for one: Card in [] if c == null else [c] + c.mates:
				if _worn.has(one):
					out.append_array(_worn[one].words)
	return out


# ----------------------------------------------------------------------- selos

func _look() -> void:
	for c: Card in _worn:  # virada para o combate: os selos do verso passam para a face
		if _worn[c].back and not c.concealed:
			_wear(c, _worn[c].words, _worn[c].big, false)
	var players: Array = _game.engine.state.players
	for side in 2:
		for c: Card in _game.hand if side == 0 else _game.foe_hand:
			if _still(c) and c != _game.dragging:
				_wear(c, _words_of(c, players[side].find_in_hand(c.id) if c.id >= 0 else null, false), 1.0, false)
		for s in 3:
			var slot: FieldSlot = players[side].field[s]
			var main: Card = _game.field[side][s]
			if main != null and _still(main) and main.is_in_group("field"):
				_wear(main, _words_of(main, slot.main, players[side].protected_slots.has(s)), BIG, main.concealed)
			var pile: Array[Card] = _game.pile(side, s)
			for i in pile.size():
				var over := pile[i]
				if _still(over) and over.is_in_group("field"):
					_wear(over, _words_of(over, slot.horizontals[i] if i < slot.horizontals.size() else null, false), BIG, over.concealed)


func _still(c: Card) -> bool:
	return not (_game._held.has(c) or _game._raised.has(c) or _game._deals.has(c))


## De baixo para cima. Fusao e Spotlight esperam as regras deles.
func _words_of(c: Card, data: CardData, protected: bool) -> Array[int]:
	var out: Array[int] = []
	if data != null and data.locked:
		out.append(LOCKED)
	if protected:
		out.append(PROTECTED)
	if data != null and data.modifiers.any(func(m: Dictionary) -> bool: return m.source == "besta"):
		out.append(FURY)
	if c.revealed:
		out.append(REVEALED)
	if c.rank == 0 and c.copied > 0:
		out.append(ACE)
	return out


## "back": a carta esta oculta na mesa, e o selo vai no verso, que e o que se ve.
func _wear(c: Card, words: Array[int], big: float, back: bool) -> void:
	if not _worn.has(c):
		if words.is_empty():
			return
		_worn[c] = {"words": [] as Array[int], "seals": {}, "big": big, "back": back}
	var now: Dictionary = _worn[c]
	if now.words == words and now.big == big and now.back == back:
		return
	for w: int in now.words:
		if not w in words:
			_peel(c, now.seals[w])
			now.seals.erase(w)
	var fresh := 0
	for i in words.size():
		var at := Vector2(-0.42, -0.52 + i * 0.27 * big)
		var turn := Basis(Vector3.UP, PI) if back else Basis.IDENTITY
		var place := turn * Vector3(at.x, at.y, 0.024 + 0.004 * i)
		if now.seals.has(words[i]):
			var q: MeshInstance3D = now.seals[words[i]]
			q.material_override.set_shader_parameter("mid", at)
			q.rotation.y = PI if back else 0.0
			if now.back != back:  # troca de lado sem atravessar a carta
				q.position = place
			var tw := q.create_tween().set_parallel()
			tw.tween_property(q, "position", place, 0.12)
			tw.tween_property(q, "scale", Vector3.ONE * big, 0.12)
			continue
		var q := MeshInstance3D.new()
		q.mesh = QuadMesh.new()
		q.mesh.size = Vector2.ONE * 0.29
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.material_override = Kit.material("selo", {"sheet": SHEET, "cell": float(words[i]), "ink": WORDS[words[i]][2], "paper": Kit.VOID, "mid": at})
		q.position = place
		q.rotation.y = PI if back else 0.0
		c.seal(q)
		now.seals[words[i]] = q
		_stamp(c, q, big, fresh * 0.13)
		fresh += 1
	if words.is_empty():
		_worn.erase(c)
		return
	now.words = words
	now.big = big
	now.back = back


## Carimbado: cai grande, bate e a carta sente.
func _stamp(c: Card, q: MeshInstance3D, big: float, delay: float) -> void:
	q.visible = false
	var tw := q.create_tween()
	tw.tween_interval(delay + 0.001)
	tw.tween_callback(func() -> void: q.visible = true)
	q.scale = Vector3.ONE * big * 2.1
	tw.tween_property(q, "scale", Vector3.ONE * big * 0.90, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if c != _game.dragging:
			c.squash(1.05, 0.96, 0.18)
		if _heard != Engine.get_process_frames():
			_heard = Engine.get_process_frames()
			_game.fx.sfx("seal-stamp", 1.05, -5.0))
	tw.tween_property(q, "scale", Vector3.ONE * big, 0.10)


func _peel(c: Card, q: MeshInstance3D) -> void:
	var tw := q.create_tween()
	tw.tween_property(q, "scale", Vector3.ONE * 0.01, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(c.unseal.bind(q))


# ------------------------------------------------------------------ explicacao

## A carta com selo que esta debaixo do dedo.
func _card_at(p: Vector2) -> Card:
	var c: Card = _game._hand_at(p)
	if c != null:
		return c if has(c) else null
	for row: Array in [_game.extra, _game.field]:  # o reforco esta por cima
		for side in 2:
			for first: Card in row[side]:
				var stack: Array = [] if first == null else [first] + first.mates
				stack.reverse()  # o ultimo esta por cima
				for over: Card in stack:
					if not over.is_in_group("field"):
						continue
					var at: Vector3 = over.global_transform.affine_inverse() * _game._table_at(p)
					if absf(at.x) < Card.W * 0.5 and absf(at.y) < Card.H * 0.5:
						return over if has(over) else null
	for i in range(_game.foe_hand.size() - 1, -1, -1):
		var held: Card = _game.foe_hand[i]
		var off: Vector2 = (p - _game.rig.unproject_position(held.global_position)).abs()
		if off.x < _game.FOE_CARD * 0.5 and off.y < _game.FOE_CARD * 0.72:
			return held if has(held) else null
	return null


func _goal() -> Transform3D:
	var at := Vector2(330, 960)
	var d: float = _game.HAND_DEPTH * DEEP
	var a: Vector3 = _game.rig.at(at - Vector2(215, 0), d)
	var b: Vector3 = _game.rig.at(at + Vector2(215, 0), d)
	return _game.rig.goal * Transform3D(Basis().scaled(Vector3.ONE * a.distance_to(b)), _game.rig.at(at, d))


func _bring(c: Card) -> void:
	_open = c
	_busy = true
	later = Callable()
	_game.dragging = null
	_game._set_model(null)
	_game._drop_tail()
	_game.selected = null
	_game._close_choice()
	_game.arena.clear_marks()
	_game.toast.visible = false
	_game._held[c] = true
	c.forget()
	c.param("bend", 0.0)
	c.stretch(1.0, 1.0)
	# Da mao ela volta para o lugar dela, e nao para onde o dedo a tinha puxado.
	_home = _game.holder.global_transform * _game._hand_xf(_game.hand.find(c)).scaled_local(Vector3.ONE * _game.HAND_SCALE) if c in _game.hand else c.global_transform
	_front = c.front
	c.front = 0.0
	_game.fx.sfx("inspect-open", 1.0, -4.0)
	_shade.visible = true
	_dim(0.0, 1.0, 0.22)
	# Oculta, ela mostra o verso; de perto continua mostrando.
	var to := _goal()
	if _worn[c].back:
		to = to * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_leg = "vem_%d" % rows.size()
	var tw := create_tween()
	tw.tween_method(_fly.bind(c, c.global_transform, to, false), 0.0, 1.0, 0.34)
	await tw.finished
	_leg = ""
	if _game.pointer_down:
		_explain(c)
	_busy = false


func _close() -> void:
	var c := _open
	_busy = true
	_game.fx.sfx("card-flip", 1.0, -9.0)
	for n in _notes:
		n.create_tween().tween_property(n, "modulate:a", 0.0, 0.10)
	_dim(1.0, 0.0, 0.26)
	_leg = "volta_%d" % rows.size()
	var tw := create_tween()
	tw.tween_method(_fly.bind(c, c.global_transform, _home, true), 0.0, 1.0, 0.28)
	await tw.finished
	_leg = ""
	for n in _notes:
		n.queue_free()
	_notes.clear()
	_shade.visible = false
	c.front = _front
	_game._held.erase(c)
	_open = null
	_busy = false


## A mesa escurece pela cortina, e a mao, que fica na frente dela, pela propria carta.
func _dim(from: float, to: float, time: float) -> void:
	create_tween().tween_method(func(v: float) -> void: _shade.material_override.albedo_color.a = v, from * SHADE, to * SHADE, time)
	for c: Card in _game.hand:
		if c != _open:
			c.tween_param("dim", from * 0.8, to * 0.8, time)


## Sai rapido e chega devagar, com um arco curto para o lado de quem olha.
func _fly(v: float, c: Card, a: Transform3D, b: Transform3D, back: bool) -> void:
	var u := v * v * (3.0 - 2.0 * v) if back else 1.0 - pow(1.0 - v, 3.0)
	var bow: Vector3 = (_game.rig.goal.basis.x * 0.16 + _game.rig.goal.basis.z * 0.10) * a.origin.distance_to(b.origin)
	c.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)).scaled_local(a.basis.get_scale().lerp(b.basis.get_scale(), u)), a.origin.lerp(b.origin, u) + bow * sin(u * PI))


## Na mesma ordem em que os selos aparecem na carta.
func _explain(c: Card) -> void:
	var words: Array[int] = _worn[c].words
	var shift := Vector2(_game.vs.x - 1080.0, _game.vs.y - 1920.0) * 0.5
	for i in words.size():
		var word: Array = WORDS[words[i]]
		var box := Control.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet.add_child(box)
		box.add_child(icon(words[i], 112))
		var long := Kit.FONT.get_string_size(Lang.say(word[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x  # nome longo encolhe para caber em uma linha
		line(box, word[0], int(46 * minf(1.0, 322.0 / long)), Rect2(130, 4, 330, 60), word[2])
		line(box, word[1], 34, Rect2(130, 62, 320, 130), Color(Kit.CREAM, 0.8))
		var goal := Vector2(600, 740 + (words.size() - 1 - i) * 230) + shift
		box.position = goal - Vector2(90, 0)
		box.modulate.a = 0.0
		var tw := box.create_tween().set_parallel()
		tw.tween_property(box, "modulate:a", 1.0, 0.12).set_delay(0.07 * i)
		tw.tween_property(box, "position:x", goal.x, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.07 * i)
		_notes.append(box)


## O selo desenhado na interface.
static func icon(word: int, wide: float) -> TextureRect:
	var t := TextureRect.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture = AtlasTexture.new()
	t.texture.atlas = SHEET
	t.texture.region = Rect2(256 * word, 0, 256, 256)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = Vector2.ONE * wide
	t.material = Kit.material("selo2d", {"ink": WORDS[word][2]})
	return t


static func line(on: Control, t: String, fs: int, rect: Rect2, ink: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Kit.FONT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", ink)
	l.add_theme_constant_override("line_spacing", -2)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = rect.position
	l.size = rect.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(l)
	return l
