extends Node
## O fim de uma partida e o comeco da outra, pelo caminho do jogo: a ultima vida cai no combate, a tela de efeitos abre e
## Jogar comeca a segunda. demo=revanche vence=0 (voce) ou 1 (o oponente), com rival=1, 2 ou 3:
##   outro=2    o oponente escolhido na tela de efeitos para a segunda partida; sem ele, o mesmo
##   mostra=1   antes de Jogar, demonstra um descarte, que tambem usa o Cemiterio

const IGNORE := ["_time", "_pulse", "_toasts", "_round", "_samples", "drag_pos", "press_pos", "_path", "foe_open",
	"_dresses", "script_ranks",
	"picked", "_real_loss", "uses"]  # as duas de cima sao desta cena; "picked" e "_real_loss" se refazem antes do uso, e "uses" se confere a parte

var demo: Demo
var game: Node3D
var _bad := 0
var _cheers := 0                 ## quantas vezes o som de vitoria tocou


func need(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		push_error(what)


func run(d: Demo) -> void:
	demo = d
	game = d.game
	var win := int(d.args.get("vence", "0"))
	var lose := 1 - win
	var before := _state()
	var fixed := _cards().size()     # so as do baralho, as da mao e as do leque
	game.fx.child_entered_tree.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer and n.stream == Fx.SOUNDS["victory"]:
			_cheers += 1)
	await _table(win)
	var old := _cards().filter(func(c: Card) -> bool: return c.spot != Arena.DECK or c in game.hand or c in game.foe_hand).map(func(c: Card) -> int: return c.get_instance_id())
	game._dresses = true
	game.script_ranks["picks"] = [0, 1, 2]
	d.mark("luta")
	await d._to_combat(win)
	var gear: Gear
	while gear == null:
		if game.phase == game.Phase.PICK and game.picked < 0:
			game.picked = range(3).filter(func(s: int) -> bool: return game.field[0][s] != null)[0]
		for n in game.get_children():
			if n is Gear:
				gear = n
		await get_tree().process_frame
	d.mark("efeitos")
	need(game.engine.state.winner == win, "quem devia vencer nao venceu")
	need(_cheers == (1 if win == 0 else 0), "o som de vitoria tocou %d vez(es) com vencedor %d" % [_cheers, win])
	await d.wait(0.5)
	var left := _cards().filter(func(c: Card) -> bool: return c.get_instance_id() in old).size()
	need(left == 0, "na tela de efeitos ainda ha %d cartas da partida anterior" % left)
	need(game.grave.is_empty(), "o Cemiterio da tela tem %d cartas na tela de efeitos" % game.grave.size())
	need(_marks().is_empty(), "marcas da partida anterior na tela de efeitos: %s" % [_marks()])
	if d.args.has("mostra"):
		await d._click(d._mid(gear._low, gear.tabs[Gear.TOSS]))
		await d.wait(0.4)
		await d._click(gear.tile_px(2))
		await d.wait(0.9)
		while gear.showing:
			await get_tree().process_frame
		await d.wait(0.4)
	if d.args.has("outro"):
		await d._click(d._mid(gear._top, gear.foes[int(d.args["outro"])]))
		await d.wait(0.5)
	await d.wait(0.5)
	d.mark("jogar")
	await d._click(d._mid(gear._top, gear.go))
	d.finger.visible = false
	while game.engine.state.winner >= 0:
		await get_tree().process_frame
	await d._until_strategy()
	await d.wait(0.6)
	d.mark("segunda")
	left = _cards().filter(func(c: Card) -> bool: return c.get_instance_id() in old).size()
	need(left == 0, "a segunda partida comecou com %d cartas da anterior" % left)
	need(_cards().size() == fixed, "a mesa tem %d cartas, e na primeira partida tinha %d" % [_cards().size(), fixed])
	need(_marks().is_empty(), "marcas da partida anterior na mesa: %s" % [_marks()])
	need(game.uses.keys().all(func(c: Variant) -> bool: return is_instance_valid(c) and (c in game.hand or c in game.monsters)), "sobrou contagem de Coringa da partida anterior")
	var now := _state()
	if d.args.has("outro"):
		before["foe"] = int(d.args["outro"])
	for k: String in now:
		need(str(now[k]) == str(before[k]), "%s ficou diferente: era %s e agora e %s" % [k, before[k], now[k]])
	d.check()
	await d.wait(1.4)
	d.mark("fim")
	print("CONFERE" if _bad == 0 else "FALHOU %d" % _bad)
	get_tree().quit()


