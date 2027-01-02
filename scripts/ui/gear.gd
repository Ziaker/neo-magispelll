class_name Gear
extends CanvasLayer
## A tela de efeitos, antes da partida. No alto se escolhe contra quem jogar, e de quem sao os efeitos mostrados: os seus
## ou os do oponente. Nove abas dizem o que esta equipado; as opcoes da aba aberta giram numa roda,
## e a do alto e a equipada. Cada escolha se demonstra na propria mesa. Lancamento, chegada, golpe, magia, descarte e a contagem
## do Coringa sao de cada personagem; Magia Numeral e fonte valem para todos.

signal done

## Nome, se e universal, e as opcoes: nome e lugar na folha de cartas. As do golpe e as da magia mudam com o personagem
## (Strikes.OWN e Swap.OWN).
const CATS := [["Lançamento", false, [["Rasante", 55], ["Giro", 56], ["Cometa", 57]]],
	["Chegada", false, [["Cravar", 58], ["Onda", 59], ["Redesenho", 60]]],
	["Magia Numeral", true, [["Guilhotina", 61], ["Por baixo", 62]]],
	["Fonte", true, [["Giz", 63], ["Barlow", 64], ["Fredoka", 65], ["Playfair", 66]]],
	["Golpe", false, []],
	["Magia", false, []],
	["Descarte", false, [["Bolinha", 0], ["Aviãozinho", 1], ["Apagador", 2], ["Arremesso", 3]]],
	["Coringa", false, [["Número", 0], ["Fichas", 1], ["Vela", 2]]],
	["Som", false, []]]
enum {THROW, LANDING, NUMERAL, FONT, STRIKE, SPELL, TOSS, USES, SOUND}
const OWN := {THROW: 0, LANDING: 1, STRIKE: 2, SPELL: 3, TOSS: 4, USES: 5}  ## lugar em game.gear do que e de cada personagem
## As folhas de desenhos proprias, em assets/cards: os golpes, na ordem de Strikes.TITLE; as magias, as de Swap.OWN, um personagem
## depois do outro; os descartes, na ordem de CATS; e a contagem do Coringa, na ordem de Uses. So existem com esta tela aberta.
const SHEETS := {STRIKE: "golpes", SPELL: "magias", TOSS: "descartes", USES: "contagem"}
const LAUNCHES := "lancamentos"   ## em ingles as outras abas tambem tem folha: tools/ingles/folhas.py
const FIRST := 55                ## a primeira opcao da folha de cartas; em ingles elas tem fileira propria
const RAGES := ["Cisão", "Rugido"]   ## o Monstro da Besta divide a aba Magia com o Q dela: um de cada fica equipado
const RAGE := 6                       ## o lugar dele em game.gear
const COLS := 5
const TAB := Vector2(1046.0 / COLS, 88.0)  ## de uma aba a outra: duas fileiras
const TABS_TOP := 1406.0              ## logo abaixo da borda da mesa
const HUB := Vector2(540, 2645)       ## centro da roda, abaixo do pe da tela
const RADIUS := 900.0
const STEP := 0.277                   ## de uma opcao a outra, em radianos
const SIDE := 216.0                   ## largura de uma opcao
const WHEEL_TOP := 1582.0
const TAP := 24.0                     ## menos que isso de arraste e um toque

