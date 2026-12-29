extends Node
## As duas telas de consulta no jogo, com o dedo. O roteiro joga dois turnos de verdade antes de conferir.
##   demo=cemiterio rival=1..3 voce=0..3     o Cemiterio aberto, as duas ordens, e uma magia do oponente que o fecha
##   demo=registro rival=1..3                as 3 linhas, a folha, os filtros, o golpe e a jogada dele com a folha aberta
##   idioma=en                               em ingles

var demo: Demo
var game: Node3D


func run(d: Demo) -> void:
	demo = d
	game = d.game
	demo.finger.visible = false
	Demo.refill(game, [6, 2, 9, 4, 1, 7])
	await demo.wait(0.7)
	demo.mark("jogo")
	for step: Array in [[6, 0, 4], [2, 1, 7], [9, 2, 3]]:
		await demo._drag(step[0], step[1])
		await demo.wait(0.6)
		await demo.foe_plays(step[2], step[1])
		await demo.wait(0.6)
	if game.field[0].has(null) or game.journal.latest.size() < 6:
		push_error("as jogadas nao chegaram as linhas curtas: %d" % game.journal.latest.size())
	if demo.args["demo"] == "registro":
		await _journal()
	else:
		await _graveyard()
	demo.mark("fim")
	print("CONFERE")
	get_tree().quit()


func _fight() -> void:
	game.foe_ready()
	await demo.wait(0.4)
	game.b_ready.press()
	await _until_pick()
	game.script_ranks["picks"] = [0, 0, 0]
	game.picked = 0
	while not game._fighting:
		await get_tree().process_frame


func _until_pick() -> void:
	while game.phase != game.Phase.PICK:
		await get_tree().process_frame
	await demo.wait(0.6)


# ------------------------------------------------------------------ o registro

func _journal() -> void:
	var it: Journal = game.journal
	await _see()
	demo.mark("aberto")
	_audit()
	await demo.wait(1.4)
	await _leave()
	await _fight()
	demo.mark("golpe")
	var told := it.latest.size()
	while game._fighting:
		if it.latest.size() != told:
			push_error("as linhas contaram o golpe antes da hora")
			break
		await get_tree().process_frame
	await _until_pick()
	await demo.wait(0.8)
	if it.latest.size() <= told:
		push_error("o golpe nao entrou nas linhas curtas")
	await _see()
	demo.mark("depois")
	await demo.wait(0.8)
	await _touch(_mid(it.chips[2]))
	await demo.wait(0.8)
	demo.mark("filtro")
	if it.lines.is_empty() or it.lines.any(func(l: Dictionary) -> bool: return int(l.side) == 0):
		push_error("o filtro do oponente deixou passar outra coisa")
	await _touch(_mid(it.chips[0]))
	var before := it.lines.size()
	game.engine.emit("redirect_armed", {"player": 1})      # ele joga com a folha aberta
	await demo.wait(0.3)
	if it.lines.size() != before + 1 or it.sheet.scroll < it.sheet.last() - 1.0:
		push_error("a folha aberta nao recebeu a jogada nova")
	game.engine.events.pop_back()
	await demo.wait(0.5)
	game._close_menus()                                    # uma magia dele fecha tudo
	await get_tree().process_frame
	if it.open or it.catcher.visible or game.reading():
		push_error("o registro nao fechou para a magia dele")
	await demo.wait(0.6)


func _see() -> void:
	var it: Journal = game.journal
	await _touch(it.strip.position + Vector2(300, it.strip.size.y * 0.5))
	await get_tree().process_frame
	if not it.open or not game.reading():
		push_error("tocar nas linhas nao abriu o registro")
		get_tree().quit()
	while it.u < 1.0:
		await get_tree().process_frame


func _leave() -> void:
	var it: Journal = game.journal
	await _touch(_mid(it.close))
	while it.u > 0.0:
		await get_tree().process_frame
	await get_tree().process_frame
	if it.open or it.catcher.visible or game.selected != null:
		push_error("a partida nao voltou como estava")


## Nada faltando e nada inventado: uma linha por acontecimento, e so valores que o motor ja tinha tornado publicos.
func _audit() -> void:
	var source: Array = game.engine.events
	var told := source.filter(func(e: Dictionary) -> bool: return not e.type in Tale.QUIET)
	var all: Array = Tale.tell(source, Kit.NAMES)
	if all.size() != told.size():
		push_error("o registro tem %d linhas para %d acontecimentos" % [all.size(), told.size()])
	var values := RegEx.create_from_string("(10|[2-9JQKA]) de (espadas|copas|ouros|paus)")
	var public := {}   # nome por extenso -> como o motor escreve
	for s in 4:
		for r in ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]:
			public[Tale.card_name(r + CardData.SUITS[s])] = r + CardData.SUITS[s]
	for i in mini(all.size(), told.size()):
		for hit in values.search_all(all[i].text):
			if not public[hit.get_string()] in JSON.stringify(told[i]):
				push_error("valor que o motor nao mostrou: %s" % all[i].text)
	print("REGISTRO %d linhas, %d turnos" % [all.size(), int(source[-1].turn)])


# ------------------------------------------------------------------ o Cemiterio

