extends Node
## A pausa no jogo, tocada de verdade.
##   demo=pausa rival=1..3 voce=0..3   Continuar, Opcoes, a pergunta desfeita, Reiniciar (a cena recomeca) e Sair (de volta ao titulo)
##   curto=1                          so ate as Opcoes
##   modo=golpe                       o Voltar do Android no meio do golpe: a pausa abre, e o golpe termina depois
##   modo=prova                       sem video: abre em toda hora da partida, por todos os caminhos, e recomeca 4 vezes

static var stage := 0             ## a cena recomeca no meio do roteiro
static var leaving := false       ## Sair foi confirmado: a cena que vem e o titulo
static var sizes := []            ## as medidas da camera, que nao podem mudar de uma partida para a outra
static var seats := []

var demo: Demo
var game: Node3D
var halt: Pause
var now := 0.0


func run(d: Demo) -> void:
	demo = d
	game = d.game
	halt = game.halt
	process_mode = Node.PROCESS_MODE_ALWAYS
	_measure()
	match demo.args.get("modo", ""):
		"golpe": await strike()
		"prova": await proof()
		_: await [story, second][stage].call()


func bad(what: String) -> void:
	push_error("%s (etapa %d)" % [what, stage])


func _measure() -> void:
	var here := [Rig.HALF, Rig.FAR, game.get("HAND_DEPTH"), game.get("FIGHT_DEPTH"), Combat.DEPTH, Arena.DECK, Arena.GRAVE]
	if sizes.is_empty():
		sizes = here
		seats = [game.me, game.foe]
	elif sizes != here:
		bad("as medidas mudaram ao recomecar: %s -> %s" % [sizes, here])
	if stage > 0 and seats != [game.me, game.foe]:
		bad("os personagens mudaram ao recomecar: %s -> %s" % [seats, [game.me, game.foe]])


func _process(_delta: float) -> void:
	now += 1.0 / 60.0


## Uma partida no meio: cartas dos dois lados, um reforco, o Cemiterio com cartas.
func _table() -> void:
	Demo.refill(game, [6, 2, 9, 4, 1, 7])
	while game.foe_hand.size() > 6:
		game.foe_hand.pop_back().queue_free()
		game.engine.state.deck.append(game.engine.state.players[1].hand.pop_back())
	for i in 5:
		demo._to_grave([1, 5, 3, 7, 2][i], i % 2)
	demo._seat(8, 0, 0, false)
	demo._seat(5, 0, 1, true)
	demo._seat(3, 0, 1, true, true)
	demo._seat(6, 1, 0, true)
	for p: Array in [[1, 0, false], [0, 0, false], [0, 1, false], [0, 1, true]]:   # as ja postas entram no registro
		var slot: FieldSlot = game.engine.state.players[p[0]].field[p[1]]
		var card: CardData = slot.horizontals[0] if p[2] else slot.main
		game.engine.events.append({"type": "card_played", "turn": 3, "phase": "strategy", "player": p[0], "cards": [{"id": card.id, "label": card.label() if p[0] == 0 or card.revealed else ""}], "slot": p[1], "horizontal": p[2]})
	game.engine.state.turn = 3
	game.turn = 3
	game.engine.state.players[1].lives = 2
	game.lives[1] = 2
	game._status("Estratégia")
	game._sync()


# ------------------------------------------------------------------ o dedo, com relogio proprio

func sleep(time: float) -> void:
	var end := now + time
	while now < end:
		await get_tree().process_frame


func glide(to: Vector2, time := 0.42) -> void:
	demo.finger.visible = true
	var from: Vector2 = demo.finger.position
	var start := now
	while now < start + time:
		demo.finger.position = from.lerp(to, smoothstep(0.0, 1.0, (now - start) / time))
		await get_tree().process_frame
	demo.finger.position = to


## Toque de verdade, pela entrada do jogo.
func tap(at: Vector2, time := 0.42) -> void:
	await glide(at, time)
	demo._mouse(at, true)
	await sleep(0.10)
	demo._mouse(at, false)
	demo.finger.visible = false


func mid(p: Control) -> Vector2:
	return p.get_global_rect().get_center()


func opened() -> void:
	while halt.u < 1.0:
		await get_tree().process_frame


func closed() -> void:
	while halt._held():
		await get_tree().process_frame


## O aviso do sistema chega como chegaria no aparelho.
func tell(what: int) -> void:
	get_tree().root.propagate_notification(what)


# ------------------------------------------------------------------ o video

