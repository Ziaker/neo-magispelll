extends Node
## Comodidades da mesa: prototipo com tres opcoes sobre a partida de verdade.
##   demo=mesa opcao=1 rival=1            para jogar com o dedo, contra a IA (voce= e rival= valem; compra=1 e descarte=1 tambem)
##   demo=mesa opcao=1 roteiro=video      o roteiro que mostra os seis itens, com voce primeiro e com o oponente primeiro
##   demo=mesa opcao=1 roteiro=casos      confere os numeros da tela com as regras em cada caso
##   demo=mesa opcao=1 roteiro=cheia voce=2 rival=3   a mesa no caso mais apertado: tres reforcos, varios selos e o contador do Mosqueteiro
##   demo=mesa opcao=1 roteiro=dedo       joga contra a IA so com toques de verdade na tela, como no celular (pode ser com --headless)
##   demo=mesa opcao=1 roteiro=maratona turns=12   joga sozinho, ao acaso, com toques longos no meio (rode com --headless)

const NAMES := ["giz", "pecas", "debrucar", "mistura"]
var demo: Demo
var game: Node3D
var mesa: Node3D
var _bad := 0
var _done := 0


func run(d: Demo) -> void:
	demo = d
	game = d.game
	d.finger.visible = false
	while game.engine == null:
		await get_tree().process_frame
	mesa = load("res://scripts/debug/mesa/%s.gd" % NAMES[clampi(int(d.args.get("opcao", 1)), 1, 4) - 1]).new()
	game.add_child(mesa)
	mesa.run(d)
	var script: String = d.args.get("roteiro", "")
	mesa.set_process_unhandled_input(script in ["", "dedo"])
	mesa.set_process_input(script in ["", "dedo"])
	if script == "":
		if OS.has_feature("pc") and not d.args.has("grava"):
			get_window().size = Vector2i(540, 960)
			get_window().move_to_center()
		return
	await call(script)
	demo.mark("fim")
	print("CONFERE %d" % _done if _bad == 0 else "FALHOU %d de %d" % [_bad, _done])
	await demo.wait(0.3)
	get_tree().quit()


func need(ok: bool, what: String) -> void:
	_done += 1
	if not ok:
		_bad += 1
		push_error(what)


# ------------------------------------------------------------------------ o dedo

func glide(to: Vector2, time := 0.35) -> void:
	demo.finger.visible = true
	var tw := create_tween()
	tw.tween_method(func(p: Vector2) -> void:
		demo.finger.position = p
		if game.pointer_down:
			mesa.drag(p), demo.finger.position, to, time).set_trans(Tween.TRANS_SINE)
	await tw.finished


func up() -> void:
	mesa.release(demo.finger.position)
	demo.finger.visible = false


func tap(at: Vector2) -> void:
	await glide(at)
	mesa.press(at)
	await demo.wait(0.08)
	up()


func drag(from: Vector2, to: Vector2, time := 0.5) -> void:
	await glide(from)
	mesa.press(from)
	await glide(to, time)
	await demo.wait(0.08)
	up()


func hold(at: Vector2, time: float) -> void:
	await glide(at)
	mesa.press(at)
	await demo.wait(time)
	up()
	await demo.wait(0.45)


func push(b: Plate) -> void:
	await glide(b.position + b.size * 0.5)
	b.press()
	await demo.wait(0.12)
	demo.finger.visible = false


func at(side: int, s: int) -> Vector2:  # no alto da principal, onde o reforco nao chega
	return game.rig.unproject_position(Arena.slot_pos(side, s) + Vector3(0, 0, -0.42 * Arena.toward(side)))


func in_hand(rank: int) -> Vector2:
	return demo._hand_point(rank)


func free_now() -> void:
	while mesa.locked or game._spell != null or game._flying > 0 or not game._held.is_empty() or not game._deals.is_empty() or mesa._back:
		await get_tree().process_frame


