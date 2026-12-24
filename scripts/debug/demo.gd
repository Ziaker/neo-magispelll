class_name Demo
extends CanvasLayer
## Roteiros de gravacao: um dedo virtual joga sozinho e cada roteiro vira um video.
##
## demo=turno                      turno inteiro, com as 3 visoes, as 3 + 3 versoes e golpes de 3, 10 e 20
## demo=giro                       o Giro nos tres slots com tres forcas, e revelado com 5, 8 e 10
## demo=partida                    um turno inteiro com a carta presa e o combate
## demo=regras                     dois turnos contra a IA, com devolver, trocar, reforco e Pronto
## demo=par launch=0 landing=2     voce e a Besta lancam uma carta com essa combinacao
## demo=golpe a=10+10 b=9          so o golpe, com os valores dados (1 = slot vazio)
## demo=besta                      todas as acoes da Besta
## demo=pronta antes=1             a Besta fica pronta, com voce ainda jogando ou ja esperando (antes=1)
## demo=compra json=<arquivo>      a mao cheia e a reposicao de 3 cartas; o json vai para o Motion Lens
## demo=as json=<arquivo>         o As copia um 8 da mao, um 5 oculto na mesa, com reforco, e a Besta faz o dela
## demo=jota json=<arquivo>       o J do Mago revela uma carta da Besta, arrastado, e depois a descarta, com dois toques
## demo=jota_dela foe=mago json=   o mesmo, com o J do oponente contra a sua mao
## demo=virada                     um combate curto e a Compra do turno seguinte
## demo=volta                      so uma carta do campo voltando para a mao
##
## Com foto=<arquivo.jpg> nao precisa gravar: uma folha com 24 quadros sai pronta e o jogo fecha. em=<marca>
## diz onde comeca (a primeira, se faltar) e cada=<n>, de quantos em quantos quadros.
## demo=maratona turns=12          joga sozinho, ao acaso, para achar travamentos (rode com --headless)

var game: Node3D                 ## main.gd
var args := {}
var finger := Control.new()
var _sheet: Image
var _swaps := {}                 ## cada Redesenho que tocou: de quem e o Q, de que mao vem a carta, de quem e o slot
var _countered := [0, 0]         ## na maratona: magias anuladas por voce e pelo oponente
var _shots := -1                 ## quantas fotos ja foram; -1 = ainda nao comecou
var _since := 0


func setup(main: Node3D, options: Dictionary) -> Demo:
	game = main
	args = options
	layer = 5
	seed(7)
	if args.has("semente"):
		seed(int(args["semente"]))
	if args["demo"] != "maratona":
		game.script_ranks = {"hold": true, "hand": [2, 6, 9, 9, 4, 1, 7, 3], "picks": [0, 1, 2]}
	if args["demo"] in ["compra", "as", "jota", "jota_dela", "reacao", "rainha", "rainha_dela"]:
		game.script_ranks = {"hold": true}
	if args["demo"] == "regras":
		game.script_ranks = {"hand": [2, 6, 9, 5, 4, 1, 7, 3]}
	if args["demo"] == "golpe":
		game.script_ranks["fight"] = true
	return self


func _ready() -> void:
	finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finger.draw.connect(func():
		finger.draw_circle(Vector2.ZERO, 44, Color(1, 1, 1, 0.45 if game.pointer_down else 0.22))
		finger.draw_arc(Vector2.ZERO, 44, 0, TAU, 40, Color(1, 1, 1, 0.9), 4.0, true))
	finger.position = Vector2(760, 1540)
	finger.visible = false
	add_child(finger)
	call("as_copia" if args["demo"] == "as" else args["demo"])


func _process(_delta: float) -> void:
	finger.queue_redraw()


## Instante do video em que algo comeca, para extrair os quadros depois.
func mark(what: String) -> void:
	if args.has("foto") and _shots < 0 and args.get("em", what) == what:
		_shots = 0
		RenderingServer.frame_post_draw.connect(_shoot)
	print("MARK %s %d" % [what, Engine.get_process_frames()])


func _shoot() -> void:
	_since += 1
	if _shots >= 24 or (_since - 1) % int(args.get("cada", 4)) != 0:
		return
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(270, 480, Image.INTERPOLATE_LANCZOS)
	if _sheet == null:
		_sheet = Image.create(270 * 8, 480 * 3, false, Image.FORMAT_RGB8)
	_sheet.blit_rect(image, Rect2i(0, 0, 270, 480), Vector2i(_shots % 8 * 270, _shots / 8 * 480))
	_shots += 1
	if _shots == 24:
		_sheet.save_jpg(args["foto"], 0.9)
		get_tree().quit()


func wait(t: float) -> void:
	await game.fx.wait(t)


func _until_strategy() -> void:
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame


# --------------------------------------------------------------------- dedo

func _glide(to: Vector2, time: float) -> void:
	finger.visible = true
	var tw := create_tween()
	tw.tween_method(func(p: Vector2):
		finger.position = p
		if game.pointer_down:
			game.drag(p), finger.position, to, time).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _hand_point(rank: int) -> Vector2:
	for c: Card in game.hand:
		if c.rank == rank:
			return game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0))
	return Vector2.ZERO


func _slot_point(s: int) -> Vector2:
	return game.rig.unproject_position(Arena.slot_pos(0, s))


func _drag(rank: int, s: int) -> void:
	await _glide(_hand_point(rank), 0.35)
	game.press(finger.position)
	await _glide(_slot_point(s) - game.lift(), 0.50)
	await wait(0.10)
	_let_go()