var game: Node3D
var hero := 0                         ## de quem sao os efeitos na tela: 0 = Mago, 1 = o oponente
var cat := 0
var _rages := false                   ## na aba Magia da Besta, a ultima escolha foi do Monstro
var turn := 0.0                       ## a opcao que esta no alto
var tabs: Array[Plate] = []
var faces: Array[Plate] = []
var foes: Array[Plate] = []           ## contra quem
var tiles: Array[Tile] = []
var go: Plate
var showing := false                  ## uma demonstracao esta na mesa
var _again := false                   ## escolheram outra enquanto isso
var _stale := false                   ## e esta ja nao e de quem esta na tela
var _leaving := false
var _leaves := "Jogar"
var _hold := Control.new()            ## segura todo toque que nao for de um botao
var _top := Control.new()
var _low := Control.new()
var _rim := Control.new()
var _tab_names: Array[Word] = []
var _worn: Array[Word] = []
var _stage: Array[Card] = []
var _trade: SpellFx                   ## a magia que esta sendo demonstrada
var _song: Tune                       ## e o som de magia
var _kind := 0                        ## na aba Som, a magia da ultima escolha
var _spin: Tween
var _grab := Vector2.INF
var _from := 0.0
var _rows := {}                       ## nome -> folha ja carregada
var _asked := {}                      ## caminho das que ainda se carregam por tras
var _rimmed := []                     ## o que o aro mostrava quando foi desenhado


class Word extends Control:
	var text := ""
	var fs := 40
	var ink := Kit.CREAM
	var room := INF              ## a letra encolhe para caber nesta largura
	var _drawn := []

	func _process(_delta: float) -> void:
		var key := [text, fs, ink, room, Kit.FONT, Lang.now()]
		if key != _drawn:
			_drawn = key
			queue_redraw()

	func _draw() -> void:
		var said := Lang.say(text)
		var w := Kit.FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var fit := floori(fs * minf(1.0, room / maxf(w, 1.0)))
		w = Kit.FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x
		draw_string(Kit.FONT, Vector2(-w * 0.5, fit * 0.33), said, HORIZONTAL_ALIGNMENT_LEFT, -1, fit, ink)


## Uma opcao: um desenho da folha de cartas, dos golpes ou das magias.
class Tile extends Control:
	var cell := Vector2.ZERO
	var row: Texture2D           ## a folha propria, de uma fileira so; nula = a de cartas
	var on := 0.0

	func make(index: int, wide: float, ink: Color, equipped: bool, sheet: Texture2D = null) -> Tile:
		row = sheet
		cell = Vector2(index, 0) if row != null else Vector2(index % Kit.ATLAS_COLS, index / Kit.ATLAS_COLS)
		size = Vector2(wide, wide / 0.7)
		pivot_offset = size * 0.5
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		on = 1.0 if equipped else 0.0
		material = Kit.material("folha", {"cell": cell, "grid": _grid(), "ink": ink, "on": on})
		return self

	func _grid() -> Vector2:
		return Vector2(roundf(row.get_width() / (row.get_height() * 0.7)), 1) if row != null else Vector2(Kit.ATLAS_COLS, Kit.ATLAS_ROWS)

	func equip(yes: bool) -> void:
		var to := 1.0 if yes else 0.0
		if to != on:
			create_tween().tween_method(func(v: float) -> void: material.set_shader_parameter("on", v), on, to, 0.18)
			on = to

	func _draw() -> void:
		var sheet: Texture2D = row if row != null else Kit.ATLAS
		var one := sheet.get_size() / _grid()
		draw_texture_rect_region(sheet, Rect2(Vector2.ZERO, size), Rect2(cell * one, one))