func until(phase: int) -> void:
	while game.phase != phase:
		await get_tree().process_frame
	await free_now()


# ------------------------------------------------------------------------ a cena

## Poe "n" cartas do baralho no Cemiterio, nas regras e na tela.
func bury(n: int) -> void:
	var st: MatchState = game.engine.state
	for i in n:
		var k := st.deck.size() - 1
		while k >= 0 and st.deck[k].is_joker():
			k -= 1
		var card: CardData = st.deck[k]
		st.deck.remove_at(k)
		st.discard.append(card)
		if "_users" in mesa:
			mesa._users[card.label()] = i % 2  # metade usada por cada um
		mesa._landed[mesa.lay_grave(card)] = true
		mesa.grave_count += 1
	game._trim_grave()
	mesa._stack_up()


## Devolve ao baralho tudo o que esta no Cemiterio, sem animacao: so para montar a cena.
func unbury() -> void:
	var st: MatchState = game.engine.state
	st.deck.append_array(st.discard)
	st.discard.clear()
	for c: Card in game.grave:
		c.queue_free()
	game.grave.clear()
	mesa._landed.clear()
	mesa.grave_count = 0


## A sua mao passa a ser esta. Carta que esteja no Cemiterio troca de lugar com uma do baralho, nas regras e na tela.
func my_hand(ranks: Array) -> void:
	var st: MatchState = game.engine.state
	for r: int in ranks:
		var is_it := func(c: CardData) -> bool: return Card.face_of(c.rank, c.suit)[0] == r
		if (st.deck + st.players[0].hand).filter(is_it).size() >= ranks.count(r):
			continue
		var gone: Array = st.discard.filter(is_it)
		if gone.is_empty():
			continue
		var other: CardData = st.deck.pop_front()
		st.deck.append(gone[0])
		st.discard[st.discard.find(gone[0])] = other
		for c: Card in game.grave:
			if c.label == gone[0].label():
				c.id = other.id
				c.become(other.label())
				c.conceal(false)
	Demo.refill(game, ranks)


## Joga ate o turno acabar.
func finish(turn: int, s: int) -> void:
	while game.turn == turn or game.phase == game.Phase.BUSY:
		if game.phase == game.Phase.PICK:
			await demo.wait(0.4)
			if game._waiting():
				await push(game.b_ready)
			else:
				await tap(at(0, s))
		await get_tree().process_frame
	await free_now()


func deck_to(n: int) -> void:
	var st: MatchState = game.engine.state
	if st.deck.size() > n:
		bury(st.deck.size() - n)


func mark_card(side: int, s: int, source: String, mode: String, amount: int) -> void:
	game.engine.state.players[side].field[s].main.modifiers.append({"source": source, "mode": mode, "amount": amount})


func reveal(side: int, s: int) -> void:
	var c: Card = game.field[side][s]
	var data: CardData = game.engine.state.players[side].field[s].main
	data.revealed = true
	c.become(data.label())
	c.id = data.id
	c.revealed = true
	c.conceal(false)
	c.global_transform = game.slot_xf(side, s, false, true)


func foe_side(ranks: Array) -> void:
	for s in 3:
		if ranks[s] > 0:
			await demo.foe_plays(ranks[s] - 1, s)
			await demo.wait(0.25)


func same(what: String) -> void:
	var st: MatchState = game.engine.state
	need(mesa.deck_count == st.deck.size(), "%s: baralho %d na tela, %d nas regras" % [what, mesa.deck_count, st.deck.size()])
	need(mesa.grave_count == st.discard.size(), "%s: Cemiterio %d na tela, %d nas regras" % [what, mesa.grave_count, st.discard.size()])
	need(game.grave.size() >= mini(12, st.discard.size()) or st.discard.size() == 0, "%s: monte com %d cartas para %d" % [what, game.grave.size(), st.discard.size()])
	var known := st.discard.map(func(c: CardData) -> String: return c.label())
	for c: Card in game.grave:
		need(c.label == "" or c.label in known, "%s: %s esta no monte da tela e nao no Cemiterio" % [what, c.label])