## Solta e some da tela, para nao tapar a jogada.
func _let_go() -> void:
	game.release(finger.position)
	finger.visible = false


func _tap(at: Vector2) -> void:
	await _glide(at, 0.32)
	game.press(finger.position)
	await wait(0.08)
	_let_go()


func _push(b: Plate) -> void:
	await _glide(b.position + b.size * 0.5, 0.32)
	game.pointer_down = true
	b.press()
	await wait(0.10)
	game.pointer_down = false
	finger.visible = false


## A Besta pensa um pouco antes de jogar.
func _ponder() -> void:
	game.enemy.stay("look")
	await wait(1.0)


# ----------------------------------------------------------------- roteiros

func turno() -> void:
	await _until_strategy()
	mark("inclinada")
	await _drag(2, 0)
	mark("lanca1")
	await wait(0.9)
	await _ponder()
	mark("foe1")
	await foe_plays(1, 0)
	await wait(0.5)
	game.pick_versions((game.launch + 1) % 3, game.landing)
	game.pick_versions(game.launch, (game.landing + 1) % 3)
	await _tap(_hand_point(6))
	await wait(0.15)
	await _tap(_slot_point(1))
	mark("lanca2")
	await wait(1.0)
	await _ponder()
	mark("foe2")
	await foe_plays(9, 1)
	await wait(0.4)
	game.next_view()
	game.pick_versions((game.launch + 1) % 3, game.landing)
	game.pick_versions(game.launch, (game.landing + 1) % 3)
	await wait(0.4)
	mark("baixa")
	await _drag(9, 2)
	mark("lanca3")
	await wait(1.0)
	await _ponder()
	mark("foe3")
	await foe_plays(8, 2)
	await wait(0.4)
	game.next_view()
	game.pick_versions(game.launch, (game.landing + 1) % 3)
	game.pick_versions(game.launch, (game.landing + 1) % 3)
	await wait(0.35)
	mark("alta")
	await _drag(9, 2)
	mark("reforco")
	await wait(1.5)
	game.next_view()
	await wait(0.5)
	game.foe_ready()
	await _push(game.b_ready)
	for s in 3:
		while game.phase != game.Phase.PICK and game.field[0][s] != null:
			await get_tree().process_frame
		if game.phase == game.Phase.PICK:  # a ultima carta sai sozinha
			await _tap(_slot_point(s))
		mark("golpe%d" % (s + 1))
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	await wait(0.3)
	get_tree().quit()


## Puxa a carta na direcao do slot. "speed" em pixels por segundo; 0 = leva ate a mesa e solta parado.
func _flick(rank: int, s: int, speed: float) -> void:
	await _glide(_hand_point(rank), 0.35)
	game.press(finger.position)
	var from := finger.position
	var to := _slot_point(s)
	if speed == 0.0:
		await _glide(to, 0.45)
		await wait(0.30)
	else:
		var going := 0.0
		while going < 0.14:
			await get_tree().process_frame
			going += get_process_delta_time()
			finger.position = from + (to - from).normalized() * speed * going
			game.drag(finger.position)
	mark("solta_%d_%d_%d" % [rank, s, int(speed)])
	_let_go()


func giro() -> void:
	await _until_strategy()
	for speed in [0.0, 1900.0, 3600.0]:
		for s in 3:
			await _again([[2, 6, 9, 4, 1, 7, 5, 3], s])
			await _flick([6, 9, 4][s], s, speed)
			await wait(1.0)
	for shown in [[4, 0], [7, 1], [9, 2]]:
		await _again([[2, 6, shown[0], 3, 8, 1, 1, 5], shown[1]])
		for c: Card in game.hand:
			if c.rank == shown[0]:
				c.revealed = true
		await _flick(shown[0], shown[1], 2600.0)
		await wait(1.2)
	get_tree().quit()


func _again(info: Array) -> void:
	refill(game, info[0])
	await wait(0.6)


## Mesa limpa e mao nova, tambem no motor de regras. Valores como em Card.rank.
static func refill(main: Node3D, ranks: Array) -> void:
	var me: PlayerState = main.engine.state.players[0]
	for c: Card in main.hand:
		c.queue_free()
	main.hand.clear()
	for s in 3:
		main.engine.state.deck.append_array(me.field[s].clear())
		for row in [main.field, main.extra]:
			if row[0][s] != null:
				row[0][s].queue_free()
				row[0][s] = null
	rig(main.engine, 0, ranks)
	main._fill(me.hand)


## Troca a mao de um jogador pelas cartas com estes valores, tiradas do baralho.
static func rig(engine: MatchEngine, p: int, ranks: Array) -> void:
	var state := engine.state
	var ps := state.players[p]
	state.deck.append_array(ps.hand)
	ps.hand.clear()
	for r: int in ranks:
		var found := state.deck.filter(func(c: CardData) -> bool: return Card.face_of(c.rank, c.suit)[0] == r)
		if found.is_empty():
			push_error("nao ha mais carta %d no baralho" % r)
			continue
		state.deck.erase(found[0])
		ps.hand.append(found[0])


## A Besta joga a carta que o roteiro pede. Se ela nao a tem, troca uma da mao pela do baralho.
func foe_plays(rank: int, slot: int) -> void:
	var state: MatchState = game.engine.state
	var ps := state.players[1]
	var same := func(c: CardData) -> bool: return c.rank == rank + 1
	if not ps.hand.any(same):
		var card: CardData = state.deck.filter(same)[0]
		state.deck.erase(card)
		state.deck.append(ps.hand.pop_back())
		ps.hand.append(card)
	await game.foe_throws({"type": "play", "player": 1, "card": ps.hand.filter(same)[0].id, "slot": slot, "horizontal": false})


