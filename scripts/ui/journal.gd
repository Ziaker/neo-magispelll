class_name Journal
extends Node
## O registro da partida. As 3 ultimas jogadas ficam a esquerda de Opcoes e Glossario; tocar nelas abre a folha inteira, com filtros.
## As frases saem dos acontecimentos do motor (tale.gd). Segue a regra do Glossario: abre so quando o jogo espera por voce,
## e fecha sozinho quando o oponente usa uma magia, porque voce pode precisar reagir.

const TIME := 0.45
const STEP := 56.0                 ## altura de cada linha curta
const LETTERS := 46
const FEWEST := 36                 ## linha comprida encolhe ate aqui e depois ganha reticencias

var game: Node3D
var open := false
var u := 0.0
var now := 0.0
var speed := 0.0
var held := false
var who := -1                      ## filtro: -1 = todos
var kinds := [true, true, true, true, true]
var lines: Array[Dictionary] = []
var latest: Array[Dictionary] = [] ## as jogadas que a mesa ja mostrou
var heard := [null, -1]            ## a partida e quantos acontecimentos dela ja viraram linhas curtas
var read := 0                      ## e quantos estao na folha aberta
var rolled := 0.0                  ## ate que linha as curtas ja correram
var layer := CanvasLayer.new()
var catcher := Control.new()
var dark := ColorRect.new()
var strip := Control.new()
var frame := Control.new()         ## a moldura que cresce, com a folha dentro
var sheet := JournalSheet.new()
var edge := Control.new()
var title := Label.new()
var close: Plate
var chips: Array[Plate] = []
var _version := 0                  ## muda quando as linhas curtas mudam
var _stripped := []                ## o que a faixa mostrava quando foi desenhada
var _edged := []                   ## e a moldura da folha
var _cut := {}                     ## [texto, largura] -> [o que cabe, tamanho da letra]
var _cut_for: Font
var _told: Array[Dictionary] = []  ## as frases ja feitas: so os acontecimentos novos viram outras
var _told_of := []                 ## a partida, o idioma e os nomes delas
var _told_count := 0               ## quantos acontecimentos elas contam
var _hid := false                  ## a folha tapa a tela toda: a camera nao precisa ver a mesa
var _mask := 0                     ## o que ela via antes


func setup(main: Node3D) -> Journal:
	game = main
	return self


func _ready() -> void:
	game.ui.add_child(strip)
	strip.clip_contents = true
	strip.draw.connect(_draw_strip)
	strip.gui_input.connect(_on_strip)
	layer.layer = 3
	add_child(layer)
	catcher.visible = false
	catcher.gui_input.connect(_on_drag)
	layer.add_child(catcher)
	dark.color = Kit.VOID
	catcher.add_child(dark)
	frame.clip_contents = true
	catcher.add_child(frame)
	sheet.fs = 60
	frame.add_child(sheet)
	edge.draw.connect(func() -> void: _box(edge, edge.size))
	frame.add_child(edge)
	for c: Control in [dark, frame, edge]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_override("font", Kit.FONT)
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Kit.CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text = "Registro"
	catcher.add_child(title)
	for i in 8:
		var words: Array = ["Todos", "", ""] + Tale.KINDS
		var b := Plate.new().setup(Rect2(100, 100, 200, 90), words[i], 42 if i < 3 else 38, true)
		b.color = Kit.CREAM
		b.pressed.connect(_filter.bind(i))
		catcher.add_child(b)
		chips.append(b)
	close = Plate.new().setup(Rect2(310, 1760, 460, 120), "Fechar", 60, true)
	close.color = Kit.CREAM
	close.pressed.connect(_shut)
	catcher.add_child(close)


# ------------------------------------------------------------------ as 3 ultimas linhas

## Todas as jogadas ate agora, em frases.
func _tell() -> Array[Dictionary]:
	var events: Array = game.engine.events
	var of := [game.engine, Lang.now(), Kit.NAMES.duplicate()]
	if of != _told_of or events.size() < _told_count:
		_told_of = of
		_told = []
		_told_count = 0
	if events.size() > _told_count:
		_told.append_array(Tale.tell(events.slice(_told_count), Kit.NAMES))
		_told_count = events.size()
	return _told


