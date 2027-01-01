extends Node
## O toque das seis magias que pedem mais de um passo, com eventos de mouse de verdade: desiste de cada maneira, usa a magia
## e segue ate o turno seguinte. Uma por vez:
##   demo=seis voce=1 rival=3 qual=bj     J da Besta (bj), Q (bq) ou K (bk)
##   demo=seis voce=2 rival=1 qual=aj     J do Anjo (aj) ou K (ak)
##   demo=seis voce=3 rival=1 qual=mq     Q do Mosqueteiro
##   demo=seis voce=0 vira=1 rival=3 qual=bj   o mesmo, com o personagem trocado antes da partida, como na tela de escolha
## cheio=1 enche o Cemiterio (bj): tres fileiras
## pronto=1 deixa o oponente pronto antes (bj, bq e mq)
## "mostra" poe o dedo na tela e deixa so o uso, para o video.

const LIMIT := 25.0
const FAR := Vector2(110, 1330)
const TABLE := Vector2(540, 1150)
const HANDS := {"bj": [10, 2, 6, 3, 8, 4, 1, 12], "bq": [11, 6, 2, 7, 1, 4, 3, 5], "bk": [12, 6, 2, 7, 1, 4, 3, 5],
		"aj": [10, 2, 6, 3, 8, 4, 1, 7], "ak": [12, 6, 2, 7, 1, 4, 3, 5], "mq": [11, 1, 2, 7, 3, 4, 6, 5]}
const NAMES := {"bj": "Recuperação Selvagem", "bq": "Troca Predatória", "bk": "Roubo Brutal", "aj": "Bênção Divina", "ak": "Reforço Angelical", "mq": "Rajada Reveladora"}

class Ear extends Logger:
	var heard: Array[String] = []
	func _log_error(_f: String, file: String, line: int, code: String, why: String, _e: bool, _type: int, _t: Array[ScriptBacktrace]) -> void:
		heard.append("%s:%d %s" % [file, line, why if why != "" else code])

var demo: Demo
var game: Node3D
var key := ""
var shows := false
var bad := 0
var ear := Ear.new()
var spot := Vector2(860, 1500)
var down := false
var finger := Control.new()


## Antes de a partida comecar: as maos certas, e a Compra a espera nas magias que sao dela.
func setup(d: Demo) -> Node:
	demo = d
	game = d.game
	key = d.args.get("qual", "bj")
	shows = d.args.has("mostra")
	game.by_hand = key in ["bj", "aj"]
	game.toss_by = 0
	game.draw_by = 0
	if d.args.has("vira"):  # voce=0 vira=1: comeca de Mago e troca de personagem como a tela de escolha faz
		game.sit_down(int(d.args["vira"]), game.foe)
	game.spells.plain = false  # como no jogo
	game.script_ranks = {"hold": true, "foe_hand": [3, 6, 4, 11, 2, 12, 7, 5], "hand": HANDS[key]}
	return self