func partida() -> void:
	await _until_strategy()
	await wait(0.5)
	for step in [[2, 0, 0.0, 1], [6, 1, 1900.0, 9], [9, 2, 3600.0, 8]]:
		await _flick(step[0], step[1], step[2])
		await wait(0.9)
		await _ponder()
		mark("besta")
		await foe_plays(step[3], step[1])
		await wait(0.5)
	await _flick(4, 1, 2600.0)
	mark("reforco")
	await wait(1.4)
	game.foe_ready()
	await _push(game.b_ready)
	for s in 3:
		while game.phase != game.Phase.PICK and game.field[0][s] != null:
			await get_tree().process_frame
		if game.phase == game.Phase.PICK:  # a ultima carta sai sozinha
			await _tap(_slot_point(s))
		mark("golpe%d" % (s + 1))
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	await wait(0.6)
	get_tree().quit()


func regras() -> void:
	await _until_strategy()
	await _flick(2, 0, 1900.0)
	await wait(0.8)
	await _tap(_slot_point(0))
	mark("botoes")
	await wait(0.7)
	await _push(game.b_back)
	mark("devolve")
	await wait(0.9)
	await _flick(6, 1, 1900.0)
	await wait(0.8)
	await _tap(_slot_point(1))
	await wait(0.5)
	await _push(game.b_swap)
	mark("troca")
	await wait(0.5)
	await _tap(_hand_point(9))
	await wait(1.2)
	await _flick(4, 1, 2600.0)
	mark("reforco")
	await wait(0.9)
	await _flick(6, 2, 3000.0)
	await wait(0.9)
	await _push(game.b_ready)
	mark("pronto")
	await _fights()
	mark("turno2")
	await wait(0.4)
	for s in 3:
		var best: Card = game.hand.reduce(func(a, b): return a if a.value() > b.value() else b)
		await _flick(best.rank, s, 2400.0)
		await wait(0.8)
	await _push(game.b_ready)
	mark("pronto2")
	await _fights()
	await wait(0.8)
	get_tree().quit()


## Escolhe os slots com carta, da esquerda para a direita, ate o turno acabar.
func _fights() -> void:
	var turn: int = game.turn
	while game.turn == turn:
		if game.phase == game.Phase.PICK:
			var s: int = [0, 1, 2].filter(func(i): return game.field[0][i] != null)[0]
			await _tap(_slot_point(s))
			mark("escolhe%d" % s)
		await get_tree().process_frame
	await _until_strategy()


func par() -> void:
	_lay(5, 1, 0, false)
	_lay(4, 0, 2, false)
	await _until_strategy()
	await _drag(6, 1)
	mark("voce")
	await wait(1.25)
	await game.enemy.calm()
	mark("besta")
	await foe_plays(9, 1)
	await wait(0.9)
	get_tree().quit()


## antes=1: voce ja estava pronto quando ela bate, e o combate vem logo depois.
func pronta() -> void:
	await _until_strategy()
	refill(game, [2, 6, 9, 5, 4, 1, 7, 3])
	for s in 2:
		game._try_place(game.hand[3], s)
		await foe_plays(4 + s, s)
	await wait(0.8)
	if args.has("antes"):
		game.b_ready.press()
		await wait(0.4)
	mark("pronta")
	game.foe_ready()
	await wait(3.0)
	get_tree().quit()


func compra() -> void:
	while game._deals.is_empty():
		await get_tree().process_frame
	mark("mao_cheia")
	var rows := {}
	await _watch(rows, "cheia")
	await _until_strategy()
	await wait(0.5)
	# Turno seguinte: cada um gastou 3 cartas, e as regras voltam para a Compra.
	var state: MatchState = game.engine.state
	for p in 2:
		for i in 3:
			state.discard.append(state.players[p].hand.pop_at(1))
		state.players[p].ready = false
	for i in 3:
		game.hand.pop_at(1).queue_free()
		game.foe_hand.pop_back().queue_free()
	game._sync()
	await wait(0.6)
	state.phase = MatchState.Phase.DRAW
	game.phase = game.Phase.BUSY
	game._update_ready()
	mark("repor")
	game._draw_phase(0.4)
	await _watch(rows, "repor")
	await _until_strategy()
	print("MAOS ", game.hand.size(), " ", game.foe_hand.size(), " PAINEL ", game.panels[0].hand, " ", game.panels[1].hand)
	await wait(0.6)
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


func as_copia() -> void:
	await _until_strategy()
	refill(game, [2, 0, 6, 7, 4, 1, 0, 3])
	game._try_place(game.hand[4], 1)
	await wait(1.2)
	game._try_place(game.hand[4], 1)
	await wait(1.6)
	var rows := {}
	_follow(rows)
	for go: Array in [["mao", 1, game.hand[3]], ["mesa", 4, game.field[0][1]]]:
		await _glide(game.rig.unproject_position(game.hand[go[1]].global_transform * Vector3(-0.22, 0.25, 0)), 0.35)
		game.press(finger.position)
		mark(go[0])
		var to: Card = go[2]
		await _glide(game.rig.unproject_position(to.global_position) + Vector2(0, 90), 0.45)
		await wait(0.10)
		_let_go()
		await _stamped(to)
	var foe: MatchState = game.engine.state
	rig(game.engine, 1, [5, 0, 2, 9, 3, 1, 4, 6])
	mark("besta")
	game.foe_copies({"type": "ace", "player": 1, "card": foe.players[1].hand[1].id, "target": foe.players[1].hand[3].id})
	await wait(0.3)
	await _stamped(null)
	game.foe_open = game.FOE_OPEN
	await wait(0.9)
	mark("lanca")
	await game.foe_throws({"type": "play", "player": 1, "card": foe.players[1].hand[1].id, "slot": 0, "horizontal": false})
	await wait(0.6)
	print("AS ", game.hand.map(func(c): return c.value()), " ", game.foe_hand.map(func(c): return c.label))
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