func story() -> void:
	_table()
	await sleep(0.6)
	demo.mark("jogo")
	demo.finger.position = Vector2(540, 1250)
	await glide(mid(game.l_phase), 0.50)
	demo.foe_plays(4, 2)                 # a pausa pega esta carta no ar
	await sleep(1.05)
	demo.mark("pausa")
	await tap(mid(game.l_phase), 0.01)
	if not halt.open:
		bad("o toque na placa do turno nao abriu a pausa")
	await opened()
	demo.mark("aberta")
	await sleep(1.2)
	await tap(halt.center(Pause.GO))
	await closed()
	demo.mark("volta")
	await sleep(1.5)
	if game.field[1][2] == null or not game.field[1][2].is_in_group("field"):
		bad("a carta do oponente nao chegou depois da volta")
	demo.finger.position = Vector2(760, 1540)
	await demo._drag(6, 2)
	await sleep(1.1)
	if game.field[0][2] == null:
		bad("a sua jogada depois da volta nao entrou")
	demo.check(1)
	await tap(mid(game.l_phase))
	await opened()
	await sleep(0.3)
	demo.mark("opcoes")
	await tap(halt.center(Pause.SETUP))
	await sleep(1.0)
	if not halt.setup_open:
		bad("Opcoes nao abriu")
	await tap(mid(halt.menu._choices[1][2]))
	await sleep(0.8)
	demo.mark("mudou")
	await sleep(0.7)
	if game.reactions != 2:
		bad("a opcao tocada nao mudou no jogo")
	await tap(mid(halt.back))
	await sleep(0.7)
	if halt.setup_open or not halt.open:
		bad("Voltar nao trouxe de volta para a pausa")
	if demo.args.has("curto"):
		await done()
		return
	demo.mark("sair")
	await tap(halt.center(Pause.LEAVE))
	await sleep(1.0)
	if halt.asking != Pause.LEAVE or halt.gone >= 0.0:
		bad("o primeiro toque em Sair nao virou pergunta")
	demo.mark("pergunta")
	await sleep(0.4)
	await tap(Vector2(540, 1050))
	await sleep(0.8)
	if halt.asking != -1 or not halt.open:
		bad("tocar em outro lugar nao desfez a pergunta")
	demo.mark("reiniciar")
	await tap(halt.center(Pause.AGAIN))
	await sleep(1.0)
	if halt.asking != Pause.AGAIN:
		bad("o primeiro toque em Reiniciar nao virou pergunta")
	stage = 1
	await tap(halt.center(Pause.AGAIN), 0.10)


## Depois de Reiniciar: outra partida, do zero, com os mesmos dois.
func second() -> void:
	demo.mark("nova")
	_fresh()
	if game.reactions != 2 or game.engine.config.reactions != 2:
		bad("a opcao mudada na pausa nao vale na partida nova")
	await sleep(1.4)
	await tap(mid(game.l_phase))
	await opened()
	await sleep(0.4)
	await tap(halt.center(Pause.LEAVE))
	await sleep(0.8)
	leaving = true
	await tap(halt.center(Pause.LEAVE), 0.10)


## O roteiro espera a Estrategia, que depois de Sair so vem se alguem tocar no titulo: quem olha daqui em diante e a arvore.
func watch(d: Demo) -> void:
	d.mark("titulo")
	var tree := get_tree()
	await tree.create_timer(4.2).timeout
	var titles := tree.root.find_children("*", "Title", true, false)
	var main := tree.current_scene
	if titles.size() != 1 or main.playing or not tree.quit_on_go_back or tree.paused or Engine.time_scale != 1.0:
		push_error("Sair nao chegou inteiro ao titulo: %s" % [[titles.size(), main.playing, tree.quit_on_go_back, tree.paused, Engine.time_scale]])
	tree.root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	if tree.paused:
		push_error("a pausa abriu no titulo")
	print("CONFERE")
	tree.quit()


func _fresh() -> void:
	var s: MatchState = game.engine.state
	if game.turn != 1 or s.turn != 1 or game.lives != [3, 3] or not game.grave.is_empty() or game.field != [[null, null, null], [null, null, null]]:
		bad("a partida nova nao comecou do zero")
	if get_tree().paused or Engine.time_scale != 1.0 or not game.playing or get_tree().quit_on_go_back:
		bad("a partida nova comecou parada: %s" % [[get_tree().paused, Engine.time_scale, game.playing, get_tree().quit_on_go_back]])
	if get_tree().root.find_children("*", "Pause", true, false).size() != 1:
		bad("sobrou coisa da cena anterior")


func done() -> void:
	demo.mark("fim")
	print("CONFERE")
	if halt._held():
		halt.resume()
		await closed()
	get_tree().quit()


# ------------------------------------------------------------------ no golpe

