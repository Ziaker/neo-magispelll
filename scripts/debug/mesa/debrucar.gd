extends "res://scripts/debug/mesa/mesa.gd"
## Opcao 3, Debrucar: a mesa fica limpa, com plaquinhas pequenas so para o que se precisa ver sempre. Puxar a mesa para baixo com o dedo faz voce se
## debrucar sobre ela: o campo cresce, as suas cartas ocultas deixam ver o que sao e cada slot mostra a conta. Empurrar para cima volta.

const NEAR := 6.25             ## distancia da camera ate o meio da mesa
const TIP := 64.0              ## e a inclinacao, em graus

var leaning := false
var _deck: Plate
var _grave: Plate
var _tab: Plate
var _hint: Plate
var _worth := [[], []]
var _seen_through := {}
var _went := 0.0
var _tab_side := -1
var _counts := [-1, -1]


func _plate(fs: int) -> Plate:
	var p := Plate.new().setup(Rect2(0, 0, 100, 60), "", fs)
	p.color = Kit.CREAM
	game.ui.add_child(p)
	game.ui.move_child(p, 0)
	return p


func build() -> void:
	_deck = _plate(66)
	_grave = _plate(66)
	_tab = _plate(38)
	_hint = _plate(34)
	for p: Plate in [_tab, _hint]:
		p.material = game._cut  # as cartas que passam por aqui ficam na frente
	_hint.color = Kit.ACCENT[0]
	_hint.modulate.a = 0.0
	for side in 2:
		for s in 3:
			_worth[side].append(_plate(36))


## O contador do Mosqueteiro mora na tela e, com a mesa mais perto, cairia em cima do monte.
func _stack_up() -> void:
	super()
	if _went > 0.05 and game != null and is_instance_valid(game):
		for r: Node3D in game.rounds:
			r.visible = false


func _px(p: Vector3) -> Vector2:
	return game.rig.unproject_position(p)


func _fade(p: Plate, on: bool, most := 1.0) -> void:
	if reader.held != null:
		most *= 0.18  # lendo uma carta, o resto recua com a mesa
	p.modulate.a = move_toward(p.modulate.a, most if on and not game._fighting else 0.0, get_process_delta_time() / 0.16)
	p.visible = p.modulate.a > 0.01


func show_counts(delta: float) -> void:
	_went = move_toward(_went, 1.0 if leaning else 0.0, delta / 0.35)
	if leaning and (game._spell != null or game.dragging != null or game.phase not in [game.Phase.STRATEGY, game.Phase.PICK] or game.menu.visible or game.glossary.visible):
		sit_back()
	for i in 2:
		var p: Plate = [_deck, _grave][i]
		var n: int = [deck_count, grave_count][i]
		p.text = ["%d", "%d"][i] % n
		var wide := 124.0
		var pile := _px([Arena.DECK, Arena.GRAVE][i])
		var beside := Vector2(clampf(pile.x + [-135.0, 142.0][i], 8.0 + wide * 0.5, game.vs.x - 8.0 - wide * 0.5), pile.y - 28.0)
		p.place(Rect2(beside.lerp(pile + Vector2(0, 40), smoothstep(0.0, 1.0, _went)) - Vector2(wide, 78) * 0.5, Vector2(wide, 78)))
		if n != _counts[i]:
			if _counts[i] >= 0:
				p.pop(1.18)
			_counts[i] = n
		_fade(p, true)


