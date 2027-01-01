extends Node
## A tela do Coringa: por na Zona Monstro, usar e contar os usos. demo=coringa usos=0|1|2 modo=:
##   fluxo      dois toques o poem na zona e tres toques usam a Ilusao Arcana
##   arrasta    o mesmo, arrastando ele da mao
##   combate    usado no Combate, enquanto o jogo espera
##   usos       os tres usos e a saida para o Cemiterio (de=0 voce; de=1 o oponente, com foe=mago)
##   oponente   ele poe e usa, com foe=mago ou rival=1 (Besta), 2 (Anjo) ou 3 (Mosqueteiro); vezes=3 no Anjo, luta=1 usa no Combate
##   numeral    a Magia Numeral de quem usa (de=0 voce, de=1 ele) leva o Coringa do outro; gastos=0..3
##   bordas     toques fora de hora, desistencias e recusas (sem janela)

var demo: Demo
var game: Node3D
var state: MatchState
var _bad := 0


func run(d: Demo) -> void:
	demo = d
	game = d.game
	state = game.engine.state
	await call(d.args.get("modo", "fluxo"))
	var left: bool = game._held.is_empty() and game._raised.is_empty() and game._spell == null and game._flying == 0
	need(left, "sobrou carta presa")
	demo.mark("fim")
	print("CONFERE" if _bad == 0 else "FALHOU %d" % _bad)
	await demo.wait(0.4)
	get_tree().quit()


