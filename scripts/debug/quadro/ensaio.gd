extends "res://scripts/debug/magias/ensaio_mao.gd"
## As tres propostas para as magias, numa partida de verdade.
##   demo=quadro opcao=1      Cartas, para jogar com o dedo (2 = Grimorio, 3 = Colunas); voce= e rival= escolhem os personagens
##   demo=quadro opcao=1 modo=video   o roteiro que mostra os quatro itens
##   demo=quadro opcao=1 modo=casos   um retrato de cada situacao, em debug/out/quadro_<opcao>_<caso>.png
##   demo=quadro opcao=1 modo=prova   compara a tela com as regras e prova os gestos (serve com --headless)
##   demo=quadro opcao=1 modo=maratona turns=6   joga sozinho, ao acaso (com --headless)

const FACTS := preload("res://scripts/debug/quadro/fatos.gd")
const WAYS := ["cartas", "livro", "colunas"]

var board: Node
var which := 1


func open(d: Demo) -> void:
	which = clampi(int(d.args.get("opcao", "1")), 1, 3)
	super(d)
	if mode != "" and mode != "maratona":
		game.script_ranks = {"hold": true, "hand": [10, 11, 12, 54, 8, 8, 2, 5]}
	_add.call_deferred()


func _add() -> void:
	while game.ties == null or not game.ties.is_inside_tree():
		await game.get_tree().process_frame
	board = load("res://scripts/debug/quadro/%s.gd" % WAYS[which - 1]).new()
	game.ui.add_child(board)
	board.join(game)


func _ready() -> void:
	while game.phase != game.Phase.DRAW or board == null:
		await get_tree().process_frame
	demo.finger.position = spot
	await calm()
	if mode == "video":
		_caption()
		title.position = Vector2(24, 216 if which == 1 else 112)  # longe dos efeitos da 1 e dos sinais da 3
		title.add_theme_font_size_override("font_size", 40)
		title.size.x = 760
		await _film()
	elif mode == "casos":
		await _shots()
	else:
		await _prove()
	print("CONFERE" if bad == 0 else "FALHOU %d" % bad)
	get_tree().quit()


# ------------------------------------------------------------------------ situacoes

func me() -> PlayerState:
	return game.engine.state.players[0]


func foe() -> PlayerState:
	return game.engine.state.players[1]


## Efeitos em vigor e a ultima magia dele, montados nas regras: Bencao Eterna dele e, se for a vez, a Visao Arcana sua.
func stage(vision := true) -> void:
	var state: MatchState = game.engine.state
	if foe().character == "anjo":
		foe().permanent_bonus = 1
		game.engine.emit("numeral_cast", {"player": 1, "name": game.engine.rules_of(1).numeral_name, "cards": []})
	if vision and me().character == "mago":
		me().vision_until = state.turn


func go_strategy() -> void:
	await strategy()
	await wait(0.6)


## Mostra uma magia pelo jeito desta opcao.
func read(key: String, side := 0) -> void:
	match which:
		1:
			if not board.open:
				await tap(game.panels[side].position + Vector2(90, 40))
				await wait(0.5)
			await tap(board._place(side, FACTS.KEYS.find(key)))
		2:
			if not board.open:
				await tap(board.tab.position + board.tab.size * 0.5)
				await wait(0.3)
			await tap(board._row(side, FACTS.KEYS.find(key)).get_center())
		3:
			if board.pick != [side, key]:
				await tap(board._chip(side, FACTS.KEYS.find(key)).get_center())
	await wait(0.4)


func shut() -> void:
	match which:
		1:
			if board.open:
				await tap(Vector2(540, 1490 + game.vs.y - 1920.0))
		2:
			if board.open:
				await tap(board.tab.position + board.tab.size * 0.5)
		3:
			if not board.pick.is_empty():
				await tap(Vector2(540, 1330))
	await wait(0.4)


# --------------------------------------------------------------------------- prova