func _graveyard() -> void:
	var it: Graveyard = game.graveyard
	await _look()
	if not it.cards.is_empty() or not it.none.visible:
		push_error("o Cemiterio vazio mostrou cartas")
	demo.mark("vazio")
	await demo.wait(0.5)
	await _hide()
	_fill(int(demo.args.get("cartas", "24")))
	await _fight()
	while game._fighting:
		if it.open:
			push_error("o Cemiterio abriu no golpe")
		it.unfold()
		await get_tree().process_frame
	await _until_pick()
	await _look()
	demo.mark("aberto")
	await demo.wait(0.9)
	whose()
	for turn in 2:
		var was := it.by_value
		await _touch(_mid(it.order))
		if it.by_value == was:
			push_error("o botao de ordem nao trocou a ordem")
		while it.turned < 1.0:
			await get_tree().process_frame
		_check_order(it)
		demo.mark("ordem")
		await demo.wait(0.9)
	await _swipe(Vector2(540, 1400), Vector2(540, 900))
	await demo.wait(0.5)
	await _hide()
	demo.mark("fechou")
	await _look()
	game._close_menus()                                    # uma magia dele fecha tudo
	await get_tree().process_frame
	if it.open or it.visible and not it.cards.is_empty() or not game.ui.visible or game.rig.cull_mask & 1 == 0 or game.reading():
		push_error("o Cemiterio nao fechou para a magia dele")
	await demo.wait(0.6)


## Toda carta do descarte tem dono, e o monte da mesa mostra o mesmo.
func whose() -> void:
	var it: Graveyard = game.graveyard
	for d: CardData in game.engine.state.discard:
		if not it.whose.has(d.id):
			push_error("ninguem usou %s" % d.label())
	for c: Card in game.grave:
		if c.id >= 0 and it.whose.get(c.id, c.side) != c.side:
			push_error("%s esta com outra cor no monte" % c.label)


func _look() -> void:
	var it: Graveyard = game.graveyard
	var p: Vector2 = game.rig.unproject_position(Arena.GRAVE)
	await demo._glide(p, 0.40)
	game.press(p)
	await demo.wait(0.10)
	game.release(p)
	demo.finger.visible = false
	if not it.open or not game.reading():
		push_error("o toque no monte nao abriu o Cemiterio")
		get_tree().quit()
	while it.u < 1.0:
		await get_tree().process_frame
	if it.cards.size() != game.engine.state.discard.size():
		push_error("o Cemiterio aberto tem %d cartas e as regras, %d" % [it.cards.size(), game.engine.state.discard.size()])


func _hide() -> void:
	var it: Graveyard = game.graveyard
	await _touch(_mid(it.close))
	while it.u > 0.0:
		await get_tree().process_frame
	await get_tree().process_frame
	if it.open or not game.ui.visible or game.selected != null:
		push_error("a partida nao voltou como estava")


## Lido do que esta na tela, da esquerda para a direita e de cima para baixo.
func _check_order(it: Graveyard) -> void:
	var seen: Array = range(it.stacks.size())
	seen.sort_custom(func(a: int, b: int) -> bool:
		var p := it._home(a)
		var q := it._home(b)
		return p.x < q.x if is_equal_approx(p.y, q.y) else p.y < q.y)
	var got: Array = seen.map(func(k: int) -> int: return _rank_of(it.stacks[k][0]))
	var want: Array = []
	var discard := it.inside()
	for i in range(discard.size() - 1, -1, -1):
		if not discard[i].rank in want:
			want.append(discard[i].rank)
	if it.by_value:
		var line: Array = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, CardData.ACE, CardData.JOKER]
		want.sort_custom(func(a: int, b: int) -> bool: return line.find(a) < line.find(b))
	if got != want:
		push_error("ordem errada: %s, devia ser %s" % [got, want])


func _rank_of(c: Card) -> int:
	return CardData.JOKER if c.rank == 54 else CardData.ACE if c.rank == 0 else c.rank + 1


## Cartas de verdade, tiradas do baralho; o monte da mesa mostra as ultimas 12, como no jogo.
func _fill(count: int) -> void:
	var state: MatchState = game.engine.state
	for i in mini(count, state.deck.size() - 2):
		var card: CardData = state.deck[(i * 7) % state.deck.size()]
		var side := 1 if i % 5 in [1, 2] or i % 7 == 3 else 0
		demo._to_grave(Card.face_of(card.rank, card.suit)[0], side)
		var last: CardData = state.discard[-1]
		game.graveyard.whose[last.id] = side
		game.grave[-1].id = last.id
	game._trim_grave()


# ------------------------------------------------------------------ o dedo

func _mid(p: Control) -> Vector2:
	return p.position + p.size * 0.5


func _touch(p: Vector2) -> void:
	await demo._glide(p, 0.32)
	demo._mouse(p, true)
	await demo.wait(0.10)
	demo._mouse(p, false)
	demo.finger.visible = false


func _swipe(a: Vector2, b: Vector2, steps := 24) -> void:
	await demo._glide(a, 0.25)
	demo._mouse(a, true)
	var xf := get_viewport().get_final_transform()
	var last := a
	for i in steps:
		var p := a.lerp(b, (i + 1) / float(steps))
		var e := InputEventMouseMotion.new()
		e.position = xf * p
		e.relative = (p - last) * xf.get_scale()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		demo.finger.position = p
		last = p
		await get_tree().process_frame
	demo._mouse(b, false)
	demo.finger.visible = false
