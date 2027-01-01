class_name Spells
extends Plate
## As magias contadas pelas proprias cartas (escolhido entre tres): nada fica na tela alem de uma estrela nas que servem agora.
##   Segurar uma magia da mao a traz para perto, com o que ela faz e se da para usar.
##   Tocar no painel de qualquer um dos dois abre as dez magias: as dele em cima, as suas embaixo. Tocar numa a le.
##   Os efeitos em vigor sao anotados no alto, na cor de quem os lancou, e so existem enquanto valem.
## Os fatos vem de SpellFacts; a carta que vem para perto e a mesma das palavras-chave (Keywords).

const DEEP := 0.40               ## a que distancia da camera, em maos, o quadro se abre
const WIDE := 158.0              ## a carta dele
const ROWS := [1192.0, 482.0]    ## centro da sua fileira e o da do oponente, numa tela de 1920
const SUITS := {"J": 3, "Q": 1, "K": 2, "M": 0, "N": 0}

var game: Node3D
var facts: SpellFacts
var plain := false               ## nos roteiros antigos ele fica de fora
var open := false
var pick := [0, "J"]             ## a magia lida no quadro: de quem e, e qual
var mine := {}                   ## tecla -> SpellFacts.state()
var used := [{}, {}]             ## a ultima de cada um
var active: Array[Dictionary] = []
var hot := {}                    ## numero da carta da sua mao que serve de magia agora -> true
var said := {}                   ## o que esta escrito, para os testes
var _seen := -1
var _drawn: ArrayMesh            ## guardada: o desenho so a le no fim do quadro
var _k := 0.0                    ## quanto o quadro ja abriu
var _aside := false              ## quem esta do outro lado saiu da frente do texto
var _cards := [{}, {}]
var _shade := MeshInstance3D.new()
var _guard := Control.new()      ## segura todo toque com o quadro aberto
var _doors: Array[Control] = []  ## os dois paineis, que o abrem
var _top := Control.new()


func join(main: Node3D) -> Spells:
	game = main
	facts = SpellFacts.new(main)
	setup(Rect2())
	return self


## Depois das placas: o que segura o toque e o que se escreve ficam por cima delas.
func dress() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in 2:
		var d := Control.new()
		d.mouse_filter = Control.MOUSE_FILTER_STOP
		d.gui_input.connect(func(e: InputEvent) -> void:
			if _tapped(e):
				show_board(not open))
		game.ui.add_child(d)
		_doors.append(d)
	_guard.gui_input.connect(_on_guard)
	_guard.visible = false
	game.ui.add_child(_guard)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	game.ui.add_child(_top)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = 99
	m.albedo_color = Color(Kit.VOID, 0.0)
	_shade.mesh = QuadMesh.new()
	_shade.mesh.size = Vector2(20, 20)
	_shade.material_override = m
	_shade.position.z = -game.HAND_DEPTH * (DEEP + 0.10)
	_shade.visible = false
	game.rig.add_child(_shade)


func _process(delta: float) -> void:
	_acc += delta
	_tick = int(_acc * 7.0)
	color = Kit.ACCENT[0]
	size = game.vs
	visible = not plain
	if plain or game.engine == null:
		for d in _doors:
			d.visible = false
		return
	if game._spell == null and not game.numeral.busy:  # durante uma magia o quadro espera ela acabar
		read_rules()
	said.clear()  # aqui, e nao no desenho: ha quem escreva por outra folha
	_step(delta)
	queue_redraw()
	_top.queue_redraw()


## As contas so se refazem quando algo aconteceu.
func read_rules(now := false) -> void:
	var e: MatchEngine = game.engine
	var mark := hash([e.events.size(), e.get_instance_id(), e.state.phase, e.state.players[0].hand.size(), e.state.pending.size()])
	if mark == _seen and not now:
		return
	_seen = mark
	for key: String in SpellFacts.KEYS:
		mine[key] = facts.state(key)
	used = [facts.last(0), facts.last(1)]
	active = facts.effects()
	hot.clear()
	for card in e.state.players[0].hand:
		if facts.usable(card):
			hot[card.id] = true


