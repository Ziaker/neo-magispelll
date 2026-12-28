extends "res://scripts/debug/magias/ensaio.gd"
## Arnês das magias do Mosqueteiro: monta a mesa, joga a magia pelas regras, toca o efeito e confere a tela com o motor.

const IDEAS := ["ricochete", "cartucho", "prato"]
const BURSTS := ["alvos", "municao", "furo"]
const SNIPES := ["volta"]
const LOADS := ["bandoleira", "capsulas", "polvora"]
const NINES := ["laco", "tambor", "contagem"]
const COUNTS := ["placa", "tambor", "estojos"]


func run(d: Demo = null) -> void:
	setup(d)
	demo.add_child(self)
	game.phase = game.Phase.BUSY
	if qual == "q":
		await burst()
		return
	if qual == "k":
		await snipe()
		return
	if qual == "monstro":
		await reload()
		return
	if qual == "numeral":
		await nine()
		return
	if qual == "contador":
		await count()
		return
	game.engine.config.numerals_only = false
	game.engine.state.players[0].character = "mosqueteiro" if A == 0 else "mago"
	game.engine.state.players[1].character = "besta" if A == 0 else "mosqueteiro"
	_set_hand(A, [10, 3, 6, 1, 8, 4])
	_set_hand(O, [5, 2, 7, 9, 1])
	_seat(6, A, 0, false)
	_seat(8, A, 1, false)
	_seat(4, A, 2, false)
	_seat(7, O, 1, false)
	game._sync()
	await demo.wait(0.6)
	var ps: PlayerState = game.engine.state.players[A]
	var magic := ps.hand[0]
	var chosen := ps.hand[2]
	var limit: int = game.engine.max_horizontals(A)
	var error: String = game.engine.apply({"type": "magic", "player": A, "card": magic.id, "cards": [chosen.id]})
	if error != "":
		push_error("jogada recusada: " + error)
		get_tree().quit(1)
		return
	var row := _visual_hand(A)
	var spell: Card = row[0]
	var prey: Card = row[2]
	if A == 1:
		spell.become(magic.label())
		prey.become(chosen.label())
		prey.conceal(true)
	var voice := Voice.new()
	voice.game = game
	game._spell = voice
	game._flying += 1
	game.add_child(voice)
	await voice.announce(A, spell, "Tiro de Cobertura", ["Descarte 1 carta da mão.", "Neste turno, cabe mais um reforço."])
	if A == 0:
		await voice.open_target()
	await voice.pick(prey)
	voice.release()
	game._flying -= 1
	demo.mark("efeito")
	await load("res://scripts/debug/tiros/%s.gd" % IDEAS[int(demo.args.get("ideia", "1")) - 1]).new().play(game, spell, prey)
	demo.mark("fim")
	await demo.wait(0.5)
	if game.engine.max_horizontals(A) != limit + 1:
		push_error("o limite de reforços não subiu")
	if not game.grave.has(spell) or not game.grave.has(prey) or game.grave.size() != game.engine.state.discard.size():
		push_error("o Cemitério da tela não bate com o do motor")
	if _visual_hand(A).size() != ps.hand.size() or not _campo(A) or not _campo(O) or not game._held.is_empty() or game._spell != null:
		push_error("a tela não bate com o motor")
	print("CONFERE")
	get_tree().quit()