func need(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		push_error(what)


func zone() -> Vector2:
	return game.rig.unproject_position(Arena.monster_pos(0))


func slot(side: int, s: int) -> Vector2:
	return game.rig.unproject_position(Arena.slot_pos(side, s))


func quiet() -> void:
	while game._spell != null or game._flying > 0 or not game._held.is_empty():
		await get_tree().process_frame


func table() -> void:
	Demo.refill(game, [2, 6, 54, 7, 1, 9, 4])
	Demo.rig(game.engine, 1, [5, 11, 2, 9, 3])
	while game.foe_hand.size() > 5:
		game.foe_hand.pop_back().queue_free()
	demo._seat(8, 1, 1, true)
	demo._seat(5, 1, 0, false)
	demo._seat(3, 0, 0, false)
	demo._seat(4, 0, 1, true)
	demo._seat(2, 0, 2, false)
	game._sync()


func place() -> void:
	await demo._tap(demo._hand_point(54))
	await demo.wait(0.45)
	await demo._tap(demo._hand_point(54))
	await quiet()
	need(state.players[0].monster != null and game.monsters[0] != null, "o Coringa nao foi para a zona")
	need(game.monsters[0].global_position.distance_to(Arena.monster_pos(0)) < 0.01, "o Coringa parou fora da zona")


func use(from: Array, s: int, worth: int) -> void:
	var before: int = state.players[0].monster.monster_uses
	await demo._tap(zone())
	await demo.wait(0.55)
	await demo._tap(slot(from[0], from[1]))
	await demo.wait(0.55)
	await demo._tap(slot(0, s))
	need(game._spell != null, "a Ilusao nao comecou")
	await quiet()
	need(state.players[0].field[s].main.value() == worth and state.players[0].monster.monster_uses == before + 1, "a Ilusao deu errado")
	need(game.uses[game.monsters[0]].shown == before + 1, "os usos na tela nao batem")
	await demo.wait(0.4)
	need(absf(game.uses[game.monsters[0]]._grown - 1.0) < 0.01, "a figura voltou com ele na zona")
	need(absf(game.field[from[0]][from[1]].global_position.y - Arena.CARD_Y) < 0.01, "a copiada ficou fora do slot")


func fluxo() -> void:
	table()
	await demo.wait(0.8)
	demo.mark("poe")
	await place()
	await demo.wait(0.7)
	demo.mark("usa")
	await use([1, 1], 1, 9)
	await demo.wait(1.2)


func arrasta() -> void:
	table()
	await demo.wait(0.8)
	demo.mark("poe")
	await demo._glide(demo._hand_point(54), 0.35)
	game.press(demo.finger.position)
	await demo._glide(zone() - game.lift() + Vector2(-20, 20), 0.60)
	await demo.wait(0.25)
	demo._let_go()
	await quiet()
	need(state.players[0].monster != null, "o Coringa nao foi para a zona")
	await demo.wait(1.0)


func combate() -> void:
	table()
	await demo.wait(0.5)
	await place()
	game.script_ranks["picks"] = [1, 0, 2]
	await demo._to_combat(0)
	await demo._until_pick()
	demo.mark("usa")
	await demo.wait(0.7)
	await use([1, 1], 0, 9)
	await demo._until_pick()
	await demo.wait(0.7)
	demo.mark("luta")
	await demo._tap(slot(0, 0))
	await demo.wait(4.0)


func usos() -> void:
	if demo.args.get("de", "0") == "1":
		await usos_dele()
		return
	table()
	await demo.wait(0.5)
	await place()
	await demo.wait(0.5)
	for i in 3:  # tres turnos emendados
		demo.mark("uso%d" % (i + 1))
		state.players[0].monster.monster_used = false
		await use([1, 1], [1, 0, 2][i], 9)
		await demo.wait(0.6)
	demo.mark("sai")
	state.discard.append_array(game.engine._release_monster(0))
	await game.clear_table()
	need(game.monsters[0] == null and game.uses.keys().all(func(c: Variant) -> bool: return not is_instance_valid(c) or c in game.hand), "o Coringa gasto continuou na zona")
	await demo.wait(0.8)


func usos_dele() -> void:
	Demo.refill(game, [2, 6, 11, 7, 1, 9, 4])
	Demo.rig(game.engine, 1, [5, 54, 2, 9, 3])
	while game.foe_hand.size() > 5:
		game.foe_hand.pop_back().queue_free()
	demo._seat(8, 0, 1, true)
	demo._seat(5, 0, 0, false)
	demo._seat(3, 1, 0, false)
	demo._seat(4, 1, 1, true)
	demo._seat(2, 1, 2, false)
	game._sync()
	await demo.wait(0.5)
	demo.mark("poe")
	var joker: CardData = state.players[1].hand.filter(func(c: CardData) -> bool: return c.is_joker())[0]
	await game.foe_places({"type": "place_monster", "player": 1, "card": joker.id})
	await demo.wait(0.5)
	for i in 3:
		demo.mark("uso%d" % (i + 1))
		joker.monster_used = false
		await game.foe_mimics({"type": "monster", "player": 1, "slot": [1, 0, 2][i], "source_player": 0, "source_slot": 1})
		await quiet()
		need(game.uses[game.monsters[1]].shown == i + 1, "os usos na tela nao batem")
		await demo.wait(0.6)
	demo.mark("sai")
	state.discard.append_array(game.engine._release_monster(1))
	await game.clear_table()
	need(game.monsters[1] == null and game.uses.keys().all(func(c: Variant) -> bool: return not is_instance_valid(c) or c in game.hand), "o Coringa gasto continuou na zona")
	await demo.wait(0.8)


## Pelo caminho das jogadas dele: poe, usa e fica pronto.
func oponente() -> void:
	Demo.refill(game, [2, 6, 11, 7, 1, 9, 4])
	Demo.rig(game.engine, 1, [5, 54, 11, 9, 3])
	while game.foe_hand.size() > 5:
		game.foe_hand.pop_back().queue_free()
	demo._seat(8, 0, 0, true)
	demo._seat(3, 0, 1, false)
	for s in 3:
		demo._seat([3, 6, 4][s], 1, s, false)
	if demo.args.has("reforco"):
		demo._seat(2, 1, 1, false, true)
	game._sync()
	await demo.wait(0.3)
	demo.mark("poe")
	var ps := state.players[1]
	var joker: CardData = ps.hand.filter(func(c: CardData) -> bool: return c.is_joker())[0]
	var fights: bool = demo.args.has("luta")
	var times := int(demo.args.get("vezes", "1"))
	var spent := [0]
	var act := func() -> Dictionary:
		if ps.monster == null:
			return {"type": "place_monster", "player": 1, "card": joker.id}
		if spent[0] < times and (not fights or state.phase == MatchState.Phase.COMBAT):
			for option in game.engine.rules_of(1).monster_options(game.engine, 1):
				var go: Dictionary = option.merged({"type": "monster", "player": 1})
				if option.get("slot", 1) != 0 and game.engine.check(go) == "" or spent[0] > 0 and game.engine.check(go) == "":
					spent[0] += 1
					return go
		return {"type": "ready", "player": 1, "value": true} if state.phase == MatchState.Phase.STRATEGY else {"type": "select", "player": 1, "slot": 1}
	game.script_ranks["decide"] = act
	game.script_ranks.erase("picks")
	game._opponent()
	if fights:
		while game.monsters[1] == null or game._flying > 0:
			await get_tree().process_frame
		await demo.wait(0.4)
		while not state.players[1].ready:
			await get_tree().process_frame
		await demo._push(game.b_ready)
	while spent[0] < times or game._spell != null or ps.monster.monster_uses < times:
		if game.phase == game.Phase.PICK:  # se a vez e sua, a luta espera por voce
			game.picked = 0
		await get_tree().process_frame
	await quiet()
	await demo.wait(0.6)
	need(game.uses[game.monsters[1]].shown == times, "os usos na tela nao batem: %d" % game.uses[game.monsters[1]].shown)
	need(game.monsters[1].is_in_group("field") and game.monsters[1].global_position.distance_to(Arena.monster_pos(1)) < 0.01, "o Coringa dele nao voltou para a zona")
	for s in 3:
		var c: Card = game.field[1][s]
		need(c == null and fights or c.visible and c.is_in_group("field") and c.global_position.distance_to(game.slot_xf(1, s, false, true).origin) < 0.02, "a carta %d dele ficou fora do lugar" % s)
	await demo.wait(1.2)


func numeral() -> void:
	var from := int(demo.args.get("de", "0"))
	var foe := 1 - from
	var gone := int(demo.args.get("gastos", "1"))
	var value: int = game.engine.rules_of(from).numeral_value - 1
	var full: Array[int] = [value, value, value, 9, 1, 4]
	for ps: PlayerState in state.players:  # as quatro iguais voltam ao baralho antes de montar as maos
		state.deck.append_array(ps.hand)
		ps.hand.clear()
	Demo.refill(game, full if from == 0 else [1, 6, 11, 4])
	Demo.rig(game.engine, 1, full if from == 1 else [2, 4, 9, 3])
	while game.foe_hand.size() > state.players[1].hand.size():
		game.foe_hand.pop_back().queue_free()
	for s in 3:
		demo._seat([4, 0, 6][s] + 1, foe, s, s == 1)
	var data: CardData = state.deck.filter(func(c: CardData) -> bool: return c.is_joker())[0]
	state.deck.erase(data)
	data.monster_uses = gone
	state.players[foe].monster = data
	var joker := Card.new().setup(54, 0, foe)
	joker.id = data.id
	game.add_child(joker)
	joker.spot = Arena.monster_pos(foe)
	joker.global_transform = game.monster_home(foe)
	joker.lie_down(joker.spot.y)
	game.monsters[foe] = joker
	game._count(joker)
	game._sync()
	await demo.wait(1.0)
	demo.mark("magia")
	if from == 0:
		await demo.wait(0.6)
		game.numeral_by_hand()
	else:
		game.foe_numeral()
	while not game.numeral.busy:
		await get_tree().process_frame
	while game.numeral.busy:
		await get_tree().process_frame
	demo.mark("volta")
	need(game.monsters[foe] == null and state.players[foe].monster == null, "o Coringa ficou na zona")
	await demo.wait(0.3)
	var row: Array = game.hand if foe == 0 else game.foe_hand
	var back: bool = gone < 3 and state.players[from].character != "besta"
	need(joker in row if back else joker in game.grave and state.discard.has(data), "o Coringa foi para o lugar errado")
	if back:
		need(data.monster_uses == 0 and game.uses[joker].shown == 0, "o Coringa voltou sem os usos cheios")
	while game.phase != game.Phase.STRATEGY and game.phase != game.Phase.DRAW:
		await get_tree().process_frame
	await quiet()
	await demo.wait(1.0)
	need(row.size() == state.players[foe].hand.size(), "a mao na tela nao bate com as regras: %d e %d" % [row.size(), state.players[foe].hand.size()])
	if back:
		need(game.uses[joker]._parts.size() == [1, 3, 4][game.uses[joker].kind], "a contagem na tela nao foi refeita")
		if game.uses[joker].kind == Uses.NUMBER:
			need(game.uses[joker]._parts[0].mesh.text == "3", "o numero na tela nao voltou a 3")
		if foe == 0:   # e pode ser posto e usado de novo
			while game.phase != game.Phase.STRATEGY:
				if game.phase == game.Phase.DRAW:
					game.engine.apply({"type": "ready", "player": 1, "value": true})
					game._on_ready()
				await demo.wait(0.3)
			await quiet()
			await place()
			need(data.monster_uses == 0 and state.players[0].monster == data, "o Coringa nao foi posto de novo")


func bordas() -> void:
	table()
	Demo.refill(game, [2, 54, 54, 7, 11, 9, 4])
	demo._seat(4, 0, 1, true)
	demo._seat(3, 0, 0, false)
	await demo.wait(0.5)
	await demo._tap(demo._hand_point(54))  # levanta e desiste tocando noutra carta
	await demo._tap(demo._hand_point(7))
	need(game.selected != null and game.selected.rank == 7, "a outra carta nao foi escolhida")
	need(state.players[0].monster == null, "o Coringa foi sem o segundo toque")
	await demo._tap(demo._hand_point(7))
	await demo._tap(demo._hand_point(54))  # levanta e toca na zona
	await demo._tap(zone())
	await quiet()
	need(state.players[0].monster != null, "tocar na zona nao o posicionou")
	await demo._tap(demo._hand_point(54))
	need(game.toast.visible and "ocupada" in game.toast.text, "nao avisou que a zona esta ocupada")
	await demo._glide(demo._hand_point(54), 0.1)  # arrastar com a zona ocupada: volta para a mao
	game.press(demo.finger.position)
	await demo._glide(zone(), 0.2)
	demo._let_go()
	await demo.wait(0.3)
	need(game.hand.filter(func(c: Card) -> bool: return c.rank == 54).size() == 1, "o segundo Coringa saiu da mao")
	await demo._tap(zone())  # levanta e devolve
	need(game.summon != null and game._lit.size() == 2, "as copiaveis nao acenderam: %d" % game._lit.size())
	await demo._tap(zone())
	need(game.summon == null, "o Coringa nao desceu")
	await demo.wait(0.4)
	need(game.monsters[0].is_in_group("field"), "o Coringa nao voltou para a mesa")
	await demo._tap(zone())
	await demo._tap(slot(1, 1))
	need(game.mirrored != null and game._lit.size() == 2, "as que recebem nao acenderam: %d" % game._lit.size())
	await demo._tap(slot(1, 1))
	need(game.mirrored == null and game.summon != null, "a escolha nao foi desfeita")
	await demo._tap(slot(1, 1))
	await demo._tap(Vector2(540, 1330))  # longe de tudo: desiste
	await demo.wait(0.3)
	need(game.summon == null and game.mirrored == null and game._lit.is_empty(), "nao desistiu")
	await demo._tap(zone())
	await demo._tap(demo._hand_point(11))  # a Rainha no meio da escolha
	await demo.wait(0.3)
	need(game.summon == null and game.selected != null and game.selected.rank == 11, "a Rainha nao tomou a vez")
	await demo._tap(zone())
	need(game.selected == null and game.summon != null, "o Coringa nao tomou a vez da Rainha")
	await demo._tap(slot(1, 1))
	await demo._tap(slot(0, 0))
	await quiet()
	need(state.players[0].field[0].main.value() == 9, "a Ilusao deu errado")
	await demo._tap(zone())
	need(game.summon == null and "uma vez" in game.toast.text, "nao avisou que ja foi usado")
	await demo.wait(0.3)
