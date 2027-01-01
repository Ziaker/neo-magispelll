class_name SoundList
extends Help
## A Lista de sons: todos os clipes do jogo, um por linha. O toque no nome faz ele tocar, mesmo desligado, e a chave o liga e desliga na
## hora, no meio da partida inclusive. Abre pelas opcoes do titulo, em Som, e pelas da pausa.

const TOP := 400.0                ## onde a lista comeca; acima ficam o titulo e as abas
const HEAD := 104.0
const ROW := 112.0
const KEY := 270.0                ## a largura da chave, a direita

var tab := 0
var rows: Array = []              ## [altura na lista, clipe ou "", nome]
var tall := 0.0
var shown := {}                   ## clipe -> a chave a caminho: 0 desligada, 1 ligada
var beat := {}                    ## clipe -> ha quanto tempo foi tocado
var list := Control.new()
var _fs := 40                     ## o tamanho da letra das abas


func build() -> void:
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.clip_contents = true
	list.draw.connect(_paint_list)
	page.add_child(list)
	_open(0)


func _open(i: int) -> void:
	tab = i
	scroll = 0.0
	speed = 0.0
	rows.clear()
	tall = 0.0
	for s: Array in SoundNames.of(i):
		rows.append([tall, "", s[0]])
		tall += HEAD
		for r: Array in s[1]:
			rows.append([tall, r[0], r[1]])
			tall += ROW
		tall += 26.0


func _room() -> float:
	return vs.y - TOP - 200.0


func last() -> float:
	return maxf(0.0, tall - _room())


## Cada aba com a largura do nome dela, todas com a letra do mesmo tamanho.
func _tab(i: int) -> Rect2:
	var gap := 30.0
	var wide: Array = SoundNames.TABS.map(func(t: String) -> float: return Kit.FONT.get_string_size(Lang.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x)
	var k: float = (vs.x - 40.0 - gap * wide.size()) / wide.reduce(func(a: float, b: float) -> float: return a + b)
	_fs = int(100.0 * k)
	var x := 20.0
	for j in i:
		x += wide[j] * k + gap
	return Rect2(x, 236, wide[i] * k + gap, 120)


## O lugar de um clipe na tela, para os testes: a linha ou a chave dela.
func spot(clip: String, key := false) -> Vector2:
	for r: Array in rows:
		if r[1] == clip:
			return frame.position + Vector2(vs.x - 40.0 - KEY * 0.5 if key else 300.0, TOP + r[0] + ROW * 0.5 - scroll)
	return Vector2.INF


func tapped(p: Vector2) -> void:
	for i in SoundNames.TABS.size():
		if _tab(i).has_point(p):
			_open(i)
			sound("ui-tap")
			return
	if p.y < TOP or p.y > TOP + _room():
		return
	var y := p.y - TOP + scroll
	for r: Array in rows:
		if r[1] != "" and y >= r[0] and y < r[0] + ROW:
			if p.x > vs.x - 40.0 - KEY:
				var on: bool = r[1] in Prefs.hushed
				Prefs.hush(r[1], not on, get_viewport())
				if on:
					hear(r[1])
				else:
					_voice.stop()
			else:
				hear(r[1])
			return


## Toca o clipe, ligado ou nao.
func hear(clip: String) -> void:
	beat[clip] = now
	var it := Fx.sample(clip)
	_voice.stream = it[0]
	_voice.pitch_scale = 1.0
	_voice.volume_db = it[1]
	_voice.play()


func live(delta: float) -> void:
	list.position = Vector2(0, TOP)
	list.size = Vector2(vs.x, _room())
	for r: Array in rows:
		if r[1] != "":
			var goal := 0.0 if r[1] in Prefs.hushed else 1.0
			shown[r[1]] = move_toward(shown.get(r[1], goal), goal, delta / 0.16)
	list.queue_redraw()


func paint() -> void:
	var a := smoothstep(0.3, 1.0, seen)
	var ink := Color(Kit.CREAM, a)
	HelpArt.word(page, Vector2(vs.x * 0.5, 130), Lang.say("Lista de sons"), 110, ink)
	var silent := not Prefs.sound or Prefs.volume <= 0.0
	HelpArt.word(page, Vector2(vs.x * 0.5, 212), Lang.say("O som do jogo está desligado em Som" if silent else "Toque no nome para ouvir"), 44, Color(ink, a * 0.7))
	for i in SoundNames.TABS.size():
		var r := _tab(i)
		var said := Lang.say(SoundNames.TABS[i])
		HelpArt.word(page, r.get_center() + Vector2(0, 14), said, _fs, Color(Kit.ACCENT[0] if i == tab else Kit.CREAM, a * (1.0 if i == tab else 0.7)))
	var rng := rough(4)
	HelpArt.line(page, Vector2(20, TOP - 22), Vector2(vs.x - 20, TOP - 22), Color(ink, a * 0.5), 4.0, rng)
	var t := _tab(tab)
	HelpArt.line(page, Vector2(t.position.x + 12, TOP - 22), Vector2(t.end.x - 12, TOP - 22), Color(Kit.ACCENT[0], a), 11.0, rng)
	HelpArt.line(page, Vector2(20, TOP + _room() + 12), Vector2(vs.x - 20, TOP + _room() + 12), Color(ink, a * 0.5), 4.0, rng)
	if last() > 0.0:      # por onde a lista anda
		var bar := _room() * _room() / tall
		var y := TOP + (_room() - bar) * clampf(scroll / last(), 0.0, 1.0)
		page.draw_line(Vector2(vs.x - 12, y), Vector2(vs.x - 12, y + bar), Color(ink, a * 0.5), 6.0)


func _paint_list() -> void:
	var a := smoothstep(0.3, 1.0, seen)
	for r: Array in rows:
		var y: float = r[0] - scroll
		if y > list.size.y or y + ROW < 0.0:
			continue
		if r[1] == "":
			var big := int(52.0 * minf(1.0, (vs.x - 100.0) / Kit.FONT.get_string_size(r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x))
			list.draw_string(Kit.FONT, Vector2(44, y + 76), r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(Kit.ACCENT[0], a))
			continue
		var v: float = shown.get(r[1], 1.0)
		var mid := y + ROW * 0.5
		var hit := clampf(1.0 - (now - beat.get(r[1], -9.0)) / 0.5, 0.0, 1.0)
		var c := Vector2(94, mid)
		var s := 24.0 * (1.0 + 0.35 * hit)
		var play := PackedVector2Array([c + Vector2(-0.7, -1.0) * s, c + Vector2(1.0, 0.0) * s, c + Vector2(-0.7, 1.0) * s])
		var tone := Color(Kit.CREAM.lerp(Kit.ACCENT[0], hit), a * lerpf(0.5, 1.0, maxf(v, hit)))
		if hit > 0.0:
			list.draw_colored_polygon(play, tone)
		list.draw_polyline(Shapes.closed(play), tone, 4.5, true)
		var fs := int(54.0 * minf(1.0, (vs.x - 190.0 - KEY) / Kit.FONT.get_string_size(r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x))
		list.draw_string(Kit.FONT, Vector2(148, mid + 18), r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tone)
		SettingsRow.draw_switch(list, Vector2(vs.x - 40.0 - KEY * 0.5, mid), v, Kit.ACCENT[0], tick, a)