func need(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("ERRO %s: %s" % [key, what])


func _ready() -> void:
	OS.add_logger(ear)
	game.set_process_input(true)  # nas outras cenas o mouse fica desligado
	game.set_process_unhandled_input(true)
	finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finger.visible = shows
	finger.draw.connect(func() -> void:
		finger.draw_circle(Vector2.ZERO, 40, Color(1, 1, 1, 0.45 if down else 0.18))
		finger.draw_arc(Vector2.ZERO, 40, 0, TAU, 40, Color(1, 1, 1, 0.9), 4.0, true))
	demo.add_child(finger)
	while game.phase != (game.Phase.DRAW if game.by_hand else game.Phase.STRATEGY):
		await get_tree().process_frame
	game.by_hand = true  # do proximo turno em diante a Compra e sua
	_lay()
	if key == "bk":
		game.engine.state.first_player = 0
		game.foe_ready()
		await wait(0.2)
		game.b_ready.press()
		while game.phase != game.Phase.PICK:
			await get_tree().process_frame
	game.script_ranks.erase("hand")
	game.script_ranks.erase("foe_hand")
	if demo.args.has("pronto"):  # o oponente ja esta pronto: so para ver a tela cheia, a magia nao chega ao fim
		if key == "bj":
			game.engine.apply({"type": "ready", "player": 1, "value": true})
		else:
			game.foe_ready()
	_follow()
	await wait(0.6)
	demo.mark("cena")
	if not shows:
		await _give_up()
	await call("_" + key)
	await _after()
	need(ear.heard.is_empty(), "erros: %s" % [ear.heard.slice(0, 6)])
	OS.remove_logger(ear)
	print("CONFERE" if bad == 0 else "FALHOU %d" % bad)
	get_tree().quit()


## O oponente so fica pronto depois de voce; do turno seguinte em diante ele joga.
func _follow() -> void:
	var first: int = game.turn
	while game.turn == first and game.engine.state.turn == first:
		await get_tree().process_frame
		var both: Array = game.engine.state.players
		if both[0].ready and not both[1].ready and game._spell == null and game._flying == 0:
			if game.phase == game.Phase.DRAW:
				game.engine.apply({"type": "ready", "player": 1, "value": true})
				game._leave_draw()
			elif game.phase == game.Phase.STRATEGY and not game._acting:
				game.foe_ready()
				while game.phase == game.Phase.STRATEGY:
					await get_tree().process_frame
	game.script_ranks.erase("hold")


func _lay() -> void:
	if key in ["bj", "bq"]:
		for rank: int in ([1, 3, 9, 5, 7, 8, 9, 7] if not demo.args.has("cheio") else [1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9]):
			demo._to_grave(rank, 0)
	if key == "bq":
		demo._seat(1, 0, 0, false)
		demo._seat(5, 0, 1, false)
		demo._seat(9, 1, 1, false)
		demo._seat(8, 1, 0, true)
	if key == "bk":
		demo._seat(1, 0, 0, false)
		demo._seat(5, 0, 1, false)
		demo._seat(8, 0, 2, false)
		for s in 3:
			demo._seat([9, 2, 7][s], 1, s, false)
	if key == "ak":
		demo._seat(5, 0, 1, false)
		demo._seat(8, 1, 1, false)
	if key == "mq":
		demo._seat(5, 0, 1, false)
		demo._seat(8, 1, 1, false)
		demo._seat(3, 1, 1, false, true)
		demo._seat(9, 1, 0, false)
	game._sync()


# ---------------------------------------------------------------- o mouse


func wait(t: float) -> void:
	while t > 0.0:
		await get_tree().process_frame
		t -= get_process_delta_time()


func until(what: String, cond: Callable) -> void:
	var left := LIMIT
	while not cond.call():
		await get_tree().process_frame
		left -= get_process_delta_time()
		if left < 0.0:
			need(false, "TRAVOU: " + what)
			return


func _send(pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = spot
	e.global_position = spot
	down = pressed
	finger.queue_redraw()
	get_viewport().push_input(e, true)


func glide(to: Vector2, time := 0.35) -> void:
	var from := spot
	var gone := 0.0
	while gone < time:
		await get_tree().process_frame
		gone += get_process_delta_time()
		spot = from.lerp(to, smoothstep(0.0, 1.0, minf(gone / time, 1.0)))
		finger.position = spot
		var e := InputEventMouseMotion.new()
		e.position = spot
		e.global_position = spot
		get_viewport().push_input(e, true)


func tap(p: Vector2) -> void:
	await glide(p)
	_send(true)
	await wait(0.08)
	_send(false)
	await wait(0.45)


func pull(from: Vector2, to: Vector2) -> void:
	await glide(from)
	_send(true)
	await wait(0.08)
	await glide(to, 0.6)
	await wait(0.25)
	_send(false)
	await wait(0.45)


func in_hand(rank: int) -> Vector2:
	for c: Card in game.hand:
		if c.rank == rank:
			return game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0))
	need(false, "nao ha %d na mao" % rank)
	return Vector2.ZERO


func seen(c: Card) -> Vector2:
	return game.rig.unproject_position(c.global_position)


func slot(side: int, s: int) -> Vector2:
	return game.rig.unproject_position(Arena.slot_pos(side, s))


func button(p: Plate) -> void:
	need(p.visible and p.enabled, "o botao \"%s\" nao esta a vista" % p.text)
	await tap(p.position + p.size * 0.5)


func in_book(i: int) -> Vector2:
	if game.casting.book == null:
		need(false, "o Cemiterio nao abriu")
		return Vector2.ZERO
	return seen(game.casting.book.cards[i])


# ---------------------------------------------------------------- cada magia


## O olho do Cemiterio aberto: a mesa aparece, um toque nela nao faz nada, e as escolhas continuam la na volta.
func _look() -> void:
	var c: Casting = game.casting
	var had := c.taken.duplicate()
	await tap(c.eye.get_global_rect().get_center())
	need(c.book != null and not c.book.visible and not c.b_go.visible and c.eye.visible and c.eye.awake, "o olho nao mostrou a mesa")
	await tap(slot(1, 1))
	await wait(0.4)
	await tap(c.eye.get_global_rect().get_center())
	need(c.book != null and c.book.visible and c.taken == had and not c.eye.awake, "o olho nao trouxe o Cemiterio de volta")


func _bj() -> void:
	await tap(in_hand(10))
	need(game.b_toss.visible, "Descartar devia estar ao lado")
	await button(game.casting.b_go)
	await tap(in_book(0))
	await _look()
	await tap(in_book(2))
	await button(game.casting.b_go)


func _bq() -> void:
	await tap(in_hand(11))
	await tap(slot(0, 0))
	await _look()
	await tap(in_book(0))


func _bk() -> void:
	await tap(in_hand(12))
	await tap(slot(0, 0))
	await tap(slot(1, 0))


func _aj() -> void:
	await pull(in_hand(10), TABLE)


func _ak() -> void:
	await pull(in_hand(12), TABLE)