func _prove() -> void:
	await _compare("compra")
	for turn_ in 3:
		await go_strategy()
		await _compare("estrategia %d" % turn_)
		if turn_ == 0:
			stage()
			board._read(true)
			await _compare("com efeitos")
			await _gestures()
			await _compare("depois dos gestos")
		break
	await _all_heroes()


## Cada numero e cada luz, contra as regras.
func _compare(where: String) -> void:
	await wait(0.3)
	var legal: Array = game.engine.legal_actions(0)
	for key: String in FACTS.KEYS:
		var can := legal.any(func(a: Dictionary) -> bool:
			return a.type == "numeral" if key == "N" else a.type == "monster" if key == "M" else a.type == "magic" and me().find_in_hand(int(a.card)).rank == FACTS.RANKS[key])
		need(board.mine[key].ready == can, "%s: %s diz %s e as regras %s" % [where, key, board.mine[key], can])
		need((board.mine[key].why == "Dá para usar agora") == can, "%s: %s explica '%s'" % [where, key, board.mine[key].why])
	for c: Card in game.hand:
		var can := legal.any(func(a: Dictionary) -> bool: return a.type == "magic" and int(a.card) == c.id)
		need(board.hot.has(c.id) == can, "%s: a estrela da carta %s" % [where, c.rank])
	for p in 2:
		var cast: Array = game.engine.events.filter(func(e: Dictionary) -> bool: return e.type in ["magic_cast", "monster_activated", "numeral_cast"] and int(e.player) == p)
		need(board.used[p].get("name", "") == ("" if cast.is_empty() else cast[-1].name), "%s: a ultima de %d diz %s" % [where, p, board.used[p]])
	var s: MatchState = game.engine.state
	var wants := 0
	for ps: PlayerState in s.players:
		wants += int(ps.permanent_bonus > 0) + int(ps.vision_until >= s.turn) + int(ps.rage_until >= s.turn) + int(ps.hand_bonus > 0) + int(ps.horizontal_bonus > 0) + int(not ps.protected_slots.is_empty()) + int(ps.redirect_discard)
	need(board.active.size() == wants, "%s: %d efeitos na tela e %d nas regras" % [where, board.active.size(), wants])


## Le as dez, fecha, e a mao continua como era.
func _gestures() -> void:
	for side in 2:
		for key: String in FACTS.KEYS:
			await read(key, side)
			need(board.said.get("nome", "") == board.facts.spell(side, key), "%s de %d nao abriu: %s" % [key, side, board.said.get("nome")])
			need(board.said.get("quando", "") == board.facts.when(side, key), "%s de %d sem o quando" % [key, side])
	await shut()
	need(game.holder.visible and game.selected == null and game.marked.is_empty() and game.dragging == null and game._held.is_empty(), "fechar deixou algo preso")
	need(board.pick.is_empty() if which == 3 else not board.open, "nao fechou")
	# Segurar a magia na mao le ela; soltar nao a usa.
	var q: Card = game.hand.filter(func(c: Card) -> bool: return c.rank == 11)[0]
	await touch(at(q))
	await wait(1.3)
	need(board.said.get("nome", "") == board.facts.spell(0, "Q"), "segurar o Q nao o leu: %s" % board.said.get("nome"))
	lift()
	await wait(0.6)
	await shut()
	need(q in game.hand and game.selected == null and game._held.is_empty() and game.keywords._open == null, "segurar o Q deixou algo preso")
	# O toque curto continua levantando a magia, e o arraste para o lado a muda de lugar.
	await tap(at(q))
	await wait(0.3)
	need(game.selected == q or game._lit.is_empty(), "o toque curto nao levantou o Q")
	game.selected = null
	await wait(0.4)
	var i: int = game.hand.find(q)
	await touch(at(q))
	await wait(0.45 if which == 2 else 0.8)
	await glide(Vector2(150, 1650.0 + game.vs.y - 1920.0), 0.8)
	await wait(0.2)
	lift()
	await wait(0.6)
	need(game.hand.find(q) < i, "a magia nao mudou de lugar")
	game.ties.set_auto(true)
	await wait(0.5)
	# E jogar uma carta comum tambem.
	var c := one(3)
	await touch(at(c))
	await glide(game.rig.unproject_position(Arena.slot_pos(0, 1)) - game.lift(), 0.45)
	await wait(0.1)
	lift()
	await wait(0.5)
	await calm()
	need(not me().field[1].is_empty(), "arrastar nao jogou a carta")