## Le uma carta e devolve o que ficou escrito.
func read(p: Vector2, time := 2.2) -> Array:
	await glide(p)
	mesa.press(p)
	await demo.wait(time)
	var out: Array = mesa.reader._notes.filter(func(n: Control) -> bool: return is_instance_valid(n) and n is Label).map(func(n: Label) -> String: return n.text)
	up()
	await demo.wait(0.5)
	return out


## O gesto de ver as suas ocultas, em cada opcao.
func peek(time: float) -> void:
	match int(demo.args.get("opcao", 1)):
		2:
			await hold(game.rig.unproject_position(Vector3(0.9, 0, 2.5)), time)
		3:
			await drag(Vector2(620, 1130), Vector2(620, 1330), 0.30)
			await demo.wait(time)
			await drag(Vector2(620, 1300), Vector2(620, 1090), 0.30)
			await demo.wait(0.45)
		4:
			await push(mesa.eye)
			await demo.wait(time)
			await push(mesa.eye)
			await demo.wait(0.45)
		_:
			await demo.wait(time * 0.6)


# --------------------------------------------------------------------- o video

func video() -> void:
	seed(11)
	var eng: MatchEngine = game.engine
	bury(11)
	demo.mark("compra")
	await until(game.Phase.DRAW)
	await demo.wait(0.3)
	# 1 e 4: duas saem para o Cemiterio, duas chegam do baralho
	my_hand([2, 6, 9, 3, 4, 10, 7, 5])
	await demo.wait(0.5)
	demo.mark("descarta")
	await tap(in_hand(10))
	await tap(in_hand(5))
	await push(game.b_toss)
	await demo.wait(0.5)
	await free_now()
	await demo.wait(0.4)
	eng.apply({"type": "ready", "player": 1, "value": true})
	await push(game.b_ready)
	demo.mark("estrategia")
	await until(game.Phase.STRATEGY)
	await demo.wait(0.4)
	await drag(in_hand(6), demo._slot_point(0) - game.lift())
	await demo.wait(0.9)
	await drag(in_hand(3), demo._slot_point(0) - game.lift())
	await demo.wait(0.9)
	await foe_side([9, 5, 0])
	await drag(in_hand(9), demo._slot_point(1) - game.lift())
	await demo.wait(1.0)
	# 2: rever as suas ocultas
	demo.mark("espia")
	await peek(2.0)
	# 3: a conta, na sua e na revelada dele
	mark_card(0, 0, "besta", "mul", 2)
	reveal(1, 0)
	mark_card(1, 0, "mosqueteiro", "add", -3)
	await demo.wait(0.7)
	demo.mark("conta")
	await hold(at(0, 0), 2.6)
	demo.mark("conta_dela")
	await hold(at(1, 0), 2.3)
	# 5: voce escolhe primeiro
	demo.mark("combate")
	game.foe_ready()
	await push(game.b_ready)
	game.script_ranks["picks"] = [0, 1, 2]
	await until(game.Phase.PICK)
	await demo.wait(0.9)
	demo.mark("le_no_combate")
	await hold(at(0, 1), 1.6)
	need(game.phase == game.Phase.PICK and eng.state.selection == [-1, -1], "ler escolheu a carta")
	await demo.wait(0.4)
	await tap(at(0, 0))
	await until(game.Phase.PICK)
	await demo.wait(0.7)
	demo.mark("volta")  # 4: o Cemiterio passa de 20 e metade volta
	bury(maxi(0, 18 - eng.state.discard.size()))
	await finish(1, 1)
	await demo.wait(0.6)
	same("depois da volta")
	# turno 2: o oponente escolhe primeiro
	demo.mark("turno2")
	my_hand([2, 7, 5, 4, 1, 8, 9, 3])
	await demo.wait(0.4)
	eng.apply({"type": "ready", "player": 1, "value": true})
	await push(game.b_ready)
	await until(game.Phase.STRATEGY)
	await demo.wait(0.3)
	await drag(in_hand(7), demo._slot_point(1) - game.lift())
	await demo.wait(0.8)
	await drag(in_hand(4), demo._slot_point(2) - game.lift())
	await demo.wait(0.8)
	await foe_side([0, 6, 3])
	mark_card(0, 1, "mosqueteiro", "add", -4)
	await demo.wait(0.4)
	await peek(1.6)
	game.script_ranks["picks"] = [1, 2, 0]
	game.foe_ready()
	await push(game.b_ready)
	await until(game.Phase.PICK)
	await demo.wait(1.0)
	demo.mark("ele_primeiro")
	await tap(at(0, 0))  # vazio contra a carta dele
	await until(game.Phase.PICK)
	await demo.wait(0.5)
	await tap(at(0, 1))
	await finish(2, 2)
	# 1: quase vazio, vazio e a volta de tudo
	demo.mark("vazio")
	eng.config.auto_shuffle = false
	my_hand([2, 7, 5, 10, 1, 11, 9, 3])
	deck_to(3)
	await demo.wait(1.2)
	for r: int in [10, 11, 1]:
		await tap(in_hand(r))
	await push(game.b_toss)
	await demo.wait(0.8)
	await free_now()
	await demo.wait(1.0)
	same("baralho vazio")
	need(eng.state.deck.is_empty(), "o baralho devia estar vazio")
	await tap(in_hand(2))
	await push(game.b_toss)
	await demo.wait(0.6)
	await free_now()
	await demo.wait(1.0)
	same("depois da volta inteira")