func _mq() -> void:
	await tap(in_hand(11))
	await wait(0.3)
	await tap(in_hand(1))
	await tap(in_hand(2))
	await tap(slot(1, 0))
	await tap(seen(game.foe_hand[2]))
	await button(game.casting.b_go)


## Levantar e desistir de cada maneira, sem gastar nada.
func _give_up() -> void:
	var rank: int = {"j": 10, "q": 11, "k": 12}[key[1]]
	var had: int = game.engine.state.players[0].hand.size()
	await tap(in_hand(rank))
	need(not key in ["aj", "ak"] or not game.casting.b_go.visible, "o Anjo nao usa botao")
	await tap(in_hand(rank))
	clear("tocou de novo")
	if key == "bj":
		await tap(in_hand(rank))
		await button(game.casting.b_go)
		need(game.casting.book != null, "o Cemiterio nao abriu")
		await tap(in_book(1))
		await tap(in_book(1))
		need(game.casting.taken.is_empty(), "nao desmarcou")
		await tap(Vector2(540, 1700))
		clear("fechou o Cemiterio")
	elif key == "bq":
		await tap(in_hand(rank))
		await tap(slot(0, 0))
		need(game.casting.book != null, "o Cemiterio nao abriu")
		await tap(Vector2(540, 1700))
		clear("fechou o Cemiterio")
	elif key in ["bk", "mq"]:
		await tap(in_hand(rank))
		await tap(slot(0, 0) if key == "bk" else in_hand(1))
		if key == "mq":
			await tap(in_hand(1))
		await tap(FAR)
		clear("tocou longe")
	await pull(in_hand(rank), Vector2(300, 1650))  # soltar em cima da mao tambem nao usa
	clear("soltou na mao")
	if not key in ["aj", "ak"]:  # e so o Anjo arrasta
		await pull(in_hand(rank), TABLE)
		clear("soltou na mesa")
	need(game.engine.state.players[0].hand.size() == had, "desistir gastou uma carta")
	await wait(0.3)


func clear(what: String) -> void:
	var c: Casting = game.casting
	need(c.card == null and c.book == null and c.mine.is_empty() and c.theirs.is_empty() and c.taken.is_empty() and game.selected == null and game.dragging == null and game.marked.is_empty(), "sobrou escolha: %s: %s" % [what, [c.card, c.book, c.mine, c.theirs, c.taken, game.selected, game.dragging, game.marked]])
	need(not c.b_go.visible and not c.eye.visible, "sobrou botao: " + what)
	for one: Card in game.hand + game.foe_hand + game.field[0] + game.field[1]:
		if one != null:
			var glow: Variant = one._mats[0].get_shader_parameter("glow")
			var prey: Variant = one._mats[0].get_shader_parameter("prey")
			need((glow == null or glow < 0.02) and (prey == null or prey.a < 0.02), "sobrou carta acesa: " + what)


func _after() -> void:
	var name: String = NAMES[key]
	await until("a magia nao saiu", func() -> bool: return game._spell != null)
	await until("a magia nao terminou", func() -> bool: return game._spell == null and game._flying == 0 and game._held.is_empty() and game._raised.is_empty() and game._deals.is_empty())
	await wait(0.6)
	var events: Array = game.engine.events
	need(events.filter(func(e: Dictionary) -> bool: return e.type == "magic_cast" and int(e.player) == 0 and e.name == name).size() == 1, "as regras nao receberam " + name)
	var effect: String = {"bj": "cards_recovered", "bq": "card_swapped", "bk": "cards_stolen", "aj": "ace_fetched", "ak": "horizontal_limit_raised", "mq": "cards_revealed"}[key]
	var last: Array = events.filter(func(e: Dictionary) -> bool: return e.type == effect)
	need(last.size() == 1, "faltou " + effect)
	if not last.is_empty() and key in ["bj", "mq"]:
		need(last[0].cards.size() == 2, "%s com %d cartas" % [effect, last[0].cards.size()])
	if key == "bq":
		need(game.engine.state.players[0].field[0].main.rank == 10, "entrou a carta errada no slot")
	if key == "bk":
		need(game.engine.state.players[0].field[0].main.rank == 10 and game.engine.state.players[1].field[0].main.rank == 2, "trocou as cartas erradas")
	clear("no fim")
	demo.check()
	if not shows:  # e o turno segue ate o proximo
		var now: int = game.turn
		var left := 90.0
		while game.turn == now or game.phase != game.Phase.DRAW:
			await get_tree().process_frame
			left -= get_process_delta_time()
			if left < 0.0:
				need(false, "TRAVOU: o turno nao seguiu, fase %d" % game.phase)
				break
			if game.phase == game.Phase.PICK and game._spell == null and game.picked < 0:
				var full := range(3).filter(func(s: int) -> bool: return game.field[0][s] != null)
				game.picked = 0 if full.is_empty() else full[0]
			elif game.phase in [game.Phase.DRAW, game.Phase.STRATEGY] and game.b_ready.enabled and game.b_ready.text == "Pronto":
				game.b_ready.press()
