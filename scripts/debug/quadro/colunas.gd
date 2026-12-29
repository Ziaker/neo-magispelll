extends "res://scripts/debug/quadro/quadro.gd"
## Opcao 3, Colunas: as dez magias sempre a vista, em sinais de giz nas beiradas. As suas a esquerda, as do oponente a direita.
##   A que serve agora fica acesa, com a estrela; sem a carta, apagada. O anel marca a ultima que cada um usou.
##   A magia com efeito em vigor fica riscada por dentro, com quanto ele dura.
##   Tocar num sinal, ou segurar a magia na mao, abre o texto ao lado.

const SIDE := 92.0
const STEP := 112.0
const TOP := 306.0

var pick := []                 ## [de quem, qual]; vazio = nenhum texto aberto
var _k := 0.0
var _shown := []
var _chips := [[], []]
var _held := false               ## aberto por segurar a carta


func begin() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in 2:
		for i in 5:
			var c := Control.new()
			c.mouse_filter = Control.MOUSE_FILTER_STOP
			c.gui_input.connect(_on_chip.bind(side, i))
			game.ui.add_child(c)
			_chips[side].append(c)


func _on_chip(e: InputEvent, side: int, i: int) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and not game._fighting:
		var it := [side, FACTS.KEYS[i]]
		pick = [] if pick == it else it
		_held = false
		game.fx.sfx("card-flip", 1.3, -11.0)


## Qualquer toque fora dos sinais fecha o texto, e segue o caminho dele.
func _input(e: InputEvent) -> void:
	if pick.is_empty() or not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed):
		return
	for side in 2:
		for i in 5:
			if _chip(side, i).has_point(e.position):
				return
	pick = []


func _chip(side: int, i: int) -> Rect2:
	return Rect2(18.0 if side == 0 else game.vs.x - 18.0 - SIDE, TOP + STEP * i, SIDE, SIDE)


func step(delta: float) -> void:
	for side in 2:
		for i in 5:
			_chips[side][i].position = _chip(side, i).position
			_chips[side][i].size = Vector2.ONE * SIDE
	var c: Card = game.ties.asked if game.ties.asked != null else game.keywords._open
	if c != null and c in game.hand and key_of(c) != "":
		pick = [0, key_of(c)]
		_held = true
	elif _held:
		pick = []
		_held = false
	if game._spell is Voice or game._fighting:
		pick = []
	if not pick.is_empty():
		_shown = pick
	_k = move_toward(_k, 0.0 if pick.is_empty() else 1.0, delta * 8.0)
	modulate.a = move_toward(modulate.a, 0.0 if game._fighting else 1.0, delta * 6.0)


func _draw() -> void:
	if mine.is_empty():
		return
	_begin()
	# A explicacao de um selo usa o lado direito da tela: as dele dao lugar.
	var sides := [0] if game.keywords._open != null else [0, 1]
	for side: int in sides:
		for i in 5:
			var r := _chip(side, i)
			var key: String = FACTS.KEYS[i]
			draw_rect(r, Color(Kit.VOID, 0.92))
			var lit: float = 1.0 if side == 1 or mine[key].ready else 0.60 if mine[key].have else 0.28
			if side == 1:
				lit = 0.75
			var ink := Color(Kit.ACCENT[side], lit)
			var on: bool = pick == [side, key]
			if active.any(func(e: Dictionary) -> bool: return e.who == side and e.key == key):
				var rng := _rng(i)
				var x := 0.0
				while x < SIDE * 2.0:
					_line(r.position + Vector2(maxf(0.0, x - SIDE), minf(x, SIDE)), r.position + Vector2(minf(x, SIDE), maxf(0.0, x - SIDE)), Color(Kit.ACCENT[side], 0.55), 3.0, rng, 1.5)
					x += 15.0
			box(r, Kit.CREAM if on else ink, 3.6 if on or mine[key].ready and side == 0 else 2.8, 2.0)
			if used[side].get("key", "") == key:
				var rng := _rng(i + 40)
				for turn_ in 2:
					var line := PackedVector2Array()
					for k in 25:
						line.append(r.get_center() + Vector2.from_angle(TAU * k / 24.0 + turn_) * (SIDE * 0.62 + rng.randf_range(-1.5, 1.5)))
					_stroke(line, Kit.CREAM, 3.0)
				said["ultima%d" % side] = used[side].name
	for i in 5:
		if mine[FACTS.KEYS[i]].ready:
			star(_chip(0, i).position + Vector2(SIDE + 4.0, 6.0), 24.0)
			said["serve:" + FACTS.KEYS[i]] = true
	flush()
	for side: int in sides:
		for i in 5:
			var r := _chip(side, i)
			var key: String = FACTS.KEYS[i]
			var lit: float = 0.85 if side == 1 else 1.0 if mine[key].ready else 0.65 if mine[key].have else 0.30
			glyph(key, side, r.get_center(), 25.0, Color(Kit.CREAM, lit))
			for e: Dictionary in active:
				if e.who == side and e.key == key and _k == 0.0 and game.keywords._open == null:
					var s := FACTS.lasts(e.turns)
					var at := Vector2(r.end.x + 16.0 if side == 0 else r.position.x - 16.0 - _width(s, 30), r.get_center().y)
					write("dura:%d%s" % [side, key], s, at, 30, Kit.ACCENT[side], INF, false, 10)
	if _k > 0.0 and not _shown.is_empty():
		_balloon()


func _balloon() -> void:
	var side: int = _shown[0]
	var key: String = _shown[1]
	var wide: float = game.vs.x - 2.0 * (18.0 + SIDE + 26.0)
	var body := Kit.FONT.get_multiline_string_size(facts.text(side, key), HORIZONTAL_ALIGNMENT_LEFT, wide - 56.0, 40).y
	var notes: Array[String] = []
	if side == 0:
		notes.append(mine[key].why)
	if used[side].get("key", "") == key:
		notes.append(("anulada" if used[side].countered else "usada") + " no turno %d" % used[side].turn)
	for e: Dictionary in active:
		if e.who == side and e.key == key:
			notes.append("em vigor: %s" % e.what)
	var tall := 146.0 + body + 50.0 * notes.size() + (14.0 if not notes.is_empty() else 0.0)
	var i := FACTS.KEYS.find(key)
	var y := clampf(_chip(side, i).get_center().y - tall * 0.5, TOP - 20.0, 806.0 - tall + (game.vs.y - 1920.0) * 0.5)
	var r := Rect2(18.0 + SIDE + 26.0, y, wide, tall)
	var a := smoothstep(0.0, 1.0, _k)
	r.position.x += (1.0 - a) * (-40.0 if side == 0 else 40.0)
	_begin()
	draw_rect(r, Color(Kit.VOID, a))
	for turn_ in 2:
		box(r, Color(Kit.ACCENT[side], a), 3.6, 3.0, turn_)
	flush()
	var at := r.position + Vector2(28, 0)
	write("nome", facts.spell(side, key), at + Vector2(0, 44), 50, Color(Kit.ACCENT[side], a), wide - 56.0, false)
	write("quando", facts.when(side, key), at + Vector2(0, 98), 34, Color(Kit.CREAM, 0.75 * a), wide - 56.0, false)
	para(facts.text(side, key), at + Vector2(0, 124), wide - 56.0, 40, Color(Kit.CREAM, a))
	for n in notes.size():
		write("estado" if n == 0 else "", notes[n], at + Vector2(0, 160.0 + body + 50.0 * n), 36, Color(Color.WHITE if n == 0 and side == 0 and mine[key].ready else Color(Kit.CREAM, 0.75), a), wide - 56.0, false)
