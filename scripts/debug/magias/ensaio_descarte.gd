extends Node
## O descarte da Compra. Sempre com mao=1, que faz a Compra esperar por quem joga.
## demo=descarte mao=1 efeito=0 (Bolinha), 1 (Aviãozinho), 2 (Apagador) ou 3 (Arremesso) de=0|1 cartas=1..4 rival=1..3
## coringa=1                  um Coringa vai junto
## modo=arrasta descarte=1     leva uma carta ao Cemitério com o dedo
## modo=manual compra=1        a Compra inteira no baralho, uma carta por toque
## modo=turno                  a Compra contra a IA, com dois descartes, o limite e o Pronto
## modo=opcoes                 as duas linhas do menu Opções
## modo=ele                    só o oponente joga a Compra, pela IA

var demo: Demo
var game: Node3D


func run(d: Demo) -> void:
	demo = d
	game = d.game
	var a := d.args
	var from := int(a.get("de", "0"))
	for worn: Array in game.gear:
		worn[4] = int(a.get("efeito", "3"))
	while game.phase != game.Phase.DRAW:
		await get_tree().process_frame
	match a.get("modo", ""):
		"arrasta": await drag_one()
		"manual": await by_deck()
		"turno": await whole()
		"opcoes": await options()
		"ele": await his()
		_: await plain(from, int(a.get("cartas", "3")))
	while game._flying > 0:
		await get_tree().process_frame
	await demo.wait(0.5)
	while game.tabletop.locked:  # o anuncio da fase esta na tela
		await get_tree().process_frame
	demo.mark("fim")
	check()
	print("CONFERE")
	await demo.wait(0.3)
	get_tree().quit()


func point(c: Card) -> Vector2:
	return game.rig.unproject_position(c.global_transform * Vector3(-0.28, 0.35, 0))


func pick(count: int) -> void:
	var some: Array = game.hand.slice(1, 1 + count) if count < game.hand.size() else game.hand
	for c: Card in some:
		await demo._tap(point(c))
		await demo.wait(0.05)
	demo.finger.visible = false


func plain(from: int, count: int) -> void:
	await demo.wait(0.4)
	if from == 0 and demo.args.has("coringa"):
		Demo.refill(game, [2, 54, 6, 11, 7, 9, 4])
		await demo.wait(0.3)
	if from == 0:
		demo.mark("marca")
		await pick(count)
		await demo.wait(0.25)
		await demo._push(game.b_toss)
		demo.mark("efeito")
	else:
		var ids: Array = game.engine.state.players[1].hand.slice(1, 1 + count).map(func(k: CardData) -> int: return k.id)
		demo.mark("efeito")
		game.foe_discards({"type": "discard", "player": 1, "cards": ids})
	await demo.wait(1.0)
	while game._flying > 0:
		await get_tree().process_frame


func drag_one() -> void:
	await demo.wait(0.3)
	var c: Card = game.hand[3]
	await demo._glide(point(c), 0.35)
	demo.mark("arrasta")
	game.press(demo.finger.position)
	var pit: Vector2 = game.rig.unproject_position(Arena.GRAVE) - game.DRAG_LIFT
	await demo._glide(pit, 0.70)
	await demo.wait(0.15)
	demo.mark("efeito")
	demo._let_go()
	await demo.wait(1.0)


func deck() -> Vector2:
	return game.rig.unproject_position(Arena.DECK)


func by_deck() -> void:
	for i in 3:  # como no comeco de um turno depois do primeiro: tres foram jogadas (voltam ao fundo do baralho)
		var c: Card = game.hand.pop_back()
		var ps: PlayerState = game.engine.state.players[0]
		var card: CardData = ps.find_in_hand(c.id)
		ps.hand.erase(card)
		game.engine.state.deck.push_front(card)
		c.queue_free()
	game._sync()
	game._update_ready()
	game._say("Toque no baralho para comprar", -1, 1.6)
	await demo.wait(0.6)
	demo.mark("baralho")
	while game.hand.size() < game.engine.state.players[0].hand_limit():
		await demo._tap(deck())
		await demo.wait(0.12)
	await demo.wait(0.7)
	await pick(2)
	await demo._push(game.b_toss)
	demo.mark("efeito")
	await demo.wait(1.7)
	if game.hand.size() != game.engine.state.players[0].hand_limit() - 2:
		push_error("a compra manual encheu a mao sozinha")
	for i in 2:
		await demo._tap(deck())
		await demo.wait(0.3)
	await demo._tap(deck())  # cheia: só o aviso
	await demo.wait(0.8)


func whole() -> void:
	game.script_ranks.erase("hold")
	game._foe_draw()
	await pick(2)
	await demo._push(game.b_toss)
	demo.mark("efeito")
	await demo.wait(2.6)
	while game._flying > 0:
		await get_tree().process_frame
	await pick(3)  # a terceira passa do limite
	if game.marked.size() != 2:
		push_error("o limite de 4 nao valeu: %d" % game.marked.size())
	await demo.wait(0.8)
	await demo._push(game.b_toss)
	await demo.wait(2.6)
	while not game.b_ready.enabled:
		await get_tree().process_frame
	await demo._push(game.b_ready)
	demo.mark("pronto")
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	demo.mark("estrategia")
	await demo.wait(0.8)


func options() -> void:
	var halt: Pause = game.halt
	halt.touch()
	while halt.u < 1.0:
		await get_tree().process_frame
	halt._choose(Pause.SETUP)
	demo.mark("menu")
	for at: Array in [[6, 1], [7, 1], [7, 0], [6, 0]]:
		(halt.menu._choices[halt.menu._rows.find(at[0])][at[1]] as Plate).press()
		for i in 20:
			await get_tree().process_frame
		if [game.toss_by, game.draw_by][at[0] - 6] != at[1]:
			push_error("a opcao nao mudou")
	halt.resume()
	while get_tree().paused:
		await get_tree().process_frame
	await demo.wait(0.3)


func his() -> void:
	game.script_ranks.erase("hold")
	demo.mark("efeito")
	game._foe_draw()
	while not game.engine.state.players[1].ready:
		await get_tree().process_frame


## A tela é a mesma das regras?
func check() -> void:
	demo.check()
	var state: MatchState = game.engine.state
	if game.grave.size() != mini(state.discard.size(), 12):
		push_error("o Cemiterio tem %d na tela e %d nas regras" % [game.grave.size(), state.discard.size()])
	for c: Card in game.grave:
		if not c.visible or c.concealed or c.body.get_child_count() > (2 if c.rank == 54 else 1) or not (c.body.get_child(0) as Node3D).visible or c.global_position.distance_to(Arena.GRAVE) > 0.5 \
				or not state.discard.any(func(k: CardData) -> bool: return k.id == c.id):
			push_error("carta errada no Cemiterio: %s" % c.label)
	if not game._held.is_empty() or game._spell != null or game._flying != 0 or not game._deals.is_empty() or not game.marked.is_empty():
		push_error("sobrou alguma coisa no ar: %s" % [[game._held, game._spell, game._flying, game._deals, game.marked]])
	var loose: int = get_tree().get_nodes_in_group("cards").filter(func(c: Card) -> bool: return c.get_parent() == game and not (c in game.grave or c in game.foe_hand or c.is_in_group("field"))).size()
	if loose > 0:
		push_error("sobraram %d cartas soltas" % loose)