func _to_blow() -> void:
	game.foe_ready()
	await sleep(0.3)
	await demo._push(game.b_ready)
	demo.finger.visible = false
	while game.phase != game.Phase.PICK:
		await get_tree().process_frame
	await sleep(0.4)
	game.script_ranks["picks"] = [0, 0, 0]
	game.picked = 0
	while not game._fighting:
		await get_tree().process_frame


func strike() -> void:
	_table()
	await sleep(0.4)
	await _to_blow()
	await sleep(0.75)
	demo.mark("golpe")
	await sleep(0.05)
	halt.touch()
	if halt.open:
		bad("a placa abriu a pausa no meio do golpe")
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)
	if not halt.open:
		bad("o Voltar nao abriu a pausa no golpe")
	await opened()
	demo.mark("aberta")
	await sleep(1.0)
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)
	await closed()
	demo.mark("volta")
	while game._fighting:
		await get_tree().process_frame
	await sleep(1.0)
	await done()


# ------------------------------------------------------------------ a prova, sem video

## Tudo o que a pausa mexe, para comparar antes e depois.
func _picture() -> Array:
	var out := [game.holder.position, game.panels[0].position, game.b_ready.position, game.rig.here, game.rig.goal, game.phase, game._time, game.engine.events.size(), Engine.time_scale]
	for n: Node in game.ui.get_children() + game.find_children("*", "CanvasLayer", true, false):
		if n != halt._layer:
			out.append(n.visible)
	for c: Card in get_tree().get_nodes_in_group("cards"):
		out.append(c.global_transform)
	return out


## Para e volta: nada pode ter mudado.
func _round(what: String, way := 0) -> void:
	game._close_menus()  # a pausa fecha as telas de consulta de proposito
	game._let_go()
	var speed := Engine.time_scale   # no quadro em que ela entra os relogios do jogo ainda andam: a foto e tirada depois dele
	get_tree().paused = true
	Engine.time_scale = Pause.STILL
	for i in 3:
		await get_tree().process_frame
	get_tree().paused = false
	Engine.time_scale = speed
	var before := _picture()
	match way:
		0: tell(NOTIFICATION_WM_GO_BACK_REQUEST)
		1: tell(NOTIFICATION_APPLICATION_PAUSED)
		2: halt.touch()
	if not halt.open or not get_tree().paused:
		bad("nao parou em %s" % what)
		return
	if way == 1 and halt.u < 1.0:
		bad("quem volta ao aplicativo nao encontra a pausa pronta")
	await opened()
	var still: float = game._time
	await sleep(0.6)
	if absf(game._time - still) > 0.0:
		bad("a partida andou durante a pausa em %s" % what)
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)
	if halt.open:
		bad("o Voltar nao continuou a partida em %s" % what)
	var after := []
	while halt._held():
		halt._process(0.0)      # sem quadro no meio: a foto e a do instante em que ela solta
	after = _picture()
	for i in before.size():
		var same: bool = before[i].is_equal_approx(after[i]) if before[i] is Vector2 or before[i] is Vector3 or before[i] is Transform3D else before[i] == after[i]
		if not same:
			bad("algo mudou com a pausa em %s: item %d, %s -> %s" % [what, i, before[i], after[i]])
			break
	print("  ok %s" % what)


