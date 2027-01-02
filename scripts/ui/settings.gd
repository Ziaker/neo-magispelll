class_name Settings
extends CanvasLayer
## A tela de opcoes principal, "O oponente mostra": em cima a mesa continua viva, e cada mudanca se ve e se ouve ali na hora; embaixo
## ficam as escolhas, com uma fila de sinais para trocar de assunto. Abre pela engrenagem no canto do titulo e volta a ele.
## O que e do aparelho mora em prefs.gd; as opcoes da partida, em main.gd. As aulas do Tutorial (lesson.gd) recomecam a cena, e voltam
## para a aba delas.

## Cada linha: chave, nome, tipo e escolhas. "lig" = liga e desliga, "esc" = escolhas, "regua" = volume, "ir" = abre outra tela.
const SECTIONS := [
	{"name": "Idioma", "sign": "fala", "rows": [["language", "Idioma", "esc", Lang.NAMES]]},
	{"name": "Som", "sign": "som", "rows": [["volume", "Volume", "regua", []], ["sound", "Som", "lig", []], ["sounds", "Lista de sons", "ir", ["Abrir"]], ["vibration", "Vibração", "lig", []]]},
	{"name": "Efeitos", "sign": "raio", "rows": [["shake", "Tremor", "lig", []], ["flash", "Clarão", "lig", []],
		["particles", "Partículas", "lig", []]]},
	{"name": "Desempenho", "sign": "ponteiro", "rows": [["frames", "Quadros por segundo", "esc", ["30", "60"]], ["quality", "Qualidade", "esc", ["Baixa", "Média", "Alta"]]]},
	{"name": "Partida", "sign": "carta", "rows": [["loss", "Perder vida", "esc", Wound.NAMES], ["reactions", "Reações", "esc", ["Não", "1", "2", "3"]],
		["pause", "Pausa após magia", "esc", ["Não", "1 s", "2 s", "3 s", "4 s", "5 s"]], ["toss_by", "Descarte", "esc", ["Tocar", "Arrastar"]],
		["draw_by", "Compra", "esc", ["Automática", "Manual"]], ["pace", "Ritmo", "esc", ["Esperar", "Pular", "Escolher"]],
		["font", "Fonte", "esc", ["Giz", "Barlow", "Fredoka", "Playfair"]], ["gear", "Estilos de efeito", "ir", ["Abrir"]]]},
	{"name": "Tutorial", "sign": "livro", "rows": [["aula1", "Mão na mão", "ir", ["Jogar"]], ["aula2", "Assistir", "ir", ["Ver"]], ["aula3", "Desafios", "ir", ["Jogar"]]]},
]
const TABS := 6
const STAGE := 720.0              ## ate onde vai o palco, na tela de 1080 x 1920
const LIFT := 215.0               ## quanto a mesa sobe para o rosto e a borda dela caberem no palco

var title: Title
var game: Node3D
var vs := Vector2(1080, 1920)
var stage := STAGE
var open := false
var seen := 0.0                   ## 0 = titulo, 1 = opcoes
var section := 0
var rows: Array[Array] = []       ## por assunto, as linhas dele
var gear := Control.new()         ## a engrenagem no titulo
var back: Plate
var hearing: SoundList            ## a Lista de sons, quando esta aberta por cima
var dressing: Gear                ## a tela de estilos, quando esta aberta por cima
var _catcher := Control.new()
var _page := Control.new()
var _panel := Control.new()
var _talk := Control.new()        ## a fala do oponente
var _said := 0.0
var _slide := 0.0
var _now := 0.0
var _beat := 0
var _geared := -1                 ## o tremor com que a engrenagem foi desenhada
var _painted := []                ## e tudo o que o painel mostrava quando foi desenhado
var _spoke := false
var _heard := -1.0                ## o ultimo volume que tocou


func setup(from: Title) -> Settings:
	title = from
	game = from.game
	layer = 4
	return self


func _ready() -> void:
	gear.gui_input.connect(func(e: InputEvent) -> void:
		if _pressed(e) and title.waiting() and not open:
			open = true
			section = 0
			_slide = 0.0
			_arrange())
	gear.draw.connect(func() -> void: chalk_sign(gear, "roda", gear.size * 0.5, 62, Kit.CREAM, _beat))
	add_child(gear)
	_catcher.gui_input.connect(_touch)
	add_child(_catcher)
	add_child(_page)
	for c: Control in [_page, _panel, _talk]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_paint)
	_page.add_child(_panel)
	for s: Dictionary in SECTIONS:
		var list: Array[SettingsRow] = []
		for row: Array in s["rows"]:
			var l := SettingsRow.new().make(row, value(row[0]), Kit.ACCENT[0])
			l.chosen.connect(_on_chosen)
			if l.gauge != null:
				l.gauge.released.connect(func() -> void: Prefs.save())
			_panel.add_child(l)
			list.append(l)
		rows.append(list)
	_talk.draw.connect(_draw_talk)
	_page.add_child(_talk)
	back = Plate.new().setup(Rect2(), "Voltar", 60, true)
	back.color = Kit.CREAM
	back.pressed.connect(func() -> void: open = false)
	_page.add_child(back)
	_page.visible = false
	_catcher.visible = false
	get_viewport().size_changed.connect(_place)
	_place()