## Uma opcao da aba Som: a letra da magia e o nome do som, riscados aqui mesmo.
class Note extends Tile:
	var head := ""
	var title := ""
	var tone := Color.WHITE

	func scribe(kind: String, named: String, wide: float, color: Color, equipped: bool) -> Note:
		head = kind
		title = named
		tone = color
		size = Vector2(wide, wide / 0.7)
		pivot_offset = size * 0.5
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		on = 1.0 if equipped else 0.0
		return self

	func equip(yes: bool) -> void:
		var to := 1.0 if yes else 0.0
		if to != on:
			create_tween().tween_method(func(v: float) -> void:
				on = v
				queue_redraw(), on, to, 0.18)

	func _draw() -> void:
		var c := (tone * 0.62).lerp(tone.lerp(Color.WHITE, 0.35), on)
		c.a = 1.0
		draw_rect(Rect2(Vector2.ZERO, size), Kit.VOID)
		if on > 0.0:
			for k in range(1, 26):  # a hachura de equipado
				var a := Vector2(k * 21.0, 8.0)
				var b := Vector2(k * 21.0 - size.y, size.y + 8.0)
				var cut := Geometry2D.intersect_polyline_with_polygon([a, b], [Vector2(8, 8), Vector2(size.x - 8, 8), size - Vector2(8, 8), Vector2(8, size.y - 8)])
				for part: PackedVector2Array in cut:
					draw_polyline(part, Color(c, 0.30 * on), 2.0, true)
		draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), c, false, 4.0, true)
		_line(head, size.y * 0.36, 96, c)
		var words := Lang.say(title).split(" ")
		var rows: Array[String] = [""]
		for w: String in words:
			if rows[-1] != "" and (rows[-1] + " " + w).length() > 11:
				rows.append("")
			rows[-1] = (rows[-1] + " " + w).strip_edges()
		for i in rows.size():
			_line(rows[i], size.y * 0.72 + 38.0 * (i - (rows.size() - 1) * 0.5), 36, c)

	func _line(text: String, y: float, fs: int, c: Color) -> void:
		var said := Lang.say(text)
		var fit := floori(fs * minf(1.0, (size.x - 30.0) / maxf(Kit.FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 1.0)))
		var at := Vector2((size.x - Kit.FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x) * 0.5, y + fit * 0.33)
		draw_string_outline(Kit.FONT, at, said, HORIZONTAL_ALIGNMENT_LEFT, -1, fit, 12, Kit.VOID)
		draw_string(Kit.FONT, at, said, HORIZONTAL_ALIGNMENT_LEFT, -1, fit, c)


## "leaves" e a palavra do botao que sai daqui.
func setup(main: Node3D, leaves := "Jogar") -> Gear:
	_leaves = leaves
	game = main
	layer = 2
	return self