## Os textos de todos os personagens existem e cabem.
func _all_heroes() -> void:
	for id: String in Characters.IDS:
		for p in 2:
			var was: String = game.engine.state.players[p].character
			game.engine.state.players[p].character = id
			for key: String in FACTS.KEYS:
				need(board.facts.text(p, key).length() > 10 and board.facts.when(p, key) != "" and board.facts.spell(p, key) != "", "%s %s sem texto" % [id, key])
			game.engine.state.players[p].character = was


# -------------------------------------------------------------------------- retratos

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://debug/out/quadro_%d_%s.png" % [which, name])


func _shots() -> void:
	await go_strategy()
	stage()
	board._read(true)
	await wait(0.5)
	await snap("parado")
	await read("N", 1)
	await wait(0.4)
	await snap("dele")
	await read("K")
	await wait(0.4)
	await snap("sua")
	await shut()
	await touch(at(game.hand.filter(func(c: Card) -> bool: return c.rank == 11)[0]))
	await wait(1.4)
	await snap("segura")
	lift()
	await wait(0.6)
	await shut()
	var q: Card = game.hand.filter(func(c: Card) -> bool: return c.rank == 10)[0]
	me().find_in_hand(q.id).revealed = true
	q.revealed = true
	await wait(0.8)
	await touch(at(q))
	await wait(2.9 if which == 2 else 1.4)
	await snap("selo")
	lift()
	await wait(0.6)
	await shut()
	# Os textos mais compridos.
	me().character = "besta"
	board._read(true)
	await read("N")
	await wait(0.4)
	await snap("longo")


# ----------------------------------------------------------------------------- video

func _film() -> void:
	say("Na Compra: o que dá para usar agora")
	await wait(2.0)
	say(["", "Segurar a magia: o que ela faz", "Segurar a magia: o livro abre nela", "Segurar a magia: o texto abre ao lado"][which])
	await _hold_read(10, 2.6)
	await _hold_read(12, 2.4)
	await shut()
	await strategy()
	say("Na Estratégia, outras se acendem")
	await wait(2.4)
	var magic: Card = game.hand.filter(func(c: Card) -> bool: return c.rank == 10)[0]
	say("Usando o J")
	await touch(at(magic))
	await glide(game.rig.unproject_position(game.foe_hand[4].global_position) + Vector2(0, 150), 0.7)
	await wait(0.35)
	lift()
	await wait(1.0)
	await calm()
	await wait(0.6)
	stage()
	board._read(true)
	say(["", "Efeitos em vigor, no alto", "Efeitos em vigor: no pé do livro", "Efeitos em vigor: na própria magia, com quanto duram"][which])
	if which == 2:
		await read("N")
	await wait(2.8)
	say(["", "Tocar no painel: as magias dos dois", "As magias dos dois; a fita marca a última usada", "Tocar num sinal lê; o anel marca a última usada"][which])
	await read("J")
	await wait(2.2)
	await read("N", 1)
	await wait(2.4)
	await read("Q", 1)
	await wait(1.8)
	await read("M")
	await wait(1.8)
	await shut()
	say("O resto da mão continua igual")
	var c := one(3)
	await touch(at(c))
	await glide(game.rig.unproject_position(Arena.slot_pos(0, 0)) - game.lift(), 0.6)
	await wait(0.1)
	lift()
	await wait(1.0)
	await calm()
	await wait(1.6)


func _hold_read(rank: int, time: float) -> void:
	await touch(at(game.hand.filter(func(c: Card) -> bool: return c.rank == rank)[0]), 0.5)
	await wait(1.0 + time)
	lift()
	await wait(0.6)
	if which == 2:
		await shut()
