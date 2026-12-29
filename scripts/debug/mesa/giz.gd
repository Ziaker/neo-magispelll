extends "res://scripts/debug/mesa/mesa.gd"
## Giz na mesa, a base da mistura aprovada: nada a descobrir. Tudo fica escrito a giz no tampo e em volta dele: quantas cartas ha em cada monte, quanto vale
## cada slot seu, quem escolhe primeiro e o 1 dos slots vazios. Segurar a carta abre a conta por extenso, em uma linha.

var _deck: MeshInstance3D
var _grave: MeshInstance3D
var _first: MeshInstance3D
var _total := [[], []]
var _line := [[], []]
var _ones := [[], []]


func build() -> void:
	_deck = letra(0.46, 1.15, 1.6)
	_grave = letra(0.46, 1.15, 1.6)
	_deck.lay(Arena.DECK + Vector3(-1.10, 0.02, 0.02))
	_grave.lay(Arena.GRAVE + Vector3(1.10, 0.02, 0.02))
	_first = letra(0.27, 3.9, 1.35).wiped()
	for side in 2:
		for s in 3:
			_total[side].append(letra(0.40 if side == 0 else 0.56, 1.2, 1.35).wiped())
			_line[side].append(letra(0.24 if side == 0 else 0.36, 1.32, 1.35).wiped())
			var one := letra(0.62, 1.0, 1.3, 0.1)
			one.lay(Arena.slot_pos(side, s))
			one.write("1", Kit.hot(side, 0.35))
			_ones[side].append(one)


func show_counts(_delta: float) -> void:
	_deck.write(str(deck_count), Kit.CREAM)
	_grave.write(str(grave_count), Kit.CREAM)


func show_first(who: int, _picking: bool, bright: bool) -> void:
	_first.goal = 0.0 if who < 0 or game.b_toss.visible or game.casting.b_go.visible else 1.0 if bright else 0.85
	if who < 0:
		return
	_first.lay(Vector3(0, 0.02, 3.17))  # abaixo da Magia Numeral pronta
	_first.write(first_line(who, bright), Kit.hot(who, 0.25), false)


func show_slots(_delta: float) -> void:
	var still: bool = game._spell == null and game._held.is_empty() and game._flying == 0 or locked
	for side in 2:
		for s in 3:
			_ones[side][s].goal = 0.0 if not is_empty(side, s) else 1.0 if in_combat() else 0.45
			var big: MeshInstance3D = _total[side][s]
			var small: MeshInstance3D = _line[side][s]
			var c: Card = game.field[side][s]
			if c == null or not c.is_in_group("field") and still:
				big.goal = 0.0
				small.goal = 0.0
				continue
			if not still:
				continue
			var it := sum(side, s)
			if it.terms.is_empty() or not it.known or side == 1 and it.plain:
				big.goal = 0.0
				small.goal = 0.0
				continue
			# Muitos reforcos descem pela mesa: a conta desce com eles.
			var more: float = 0.26 * maxi(0, game.pile(side, s).size() - 1)
			var x := Arena.slot_pos(side, s).x
			big.goal = 1.0
			big.write(number(it.total), tone(it))
			small.goal = 0.0 if it.plain or side == 0 and more > 0.3 else 0.85  # sem lugar para ela, fica so o total
			small.write(line_of(it), Kit.CREAM, false)
			if side == 0:
				big.lay(Vector3(x, 0.02, minf((2.10 if not it.plain else 2.20) + more, 2.62)))
				small.lay(Vector3(x, 0.02, 2.60 + more))
			else:
				big.lay(Vector3(x, 0.02, -2.18 - more))
				small.lay(Vector3(x, 0.02, -2.90 - more))


