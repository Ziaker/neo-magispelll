extends "res://scripts/debug/magias/ensaio_erros.gd"
## As magias da Besta, do Anjo e do Mosqueteiro do seu lado, com o dedo na tela, do toque ate o turno seguinte.
## demo=toque voce=1 (Besta), 2 (Anjo) ou 3 (Mosqueteiro), rival= outro deles, qual= e modo=:
##   qual=monstro   modo=toque, reforco (Besta), vazio (Anjo: slot vazio), repete (Anjo: os 3 usos), combate, desiste, nada (Besta: sem carta)
##   qual=q         o Q do Anjo: modo=toque (mao), magia (tranca), campo, arrasta, arrasta_campo, desiste, nada, anulada
##   qual=j         o J do Mosqueteiro: modo=toque, arrasta, recarga (sai da mao dele), devolve (os dois reforcos), desiste, nada, anulada
##   qual=k         o K do Mosqueteiro: modo=toque, reforco, arrasta, desiste, nada, anulada, cedo (na Estrategia)
##   qual=numeral   a Magia Numeral, pelo botao
##   qual=largura   o Valete do Mosqueteiro levantado nao tapa a carta vizinha
##   qual=dele      o oponente usa a magia dele contra voce: modo=j (Mosqueteiro), q ou k; rival= diz quem
##   qual=espera    as magias que ainda esperam resposta do criador: o toque so avisa

const FAR := Vector2(540, 1330)  ## longe de tudo

var mode := ""
var who := ""
var toasts: Array[String] = []


func run(d: Demo) -> void:
	mode = d.args.get("modo", "toque")
	who = d.game.engine.state.players[0].character
	d.get_tree().process_frame.connect(func() -> void:
		if d.game.toast.visible and (toasts.is_empty() or toasts[-1] != d.game.toast.text):
			toasts.append(d.game.toast.text))
	if mode == "anulada":
		d.game.engine.config.reactions = 1
		d.game.script_ranks["react"] = true
	await super.run(d)


func lay(mine: Array, his: Array) -> void:
	Demo.rig(game.engine, 1, [])  # as dele voltam ao baralho antes, para nao faltar carta para a sua mao
	Demo.refill(game, mine)
	Demo.rig(game.engine, 1, his)
	while game.foe_hand.size() > his.size():
		game.foe_hand.pop_back().queue_free()
	game.script_ranks["picks"] = [1, 0, 2]


func zone() -> Vector2:
	return game.rig.unproject_position(Arena.monster_pos(0))


func at(c: Card) -> Vector2:
	return game.rig.unproject_position(c.global_position)


func mine(rank: int) -> Card:
	return game.hand.filter(func(c: Card) -> bool: return c.rank == rank)[0]


func mine_has(rank: int) -> bool:
	return game.hand.any(func(c: Card) -> bool: return c.rank == rank)


func tap_hand(rank: int) -> void:
	await demo._tap(demo._hand_point(rank))
	await demo.wait(0.45)


## Arrasta a magia: a carta anda acima do dedo, e quem aponta e o dedo ou ela.
func pull(rank: int, to: Card) -> void:
	await demo._glide(demo._hand_point(rank), 0.35)
	game.press(demo.finger.position)
	await demo._glide(demo.finger.position + Vector2(0, -260), 0.25)  # o leque dele se abre
	await demo.wait(0.3)
	await demo._glide(at(to) + (Vector2(0, 90) if to in game.hand else Vector2.ZERO), 0.45)
	await demo.wait(0.25)
	need(game._model == to, "a carta debaixo do dedo nao e o alvo")
	demo._let_go()


func said(what: String) -> void:
	need(toasts.any(func(t: String) -> bool: return what in t), "nao avisou \"%s\": %s" % [what, toasts])


func clear(what: String) -> void:
	need(game.selected == null and game.summon == null and game._lit.is_empty() and game._spots.is_empty(), "sobrou escolha aberta: " + what)
	need(get_tree().get_nodes_in_group("cards").all(func(c: Card) -> bool:
		var glow: Variant = c._mats[0].get_shader_parameter("glow")
		return glow == null or glow < 0.02), "sobrou carta acesa: " + what)


func lit(n: int) -> void:
	need(game._lit.size() + game._spots.size() == n, "acesas: %d, e deviam ser %d" % [game._lit.size() + game._spots.size(), n])


## O que as regras aceitam: a tela nunca acende outra coisa.
func legal(type: String, card := -1) -> Array:
	return game.engine.legal_actions(0).filter(func(a: Dictionary) -> bool: return a.type == type and (card < 0 or int(a.card) == card))


