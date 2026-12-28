extends Node
## O Roubo Brutal (qual=k) e a Fúria Selvagem (qual=monstro) da Besta no jogo.
## No fim a mesa é conferida com as regras.
## demo=fera qual=k de=0|1 slot=0..2 alvo=0..2 reforco=1 rival=1 (com de=0, rival=2) modo=reage|ia
## demo=fera qual=monstro efeito=0|1 (Cisão, Rugido) de=0|1 slot=0..2 vale=9 oculta=1 deitada=1 (dobra o reforço) coberta=1 (dobra a de baixo) ia=1 (pelo caminho das jogadas dela)

var demo: Demo
var game: Node3D
var A := 1


func run(d: Demo) -> void:
	demo = d
	game = d.game
	var a := d.args
	A = int(a.get("de", "1"))
	var state: MatchState = game.engine.state
	game.phase = game.Phase.BUSY
	game.engine.config.numerals_only = false
	if A == 0:
		state.players[0].character = "besta"
	if a["qual"] == "k":
		await rob(int(a.get("slot", "1")), int(a.get("alvo", "1")), a.has("reforco"))
	else:
		await rage(int(a.get("slot", "1")), int(a.get("vale", "9")), a.has("oculta"), a.has("deitada"))
	print("CONFERE")
	get_tree().quit()


func table() -> void:
	var state: MatchState = game.engine.state
	while game.foe_hand.size() > state.players[1].hand.size():
		game.foe_hand.pop_back().free()
	game._sync()
	await demo.wait(0.6)
	demo.mark("magia")


func rob(slot: int, target: int, extra: bool) -> void:
	var state: MatchState = game.engine.state
	var mode: String = demo.args.get("modo", "")
	Demo.refill(game, [12, 2, 6, 9, 3] if A == 0 else [2, 6, 12, 3, 11])
	Demo.rig(game.engine, 1, [12, 7, 2, 5, 3] if A == 1 else [7, 2, 12, 3, 11])
	for s in 3:
		demo._seat([5, 8, 6][s], 0, s, false)
		var foe := demo._seat([6, 4, 2][s], 1, s, false)
		foe.id = -1  # na partida a tela nao sabe qual e a oculta dela
		foe.label = ""
	if extra:
		demo._seat(3, A, slot, false, true)
		demo._seat(1, 1 - A, target, false, true)
	while game.foe_hand.size() > state.players[1].hand.size():
		game.foe_hand.pop_back().free()
	game._sync()
	game.engine.config.numerals_only = true
	if mode == "reage":
		game.engine.config.reactions = 1
		if A == 1:
			demo._counter_soon()
		else:
			game.script_ranks["react"] = true
	game.phase = game.Phase.STRATEGY
	await demo._to_combat(A)
	while not game._fighting_on() or game._flying > 0 or A == 0 and game.phase != game.Phase.PICK:
		await get_tree().process_frame
	var king: CardData = state.players[A].hand.filter(func(c: CardData) -> bool: return c.rank == CardData.KING)[0]
	var action := {"type": "magic", "player": A, "card": king.id, "slot": slot, "target_slot": target}
	var was := {}
	for p in 2:
		for s in 3:
			was[[p, s]] = [game.field[p][s], state.players[p].field[s].main.id]
	if A == 1:
		if mode != "ia":
			game.ai = Puppeteer.new(game.engine, 1, action)
		while game._spell == null:
			await get_tree().process_frame
		demo.mark("magia")
		if mode == "ia":
			var said: Dictionary = game.engine.events.filter(func(e: Dictionary) -> bool: return e.type in ["cards_stolen", "magic_announced", "magic_cast"])[-1]
			print("IA ", said)
	else:
		demo.mark("magia")
		game._rob(action, game.hand.filter(func(c: Card) -> bool: return c.rank == 12)[0])
	while game._spell is Voice:
		await get_tree().process_frame
	demo.mark("efeito")
	while game._spell != null or game._flying > 0:
		await get_tree().process_frame
	demo.mark("fim")
	var moved := []
	for p in 2:
		for s in 3:
			if state.players[p].field[s].main.id != was[[p, s]][1]:
				moved.append([p, s])
	if moved.size() != (0 if mode == "reage" else 2):
		fail("as regras trocaram %s" % [moved])
	for p in 2:
		for s in 3:
			var c: Card = game.field[p][s]
			var from: Array = [p, s]
			if from in moved:
				from = moved[1 - moved.find(from)]
			if c != was[from][0] or c.side != p or not c.concealed or c.revealed or not c.visible or p == 0 and (c.id != state.players[0].field[s].main.id or c.label != state.players[0].field[s].main.label()):
				fail("a carta do slot %d do lado %d está errada" % [s, p])
			straight(c, game.slot_xf(p, s, false, false))
	if game.grave.size() != state.discard.size():
		fail("o Cemitério não bate")
	table_ok()
	demo.check()
	if mode == "":  # a luta seguinte usa as cartas trocadas
		var had: int = game.points[0] + game.points[1]
		await demo.wait(0.5)
		if A == 0:
			game.ai = Puppeteer.new(game.engine, 1, {"type": "select", "player": 1, "slot": target})
		game.picked = slot if A == 0 else target
		while game.phase != game.Phase.PICK and game.points[0] + game.points[1] == had:
			await get_tree().process_frame
		if game.phase == game.Phase.PICK:
			game.picked = slot if A == 0 else target
		demo.mark("luta")
		while game.points[0] + game.points[1] == had:
			await get_tree().process_frame
		await demo.wait(1.0)
		demo.mark("depois")


