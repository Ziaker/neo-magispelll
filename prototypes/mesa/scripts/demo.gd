class_name Demo
extends CanvasLayer
## Roteiros de gravacao: um dedo virtual joga sozinho e cada roteiro vira um video.
##
## demo=turno                      turno inteiro, com as 3 visoes, as 3 + 3 versoes e golpes de 3, 10 e 20
## demo=par launch=0 landing=2     voce e a Besta lancam uma carta com essa combinacao
## demo=golpe a=10+10 b=9          so o golpe, com os valores dados (1 = slot vazio)
## demo=besta                      todas as acoes da Besta
## demo=cheia scene=1               a mesa se enche, a roleta gira com 3, 2 e 1 numero e a camera muda de visao
## demo=leque scene=1              a mao da Besta abre com o toque e se fecha em leque 4 segundos depois
## demo=foto at=5,9 out=pasta/nome  fotografa a cena nesses segundos (nome-5.png, nome-9.png) e sai
## demo=maratona turns=12          joga sozinho, ao acaso, para achar travamentos (rode com --headless)

var game: Node3D                 ## main.gd
var args := {}
var finger := Control.new()


func setup(main: Node3D, options: Dictionary) -> Demo:
	game = main
	args = options
	layer = 5
	seed(7)
	if args["demo"] in ["foto", "cheia", "leque"]:
		return self
	if args["demo"] != "maratona":
		game.script_ranks = {"hold": true, "hand": [2, 6, 9, 9, 4, 0, 7, 11], "picks": [0, 1, 2]}
	if args["demo"] == "golpe":
		game.script_ranks["fight"] = true
	return self


func _ready() -> void:
	finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finger.draw.connect(func():
		finger.draw_circle(Vector2.ZERO, 44, Color(1, 1, 1, 0.45 if game.pointer_down else 0.22))
		finger.draw_arc(Vector2.ZERO, 44, 0, TAU, 40, Color(1, 1, 1, 0.9), 4.0, true))
	finger.position = Vector2(760, 1540)
	finger.visible = false
	add_child(finger)
	call(args["demo"])


func _process(_delta: float) -> void:
	finger.queue_redraw()


## Instante do video em que algo comeca, para extrair os quadros depois.
func mark(what: String) -> void:
	print("MARK %s %d" % [what, Engine.get_process_frames()])


func wait(t: float) -> void:
	await game.fx.wait(t)


func _until_strategy() -> void:
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame


# --------------------------------------------------------------------- dedo

func _glide(to: Vector2, time: float) -> void:
	finger.visible = true
	var tw := create_tween()
	tw.tween_method(func(p: Vector2):
		finger.position = p
		if game.pointer_down:
			game.drag(p), finger.position, to, time).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _hand_point(rank: int) -> Vector2:
	for c: Card in game.hand:
		if c.rank == rank:
			return game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0))
	return Vector2.ZERO


func _slot_point(s: int) -> Vector2:
	return game.rig.unproject_position(Arena.slot_pos(0, s))


func _drag(rank: int, s: int) -> void:
	await _glide(_hand_point(rank), 0.35)
	game.press(finger.position)
	await _glide(_slot_point(s) - game.DRAG_LIFT, 0.50)
	await wait(0.10)
	_let_go()


## Solta e some da tela, para nao tapar a jogada.
func _let_go() -> void:
	game.release(finger.position)
	finger.visible = false


func _tap(at: Vector2) -> void:
	await _glide(at, 0.32)
	game.press(finger.position)
	await wait(0.08)
	_let_go()


func _push(b: Plate) -> void:
	await _glide(b.position + b.size * 0.5, 0.32)
	game.pointer_down = true
	b.press()
	await wait(0.10)
	game.pointer_down = false
	finger.visible = false


## A Besta pensa um pouco antes de jogar.
func _ponder() -> void:
	game.enemy.stay("look")
	await wait(1.0)


# ----------------------------------------------------------------- roteiros

func turno() -> void:
	await _until_strategy()
	mark("inclinada")
	await _drag(2, 0)
	mark("lanca1")
	await wait(0.9)
	await _ponder()
	mark("foe1")
	await game.foe_throws(1, 0)
	await wait(0.5)
	game.pick_versions((game.launch + 1) % 3, game.landing)
	game.pick_versions(game.launch, (game.landing + 1) % 3)
	await _tap(_hand_point(6))
	await wait(0.15)
	await _tap(_slot_point(1))
	mark("lanca2")
	await wait(1.0)
	await _ponder()
	mark("foe2")
	await game.foe_throws(9, 1)
	await wait(0.4)
	game.next_view()
	game.pick_versions((game.launch + 1) % 3, game.landing)
	game.pick_versions(game.launch, (game.landing + 1) % 3)
	await wait(0.4)
	mark("baixa")
	await _drag(9, 2)
	mark("lanca3")
	await wait(1.0)
	await _ponder()
	mark("foe3")
	await game.foe_throws(8, 2)
	await wait(0.4)
	game.next_view()
	game.pick_versions(game.launch, (game.landing + 1) % 3)
	game.pick_versions(game.launch, (game.landing + 1) % 3)
	await wait(0.35)
	mark("alta")
	await _drag(9, 2)
	mark("reforco")
	await wait(1.5)
	game.next_view()
	await wait(0.5)
	game.opp_done = true
	game._update_ready()
	await _push(game.b_ready)
	for s in 3:
		while game.phase != game.Phase.PICK and game.field[0][s] != null:
			await get_tree().process_frame
		if game.phase == game.Phase.PICK:  # a ultima carta sai sozinha
			await _tap(_slot_point(s))
		mark("golpe%d" % (s + 1))
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	await wait(0.3)
	get_tree().quit()