func _place() -> void:
	vs = get_viewport().get_visible_rect().size
	stage = STAGE + (vs.y - 1920.0) * 0.5   # o rosto dele fica a mesma distancia do meio em qualquer altura de tela
	_catcher.size = vs
	_page.size = vs
	_panel.size = Vector2(vs.x, vs.y - stage)
	gear.size = Vector2(170, 170)
	gear.position = Vector2(vs.x - 190, 20)
	back.place(Rect2(vs.x * 0.5 - 230, vs.y - 156, 460, 122))
	_arrange()


func _arrange() -> void:
	var room := vs.y - stage - 390.0
	for s in rows.size():
		var high := minf(190.0, room / rows[s].size())
		var y := 30.0 + (room - high * rows[s].size()) * 0.5
		for l: SettingsRow in rows[s]:
			l.visible = s == section
			l.place(Vector2(40, y), vs.x - 80.0, high - 10.0, 54 if high < 150.0 else 66)
			y += high


# ------------------------------------------------------------------ valores

func value(key: String) -> Variant:
	if key in Prefs.KEYS:
		return Prefs.value(key)
	return game.get(key) if key in game else 0


func line(key: String) -> SettingsRow:
	for list in rows:
		for l: SettingsRow in list:
			if l.key == key:
				return l
	return null


func _on_chosen(key: String, v: Variant) -> void:
	if not open or dressing != null or hearing != null:
		return
	if key == "gear":
		_dress()
		return
	if key == "sounds":
		_hear()
		return
	if key in Prefs.KEYS:
		Prefs.change(key, v, get_viewport())
		if key == "language":
			title.relabel()
			game._status(game._phase_name)
	elif key in game:
		if key == "font":
			game.wear_font(v)
		else:
			game.set(key, v)
		if key == "reactions":
			game.engine.config.reactions = v  # a primeira partida ja esta montada, mas ainda nao comecou
		game._save(title.rival())
	elif key.begins_with("aula"):
		open = false
		_leave(int(key.right(1)))
		return
	if line(key).kind != "ir":
		line(key).show_value(value(key))
	if key == "volume":
		if absf(float(v) - _heard) > 0.12:
			_heard = v
			game.fx.sfx("ui-wheel-tick")
	if key in ["language", "font"]:  # so estas mudam a largura das palavras
		_arrange()
	_shown(key)


## Uma aula: a tela escurece e a cena recomeca nela.
func _leave(which: int) -> void:
	set_process(false)
	_catcher.gui_input.disconnect(_touch)
	var dark := ColorRect.new()
	dark.color = Color(Lesson.DARK, 0.0)
	dark.size = vs
	add_child(dark)
	var tw := create_tween()
	tw.tween_property(dark, "color:a", 1.0, 0.30)
	await tw.finished
	game.start_lesson(which, title.rival())


## A Lista de sons abre por cima e volta para ca.
func _hear() -> void:
	hearing = SoundList.new()
	hearing.setup(game)
	game.add_child(hearing)
	await hearing.closed
	hearing.queue_free()
	hearing = null


## Estilos de efeito: a Roda abre por cima e volta para ca.
func _dress() -> void:
	dressing = Gear.new().setup(game, "Voltar")
	title.lend(true)
	visible = false
	game.rig.here = game.rig.goal
	game.add_child(dressing)
	await dressing.done
	dressing.queue_free()
	dressing = null
	title.lend(false)
	visible = true
	line("font").show_value(game.font)
	_arrange()


## Cada mudanca aparece no palco: a mesma pancada, com o que estiver ligado.
func _shown(key: String) -> void:
	match key:
		"language":
			_said = 2.6
			game.enemy.act("laugh")
		"shake", "flash", "particles", "sound", "vibration":
			_blow()
		"volume":
			game.enemy.react()


