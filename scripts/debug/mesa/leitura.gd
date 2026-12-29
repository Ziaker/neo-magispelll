extends Keywords
## O Selo, estendido: segurar qualquer carta do campo que voce pode ver a traz para perto, com os selos de sempre e a conta do valor.
## A sua carta oculta vem de face para voce; a oculta do oponente continua como hoje: so com selo, de costas e sem conta.

const UP := Color("6CC47A")
const DOWN := Color("D45D4A")

var desk: Node3D               ## a opcao, que diz como a conta aparece
var held: Card                 ## a carta aberta
var used := false              ## este toque ja abriu uma carta
var _hidden := {}              ## as suas que vieram ocultas, para voltarem ocultas
var _crew: Array = []          ## as outras do slot que vem junto: [carta, lugar, profundidade]
var _round := 0


func reads(c: Card) -> bool:
	return has(c) or (c.is_in_group("field") and _place_of(c)[0] >= 0 and (c.side == 0 or not c.concealed))


## Lado e slot da carta no campo, ou [-1, -1].
func _place_of(c: Card) -> Array:
	for side in 2:
		for s in 3:
			if _game.field[side][s] == c or c in _game.pile(side, s):
				return [side, s]
	return [-1, -1]


func card_at(p: Vector2) -> Card:
	for row: Array in [_game.extra, _game.field]:
		for side in 2:
			for first: Card in row[side]:
				var stack: Array = [] if first == null else [first] + first.mates
				stack.reverse()
				for over: Card in stack:
					if over.is_in_group("field"):
						var at: Vector3 = over.global_transform.affine_inverse() * _game._table_at(p)
						if absf(at.x) < Card.W * 0.5 and absf(at.y) < Card.H * 0.5:
							return over
	return null


func _card_at(p: Vector2) -> Card:
	if _game._hand_at(p) == null:
		var c := card_at(p)
		if c != null:
			return c if reads(c) and desk.may_read() else null
	return super(p)


func _process(delta: float) -> void:
	super(delta)
	used = _used


func _bring(c: Card) -> void:
	var where := _place_of(c)
	_crew.clear()
	_hidden.clear()
	held = c
	if where[0] == 0 or where[0] == 1 and not c.concealed:
		if where[0] == 0 and c.concealed:
			_hidden[c] = true
			c.conceal(false)
		_crew = desk.crew(c, where[0], where[1])
	if not _worn.has(c):  # sem selo nenhum: a carta vem do mesmo jeito
		_worn[c] = {"words": [] as Array[int], "seals": {}, "big": BIG, "back": false}
	if _worn[c].back and not c.concealed:
		_wear(c, _worn[c].words, _worn[c].big, false)
	desk.reading(true)
	for m: Array in _crew:
		var one: Card = m[0]
		if one.concealed:
			_hidden[one] = true
			one.conceal(false)
		_game._held[one] = true
		m.append_array([one.global_transform, one.front])
		one.front = 0.0
		create_tween().tween_method(_fly.bind(one, one.global_transform, _game.rig.goal * m[1], false), 0.0, 1.0, 0.34)
	await super(c)


func _close() -> void:
	desk.reading(false)
	for m: Array in _crew:
		create_tween().tween_method(_fly.bind(m[0], m[0].global_transform, m[2], true), 0.0, 1.0, 0.28)
	var c := _open
	_round += 1
	await super()
	for m: Array in _crew:
		m[0].front = m[3]
		_game._held.erase(m[0])
	for one: Card in _hidden:
		if is_instance_valid(one):
			one.conceal(true)
	if is_instance_valid(c) and _worn.has(c) and _worn[c].words.is_empty():
		_worn.erase(c)
	_hidden.clear()
	_crew.clear()
	held = null


func _explain(c: Card) -> void:
	super(c)
	var where := _place_of(c)
	if where[0] >= 0 and (where[0] == 0 or not c.concealed):
		_round += 1
		desk.account(self, desk.sum(where[0], where[1]), c, _round)


func still_open(which: int) -> bool:
	return which == _round and _open != null


## Uma peca da conta, na folha de cima. Some junto com as explicacoes.
func note(t: String, fs: int, mid: Vector2, ink: Color, delay := 0.0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Kit.FONT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", ink)
	l.add_theme_constant_override("line_spacing", -8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(l)
	l.reset_size()
	l.size = l.get_minimum_size()
	l.pivot_offset = l.size * 0.5
	l.position = mid + Vector2(_game.vs.x - 1080.0, _game.vs.y - 1920.0) * 0.5 - l.size * 0.5
	l.modulate.a = 0.0
	l.scale = Vector2.ONE * 0.7
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "modulate:a", 1.0, 0.10).set_delay(delay)
	tw.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	_notes.append(l)
	return l


static func wide(t: String, fs: int) -> float:
	var most := 0.0
	for row in t.split("\n"):
		most = maxf(most, Kit.FONT.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	return most
