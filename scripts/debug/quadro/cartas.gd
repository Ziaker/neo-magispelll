extends "res://scripts/debug/quadro/quadro.gd"
## Opcao 1, Cartas: as proprias cartas contam. Nada fica na tela alem de uma estrela nas que servem agora.
##   Segurar uma magia da mao a traz para perto, com o que ela faz e se da para usar.
##   Tocar no painel de qualquer um dos dois abre as dez magias, em cartas: as dele em cima, as suas embaixo. Tocar numa a le.
##   Os efeitos em vigor sao anotados no alto, na cor de quem os lancou, e so existem enquanto valem.

const DEEP := 0.40               ## a que distancia da camera, em maos
const WIDE := 158.0              ## a carta do quadro
const ROWS := [1192.0, 482.0]    ## centro da sua fileira e o da dele, numa tela de 1920

var open := false
var pick := [0, "J"]           ## de quem e, e qual
var _k := 0.0
var _cards := [{}, {}]
var _shade := MeshInstance3D.new()
var _guard := Control.new()      ## segura todo toque com o quadro aberto
var _doors: Array[Control] = []
var _top := Control.new()


func begin() -> void:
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


static func _tapped(e: InputEvent) -> bool:
	return e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed


func can_open() -> bool:
	return game.phase != game.Phase.BUSY and game._spell == null and not game.numeral.busy and not game._fighting and game.keywords._open == null


func show_board(on: bool) -> void:
	if on and not can_open() or on == open:
		return
	if on:
		game._close_menus()
		game.selected = null
		var ready := FACTS.KEYS.filter(func(k: String) -> bool: return mine[k].ready)
		pick = [0, ready[0] if not ready.is_empty() else "J"]
		for side in 2:
			for key: String in FACTS.KEYS:
				var rank: int = {"J": 10, "Q": 11, "K": 12, "M": 54}.get(key, facts.rules(side).numeral_value - 1)
				var c := Card.new().setup(rank, [3, 1, 2, 0, 0][FACTS.KEYS.find(key)] if rank != 54 else 0, side)
				c.param("rim", 0.3)
				game.rig.add_child(c)
				_cards[side][key] = c
	open = on
	_guard.visible = on
	game.fx.sfx("card-play" if on else "card-flip", 0.9, -8.0)


func _place(side: int, i: int) -> Vector2:
	return Vector2(game.vs.x * 0.5 + (i - 2) * 206.0, ROWS[side] + (game.vs.y - 1920.0) * 0.5)


func _on_guard(e: InputEvent) -> void:
	if not _tapped(e):
		return
	for side in 2:
		for i in 5:
			if Rect2(_place(side, i) - Vector2(103, 125), Vector2(206, 330)).has_point(e.position):
				pick = [side, FACTS.KEYS[i]]
				game.fx.sfx("card-flip", 1.3, -11.0)
				return
	show_board(false)


func step(delta: float) -> void:
	for side in 2:
		_doors[side].position = game.panels[side].position
		_doors[side].size = game.panels[side].size
	_guard.size = game.vs
	_top.size = game.vs
	if open and not can_open():
		show_board(false)
	_k = move_toward(_k, 1.0 if open else 0.0, delta * 5.0)
	_shade.visible = _k > 0.0
	_shade.material_override.albedo_color.a = 0.98 * smoothstep(0.0, 1.0, _k)
	game.pacer.modulate.a = 1.0 - _k
	var shown: Card = game.keywords._open
	game.stand.visible = _k < 0.3 and (shown == null or key_of(shown) == "")  # quem esta do outro lado sai da frente do texto
	for c: Card in game.foe_hand:
		c.visible = _k < 0.3
	for c: Card in game.hand:
		if _k > 0.0 or c.has_meta("quadro"):
			c.param("dim", 0.85 * _k)
			c.set_meta("quadro", true)
			if _k == 0.0:
				c.remove_meta("quadro")
	for side in 2:
		for i in 5:
			var c: Card = _cards[side].get(FACTS.KEYS[i])
			if c == null:
				continue
			if _k == 0.0:
				c.queue_free()
				_cards[side].erase(FACTS.KEYS[i])
				continue
			_put(c, side, i)
	# Segurar uma magia da mao a traz para perto, como ja e com as cartas que tem selo.
	for c: Card in game.hand:
		if key_of(c) != "" and not game.keywords._worn.has(c):
			game.keywords._worn[c] = {"words": [] as Array[int], "seals": {}, "big": 1.0, "back": false}
	_top.queue_redraw()


