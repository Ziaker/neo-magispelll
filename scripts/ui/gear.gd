class_name Gear
extends CanvasLayer
## A tela de efeitos, antes da partida. Quatro abas dizem o que esta equipado; as opcoes da aba aberta giram numa roda,
## e a do alto e a equipada. Cada escolha se demonstra na propria mesa. Lancamento e chegada sao de cada personagem;
## Magia Numeral e fonte valem para todos.

signal done

## Nome, se e universal, e as opcoes: nome e lugar na folha de cartas.
const CATS := [["Lançamento", false, [["Rasante", 55], ["Giro", 56], ["Cometa", 57]]],
	["Chegada", false, [["Cravar", 58], ["Onda", 59], ["Redesenho", 60]]],
	["Magia Numeral", true, [["Guilhotina", 61], ["Por baixo", 62]]],
	["Fonte", true, [["Giz", 63], ["Barlow", 64], ["Fredoka", 65], ["Playfair", 66]]]]
const HEROES := ["Mago", "Besta"]
const HUB := Vector2(540, 2350)       ## centro da roda, abaixo do pe da tela
const RADIUS := 640.0
const STEP := 0.40                    ## de uma opcao a outra, em radianos
const WHEEL_TOP := 1526.0
const TAP := 24.0                     ## menos que isso de arraste e um toque

var game: Node3D
var hero := 0
var cat := 0
var turn := 0.0                       ## a opcao que esta no alto
var tabs: Array[Plate] = []
var faces: Array[Plate] = []
var tiles: Array[Tile] = []
var go: Plate
var showing := false                  ## uma demonstracao esta na mesa
var _again := false                   ## escolheram outra enquanto isso
var _stale := false                   ## e esta ja nao e de quem esta na tela
var _leaving := false
var _hold := Control.new()            ## segura todo toque que nao for de um botao
var _top := Control.new()
var _low := Control.new()
var _rim := Control.new()
var _tab_names: Array[Word] = []
var _worn: Array[Word] = []
var _stage: Array[Card] = []
var _spin: Tween
var _grab := Vector2.INF
var _from := 0.0


class Word extends Control:
	var text := ""
	var fs := 40
	var ink := Kit.CREAM

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var w := Kit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Kit.FONT, Vector2(-w * 0.5, fs * 0.33), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## Uma opcao: um desenho da folha de cartas.
class Tile extends Control:
	var index := 0
	var on := 0.0

	func make(cell: int, wide: float, ink: Color, equipped: bool) -> Tile:
		index = cell
		size = Vector2(wide, wide / 0.7)
		pivot_offset = size * 0.5
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		on = 1.0 if equipped else 0.0
		material = Kit.material("folha", {"cell": Vector2(cell % Kit.ATLAS_COLS, cell / Kit.ATLAS_COLS), "ink": ink, "on": on})
		return self

	func equip(yes: bool) -> void:
		var to := 1.0 if yes else 0.0
		if to != on:
			create_tween().tween_method(func(v: float) -> void: material.set_shader_parameter("on", v), on, to, 0.18)
			on = to

	func _draw() -> void:
		var cell := Kit.ATLAS.get_size() / Vector2(Kit.ATLAS_COLS, Kit.ATLAS_ROWS)
		draw_texture_rect_region(Kit.ATLAS, Rect2(Vector2.ZERO, size), Rect2(Vector2(index % Kit.ATLAS_COLS, index / Kit.ATLAS_COLS) * cell, cell))


func setup(main: Node3D) -> Gear:
	game = main
	layer = 2
	hero = game.role(0)
	return self


func _ready() -> void:
	game.ui.visible = false
	game.stand.visible = false
	game.pointer_down = false
	_hold.gui_input.connect(_touch)
	add_child(_hold)
	for group: Control in [_rim, _low, _top]:
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(group)
	_rim.draw.connect(_draw_rim)
	_word(_top, "Efeitos", Vector2(170, 70), 76, Kit.CREAM)
	for i in 2:
		faces.append(_plate(_top, HEROES[i], Rect2(560 + 250 * i, 28, 230, 84), 42, Kit.ACCENT[i]))
		faces[i].pressed.connect(func() -> void: switch_hero(i))
		faces[i].chosen = i == hero
	go = _plate(_top, "Jogar", Rect2(20, 150, 1040, 104), 56, Kit.CREAM)
	go.pressed.connect(leave)
	for c in CATS.size():
		tabs.append(_plate(_low, "", Rect2(20 + 262 * c, 1410, 254, 112), 34, ink(c)))
		tabs[c].pressed.connect(func() -> void: open(c))
		_tab_names.append(_word(_low, CATS[c][0], Vector2(147 + 262 * c, 1440), 30, ink(c)))
		_worn.append(_word(_low, "", Vector2(147 + 262 * c, 1487), 42, Kit.CREAM))
	get_viewport().size_changed.connect(_place)
	_place()
	_turn_table(hero)
	open(0, false)