func done(spell: String) -> void:
	await until("a magia nao comecou", func() -> bool: return game._spell != null)
	demo.mark("magia")
	await until("a magia nao terminou", quiet)
	demo.mark("acaba")
	need(game.engine.events.any(func(e: Dictionary) -> bool: return e.type in ["magic_cast", "monster_activated", "numeral_cast"] and int(e.player) == 0 and e.name == spell), "as regras nao receberam " + spell)
	demo.check()
	clear("depois da magia")
	await demo.wait(0.6)


## O jogo segue: uma carta ainda vai para a mesa, os dois ficam prontos e o turno acaba.
func go_on(rank: int, s: int) -> void:
	if rank >= 0:
		await demo._flick(rank, s, 1900.0)
		await until("a carta nao pousou", quiet)
		need(state.players[0].field[s].main != null, "a carta nao foi para o slot depois da magia")
	await demo._to_combat(0)
	await to_pick()
	await fight_on()
	need(game.turn == state.turn and quiet(), "a tela nao acompanhou as regras")
	demo.check()


func placed() -> void:
	game._place_joker(mine(54))
	await until("o Coringa nao chegou a zona", quiet)
	await demo.wait(0.3)


# ---------------------------------------------------------------- Monstro

func monstro() -> void:
	lay([2, 6, 54, 7, 1, 4], [5, 11, 2, 9, 3])
	demo._seat(8, 1, 1, true)
	demo._seat(5, 1, 0, false)
	if mode != "nada":
		demo._seat(3, 0, 0, false)
		demo._seat(5, 0, 1, true)
		demo._seat(1, 0, 1, false, true)
	game._sync()
	await placed()
	if mode == "combate":
		await demo._to_combat(0)
		await to_pick()
	demo.mark("toca")
	var joker: CardData = state.players[0].monster
	await demo._tap(zone())
	if who == "mosqueteiro":
		await done("Recarga Rápida")
		need(state.players[0].redirect_discard, "a Recarga nao armou")
	else:
		await demo.wait(0.5)
		lit(legal("monster").size())
		if mode == "nada":
			said("Nada para dobrar agora")
			await demo._tap(zone())
		elif mode == "desiste":
			await demo._tap(zone())  # nele mesmo
			await demo.wait(0.4)
			clear("tocou de novo no Coringa")
			await demo._tap(zone())
			await demo.wait(0.3)
			await demo._tap(FAR)
			await demo.wait(0.4)
			clear("tocou longe")
			await demo._tap(zone())
			await demo.wait(0.3)
			await demo._tap(slot_of(1, 1))  # uma carta que nao vale
			await demo.wait(0.4)
			clear("tocou numa carta dele")
			await demo._tap(zone())
			await tap_hand(6)  # outra carta da mao toma a vez
			need(game.summon == null and game.selected == mine(6), "a carta da mao nao tomou a vez")
			await tap_hand(6)
			clear("no fim")
			need(joker.monster_uses == 0 and game.monsters[0].is_in_group("field"), "gastou um uso sem usar")
		else:
			await call("_use_" + who)
	need(who == "anjo" or mode in ["desiste", "nada"] or joker.monster_uses == 1, "usos nas regras: %d" % joker.monster_uses)
	if who != "anjo" and not mode in ["desiste", "nada"]:
		toasts.clear()
		await demo._tap(zone())
		await demo.wait(0.2)
		said("só uma vez por turno")
		clear("segundo uso")
	if mode == "combate":
		await fight_on()
		demo.check()
	else:
		await go_on(6 if mode != "nada" else 7, 2)


func slot_of(side: int, s: int) -> Vector2:
	return game.rig.unproject_position(Arena.slot_pos(side, s))


func _use_besta() -> void:
	var over := mode == "reforco"
	var c: Card = game.extra[0][1] if over else game.field[0][1]
	var data: CardData = state.players[0].field[1].horizontals[0] if over else state.players[0].field[1].main
	var before := data.combat_value()
	await demo._tap(game.rig.unproject_position(c.global_transform * (Vector3.ZERO if over else Vector3(0, 0.45, 0))))
	await done("Fúria Selvagem")
	need(data.combat_value() == before * 2, "o valor nao dobrou na carta tocada")