# ------------------------------------------------------------- a mesa apertada

func cheia() -> void:
	var st: MatchState = game.engine.state
	await until(game.Phase.DRAW)
	st.first_player = 1
	st.players[1].spell_discards = [2, 1, 0]
	st.players[0].ready = true
	st.players[1].ready = false
	game.engine.apply({"type": "ready", "player": 1, "value": true})
	game._leave_draw()
	await until(game.Phase.STRATEGY)
	my_hand([2, 6, 9, 3])
	for seat: Array in [[6, 0, 0, false], [9, 0, 1, true], [3, 0, 2, false], [8, 1, 0, true], [7, 1, 1, false], [5, 1, 2, true]]:
		demo._seat(seat[0], seat[1], seat[2], seat[3])
	for r: Array in [[0, 0, 4], [0, 2, 1], [1, 0, 2], [1, 2, 9]]:
		demo._seat(r[2], r[0], r[1], r[0] == 1 and r[1] == 0, true)
	for r: int in [3, 2]:  # mais dois no mesmo slot
		var card: CardData = st.deck.filter(func(c: CardData) -> bool: return c.rank == r + 1)[0]
		st.deck.erase(card)
		st.players[0].field[0].horizontals.append(card)
		var first: Card = game.extra[0][0]
		var c := Card.new().setup(r, 0, 0)
		game.add_child(c)
		first.mates.append(c)
		c.id = card.id
		c.become(card.label())
		c.conceal(true)
		c.spot = Arena.slot_pos(0, 0)
		var xf: Transform3D = game.slot_xf(0, 0, true)
		xf.origin += Vector3(0, 0.03, 0.26) * first.mates.size()
		c.global_transform = xf
		c.lie_down(xf.origin.y)
	bury(14)
	st.players[0].protected_slots.append_array([0, 1])
	st.players[0].field[1].main.transformed = 0
	mark_card(0, 1, "besta", "mul", 2)
	mark_card(0, 1, "mosqueteiro", "add", -3)
	mark_card(0, 0, "mosqueteiro", "add", -2)
	mark_card(1, 0, "besta", "mul", 2)
	await demo.wait(0.8)
	await free_now()
	demo.mark("mesa")
	await demo.wait(0.6)
	demo.mark("gesto")
	await peek(1.2)
	for which: Array in [[0, 0], [0, 1], [1, 0], [1, 1], [1, 2]]:
		demo.mark("le_%d_%d" % which)
		await read(at(which[0], which[1]), 2.4)