func _ready() -> void:
	for name: String in SHEETS.values() + ([LAUNCHES] if Lang.now() == 1 else []):
		var path := "res://assets/cards/%s.png" % _named(name)
		if ResourceLoader.load_threaded_request(path) == OK:
			_asked[path] = true
	game.ui.visible = false
	game.stand.visible = false
	game.pointer_down = false
	_hold.gui_input.connect(_touch)
	add_child(_hold)
	for group: Control in [_rim, _low, _top]:
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(group)
	_rim.draw.connect(_draw_rim)
	_word(_top, "Contra", Vector2(170, 70), 76, Kit.CREAM)
	_word(_top, "Efeitos", Vector2(170, 182), 76, Kit.CREAM)
	var names := Kit.HEROES.duplicate()
	var wide := names.map(func(t: String) -> float: return Kit.FONT.get_string_size(Lang.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x + 44.0)
	var spare: float = (670.0 - 14.0 * (names.size() - 1) - wide.reduce(func(sum: float, w: float) -> float: return sum + w)) / names.size()
	var x := 370.0
	if game.lots:  # quem e, so se sabe na partida: nem o nome nem os efeitos dele aparecem
		names = []
		var drawn := _plate(_top, "Aleatório", Rect2(370, 28, 690, 84), 42, Kit.CREAM)
		drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in names.size():  # cada nome na sua largura, e a fila inteira sempre no mesmo espaco
		foes.append(_plate(_top, names[i], Rect2(x, 28, wide[i] + spare, 84), 42, Kit.TONES[i][1]))
		foes[i].pressed.connect(func() -> void: switch_foe(i))
		foes[i].chosen = i == game.foe
		foes[i].enabled = i != game.me  # ninguem enfrenta a si mesmo
		x += wide[i] + spare + 14.0
	for i in 2:
		faces.append(_plate(_top, Kit.HEROES[_seated(i)], Rect2(560 + 250 * i, 140, 230, 84), 42, Kit.ACCENT[i]))
		faces[i].pressed.connect(func() -> void: switch_hero(i))
		faces[i].chosen = i == hero
		faces[i].visible = i == 0 or not game.lots
	go = _plate(_top, _leaves, Rect2(20, 262, 1040, 104), 56, Kit.CREAM)
	go.pressed.connect(leave)
	for c in CATS.size():
		var at := Vector2(20, TABS_TOP) + TAB * Vector2(c % COLS, c / COLS)
		tabs.append(_plate(_low, "", Rect2(at, TAB - Vector2(6, 6)), 34, ink(c)))
		tabs[c].pressed.connect(func() -> void: open(c))
		_tab_names.append(_word(_low, CATS[c][0], at + Vector2(TAB.x * 0.5 - 3.0, 18), 30, ink(c)))
		_worn.append(_word(_low, "", at + Vector2(TAB.x * 0.5 - 3.0, 56), 40, Kit.CREAM))
		_tab_names[c].room = TAB.x - 26.0
		_worn[c].room = TAB.x - 26.0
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
	var key := [floorf(game._time * 7.0), turn, ink(cat)]
	if key != _rimmed:
		_rimmed = key
		_rim.queue_redraw()


func _exit_tree() -> void:
	for path: String in _asked:  # o que se pediu e ninguem usou precisa ser recolhido
		ResourceLoader.load_threaded_get(path)
	_asked.clear()


static func _named(sheet: String) -> String:
	return sheet + "_en" if Lang.now() == 1 else sheet


func _row(sheet: String) -> Texture2D:
	var name := _named(sheet)
	if not _rows.has(name):
		var path := "res://assets/cards/%s.png" % name
		_rows[name] = ResourceLoader.load_threaded_get(path) if _asked.erase(path) else load(path)
	return _rows[name]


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


## O personagem que esta na tela, e o que ele tem equipado.
func _who() -> int:
	return _seated(hero)


func _seated(i: int) -> int:
	return game.foe if i == 1 else game.me


func _mine() -> Array:
	return game.gear[_who()]


## Quem tem dois efeitos na aba Magia tem duas escolhas nela.
func _split() -> int:
	return Swap.OWN[1].size() if _who() == 1 else 99


## A opcao que fica no alto quando a aba se abre.
func worn(c: int) -> int:
	if c == SOUND:
		var all := _songs()
		for i in all.size():
			if all[i][1] == _kind and on(c, i):
				return i
		for i in all.size():  # este personagem nao tem extras daquela magia
			if on(c, i):
				return i
		return 0
	if c == SPELL and _rages and _who() == 1:
		return _split() + _mine()[RAGE]
	return _mine()[OWN[c]] if c in OWN else game.entrance if c == NUMERAL else game.font


## As opcoes da aba Som: [nome, magia, estilo]. So as magias com mais de um som.
func _songs() -> Array:
	var all := []
	for kind in Tune.KINDS.size():
		var own: Array = Tune.OWN[_who()][kind]
		if not own.is_empty() and own[1].size() > 1:
			for i: int in own[1].size():
				all.append([own[1][i][0], kind, i])
	return all


## Se esta opcao esta equipada.
func on(c: int, i: int) -> bool:
	if c == SOUND:
		var it: Array = _songs()[i]
		return game.tunes[_who()][it[1]] == it[2]
	if c == SPELL and _who() == 1:
		return i == (_mine()[OWN[SPELL]] if i < _split() else _split() + _mine()[RAGE])
	return i == worn(c)


func choices(c: int) -> Array:
	if c == SOUND:
		return _songs()
	if c == SPELL:
		var before: int = Swap.OWN.slice(0, _who()).reduce(func(sum: int, own: Array) -> int: return sum + own.size(), 0)
		var names: Array = Swap.OWN[_who()] + (RAGES if _who() == 1 else [])
		return range(names.size()).map(func(i: int) -> Array: return [names[i], before + i])
	if c != STRIKE:
		return CATS[c][2]
	return Strikes.OWN[_who()].map(func(k: String) -> Array: return [Strikes.TITLE[k], Strikes.TITLE.keys().find(k)])


func ink(c: int) -> Color:
	return Kit.CREAM if CATS[c][1] else Kit.ACCENT[hero]


func _draw_rim() -> void:
	var b := floorf(game._time * 7.0)
	_rim.draw_rect(Rect2(-2000, 1404, 5080, 600), Kit.VOID)  # as cartas da demonstracao saem de tras da roda
	for r: float in [RADIUS + 161.0, RADIUS - 161.0]:
		for k in 60:
			var a := -PI * 0.5 + (k - 30) * 0.045 - fposmod(turn * STEP, 0.045)
			_rim.draw_line(HUB + Vector2.from_angle(a) * (r + sin(k + b) * 1.5), HUB + Vector2.from_angle(a + 0.028) * (r + cos(k + b) * 1.5), Color(ink(cat), 0.55), 4.0, true)


# ---------------------------------------------------------------------- a roda

func open(c: int, anim := true) -> void:
	if _leaving:
		return
	if choices(c).is_empty():  # quem ainda nao tem golpe proprio, ou magia com mais de um efeito
		c = THROW
	if cat == STRIKE and c != STRIKE:
		game.hush()
	_cut()
	cat = c
	game.stand.visible = c == STRIKE  # o golpe se demonstra no rosto do oponente, ou sai dele
	for t in tiles:
		t.queue_free()
	tiles.clear()
	var all := choices(c)
	var sheet: Texture2D = null
	if c in SHEETS or Lang.now() == 1:
		sheet = _row(SHEETS.get(c, LAUNCHES))
	for i in all.size():
		var t: Tile = Note.new().scribe(Tune.KINDS[all[i][1]], all[i][0], SIDE, ink(c), on(c, i)) if c == SOUND else Tile.new().make(all[i][1] - (FIRST if sheet != null and not c in SHEETS else 0), SIDE, ink(c), on(c, i), sheet)
		_low.add_child(t)
		tiles.append(t)
	_tell()
	if anim:
		game.fx.sfx("ui-tap", 1.0, -4.0)
		_wheel(worn(c) + 1.6)
		_roll(worn(c), 0.34, Tween.TRANS_CUBIC)
	else:
		_wheel(worn(c))


func _tell() -> void:
	for c in CATS.size():
		tabs[c].chosen = c == cat
		tabs[c].color = ink(c)
		_tab_names[c].ink = ink(c)
		var all := choices(c)
		tabs[c].enabled = not all.is_empty()
		_worn[c].text = all[worn(c)][0] if tabs[c].enabled else ""
		for it: Control in [tabs[c], _tab_names[c], _worn[c]]:  # buscar a folha pode ter desenhado tudo antes de escrito
			it.queue_redraw()
	_rim.queue_redraw()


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
		var prev_notch := roundi(turn)
		_wheel(clampf(_from - (p.x - _grab.x) / (RADIUS * STEP), -0.35, tiles.size() - 0.65))
		if roundi(turn) != prev_notch:
			game.fx.sfx("ui-wheel-tick", 1.0 + 0.04 * clampf(turn, 0.0, 4.0), -5.0)


func drop(p: Vector2, canceled := false) -> void:
	if not _grab.is_finite():
		return
	var moved := absf(p.x - _grab.x) > TAP
	_grab = Vector2.INF
	if _leaving:
		return
	if canceled:
		_roll(worn(cat), 0.30)
	elif moved and cat == SOUND:  # sao muitas: o arraste so passeia, e o toque equipa
		_roll(clampi(roundi(turn), 0, tiles.size() - 1), 0.30)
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
	_cut()
	_roll(i, 0.30)
	game.fx.sfx("ui-equip", 1.0, -3.0)
	match cat:
		NUMERAL:
			game.entrance = i
			game.numeral.entrance = i
		FONT:
			game.wear_font(i)
			for t in tiles:
				t.queue_redraw()
		SOUND:
			_kind = _songs()[i][1]
			game.tunes[_who()][_kind] = _songs()[i][2]
		_:
			_rages = cat == SPELL and i >= _split()
			if _rages:
				_mine()[RAGE] = i - _split()
			else:
				_mine()[OWN[cat]] = i
	for k in tiles.size():
		tiles[k].equip(on(cat, k))
	_tell()
	game._save()
	if cat != FONT or _stage.is_empty():  # com cartas na mesa, os numeros delas ja mudaram
		_demonstrate()


func switch_hero(who: int) -> void:
	if _leaving or who == hero:
		return
	_cut()
	hero = who
	for i in 2:
		faces[i].chosen = i == who
	_sweep()
	create_tween().tween_method(_turn_table, 1.0 - who, float(who), 0.25)
	open(0)


## Outro oponente: a mesa, as cartas e a aba dele mudam de nome e de cor na hora.
func switch_foe(who: int) -> void:
	if _leaving or who == game.foe or not foes[who].enabled:
		return
	_cut()
	game.hush()
	game.meet(who)
	game._save()
	for i in foes.size():
		foes[i].chosen = i == who
	faces[1].text = Kit.HEROES[who]
	faces[1].color = Kit.ACCENT[1]
	_turn_table(hero)
	if hero == 1:
		_sweep()
	open(cat, hero == 1)


## A demonstracao que esta na mesa ja nao e de quem esta na tela.
func _sweep() -> void:
	if showing:
		_stale = true
	else:
		_clear_stage()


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
		Kit.swapped = hero == 1 and cat != STRIKE
		match cat:
			NUMERAL: await _show_numeral()
			SPELL when _who() == 0: await _show_illusion()
			SPELL when _rages: await _show_rage()
			SPELL: await _show_swap()
			USES: await _show_uses()
			SOUND: await _show_sound()
			TOSS: await _show_toss()
			STRIKE: await game.rehearse(0, [1 if _who() == game.role(0) else 0])
			_: await _show_throw()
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
	await game.throws.play(c, game.slot_xf(0, 1, false, true), _mine()[0], _mine()[1])


func _show_numeral() -> void:
	var cards: Array[Card] = []
	for i in 3:
		cards.append(_card(8, i, Vector2(300 + 240 * i, 2120)))
	await game.numeral.rehearse(cards)


## A magia da Besta, do lado de ca: a carta do slot do outro e a numeral do Cemiterio trocam de lugar.
func _show_swap() -> void:
	var magic := _card(11, 0, Vector2(540, 1050))
	var prey := _card(8, 3, Vector2.ZERO)
	var numeral := _card(4, 1, Vector2.ZERO)
	prey.side = 1
	prey.param("ink", Kit.hot(1, 0.0))
	prey.spot = Arena.slot_pos(1, 1)
	prey.global_transform = game.slot_xf(1, 1, false, true)
	prey.lie_down(Arena.CARD_Y)
	numeral.spot = Arena.GRAVE
	numeral.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(0))
	numeral.lie_down(numeral.global_position.y)
	var it := Swap.make(_mine()[OWN[SPELL]])
	await _perform(it, it.swap.bind(game, magic, prey, numeral, 1, 1))
	game.field[1].fill(null)
	game.grave.clear()