## A Rajada Reveladora com três descartes e três alvos: um no campo e dois na mão.
func burst() -> void:
	game.engine.config.numerals_only = false
	game.engine.state.players[0].character = "mosqueteiro" if A == 0 else "mago"
	game.engine.state.players[1].character = "besta" if A == 0 else "mosqueteiro"
	_set_hand(A, [11, 3, 6, 1, 8, 4])
	_set_hand(O, [5, 2, 7, 9, 1])
	_seat(6, A, 0, false)
	_seat(8, A, 1, false)
	_seat(7, O, 1, false)
	_seat(3, O, 2, false)
	game._sync()
	await demo.wait(0.6)
	var ps: PlayerState = game.engine.state.players[A]
	var foe: PlayerState = game.engine.state.players[O]
	var magic := ps.hand[0]
	var spent := [ps.hand[1], ps.hand[3], ps.hand[5]]
	var seen := [foe.hand[0], foe.field[1].main, foe.hand[4]]
	var ids := func(c: CardData) -> int: return c.id
	var error: String = game.engine.apply({"type": "magic", "player": A, "card": magic.id, "cards": spent.map(ids), "reveals": seen.map(ids)})
	if error != "":
		push_error("jogada recusada: " + error)
		get_tree().quit(1)
		return
	var row := _visual_hand(A)
	var there := _visual_hand(O)
	var spell: Card = row[0]
	var discards: Array[Card] = [row[1], row[3], row[5]]
	var targets: Array[Card] = [there[0], game.field[O][1], there[4]]
	if A == 1:
		spell.become(magic.label())
		for i in 3:
			discards[i].become(spent[i].label())
			discards[i].conceal(true)
	for i in 3:
		if targets[i].side == 1:
			targets[i].become(seen[i].label())
			targets[i].conceal(true)
	var voice := Voice.new()
	voice.game = game
	game._spell = voice
	game._flying += 1
	game.add_child(voice)
	await voice.announce(A, spell, "Rajada Reveladora", ["Descarte até 3 cartas da mão.", "Revele a mesma quantidade do oponente."])
	if A == 0:
		await voice.open_target()
	await voice.pick(targets[1])
	voice.release()
	game._flying -= 1
	demo.mark("efeito")
	await load("res://scripts/debug/tiros/%s.gd" % BURSTS[int(demo.args.get("ideia", "1")) - 1]).new().play(game, spell, discards, targets)
	demo.mark("fim")
	await demo.wait(0.9)
	for i in 3:
		if not seen[i].revealed or not targets[i].revealed or targets[i].concealed:
			push_error("o alvo %d não ficou revelado" % i)
	if not game.grave.has(spell) or game.grave.size() != game.engine.state.discard.size():
		push_error("o Cemitério da tela não bate com o do motor")
	if _visual_hand(A).size() != ps.hand.size() or _visual_hand(O).size() != foe.hand.size() or not _campo(A) or not _campo(O) or not game._held.is_empty() or game._spell != null:
		push_error("a tela não bate com o motor")
	print("CONFERE")
	get_tree().quit()


## O Tiro Certeiro no combate, com três cartas contadas. A sua carta está oculta; a dele, revelada.
func snipe() -> void:
	game.engine.config.numerals_only = false
	game.engine.state.players[0].character = "mosqueteiro" if A == 0 else "mago"
	game.engine.state.players[1].character = "besta" if A == 0 else "mosqueteiro"
	_set_hand(A, [12, 3, 6, 1])
	_set_hand(O, [5, 2, 7, 1])
	for s in 3:
		_seat([6, 8, 4][s], A, s, true)
		_seat([5, 9, 3][s], O, s, O == 1 or s == 0)
	var state: MatchState = game.engine.state
	var labels := []
	for i in 3:
		var spent: CardData = state.deck.filter(func(c: CardData) -> bool: return c.is_plain_numeral())[i * 5]
		state.deck.erase(spent)
		state.discard.append(spent)
		labels.append(spent.label())
		var c := Card.new().setup(0, 0, A)
		game.add_child(c)
		c.become(spent.label())
		c.revealed = true
		c.conceal(false)
		c.spot = Arena.GRAVE
		c.param("rim", 0.3)
		c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(game.grave.size()))
		game.grave.append(c)
		c.lie_down(c.global_position.y)
	state.players[A].spell_discards[0] = 3
	state.phase = MatchState.Phase.COMBAT
	game._status("Combate")
	game._sync()
	await demo.wait(0.6)
	var magic := state.players[A].hand[0]
	var mark := state.players[O].field[1].main
	var error: String = game.engine.apply({"type": "magic", "player": A, "card": magic.id, "target": mark.id})
	if error != "":
		push_error("jogada recusada: " + error)
		get_tree().quit(1)
		return
	var spell: Card = _visual_hand(A)[0]
	var target: Card = game.field[O][1]
	if A == 1:
		spell.become(magic.label())
	var voice := Voice.new()
	voice.game = game
	game._spell = voice
	game._flying += 1
	game.add_child(voice)
	await voice.announce(A, spell, "Tiro Certeiro", ["Uma carta do campo do oponente", "perde 1 por carta que suas magias descartaram."])
	voice.aside = true
	await voice.open_target()
	await voice.pick(target)
	voice.release()
	game._flying -= 1
	if _visual_hand(A).has(spell):
		_visual_hand(A).erase(spell)
	demo.mark("efeito")
	var effect: Node3D = load("res://scripts/debug/tiros/%s.gd" % SNIPES[int(demo.args.get("ideia", "1")) - 1]).new()
	if "labels" in effect:
		effect.labels = labels
	await effect.play(game, spell, target, 3)
	demo.mark("fim")
	await demo.wait(0.9)
	if mark.modifiers.size() != 1 or int(mark.modifiers[0].amount) != -3:
		push_error("o marcador das regras não é −3: %s" % [mark.modifiers])
	if not game.grave.has(spell) or game.grave.size() != state.discard.size():
		push_error("o Cemitério da tela não bate com o do motor: %d e %d" % [game.grave.size(), state.discard.size()])
	if _visual_hand(A).size() != state.players[A].hand.size() or not _campo(A) or not _campo(O) or not game._held.is_empty() or game._spell != null:
		push_error("a tela não bate com o motor")
	print("CONFERE")
	get_tree().quit()