## A tecla da magia que esta carta e: J, Q, K ou M; vazio = nenhuma.
func _key_of(c: Card) -> String:
	return "" if c == null else "M" if c.rank == 54 else ["J", "Q", "K"][c.rank - 10] if c.rank >= 10 else ""


static func _tapped(e: InputEvent) -> bool:
	return e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed


func _can_open() -> bool:
	return game.may_read() and game._spell == null and game.keywords._open == null and not game.tabletop.leaning and not game.tabletop.locked


func show_board(on: bool) -> void:
	if on and not _can_open() or on == open:
		return
	if on:
		game._close_menus()
		game.selected = null
		var ready := SpellFacts.KEYS.filter(func(k: String) -> bool: return mine[k].ready)
		pick = [0, ready[0] if not ready.is_empty() else "J"]
		for side in 2:
			for key: String in SpellFacts.KEYS:
				var rank: int = {"J": 10, "Q": 11, "K": 12, "M": 54}.get(key, facts.rules(side).numeral_value - 1)
				var c := Card.new().setup(rank, SUITS[key], side)
				c.param("rim", 0.3)
				game.rig.add_child(c)
				_cards[side][key] = c
	open = on
	_guard.visible = on
	game.fx.sfx("card-play" if on else "card-flip", 0.9, -8.0)


## O quadro some de uma vez, sem a animacao: a pausa para o tempo antes de ela acabar.
func vanish() -> void:
	if _k == 0.0 and not open:
		return
	show_board(false)
	_k = 0.0
	_step(0.0)


func _place(side: int, i: int) -> Vector2:
	return Vector2(game.vs.x * 0.5 + (i - 2) * 206.0, ROWS[side] + (game.vs.y - 1920.0) * 0.5)


func _on_guard(e: InputEvent) -> void:
	if not _tapped(e):
		return
	for side in 2:
		for i in 5:
			if Rect2(_place(side, i) - Vector2(103, 125), Vector2(206, 330)).has_point(e.position):
				pick = [side, SpellFacts.KEYS[i]]
				game.fx.sfx("card-flip", 1.3, -11.0)
				return
	show_board(false)


func _step(delta: float) -> void:
	for side in 2:
		_doors[side].position = game.panels[side].position
		_doors[side].size = game.panels[side].size
		_doors[side].visible = game.panels[side].visible and not game._fighting and not game.reading()  # com outra tela aberta, o toque e dela
	_guard.size = game.vs
	_top.size = game.vs
	if open and (not _can_open() or game.glossary.visible):
		show_board(false)
	_k = move_toward(_k, 1.0 if open else 0.0, delta * 5.0)
	_shade.visible = _k > 0.0
	_shade.material_override.albedo_color.a = 0.98 * smoothstep(0.0, 1.0, _k)
	var shown: Card = game.keywords._open
	var away: bool = _k >= 0.3 or shown != null and shown in game.hand and _key_of(shown) != ""
	if away != _aside:  # quem esta do outro lado sai da frente do texto
		_aside = away
		game.stand.visible = not away
		for c: Card in game.foe_hand:
			c.visible = not away
	game.tabletop.badge.visible = _k == 0.0  # o "1º" fica por cima de tudo, e cairia numa carta do quadro
	for c: Card in game.hand:
		if _k > 0.0 or c.has_meta("quadro"):
			c.param("dim", 0.85 * _k)
			c.set_meta("quadro", true)
			if _k == 0.0:
				c.remove_meta("quadro")
	for side in 2:
		for i in 5:
			var c: Card = _cards[side].get(SpellFacts.KEYS[i])
			if c == null:
				continue
			if _k == 0.0:
				c.queue_free()
				_cards[side].erase(SpellFacts.KEYS[i])
				continue
			_put(c, side, i)
	# Segurar uma magia da mao a traz para perto, como ja e com as cartas que tem selo.
	for c: Card in game.hand:
		if _key_of(c) != "" and not game.keywords._worn.has(c):
			game.keywords._worn[c] = {"words": [] as Array[int], "seals": {}, "big": 1.0, "back": false}


