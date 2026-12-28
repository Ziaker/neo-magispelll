extends Node
## Quatro erros do duelo, cada um pelo caminho do jogo. demo=erros qual=:
##   coringa    quem=besta, anjo, mosqueteiro ou mago toca no seu Coringa, na Estrategia e no Combate, e o turno segue
##   certeiro   o K do Mosqueteiro com cartas=0, 1 ou 3 contadas (de=0: voce usa, com rival=1; de=1: ele, com rival=3)
##   rajada     o Q do Mosqueteiro com alvos=0 a 3 (de= como acima; descartes=1 a 3; modo=reage: anulada)
##   final      a ultima vida cai com duas cartas ocultas dele ainda na mesa: vence=0 voce, vence=1 ele;
##              modo=turno: ninguem morre, e os Coringas gastos dos dois saem junto com as ocultas

const LIMIT := 20.0              ## segundos de jogo para cada espera: passou disso, a tela travou


## Conta os erros de script, que nao param o jogo.
class Ear extends Logger:
	var heard: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, why: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			heard.append("%s:%d %s" % [file, line, why if why != "" else code])


var demo: Demo
var game: Node3D
var state: MatchState
var ear := Ear.new()
var _bad := 0


func need(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		push_error(what)


func run(d: Demo) -> void:
	demo = d
	game = d.game
	state = game.engine.state
	OS.add_logger(ear)
	await call(d.args.get("qual", "coringa"))
	OS.remove_logger(ear)
	need(ear.heard.is_empty(), "%d erro(s) de script; o primeiro: %s" % [ear.heard.size(), ear.heard.slice(0, 1)])
	d.mark("fim")
	print("CONFERE" if _bad == 0 else "FALHOU %d" % _bad)
	get_tree().quit()


## Espera a condicao. Se ela nao vier a tempo, a tela travou, e a cena acaba aqui.
func until(what: String, cond: Callable) -> void:
	var left := LIMIT
	while not cond.call():
		left -= get_process_delta_time()
		if left <= 0.0:
			need(false, "TRAVOU: " + what)
			print("FALHOU %d; erros de script: %s" % [_bad, ear.heard.slice(0, 2)])
			get_tree().quit()
			await get_tree().create_timer(9.0).timeout
		await get_tree().process_frame


func quiet() -> bool:
	return game._spell == null and game._flying == 0 and game._held.is_empty() and game._raised.is_empty()


## So na cena de prova voce pode ser outro personagem: as cores e o nome vao junto.
func dress(who: String) -> void:
	state.players[0].character = who
	var tone := Characters.IDS.find(who)
	Kit.NAMES[0] = Kit.HEROES[tone].to_upper()
	Kit.PRIMARY[0] = Kit.TONES[tone][0]
	for p: Node in game.ui.get_children():
		if p is Plate and p.color == Kit.ACCENT[0]:
			p.color = Kit.TONES[tone][1]
	Kit.ACCENT[0] = Kit.TONES[tone][1]
	game.arena.tint()
	for c: Card in get_tree().get_nodes_in_group("cards"):
		c.param("ink", Kit.ACCENT[c.side])


func to_pick() -> void:
	await until("o combate nao esperou por voce", func() -> bool: return game.phase == game.Phase.PICK and game._spell == null)


## Luta ate o fim do turno, sempre com o primeiro slot que sobrou.
func fight_on() -> void:
	var now: int = game.turn
	await until("o turno nao acabou", func() -> bool:
		if game.phase == game.Phase.PICK and game._spell == null and game.picked < 0:
			var left := range(3).filter(func(s: int) -> bool: return game.field[0][s] != null)
			game.picked = 0 if left.is_empty() else left[0]
		return game.turn != now)
	await until("a Estrategia seguinte nao comecou", func() -> bool: return game.phase == game.Phase.STRATEGY)


# ---------------------------------------------------------------- 1. o toque no Coringa

func coringa() -> void:
	var who: String = demo.args.get("quem", "besta")
	Demo.refill(game, [2, 6, 54, 7, 1, 9, 4])
	dress(who)
	demo._seat(8, 1, 1, true)
	demo._seat(5, 1, 0, false)
	demo._seat(3, 0, 0, false)
	demo._seat(4, 0, 1, true)
	game._sync()
	await demo.wait(0.5)
	game._place_joker(game.hand.filter(func(c: Card) -> bool: return c.rank == 54)[0])
	await until("o Coringa nao chegou a zona", quiet)
	await touch(who)
	await demo._flick(6, 2, 1900.0)  # o jogo segue: uma carta ainda vai para a mesa
	await until("a carta nao pousou", quiet)
	need(state.players[0].field[2].main != null, "a carta nao foi para o slot depois do toque")
	game.script_ranks["picks"] = [1, 0, 2]
	await demo._to_combat(0)
	await to_pick()
	await touch(who)
	await fight_on()
	need(game.turn == state.turn and quiet(), "a tela nao acompanhou as regras")


func touch(who: String) -> void:
	var zone: Vector2 = game.rig.unproject_position(Arena.monster_pos(0))
	demo.mark("toca")
	await demo._tap(zone)
	await demo.wait(0.5)
	if who == "mosqueteiro":  # a Recarga Rapida nao escolhe nada: o toque ja a usa, uma vez por turno
		await until("a Recarga Rapida nao terminou", quiet)
		need(state.players[0].monster.monster_uses == 1 and game.summon == null, "o toque nao usou a Recarga Rapida")
		return
	need(not game._lit.is_empty() or not game._spots.is_empty(), "nada se acendeu")
	await demo._tap(zone)
	await demo.wait(0.4)
	need(game.summon == null and game.monsters[0].is_in_group("field"), "o Coringa nao voltou para a zona")
	await demo._tap(zone)
	await demo._tap(demo._slot_point(0) + Vector2(0, 10) if who == "mago" else Vector2(540, 1330))  # nos outros, o slot 0 vale
	await demo.wait(0.2)
	if game.summon != null:  # no Mago, o slot 0 oculto nao e copiavel e o toque tambem o devolve
		await demo._tap(zone)
	await demo.wait(0.4)
	need(game.summon == null and game.mirrored == null and state.players[0].monster.monster_uses == 0, "o toque deixou algo pela metade")


# ---------------------------------------------------------------- 2. o K com o contador em zero

func certeiro() -> void:
	var from := int(demo.args.get("de", "1"))
	var foe := 1 - from
	var counted := int(demo.args.get("cartas", "0"))
	if from == 0:
		dress("mosqueteiro")
	Demo.refill(game, [2, 12, 6, 7, 1, 10, 4, 3])
	Demo.rig(game.engine, 1, [5, 12, 2, 9, 3, 10, 4, 6])
	demo._seat(9, foe, 1, false)
	demo._seat(5, from, 1, false)
	state.players[from].spell_discards = [0, counted, 0]
	game.script_ranks["picks"] = [1, 0, 2]
	await demo._to_combat(0)
	await to_pick()
	var prey: CardData = state.players[foe].field[1].main
	var card: Card = game.field[foe][1]
	var home := card.global_transform
	var king: CardData = state.players[from].hand.filter(func(c: CardData) -> bool: return c.rank == CardData.KING)[0]
	var action := {"type": "magic", "player": from, "card": king.id, "target": prey.id}
	var magic: Card = null if from == 1 else game.hand.filter(func(c: Card) -> bool: return c.id == king.id)[0]
	demo.mark("magia")
	var most := [0]
	var spy := func() -> void: most[0] = maxi(most[0], scars().size())
	get_tree().process_frame.connect(spy)
	if from == 1:
		game.foe_snipes(action)
	else:
		game._snipe(action, magic)
	await until("o Tiro Certeiro nao comecou", func() -> bool: return game._spell is Sniper)
	await until("o Tiro Certeiro nao terminou", quiet)
	demo.mark("acaba")
	get_tree().process_frame.disconnect(spy)
	need(prey.combat_value() == prey.value() - counted, "a carta vale %d nas regras" % prey.combat_value())
	need(most[0] == mini(counted, 1), "marcas que a tela mostrou: %d" % most[0])
	need(scars().map(func(s: Scar) -> int: return s.amount) == ([] if counted == 0 else [counted]), "o numero na carta nao bate com as regras")
	need(card.global_transform.is_equal_approx(home) and card.concealed, "a carta alvo nao ficou no lugar, oculta")
	need(game.grave.size() == state.discard.size() and game.grave[-1].rank == 12 and (from == 1 or game.grave[-1] == magic), "o Rei nao foi para o Cemiterio")
	demo.check()
	await demo.wait(0.7)
	demo.mark("luta")
	game.picked = 1
	await fight_on()
	var values: Array = game.engine.events.filter(func(e: Dictionary) -> bool: return e.type == "combat_resolved")[-1].values
	need(values[foe] == 10 - counted and values[from] == 6, "valores do combate: %s" % [values])
	need(scars().is_empty(), "a marca ficou depois do turno")


func scars() -> Array:
	return game.get_children().filter(func(n: Node) -> bool: return n is Scar)


# ---------------------------------------------------------------- 3. o Q sem alvo

func rajada() -> void:
	var from := int(demo.args.get("de", "1"))
	var foe := 1 - from
	var spends := int(demo.args.get("descartes", "3"))
	var aims := int(demo.args.get("alvos", "0"))
	var stopped: bool = demo.args.get("modo", "") == "reage"
	if from == 0:
		dress("mosqueteiro")
	Demo.refill(game, [2, 11, 6, 10, 1, 8] if from == 1 else [11, 3, 6, 1, 8, 4])
	Demo.rig(game.engine, 1, [11, 5, 12, 2, 3, 10, 4, 1] if from == 1 else [5, 2, 11, 9, 1, 3, 4, 8])
	demo._seat(9, foe, 1, false)
	demo._seat(7, foe, 2, false)
	await demo.wait(0.5)
	var me: PlayerState = state.players[from]
	var other: PlayerState = state.players[foe]
	var queen: CardData = me.hand.filter(func(c: CardData) -> bool: return c.rank == CardData.QUEEN)[0]
	var ids := func(c: CardData) -> int: return c.id
	var spent := me.hand.filter(func(c: CardData) -> bool: return c.is_numeral()).slice(0, spends)
	var seen := [other.hand[-1], other.field[1].main, other.hand[0]].slice(0, aims)
	var action := {"type": "magic", "player": from, "card": queen.id, "cards": spent.map(ids), "reveals": seen.map(ids)}
	if stopped:
		game.engine.config.reactions = 1
		if from == 1:
			demo._counter_soon()
		else:
			game.script_ranks["react"] = true
	var had := me.hand.size()
	demo.mark("magia")
	if from == 1:
		game.foe_bursts(action)
	else:
		var mine := func(id: int) -> Card: return game.hand.filter(func(c: Card) -> bool: return c.id == id)[0]
		var out: Array[Card] = []
		out.assign(spent.map(func(c: CardData) -> Card: return mine.call(c.id)))
		var marks: Array[Card] = []
		for c: CardData in seen:
			marks.append(game.field[1][1] if c == other.field[1].main else game.foe_hand[other.hand.find(c)])
		game._burst(action, mine.call(queen.id), out, marks)
	await until("a Rajada nao comecou", func() -> bool: return game._spell != null)
	await until("a Rajada nao terminou", quiet)
	demo.mark("acaba")
	demo.check()
	need(me.hand.size() == had - 1 - (0 if stopped else spends), "as regras nao descartaram o que deviam")
	need(game.grave.size() == state.discard.size(), "o Cemiterio da tela nao bate com as regras: %d e %d" % [game.grave.size(), state.discard.size()])
	var open: Array = ((game.hand if foe == 0 else game.foe_hand) + game.field[foe]).filter(func(c: Card) -> bool: return c != null and c.revealed)
	need(open.size() == (0 if stopped else aims), "%d carta(s) revelada(s) na tela" % open.size())
	await demo.wait(0.8)
	if from == 0:  # o controle voltou: o toque ainda joga uma carta
		demo.finger.visible = true
		await demo._flick(game.hand.filter(func(c: Card) -> bool: return c.playable())[0].rank, 0, 1900.0)
	else:
		await demo._flick(6, 0, 1900.0)
	await until("a carta nao pousou", quiet)
	need(state.players[0].field[0].main != null, "o controle nao voltou para voce")
	await demo.wait(0.5)


# ---------------------------------------------------------------- 4. as ocultas dele no golpe final

func final() -> void:
	var win := int(demo.args.get("vence", "0"))
	# Um turno antes, com outras cartas dele: a lista antiga ainda esta nos eventos.
	demo._seat(2, 0, 0, false)
	for s in 2:
		blank(demo._seat([10, 11][s] - 7, 1, s, false))
	game.engine._start_next_turn()
	await game.clear_table()
	game.turn = state.turn
	game.engine._enter_phase(MatchState.Phase.STRATEGY)
	Demo.refill(game, [2, 6, 1, 7])
	Demo.rig(game.engine, 1, ([1, 2, 7, 5] if win == 0 else [8, 9, 7, 5]))
	while game.foe_hand.size() > 4:
		game.foe_hand.pop_back().queue_free()
	for s in 3:
		demo._seat(([9, 8, 6] if win == 0 else [3, 4, 6])[s], 0, s, false)
	var goes_on: bool = demo.args.get("modo", "") == "turno"
	if goes_on:
		for side in 2:
			spent_joker(side)
	else:
		state.players[1 - win].lives = 1
		game.lives[1 - win] = 1
	game._sync()
	await demo.wait(0.5)
	var his := state.players[1].hand.duplicate()
	for i in 4:  # as dele entram pelo lancamento de verdade: a tela nao sabe quais sao
		await game.foe_throws({"type": "play", "player": 1, "card": his[i].id, "slot": mini(i, 2), "horizontal": i == 3})
	await until("as cartas dele nao pousaram", quiet)
	var left: Array[Card] = [game.field[1][2], game.pile(1, 2)[0]]
	var real := [his[2].label(), his[3].label()]
	need(left.all(func(c: Card) -> bool: return c.concealed and c.label == ""), "a tela ja sabia quais eram as ocultas")
	game.script_ranks["picks"] = [0, 1, 2]
	await demo._to_combat(win)
	await until("a partida nao acabou", func() -> bool:
		if game.phase == game.Phase.PICK and game.picked < 0:
			game.picked = range(3).filter(func(s: int) -> bool: return game.field[0][s] != null)[0]
		return (goes_on or state.winner >= 0) and left[0] in game.grave and left[1] in game.grave)
	demo.mark("sobraram")
	need(state.winner == (-1 if goes_on else win), "quem devia vencer nao venceu")
	await demo.wait(0.45)
	for i in 2:
		var c := left[i]
		var face := Card.face_of(his[2 + i].rank, his[2 + i].suit)
		var index: int = face[1] * 13 + face[0]
		var cell := Vector2(index % Kit.ATLAS_COLS, index / Kit.ATLAS_COLS)
		need(c.label == real[i] and c.id == his[2 + i].id, "a carta que era %s foi ao Cemiterio como \"%s\"" % [real[i], c.label])
		need(not c.concealed and c._mats[0].get_shader_parameter("cell") == cell, "o desenho da carta nao e o de %s" % real[i])
	await demo.wait(0.25)


## Um Coringa na Zona Monstro com os 3 usos gastos.
func spent_joker(side: int) -> void:
	var data: CardData = state.deck.filter(func(c: CardData) -> bool: return c.is_joker())[0]
	state.deck.erase(data)
	data.monster_uses = 3
	state.players[side].monster = data
	var joker := Card.new().setup(54, 0, side)
	joker.id = data.id
	game.add_child(joker)
	joker.spot = Arena.monster_pos(side)
	joker.global_transform = game.monster_home(side)
	joker.lie_down(joker.spot.y)
	game.monsters[side] = joker
	game._count(joker)


## Como fica na tela uma carta oculta dele, que ela nao sabe qual e.
func blank(c: Card) -> void:
	c.id = -1
	c.label = ""
	c.rank = 1
	c._face = Vector2(1, 0)
