extends RefCounted
## Na maratona, as suas magias de Besta, Anjo e Mosqueteiro: as que ja tem toque saem pelo dedo; as que esperam o criador, direto.

static var used := {}            ## quantas vezes cada uma saiu
static var missed := 0           ## toques que nao chegaram ao alvo: outra carta estava por cima


static func use(demo: Demo, action: Dictionary) -> void:
	var game: Node3D = demo.game
	var who: String = game.engine.state.players[0].character
	while game._spell != null or game._flying > 0:
		await demo.get_tree().process_frame
	if game.engine.check(action) != "":
		return
	var since: int = game.engine.events.size()
	if action.type == "monster":
		_touch(game, game.rig.unproject_position(Arena.monster_pos(0)))
		if who != "mosqueteiro":
			await demo.wait(randf_range(0.02, 0.3))
			_touch(game, _at(game, game._lying(0, int(action.target)) if who == "besta" else null, int(action.slot)))
	else:
		var magic: Card = game.hand.filter(func(c: Card) -> bool: return c.id == int(action.card))[0]
		if game._points(magic) or game._breaks(magic):
			_touch(game, _corner(game, magic))
			await demo.wait(randf_range(0.2, 0.5))
			var prey: Card = _find(game, action.cards[0] if action.has("cards") else action.get("target", -1), []) if not action.has("slot") else game.field[1][int(action.slot)]
			_touch(game, _corner(game, prey) if prey in game.hand else _at(game, prey))
		elif action.has("target_slot"):
			game._rob(action, magic)
		elif action.has("numeral"):
			game._trade(action, magic)
		elif action.has("reveals"):
			var spent: Array[Card] = []
			for id: int in action.cards:
				spent.append(_find(game, id, spent))
			var marks: Array[Card] = []
			for id: int in action.reveals:
				marks.append(_find(game, id, spent + marks))
			game._burst(action, magic, spent, marks)
		else:
			game._grant(action, magic)
	while game._spell != null or game._flying > 0 or not game._held.is_empty() or not game._raised.is_empty():
		await demo.get_tree().process_frame
	var name := ""
	for e: Dictionary in game.engine.events.slice(since):
		if e.type in ["magic_cast", "monster_activated"] and int(e.player) == 0:
			name = e.name
	if name == "":
		missed += 1
		print("PERDIDO %s fase=%d mao=%s" % [action, game.phase, game.hand.map(func(c: Card) -> String: return c.label)])
		game.selected = null
		game._lower()
	else:
		used[name] = used.get(name, 0) + 1
	print("SUAS %s perdidos=%d" % [used, missed])


static func _touch(game: Node3D, at: Vector2) -> void:
	game.press(at)
	game.release(at)


static func _corner(game: Node3D, c: Card) -> Vector2:
	return game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0))


static func _at(game: Node3D, c: Card, s := 0) -> Vector2:
	return game.rig.unproject_position(Arena.slot_pos(0, s) if c == null else c.global_position)


## A carta da tela com este numero; se ela nao sabe qual e, uma oculta qualquer da mao dele.
static func _find(game: Node3D, id: int, but: Array) -> Card:
	for c: Card in game.hand + game.foe_hand:
		if c.id == id:
			return c
	var there: Card = game._lying(1, id)
	return there if there != null else game.foe_hand.filter(func(c: Card) -> bool: return c.id < 0 and not c in but).pick_random()
