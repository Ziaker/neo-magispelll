extends "res://scripts/debug/magias/ensaio_fera.gd"
## A Fúria Sanguinária (6, 6, 6) pelo caminho do jogo: a Serra, o fim do turno e, na Compra seguinte, o Rasga em cada numeral acima de 6.
## demo=fera qual=numeral de=0|1 campo=0..4 (cartas no campo do outro) rival=1 (com de=0, rival=2)
## novas=9,2,7,4,8,1,5,12 (as que ele compra na hora) depois=7,3,9,6,2,4 (as que ele compra no turno seguinte), pelo valor na folha:
## 0 = Ás, 1 a 9 = 2 a 10, 10 a 12 = J, Q, K. modo=volta: na Estratégia seguinte uma numeral acima de 6 volta do campo para a mão


func run(d: Demo) -> void:
	demo = d
	game = d.game
	A = int(d.args.get("de", "1"))
	var state: MatchState = game.engine.state
	game.phase = game.Phase.BUSY
	if A == 0:
		state.players[0].character = "besta"
	await bleed_them(int(d.args.get("campo", "3")), numbers("novas", "9,2,7,4,8,1,5,12"), numbers("depois", "7,3,9,6,2,4"))
	print("CONFERE")
	get_tree().quit()


func numbers(key: String, normal: String) -> Array:
	return Array(str(demo.args.get(key, normal)).split(",")).map(func(v: String) -> int: return int(v))


func bleed_them(filled: int, news: Array, later: Array) -> void:
	var state: MatchState = game.engine.state
	var O := 1 - A
	for ps: PlayerState in state.players:  # os quatro 6 voltam ao baralho antes de montar as mãos
		state.deck.append_array(ps.hand)
		ps.hand.clear()
	Demo.refill(game, [5, 5, 5, 2] if A == 0 else [2, 6, 11, 3])
	Demo.rig(game.engine, 1, [5, 5, 5, 3] if A == 1 else [7, 10, 2, 8])
	for s in mini(filled, 3):
		demo._seat([4, 8, 1][s], O, s, s == 1)
	if filled > 3:
		demo._seat(3, O, 1, true, true)
	# A ordem do baralho: as novas; no turno seguinte compra primeiro você e depois o oponente, e quem sofreu compra de novo.
	var kept := news.filter(func(v: int) -> bool: return v < 6 or v > 9).size()
	var limit: int = state.players[O].hand_limit()
	var first := later.slice(0, limit - kept)
	var pick := func(v: int) -> CardData:
		var card: CardData = state.deck.filter(func(c: CardData) -> bool: return Card.face_of(c.rank, c.suit)[0] == v)[0]
		state.deck.erase(card)
		return card
	var a: Array = news.map(pick)
	var b: Array = first.map(pick)
	var c_: Array = later.slice(first.size()).map(pick)
	var mine: Array = []
	for i in state.players[A].hand_limit() - 1:
		mine.append(state.deck.pop_front())
	var order: Array = a + (b + mine if O == 0 else mine + b) + c_
	order.reverse()  # a compra sai do fim do baralho
	for card: CardData in order:
		state.deck.append(card)
	await table()
	state.phase = MatchState.Phase.STRATEGY
	var since: int = game.engine.events.size()
	game.script_ranks = {"hold": true}
	var shreds := [0]
	game.child_entered_tree.connect(func(it: Node) -> void:
		if it is Saw and not it is Shred:
			demo.mark("efeito")
		elif it is Shred:
			shreds[0] += 1
			demo.mark("rasga%d" % shreds[0]))
	game._numeral(A)
	while not game.numeral.busy:
		await get_tree().process_frame
	while game.numeral.busy:
		await get_tree().process_frame
	demo.mark("turno")
	await demo._until_strategy()
	await demo.wait(0.6)
	demo.mark("fim")
	check(game.engine.events.slice(since), O, shreds[0])
	await demo.wait(0.4)
	if demo.args.get("modo", "") == "volta":
		await come_back(O)


## Uma numeral acima de 6 posta no campo dele por um efeito volta para a mão ao ser trocada, e é rasgada na hora.
func come_back(O: int) -> void:
	if O != 0:
		fail("modo=volta é com de=1")
		return
	var state: MatchState = game.engine.state
	var nine: CardData = state.deck.filter(func(c: CardData) -> bool: return Card.face_of(c.rank, c.suit)[0] == 8)[0]
	state.deck.erase(nine)
	demo._seat(8, 0, 1, false)
	await demo.wait(0.4)
	game.phase = game.Phase.STRATEGY
	var since: int = game.engine.events.size()
	var low: Card = game.hand.filter(func(c: Card) -> bool: return c.rank >= 1 and c.rank <= 5)[0]
	game.swapping = 1
	game._swap(low)
	await demo.wait(3.0)
	demo.mark("volta")
	if game.engine.events.slice(since).filter(func(e: Dictionary) -> bool: return e.type == "cards_burned").is_empty():
		fail("as regras não descartaram a que voltou")
	check([], 0, 0)


func check(said: Array, O: int, shreds: int) -> void:
	var state: MatchState = game.engine.state
	var burns := said.filter(func(e: Dictionary) -> bool: return e.type == "cards_burned").size()
	if not said.is_empty() and shreds != burns - (1 if demo.args.get("novas", "9").split(",").has("9") else 0) and not demo.args.has("novas"):
		fail("a tela rasgou %d vezes e as regras descartaram %d" % [shreds, burns])
	for p in 2:
		var row: Array[Card] = game.hand if p == 0 else game.foe_hand
		if row.size() != state.players[p].hand.size():
			fail("a mão %d tem %d cartas na tela e %d nas regras" % [p, row.size(), state.players[p].hand.size()])
		for c in row:
			if not c.visible or c.side != p or (p == 1 and not c.concealed):
				fail("carta errada na mão %d: %s" % [p, c.label])
			if p == 0 and not state.players[0].hand.any(func(k: CardData) -> bool: return k.id == c.id):
				fail("a sua mão tem uma carta que não é das regras")
	if state.players[O].hand.size() < state.players[O].hand_limit() and not said.is_empty():
		fail("a mão dele não encheu")
	if state.players[O].hand.any(func(k: CardData) -> bool: return k.is_plain_numeral() and k.value() > 6):
		fail("sobrou uma numeral acima de 6")
	if game.grave.size() < mini(state.discard.size(), 12):  # no fim do turno a tela guarda só as 12 últimas
		fail("o Cemitério tem %d cartas na tela e %d nas regras" % [game.grave.size(), state.discard.size()])
	for k: CardData in state.discard.slice(-12):
		if not game.grave.any(func(c: Card) -> bool: return c.id == k.id or c.label == k.label()):
			fail("falta no Cemitério da tela: %s" % k.label())
	for c: Card in game.grave:
		if not is_instance_valid(c) or not c.visible or c.concealed or not state.discard.any(func(k: CardData) -> bool: return k.id == c.id or k.label() == c.label):
			fail("carta errada no Cemitério: %s" % c.label)
	if not game._held.is_empty() or game._spell != null or game._flying != 0 or game.numeral.busy:
		fail("sobrou carta presa ou magia ativa")
	var loose: int = get_tree().get_nodes_in_group("cards").filter(func(c: Card) -> bool: return c.get_parent() == game and not (c in game.grave or c in game.hand or c in game.foe_hand or c.is_in_group("field"))).size()
	if loose > 6:  # as 6 do baralho
		fail("sobraram %d cartas soltas" % (loose - 6))