# --------------------------------------------------------------------- os casos

func casos() -> void:
	var eng: MatchEngine = game.engine
	var st := eng.state
	await until(game.Phase.DRAW)
	await demo.wait(0.3)
	need(mesa.announced == ["Compra"], "anuncios: %s" % [mesa.announced])
	same("baralho cheio, Cemiterio vazio")
	bury(5)
	await demo.wait(0.4)
	same("Cemiterio com 5")
	bury(12)
	await demo.wait(0.4)
	same("Cemiterio com 17")
	need(game.grave.size() == 12, "o monte guarda 12 cartas")
	mesa._stack_up()  # sem janela ninguem a chama
	var tall: float = mesa._layers[ceili(mesa.deck_count / 54.0 * 12) - 1].position.y
	deck_to(4)
	await demo.wait(0.4)
	same("baralho com 4")
	mesa._stack_up()
	need(mesa._layers[0].position.y < tall * 0.4, "o monte nao afinou")
	deck_to(0)
	await demo.wait(0.4)
	same("baralho vazio")
	mesa._stack_up()
	need(not mesa._layers[0].visible, "sobrou carta no baralho vazio")
	unbury()
	await demo.wait(0.3)
	same("tudo de volta")
	# nenhuma jogada entra durante o anuncio
	eng.apply({"type": "ready", "player": 1, "value": true})
	game.b_ready.press()
	while not mesa.locked:
		await get_tree().process_frame
	var had: int = eng.actions.size()
	mesa.press(in_hand(game.hand[0].rank))
	mesa.release(in_hand(game.hand[0].rank))
	need(game.selected == null and game.dragging == null and not game.b_ready.enabled, "o anuncio deixou passar um toque")
	await demo.wait(1.0)
	need(mesa.locked and eng.actions.size() == had, "alguem jogou durante o anuncio")
	await until(game.Phase.STRATEGY)
	need(mesa.announced == ["Compra", "Estratégia"], "anuncios: %s" % [mesa.announced])
	# as contas
	Demo.refill(game, [2, 6, 9, 3])
	for seat: Array in [[6, 0, 0, false], [9, 0, 1, true], [3, 1, 0, false], [7, 1, 1, true]]:
		demo._seat(seat[0], seat[1], seat[2], seat[3])
	demo._seat(2, 0, 0, false, true)
	demo._seat(4, 1, 1, false, true)
	mark_card(1, 0, "besta", "mul", 2)
	await demo.wait(0.6)
	check_sum(0, 0, 10, ["7", "+3"])
	check_sum(0, 1, 10, ["10"])
	check_sum(1, 1, -1, ["8", "+?"])
	mark_card(0, 1, "mosqueteiro", "add", -3)
	check_sum(0, 1, 7, ["10", "–3"])
	need(mesa.tone(mesa.sum(0, 1)) == mesa.DOWN, "caiu e nao ficou vermelho")
	mark_card(0, 1, "besta", "mul", 2)
	check_sum(0, 1, 14, ["10", "–3", "×2"])
	need(mesa.tone(mesa.sum(0, 1)) == mesa.UP, "subiu e nao ficou verde")
	mark_card(0, 1, "mosqueteiro", "add", -20)
	check_sum(0, 1, -6, ["10", "–3", "×2", "–20"])
	# As transformado e a Ilusao Arcana
	var ace: CardData = st.deck.filter(func(c: CardData) -> bool: return c.is_raw_ace())[0]
	st.deck.erase(ace)
	ace.transformed = 8
	ace.revealed = true
	st.players[0].field[2].main = ace
	demo._lay(0, 0, 2, false)
	var shown: Card = game.field[0][2]
	shown.become(ace.label())
	shown.id = ace.id
	shown.revealed = true
	shown.conceal(false)
	shown.global_transform = game.slot_xf(0, 2, false, true)
	await demo.wait(0.6)
	check_sum(0, 2, 8, ["8"])
	need(mesa.tone(mesa.sum(0, 2)) == Kit.CREAM, "o As transformado mudou de cor")
	st.players[0].protected_slots.append(2)
	st.players[0].field[0].main.transformed = 9
	st.players[0].field[0].main.revealed = false
	check_sum(0, 0, 12, ["9", "+3"])
	st.players[0].field[0].main.transformed = 0
	await demo.wait(0.4)
	# o que aparece ao segurar, e o que nunca pode aparecer
	demo.mark("le_oculta")
	var said := await read(at(0, 0))
	need(said.any(func(t: String) -> bool: return t == "10") and said.any(func(t: String) -> bool: return t.contains("+3")), "a sua oculta: %s" % [said])
	need(game.field[0][0].concealed and game._held.is_empty(), "a sua carta voltou aberta")
	demo.mark("le_varios")
	said = await read(at(0, 1), 3.0)
	need(said.any(func(t: String) -> bool: return t == "–6"), "varios efeitos: %s" % [said])
	demo.mark("le_as")
	said = await read(at(0, 2))
	need(said.any(func(t: String) -> bool: return t == "8"), "As: %s" % [said])
	demo.mark("le_dele")
	said = await read(at(1, 1))
	need(said.any(func(t: String) -> bool: return t.contains("?")) and not said.any(func(t: String) -> bool: return t.contains("5") or t.contains("13")), "vazou o reforco oculto: %s" % [said])
	demo.mark("le_oculta_dele")
	said = await read(at(1, 0))
	need(not said.any(func(t: String) -> bool: return t in ["3", "4", "8"]), "vazou a oculta dele: %s" % [said])
	need(game.field[1][0].concealed, "a oculta dele se abriu")
	need(game.chosen < 0, "ler abriu os botoes")
	# o toque curto continua sendo toque
	Demo.refill(game, [2, 6, 9, 3])
	st.players[0].protected_slots.clear()
	demo._seat(5, 0, 0, false)
	await demo.wait(0.4)
	await tap(at(0, 0))
	need(game.chosen == 0 and game.b_back.visible, "o toque nao abriu Devolver")
	await push(game.b_back)
	await free_now()
	need(st.players[0].field[0].is_empty() and game.hand.size() == 5, "Devolver falhou")
	await drag(in_hand(6), demo._slot_point(1) - game.lift())
	await free_now()
	need(not st.players[0].field[1].is_empty(), "arrastar falhou")
	await tap(in_hand(9))
	await tap(demo._slot_point(2))
	await free_now()
	need(not st.players[0].field[2].is_empty(), "tocar falhou")
	await demo.wait(0.3)
	var before: int = eng.actions.size()
	demo.mark("gesto")
	await peek(1.4)
	await demo.wait(0.3)
	need(eng.actions.size() == before and game._held.is_empty() and game.field[0][1].concealed, "o gesto mexeu na mesa")
	need(game.rig.goal.is_equal_approx(game._view_xf()), "a camera nao voltou")
	# no Combate: ler nao escolhe, tocar escolhe, vazio vale 1
	for first in [0]:
		game.script_ranks["picks"] = [1, 0, 2]
		game.foe_ready()
		await push(game.b_ready)
		await until(game.Phase.PICK)
		await demo.wait(0.3)
		demo.mark("combate")
		await read(at(0, 1))
		await peek(0.8)
		need(game.phase == game.Phase.PICK and st.selection == [-1, -1], "ler no Combate escolheu a carta")
		await tap(at(0, 0))
		while eng.events.filter(func(e: Dictionary) -> bool: return e.type == "combat_resolved").is_empty():
			await get_tree().process_frame
		var fight: Dictionary = eng.events.filter(func(e: Dictionary) -> bool: return e.type == "combat_resolved")[0]
		need(fight.slots[0] == 0 and fight.values[0] == 1, "o vazio nao valeu 1: %s" % [fight])
	await until(game.Phase.PICK)
	await demo.wait(0.5)
	same("depois de um combate")
	bury(maxi(0, 18 - st.discard.size()))
	await demo.wait(0.2)
	var back: int = mesa.returned
	await tap(at(0, 1))
	while game.turn == 1 or game.phase != game.Phase.DRAW:
		if game.phase == game.Phase.PICK and game._waiting():
			await push(game.b_ready)
		elif game.phase == game.Phase.PICK:
			await tap(at(0, 2))
		await get_tree().process_frame
	await free_now()
	await demo.wait(0.5)
	same("volta de metade")
	need(mesa.returned >= back + 10, "voltaram %d" % (mesa.returned - back))
	need(mesa.fixes == 0, "a conta foi corrigida %d vezes" % mesa.fixes)
	print("CORRECOES %d" % mesa.fixes)