func _stamped(ref: Card) -> void:
	if ref != null and game._held.is_empty():
		push_error("o As nao copiou")
	while not game._held.is_empty():
		await get_tree().process_frame
	await wait(0.6)


## Anota o caminho de cada As carimbado, trecho a trecho, para o Motion Lens.
func _follow(rows: Dictionary) -> void:
	while true:
		for c: Card in game._held:
			var stamp: Stamp = game._held[c]
			if c != stamp._ace or stamp._t >= Stamp.END:
				continue
			var track: Array = rows.get_or_add("%d_%s" % [c.id, stamp.part], [])
			track.append(_row(track.size() / 60.0, game.rig.goal * stamp.pose, c.bend()))
		await get_tree().process_frame


func _row(t: float, xf: Transform3D, bend: float) -> Dictionary:
	var b := xf.basis
	var p := xf.origin
	var px: Vector2 = game.rig.px_from(game.rig.goal, p)
	return {"t": t, "px": [px.x, px.y], "pos": [p.x, p.y, p.z], "base": [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z], "corpo": [1.0, 1.0], "bend": bend}


func jota() -> void:
	await _until_strategy()
	refill(game, [2, 10, 6, 7, 4, 10, 0, 3])
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	var target: Card = game.foe_hand[5]
	mark("revela")
	await _glide(_hand_point(10), 0.35)
	game.press(finger.position)
	await _glide(_over(target) + Vector2(0, 230), 0.60)
	await wait(0.10)
	_let_go()
	await _spelled(target, true)
	mark("descarta")
	await _tap(_hand_point(10))
	await wait(0.5)
	await _tap(_over(target))
	await _spelled(target, false)
	print("JOTA ", game.hand.size(), " ", game.foe_hand.size(), " CEMITERIO ", game.grave.map(func(c): return c.rank))
	await wait(0.6)
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


func jota_dela() -> void:
	await _until_strategy()
	refill(game, [2, 5, 6, 7, 4, 1, 0, 3])
	rig(game.engine, 1, [5, 10, 2, 9, 3, 10, 4, 6])
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	var target: Card = game.hand[5]
	for go in ["revela", "descarta"]:
		mark(go)
		await wait(0.3)
		var magic: CardData = game.engine.state.players[1].hand.filter(func(c): return c.rank == CardData.JACK)[0]
		game.foe_casts({"type": "magic", "player": 1, "card": magic.id, "target": target.id})
		while game._spell != null:
			await get_tree().process_frame
		if game.hand.has(target) != (go == "revela"):
			push_error("o J fez o contrario")
		check()
		await wait(0.8)
	print("JOTA ", game.hand.size(), " ", game.foe_hand.size(), " CEMITERIO ", game.grave.map(func(c): return c.rank))
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


## O painel de opcoes: liga uma reacao por fase e a pausa de 2 s.
func opcoes() -> void:
	await _until_strategy()
	await wait(0.6)
	mark("abre")
	await _push(game.b_options)
	await wait(1.0)
	game._on_option(4, 1)
	await wait(0.8)
	game._on_option(5, 2)
	await wait(1.6)
	mark("fim")
	get_tree().quit()


## Um J anulado: o seu ou, com foe=mago, o do oponente. Com "passa", ninguem reage e o efeito acontece.
func reacao() -> void:
	await _until_strategy()
	refill(game, [2, 10, 6, 7, 4, 1, 0, 3])
	rig(game.engine, 1, [5, 10, 2, 9, 3, 1, 4, 6])
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	var passes := args.has("passa")
	var target: Card
	mark("magia")
	if game.foe_mago:
		target = game.hand[2]
		var magic: CardData = game.engine.state.players[1].hand.filter(func(c): return c.rank == CardData.JACK)[0]
		game.foe_casts({"type": "magic", "player": 1, "card": magic.id, "target": target.id})
		while not (game._spell is Voice and not game._spell.options.is_empty()):
			await get_tree().process_frame
		if not passes:
			await wait(0.7)
			await _tap(_hand_point(10))
	else:
		game.script_ranks["pass" if passes else "react"] = true
		target = game.foe_hand[5]
		await _glide(_hand_point(10), 0.35)
		game.press(finger.position)
		await _glide(_over(target) + Vector2(0, 230), 0.60)
		await wait(0.10)
		_let_go()
	await _spelled(target, true)
	if target.revealed != passes or game.grave.size() != (1 if passes else 2):
		push_error("a reacao fez o contrario")
	mark("fim")
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


## Onde a carta da Besta vai estar com o leque aberto.
func _over(c: Card) -> Vector2:
	var was: float = game.foe_open
	game.foe_open = 1.0
	var at: Vector2 = game.rig.unproject_position(game._foe_xf(game.foe_hand.find(c), game.foe_hand.size()).origin)
	game.foe_open = was
	return at