## O som da magia escolhida, no tempo em que ela o toca.
func _show_sound() -> void:
	_song = Tune.of(game.fx, _who(), _kind, game.tunes[_who()][_kind])
	_song.start()
	while is_instance_valid(_song):
		await get_tree().process_frame


## O Monstro da Besta: a carta do slot do meio dobra.
func _show_rage() -> void:
	var joker := _card(54, 0, Voice.ASIDE)
	joker.global_transform = game.rig.goal * Transform3D(Basis().scaled(Vector3.ONE * 190.0 * Rig.HALF / 540.0 * Voice.DEEP), game.rig.at(Voice.ASIDE, Voice.DEEP))
	var pet := _card(8, 3, Vector2.ZERO)
	pet.spot = Arena.slot_pos(0, 1)
	pet.global_transform = game.slot_xf(0, 1, false, true)
	pet.lie_down(Arena.CARD_Y)
	var it := Rage.of(_mine()[RAGE])
	await _perform(it, it.roar.bind(game, joker, pet))


## A contagem do Coringa: ele chega a Zona Monstro e gasta os tres usos. Outra escolha a interrompe entre um e outro.
func _show_uses() -> void:
	var joker := _card(54, 0, Vector2(540, 1600))
	var count := Uses.new().setup(joker, game.fx, _mine()[OWN[USES]])
	joker.spot = Arena.monster_pos(0)
	await game.throws.play(joker, game.monster_home(0), _mine()[0], _mine()[1])
	count.arrive()
	for i in 4:
		await game.fx.wait(0.85)
		if _again or _leaving or _stale:
			return
		if i < 3:
			count.spend(i + 1)