func _use_anjo() -> void:
	var slots: Array = [2] if mode == "vazio" else [1, 2, 0] if mode == "repete" else [1]
	for i in slots.size():
		if i > 0:
			await demo._tap(zone())
			await demo.wait(0.5)
			lit(3 - i)  # o que ja esta protegido nao se acende
			var had := state.players[0].protected_slots.duplicate()
			await demo._tap(slot_of(0, slots[i - 1]))  # e tocar nele desiste
			await demo.wait(0.4)
			clear("slot ja protegido")
			need(state.players[0].protected_slots == had, "protegeu de novo")
			await demo._tap(zone())
			await demo.wait(0.4)
		await demo._tap(slot_of(0, slots[i]))
		await done("Proteção Divina")
		need(state.players[0].protected_slots.has(slots[i]) and state.players[0].monster.monster_uses == i + 1, "o slot nao ficou protegido")
	if mode == "repete":
		toasts.clear()
		await demo._tap(zone())
		await demo.wait(0.2)
		said("já gastou os 3 usos")


# ---------------------------------------------------------------- o Q do Anjo

func q() -> void:
	lay([2, 11, 6, 7, 1, 4], [5, 11, 2, 9, 3] if mode != "magia" else [10, 12, 11])
	demo._seat(8, 1, 1, false)
	demo._seat(5, 1, 0, true)
	demo._seat(3, 0, 0, false)
	if mode == "nada":
		for i in 5:
			demo._expose(i)
		state.players[1].field[1].main.revealed = true
		game.field[1][1].revealed = true
		game.field[1][1].conceal(false)
	game._sync()
	await demo.wait(0.5)
	var queen := mine(11)
	var seen := func() -> int: return (state.players[1].hand + [state.players[1].field[1].main]).filter(func(c: CardData) -> bool: return c.revealed).size()
	demo.mark("toca")
	if mode.begins_with("arrasta"):
		await pull(11, game.field[1][1] if mode == "arrasta_campo" else game.foe_hand[2])
	else:
		await tap_hand(11)
		lit(legal("magic", queen.id).size())
		if mode == "nada":
			said("Nada para revelar agora")
			await tap_hand(11)
		elif mode == "desiste":
			await tap_hand(11)
			clear("tocou de novo na Rainha")
			await tap_hand(11)
			await demo._tap(FAR)
			await demo.wait(0.4)
			clear("tocou longe")
			await tap_hand(11)
			await demo._tap(slot_of(1, 0))  # ja revelada: nao vale
			await demo.wait(0.4)
			clear("tocou numa revelada")
			need(queen in game.hand, "tocar numa carta que nao vale usou a magia")
			await tap_hand(11)
			await tap_hand(4)
			need(game.selected == mine(4) and game._lit.is_empty(), "a outra carta nao tomou a vez")
			await tap_hand(4)
			await demo._glide(demo._hand_point(11), 0.3)  # arrasta e solta no meio do caminho
			game.press(demo.finger.position)
			await demo._glide(Vector2(960, 1400), 0.4)
			demo._let_go()
			await demo.wait(0.4)
			clear("soltou no vazio")
			need(queen in game.hand and seen.call() == 0, "a magia saiu sozinha")
		else:
			await demo._tap(slot_of(1, 1) if mode == "campo" else at(game.foe_hand[1]))
	if not mode in ["desiste", "nada"]:
		await done("Visão Celestial")
		need(seen.call() == (0 if mode == "anulada" else 1), "reveladas nas regras: %d" % seen.call())
		need(not queen in game.hand, "a Rainha ficou na mao")
		need(game.foe_hand.filter(func(c: Card) -> bool: return c.revealed).size() == (1 if mode in ["toque", "magia", "arrasta"] else 0), "a carta da mao dele nao se abriu na tela")
		if mode == "magia":
			need(state.players[1].hand.any(func(c: CardData) -> bool: return c.locked), "a magia dele nao ficou trancada")
	await go_on(6, 1)


# ---------------------------------------------------------------- o J do Mosqueteiro