## So muda com a mesa parada: antes disso ela contaria o fim de um golpe que ainda nao se viu.
func _listen() -> void:
	if heard[0] != game.engine and not latest.is_empty():  # outra partida: as da que acabou somem ja
		latest.clear()
		_version += 1
		rolled = 0.0
	if game.phase == game.Phase.BUSY or game._fighting or game._flying > 0:
		return
	var now_at := [game.engine, game.engine.events.size()]
	if now_at == heard:
		return
	heard = now_at
	_version += 1
	latest = _tell().filter(func(l: Dictionary) -> bool: return int(l.kind) != 4)


func _draw_strip() -> void:
	strip.draw_rect(Rect2(Vector2.ZERO, strip.size), Color(Kit.VOID, 0.92))
	if latest.is_empty():
		_short(0, Lang.say("A partida começou"), -1, 1.0)
	for i in range(maxi(0, floori(rolled) - 3), mini(latest.size(), ceili(rolled))):
		var row := i - rolled + minf(3.0, maxf(rolled, 0.0))
		var age := rolled - 1.0 - i             # 0 = a mais nova
		_short(row, latest[i].text, int(latest[i].side), clampf(1.0 - 0.15 * age, 0.0, 1.0) * clampf(1.0 + row, 0.0, 1.0))
	_box(strip, strip.size)