## A Recarga Rápida: o Coringa anuncia, volta para a Zona Monstro e carrega a mão do oponente. Nenhuma carta sai do lugar.
func reload() -> void:
	game.engine.config.numerals_only = false
	game.engine.state.players[0].character = "mosqueteiro" if A == 0 else "mago"
	game.engine.state.players[1].character = "besta" if A == 0 else "mosqueteiro"
	_set_hand(A, [10, 3, 6, 1, 8])
	_set_hand(O, [5, 2, 7, 9, 1, 3, 6])
	_seat(6, A, 0, false)
	_seat(8, A, 1, false)
	_seat(7, O, 1, false)
	_repor_coringas()
	_poe_coringa(_tomar_joker())
	game._sync()
	await demo.wait(0.6)
	var error: String = game.engine.apply({"type": "monster", "player": A})
	if error != "":
		push_error("jogada recusada: " + error)
		get_tree().quit(1)
		return
	_carta_monstro.pick_up()
	var voice := Voice.new()
	voice.game = game
	game._spell = voice
	game._flying += 1
	game.add_child(voice)
	voice.aside = true
	await voice.announce(A, _carta_monstro, "Recarga Rápida", ["O próximo J ou Q deste turno descarta", "da mão do oponente, às cegas."])
	voice.release()
	game._flying -= 1
	await load(PASTA + "anuncio.gd").new().volta(game, _carta_monstro)
	demo.mark("efeito")
	await load("res://scripts/debug/tiros/%s.gd" % LOADS[int(demo.args.get("ideia", "1")) - 1]).new().play(game, _carta_monstro)
	demo.mark("fim")
	await demo.wait(1.6)
	if not game.engine.state.players[A].redirect_discard:
		push_error("o próximo descarte não mudou de mão")
	if _visual_hand(A).size() != 5 or _visual_hand(O).size() != 7 or not _campo(A) or not _campo(O) or not game._held.is_empty() or game._spell != null:
		push_error("a tela não bate com o motor")
	print("CONFERE")
	get_tree().quit()


