extends "res://scripts/debug/mesa/giz.gd"
## A mistura escolhida e aprovada pelo criador em 29/12/2026: os valores a giz da Giz na mesa (15% menores), com os totais em cima dos montes, e a
## vista de perto da Debrucar, que agora abre por um olho no canto de baixo, a direita. Quem escolhe primeiro e so um "1º" pequeno ao lado do painel.
## O baralho e o Cemiterio tem cor propria; a carta que entra no Cemiterio guarda a cor de quem a usou.

const Olho := preload("res://scripts/debug/mesa/olho.gd")
const LESS := 0.85
const NEAR := 6.25
const TIP := 64.0
const DECK_INK := Color("EFE7D6")      ## o creme do giz
const GRAVE_INK := Color("9BA0B5")     ## um cinza frio

var leaning := false
var eye: PaceIcon
var _badge := Label.new()
var _went := 0.0
var _through := {}
var _users := {}               ## de quem era cada carta que caiu no Cemiterio


func build() -> void:
	super()
	for l: MeshInstance3D in [_deck, _grave]:
		l.high = 0.36
		l.wide = 0.56
		l.tall = 1.45
		l._mat.set_shader_parameter("front", 1.42)  # por cima da carta do topo, por baixo das que voam
	_grave.high = 0.33
	_grave.wide = 0.48
	_grave.halo()
	for side in 2:
		for s in 3:
			for l: MeshInstance3D in [_total[side][s], _line[side][s], _ones[side][s]]:
				l.high *= LESS
	_first.queue_free()
	_badge.text = "1º"
	_badge.add_theme_font_override("font", Kit.FONT)
	_badge.add_theme_font_size_override("font_size", 44)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(_badge)
	game.ui.move_child(_badge, 0)
	eye = Olho.new().make(0, 56.0)
	eye.modulate.a = 0.0
	game.ui.add_child(eye)
	game.ui.move_child(eye, 0)
	eye.pressed.connect(func() -> void:
		if leaning:
			sit_back()
		elif may_read():
			_lean())
	for c in _layers:
		c.param("ink", DECK_INK.darkened(0.12))
	_layers_blank()


## O verso do baralho perde a estrela, e o total fica no lugar dela.
func _layers_blank() -> void:
	for c in _layers:
		c._mats[1].set_shader_parameter("blank", 1.0)


func show_counts(delta: float) -> void:
	super(delta)
	_went = move_toward(_went, 1.0 if leaning else 0.0, delta / 0.35)
	_deck.ink = DECK_INK
	_deck.lay(Arena.DECK + Vector3(0, _height(deck_count) + 0.02, 0))
	_mark_grave()
	game.arena._piles[0].set_shader_parameter("ink", DECK_INK)
	game.arena._piles[1].set_shader_parameter("ink", GRAVE_INK)
	for c: Card in game.grave:
		if c.label != "":
			_users[c.label] = c.side
	if leaning and (game._spell != null or game.dragging != null or game.phase not in [game.Phase.STRATEGY, game.Phase.PICK] or game.menu.visible or game.glossary.visible):
		sit_back()
	var any: bool = [0, 1, 2].any(func(s: int) -> bool: return game.field[0][s] != null and game.field[0][s].is_in_group("field"))
	var on: bool = any and game.phase in [game.Phase.STRATEGY, game.Phase.PICK] and reader.held == null and not game._fighting and not game.menu.visible and not game.glossary.visible
	eye.modulate.a = move_toward(eye.modulate.a, 1.0 if on else 0.0, delta / 0.16)
	eye.visible = eye.modulate.a > 0.01
	eye.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	eye.color = Kit.ACCENT[0]
	eye.awake = leaning
	eye.position = Vector2(game.vs.x * 0.5 + 344.0, game.vs.y - game.PANEL - 104.0) - eye.size * 0.5
	_see_through(leaning)


## O total do Cemiterio entra no lugar do naipe grande da carta do topo, que e so desenho: o numero e o naipe pequeno dela
## continuam a vista. Ele acompanha a carta, torta como ela caiu.
func _mark_grave() -> void:
	var top: Card = null
	for c: Card in game.grave:
		if _landed.has(c) and c.is_in_group("field"):
			top = c
	_grave._back.visible = top != null
	if top == null:
		_grave.lay(Arena.GRAVE + Vector3(0, 0.02, 0))
		return
	_grave.box = Vector2(0.70, 0.67) * Arena.PILE
	_grave.position = top.global_transform * Vector3(0.115, -0.338, 0.0) + Vector3.UP * 0.02
	_grave.quaternion = top.global_transform.basis.get_rotation_quaternion()


func show_first(who: int, _picking: bool, bright: bool) -> void:
	var on: bool = who >= 0 and not game._fighting and game.ui.visible and reader.held == null
	_badge.modulate.a = move_toward(_badge.modulate.a, 1.0 if on else 0.0, get_process_delta_time() / 0.16)
	if who < 0:
		return
	_badge.add_theme_color_override("font_color", Kit.hot(who, 0.5 + 0.5 * sin(game._time * 5.0) if bright else 0.15))
	# No vazio, encostado no painel de quem escolhe: acima do seu, abaixo do dele.
	_badge.position = Vector2(30.0, game.vs.y - game.PANEL - 62.0) if who == 0 else Vector2(30.0, 100.0)


func leaves(c: Card) -> void:
	super(c)
	c.create_tween().tween_method(func(u: float) -> void: c.param("ink", Kit.ACCENT[c.side].lerp(DECK_INK, u)), 0.0, 1.0, 0.45)  # de volta ao baralho, deixa de ser de alguem


func owner_of(card: CardData) -> int:
	return _users.get(card.label(), 0)


# ------------------------------------------------------------------ a vista de perto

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


## O contador do Mosqueteiro mora na tela e, com a mesa mais perto, cairia em cima do monte.
func _stack_up() -> void:
	super()
	if _went > 0.05 and game != null and is_instance_valid(game):
		for r: Node3D in game.rounds:
			r.visible = false


## De perto, as suas ocultas mostram no verso o que tem na face, mais apagado: elas continuam ocultas para o outro.
func _see_through(on: bool) -> void:
	if on:
		for s in 3:
			for c: Card in ([game.field[0][s]] if game.field[0][s] != null else []) + game.pile(0, s):
				if c.concealed and c.is_in_group("field") and not _through.has(c):
					_through[c] = c._mats[1].get_shader_parameter("cell")
					_back_of(c, true)
	for c: Variant in _through.keys():
		if not is_instance_valid(c):
			_through.erase(c)
		elif not on or not c.concealed or not c.is_in_group("field"):
			_back_of(c, false)
			_through.erase(c)


func _back_of(c: Card, face: bool) -> void:
	var m: ShaderMaterial = c._mats[1]
	m.set_shader_parameter("cell", c._face if face else _through[c])
	m.set_shader_parameter("to_rank", c.copied - 1.0 - c.rank)
	m.set_shader_parameter("base", c._face.y * Kit.ATLAS_COLS + c._face.x if face and c.copied > 0 else -1.0)
	m.set_shader_parameter("ink", Kit.ACCENT[0].darkened(0.16) if face else Kit.ACCENT[0])