## O alto fica no alto e a roda no pe, em qualquer altura de tela.
func _place() -> void:
	var vs := get_viewport().get_visible_rect().size
	_hold.size = vs
	_top.position = Vector2((vs.x - 1080.0) * 0.5, 0)
	_low.position = Vector2((vs.x - 1080.0) * 0.5, vs.y - 1920.0)
	_rim.position = _low.position


func _process(_delta: float) -> void:
	_rim.queue_redraw()


func _plate(on: Control, t: String, rect: Rect2, fs: int, col: Color) -> Plate:
	var p := Plate.new().setup(rect, t, fs, true)
	p.color = col
	on.add_child(p)
	return p


func _word(on: Control, t: String, at: Vector2, fs: int, col: Color) -> Word:
	var w := Word.new()
	w.text = t
	w.fs = fs
	w.ink = col
	w.position = at
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(w)
	return w


func worn(c: int) -> int:
	return game.gear[hero][c] if c < 2 else game.entrance if c == 2 else game.font


func ink(c: int) -> Color:
	return Kit.CREAM if CATS[c][1] else Kit.ACCENT[hero]


func _draw_rim() -> void:
	var b := floorf(game._time * 7.0)
	_rim.draw_rect(Rect2(-2000, 1404, 5080, 600), Kit.VOID)  # as cartas da demonstracao saem de tras da roda
	for r: float in [RADIUS + 168.0, RADIUS - 168.0]:
		for k in 60:
			var a := -PI * 0.5 + (k - 30) * 0.045 - fposmod(turn * STEP, 0.045)
			_rim.draw_line(HUB + Vector2.from_angle(a) * (r + sin(k + b) * 1.5), HUB + Vector2.from_angle(a + 0.028) * (r + cos(k + b) * 1.5), Color(ink(cat), 0.55), 4.0, true)


# ---------------------------------------------------------------------- a roda

func open(c: int, anim := true) -> void:
	if _leaving:
		return
	cat = c
	for t in tiles:
		t.queue_free()
	tiles.clear()
	for i in CATS[c][2].size():
		var t := Tile.new().make(CATS[c][2][i][1], 226, ink(c), i == worn(c))
		_low.add_child(t)
		tiles.append(t)
	_tell()
	if anim:
		game.fx.sfx("card-flip", 1.2, -10.0)
		_wheel(worn(c) + 1.6)
		_roll(worn(c), 0.34, Tween.TRANS_CUBIC)
	else:
		_wheel(worn(c))


func _tell() -> void:
	for c in CATS.size():
		tabs[c].chosen = c == cat
		tabs[c].color = ink(c)
		_tab_names[c].ink = ink(c)
		_worn[c].text = CATS[c][2][worn(c)][0]


func _roll(to: float, time: float, trans := Tween.TRANS_BACK) -> void:
	if _spin != null:
		_spin.kill()
	_spin = create_tween()
	_spin.tween_method(_wheel, turn, to, time).set_trans(trans).set_ease(Tween.EASE_OUT)


func _wheel(v: float) -> void:
	turn = v
	for i in tiles.size():
		var off := i - v
		var t := tiles[i]
		t.position = HUB + Vector2.from_angle(off * STEP - PI * 0.5) * RADIUS - t.size * 0.5
		t.rotation = off * STEP
		t.scale = Vector2.ONE * (1.0 - 0.18 * clampf(absf(off), 0.0, 1.0))
		t.z_index = 1 if absf(off) < 0.5 else 0


## O centro de uma opcao, na tela.
func tile_px(i: int) -> Vector2:
	return _low.position + tiles[i].position + tiles[i].size * 0.5


