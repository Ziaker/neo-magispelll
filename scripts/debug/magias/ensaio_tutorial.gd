extends Node
## As aulas do Tutorial, tocadas pelo dedo.
##   demo=tutorial opcao=1..3     direto na aula, do comeco ao fim, e a volta para a aba Tutorial
##   demo=tutorial onde=titulo    pela engrenagem: abre a aula 1, pausa, recomeca, sai, e as escolhas do jogador voltam iguais
##   bagunca=1                    troca o dedo por toques ao acaso: a aula nao pode quebrar nem andar sozinha para o lugar errado (tempo=60)
##   sorteios=300                 so confere que as cartas da aula saem certas de qualquer baralho
##   idioma=en                    em ingles

static var step := 0              ## a cena recomeca no meio do roteiro
static var mine := {}             ## as escolhas do jogador antes da aula

var demo: Demo
var game: Node3D
var it: Lesson
var _from := Vector2.INF
var _frames := 0


func run(d: Demo) -> void:
	demo = d
	game = d.game
	demo.layer = 7
	demo.finger.visible = false
	if game.lesson == 0:
		await at_title()
		return
	while it == null:
		await get_tree().process_frame
		for n: Lesson in game.find_children("*", "Lesson", false, false):
			it = n
	it.stage.connect(func(name: String) -> void: demo.mark(name))
	if demo.args.has("sorteios"):
		var wants := {}
		for i in int(demo.args["sorteios"]):
			game.engine = MatchEngine.new(game.engine.config)
			it.prepare()
			var s: MatchState = game.engine.state
			var got := str([s.players[0].hand, s.players[1].hand, s.deck.slice(-4)].map(func(l: Array) -> Array: return l.map(func(c: CardData) -> int: return c.rank)), s.deck.size())
			wants[got] = true
		if wants.size() != 1:
			bad("as cartas mudaram com o baralho: %s" % [wants.keys().slice(0, 3)])
		print(wants.keys()[0])
		print("CONFERE")
		get_tree().quit()
	elif demo.args.has("bagunca"):
		await get_tree().create_timer(float(demo.args.get("tempo", "60"))).timeout
		print("CONFERE")
		get_tree().quit()
	elif demo.args.has("onde"):
		await from_title()
	else:
		await [hands, watch, dares][game.lesson - 1].call()


func bad(what: String) -> void:
	push_error("tutorial: " + what)


func until(done: Callable) -> void:
	while is_inside_tree() and not done.call():
		await get_tree().process_frame


# ------------------------------------------------------------------ pela engrenagem

func at_title() -> void:
	var title: Title
	while title == null or not title.waiting():
		await get_tree().process_frame
		for t: Title in game.find_children("*", "Title", false, false):
			title = t
	var menu: Settings = title.settings
	if step == 0 and demo.args.has("onde"):
		game.me = 2                       # escolhas que a aula nao pode mudar
		game.reactions = 2
		game.draw_by = 1
		title._foe = 3
		mine = {"me": 2, "reactions": 2, "draw_by": 1, "foe": 3}
		demo.mark("titulo")
		await demo.wait(0.6)
		await tap(menu.gear.get_global_rect().get_center())
		await demo.wait(0.8)
		await tap(menu.tab_px(Settings.TABS - 1))
		await demo.wait(0.8)
		demo.mark("aba")
		step = 1
		await tap(menu.line("aula1").spot())
		return
	await demo.wait(0.8)
	demo.mark("volta")
	if not menu.open or menu.section != Settings.TABS - 1:
		bad("a aula nao voltou para a aba Tutorial")
	for k: String in mine:
		var now: int = title.rival() if k == "foe" else game.get(k)
		if now != mine[k]:
			bad("a escolha mudou com a aula: %s = %d" % [k, now])
	await demo.wait(0.6)
	await tap(menu.back.get_global_transform() * (menu.back.size * 0.5))
	await demo.wait(0.9)
	if not title.waiting() or menu.open:
		bad("o titulo nao respondeu na volta")
	demo.mark("fim")
	print("CONFERE")
	get_tree().quit()


## Na aula aberta pelo titulo: pausa, Reiniciar, pausa de novo e Sair.
func from_title() -> void:
	await _until_line("dois 2")
	if game.me != 0 or game.foe != 1 or game.reactions != 0 or game.draw_by != 0 or game._saves:
		bad("a aula nao usa as opcoes dela")
	demo.mark("aula")
	process_mode = Node.PROCESS_MODE_ALWAYS   # daqui em diante a arvore para
	var plate: Vector2 = game.l_phase.get_global_rect().get_center()
	await demo._glide(plate, 0.40)
	demo._mouse(plate, true)
	for i in 6:
		await get_tree().process_frame
	demo._mouse(plate, false)
	demo.finger.visible = false
	if not game.halt.open:
		bad("a placa do turno nao pausa na aula")
	await _pause_done()
	demo.mark("pausa%d" % step)
	if game.halt.spots[Pause.SETUP][0].visible:
		bad("Opcoes aparece na aula")
	var which := Pause.AGAIN if step == 1 else Pause.LEAVE
	step += 1
	game.halt._choose(which)
	game.halt._choose(which)


func _pause_done() -> void:
	while game.halt.u < 1.0:
		await get_tree().process_frame
	for i in 40:
		await get_tree().process_frame


# ------------------------------------------------------------------ o dedo

func tap(p: Vector2) -> void:
	await demo._glide(p, 0.40)
	demo._mouse(p, true)
	await demo.wait(0.10)
	demo._mouse(p, false)
	await get_tree().process_frame
	demo.finger.visible = false


