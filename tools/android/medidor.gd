extends CanvasLayer
## Medidor de desempenho: so existe no APK de teste (gera.sh o acrescenta a uma copia do projeto). Uma linha no alto da tela;
## um toque nela abre o resumo, para tirar uma foto da tela, e outro fecha.

const SLOW := 25.0              ## ms: um quadro que se percebe
const STUCK := 100.0            ## ms: uma travada clara
const NAMES := ["Baixa", "Média", "Alta"]
const PHASES := ["entre fases", "estratégia", "escolha da luta", "compra"]   ## na ordem de Phase, em main.gd

var label := Label.new()
var open := false
var opening := 0.0              ## ms ate o primeiro quadro
var all: Array[float] = []      ## os quadros da partida
var worst: Array = []           ## [ms, o que acontecia]
var parts := {}                 ## o que acontecia -> [quadros, soma, pior]
var memory := 0.0
var _last := 0
var _skip := 30                 ## quadros fora da conta: a abertura e a volta do descanso
var _window: Array[float] = []
var _card := 0.0
var _card_sum := 0.0
var _card_count := 0


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color("9fe870"))
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.82)
	back.set_content_margin_all(6)
	label.add_theme_stylebox_override("normal", back)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			open = not open
			_write())
	add_child(label)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_skip = 30


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	if opening == 0.0 and Engine.get_process_frames() > 3:
		opening = now / 1000.0
	if _skip > 0:
		_skip -= 1
		return
	var what := _now()
	_window.append(ms)
	all.append(ms)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_card = lerpf(_card, gpu, 0.1)
	_card_sum += gpu
	_card_count += 1
	var p: Array = parts.get(what, [0, 0.0, 0.0])
	parts[what] = [p[0] + 1, p[1] + ms, maxf(p[2], ms)]
	if ms > SLOW:
		worst.append([ms, what])
		worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		worst.resize(mini(worst.size(), 8))
	if _sum(_window) > 1000.0:
		memory = maxf(memory, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0)
		_write()
		_window.clear()


func _sum(row: Array[float]) -> float:
	var out := 0.0
	for v in row:
		out += v
	return out


func _now() -> String:
	var g := get_tree().current_scene
	if g == null or not "engine" in g or g.engine == null:
		return "abertura"
	if not g.playing:
		return "menus"
	if g._spell != null and is_instance_valid(g._spell):
		return "magia " + str(g._spell.get_script().get_global_name())
	if g.numeral.busy:
		return "numeral"
	if g._fighting:
		return "luta: tira vida" if g.wound.running else "luta: batida" if g.arena._broken.visible else "luta: cartas"
	return PHASES[g.phase] if g.phase < PHASES.size() else "fase %d" % g.phase


func _write() -> void:
	var line := "%d q/s · pior %d ms · placa %.1f ms" % [roundi(_window.size() * 1000.0 / maxf(_sum(_window), 1.0)), roundi(_window.max() if not _window.is_empty() else 0.0), _card]
	if not open:
		label.text = line + "  (toque)"
	else:
		var size := DisplayServer.window_get_size()
		var info := OS.get_memory_info()
		var text := [line, "", "%s · Android %s" % [OS.get_model_name(), OS.get_version()], "%s · %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()],
				"tela %d x %d a %d Hz · qualidade %s" % [size.x, size.y, roundi(DisplayServer.screen_get_refresh_rate()), NAMES[Prefs.quality]],
				"abertura %.1f s · vídeo %d MB · livre %d de %d MB" % [opening / 1000.0, memory, info.available / 1048576, info.physical / 1048576],
				"média %.1f q/s em %d quadros · placa %.1f ms" % [all.size() * 1000.0 / maxf(_sum(all), 1.0), all.size(), _card_sum / maxi(_card_count, 1)],
				"acima de %d ms: %d · acima de %d ms: %d" % [SLOW, all.filter(func(v: float) -> bool: return v > SLOW).size(), STUCK, all.filter(func(v: float) -> bool: return v > STUCK).size()], "", "piores:"]
		for w: Array in worst:
			text.append("  %d ms  %s" % [roundi(w[0]), w[1]])
		text.append_array(["", "média e pior, por momento:"])
		var keys := parts.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return parts[a][1] / parts[a][0] > parts[b][1] / parts[b][0])
		for k: String in keys.slice(0, 16):
			text.append("  %s: %.1f / %d ms" % [k, parts[k][1] / parts[k][0], roundi(parts[k][2])])
		label.text = "\n".join(text)
	label.reset_size()
	# abaixo do furo da camera
	label.position.y = DisplayServer.get_display_safe_area().position.y * get_viewport().get_visible_rect().size.y / maxf(DisplayServer.window_get_size().y, 1.0) if OS.has_feature("mobile") else 0.0