func _put(c: Card, side: int, i: int) -> void:
	var key: String = SpellFacts.KEYS[i]
	var on: bool = pick == [side, key]
	var u := clampf(_k * 1.7 - 0.14 * i, 0.0, 1.0)
	u = 1.0 - pow(1.0 - u, 3.0)
	var px: Vector2 = _place(side, i) + Vector2(0, (1.0 - u) * (500.0 if side == 0 else -700.0)) - (game.vs - Vector2(1080, 1920)) * 0.5
	var d: float = game.HAND_DEPTH * DEEP
	var wide: float = WIDE * (1.12 if on else 1.0)
	c.transform = Transform3D(Basis(Quaternion(Vector3.BACK, (2 - i) * 0.018)).scaled(Vector3.ONE * wide * Rig.HALF * d / 540.0), game.rig.at(px, d))
	var dim := 0.0 if side == 1 or mine[key].ready or on else 0.35 if mine[key].have else 0.65
	c.param("dim", dim)


func _draw() -> void:
	_begin()
	var r := 27.0 * (1.45 + 0.20 * sin(_acc * 9.0) if game.sure else 1.0)   # na pergunta do Pronto elas se mostram
	if _k == 0.0 and not game._fighting and game.keywords._open == null and not game.reading():
		for c: Card in game.hand:
			if hot.has(c.id) and not game._held.has(c) and not game._deals.has(c) and c != game.dragging and not c in game.marked:
				_star(game.ties.on_card(c, Vector2(0.27, 0.57)), r)
		var joker: Card = game.monsters[0]
		if joker != null and mine.M.ready and not game._held.has(joker) and game.summon != joker:
			_star(game.rig.unproject_position(Arena.monster_pos(0)) + Vector2(74, -52), r)
	if not _idx.is_empty():
		_drawn = _finish()
		draw_mesh(_drawn, null)
	if _k == 0.0 and not game._fighting and not game.reading() and game.casting.book == null:
		for i in active.size():
			var e: Dictionary = active[i]
			var y := 332.0 + 48.0 * i  # abaixo do registro
			var name := Lang.say(e.name)
			_write("efeito%d" % i, name, Vector2(28, y), 38, Kit.ACCENT[e.who], INF, false, 10)
			var x := 28.0 + _width(name, 38) + 16.0
			_write("dura%d" % i, "· " + SpellFacts.lasts(e.turns), Vector2(x, y), 34, Kit.CREAM, 460.0, false, 10)


func _draw_top() -> void:
	var shown: Card = game.keywords._open
	if shown != null and _key_of(shown) != "" and not game.keywords._busy:
		_read_card(shown)
	if _k < 0.7:
		return
	var ink := Color(1, 1, 1, smoothstep(0.7, 1.0, _k))
	var mid: float = (game.vs.y - 1920.0) * 0.5
	for side in 2:
		for i in 5:
			var key: String = SpellFacts.KEYS[i]
			var at := _place(side, i)
			var on: bool = pick == [side, key]
			var tone := Kit.CREAM if on else Color(Kit.CREAM, 0.72)
			_para(Lang.say(facts.spell(side, key)), at + Vector2(-100, 128), 200.0, 30, tone * ink, HORIZONTAL_ALIGNMENT_CENTER, _top)
			if used[side].get("key", "") == key:
				_write("ultima%d" % side, Lang.say("última" if not used[side].countered else "anulada"), at + Vector2(0, -160), 34, Kit.ACCENT[side] * ink, 200.0, true, 0, _top)
				said["nome%d" % side] = used[side].name
			if side == 0 and mine[key].ready:
				var r := Transform2D(0.12 * sin(_acc * 1.5), at + Vector2(66, -92)) * Shapes.star(30.0 * (1.0 + 0.10 * sin(_acc * 3.0)), 0.34)
				_top.draw_colored_polygon(r, Kit.CREAM * ink)
	_explain(pick[0], pick[1], Vector2(60, 708.0 + mid), game.vs.x - 120.0, 158.0, ink)