## A mesa quase no fim: 12 cartas no Cemiterio, um Coringa de cada lado, um reforco, e a ultima vida de quem perde.
func _table(win: int) -> void:
	var state: MatchState = game.engine.state
	Demo.refill(game, [5, 54, 3, 11])
	Demo.rig(game.engine, 1, [5, 54, 11, 3])
	while game.foe_hand.size() > 4:
		game.foe_hand.pop_back().queue_free()
	for i in 12:
		demo._to_grave([1, 2, 4, 6, 7, 1, 2, 4, 6, 7, 1, 2][i], i % 2)
	for side in 2:
		for s in 3:
			demo._seat(([9, 8, 9] if side == win else [3, 4, 5])[s], side, s, side == 1 and s == 0 and state.players[1].character == "mago")  # a Ilusao so copia carta revelada
	demo._seat(3, 0, 2, false, true)
	state.players[1 - win].lives = 1
	game.lives[1 - win] = 1
	game._sync()
	await demo.wait(0.6)
	game._place_joker(game.hand.filter(func(c: Card) -> bool: return c.rank == 54)[0])
	var joker: CardData = state.players[1].hand.filter(func(c: CardData) -> bool: return c.is_joker())[0]
	await game.foe_places({"type": "place_monster", "player": 1, "card": joker.id})
	while game._flying > 0:
		await get_tree().process_frame
	# O efeito dele deixa a sua marca: o contorno do Anjo, a municao do Mosqueteiro, o x2 da Besta. O slot e o que nao luta.
	var last: Dictionary = {}
	for option in game.engine.rules_of(1).monster_options(game.engine, 1):
		var go: Dictionary = option.merged({"type": "monster", "player": 1})
		if game.engine.check(go) == "" and (last.is_empty() or option.get("slot", 0) == 2):
			last = go
	await game.foe_monster(last)
	while game._spell != null or game._flying > 0 or not game._held.is_empty():
		await get_tree().process_frame
	if state.players[1].character == "mosqueteiro":
		state.players[1].spell_discards[0] = 3
	await demo.wait(0.6)


func _cards() -> Array:
	return get_tree().get_nodes_in_group("cards").filter(func(c: Card) -> bool: return not c.is_queued_for_deletion())


## O que os efeitos deixam desenhado na mesa; os contadores do Mosqueteiro sao fixos.
func _marks() -> Array:
	return game.get_children().filter(func(n: Node) -> bool: return n is SpellFx and not n is Rounds and not n._idx.is_empty()).map(func(n: Node) -> String: return n.get_script().get_global_name())


## Tudo o que main.gd guarda e que uma partida nova devia encontrar como a primeira encontrou.
func _state() -> Dictionary:
	var out := {}
	for p: Dictionary in game.get_property_list():
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or p.name in IGNORE:
			continue
		var v: Variant = game.get(p.name)
		if v is int or v is float or v is bool or v is String:
			out[p.name] = v
		elif v is Array or v is Dictionary:
			if p.name in ["hand", "foe_hand", "panels", "gear", "away", "rounds", "_lit_for", "_tail"]:
				out[p.name] = v.size()
			else:
				out[p.name] = v.duplicate()
		elif v == null or v is Card:
			out[p.name] = v != null and is_instance_valid(v)
	out["_marks"] = game.arena._marks
	for i in 2:
		out["tambor %d" % i] = game.rounds[i].said
		out["painel %d" % i] = [game.panels[i].lives, game.panels[i].points, game.panels[i].hand]
	for i in 4:
		out["monte %d" % i] = ["mark", "awaits"].map(func(k: String) -> bool: 
			var v: Variant = game.arena._piles[i].get_shader_parameter(k)
			return v != null and v > 0.0)
	out["pronta"] = game.foe_tag.visible
	out["selos"] = game.keywords._worn.size()
	return out
