extends Node
## Uma partida inteira, do titulo a tela de fim, jogada pelo dedo no ritmo de uma pessoa. Quem decide por voce e a mesma IA do
## oponente, e cada jogada passa pelos toques de verdade. So a Besta: os toques das magias dela estao aqui.
##   demo=inteira mao=1 voce=1 rival=2   direto na mesa, sem o titulo e as escolhas
##   demo=inteira mao=1 onde=escolha abertura=1 rival=2 semente=5

const ME := 1

var demo: Demo
var game: Node3D
var ai: AiPlayer
var turns := 0


func run(d: Demo) -> void:
	demo = d
	game = d.game
	demo.layer = 7
	demo.finger.visible = false
	game._ends = true
	game.ties.plain = false
	game.spells.plain = false
	game.set_process_input(true)
	game.set_process_unhandled_input(true)
	while game.engine == null:
		await get_tree().process_frame
	if demo.args.has("abertura"):
		await enter()
	while not _over():
		await get_tree().process_frame
		if game.engine == null or not game.playing:
			continue
		if not idle():
			continue
		if ai == null:
			ai = AiPlayer.new(game.engine, 0)
		match game.phase:
			game.Phase.DRAW: await buy()
			game.Phase.STRATEGY: await plan()
			game.Phase.PICK: await fight()
	demo.finger.visible = false
	demo.mark("fim")
	await demo.wait(6.0)
	print("VENCEU %d vidas=%s turnos=%d" % [game.engine.state.winner, game.lives, game.turn])
	print("CONFERE")
	get_tree().quit()


func _over() -> bool:
	return game.engine.state.winner >= 0 and not game.find_children("*", "Ending", false, false).is_empty()


## Nada no ar, nenhum anuncio, nenhuma magia.
func idle() -> bool:
	return game.playing and game._spell == null and game._flying == 0 and game._deals.is_empty() and not game.tabletop.locked and not game.numeral.busy \
			and game._held.is_empty() and game._raised.is_empty() and not game._fighting and game.engine.state.winner < 0


func rest(least := 0.0) -> void:
	await demo.wait(maxf(least, 0.15))
	for i in 1200:
		if idle():
			break
		await get_tree().process_frame


# ------------------------------------------------------------------ o dedo

func tap(p: Vector2, time := 0.34) -> void:
	await demo._glide(p, time)
	demo._mouse(p, true)
	await demo.wait(0.08)
	demo._mouse(p, false)
	await get_tree().process_frame
	await get_tree().process_frame


func push(b: Plate) -> void:
	await tap(b.get_global_rect().get_center())


func pull(a: Vector2, b: Vector2) -> void:
	await demo._glide(a, 0.30)
	demo._mouse(a, true)
	await get_tree().process_frame
	var view := get_viewport().get_final_transform()
	for i in 22:
		var p := a.lerp(b, smoothstep(0.0, 1.0, (i + 1) / 22.0))
		var e := InputEventMouseMotion.new()
		e.position = view * p
		e.global_position = e.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		demo.finger.position = p
		await get_tree().process_frame
	await demo.wait(0.10)
	demo._mouse(b, false)
	await get_tree().process_frame
	await get_tree().process_frame


func corner(c: Card) -> Vector2:
	return game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0))


func slot(side: int, s: int) -> Vector2:
	return game.rig.unproject_position(Arena.slot_pos(side, s))


## Um ponto da carta do campo que outra nao tapa: com reforco, a de baixo so aparece em cima, e ele, dos lados.
func _mark(c: Card) -> Vector2:
	var under: bool = c in game.field[c.side] and game.extra[c.side][game.field[c.side].find(c)] != null
	var off := Vector3(0, 0, -0.5 if c.side == 0 else 0.5) if under else Vector3.ZERO
	return game.rig.unproject_position(c.global_position + off)


func mine(id: int) -> Card:
	for c: Card in game.hand:
		if c.id == id:
			return c
	return null


# ------------------------------------------------------------------ ate a partida

func enter() -> void:
	var title: Title
	while title == null or not title.waiting():
		await get_tree().process_frame
		for t: Title in game.find_children("*", "Title", false, false):
			title = t
	demo.mark("titulo")
	await demo.wait(0.8)
	demo.finger.position = Vector2(540, 1300)
	await tap(title.card_px(0))
	demo.finger.visible = false
	var c: Choose
	while c == null or c._busy:
		await get_tree().process_frame
		for one: Choose in game.find_children("*", "Choose", false, false):
			c = one
	demo.mark("escolha")
	await demo.wait(0.8)
	for who: int in [ME, int(demo.args.get("rival", "2"))]:
		await tap(c._page.position + c.card_px(who) + Vector2(0, 60))
		while c._busy:
			await get_tree().process_frame
		await demo.wait(0.7)
	await tap(c._page.position + c.b_go.position + c.b_go.size * 0.5)
	demo.finger.visible = false
	var g: Gear
	while g == null:
		await get_tree().process_frame
		for one: Gear in game.find_children("*", "Gear", false, false):
			g = one
	demo.mark("efeitos")
	await demo.wait(1.4)
	await tap(demo._mid(g._top, g.go))
	demo.finger.visible = false
	while not game.playing:
		await get_tree().process_frame
	demo.mark("partida")


# ------------------------------------------------------------------ cada fase

func buy() -> void:
	if game.engine.state.phase != MatchState.Phase.DRAW or game.engine.state.players[0].ready:
		return
	await demo.wait(1.3)      # a mao acaba de se arrumar
	if not idle() or game.phase != game.Phase.DRAW:
		return
	var a := ai.decide()
	match a.get("type", ""):
		"discard":
			for id: int in a.cards:
				if mine(id) != null and mine(id) not in game.marked:
					await tap(corner(mine(id)), 0.24)
			if game.b_toss.visible:
				await push(game.b_toss)
			demo.finger.visible = false
			await rest(0.8)
		"magic":
			await spell(a)
		_:
			await push(game.b_ready)
			demo.finger.visible = false
			await rest(0.5)