## O nome, quando serve, o que faz e se da para usar.
func _explain(side: int, key: String, at: Vector2, wide: float, tall: float, ink: Color) -> void:
	_write("nome", Lang.say(facts.spell(side, key)), at + Vector2(0, 24), 52, Kit.ACCENT[side] * ink, wide, false, 0, _top)
	_write("quando", facts.when(side, key), at + Vector2(0, 80), 36, Color(Kit.CREAM, 0.75) * ink, wide, false, 0, _top)
	var y := 110.0 + _para(facts.text(side, key), at + Vector2(0, 110), wide, 40, Kit.CREAM * ink, HORIZONTAL_ALIGNMENT_LEFT, _top, tall) + 28.0
	var note := ""
	if side == 0:
		note = Lang.say(mine[key].why)
	if used[side].get("key", "") == key:
		note += ("" if note == "" else " · ") + Lang.say("anulada no turno %d" if used[side].countered else "usada no turno %d") % used[side].turn
	if note != "":
		_write("estado", note, at + Vector2(0, y), 38, (Color.WHITE if side == 0 and mine[key].ready else Color(Kit.CREAM, 0.75)) * ink, wide, false, 0, _top)


## Ao lado da carta que o jogo trouxe para perto. Se ela tem selos, a explicacao deles fica embaixo, onde sempre esteve.
func _read_card(c: Card) -> void:
	var key := _key_of(c)
	var sealed: int = game.keywords._worn[c].words.size()
	var shift: Vector2 = (game.vs - Vector2(1080, 1920)) * 0.5
	# Com selo, o texto da magia vai acima da explicacao deles.
	var at := Vector2(590, 710.0 if sealed == 0 else 312.0) + shift
	_explain(0, key, at, 460.0, 420.0 if sealed == 0 else 226.0, Color.WHITE)


# --------------------------------------------------------------------------- giz

func _write(name: String, s: String, at: Vector2, fs: int, ink: Color, wide := INF, centered := true, edge := 0, on: CanvasItem = self) -> void:
	fs = int(fs * minf(1.0, wide / maxf(_width(s, fs), 1.0)))
	var from := at + Vector2(-_width(s, fs) * 0.5 if centered else 0.0, (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5)
	if edge > 0:
		on.draw_string_outline(Kit.FONT, from, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge, Color(Kit.VOID, ink.a))
	on.draw_string(Kit.FONT, from, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if name != "":
		said[name] = s


## Um paragrafo; devolve a altura dele. Se passar de "tall", a letra encolhe ate caber.
func _para(s: String, at: Vector2, wide: float, fs: int, ink: Color, align := HORIZONTAL_ALIGNMENT_LEFT, on: CanvasItem = self, tall := INF) -> float:
	while fs > 24 and Kit.FONT.get_multiline_string_size(s, align, wide, fs).y > tall:
		fs -= 1
	on.draw_multiline_string(Kit.FONT, at + Vector2(0, Kit.FONT.get_ascent(fs)), s, align, wide, fs, -1, ink)
	return Kit.FONT.get_multiline_string_size(s, align, wide, fs).y


## A estrela de "da para usar agora", que respira devagar.
func _star(c: Vector2, r: float, ink := Kit.CREAM) -> void:
	var k := 1.0 + 0.10 * sin(_acc * 3.0)
	_fill(Transform2D(0.12 * sin(_acc * 1.5), c) * Shapes.star(r * k, 0.34), ink)
