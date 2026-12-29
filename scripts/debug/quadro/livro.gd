extends "res://scripts/debug/quadro/quadro.gd"
## Opcao 2, Grimorio: um livro so com tudo, no lugar da mao, como o Glossario. O botao dele diz quantas magias servem agora.
##   Pagina da esquerda, as suas; da direita, as do oponente. Tocar numa linha le a magia embaixo.
##   A fita marca a ultima que cada um usou. O pe da pagina lista os efeitos em vigor.
##   Segurar uma magia da mao por mais tempo abre o livro nela.

const TALL := 668.0
const LINE := 62.0
const HEAD := 66.0
const LONG := 0.80               ## o laco aparece em 0,30 s; continuando a segurar, o livro abre

var open := false
var pick := [0, "J"]
var tab: Plate
var _k := 0.0
var _guard := Control.new()
var _down := 0.0


func begin() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guard.visible = false
	_guard.gui_input.connect(_on_guard)
	game.ui.add_child(_guard)
	game.ui.move_child(self, -1)
	tab = game._plate("Magias", 36, true)
	tab.size = Vector2(250, 68)
	tab.pressed.connect(func() -> void: turn(not open))


func can_open() -> bool:
	return game.phase != game.Phase.BUSY and game._spell == null and not game.numeral.busy and not game._fighting


func turn(on: bool, at := "") -> void:
	if on and not can_open() or on == open:
		return
	if on:
		game._close_menus()
		game.selected = null
		var ready := FACTS.KEYS.filter(func(k: String) -> bool: return mine[k].ready)
		pick = [0, at if at != "" else ready[0] if not ready.is_empty() else "J"]
	open = on
	_guard.visible = on
	for node: Node in [game.holder, game.panels[0], game.b_ready]:
		node.visible = not on
	game.fx.sfx("card-play" if on else "card-flip", 0.8, -8.0)


func _book() -> Rect2:
	return Rect2(20.0, game.vs.y - 20.0 - TALL * smoothstep(0.0, 1.0, _k), game.vs.x - 40.0, TALL)


func _row(side: int, i: int) -> Rect2:
	var b := _book()
	var half := b.size.x * 0.5
	return Rect2(b.position.x + half * side + 12.0, b.position.y + HEAD + LINE * i, half - 24.0, LINE)


func _on_guard(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed):
		return
	for side in 2:
		for i in 5:
			if _row(side, i).has_point(e.position):
				pick = [side, FACTS.KEYS[i]]
				game.fx.sfx("card-flip", 1.3, -11.0)
				return
	if not _book().has_point(e.position):
		turn(false)


func step(delta: float) -> void:
	_guard.size = game.vs
	tab.place(Rect2(game.vs.x - 270, 276, 250, 68))
	tab.enabled = can_open()
	tab.text = "Fechar" if open else "Magias"
	tab.modulate.a = 0.0 if game._fighting else 1.0
	if open and (not can_open() or game.menu.visible or game.glossary.visible):
		open = false
		_guard.visible = false
		if not game.menu.visible and not game.glossary.visible:
			for node: Node in [game.holder, game.panels[0], game.b_ready]:
				node.visible = true
	_k = move_toward(_k, 1.0 if open else 0.0, delta * 6.0)
	game.ties.visible = _k == 0.0
	game.pacer.modulate.a = 1.0 - _k
	var c: Card = game.ties.asked if game.ties.asked != null else game.keywords._open
	_down = _down + delta if c != null and key_of(c) != "" and c in game.hand and game.pointer_down else 0.0
	# Se ela tem selos, a explicacao deles vem antes e fica mais tempo.
	if _down > (LONG - 0.30 if game.keywords._open == null else 1.8):
		var key := key_of(c)
		game.ties.asked = null
		game.pointer_down = false
		_down = 0.0
		while game.keywords._open != null:
			await get_tree().process_frame
		turn(true, key)