## Uma aba presa ao painel de quem escolhe primeiro.
func show_first(who: int, _picking: bool, bright: bool) -> void:
	_fade(_tab, who >= 0 and (who == 1 or not game.casting.b_go.visible), 1.0)
	if who < 0:
		return
	_tab.text = ("Sua vez: 1º a escolher" if who == 0 else "%s já escolheu" % Kit.NAMES[1].capitalize()) if bright and game.phase == game.Phase.PICK else "Escolhe primeiro"
	_tab.color = Kit.ACCENT[who]
	var wide := Kit.FONT.get_string_size(_tab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 60.0
	var panel: Plate = game.panels[who]
	_tab.place(Rect2(20, panel.position.y - 66.0 if who == 0 else panel.position.y + 80.0, wide, 64))
	if who != _tab_side:
		_tab_side = who
		_tab.pop(0.7)
	_tab.chosen = true
	if bright:
		_tab.color = Kit.hot(who, 0.35 + 0.35 * sin(game._time * 5.0))


func show_slots(_delta: float) -> void:
	for side in 2:
		for s in 3:
			var p: Plate = _worth[side][s]
			var c: Card = game.field[side][s]
			var on := false
			p.color = Kit.ACCENT[side]
			if is_empty(side, s):
				on = true
				p.text = "vale 1"
				p.color = Color(0, 0, 0, 0)  # so a letra: o tracejado do slot ja e a moldura
				p.paper = 0.0
				_put(p, _px(Arena.slot_pos(side, s)), 50 if leaning else 42)
				p.modulate = Color(Kit.hot(side, 0.45), p.modulate.a)
				_fade(p, true, 1.0 if in_combat() or leaning else 0.55)
				continue
			if c != null and leaning and _went > 0.7 and c.is_in_group("field"):
				var it := sum(side, s)
				p.modulate = Color(1, 1, 1, p.modulate.a)
				if it.known:
					on = true
					p.paper = 0.94
					p.text = number(it.total) if it.plain else "%s = %s" % [line_of(it), number(it.total)]
					p.color = Kit.ACCENT[side] if tone(it) == Kit.CREAM else tone(it)
					var more: int = maxi(0, game.pile(side, s).size() - 1)
					var edge := 0.94 + 0.80 + 0.12 + 0.26 * more
					if Kit.FONT.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x > 168.0:
						p.text = number(it.total)  # conta comprida nao cabe entre os vizinhos: ela esta em segurar a carta
					_put(p, _px(Vector3(Arena.slot_pos(side, s).x, 0, edge * Arena.toward(side))) + Vector2(0, 30.0 * Arena.toward(side)), 52)
			_fade(p, on)
	var any: bool = [0, 1, 2].any(func(s: int) -> bool: return game.field[0][s] != null and game.field[0][s].is_in_group("field"))
	_hint.text = "Empurre para voltar" if leaning else "Puxe a mesa para baixo"
	_hint.place(Rect2(game.vs.x * 0.5 + 20.0, game.vs.y - game.PANEL - 66.0, 372, 58))
	_fade(_hint, any and may_read() and strip_free() and reader.held == null, 0.85)
	_see_through(leaning)


func _put(p: Plate, at: Vector2, fs: int) -> void:
	p.font_size = fs
	var wide := maxf(104.0, Kit.FONT.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 46.0)
	wide = minf(wide, 212.0)
	p.place(Rect2(at - Vector2(wide, 66) * 0.5, Vector2(wide, 66)))


## Debrucado, as suas ocultas mostram no verso o que tem na face, mais apagado: elas continuam ocultas para o outro.
func _see_through(on: bool) -> void:
	if on:
		for s in 3:
			for c: Card in ([game.field[0][s]] if game.field[0][s] != null else []) + game.pile(0, s):
				if c.concealed and c.is_in_group("field") and not _seen_through.has(c):
					_seen_through[c] = c._mats[1].get_shader_parameter("cell")
					_back_of(c, true)
	for c: Variant in _seen_through.keys():
		if not is_instance_valid(c):
			_seen_through.erase(c)
		elif not on or not c.concealed or not c.is_in_group("field"):
			_back_of(c, false)
			_seen_through.erase(c)


func _back_of(c: Card, face: bool) -> void:
	var m: ShaderMaterial = c._mats[1]
	m.set_shader_parameter("cell", c._face if face else _seen_through[c])
	m.set_shader_parameter("to_rank", c.copied - 1.0 - c.rank)
	m.set_shader_parameter("base", c._face.y * Kit.ATLAS_COLS + c._face.x if face and c.copied > 0 else -1.0)
	m.set_shader_parameter("ink", Kit.ACCENT[0].darkened(0.16) if face else Kit.ACCENT[0])


func grabs(p: Vector2) -> bool:
	var at: Vector3 = game._table_at(p)
	return absf(at.x) < Arena.HALF.x + 0.3 and absf(at.z) < Arena.HALF.y + 0.2 and p.y < game.vs.y - game.PANEL


func gesture(from: Vector2, to: Vector2) -> bool:
	if absf(to.x - from.x) > absf(to.y - from.y) or absf(to.y - from.y) < 80.0 or (to.y > from.y) == leaning:
		return false
	if leaning:
		sit_back()
	else:
		_lean()
	return true


func _lean() -> void:
	leaning = true
	game._close_choice()
	var b := Basis(Vector3.RIGHT, -deg_to_rad(TIP))
	game.rig.move(Transform3D(b, b * -game.rig.at(Vector2(540, 845), NEAR)), 0.42, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	game.fx.sfx("card-play", 0.6, -10.0)


func sit_back() -> void:
	if not leaning:
		return
	leaning = false
	if not game._fighting:
		game.rig.move(game._view_xf(), 0.36, Tween.TRANS_CUBIC, Tween.EASE_OUT)


## Uma placa so, com o nome e a frase.
func announce(aviso: Control, title: String, phrase: String) -> void:
	var p: Plate = aviso.plate(game, "", 0.0, 50, 184.0)
	for row: Array in [[title, 60, 10.0], [phrase, 46, 92.0]]:
		var l := Label.new()
		l.text = row[0]
		var fs: int = row[1]
		var wide := Kit.FONT.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		l.add_theme_font_override("font", Kit.FONT)
		l.add_theme_font_size_override("font_size", int(fs * minf(1.0, 700.0 / wide)))
		l.add_theme_color_override("font_color", Kit.CREAM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, row[2])
		l.size = Vector2(760, 74)
		p.add_child(l)
	p.pop(0.6)


## Uma a uma, em arcos, como cartas jogadas de um monte para o outro.
func carry(cards: Array[Card]) -> void:
	var n := cards.size()
	var gap := minf(0.07, 0.75 / n)
	for i in n:
		var c: Card = cards[n - 1 - i]
		c.front = Card.FLYING + 0.03 * i
		var a := c.global_transform
		var high := randf_range(1.0, 1.5)
		var side := randf_range(-0.7, 0.7)
		var spins := TAU * (1.0 if i % 2 == 0 else -1.0)
		var tw := c.create_tween()
		tw.tween_interval(gap * i + 0.001)
		tw.tween_callback(func() -> void:
			leaves(c)
			if i % 2 == 0:
				game.fx.sfx("card-flip", 1.0 + 0.02 * i, -12.0))
		tw.tween_method(func(u: float) -> void:
			var e := u * u * (3.0 - 2.0 * u)
			var q := Quaternion(Vector3.UP, spins * e) * Card.lying(true) * Quaternion(Vector3.UP, PI * smoothstep(0.15, 0.6, u))
			c.global_transform = Transform3D(Basis(q).scaled(Vector3.ONE * Arena.PILE), a.origin.lerp(deck_xf().origin, e) + Vector3(0, high * sin(PI * e), side * sin(PI * e)))
			, 0.0, 1.0, 0.56)
		tw.tween_callback(arrives.bind(c))
	await game.fx.wait(gap * n + 0.64)


## O numero da carta muda diante de voce, um efeito por vez.
func account(r: Keywords, it: Dictionary, _c: Card, round_: int) -> void:
	var fs := 230
	var big: Label = null
	var tall := minf(74.0, 330.0 / maxf(it.terms.size(), 1.0))
	var top: float = 470.0 - tall * (it.terms.size() - 1) * 0.5
	for i in it.terms.size():
		if not r.still_open(round_):
			return
		var t: Array = it.terms[i]
		if big != null:
			big.queue_free()
			r._notes.erase(big)
		var last: bool = i == it.terms.size() - 1
		var known: bool = it.known or not it.terms.slice(0, i + 1).any(func(x: Array) -> bool: return x[0].ends_with("?"))
		big = r.note(number(it.steps[i]) if known else "?", fs, Vector2(330, 470), Kit.CREAM if i == 0 and t[2] == Kit.CREAM else tone(it) if last else t[2])
		var words: String = t[0] + "  " + t[1].replace("\n", " ")
		var l: Label = r.note(words, 50, Vector2(540 + r.wide(words, 50) * 0.5, top + tall * i), t[2])
		if l.position.x + l.size.x > game.vs.x - 20.0:
			l.pivot_offset.x = 0.0
			l.scale = Vector2.ONE * (game.vs.x - 20.0 - l.position.x) / l.size.x
		if i > 0:
			game.fx.sfx("card-play", 1.2 + 0.12 * i, -10.0)
		if not last:
			await game.fx.wait(0.42)