func _short(row: float, text: String, side: int, seen: float) -> void:
	var fitted := _fit(text, strip.size.x - 44.0)
	text = fitted[0]
	var fs: int = fitted[1]
	var ink: Color = Kit.CREAM if side < 0 else Kit.ACCENT[side].lerp(Color.WHITE, 0.2)
	var y := 9.0 + (row + 0.5) * STEP + (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5
	strip.draw_string(Kit.FONT, Vector2(22, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ink, seen))


## A linha encolhida, e cortada se ainda assim nao couber.
func _fit(text: String, wide: float) -> Array:
	if _cut_for != Kit.FONT or _cut.size() > 40:
		_cut_for = Kit.FONT
		_cut.clear()
	var key := [text, wide]
	if _cut.has(key):
		return _cut[key]
	var fs := LETTERS
	while fs > FEWEST and Kit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > wide:
		fs -= 1
	if Kit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > wide:
		while text != "" and Kit.FONT.get_string_size(text + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > wide:
			text = text.left(-1)
		text = text.strip_edges() + "..."
	_cut[key] = [text, fs]
	return _cut[key]


## Moldura riscada, igual para as linhas curtas e para a folha.
func _box(c: Control, s: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(now * 7.0) % 3
	var k := [Vector2(5, 5), Vector2(s.x - 5, 5), s - Vector2(5, 5), Vector2(5, s.y - 5)]
	for p in 2:
		for i in 4:
			var line := PackedVector2Array()
			for n in 13:
				line.append(k[i].lerp(k[(i + 1) % 4], n / 12.0) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)))
			c.draw_polyline(line, Kit.ACCENT[0], 3.5, true)


func _on_strip(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_open()


# ------------------------------------------------------------------ a folha inteira

func _filter(i: int) -> void:
	if i < 3:
		who = i - 1
	else:
		kinds[i - 3] = not kinds[i - 3]
	_refresh()


func _refresh() -> void:
	for i in 8:
		chips[i].chosen = who == i - 1 if i < 3 else kinds[i - 3]
		chips[i].queue_redraw()
	read = game.engine.events.size()
	lines = _tell().filter(func(l: Dictionary) -> bool:
		return kinds[int(l.kind)] and (who < 0 or int(l.side) == who or int(l.side) < 0))
	sheet.fill(lines)
	sheet.scroll = sheet.last()


func _open() -> void:
	if open or u > 0.0 or not game.may_read():
		return
	game._close_menus()
	open = true
	who = -1
	kinds = [true, true, true, true, true]
	speed = 0.0
	for side in 2:  # os dois mudam de uma partida para a outra
		chips[side + 1].text = Kit.NAMES[side]
		chips[side + 1].color = Kit.ACCENT[side]
	_arrange(0.0)
	_refresh()
	catcher.visible = true


func _shut() -> void:
	if open:
		open = false


## Sem espera nem som: o jogo precisa da tela agora.
func dismiss() -> void:
	open = false
	held = false
	u = 0.0
	catcher.visible = false
	_hide_table(false)


## Com a folha aberta por inteiro o fundo dela tapa a mesa: a camera para de desenha-la.
func _hide_table(on: bool) -> void:
	if on == _hid:
		return
	_hid = on
	if on:
		_mask = game.rig.cull_mask
	game.rig.cull_mask = 0 if on else _mask


func _small() -> Rect2:
	return Rect2(20, 112, game.vs.x - 310, 186)


func _full() -> Rect2:
	return Rect2(20, 170, game.vs.x - 40, game.vs.y - 170 - 440)


func _arrange(e: float) -> void:
	var vs: Vector2 = game.vs
	var full := _full()
	catcher.size = vs
	dark.size = vs
	frame.position = _small().position.lerp(full.position, e)
	frame.size = _small().size.lerp(full.size, e)
	edge.size = frame.size
	sheet.size = full.size - Vector2(24, 24)
	sheet.position = Vector2(12, 12 if sheet.tall <= sheet.size.y else frame.size.y - full.size.y + 12)
	title.position = Vector2(0, 40)
	title.size = Vector2(vs.x, 110)
	for i in 8:
		var n := 3 if i < 3 else 5
		var k := i if i < 3 else i - 3
		var wide := (vs.x - 40.0) / n
		chips[i].place(Rect2(20.0 + wide * k + 6.0, vs.y - (420.0 if i < 3 else 300.0), wide - 12.0, 104))
	close.place(Rect2(vs.x * 0.5 - 230, vs.y - 168, 460, 128))


func _process(delta: float) -> void:
	now += delta
	_listen()
	var goal := float(latest.size())
	rolled = goal if rolled > goal else maxf(rolled, goal - 3.0)
	rolled = move_toward(lerpf(rolled, goal, 1.0 - exp(-9.0 * delta)), goal, delta * 0.4)
	strip.position = _small().position
	strip.size = _small().size
	strip.modulate.a = game.b_glossary.modulate.a      # no golpe ela sai junto com os botoes
	strip.mouse_filter = game.b_glossary.mouse_filter
	var beat := int(now * 7.0) % 3
	var shown := [beat, rolled, _version, strip.size, Kit.ACCENT[0], Kit.ACCENT[1], Kit.FONT, Lang.now()]
	if shown != _stripped:
		_stripped = shown
		strip.queue_redraw()
	if not open and u <= 0.0:
		return
	u = clampf(u + delta / (TIME if open else -TIME * 0.75), 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	if open and read != game.engine.events.size():  # o oponente jogou enquanto voce lia
		var below: bool = sheet.scroll >= sheet.last() - 8.0
		var from := sheet.scroll
		_refresh()
		if not below:
			sheet.scroll = from
	_arrange(e)
	if not held:
		sheet.scroll += speed * delta
		speed *= exp(-4.0 * delta)
		var end := clampf(sheet.scroll, 0.0, sheet.last())
		if sheet.scroll != end:
			speed *= exp(-20.0 * delta)
			sheet.scroll = lerpf(sheet.scroll, end, 1.0 - exp(-14.0 * delta))
	sheet.live(now)
	var framed := [beat, edge.size, Kit.ACCENT[0]]
	if framed != _edged:
		_edged = framed
		edge.queue_redraw()
	dark.modulate.a = smoothstep(0.0, 0.6, e)
	_hide_table(dark.modulate.a >= 1.0)
	sheet.modulate.a = smoothstep(0.2, 0.6, e)
	for n: CanvasItem in [title, close] + chips:
		n.modulate.a = smoothstep(0.5, 1.0, e)
	if u <= 0.0:
		catcher.visible = false


func _on_drag(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		held = e.pressed
		if held:
			speed = 0.0
	elif e is InputEventMouseMotion and held:
		speed = lerpf(speed, -e.relative.y * 60.0, 0.5)
		var out: bool = sheet.scroll - e.relative.y < 0.0 or sheet.scroll - e.relative.y > sheet.last()
		sheet.scroll -= e.relative.y * (0.25 if out else 1.0)