func proof() -> void:
	if stage == 0:
		_table()
		await sleep(0.3)
		await _round("Estrategia, pela placa", 2)
		await _round("Estrategia, saindo do aplicativo", 1)
		game.open_glossary(true)
		halt.touch()
		if game.glossary.visible or not halt.open:
			bad("o glossario ficou aberto por baixo da pausa")
		await opened()
		tell(NOTIFICATION_APPLICATION_PAUSED)   # de novo, ja parada
		halt._choose(Pause.LEAVE)
		halt._choose(Pause.SETUP)
		if halt.asking != -1 or not halt.setup_open:
			bad("Opcoes nao desfez a pergunta")
		await sleep(0.4)
		tell(NOTIFICATION_WM_GO_BACK_REQUEST)
		await sleep(0.1)
		tell(NOTIFICATION_APPLICATION_PAUSED)   # sai do aplicativo com a pausa se fechando
		if not halt.open or halt.u < 1.0:
			bad("a pausa que se fechava nao voltou a abrir")
		halt._choose(Pause.LEAVE)
		halt._choose(Pause.AGAIN)
		if halt.asking != Pause.AGAIN or halt.gone >= 0.0:
			bad("a pergunta nao passou para a outra barra")
		tell(NOTIFICATION_WM_GO_BACK_REQUEST)
		await closed()
		if not game.holder.visible or not game.b_glossary.visible or halt.asking != -1:
			bad("a mesa nao voltou inteira")
		await _over_the_table()
		var at: Vector2 = demo._hand_point(6)   # com uma carta no dedo
		game.press(at)
		game.drag(at + Vector2(0, -300))
		tell(NOTIFICATION_APPLICATION_PAUSED)
		if game.dragging != null or game.pointer_down:
			bad("a carta ficou presa no dedo")
		tell(NOTIFICATION_WM_GO_BACK_REQUEST)
		await closed()
		game.script_ranks.erase("hold")          # e ela joga: a pausa pega cada coisa no ar
		game._opponent()
		for i in 6:
			await sleep(0.55)
			await _round("a jogada dela, %d" % i, i % 2)
		while not game.engine.state.players[1].ready:
			await get_tree().process_frame
		await _to_combat()
		for i in 9:
			await sleep(0.22)
			await _round("o golpe, %d" % i, i % 2)
		game.picked = 0
		var root: Window = get_tree().root          # a tela muda de tamanho com a pausa aberta, no golpe ou logo depois
		var had := root.size
		halt.stop()
		await opened()
		root.size = Vector2i(1200, 2300)
		await sleep(0.3)
		root.size = had
		await sleep(0.3)
		halt.resume()
		await closed()
		await sleep(1.5)
		var foot: float = game.vs.y - (game.PANEL_FIGHT if game._fighting else game.PANEL)
		if absf(game.panels[0].position.y - foot) > 1.0 or absf(game.b_ready.position.y - (game.vs.y - game.PANEL)) > 1.0:
			bad("as placas nao voltaram ao lugar depois de a tela mudar: %s, %s" % [game.panels[0].position, game.b_ready.position])
	else:
		_fresh()
		await sleep(0.2)
		print("  recomeco %d: %d objetos, %d recursos, %d nos, %d soltos" % [stage, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	if stage == 4:
		halt.stop()
		await opened()
		leaving = true
		halt._choose(Pause.LEAVE)
		halt._choose(Pause.LEAVE)
		return
	stage += 1
	halt.stop()
	await opened()
	halt._choose(Pause.AGAIN)
	halt._choose(Pause.AGAIN)


## O que se abre por cima da mesa: o quadro de magias, a vista de perto, a carta lida e o anuncio da fase.
func _over_the_table() -> void:
	game.spells.plain = false
	await sleep(0.3)
	game.spells.show_board(true)
	await sleep(0.5)
	if not game.spells.open:
		bad("o quadro de magias nao abriu")
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)
	if game.spells.open or game.spells._shade.visible or not game.stand.visible or not halt.open:
		bad("o quadro de magias ficou por baixo da pausa")
	await opened()
	demo.mark("quadro")
	await sleep(0.2)
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)
	await closed()
	await sleep(0.4)
	game.tabletop.lean()
	await sleep(0.6)
	if not game.tabletop.leaning:
		bad("o olho nao abriu a vista de perto")
	await _round("a vista de perto")
	game.tabletop.sit_back()
	await sleep(0.5)
	var c: Card = game.field[0][0]
	game.press(game.rig.unproject_position(c.global_position))
	await sleep(0.9)
	if game.keywords._open != c:
		bad("segurar a carta do campo nao a trouxe para perto")
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)
	await opened()
	demo.mark("lendo")
	if c.visible or game.keywords._shade.visible:
		bad("a carta lida ficou na frente da pausa")
	await sleep(0.2)
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)
	await closed()
	await sleep(0.8)
	if not c.visible or game.keywords._open != null or not c.is_in_group("field"):
		bad("a carta lida nao voltou ao campo")
	game.tabletop.speaks = true
	await sleep(0.4)
	if not game.tabletop.locked:
		bad("a fase nao foi anunciada")
	await tap(mid(game.l_phase), 0.01)
	if not halt.open:
		bad("a placa do turno nao respondeu durante o anuncio")
	await opened()
	demo.mark("anuncio")
	await sleep(0.2)
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)
	await closed()
	if not game.tabletop.locked:
		bad("o anuncio sumiu com a pausa")
	await sleep(2.2)
	if game.tabletop.locked or game._spell != null:
		bad("o anuncio nao terminou depois da pausa")
	game.tabletop.speaks = false
	game.spells.plain = true
	await sleep(0.3)


func _to_combat() -> void:
	while not game.b_ready.enabled:
		await get_tree().process_frame
	await demo._push(game.b_ready)
	while game.phase != game.Phase.PICK and not game._fighting:
		await get_tree().process_frame
	game.picked = 0
	while not game._fighting:
		if game._waiting() and game.b_ready.enabled:
			game._on_ready()
		await get_tree().process_frame