func check_sum(side: int, s: int, total: int, terms: Array) -> void:
	var it: Dictionary = mesa.sum(side, s)
	need(it.total == total and it.terms.map(func(t: Array) -> String: return t[0]) == terms, "conta do slot %d de %d: %s" % [s, side, it])
	if it.known:
		need(it.total == game.engine.state.players[side].field[s].combat_value(), "a conta nao bate com o motor: %s" % it)


# ---------------------------------------------------------------- toque de verdade

func _event(p: Vector2, pressed: Variant) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if pressed == null else InputEventMouseButton.new()
	e.position = p
	if pressed != null:
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
	get_viewport().push_input(e, true)


func _finger(from: Vector2, to: Vector2, before: float, after := 0.05) -> void:
	_event(from, true)
	await demo.wait(before)
	for i in 12:
		if from != to:
			_event(from.lerp(to, (i + 1) / 12.0), null)
			await get_tree().process_frame
	await demo.wait(after)
	_event(to, false)
	await demo.wait(0.5)


func dedo() -> void:
	var eng: MatchEngine = game.engine
	await until(game.Phase.DRAW)
	_event(game.b_ready.get_global_rect().get_center(), true)
	_event(game.b_ready.get_global_rect().get_center(), false)
	while not (mesa.locked and game.phase == game.Phase.STRATEGY):
		await get_tree().process_frame
	need(mesa.locked, "sem anuncio")
	var ready: bool = eng.state.players[0].ready
	_event(game.b_ready.get_global_rect().get_center(), true)
	_event(game.b_ready.get_global_rect().get_center(), false)
	need(eng.state.players[0].ready == ready, "o Pronto passou por baixo do anuncio")
	await free_now()
	Demo.refill(game, [2, 6, 9, 3])
	await demo.wait(0.6)
	await free_now()
	await _finger(in_hand(6), demo._slot_point(0) - game.lift(), 0.05)
	await free_now()
	need(not eng.state.players[0].field[0].is_empty(), "arrastar")
	await _finger(in_hand(9), in_hand(9), 0.05)
	await _finger(demo._slot_point(1), demo._slot_point(1), 0.05)
	await free_now()
	need(not eng.state.players[0].field[1].is_empty(), "tocar")
	while eng.state.players[1].ready == false:  # ele joga ate ficar pronto
		await get_tree().process_frame
	await demo.wait(1.2)
	await free_now()
	_event(at(0, 1), true)
	await demo.wait(1.0)
	need(mesa.reader.held == game.field[0][1] and mesa.reader._notes.size() > 0, "segurar nao abriu a carta")
	_event(at(0, 1), false)
	await demo.wait(0.6)
	need(game.field[0][1].concealed and mesa.reader.held == null, "a carta nao voltou")
	await _finger(at(0, 1), at(0, 1), 0.05)
	need(game.b_back.visible, "o toque nao abriu os botoes")
	await _finger(Vector2(1000, 600), Vector2(1000, 600), 0.05)
	if int(demo.args.get("opcao", 1)) == 3:
		await _finger(Vector2(620, 1130), Vector2(620, 1330), 0.05)
		need(mesa.leaning, "puxar nao aproximou")
		await _finger(Vector2(620, 1300), Vector2(620, 1100), 0.05)
		need(not mesa.leaning, "empurrar nao voltou")
	if int(demo.args.get("opcao", 1)) == 4:
		for open: bool in [true, false]:
			_event(mesa.eye.get_global_rect().get_center(), true)
			_event(mesa.eye.get_global_rect().get_center(), false)
			await demo.wait(0.6)
			need(mesa.leaning == open, "o olho nao respondeu")
		need(game.rig.goal.is_equal_approx(game._view_xf()), "a camera nao voltou")
	if int(demo.args.get("opcao", 1)) == 2:
		var p: Vector2 = game.rig.unproject_position(Vector3(0.9, 0, 2.5))
		_event(p, true)
		await demo.wait(0.7)
		need(mesa._peek and not game.field[0][0].concealed, "segurar a beirada nao levantou")
		_event(p, false)
		await demo.wait(0.6)
		need(not mesa._peek and game.field[0][0].concealed, "as cartas nao desceram")
	_event(game.b_ready.get_global_rect().get_center(), true)
	_event(game.b_ready.get_global_rect().get_center(), false)
	await until(game.Phase.PICK)
	_event(at(0, 0), true)
	await demo.wait(0.9)
	_event(at(0, 0), false)
	await demo.wait(0.5)
	need(eng.state.selection[0] == -1 and game.phase == game.Phase.PICK, "segurar escolheu a carta no Combate")
	await _finger(at(0, 0), at(0, 0), 0.05)
	need(game.phase != game.Phase.PICK or eng.state.combats > 0, "tocar nao escolheu")