func _spelled(target: Card, stays: bool) -> void:
	if game._spell == null:
		push_error("o J nao saiu")
	while game._spell != null:
		await get_tree().process_frame
	if (game.hand + game.foe_hand).has(target) != stays:
		push_error("o J fez o contrario")
	check()
	await wait(0.8)


## Anota o caminho do J, das runas e da carta atingida, trecho a trecho, para o Motion Lens.
func _orbiting(rows: Dictionary) -> void:
	var cast := 0
	var last: Node
	while true:
		if game._spell != null:
			if game._spell != last:
				cast += 1
				last = game._spell
			for part: String in last.tracks:
				var track: Array = rows.get_or_add("%d_%s" % [cast, part], [])
				track.append(_row(track.size() / 60.0, game.rig.goal * last.tracks[part], 0.0))
		await get_tree().process_frame


## Uma carta do baralho ja no slot, para as regras e para a tela.
func _seat(rank: int, side: int, s: int, shown: bool) -> Card:
	var state: MatchState = game.engine.state
	var card: CardData = state.deck.filter(func(c: CardData) -> bool: return Card.face_of(c.rank, c.suit)[0] == rank)[0]
	state.deck.erase(card)
	card.revealed = shown
	state.players[side].field[s].main = card
	_lay(rank, side, s, false)
	var c: Card = game.field[side][s]
	c.id = card.id
	c.become(card.label())
	c.revealed = shown
	c.conceal(not shown)
	c.global_transform = game.slot_xf(side, s, false, shown)
	return c


## Mostra uma carta da mao dela, como se um J ja a tivesse revelado.
func _expose(i: int) -> Card:
	var card: CardData = game.engine.state.players[1].hand[i]
	card.revealed = true
	var c: Card = game.foe_hand[i]
	c.id = card.id
	c.become(card.label())
	c.revealed = true
	c.conceal(false)
	return c


func _redrawn(own: int, s: int, came: Card, left: Card) -> void:
	if game._spell == null:
		push_error("o Q nao saiu")
	while game._spell != null:
		await get_tree().process_frame
	if game.field[own][s] != came or not (game.hand if own == 0 else game.foe_hand).has(left) or not came.revealed:
		push_error("o Q trocou errado")
	check()
	await wait(0.8)


## O Q por toque: a sua numeral no slot dela e, depois, uma revelada da mao dela no seu slot oculto.
func rainha() -> void:
	await _until_strategy()
	refill(game, [2, 11, 6, 7, 1, 11, 4, 3])
	rig(game.engine, 1, [5, 11, 2, 9, 3, 1, 4, 6])
	var theirs := _seat(9, 1, 1, true)
	var mine := _seat(8, 0, 2, false)
	var shown := _expose(5)
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	mark("escolha")
	await _tap(_hand_point(11))
	await wait(0.4)
	print("ACESAS ", game._lit.size())
	var pick: Card = game.hand.filter(func(c): return c.rank == 1)[0]
	await _tap(_hand_point(1))
	await wait(0.4)
	print("SLOTS ", game._lit.size())
	mark("slot")
	await _tap(game.rig.unproject_position(theirs.global_position))
	if args.has("reage"):
		game.script_ranks["react"] = true
		while game.grave.size() < 2:
			await get_tree().process_frame
		await wait(0.8)
		if game.field[1][1] != theirs or not game.hand.has(pick):
			push_error("o Q anulado trocou")
		check()
		get_tree().quit()
		return
	while not game._spell is Redraw:
		await get_tree().process_frame
	mark("troca")
	await _redrawn(1, 1, pick, theirs)
	mark("segunda")
	await _tap(_hand_point(11))
	await wait(0.4)
	await _tap(_over(shown))
	await wait(0.4)
	await _tap(game.rig.unproject_position(mine.global_position))
	while not game._spell is Redraw:
		await get_tree().process_frame
	mark("troca2")
	await _redrawn(0, 2, shown, mine)
	_store(rows)


## O Q do oponente: uma oculta da mao dele no seu slot revelado e, depois, outra no proprio slot oculto.
func rainha_dela() -> void:
	await _until_strategy()
	refill(game, [2, 11, 6, 7, 4, 1, 0, 3])
	rig(game.engine, 1, [5, 11, 2, 9, 3, 11, 4, 6])
	var mine := _seat(8, 0, 1, true)
	var theirs := _seat(1, 1, 2, false)
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	for go in [[0, 1, mine, "dela"], [1, 2, theirs, "dela2"]]:
		mark(go[3])
		var cards: Array = game.engine.state.players[1].hand
		var magic: CardData = cards.filter(func(c): return c.rank == CardData.QUEEN)[0]
		var numeral: CardData = cards.filter(func(c): return c.is_numeral())[0]
		game.foe_redraws({"type": "magic", "player": 1, "card": magic.id, "target_player": go[0], "slot": go[1], "numeral": numeral.id})
		if args.has("reage"):
			while not (game._spell is Voice and not game._spell.options.is_empty()):
				await get_tree().process_frame
			mark("reacao")
			await wait(0.7)
			await _tap(_hand_point(11))
			await wait(2.5)
			if game.field[0][1] != mine or game.grave.size() != 2:
				push_error("o Q anulado trocou")
			check()
			get_tree().quit()
			return
		while not game._spell is Redraw:
			await get_tree().process_frame
		mark("troca" if go[0] == 0 else "troca2")
		await _redrawn(go[0], go[1], game._spell._fresh, go[2])
	_store(rows)


