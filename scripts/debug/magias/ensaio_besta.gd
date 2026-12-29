extends Node
## A Troca Predatória (Q da Besta) com a partida andando, e a conferência da mesa no fim.
## demo=fera qual=q efeito=0|1|2 (Pele, Emboscada, Briga) de=0|1 slot=0..2 dono=eu|outro oculta=1 vale=9 nova=5
## modo=reage (o outro anula), modo=ia (ela escolhe o alvo e a numeral sozinha, e o turno segue)

func run(demo: Demo) -> void:
	var game: Node3D = demo.game
	var a := demo.args
	var de := int(a.get("de", "1"))
	var slot := int(a.get("slot", "1"))
	var dono := de if a.get("dono", "outro") == "eu" else 1 - de
	var oculta := a.has("oculta") and dono == de  # a do oponente precisa estar revelada
	var velha := int(a.get("vale", "9"))
	var nova := int(a.get("nova", "5"))
	var modo: String = a.get("modo", "")
	var state: MatchState = game.engine.state
	if de == 0:
		state.players[0].character = "besta"
	game.gear[game.role(de)][3] = int(a.get("efeito", "0"))
	Demo.refill(game, [2, 11, 6, 9, 3] if de == 0 else [2, 6, 9, 3, 11])
	Demo.rig(game.engine, 1, [7, 11, 2, 5, 3] if de == 1 else [7, 2, 5, 3, 11])
	for i in 5:
		demo._to_grave([1, 12, 6, 0, nova - 1][i], i % 2)
	for lado in 2:
		for s in 3:
			if lado == dono and s == slot:
				demo._seat(velha - 1, lado, s, not oculta)
			else:
				demo._seat([5, 3, 6][s] if lado == 0 else [6, 4, 2][s], lado, s, false)
	if a.has("reforco"):
		demo._seat(4, dono, slot, true, true)
	while game.foe_hand.size() > state.players[1].hand.size():
		game.foe_hand.pop_back().free()
	game._sync()
	if modo == "reage":
		game.engine.config.reactions = 1
		if de == 1:
			demo._counter_soon()
		else:
			game.script_ranks["react"] = true
	await demo.wait(0.6)
	demo.mark("magia")
	var queen: CardData = state.players[de].hand.filter(func(c: CardData) -> bool: return c.rank == CardData.QUEEN)[0]
	var top: CardData = state.discard[-1]
	var prey: Card = game.field[dono][slot]
	var antes := state.discard.size()
	var action := {"type": "magic", "player": de, "card": queen.id, "target_player": dono, "slot": slot, "numeral": top.id}
	if modo == "ia":
		action = game.ai._predatory_exchange()
		if action.is_empty():
			push_error("a IA nao quis trocar")
			get_tree().quit(1)
			return
		action.player = 1
		dono = int(action.target_player)
		slot = int(action.slot)
		prey = game.field[dono][slot]
		top = state.discard.filter(func(c: CardData) -> bool: return c.id == int(action.numeral))[0]
	if de == 1:
		var once := [action]
		game.script_ranks["decide"] = func() -> Dictionary: return once.pop_back() if not once.is_empty() else {"type": "ready"}
		game.script_ranks.erase("hold")
		game._opponent()
		while state.pending.is_empty() and game._spell == null:
			await get_tree().process_frame
		while game._spell != null or game._flying > 0:
			await get_tree().process_frame
		demo.mark("fim")
	else:
		await game._trade(action, game.hand.filter(func(c: Card) -> bool: return c.rank == 11)[0])
		demo.mark("fim")
	await demo.wait(0.5)
	demo.check()
	var main: CardData = state.players[dono].field[slot].main
	var feita := modo != "reage"
	var fresh: Card = game.field[dono][slot]
	if feita:
		if main.id != top.id or main.revealed or fresh == prey or not fresh.concealed or fresh.revealed or fresh.side != dono or not fresh.visible or fresh.id != top.id:
			push_error("a nova carta do slot esta errada")
		if state.discard.size() != antes + 1 or game.grave[-1] != prey or (game.grave[-2].label != queen.label() if de == 1 else game.grave[-2].id != queen.id) or prey.concealed or not prey.visible or not game.grave[-2].visible or state.discard[-1].label() != prey.label:
			push_error("a ordem do Cemiterio esta errada")
	elif fresh != prey or main.id == top.id or state.discard.size() != antes + 2:
		push_error("a troca anulada mexeu na mesa: %s" % [[fresh == prey, main.id, top.id, antes, state.discard.size()]])
	if fresh.global_transform.origin.distance_to(Arena.slot_pos(dono, slot)) > 0.02 or fresh.body.scale.distance_to(Vector3.ONE) > 0.02 or fresh.bend() != 0.0:
		push_error("a carta ficou torta ou fora do slot")
	if game.grave.size() != state.discard.size():
		push_error("o Cemiterio nao bate: %d na tela, %d nas regras" % [game.grave.size(), state.discard.size()])
	for i in game.grave.size():
		if absf(game.grave[i].global_position.y - game.tabletop.grave_y(i)) > 0.002:
			push_error("a carta %d do monte esta fora de altura" % i)
	if not game._held.is_empty() or game._spell != null:
		push_error("sobrou carta presa ou magia ativa")
	print("CONFERE")
	get_tree().quit()