func plan() -> void:
	var state: MatchState = game.engine.state
	if state.phase != MatchState.Phase.STRATEGY or state.players[0].ready or not game.b_ready.enabled:
		return
	if turns != state.turn:
		turns = state.turn
		print("TURNO %d vidas=%s" % [turns, game.lives])
		demo.mark("turno%d" % turns)
	await demo.wait(0.5)
	if not idle():
		return
	var a := ai.decide()
	match a.get("type", ""):
		"play":
			await pull(corner(mine(int(a.card))), slot(0, int(a.slot)) - game.lift())
			demo.finger.visible = false
			await rest(0.4)
		"ace":
			var model := mine(int(a.target))
			await tap(corner(mine(int(a.card))))
			await demo.wait(0.4)
			await tap(corner(model) if model != null else _on_field(int(a.target)))
			demo.finger.visible = false
			await rest(0.6)
		"place_monster":
			for i in 2:
				await tap(corner(mine(int(a.card))))
				await demo.wait(0.35)
			demo.finger.visible = false
			await rest(0.6)
		"magic", "monster":
			await spell(a)
		"numeral":
			for i in 120:              # o lugar dela se acende na mesa
				if game.numeral.k >= 1.0 or game.phase != game.Phase.STRATEGY:
					break
				await get_tree().process_frame
			if game.phase == game.Phase.STRATEGY:
				await tap(game.numeral.hot())
			demo.finger.visible = false
			await rest(1.0)
		_:
			await push(game.b_ready)
			if game.sure:
				await demo.wait(1.0)
				await push(game.b_ready)
			demo.finger.visible = false
			await rest(0.5)


func _on_field(id: int) -> Vector2:
	for s in 3:
		if game.field[0][s] != null and game.field[0][s].id == id:
			return slot(0, s)
	return Vector2(540, 1000)


func fight() -> void:
	await demo.wait(0.9)
	if game.phase != game.Phase.PICK or not idle():
		return
	var a := ai.decide()
	if a.get("type", "") in ["magic", "monster"]:
		await spell(a)
		return
	if game._waiting():
		await push(game.b_ready)
	else:
		await tap(slot(0, int(a.get("slot", 0))))
	demo.finger.visible = false
	for i in 60:
		await get_tree().process_frame
		if game._fighting:
			break


## As magias da Besta: o J abre o Cemiterio, o Q e o K apontam na mesa, e o Monstro dobra uma carta.
func spell(a: Dictionary) -> void:
	var six: Casting = game.casting
	var since: int = game.engine.events.size()
	if a.type == "monster":
		await tap(game.rig.unproject_position(Arena.monster_pos(0)))
		await demo.wait(0.5)
		var goal: Card = game._lying(0, int(a.target))
		print("M: invocado=%s lit=%s alvo=%s debaixo=%s regra=%s" % [game.summon, game._lit.keys().map(func(c: Card) -> String: return "%d/%d" % [c.side, game.field[c.side].find(c)]), goal, game._under(_mark(goal)) if goal != null else null, game.engine.check(a)])
		await tap(_mark(goal) if goal != null else slot(0, int(a.slot)))
	else:
		var magic := mine(int(a.card))
		var k: String = six.key(magic)
		await tap(corner(magic))
		await demo.wait(0.5)
		match k:
			"bj":
				if six.b_go.visible:
					await push(six.b_go)
				for i in 600:
					await get_tree().process_frame
					if six.book != null:
						break
				await demo.wait(0.9)
				for i in 2:
					if six.book != null and i < six.book.cards.size():
						await tap(game.rig.unproject_position(six.book.cards[i].global_position))
						await demo.wait(0.3)
				if six.book != null and six.b_go.visible:
					await push(six.b_go)
			"bq":
				var want: Card = game.field[int(a.target_player)][int(a.slot)]
				var how := "magia=%s lit=%s alvo=%s debaixo=%s regra=%s" % [six.card, six._lit.keys().map(func(c: Card) -> String: return "%d/%d" % [c.side, game.field[c.side].find(c)]), want, game._under(_mark(want)), game.engine.check(a)]
				await tap(_mark(want))
				await demo.wait(0.8)
				if six.book == null:
					print("Q: ", how, " depois=", game.engine.check(a), " spell=", game._spell, " idle=", game.tabletop.idle())
				if six.book != null:
					var best: Card = six.book.cards[0]
					for c: Card in six.book.cards:
						if c.id == int(a.get("numeral", -1)):
							best = c
					await tap(game.rig.unproject_position(best.global_position))
			"bk":
				await tap(_mark(game.field[0][int(a.slot)]))
				await demo.wait(0.5)
				await tap(_mark(game.field[1][int(a.target_slot)]))
	demo.finger.visible = false
	await rest(0.8)
	var out: Array = game.engine.events.slice(since).filter(func(e: Dictionary) -> bool: return e.type in ["magic_cast", "monster_activated"] and int(e.player) == 0)
	print("MAGIA %s" % (out[0].name if not out.is_empty() else "NAO SAIU: %s fase=%d aviso=%s usar=%s mao=%s" % [a, game.phase, game.toast.text, six.b_go.visible, game.hand.map(func(c: Card) -> String: return c.label)]))
	if out.is_empty():
		game.selected = null
		game._lower()
		game._close_menus()
		if game.phase == game.Phase.STRATEGY and game.b_ready.enabled and not game.engine.state.players[0].ready:   # nao insiste na mesma
			game.asks = false
			game.b_ready.press()
			game.asks = true