func announce(aviso: Control, title: String, phrase: String) -> void:
	var p: Plate = aviso.plate(game, title)
	p.pop(0.6)
	# A frase e escrita a mao logo abaixo da placa, da esquerda para a direita.
	var fs := 58
	var wide := Kit.FONT.get_string_size(phrase, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	fs = int(fs * minf(1.0, 800.0 / wide))
	wide = Kit.FONT.get_string_size(phrase, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var paper := ColorRect.new()
	paper.color = Color(Kit.VOID, 0.90)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.size = Vector2(wide + 56.0, 92)
	paper.position = Vector2((game.vs.x - paper.size.x) * 0.5, p.position.y + 116.0)
	aviso.add_child(paper)
	var l := Label.new()
	l.text = phrase
	l.add_theme_font_override("font", Kit.FONT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", Kit.CREAM)
	l.position = Vector2(28, 8)
	l.material = Kit.material("giz2d", {"box": Vector4(0, 0, wide, 80), "drawn": 0.0})
	paper.add_child(l)
	l.create_tween().tween_method(func(v: float) -> void: l.material.set_shader_parameter("drawn", v), 0.0, 1.0, 0.50).set_delay(0.12)


## Em fila, rente a mesa, pela linha do meio.
func carry(cards: Array[Card]) -> void:
	var n := cards.size()
	var gap := minf(0.06, 0.60 / n)
	game.fx.sfx("card-play", 0.9, -8.0)
	for i in n:
		var c: Card = cards[n - 1 - i]
		c.front = Card.FLYING + 0.02 * i
		var a := c.global_transform
		var tw := c.create_tween()
		tw.tween_interval(gap * i + 0.001)
		tw.tween_callback(leaves.bind(c))
		tw.tween_method(func(u: float) -> void:
			var e := u * u * (3.0 - 2.0 * u)
			var b := deck_xf()
			var turn := smoothstep(0.05, 0.45, u)
			var q := Quaternion(Vector3.UP, PI * 0.5 * sin(PI * clampf(u, 0.0, 1.0))) * Card.lying(true) * Quaternion(Vector3.UP, PI * turn)
			c.global_transform = Transform3D(Basis(q).scaled(Vector3.ONE * Arena.PILE), a.origin.lerp(b.origin, e) + Vector3.UP * 0.55 * sin(PI * e))
			, 0.0, 1.0, 0.62)
		tw.tween_callback(func() -> void:
			arrives(c)
			if i % 3 == 0:
				game.fx.sfx("card-flip", 1.1 + 0.03 * i, -13.0))
	await game.fx.wait(gap * n + 0.70)


## "7 ×2 +3 = 17", com o nome de cada parcela embaixo.
func account(r: Keywords, it: Dictionary, _c: Card, _round: int) -> void:
	row(r, it, 420.0)


func row(r: Keywords, it: Dictionary, y: float) -> void:
	if it.plain and it.known:  # nada mexeu nela: so o valor
		r.note(number(it.total), 177, Vector2(540, y), tone(it))
		return
	var cells: Array = it.terms.duplicate()
	var last := "?" if not it.known else number(it.total)
	var fs := 118
	var gap := 34.0
	var each: Array = []
	var all := 0.0
	for pass_ in 2:
		each = cells.map(func(t: Array) -> float: return maxf(r.wide(t[0], fs), r.wide(t[1], 34)))
		each.append(r.wide("=", fs))
		each.append(r.wide(last, int(fs * 1.5)))
		all = each.reduce(func(a: float, b: float) -> float: return a + b, 0.0) + gap * (each.size() - 1)
		if all <= 1000.0:
			break
		fs = int(fs * 1000.0 / all * 0.95)
		gap = 20.0
	var x := 540.0 - all * 0.5
	for i in each.size():
		var mid: float = x + each[i] * 0.5
		if i < cells.size():
			r.note(cells[i][0], fs, Vector2(mid, y), cells[i][2], 0.07 * i)
			r.note(cells[i][1], 34, Vector2(mid, y + 116.0), Color(Kit.CREAM, 0.85), 0.07 * i)
		elif i == cells.size():
			r.note("=", fs, Vector2(mid, y), Kit.CREAM, 0.07 * i)
		else:
			r.note(last, int(fs * 1.5), Vector2(mid, y), tone(it), 0.07 * i + 0.05)
		x += each[i] + gap