# ------------------------------------------------------------------ a maratona

func maratona() -> void:
	_poke()
	_watch()
	await demo.maratona()


## Toques longos e gestos em qualquer hora, por baixo da partida.
func _poke() -> void:
	while true:
		await demo.wait(randf_range(0.5, 2.5))
		if game.pointer_down or not mesa.may_read():
			continue
		var p := Vector2(randf_range(150, 930), randf_range(850, 1400))
		if game._hand_at(p) != null or game.numeral.touches(p):
			continue
		mesa.press(p)
		if mesa._pending:
			for i in 6:
				await demo.wait(0.06)
				if mesa._pending and randf() < 0.3:
					p.y += randf_range(-60, 60)
					mesa.drag(p)
			if mesa._pending:
				if not mesa._taken and not mesa.reader.used:
					mesa._taken = true  # so o gesto: quem escolhe e a propria maratona
				mesa.release(p)
		else:
			game.release(p)


func _watch() -> void:
	var turns := 0
	var wrong := 0
	while true:
		await get_tree().process_frame
		if mesa._calm > 0.4 and not mesa._back and mesa._queue.is_empty():
			var st: MatchState = game.engine.state
			if mesa.deck_count != st.deck.size() or mesa.grave_count != st.discard.size():
				wrong += 1
				if wrong < 4:
					continue  # a jogada deste quadro ainda nao comecou a ser mostrada
				push_error("contas: %d/%d e %d/%d" % [mesa.deck_count, st.deck.size(), mesa.grave_count, st.discard.size()])
			else:
				wrong = 0
		if game.turn != turns:
			turns = game.turn
			print("MESA turno %d voltaram %d correcoes %d anuncios %d" % [turns, mesa.returned, mesa.fixes, mesa.announced.size()])