func pull(a: Vector2, b: Vector2) -> void:
	await demo._glide(a, 0.35)
	demo._mouse(a, true)
	var view := get_viewport().get_final_transform()
	for i in 30:
		var e := InputEventMouseMotion.new()
		var p := a.lerp(b, smoothstep(0.0, 1.0, (i + 1) / 30.0))
		e.position = view * p
		e.global_position = e.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		demo.finger.position = p
		await get_tree().process_frame
	await demo.wait(0.18)
	demo._mouse(b, false)
	await get_tree().process_frame
	demo.finger.visible = false


func bring(v: int, s: int) -> void:
	await pull(it.card_px(it.mine(v)), it.slot_px(0, s) - game.lift())


func push(b: Plate) -> void:
	await tap(b.position + b.size * 0.5)


func _until_line(part: String) -> void:
	await until(func() -> bool: return it.line.contains(part) and (not it.plates.is_empty() or it.may_press.is_valid()) and it.idle > 0.0)
	await demo.wait(1.6)


# ------------------------------------------------------------------ cada aula

func hands() -> void:
	await _until_line("dois 2")
	await tap(it.card_px(it.mine(9)))                      # toque errado: nada acontece, o giz volta
	if it.wrong != 1 or not game.marked.is_empty():
		push_error("o toque errado passou")
	await demo.wait(1.0)
	await tap(it.card_px(it.mine(2)))
	await demo.wait(0.4)
	await tap(it.card_px(it.mine(2)))
	await _until_line("Descartar")
	await push(game.b_toss)
	await _until_line("Gostou")
	await push(game.b_ready)
	await _until_line("Arraste o 10")
	await pull(it.card_px(it.mine(10)), Vector2(540, 420))   # solta fora da mesa: volta para a mao
	await demo.wait(1.0)
	if it.mine(10) == null:
		push_error("a carta solta fora saiu da mao")
	await bring(10, 1)
	await _until_line("Agora o 9")
	await tap(it.card_px(it.mine(9)))                      # tambem vale tocar na carta e depois no espaco
	await demo.wait(0.7)
	await tap(it.slot_px(0, 0))
	await _until_line("E o 6")
	await bring(6, 2)
	await _until_line("Deite")
	await bring(5, 0)                                 # em cima da carta errada: volta
	await demo.wait(0.8)
	if it.mine(5) == null:
		push_error("o reforco entrou na carta errada")
	await bring(5, 2)
	await _until_line("Mesa pronta")
	await push(game.b_ready)
	await _until_line("Quem luta")
	await tap(it.slot_px(0, 1))
	await _until_line("Escolha outra")
	await tap(it.slot_px(0, 0))
	await _until_line("Só sobrou")
	await push(game.b_ready)


func watch() -> void:
	while is_inside_tree():
		await until(func() -> bool: return it.waits)
		if not is_inside_tree():
			return
		await demo.wait(maxf(1.6, 0.6 + it.line.length() * 0.05))
		await tap(Vector2(800, 1180))


func _start(n: int) -> void:
	await until(func() -> bool: return it.which == n and it.curtain >= 1.0 and it.closed and it.stamp == "")
	await demo.wait(2.6)
	await tap(Vector2(540, 1430))
	await until(func() -> bool: return it.curtain <= 0.0)
	await demo.wait(1.0)


func _throw(values: Array) -> void:
	for v: int in values:
		await tap(it.card_px(it.mine(v)))
		await demo.wait(0.2)
	await push(game.b_toss)
	await demo.wait(0.6)
	await it.settled()
	await demo.wait(0.5)


func _picks(slots: Array) -> void:
	for s: int in slots:
		await until(func() -> bool: return game.phase == game.Phase.PICK or it.closed or it.stamp != "")
		if it.stamp != "" or it.closed:
			return
		await demo.wait(1.1)
		if game._waiting():
			await push(game.b_ready)
		else:
			await tap(it.slot_px(0, s))
		await until(func() -> bool: return game.phase != game.Phase.PICK)


func dares() -> void:
	await _start(0)
	await _throw([2, 2])
	await _start(1)
	await demo.wait(1.4)
	await bring(8, 0)                    # tenta sem reforco
	await demo.wait(1.1)
	await push(game.b_ready)
	await _start(1)
	await demo.wait(1.2)
	await bring(8, 0)
	await demo.wait(1.1)
	await bring(4, 0)
	await _start(2)
	await _picks([1, 0, 2])              # gasta o 11 cedo e perde
	await _start(2)
	await _picks([0, 1, 2])


# ------------------------------------------------------------------ toques ao acaso

func _process(_delta: float) -> void:
	if it == null or not demo.args.has("bagunca"):
		return
	_frames += 1
	if _frames % 6 != 0:
		return
	if _from != Vector2.INF:              # solta em algum lugar da mesa ou da tela
		var to: Vector2 = it.slot_px(0, randi() % 3) - game.lift() if randf() < 0.7 else Vector2(randf() * game.vs.x, randf() * game.vs.y)
		var move := InputEventMouseMotion.new()
		move.position = to
		it._touch(move)
		_click_at(to, false)
		_from = Vector2.INF
		return
	var at := Vector2(randf() * game.vs.x, 110.0 + randf() * (game.vs.y - 110.0))   # menos na placa do turno
	var kind := randf()
	if kind < 0.35 and not game.hand.is_empty():
		at = it.card_px(game.hand.pick_random())
	elif kind < 0.6:
		var b: Plate = [game.b_ready, game.b_toss, game.b_back, game.b_swap].pick_random()
		at = b.position + b.size * 0.5
	elif kind < 0.8:
		at = it.slot_px(0, randi() % 3)
	_click_at(at, true)
	if randf() < 0.5:
		_from = at
	else:
		_click_at(at, false)


func _click_at(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = down
	it._touch(e)