## A imagem sai em 1080 x 1920 seja qual for o tamanho da janela.
func foto() -> void:
	finger.visible = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var clock := 0.0
	for t: String in args.get("at", "6").split(","):
		while clock < float(t):
			await get_tree().process_frame
			clock += get_process_delta_time()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [args["out"], t])
	get_tree().quit()


func cheia() -> void:
	for step in [[1, []], [0, [[9, true], [4, false]]], [2, [[7, false]]], [1, [[3, true], [10, false], [7, true]]]]:
		while game.phase != game.Phase.SHOW:
			await get_tree().process_frame
		if step[1].is_empty():
			mark("cheia")
			await wait(2.0)
			continue
		if step[0] != game.view:
			game.set_view(step[0])
			await wait(0.9)
		mark("visao%d" % step[0])
		await _glide(game.rig.unproject_position(Vector3.ZERO), 0.35)
		finger.visible = false
		await game.roll(step[1])
		await wait(1.4)
	get_tree().quit()


func leque() -> void:
	while game.phase != game.Phase.SHOW:
		await get_tree().process_frame
	await wait(2.4)
	mark("toque")
	await _tap(Vector2(540, 318))
	await wait(5.6)
	get_tree().quit()


func par() -> void:
	_lay(5, 1, 0, false)
	_lay(4, 0, 2, false)
	await _until_strategy()
	await _drag(6, 1)
	mark("voce")
	await wait(1.25)
	await game.enemy.calm()
	mark("besta")
	await game.foe_throws(9, 1)
	await wait(0.9)
	get_tree().quit()


func golpe() -> void:
	game.enemy.visible = false
	for side in 2:
		var values: PackedStringArray = args[["a", "b"][side]].split("+")
		for i in values.size():
			if int(values[i]) > 1:
				_lay(int(values[i]) - 1, side, 1, i > 0)
	_lay(4, 0, 0, false)
	_lay(5, 1, 2, false)
	game._status("Combate")
	await wait(1.0)
	mark("golpe")
	await game._clash(1 if game.field[0][1] != null else -1, 1 if game.field[1][1] != null else -1)
	await wait(0.35)
	get_tree().quit()


## Todas as acoes, uma por vez, com o nome na faixa.
func besta() -> void:
	finger.visible = false
	await _until_strategy()
	for step in [["idle", "à espreita", 4.0], ["look", "pensando", 2.6], ["react", "susto", 1.3]]:
		mark(step[0])
		game.l_phase.text = "Besta: " + step[1]
		if step[0] == "react":
			game.enemy.act(step[0])
		else:
			game.enemy.stay(step[0])
		await wait(step[2])
	for v in 3:
		game.pick_versions(v, v)
		mark(Enemy.THROWS[v])
		game.l_phase.text = "Besta: lança %d" % (v + 1)
		await game.foe_throws(5, v)
		await wait(0.7)
	for step in [["laugh", "venceu"], ["hurt", "perdeu"]]:
		mark(step[0])
		game.l_phase.text = "Besta: " + step[1]
		game.enemy.act(step[0])
		await wait(1.8)
	get_tree().quit()


## Teste de resistencia: turnos inteiros ao acaso, inclusive com slots vazios e mao incompleta.
func maratona() -> void:
	finger.visible = false
	for t in int(args.get("turns", 12)):
		await _until_strategy()
		if randf() < 0.5:
			game.next_view()
		game.pick_versions(randi() % 3, randi() % 3)
		game.loss = randi() % 3
		for who in 2:
			game._on_distance(who, randf_range(0.85, 1.6))
		var free: Array = game.hand.filter(func(c): return c.playable())
		free.shuffle()
		for c: Card in free.slice(0, randi_range(1, 4)):
			game._try_place(c, randi() % 3, Vector2.from_angle(randf_range(-PI, 0.0)) * randf())
			await wait(randf_range(0.0, 0.9))
		while not game.b_ready.enabled:
			await get_tree().process_frame
		game.b_ready.press()
		var count := 0
		while game.phase != game.Phase.STRATEGY:
			if game.phase == game.Phase.PICK:
				game.picked = [0, 1, 2].filter(func(i): return game.field[0][i] != null).pick_random()
				count += 1
			await get_tree().process_frame
		print("TURNO %d combates=%d vidas=%s nos=%d escala=%.2f" % [t + 1, count, game.lives, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Engine.time_scale])
	get_tree().quit()


## Carta ja deitada no slot, sem animacao.
func _lay(rank: int, side: int, slot: int, sideways: bool) -> void:
	var c := Card.new().setup(rank, randi() % 4, side)
	game.add_child(c)
	(game.extra if sideways else game.field)[side][slot] = c
	c.conceal(true)
	c.spot = Arena.slot_pos(side, slot)
	c.global_transform = game.slot_xf(side, slot, sideways)
	c.lie_down(c.global_position.y)
