extends Node
## perf=1 em qualquer cena de demo: mede cada quadro sem vsync e, no fim, mostra por trecho (os MARK da cena) o tempo de script,
## de desenho na CPU e na placa, as chamadas de desenho e os engasgos. Rode com janela e sem --write-movie.

class Tail extends Node:
	var t := 0
	func _process(_d: float) -> void:
		t = Time.get_ticks_usec()


const SLOW := 16.6   ## um quadro de 60 por segundo

var rows := {}
var spikes: Array = []
var at := "abertura"
var view: RID
var tail := Tail.new()   ## o ultimo no a rodar: daqui ate ele e o tempo dos scripts do quadro
var _began := 0
var last := Time.get_ticks_usec()


func _ready() -> void:
	process_priority = -1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	tail.process_priority = 1000
	tail.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tail)
	if get_viewport().get_visible_rect().size.x < 1200.0:   # a janela nao cabe no monitor: o 3D e feito do tamanho de um celular
		get_viewport().scaling_3d_scale = clampf(1080.0 / DisplayServer.window_get_size().x, 1.0, 2.0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	view = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	print("PERF tela %s em %s, %d ms ate aqui" % [get_viewport().get_visible_rect().size, RenderingServer.get_video_adapter_name(), Time.get_ticks_msec()])
	for g in ["RENDER_TEXTURE_MEM_USED", "RENDER_BUFFER_MEM_USED", "MEMORY_STATIC"]:
		print("PERF %s %.1f MB" % [g, Performance.get_monitor(ClassDB.class_get_integer_constant("Performance", g)) / 1048576.0])


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - last) / 1000.0
	last = now
	var started := _began
	_began = now
	if Engine.get_process_frames() < 3:
		return
	var row: Array = rows.get_or_add(at, [[], [], [], [], []])
	row[0].append(ms)
	row[1].append(maxf(0.0, (tail.t - started) / 1000.0))
	row[2].append(RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu())
	row[3].append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	row[4].append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if ms > SLOW:
		spikes.append("%s q%d %.1fms" % [at, row[0].size(), ms])


func mark(what: String) -> void:
	at = what


func _exit_tree() -> void:
	print("PERF %-14s %6s | quadro med p99 max | script med max | cpu med max | gpu med max | desenhos med max" % ["trecho", "n"])
	for k: String in rows:
		var r: Array = rows[k]
		if r[0].is_empty():
			continue
		print("PERF %-14s %6d | %5.1f %5.1f %6.1f | %5.1f %6.1f | %5.1f %5.1f | %5.1f %5.1f | %4d %4d" % [k, r[0].size(), _mid(r[0]), _top(r[0], 0.99), r[0].max(), _mid(r[1]), r[1].max(), _mid(r[2]), r[2].max(), _mid(r[3]), r[3].max(), _mid(r[4]), r[4].max()])
	print("PERF engasgos: %s" % [" ; ".join(spikes.slice(0, 40))])
	print("PERF fim nos=%d orfaos=%d memoria=%.1f MB textura=%.1f MB" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])


func _sum(a: Array) -> float:
	return a.reduce(func(s: float, v: float) -> float: return s + v, 0.0)


func _mid(a: Array) -> float:
	return _sum(a) / a.size()


func _top(a: Array, k: float) -> float:
	var b := a.duplicate()
	b.sort()
	return b[int((b.size() - 1) * k)]