func _blow() -> void:
	game.enemy.act("slam" if game.enemy.has_method("slam") else "laugh")
	await game.fx.wait(0.12)
	var at: Vector3 = game.rig.here * game.rig.at(Vector2(540, 470), 8.0)
	game.fx.sfx("besta-k" if game.foe == 1 else "card-shatter", 1.0, -8.0)
	game.rig.shake(0.30, 0.45)
	game.fx.invert(Kit.hot(1, 0.15), 0.05)
	game.fx.sparks(26, Kit.hot(1, 0.4), {"from": at, "radius": 1.0, "aim": Vector3.UP, "spread": 1.0, "speed": 9.0, "gravity": 12.0, "life": 0.7, "size": Vector2(0.07, 0.16), "front": 99.0, "floor_y": -99.0})


# ------------------------------------------------------------------ o toque e o desenho

func _process(delta: float) -> void:
	_now += delta
	_beat = int(_now * 7.0)
	if dressing != null:
		return
	if game.from_class and title.waiting():   # de volta de uma aula
		game.from_class = false
		open = true
		section = TABS - 1
		_slide = section
		_arrange()
	var was := seen
	seen = move_toward(seen, 1.0 if open else 0.0, delta / 0.45)
	title.away = seen
	_page.visible = seen > 0.0
	_catcher.visible = seen > 0.0
	_page.modulate.a = smoothstep(0.25, 1.0, seen)
	gear.visible = seen < 1.0
	gear.modulate.a = (1.0 - smoothstep(0.0, 1.0, seen)) * title.ready_for_gear()
	if _beat % 3 != _geared:
		_geared = _beat % 3
		gear.queue_redraw()
	if seen <= 0.0 and was <= 0.0:
		return
	var e := smoothstep(0.0, 1.0, seen)
	game.rig.here = game.rig.goal * Transform3D(Basis(Vector3.RIGHT, -atan(LIFT * e / 540.0 * Rig.HALF)), Vector3.ZERO)
	_panel.position.y = stage + 500.0 * (1.0 - e)
	_slide = lerpf(_slide, section, 1.0 - exp(-14.0 * delta))
	if absf(_slide - section) < 0.0001:
		_slide = section
	_said = maxf(0.0, _said - delta / 0.9)
	var now_ := [_beat % 3, _slide, section, vs, stage, _panel.size, Kit.ACCENT[0], Kit.ACCENT[1], Kit.FONT, Lang.now()]
	if now_ != _painted:
		_painted = now_
		_panel.queue_redraw()
	if _said > 0.0 or _spoke:  # mais uma vez ao acabar, para apagar
		_spoke = _said > 0.0
		_talk.queue_redraw()


## O volume arrastado ainda pode estar fora do arquivo quando o jogo sai da frente ou a cena troca.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE:
			Prefs.save()


static func _pressed(e: InputEvent) -> bool:
	return e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed


func _touch(e: InputEvent) -> void:
	if not open or not _pressed(e):
		return
	for i in TABS:
		if _tab(i).has_point(e.position - _panel.position) and i != section:
			section = i
			_arrange()


## O centro do sinal de um assunto, na tela.
func tab_px(i: int) -> Vector2:
	return _panel.position + _tab(i).get_center()


func _tab(i: int) -> Rect2:
	var wide := (vs.x - 40.0) / TABS
	return Rect2(20 + wide * i, vs.y - stage - 344.0, wide, 176)


func _paint() -> void:
	_panel.draw_rect(Rect2(0, 0, _panel.size.x, _panel.size.y), Kit.VOID)
	var rng := RandomNumberGenerator.new()
	rng.seed = _beat % 3
	_rough(Vector2(0, 4), Vector2(vs.x, 4), Kit.ACCENT[1], 6.0, rng)
	_rough(Vector2(20, _tab(0).position.y - 6), Vector2(vs.x - 20, _tab(0).position.y - 6), Color(Kit.CREAM, 0.5), 4.0, rng)
	for i in TABS:
		var r := _tab(i)
		var mine := i == section
		var col: Color = Kit.ACCENT[0] if mine else Color(Kit.CREAM, 0.75)
		chalk_sign(_panel, SECTIONS[i]["sign"], r.position + Vector2(r.size.x * 0.5, 62), 54 if mine else 46, col, _beat)
		var name := Lang.say(SECTIONS[i]["name"])
		var fs := int(44.0 * minf(1.0, (r.size.x - 6.0) / Kit.FONT.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x))
		var w := Kit.FONT.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_panel.draw_string(Kit.FONT, r.position + Vector2((r.size.x - w) * 0.5, 150), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	var at: float = _tab(0).position.x + _tab(0).size.x * (_slide + 0.5)
	_rough(Vector2(at - 66, _tab(0).position.y - 6), Vector2(at + 66, _tab(0).position.y - 6), Kit.ACCENT[0], 12.0, rng)


func _rough(a: Vector2, b: Vector2, col: Color, w: float, rng: RandomNumberGenerator) -> void:
	var out := PackedVector2Array()
	var n := maxi(2, int(a.distance_to(b) / 60.0))
	for i in n + 1:
		out.append(a.lerp(b, float(i) / n) + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)))
	_panel.draw_polyline(out, col, w, true)