func _draw() -> void:
	_begin()
	var many := FACTS.KEYS.filter(func(k: String) -> bool: return mine.has(k) and mine[k].ready).size()
	if many > 0 and not open and not game._fighting:
		var at := tab.position + Vector2(-34, 34)
		star(at, 30.0)
		flush()
		_begin()
		write("servem", str(many), at + Vector2(-46, 0), 44, Kit.CREAM)
	if _k == 0.0:
		return
	var b := _book()
	draw_rect(b, Kit.VOID)
	var half := b.size.x * 0.5
	var rng := _rng(3)
	for turn_ in 2:
		box(b, color, 3.6, 3.0, turn_)
	var foot := b.position.y + HEAD + LINE * 5 + 8.0
	_line(Vector2(b.position.x + half, b.position.y + 14.0), Vector2(b.position.x + half, foot - 6.0), color, 3.0, rng, 2.0)
	_line(Vector2(b.position.x + 16.0, foot), Vector2(b.end.x - 16.0, foot), color, 3.0, rng, 2.0)
	for side in 2:
		for i in 5:
			var r := _row(side, i)
			var key: String = FACTS.KEYS[i]
			if pick == [side, key]:
				_fill(PackedVector2Array([r.position + Vector2(0, 3), Vector2(r.end.x, r.position.y + 3), r.end - Vector2(0, 3), Vector2(r.position.x, r.end.y - 3)]), Color(Kit.ACCENT[side], 0.26))
			if used[side].get("key", "") == key:  # a fita
				var x := r.end.x - 34.0
				_fill(PackedVector2Array([Vector2(x, r.position.y + 6), Vector2(x + 26, r.position.y + 6), Vector2(x + 26, r.end.y - 6), Vector2(x + 13, r.end.y - 18), Vector2(x, r.end.y - 6)]), Kit.ACCENT[side])
				said["ultima%d" % side] = used[side].name
			if side == 0 and mine[key].ready:
				star(Vector2(r.end.x - 62.0, r.get_center().y), 22.0)
	flush()
	for side in 2:
		write("", Kit.NAMES[side], Vector2(b.position.x + half * (side + 0.5), b.position.y + 36.0), 44, Kit.ACCENT[side], half - 60.0)
		for i in 5:
			var r := _row(side, i)
			var key: String = FACTS.KEYS[i]
			var ink := Kit.CREAM if side == 1 or mine[key].ready else Color(Kit.CREAM, 0.72 if mine[key].have else 0.40)
			glyph(key, side, r.position + Vector2(42, LINE * 0.5), 20.0, Color(Kit.ACCENT[side], ink.a))
			write("", facts.spell(side, key), Vector2(r.position.x + 88.0, r.get_center().y), 36, ink, r.size.x - 88.0 - 84.0, false)
	var at := Vector2(b.position.x + 28.0, foot + 14.0)
	var wide := b.size.x - 56.0
	write("nome", facts.spell(pick[0], pick[1]), at + Vector2(0, 22), 42, Kit.ACCENT[pick[0]], wide * 0.5, false)
	write("quando", facts.when(pick[0], pick[1]), at + Vector2(wide * 0.5, 22), 34, Color(Kit.CREAM, 0.75), wide * 0.5, false)
	para(facts.text(pick[0], pick[1]), at + Vector2(0, 48), wide, 34, Kit.CREAM, HORIZONTAL_ALIGNMENT_LEFT, self, 122.0)
	var note: String = mine[pick[1]].why if pick[0] == 0 else ""
	if used[pick[0]].get("key", "") == pick[1]:
		note += ("" if note == "" else " · ") + ("anulada" if used[pick[0]].countered else "usada") + " no turno %d" % used[pick[0]].turn
	write("estado", note, at + Vector2(0, 192), 34, Color.WHITE if pick[0] == 0 and mine[pick[1]].ready else Color(Kit.CREAM, 0.75), wide, false)
	var y := at.y + 236.0
	if active.is_empty():
		write("", "Nenhum efeito em vigor", Vector2(at.x, y), 32, Color(Kit.CREAM, 0.45), wide, false)
	var x := at.x
	for i in active.size():
		var e: Dictionary = active[i]
		var s := "%s: %s" % [e.name, FACTS.lasts(e.turns)]
		if i > 0 and x + _width(s, 32) > at.x + wide:
			break
		write("efeito%d" % i, s, Vector2(x, y), 32, Kit.ACCENT[e.who], wide, false)
		x += _width(s, 32) + 40.0