func _put(c: Card, side: int, i: int) -> void:
	var key: String = FACTS.KEYS[i]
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
	if _k == 0.0 and not game._fighting and game.keywords._open == null and not game.menu.visible and not game.glossary.visible:
		for c: Card in game.hand:
			if hot.has(c.id) and not game._held.has(c) and not game._deals.has(c) and c != game.dragging and not c in game.marked:
				star(game.ties.on_card(c, Vector2(0.27, 0.57)), 27.0)
		var joker: Card = game.monsters[0]
		if joker != null and mine.M.ready and not game._held.has(joker) and game.summon != joker:
			star(game.rig.unproject_position(Arena.monster_pos(0)) + Vector2(74, -52), 27.0)
	flush()
	if not game._fighting:
		for i in active.size():
			var e: Dictionary = active[i]
			var y := 138.0 + 50.0 * i
			write("efeito%d" % i, e.name, Vector2(28, y), 38, Kit.ACCENT[e.who], INF, false, 10)
			var x := 28.0 + _width(e.name, 38) + 16.0
			write("dura%d" % i, "· " + FACTS.lasts(e.turns), Vector2(x, y), 34, Kit.CREAM, game.vs.x - 290.0 - x, false, 10)


func _draw_top() -> void:
	var shown: Card = game.keywords._open
	if shown != null and key_of(shown) != "" and not game.keywords._busy:
		_read_card(shown)
	if _k < 0.7:
		return
	var ink := Color(1, 1, 1, smoothstep(0.7, 1.0, _k))
	var mid: float = (game.vs.y - 1920.0) * 0.5
	for side in 2:
		for i in 5:
			var key: String = FACTS.KEYS[i]
			var at := _place(side, i)
			var on: bool = pick == [side, key]
			var tone := Kit.CREAM if on else Color(Kit.CREAM, 0.72)
			para(facts.spell(side, key), at + Vector2(-100, 128), 200.0, 30, tone * ink, HORIZONTAL_ALIGNMENT_CENTER, _top)
			if used[side].get("key", "") == key:
				write("ultima%d" % side, "última" if not used[side].countered else "anulada", at + Vector2(0, -160), 34, Kit.ACCENT[side] * ink, 200.0, true, 0, _top)
				said["nome%d" % side] = used[side].name
			if side == 0 and mine[key].ready:
				var r := Transform2D(0.12 * sin(_acc * 1.5), at + Vector2(66, -92)) * Shapes.star(30.0 * (1.0 + 0.10 * sin(_acc * 3.0)), 0.34)
				_top.draw_colored_polygon(r, Kit.CREAM * ink)
	_explain(pick[0], pick[1], Vector2(60, 708.0 + mid), game.vs.x - 120.0, 158.0, ink)


## O nome, quando serve, o que faz e se da para usar.
func _explain(side: int, key: String, at: Vector2, wide: float, tall: float, ink: Color) -> void:
	write("nome", facts.spell(side, key), at + Vector2(0, 24), 52, Kit.ACCENT[side] * ink, wide, false, 0, _top)
	write("quando", facts.when(side, key), at + Vector2(0, 80), 36, Color(Kit.CREAM, 0.75) * ink, wide, false, 0, _top)
	var y := 110.0 + para(facts.text(side, key), at + Vector2(0, 110), wide, 40, Kit.CREAM * ink, HORIZONTAL_ALIGNMENT_LEFT, _top, tall) + 28.0
	var note := ""
	if side == 0:
		note = mine[key].why
	if used[side].get("key", "") == key:
		note += ("" if note == "" else " · ") + "usada no turno %d" % used[side].turn
	if note != "":
		write("estado", note, at + Vector2(0, y), 38, (Color.WHITE if side == 0 and mine[key].ready else Color(Kit.CREAM, 0.75)) * ink, wide, false, 0, _top)


## Ao lado da carta que o jogo trouxe para perto. Se ela tem selos, a explicacao deles fica embaixo, onde sempre esteve.
func _read_card(c: Card) -> void:
	var key := key_of(c)
	var sealed: int = game.keywords._worn[c].words.size()
	var shift: Vector2 = (game.vs - Vector2(1080, 1920)) * 0.5
	# Com selo, o texto da magia vai acima da explicacao deles.
	var at := Vector2(590, 710.0 if sealed == 0 else 286.0 if sealed < 3 else 270.0) + shift
	_explain(0, key, at, 460.0, 420.0 if sealed == 0 else 250.0, Color.WHITE)