## A Munição Infinita com cinco cartas contadas: uma há dois turnos, três no anterior e uma neste. A entrada é a do jogo.
func nine() -> void:
	game.engine.config.numerals_only = false
	game.engine.state.players[0].character = "mosqueteiro" if A == 0 else "mago"
	game.engine.state.players[1].character = "besta" if A == 0 else "mosqueteiro"
	_set_hand(A, [8, 3, 8, 6, 8, 1])
	_set_hand(O, [5, 2, 7, 1])
	_seat(7, O, 1, false)
	_seat(4, O, 2, false)
	var state: MatchState = game.engine.state
	var ps: PlayerState = state.players[A]
	var counted := [1, 3, 1]
	for i in 3:
		ps.spell_discards[2 - i] = counted[i]
	for i in 5:
		var spent: CardData = state.deck.filter(func(c: CardData) -> bool: return c.is_plain_numeral())[i * 3]
		state.deck.erase(spent)
		state.discard.append(spent)
		var c := Card.new().setup(0, 0, A)
		game.add_child(c)
		c.become(spent.label())
		c.revealed = true
		c.conceal(false)
		c.spot = Arena.GRAVE
		c.param("rim", 0.3)
		c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(game.grave.size()))
		game.grave.append(c)
		c.lie_down(c.global_position.y)
	game._sync()
	await demo.wait(0.6)
	var cards: Array[Card] = []
	for card: CardData in game.engine.numeral_cards(A):
		var c: Card = game._foe_card(card.id) if A == 1 else game.hand.filter(func(h: Card) -> bool: return h.id == card.id)[0]
		if A == 1:
			game._unmask(c, card)
		cards.append(c)
	var error: String = game.engine.apply({"type": "numeral", "player": A})
	if error != "" or cards.size() != 3:
		push_error("jogada recusada: " + error)
		get_tree().quit(1)
		return
	var n: Numeral = game.numeral
	await n._enter(A, cards)
	await n.wait(0.16)
	demo.mark("efeito")
	n.cry = Voice.new()
	n.cry.game = game
	n.cry.mid_y = 1290.0
	n.cry.side = A
	n.cry.title = "Munição Infinita"
	game.add_child(n.cry)
	game.fx.sfx("phase-change", 1.1 if A == 0 else 0.8, -8.0)
	n.cry.go("ink", 1.0, 0.60, Tween.TRANS_LINEAR)
	await n.wait(0.22)
	if A == 1:
		game.enemy.cast("numeral")
	await n.wait(0.40)
	await load("res://scripts/debug/tiros/%s.gd" % NINES[int(demo.args.get("ideia", "1")) - 1]).new().play(n, counted)
	n._forget()
	n._leaping = false
	n.busy = false
	demo.mark("fim")
	await demo.wait(0.7)
	if ps.next_hand_bonus + ps.hand_bonus != 5:  # as regras já viraram o turno
		push_error("o bônus das regras não é 5: %d" % ps.next_hand_bonus)
	if game.grave.size() != state.discard.size() or not cards.all(func(c: Card) -> bool: return game.grave.has(c)):
		push_error("o Cemitério da tela não bate com o do motor: %d e %d" % [game.grave.size(), state.discard.size()])
	if _visual_hand(A).size() != ps.hand.size() or not game._held.is_empty() or game._spell != null:
		push_error("a tela não bate com o motor: %d e %d" % [_visual_hand(A).size(), ps.hand.size()])
	print("CONFERE")
	get_tree().quit()


## O contador, com a mesa no meio de uma Estratégia.
func count() -> void:
	game.engine.config.numerals_only = false
	game.engine.state.players[0].character = "mosqueteiro" if A == 0 else "mago"
	game.engine.state.players[1].character = "besta" if A == 0 else "mosqueteiro"
	_set_hand(A, [10, 3, 6, 1, 8])
	_set_hand(O, [5, 2, 7, 9, 1, 4])
	_seat(6, A, 0, false)
	_seat(8, A, 1, false)
	_seat(4, A, 2, false)
	_seat(7, O, 1, false)
	_seat(2, O, 0, false)
	var c := Card.new().setup(7, 0, A)
	game.add_child(c)
	c.revealed = true
	c.conceal(false)
	c.spot = Arena.GRAVE
	c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(0))
	game.grave.append(c)
	c.lie_down(c.global_position.y)
	game._sync()
	await demo.wait(0.6)
	demo.mark("efeito")
	await load("res://scripts/debug/tiros/contador.gd").new().show_it(game, A, COUNTS[int(demo.args.get("ideia", "1")) - 1])
	demo.mark("fim")
	print("CONFERE")
	get_tree().quit()