func _store(rows: Dictionary) -> void:
	mark("fim")
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


func virada() -> void:
	await _until_strategy()
	refill(game, [2, 6, 9, 5, 4, 1, 7, 3])
	game._try_place(game.hand[3], 1)
	await foe_plays(4, 1)
	await wait(0.6)
	game.b_ready.press()
	game.foe_ready()
	while game._deals.is_empty():
		if game.phase == game.Phase.PICK:
			await _tap(_slot_point(1))
		await get_tree().process_frame
	mark("compra")
	await _until_strategy()
	await wait(0.6)
	get_tree().quit()


## Grava cada trecho do voo de cada carta da Compra, sem as paradas de proposito entre um e outro.
func _watch(rows: Dictionary, what: String) -> void:
	var deals: Dictionary = game._deals.duplicate()
	var gone := {}
	while gone.size() < deals.size():
		for c: Card in deals:
			if gone.has(c):
				continue
			var d: Dictionary = deals[c]
			var t: float = game._time - d.t0
			var part := "maco" if t <= game.DEAL_PACK else "leque" if c.side == 1 or t <= game.DEAL_PACK + 0.35 + 0.04 * d.o else ""
			if c.side == 0 and t >= game.DEAL_DROP + 0.03 * d.o:
				part = "mao"
			if not game._deals.has(c):
				gone[c] = true
			if part == "":
				continue
			var name := "%s_%s_%d_%s" % [what, "voce" if c.side == 0 else "besta", d.o, part]
			var track: Array = rows.get_or_add(name, [])
			track.append(_row(track.size() / 60.0, c.global_transform, c.bend()))
		await get_tree().process_frame


func volta() -> void:
	await _until_strategy()
	refill(game, [2, 6, 9, 5, 4, 1, 7, 3])
	await wait(0.4)
	game._try_place(game.hand[3], 0)
	while game._flying > 0:
		await get_tree().process_frame
	game._open_choice(0, false)
	mark("volta")
	game.b_back.press()


func golpe() -> void:
	game.enemy.visible = false
	for side in 2:
		var values: PackedStringArray = args[["a", "b"][side]].split("+")
		for i in values.size():
			if int(values[i]) > 1:
				_lay(int(values[i]) - 1, side, 1, i > 0)
	for s in [0, 2]:  # os vizinhos de slot: o duelo tem de passar na frente deles
		_lay(4, 0, s, false)
		_lay(5, 1, s, false)
	game._status("Combate")
	await wait(1.0)
	mark("golpe")
	var totals := [0, 1].map(func(side): return maxi(1, [game.field, game.extra].reduce(func(sum, row): return sum + (row[side][1].value() if row[side][1] != null else 0), 0)))
	await game._clash(1 if game.field[0][1] != null else -1, 1 if game.field[1][1] != null else -1, totals)
	await wait(0.35)
	get_tree().quit()


## Todas as acoes, uma por vez, com o nome na faixa.
func besta() -> void:
	finger.visible = false
	await _until_strategy()
	for step in [["idle", "à espreita", 4.0], ["look", "pensando", 2.6], ["react", "susto", 1.3]]:
		mark(step[0])
		game.l_phase.text = "Besta: " + step[1]
		if step[0] == "react":
			game.enemy.act(step[0])
		else:
			game.enemy.stay(step[0])
		await wait(step[2])
	for v in 3:
		game.pick_versions(v, v)
		mark(Enemy.THROWS[v])
		game.l_phase.text = "Besta: lança %d" % (v + 1)
		await foe_plays(5, v)
		await wait(0.7)
	for step in [["laugh", "venceu"], ["hurt", "perdeu"]]:
		mark(step[0])
		game.l_phase.text = "Besta: " + step[1]
		game.enemy.act(step[0])
		await wait(1.8)
	get_tree().quit()


## A mesa vazia, depois cheia com os Monstros, e as cartas dos slots indo para o Cemiterio.
func campo() -> void:
	finger.visible = false
	await _until_strategy()
	await wait(0.6)
	mark("vazia")
	await wait(1.0)
	game.foe_open = 1.6
	await wait(1.0)
	mark("aberta")
	await wait(1.4)
	for s in 3:
		for side in 2:
			await _fall([[6, 1, 9], [4, 8, 2]][side][s], side, s, false)
	await _fall(3, 0, 1, true)
	await wait(0.3)
	for side in 2:
		await _fall(54, side, -1, false)
		await wait(0.35)
	await wait(0.5)
	mark("cheia")
	await wait(1.2)
	game.clear_table()
	await wait(1.8)
	mark("cemiterio")
	await wait(1.2)
	if Rig.seat.is_empty():
		game.set_view(0)
	await wait(1.4)
	mark("alta")
	await wait(0.6)
	get_tree().quit()