## Toque numa opcao a traz para o alto; arraste gira a roda, que para na mais perto.
func _touch(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			grab(e.position)
		else:
			drop(e.position, e.canceled)
	elif e is InputEventMouseMotion and _grab.is_finite():
		pull(e.position)


func grab(p: Vector2) -> void:
	if not _leaving and p.y - _low.position.y > WHEEL_TOP:
		if _spin != null:
			_spin.kill()
		_grab = p
		_from = turn


func pull(p: Vector2) -> void:
	if absf(p.x - _grab.x) > TAP:
		_wheel(clampf(_from - (p.x - _grab.x) / (RADIUS * STEP), -0.35, tiles.size() - 0.65))


func drop(p: Vector2, canceled := false) -> void:
	if not _grab.is_finite():
		return
	var moved := absf(p.x - _grab.x) > TAP
	_grab = Vector2.INF
	if _leaving:
		return
	if canceled:
		_roll(worn(cat), 0.30)
	elif moved:
		wear(clampi(roundi(turn), 0, tiles.size() - 1))
	else:
		for i in tiles.size():
			var off := (p - tile_px(i)).rotated(-tiles[i].rotation).abs() / tiles[i].scale
			if off.x < tiles[i].size.x * 0.5 and off.y < tiles[i].size.y * 0.5:
				wear(i)
				return
		_roll(worn(cat), 0.30)


func wear(i: int) -> void:
	_roll(i, 0.30)
	for k in tiles.size():
		tiles[k].equip(k == i)
	game.fx.sfx("card-play", 1.1, -7.0)
	match cat:
		2:
			game.entrance = i
			game.numeral.entrance = i
		3:
			game.wear_font(i)
			for t in tiles:
				t.queue_redraw()
		_:
			game.gear[hero][cat] = i
	_tell()
	game._show_options()
	game._save()
	if cat != 3 or _stage.is_empty():  # com cartas na mesa, os numeros delas ja mudaram
		_demonstrate()


func switch_hero(who: int) -> void:
	if _leaving or who == hero:
		return
	hero = who
	for i in 2:
		faces[i].chosen = i == who
	if showing:
		_stale = true
	else:
		_clear_stage()
	create_tween().tween_method(_turn_table, 1.0 - who, float(who), 0.25)
	open(0)


## 0 = a mesa como na partida; 1 = as duas cores trocadas de lado.
func _turn_table(v: float) -> void:
	for side in 2:
		var tone: Color = Kit.PRIMARY[side].lerp(Kit.PRIMARY[1 - side], v)
		game.arena._mat.set_shader_parameter(["ink_near", "ink_far"][side], tone)
		game.arena._piles[2 + side].set_shader_parameter("ink", tone)


# ------------------------------------------------------------ a demonstracao

func _demonstrate() -> void:
	_again = true
	if showing:
		return  # a que esta na mesa termina antes
	showing = true
	while _again and not _leaving:
		_again = false
		_clear_stage()
		Kit.swapped = hero == 1
		if cat == 2:
			await _show_numeral()
		else:
			await _show_throw()
	Kit.swapped = false
	showing = false
	if _stale:
		_stale = false
		_clear_stage()


func _clear_stage() -> void:
	for c in _stage:
		c.remove_from_group("field")
		c.tween_param("burn", 0.0, 1.0, 0.20).tween_callback(c.queue_free)
	_stage.clear()


func _card(rank: int, suit: int, px: Vector2) -> Card:
	var c := Card.new().setup(rank, suit, 0)
	c.revealed = true
	c.param("ink", Kit.ACCENT[hero])
	for back in [1, 2]:
		c._mats[back].set_shader_parameter("cell", Vector2((52 + hero) % Kit.ATLAS_COLS, (52 + hero) / Kit.ATLAS_COLS))
	game.add_child(c)
	c.global_transform = game.rig.goal * Transform3D(Basis().scaled(Vector3.ONE * game.HAND_SCALE), game.rig.at(px, game.HAND_DEPTH - 0.27 * Rig.FAR))
	_stage.append(c)
	return c


func _show_throw() -> void:
	var c := _card(9, 3, Vector2(540, 1600))
	c.spot = Arena.slot_pos(0, 1)
	await game.throws.play(c, game.slot_xf(0, 1, false, true), game.gear[hero][0], game.gear[hero][1])


func _show_numeral() -> void:
	var cards: Array[Card] = []
	for i in 3:
		cards.append(_card(8, i, Vector2(300 + 240 * i, 2120)))
	await game.numeral.rehearse(cards)


## Jogar: a tela some e a mesa volta a ser a da partida.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween().set_parallel()
	for group: Control in [_top, _low, _rim]:
		tw.tween_property(group, "modulate:a", 0.0, 0.25)
	while showing:
		await get_tree().process_frame
	_clear_stage()
	var back: int = game.role(0)
	if hero != back:
		create_tween().tween_method(_turn_table, float(hero), 0.0, 0.25)
	await game.fx.wait(0.30)
	_turn_table(0.0)
	game.ui.visible = true
	game.stand.visible = true
	done.emit()
