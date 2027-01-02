extends "res://scripts/debug/magias/ensaio_pausa.gd"
## A Lista de sons, tocada de verdade no meio da partida. demo=sons
##   Opcoes da pausa -> Lista de sons: ouve um clipe, corre a lista, troca de aba, desliga "Lancar carta" e volta; a carta jogada sai muda;
##   religado, ela volta a soar. modo=titulo: a mesma lista, aberta pelas opcoes do titulo.

var heard := {}
var _fail := 0


func run(d: Demo) -> void:
	demo = d
	game = d.game
	halt = game.halt
	process_mode = Node.PROCESS_MODE_ALWAYS
	game.fx.child_entered_tree.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer:
			for k: String in Fx.SOUNDS:
				if Fx.SOUNDS[k] == n.stream:
					heard[k] = heard.get(k, 0) + 1
			for k: String in Fx.TAKES:
				if n.stream in Fx.TAKES[k]:
					heard[k] = heard.get(k, 0) + 1)
	if demo.args.get("modo", "") == "titulo":
		await from_title()
	else:
		await in_match()
	print("CONFERE" if _fail == 0 else "FALHOU %d" % _fail)
	await sleep(0.3)
	get_tree().quit()


func need(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		push_error(what)


func wait_for(done: Callable) -> void:
	var end := now + 8.0
	while not done.call() and now < end:
		await get_tree().process_frame
	need(now < end, "demorou demais")


func open_list() -> SoundList:
	await tap(mid(game.l_phase))
	await opened()
	await tap(halt.center(Pause.SETUP))
	await wait_for(func() -> bool: return halt._s >= 1.0)
	await sleep(0.3)
	demo.mark("opcoes")
	await tap(mid(halt.b_sounds))
	await wait_for(func() -> bool: return halt.reading is SoundList and halt.reading.seen >= 1.0)
	return halt.reading


func close_list(list: SoundList) -> void:
	await tap(mid(list.back))
	await wait_for(func() -> bool: return halt.reading == null)
	await tap(mid(halt.back))
	await wait_for(func() -> bool: return halt._s <= 0.0)
	await tap(halt.center(Pause.GO))
	await wait_for(func() -> bool: return not halt._held())


func in_match() -> void:
	game.set_process_input(true)   # nas outras cenas o mouse fica desligado
	game.set_process_unhandled_input(true)
	Demo.refill(game, [2, 6, 9, 3, 4, 7])
	await sleep(0.6)
	heard.clear()
	demo.mark("som")
	await play_card(6, 0)
	need(heard.has("card-throw") and heard.has("card-land-light"), "a carta jogada devia soar antes: %s" % heard)
	var list := await open_list()
	demo.mark("lista")
	await sleep(0.4)
	await tap(list.spot("card-throw"))
	need(list._voice.playing and list._voice.stream in Fx.TAKES["card-throw"], "o toque no nome nao tocou")
	await sleep(0.7)
	for clip: String in ["card-throw", "card-land-light", "card-land-heavy"]:
		await tap(list.spot(clip, true), 0.3)
		need(clip in Prefs.hushed, "a chave nao desligou " + clip)
		await sleep(0.25)
	demo.mark("desligado")
	await tap(list.spot("card-throw"))
	need(list._voice.playing, "desligado, o nome ainda devia tocar para ouvir")
	await sleep(0.6)
	await tap(list._tab(4).get_center() + list.frame.position)
	need(list.tab == 4, "a aba nao trocou")
	await sleep(0.4)
	await drag(Vector2(400, 1500), Vector2(400, 700))
	need(list.scroll > 300.0, "a lista nao correu: %.0f" % list.scroll)
	need(Prefs.hushed.size() == 3, "correr a lista mexeu numa chave")
	await sleep(0.9)
	demo.mark("besta")
	await close_list(list)
	heard.clear()
	await sleep(0.3)
	demo.mark("mudo")
	await play_card(9, 1)
	need(not heard.has("card-throw") and not heard.has("card-land-light") and not heard.has("card-land-heavy"), "a carta desligada soou: %s" % heard)
	list = await open_list()
	await sleep(0.3)
	for clip: String in ["card-throw", "card-land-light", "card-land-heavy"]:
		await tap(list.spot(clip, true), 0.3)
		need(not clip in Prefs.hushed and list._voice.stream in Fx.TAKES[clip], "a chave nao religou " + clip)
		await sleep(0.25)
	await close_list(list)
	heard.clear()
	await play_card(3, 2)
	need(heard.has("card-throw"), "religada, a carta nao voltou a soar: %s" % heard)


func play_card(rank: int, slot: int) -> void:
	await drag(demo._hand_point(rank), demo._slot_point(slot) - game.lift())
	demo.finger.visible = false
	await sleep(1.3)


## O toque so chega a tela no quadro seguinte.
func tap(at: Vector2, time := 0.42) -> void:
	await super(at, time)
	await sleep(0.05)


func drag(from: Vector2, to: Vector2) -> void:
	await glide(from)
	demo._mouse(from, true)
	var last := from
	for i in 24:
		var at := from.lerp(to, (i + 1) / 24.0)
		demo.finger.position = at
		var e := InputEventMouseMotion.new()
		var xf := game.get_viewport().get_final_transform()
		e.position = xf * at
		e.global_position = e.position
		e.relative = xf.basis_xform(at - last)
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		last = at
		await get_tree().process_frame
	demo._mouse(to, false)


func from_title() -> void:
	var title: Title
	while title == null or title.t < Title.READY + 0.6:
		await get_tree().process_frame
		for s: Title in game.find_children("*", "Title", false, false):
			title = s
	var it := title.settings
	await tap(it.gear.position + it.gear.size * 0.5)
	await sleep(1.0)
	await tap(it.tab_px(1))
	await sleep(0.6)
	demo.mark("som")
	await tap(it.line("sounds").spot())
	await wait_for(func() -> bool: return it.hearing != null and it.hearing.seen >= 1.0)
	await sleep(0.3)
	demo.mark("lista")
	await tap(it.hearing.spot("card-deal", true))
	need("card-deal" in Prefs.hushed, "a chave nao desligou, aberta pelo titulo")
	await sleep(0.4)
	await tap(mid(it.hearing.back))
	await wait_for(func() -> bool: return it.hearing == null)
	need(it.open, "nao voltou para as opcoes")
	await sleep(0.6)
	demo.mark("volta")