## O descarte: tres cartas saem de baixo, como de uma mao, e acabam no Cemiterio.
func _show_toss() -> void:
	var cards: Array[Card] = []
	for i in 3:
		cards.append(_card([4, 10, 7][i], [1, 0, 3][i], Vector2(370 + 170 * i, 1330)))
	var it := Toss.of(_mine()[OWN[TOSS]])
	await _perform(it, it.throw.bind(game, 0, cards))
	game.grave.clear()


## O Monstro do Mago: o 4 do seu slot copia o 9 do outro.
func _show_illusion() -> void:
	var joker := _card(54, 0, Voice.ASIDE)
	joker.global_transform = game.rig.goal * Transform3D(Basis().scaled(Vector3.ONE * 190.0 * Rig.HALF / 540.0 * Voice.DEEP), game.rig.at(Voice.ASIDE, Voice.DEEP))
	var source := _card(8, 0, Vector2.ZERO)
	var target := _card(3, 1, Vector2.ZERO)
	source.side = 1
	source.param("ink", Kit.hot(1, 0.0))
	for at: Array in [[source, 1, 0], [target, 0, 1]]:
		at[0].spot = Arena.slot_pos(at[1], at[2])
		at[0].global_transform = game.slot_xf(at[1], at[2], false, true)
		at[0].lie_down(Arena.CARD_Y)
	var it := Illusion.of(_mine()[OWN[SPELL]])
	if it is Puppet:
		it.room = 290.0  # o Coringa e a cruzeta ficam abaixo dos botões; a partida não muda
	await _perform(it, func() -> void:
		if it is Puppet:  # com o som equipado, como na partida
			_song = Tune.of(game.fx, 0, Tune.MONSTER, game.tunes[0][Tune.MONSTER])
			game.fx.only = "magia"
			_song.start()
		await it.mimic(game, 0, joker, source, target, 9)
		game.fx.only = "")


