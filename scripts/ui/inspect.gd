class_name Inspect
extends Keywords
## O Selo, para qualquer carta do campo que voce pode ver: segurar a traz para perto, com os selos de sempre e a conta do valor do slot.
## A sua carta oculta vem de face para voce; a oculta do oponente so vem se tem selo, de costas e sem conta.

const BESIDE := 34             ## letra do nome de cada parcela

var used := false              ## este toque ja abriu uma carta
var _secret: Card              ## a sua que veio oculta, para voltar oculta


func reads(c: Card) -> bool:
	return has(c) or c.is_in_group("field") and _where(c).x >= 0 and (c.side == 0 or not c.concealed)


## Lado e slot da carta no campo, ou -1.
func _where(c: Card) -> Vector2i:
	for side in 2:
		for s in 3:
			if _game.field[side][s] == c or c in _game.pile(side, s):
				return Vector2i(side, s)
	return Vector2i(-1, -1)


## A carta do campo debaixo do dedo, a de cima primeiro.
func on_field(p: Vector2) -> Card:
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
	var c := on_field(p) if _game._hand_at(p) == null else null
	if c != null:
		return c if reads(c) and _game.tabletop.idle() else null
	return super(p)


func _process(delta: float) -> void:
	super(delta)
	used = _used


func _bring(c: Card) -> void:
	_secret = c if c.side == 0 and c.concealed and c.is_in_group("field") else null
	if _secret != null:
		c.conceal(false)
	if not _worn.has(c):  # sem selo nenhum, ela vem do mesmo jeito
		_worn[c] = {"words": [] as Array[int], "seals": {}, "big": BIG, "back": false}
	elif _worn[c].back and not c.concealed:
		_wear(c, _worn[c].words, _worn[c].big, false)
	_game.tabletop.reading(true)
	await super(c)


func _close() -> void:
	_game.tabletop.reading(false)
	var c := _open
	await super()
	if not is_instance_valid(c):
		return
	if c == _secret:
		c.conceal(true)
	_secret = null
	if _worn.has(c) and _worn[c].words.is_empty():
		_worn.erase(c)


func _explain(c: Card) -> void:
	super(c)
	var at := _where(c)
	if at.x == 0 or at.x == 1 and not c.concealed:
		_account(_game.tabletop.sum(at.x, at.y))


## "7 ×2 +3 = 17", com o nome de cada parcela embaixo. Carta em que nada mexeu mostra so o valor.
func _account(it: Dictionary) -> void:
	var y := 420.0
	var last := "?" if not it.known else Tabletop.number(it.total)
	var tone := Tabletop.tone(it)
	if it.plain and it.known:
		_note(last, 177, Vector2(540, y), tone)
		return
	var fs := 118
	var gap := 34.0
	var each: Array = []
	var all := 0.0
	for go in 2:  # a segunda volta e com a letra que cabe
		each = it.terms.map(func(t: Array) -> float: return maxf(_wide(t[0], fs), _wide(t[1], BESIDE)))
		each.append(_wide("=", fs))
		each.append(_wide(last, int(fs * 1.5)))
		all = each.reduce(func(a: float, b: float) -> float: return a + b, 0.0) + gap * (each.size() - 1)
		if all <= 1000.0:
			break
		fs = int(fs * 950.0 / all)
		gap = 20.0
	var x := 540.0 - all * 0.5
	for i in each.size():
		var mid := Vector2(x + each[i] * 0.5, y)
		if i < it.terms.size():
			_note(it.terms[i][0], fs, mid, it.terms[i][2], 0.07 * i)
			_note(it.terms[i][1], BESIDE, mid + Vector2(0, 116), Color(Kit.CREAM, 0.85), 0.07 * i)
		elif i == it.terms.size():
			_note("=", fs, mid, Kit.CREAM, 0.07 * i)
		else:
			_note(last, int(fs * 1.5), mid, tone, 0.07 * i + 0.05)
		x += each[i] + gap


## Uma peca da conta. Some junto com as explicacoes dos selos.
func _note(t: String, fs: int, mid: Vector2, ink: Color, delay := 0.0) -> void:
	var l := Label.new()
	l.text = t
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # ja chega traduzida
	l.add_theme_font_override("font", Kit.FONT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", ink)
	l.add_theme_constant_override("line_spacing", -8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(l)
	l.size = l.get_minimum_size()
	l.pivot_offset = l.size * 0.5
	l.position = mid + Vector2(_game.vs.x - 1080.0, _game.vs.y - 1920.0) * 0.5 - l.size * 0.5
	l.modulate.a = 0.0
	l.scale = Vector2.ONE * 0.7
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "modulate:a", 1.0, 0.10).set_delay(delay)
	tw.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	_notes.append(l)


static func _wide(t: String, fs: int) -> float:
	var most := 0.0
	for row in t.split("\n"):
		most = maxf(most, Kit.FONT.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	return most