func _fall(rank: int, side: int, slot: int, sideways: bool) -> void:
	var c := Card.new().setup(rank, 0 if rank == 54 else randi() % 4, side)
	game.add_child(c)
	var from := Transform3D()
	if side == 1:
		var given: Card = game.foe_hand.pop_at(randi() % game.foe_hand.size())
		from = given.global_transform
		given.queue_free()
		game._sync()
	var to: Transform3D
	if slot < 0:
		c.spot = Arena.monster_pos(side)
		to = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.MONSTER_SIZE), c.spot)
	else:
		(game.extra if sideways else game.field)[side][slot] = c
		c.conceal(true)
		c.spot = Arena.slot_pos(side, slot)
		to = game.slot_xf(side, slot, sideways)
	c.front = Card.FLYING
	var tw := create_tween()
	if side == 1:
		tw.tween_method(func(t: float): c.global_transform = from.interpolate_with(to, t * t * (3.0 - 2.0 * t)).translated(Vector3.UP * sin(PI * t) * 0.5), 0.0, 1.0, 0.28)
	else:
		tw.tween_method(func(t: float): c.global_transform = to.translated(Vector3.UP * 1.6 * maxf(Arena.AIR, 0.5) * (1.0 - t * t)), 0.0, 1.0, 0.13)
	await tw.finished
	c.lie_down(to.origin.y)
	game.fx.sfx("card-play", randf_range(0.9, 1.1), -9.0)
	await wait(0.06)


## Teste de resistencia: voce joga pela IA, com os toques e botoes da tela, e as vezes devolve ou troca uma carta.
func maratona() -> void:
	finger.visible = false
	_answering()
	_stuck()
	game.script_ranks["decide"] = func() -> Dictionary:
		var queen := _any_queen(1)
		return game.ai.decide() if queen.is_empty() else queen
	var me: AiPlayer
	var matches := 0
	var turns := 0
	var spells := 0
	var queens := 0
	while turns < int(args.get("turns", 12)):
		await get_tree().process_frame
		if game.phase == game.Phase.PICK:
			check()  # aqui nada mais esta no ar: as duas mesas tem de bater
			game.picked = int(me.decide().slot)
			await get_tree().process_frame
			continue
		# Com os dois prontos as regras ja estao no combate, e a tela ainda mostra a Besta batendo na mesa.
		if game.phase != game.Phase.STRATEGY or game.engine.state.phase != MatchState.Phase.STRATEGY or game.engine.state.players[0].ready:
			continue
		if me == null or me.engine != game.engine:
			me = AiPlayer.new(game.engine, 0, {"numeral_reserve_at": 99})
			matches += 1
			me.engine.event_emitted.connect(func(e): if e.type == "magic_countered": _countered[e.player] += 1)
		game.pick_versions(randi() % 3, randi() % 3)
		game.loss = randi() % 3
		var state: MatchState = game.engine.state
		await _no_spell()
		check()
		for step in 8:
			await _no_spell()
			if game.phase != game.Phase.STRATEGY or game.engine.state.phase != MatchState.Phase.STRATEGY:
				break
			var action := me.decide()
			var queen := _any_queen()
			if not queen.is_empty():
				action = queen
			if action.type == "ace" and game.phase == game.Phase.STRATEGY:
				var find := func(id: int) -> Card: return (game.hand + game.field[0]).filter(func(c): return c != null and c.id == id)[0]
				game._copy(find.call(int(action.card)), find.call(int(action.target)))
				while not game._raised.is_empty() or game._flying > 0:
					await get_tree().process_frame
				check(1)  # a Besta pode estar no meio de um lancamento
				continue
			if action.type == "magic" and game._redraws(game.hand.filter(func(c): return c.id == int(action.card))[0]) and game.phase == game.Phase.STRATEGY:
				var numeral: Card = (game.hand + game.foe_hand).filter(func(c): return c.id == int(action.numeral))[0]
				var goal: Card = game.field[int(action.target_player)][int(action.slot)]
				if game._spell != null or goal == null or not goal.is_in_group("field"):
					await get_tree().process_frame
					continue
				game._redraw_by_hand(game.hand.filter(func(c): return c.id == int(action.card))[0], numeral, int(action.target_player), int(action.slot))
				queens += 1
				while game._spell != null or not game._held.is_empty():
					await get_tree().process_frame
				check(1)
				continue
			if action.type == "magic" and game._casts(game.hand.filter(func(c): return c.id == int(action.card))[0]) and game.phase == game.Phase.STRATEGY:
				var had: int = game.engine.events.size()
				game._cast(game.hand.filter(func(c): return c.id == int(action.card))[0], game._foe_card(int(action.target)))
				spells += int(game.engine.events.size() > had)
				while game._spell != null:
					await get_tree().process_frame
				continue
			if action.type != "play" or game.phase != game.Phase.STRATEGY:
				break
			for c: Card in game.hand:
				if c.id == int(action.card):
					game._try_place(c, int(action.slot), Vector2.from_angle(randf_range(-PI, 0.0)) * randf())
					break
			await wait(randf_range(0.0, 0.9))
			await _no_spell()
			var s := randi() % 3
			if randf() < 0.3 and game.phase == game.Phase.STRATEGY and game.field[0][s] != null and game.field[0][s].is_in_group("field"):
				game.press(game.rig.unproject_position(game.slot_xf(0, s, false) * Vector3(0, 0.5, 0)))
				game.release(game.press_pos)
				var stuck: bool = game.engine.check(game._undo(s, false)) != ""  # revelada, ela nao sai mais dali
				if game.chosen_extra:
					game.b_back.press()  # o toque pegou o reforco dela, que tem botoes proprios
				elif game.extra[0][s] == null and stuck != (game.chosen != s):  # com reforco, o toque pode cair nele
					push_error("os botoes da carta %d nao abriram" % s)
				elif stuck:
					pass
				elif randf() < 0.5 and game.b_swap.visible:
					game.b_swap.press()
					game._swap(game.hand.pick_random())
				else:
					game.b_back.press()
				check(1)
		if game.phase == game.Phase.STRATEGY:
			while not game.b_ready.enabled and game.phase == game.Phase.STRATEGY:
				await get_tree().process_frame
			if game.phase == game.Phase.STRATEGY:
				game.b_ready.press()
		turns += 1
		print("TURNO %d (partida %d, turno %d) vidas=%s magias=%d damas=%d trocas=%s anuladas=%s nos=%d" % [turns, matches, state.turn, game.lives, spells, queens, _swaps, _countered, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()


## Um minuto de jogo sem nada mudar nas regras e um travamento: conta onde parou.
func _stuck() -> void:
	var had := -1
	get_tree().process_frame.connect(func():
		var q: Node = game._spell
		if q is Redraw and not q.has_meta("contada"):
			q.set_meta("contada", true)
			var kind := "%d%d%d" % [q._side, q._giver, q._own]
			_swaps[kind] = _swaps.get(kind, 0) + 1)
	while true:
		await wait(60.0)
		var now: int = game.engine.events.size()
		if now == had:
			push_error("TRAVOU: %s" % [[game.phase, game.engine.state.phase, game._spell, game._held, game._raised, game._flying, game.engine.state.pending, game.engine.state.players.map(func(p): return p.ready), game.b_ready.enabled, game.enemy.startled()]])
			get_tree().quit()
		had = now


## Durante uma magia dela as regras ja andaram e a tela ainda nao: o jogador nao pode agir, nem as mesas batem.
func _no_spell() -> void:
	while game._spell != null:
		await get_tree().process_frame


## Na maratona, todo Q seu sai numa troca legal qualquer, para passar por todos os casos: a IA so usa um deles.
func _any_queen(p := 0) -> Dictionary:
	var out: Array[Dictionary] = []
	if game.engine.state.players[p].character != "mago":
		return {}
	for card: CardData in game.engine.state.players[p].hand.filter(func(c): return c.rank == CardData.QUEEN):
		for option: Dictionary in game.engine.rules_of(p).magic_options(game.engine, p, card):
			var action := option.merged({"type": "magic", "player": p, "card": card.id})
			if game.engine.check(action) == "":
				out.append(action)
	return {} if out.is_empty() else out.pick_random()


## Na maratona, quem joga reage em metade das vezes; no resto deixa o tempo acabar.
func _answering() -> void:
	var seen: Node
	while true:
		await get_tree().process_frame
		var voice: Node = game._spell
		if voice == null or voice == seen or not voice is Voice or voice.options.is_empty():
			continue
		seen = voice
		if randf() < 0.5:
			await wait(randf_range(0.1, 2.5))
			var c: Card = voice.options.pick_random()
			game.press(game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0)))
			game.release(game.press_pos)
			if not voice.options.is_empty():
				push_error("o toque nao valeu como reacao")