## As cartas se desenham na mesa e a magia toca, se ninguem escolher outra antes.
func _perform(it: SpellFx, play: Callable) -> void:
	for c in _stage:
		c.conceal(false)
		c.tween_param("burn", 1.0, 0.0, 0.25)
	_trade = it
	await game.fx.wait(0.45)
	if _trade == it:
		await play.call()
	elif is_instance_valid(it):
		it.free()
	if _trade == it:
		_trade = null
	for c in _stage:
		game._held.erase(c)
		c.visible = true


## Outra escolha interrompe a magia que esta na mesa.
func _cut() -> void:
	if is_instance_valid(_song):
		_song.cut()
		game.fx.only = ""
	var it := _trade
	_trade = null
	if it != null and it.is_inside_tree():
		it.over = true
		it.set_process(false)
		it.finished.emit()
		it.queue_free()


## Jogar: a tela some e a mesa volta a ser a da partida.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	_cut()
	game.hush()
	var tw := create_tween().set_parallel()
	for group: Control in [_top, _low, _rim]:
		tw.tween_property(group, "modulate:a", 0.0, 0.25)
	while showing:
		await get_tree().process_frame
	_clear_stage()
	if hero != 0:
		create_tween().tween_method(_turn_table, float(hero), 0.0, 0.25)
	await game.fx.wait(0.30)
	game.draw_lots()
	_turn_table(0.0)
	game.ui.visible = true
	game.stand.visible = true
	done.emit()