## Joga pela Besta uma vez a jogada pedida e depois luta sempre com o mesmo slot.
class Puppeteer extends AiPlayer:
	var once: Array

	func _init(match_engine: MatchEngine, player_index: int, action: Dictionary) -> void:
		super(match_engine, player_index)
		once = [action, {"type": "select", "player": 1, "slot": int(action.slot)}]

	func decide() -> Dictionary:
		return once.pop_front() if once.size() > 1 else once[0]


func rage(slot: int, worth: int, hidden: bool, sideways: bool) -> void:
	var state: MatchState = game.engine.state
	Demo.refill(game, [2, 6, 9, 3] if A == 0 else [2, 6, 9, 3, 11])
	Demo.rig(game.engine, 1, [7, 2, 5, 3])
	for lado in 2:
		for s in 3:
			var it := lado == A and s == slot
			demo._seat(worth - 1 if it and not sideways else [5, 3, 6][s] if lado == 0 else [6, 4, 2][s], lado, s, it and not sideways and not hidden)
	if sideways:
		demo._seat(worth - 1, A, slot, not hidden, true)
	if demo.args.has("coberta"):
		demo._seat(3, A, slot, false, true)
	var help: Node = load("res://scripts/debug/magias/ensaio.gd").new()
	help.demo = demo
	help.game = game
	help.A = A
	help._repor_coringas()
	help._poe_coringa(help._tomar_joker())
	await table()
	var pet: Card = (game.extra if sideways else game.field)[A][slot]
	var data: CardData = state.players[A].field[slot].horizontals[0] if sideways else state.players[A].field[slot].main
	var home := pet.global_transform
	var action := {"type": "monster", "player": A, "slot": slot, "target": data.id}
	var joker: Card = game.monsters[A]
	game.gear[game.role(A)][6] = int(demo.args.get("efeito", "0"))
	if A == 0:
		await game._rage(action, joker)
	elif demo.args.has("ia"):
		var plan := [action]
		game.script_ranks["decide"] = func() -> Dictionary: return plan.pop_back() if not plan.is_empty() else {"type": "ready"}
		game.phase = game.Phase.STRATEGY
		game._opponent()
		while game._spell == null:
			await get_tree().process_frame
		while game._spell != null or game._flying > 0:
			await get_tree().process_frame
	else:
		await game.foe_rages(action)
	demo.mark("fim")
	await demo.wait(0.9)
	if state.players[A].monster.monster_uses != 1 or game.uses[joker].shown != 1:
		fail("o uso não foi contado")
	if data.combat_value() != worth * 2:
		fail("o valor não dobrou")
	if pet.concealed != hidden or pet.side != A or not pet.visible:
		fail("a carta mudou de face ou de lado")
	if pet._seals.size() != (1 if hidden else 2):
		fail("a carta devia ter o selo da Fúria: %d" % pet._seals.size())
	straight(pet, home)
	if joker.global_transform.origin.distance_to(Arena.monster_pos(A)) > 0.01 or not joker.visible or not joker.is_in_group("field"):
		fail("o Coringa não voltou para a Zona Monstro")
	table_ok()
	help.free()


func straight(c: Card, to: Transform3D) -> void:
	if c.global_transform.origin.distance_to(to.origin) > 0.02 or c.global_transform.basis.x.distance_to(to.basis.x) > 0.02 or c.body.scale.distance_to(Vector3.ONE) > 0.02 or c.bend() != 0.0:
		fail("a carta ficou torta ou fora do lugar")


func table_ok() -> void:
	for lane: Array in game.field + game.extra:
		for c: Card in lane:
			if c == null:
				continue
			var mark: Variant = c._mats[0].get_shader_parameter("prey")
			if mark is Color and (mark as Color).a > 0.0:
				fail("sobrou o contorno de alvo")
			if not c.is_in_group("field") or not c.visible or c.front != Card.ON_TABLE:
				fail("uma carta da mesa ficou solta: %s" % c.label)
	if not game._held.is_empty() or game._spell != null or game._flying != 0:
		fail("sobrou carta presa ou magia ativa")


func fail(what: String) -> void:
	push_error(what)