func _draw_talk() -> void:
	if _said <= 0.0:
		return
	var word: String = ["Olá!", "Hello!"][Lang.now()]
	var k := clampf(_said, 0.0, 1.0)
	var c := Vector2(vs.x * 0.5 + 330, stage - 520.0)
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * 170, sin(a) * 92) * (1.0 + 0.02 * sin(i * 2.7 + _beat * 2.0)))
	_talk.draw_colored_polygon(pts, Color(Kit.VOID, k))
	_talk.draw_polyline(pts, Color(Kit.ACCENT[1], k), 6.0, true)
	_talk.draw_polyline(PackedVector2Array([c + Vector2(-120, 66), c + Vector2(-190, 130), c + Vector2(-70, 86)]), Color(Kit.ACCENT[1], k), 6.0, true)
	var w := Kit.FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	_talk.draw_string(Kit.FONT, c + Vector2(-w * 0.5, 34), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 100, Color(Kit.CREAM, k))


## Um sinal riscado a giz, de raio "r".
static func chalk_sign(on: CanvasItem, kind: String, c: Vector2, r: float, ink: Color, beat: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = beat % 3 + 11
	var w := maxf(3.0, r * 0.11)
	var go := func(pts: Array, closed := false) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in pts:
			out.append(c + p * r + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * r * 0.025)
		if closed:
			out.append(out[0])
			out.append(out[1])
		on.draw_polyline(out, ink, w, true)
	var arc := func(m: Vector2, q: float, a: float, b: float) -> Array:
		return range(17).map(func(i: int) -> Vector2: return m + Vector2.from_angle(lerpf(a, b, i / 16.0)) * q)
	match kind:
		"fala":           # dois baloes
			go.call([Vector2(-0.95, -0.80), Vector2(0.30, -0.80), Vector2(0.30, 0.05), Vector2(-0.40, 0.05), Vector2(-0.70, 0.38), Vector2(-0.68, 0.05), Vector2(-0.95, 0.05)], true)
			go.call([Vector2(0.50, -0.30), Vector2(0.95, -0.30), Vector2(0.95, 0.55), Vector2(0.72, 0.55), Vector2(0.74, 0.90), Vector2(0.40, 0.55), Vector2(-0.20, 0.55), Vector2(-0.20, 0.25)])
		"som":
			go.call([Vector2(-0.90, -0.28), Vector2(-0.50, -0.28), Vector2(-0.02, -0.72), Vector2(-0.02, 0.72), Vector2(-0.50, 0.28), Vector2(-0.90, 0.28)], true)
			go.call(arc.call(Vector2(-0.02, 0), 0.48, -0.75, 0.75))
			go.call(arc.call(Vector2(-0.02, 0), 0.88, -0.75, 0.75))
		"raio":
			go.call([Vector2(0.25, -0.95), Vector2(-0.55, 0.10), Vector2(-0.05, 0.10), Vector2(-0.25, 0.95), Vector2(0.55, -0.15), Vector2(0.05, -0.15)], true)
		"ponteiro":
			go.call(arc.call(Vector2(0, 0.35), 0.92, -PI, 0.0))
			go.call([Vector2(0, 0.35), Vector2(0.48, -0.25)])
			for i in 5:
				var d := Vector2.from_angle(-PI + PI * i / 4.0)
				go.call([Vector2(0, 0.35) + d * 0.92, Vector2(0, 0.35) + d * 0.72])
		"carta":
			go.call([Vector2(-0.80, -0.50), Vector2(-0.10, -0.80), Vector2(0.42, 0.45), Vector2(-0.28, 0.75)], true)
			go.call([Vector2(0.10, -0.78), Vector2(0.78, -0.62), Vector2(0.60, 0.55)])
		"livro":
			go.call([Vector2(0, -0.45), Vector2(-0.45, -0.68), Vector2(-0.95, -0.60), Vector2(-0.95, 0.55), Vector2(-0.45, 0.48), Vector2(0, 0.70), Vector2(0.45, 0.48), Vector2(0.95, 0.55), Vector2(0.95, -0.60), Vector2(0.45, -0.68), Vector2(0, -0.45), Vector2(0, 0.70)])
		"roda":
			var cog := []
			for i in 8:
				for k: Array in [[-0.30, 0.68], [-0.19, 0.98], [0.19, 0.98], [0.30, 0.68]]:
					cog.append(Vector2.from_angle(TAU * i / 8.0 + float(k[0])) * float(k[1]))
			go.call(cog, true)
			go.call(arc.call(Vector2.ZERO, 0.30, 0.0, TAU))