func j() -> void:
	lay([10] if mode == "nada" else [2, 10, 6, 7, 1, 4, 54], [5, 11, 2, 9, 3, 10])
	demo._seat(8, 1, 1, false)
	demo._seat(3, 0, 0, false)
	demo._seat(5, 0, 1, false)
	game._sync()
	if mode == "recarga":
		await placed()
		await demo._tap(zone())
		await done("Recarga Rápida")
	else:
		await demo.wait(0.5)
	var jack := mine(10)
	var had := [state.players[0].hand.size(), state.players[1].hand.size()]
	demo.mark("toca")
	if mode == "arrasta":
		await pull(10, mine(7))
	else:
		await tap_hand(10)
		lit(legal("magic", jack.id).size())
		need(game._lit.keys().all(func(c: Card) -> bool: return c in (game.foe_hand if mode == "recarga" else game.hand)), "acendeu a mao errada")
		if mode == "nada":
			said("Nada para descartar agora")
			await tap_hand(10)
			clear("no fim")
		elif mode == "desiste":
			await tap_hand(10)
			clear("tocou de novo no Valete")
			await tap_hand(10)
			await demo._tap(FAR)
			await demo.wait(0.4)
			clear("tocou longe")
			await demo._glide(demo._hand_point(10), 0.3)
			game.press(demo.finger.position)
			await demo._glide(Vector2(540, 1000), 0.4)
			demo._let_go()
			await demo.wait(0.4)
			clear("soltou no vazio")
			need(state.players[0].hand.size() == had[0], "a magia saiu sozinha")
		else:
			await demo._tap(at(game.foe_hand[3]) if mode == "recarga" else demo._hand_point(7))
	if not mode in ["desiste", "nada"]:
		await done("Tiro de Cobertura")
		var gone: Array = [had[0] - state.players[0].hand.size(), had[1] - state.players[1].hand.size()]
		need(gone == ([1, 1] if mode in ["recarga", "anulada"] else [2, 0]), "cartas que sairam das maos: %s" % [gone])
		need(game.engine.max_horizontals(0) == (1 if mode == "anulada" else 2), "o reforco extra nao bate")
		if mode != "anulada":  # os dois reforcos entram, e o terceiro e recusado
			for pair: Array in [[1, 1 if mode == "devolve" else 0], [2, 1]]:
				await demo._flick(pair[0], pair[1], 1900.0)
				await until("o reforco nao pousou", quiet)
			need(state.players[0].horizontal_count() == 2, "os dois reforcos nao entraram")
			toasts.clear()
			await demo._flick(4, 0, 0.0)
			await demo.wait(0.3)
			said("Só 2 reforços por turno")
			demo.check()
		if mode == "devolve":  # os dois no mesmo slot: sai o de baixo, volta, e depois o slot inteiro
			for step: Array in [[true, 0, 1], [false, 0, 0]]:
				var c: Card = game.extra[0][1] if step[0] else game.field[0][1]
				await demo._tap(game.rig.unproject_position(c.global_position + Vector3(0, 0, -0.30 if step[0] else -0.45)))
				need(game.chosen_card == c, "o toque nao pegou a carta certa")
				await demo._push(game.b_back)
				await demo.wait(0.5)
				need(c in game.hand and game.pile(0, 1).size() == step[2], "a devolucao deixou %d reforco(s)" % game.pile(0, 1).size())
				demo.check()
			await demo._flick(7 if mine_has(7) else 5, 1, 1900.0)
			await until("a carta nao pousou", quiet)
	await go_on(-1 if mode == "nada" else 6, 2)


# ---------------------------------------------------------------- o K do Mosqueteiro

func k() -> void:
	lay([2, 12, 6, 7, 1, 4], [5, 12, 2, 9, 3])
	if mode != "nada":
		demo._seat(8, 1, 1, false)
		demo._seat(2, 1, 1, false, true)
		demo._seat(5, 1, 0, false)
	demo._seat(3, 0, 0, false)
	demo._seat(5, 0, 1, false)
	state.players[0].spell_discards = [2, 1, 0]
	game._sync()
	await demo.wait(0.5)
	if mode == "cedo":
		await tap_hand(12)
		said("Só no Combate")
		clear("na Estrategia")
		await go_on(6, 2)
		return
	await demo._to_combat(0)
	await to_pick()
	var king := mine(12)
	demo.mark("toca")
	var prey: CardData = null if mode == "nada" else state.players[1].field[1].horizontals[0] if mode == "reforco" else state.players[1].field[1].main
	if mode == "arrasta":
		await pull(12, game.field[1][0])
		prey = state.players[1].field[0].main
	else:
		await tap_hand(12)
		lit(legal("magic", king.id).size())
		if mode == "nada":
			said("Nenhuma carta para acertar")
			await tap_hand(12)
		elif mode == "desiste":
			await tap_hand(12)
			clear("tocou de novo no Rei")
			await tap_hand(12)
			await demo._tap(FAR)
			await demo.wait(0.4)
			clear("tocou longe")
			need(king in game.hand and prey.modifiers.is_empty(), "a magia saiu sozinha")
		else:
			var c: Card = game.extra[1][1] if mode == "reforco" else game.field[1][1]
			await demo._tap(game.rig.unproject_position(c.global_transform * (Vector3.ZERO if mode == "reforco" else Vector3(0, -0.45, 0))))
	if not mode in ["desiste", "nada"]:
		await done("Tiro Certeiro")
		need(prey.combat_value() == prey.value() - (0 if mode == "anulada" else 3), "a carta tocada vale %d nas regras" % prey.combat_value())
	await fight_on()
	demo.check()