## A tela mostra o que o motor de regras diz?
func check(sides := 2) -> void:
	var state: MatchState = game.engine.state
	for side in sides:
		if game.lives[side] != state.players[side].lives:
			push_error("vidas diferentes: %s" % side)
		for s in 3:
			var slot := state.players[side].field[s]
			if (game.field[side][s] == null) != slot.is_empty() or (game.extra[side][s] == null) != slot.horizontals.is_empty():
				push_error("slot %d do lado %d diferente das regras" % [s, side])
			elif side == 0 and not slot.is_empty() and game.field[0][s].value() != slot.main.value():
				push_error("carta do slot %d diferente das regras" % s)
	if game.foe_hand.size() != state.players[1].hand.size():
		push_error("mao da Besta diferente: %d e %d" % [game.foe_hand.size(), state.players[1].hand.size()])
	var mine: Array = game.hand.map(func(c): return c.id)
	var real: Array = state.players[0].hand.map(func(c): return c.id)
	mine.sort()
	real.sort()
	if mine != real:
		push_error("a sua mao nao bate com as regras")
	for c: Card in game.hand:
		if c.playable() and c.value() != state.players[0].find_in_hand(c.id).value():
			push_error("valor na mao diferente das regras")
	for c: Card in game.foe_hand:
		var card := state.players[1].find_in_hand(c.id) if c.id >= 0 else null
		if c.id >= 0 and (card == null or card.label() != c.label):
			push_error("carta revelada da Besta diferente das regras: " + c.label)


## Carta ja deitada no slot, sem animacao.
func _lay(rank: int, side: int, slot: int, sideways: bool) -> void:
	var c := Card.new().setup(rank, randi() % 4, side)
	game.add_child(c)
	(game.extra if sideways else game.field)[side][slot] = c
	c.conceal(true)
	c.spot = Arena.slot_pos(side, slot)
	c.global_transform = game.slot_xf(side, slot, sideways)
	c.lie_down(c.global_position.y)


## Confere o leque da Besta em jogo: toque, lancamento de uma carta da mao e entrada e saida do combate.
func leque() -> void:
	await _until_strategy()
	await wait(0.4)
	await _tap(Vector2(game.vs.x * 0.5, game.FOE_Y))
	print("ABERTO ", game.foe_open > 0.0, " MAO ", game.foe_hand.size())
	await wait(0.6)
	mark("toque")
	await wait(4.2)
	print("FECHADO ", game.foe_open == 0.0)
	for s in 3:
		mark("lanca")
		await foe_plays(3 + s, s)
		print("MAO ", game.foe_hand.size(), " CAMPO ", game.field[1][s] != null)
	await wait(0.5)
	game._stage(true)
	await wait(0.8)
	mark("golpe")
	game._stage(false)
	await wait(0.9)
	mark("volta")
	await wait(0.2)