# ---------------------------------------------------------------- o resto

func numeral() -> void:
	var v: int = game.engine.rules_of(0).numeral_value - 1
	lay([v, 1, v, 4, v, 7], [6, 11, 9, 3])
	demo._seat(9, 1, 1, false)
	demo._seat(6, 1, 0, false)
	if who == "mosqueteiro":
		state.players[0].spell_discards = [1, 1, 0]
	game._sync()
	await demo.wait(0.8)
	need(game.numeral.on, "o botao nao apareceu")
	var now: int = game.turn
	await demo._tap(game.numeral.hot())
	demo.mark("magia")
	await until("a Magia Numeral nao acabou", func() -> bool: return game.turn != now and game.phase == game.Phase.STRATEGY and quiet())
	demo.mark("acaba")
	need(game.engine.events.any(func(e: Dictionary) -> bool: return e.type == "numeral_cast" and int(e.player) == 0), "as regras nao receberam a Magia Numeral")
	demo.check()
	await demo.wait(0.8)


func espera() -> void:
	var ranks: Array = {"besta": [11, 12], "anjo": [12], "mosqueteiro": [11]}[who]
	lay([2, 6, 7, 1, 4] + ranks, [5, 11, 2, 9, 3])
	demo._seat(8, 1, 1, false)
	demo._seat(3, 0, 0, false)
	game._sync()
	await demo.wait(0.5)
	var had: int = game.hand.size()
	for rank: int in ranks:
		toasts.clear()
		await tap_hand(rank)
		said("Magias ainda não entram")
		clear("magia que espera")
	need(game.hand.size() == had, "a carta saiu da mao")
	await go_on(6, 1)


## Com o Valete levantado, toda carta acesa da mao tem lugar para o dedo, com a mao curta e com a cheia.
func largura() -> void:
	for n: int in [5, 8, 10]:
		game.selected = null
		lay([1, 2, 10, 4, 5, 6, 7, 3, 9, 8].slice(0, n), [5, 11, 2, 9, 3, 10])
		await demo.wait(0.6)
		game.selected = mine(10)
		await demo.wait(0.5)
		var seen := {}
		for y in range(int(game.vs.y) - 420, int(game.vs.y), 20):
			for x in range(0, int(game.vs.x), 4):
				var c: Card = game._hand_at(Vector2(x, y))
				if c != null:
					seen[c.rank] = seen.get(c.rank, 0) + 80
		print("AREA %d: %s" % [n, seen])
		need(game._lit.keys().all(func(c: Card) -> bool: return seen.get(c.rank, 0) > 12000), "uma carta acesa ficou tapada")
	game.selected = null


## A magia dele, pelo mesmo caminho das jogadas da IA, com uma jogada que as regras aceitam.
func dele() -> void:
	if mode == "toque":
		mode = "q"
	var rank: int = {"j": CardData.JACK, "q": CardData.QUEEN, "k": CardData.KING}[mode]
	lay([2, 6, 7, 1, 4], [5, rank - 1, 3, 1])
	demo._seat(8, 1, 1, false)
	demo._seat(3, 0, 0, false)
	demo._seat(5, 0, 1, false)
	demo._to_grave(9, 0)
	game._sync()
	await demo.wait(0.5)
	var fight: bool = game.engine.rules_of(1).magic_phase[rank] == MatchState.Phase.COMBAT
	if fight:
		await demo._to_combat(0)
		await to_pick()
	var able: Array = game.engine.legal_actions(1).filter(func(a: Dictionary) -> bool: return a.type == "magic")
	need(not able.is_empty(), "ele nao tem jogada")
	# a primeira que mira voce; no Q da Besta, um slot dela, porque os seus estao ocultos
	var go: Dictionary = able.filter(func(a: Dictionary) -> bool: return int(a.get("target_player", 1)) == 1)[-1]
	demo.mark("magia")
	match game.engine.state.players[1].character + mode:
		"bestaq": game.foe_trades(go)
		"bestak": game.foe_robs(go)
		"anjoq": game.foe_sees(go)
		"anjok": game.foe_grants(go)
		"mosqueteiroj": game.foe_covers(go)
		"mosqueteiroq": game.foe_bursts(go)
		"mosqueteirok": game.foe_snipes(go)
	await until("a magia dele nao comecou", func() -> bool: return game._spell != null)
	await until("a magia dele nao terminou", quiet)
	demo.mark("acaba")
	demo.check()
	await demo.wait(0.6)
	if fight:
		await fight_on()
	else:
		await go_on(6, 2)
	demo.check()
