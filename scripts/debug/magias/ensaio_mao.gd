extends Node
## A sua mao com os Lacos (scripts/ui/ties.gd), numa partida de verdade e com eventos de mouse de verdade.
##   demo=mao                para jogar com o dedo; voce= e rival= escolhem os personagens
##   demo=mao modo=video     o roteiro que mostra tudo
##   demo=mao modo=casos     um retrato de cada situacao, em debug/out/mao_<caso>.png
##   demo=mao modo=prova     compara a tela com as regras em todos os casos e prova os gestos (serve com --headless)
##   demo=mao modo=maratona turns=12   joga sozinho, ao acaso, com a mao arrumada (com --headless)
## descartes=4..8 muda o limite de descartes da partida.


var demo: Demo
var game: Node3D
var way: Ties
var mode := ""
var bad := 0
var spot := Vector2(900, 1300)
var down := false
var title := Label.new()


func open(d: Demo) -> void:
	demo = d
	game = d.game
	mode = d.args.get("modo", "")
	way = game.ties
	way.plain = false
	game.auto_sort = true
	game.by_hand = true
	game.set_process_input(true)  # nas outras cenas o mouse fica desligado
	game.set_process_unhandled_input(true)
	if mode == "":  # para jogar: nada combinado
		randomize()
		game.script_ranks = {}
		if DisplayServer.get_name() != "headless" and OS.get_name() in ["Windows", "macOS", "Linux"]:
			d.get_window().size = Vector2i(540, 960)
			d.get_window().move_to_center()
		return
	if mode == "maratona":
		game.script_ranks = {}
		d.maratona.call_deferred()
		return
	game.script_ranks = {"hold": true, "hand": [4, 12, 1, 4, 8, 1, 10, 4]}
	d.add_child(self)


func _ready() -> void:
	while game.phase != game.Phase.DRAW:
		await get_tree().process_frame
	game.engine.config.discard_limit = clampi(int(demo.args.get("descartes", "4")), 4, 8)
	demo.finger.position = spot
	if mode == "video":
		_caption()
		await _video()
	elif mode == "casos":
		await _cases()
	else:
		await _proof()
	print("CONFERE" if bad == 0 else "FALHOU %d" % bad)
	get_tree().quit()


func need(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		push_error("mao: %s" % what)


# ------------------------------------------------------------------------- o dedo

func wait(t: float) -> void:
	while t > 0.0:
		await get_tree().process_frame
		t -= get_process_delta_time()


func _send(pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = spot
	e.global_position = spot
	down = pressed
	get_viewport().push_input(e, true)


func glide(to: Vector2, time := 0.40) -> void:
	demo.finger.visible = mode == "video"
	var from := spot
	var gone := 0.0
	while gone < time:
		await get_tree().process_frame
		gone += get_process_delta_time()
		spot = from.lerp(to, smoothstep(0.0, 1.0, minf(gone / time, 1.0)))
		demo.finger.position = spot
		var e := InputEventMouseMotion.new()
		e.position = spot
		e.global_position = spot
		get_viewport().push_input(e, true)


func touch(p: Vector2, time := 0.40) -> void:
	await glide(p, time)
	_send(true)


func lift() -> void:
	_send(false)
	demo.finger.visible = false


func tap(p: Vector2) -> void:
	await touch(p)
	await wait(0.09)
	lift()
	await wait(0.35)


## Um ponto da carta que a vizinha nao tapa.
func at(c: Card) -> Vector2:
	var p: Vector2 = way.on_card(c, Vector2(0.24, 0.20))
	if game._hand_at(p) != c:
		p = way.on_card(c, Vector2(0.24, 0.05))
	return p


func cards(k: int) -> Array:
	return game.hand.filter(func(c: Card) -> bool: return Ties.key(c) == k)


## A da frente, se estiverem num monte.
func one(k: int, skip := []) -> Card:
	var row := cards(k).filter(func(c: Card) -> bool: return not c in skip and not c in game.marked)
	if row.any(func(c: Card) -> bool: return not c.revealed):
		row = row.filter(func(c: Card) -> bool: return not c.revealed)
	return row[-1]


func calm() -> void:
	while game._flying > 0 or game._spell != null or not game._deals.is_empty() or not game._held.is_empty():
		await get_tree().process_frame


# --------------------------------------------------------------- situacoes montadas

## Troca a mao, tambem nas regras. As cartas entram como se ja estivessem la. shown = reveladas e tied = trancadas, pela posicao.
func deal(ranks: Array, shown := [], tied := [], limit := 8) -> void:
	game.unmark()
	game.selected = null
	var me: PlayerState = game.engine.state.players[0]
	me.permanent_bonus = limit - PlayerState.BASE_HAND_LIMIT
	for card in me.hand:
		card.reset()
	game.engine.state.deck.append_array(game.engine.state.discard)
	game.engine.state.discard.clear()
	for c: Card in game.grave:
		c.queue_free()
	game.grave.clear()
	Demo.rig(game.engine, 1, [])  # as dele voltam antes, para nao faltar carta para a sua mao
	Demo.refill(game, ranks)
	var his: Array = []
	for card: CardData in game.engine.state.deck.slice(0, 8):
		his.append(card)
	for card: CardData in his:
		game.engine.state.deck.erase(card)
		game.engine.state.players[1].hand.append(card)
	for i in ranks.size():
		me.hand[i].revealed = i in shown
		me.hand[i].locked = i in tied
		game.hand[i].revealed = i in shown
	way._whose = null  # uma mao nova nao e carta nova
	game._sync()
	await wait(0.9)


## O proximo que sai do baralho.
func stack(ranks: Array) -> void:
	var deck: Array[CardData] = game.engine.state.deck
	var next := ranks.duplicate()
	next.reverse()
	for r: int in next:
		for card: CardData in deck:
			if Card.face_of(card.rank, card.suit)[0] == r:
				deck.erase(card)
				deck.append(card)
				break


func strategy() -> void:
	for p in 2:
		game.engine.apply({"type": "ready", "player": p, "value": true})
	game._leave_draw()
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame


## O mesmo valor de Ties.key, contado pela carta das regras.
func rule_key(card: CardData) -> int:
	if card.is_joker():
		return Ties.JOKER
	if card.is_magic():
		return Ties.JACK + card.rank - CardData.JACK
	return Ties.ACE if card.is_raw_ace() else card.value()


## Quantas ha de cada valor.
func counts(row: Array) -> Dictionary:
	var out := {}
	for card: CardData in row:
		out[rule_key(card)] = out.get(rule_key(card), 0) + 1
	return out


## A tela diz o mesmo que as regras?
func check(where: String) -> void:
	await wait(0.4)
	var state: MatchState = game.engine.state
	var me: PlayerState = state.players[0]
	need(game.panels[0].count() == "%d/%d" % [me.hand.size(), me.hand_limit()], "%s: o painel diz %s e as regras %d/%d" % [where, game.panels[0].count(), me.hand.size(), me.hand_limit()])
	var out: Array = game.marked.map(func(c: Card) -> int: return c.id)
	var all := counts(me.hand)
	var stay := counts(me.hand.filter(func(card: CardData) -> bool: return not card.id in out))
	for k: int in all:
		var now: int = stay.get(k, 0)
		if game.numeral.nines.any(func(c: Card) -> bool: return is_instance_valid(c) and Ties.key(c) == k):
			continue  # as tres da Magia Numeral ja estao amarradas pela borda dela
		var wants: Variant = "×%d" % now if now > 1 or now == 1 and all[k] > 1 else null  # carta sozinha nao leva nada
		need(way.said.get("valor:%d" % k) == wants, "%s: o valor %d diz %s e devia dizer %s" % [where, k, way.said.get("valor:%d" % k), wants])
	if state.phase == MatchState.Phase.DRAW:
		need([way.said.get("feitos"), way.said.get("marcadas"), way.said.get("limite")] == [me.discards, out.size(), game.engine.config.discard_limit], "%s: descartes na tela %s" % [where, way.said])
		need(way.said.get("descartes") == "%d/%d" % [me.discards, game.engine.config.discard_limit], "%s: descartes escritos %s" % [where, way.said.get("descartes")])
	need(game.hand.size() == me.hand.size() and game.hand.all(func(c: Card) -> bool: return me.find_in_hand(c.id) != null and Ties.key(c) == rule_key(me.find_in_hand(c.id))), "%s: a mao da tela nao e a das regras" % where)
	if game.auto_sort:
		var keys: Array = game.hand.map(func(c: Card) -> int: return Ties.key(c))
		var sorted := keys.duplicate()
		sorted.sort()
		need(keys == sorted, "%s: fora de ordem %s" % [where, keys])
	for c: Card in game.hand:  # nada passa das bordas nem entra no painel, e toda carta tem por onde ser tocada
		if game._held.has(c) or c == game.selected:
			continue
		var a: Vector2 = way.on_card(c, Vector2.ZERO)
		var b: Vector2 = way.on_card(c, Vector2(1, 0))
		need(minf(a.x, b.x) > -4.0 and maxf(a.x, b.x) < game.vs.x + 4.0, "%s: carta fora da tela em %s" % [where, a])
		need(minf(a.y, b.y) > game.vs.y - 418.0, "%s: carta entra no painel em %s" % [where, a])
		need(game._hand_at(at(c)) == c, "%s: a carta %d nao tem onde tocar" % [where, Ties.key(c)])


## Segurar uma carta de cada valor: o que ela diz do baralho e o que esta la?
func ask_all(where: String) -> void:
	var state: MatchState = game.engine.state
	for k: int in counts(state.players[0].hand):
		await touch(at(one(k)))
		await wait(0.95)
		var real: int = state.deck.filter(func(card: CardData) -> bool: return rule_key(card) == k).size()
		need((" %d " % real) in str(way.said.get("resta:%d" % k)), "%s: do valor %d a tela diz %s e nas regras restam %d" % [where, k, way.said.get("resta:%d" % k), real])
		lift()
		await wait(0.8)
	need(game._held.is_empty() and game.dragging == null and game.selected == null, "%s: perguntar deixou algo preso" % where)


# -------------------------------------------------------------------------- casos

const HANDS := {
	"pequena": [[3, 11, 6], [], [], 8],
	"uma": [[7], [], [], 8],
	"cheia": [[4, 12, 1, 4, 8, 1, 10, 4], [], [], 8],
	"diferentes": [[9, 12, 1, 0, 8, 54, 10, 4], [], [], 8],
	"iguais": [[6, 6, 6, 6, 2, 2, 2, 11], [], [], 8],
	"acima": [[4, 12, 1, 4, 8, 1, 10, 4, 0, 54, 11], [], [], 11],
	"acima_todas": [[9, 12, 1, 0, 8, 54, 10, 4, 3, 2, 11, 6], [], [], 10],
	"reveladas": [[6, 6, 6, 11, 11, 9, 54, 0], [0, 3, 5, 6], [3, 6], 8],
}


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/out"))
	get_viewport().get_texture().get_image().save_png("res://debug/out/mao_%s.png" % name)


func _cases() -> void:
	await calm()
	for name: String in HANDS:
		if demo.args.has("so") and not name in demo.args["so"].split("+"):
			continue
		var h: Array = HANDS[name]
		await deal(h[0], h[1], h[2], h[3])
		await check(name)
		await _shot(name)
	if demo.args.has("so"):
		return
	await deal(HANDS.cheia[0])
	await tap(at(one(5)))
	await tap(at(one(5)))
	await tap(at(one(2)))
	await check("marcadas")
	await _shot("marcadas")
	game.engine.state.players[0].discards = 1
	await wait(0.2)
	await _shot("marcadas_e_feitas")
	game.engine.state.players[0].discards = 0
	game.unmark()
	await wait(0.4)
	await _ask_shot()
	stack([4, 54])
	game.marked.assign([one(9), one(900)])
	game._toss_marked()
	await wait(1.4)
	await calm()
	await wait(0.4)
	await _shot("nova")
	await wait(4.2)
	await _toggle()
	await wait(0.6)
	await _shot("manual")


func _ask_shot() -> void:
	await touch(at(one(5)))
	await wait(0.9)
	await _shot("baralho")
	lift()
	await wait(0.6)


func _toggle() -> void:
	if game.auto_sort:
		way.set_auto(false)  # no jogo, o Manual comeca ao arrastar uma carta: _reorder prova o gesto
		await wait(0.35)
	else:
		await tap(way.wheel())


# -------------------------------------------------------------------------- prova

func _proof() -> void:
	await calm()
	await check("primeira mao")
	need(way.born.is_empty(), "a primeira mao nao devia estar marcada")
	for name: String in HANDS:
		var h: Array = HANDS[name]
		await deal(h[0], h[1], h[2], h[3])
		await check(name)
		await ask_all(name)
		await check(name + " depois de perguntar")
		# Uma a uma, ate o limite; reveladas nao se marcam.
		var tapped := 0
		for c: Card in game.hand.duplicate():
			if c.revealed or tapped == game.engine.config.discard_limit:
				continue
			await tap(at(one(Ties.key(c))))
			tapped += 1
			need(game.marked.size() == tapped, "%s: %d toques e %d marcadas" % [name, tapped, game.marked.size()])
			await check(name + " marcando")
		while not game.marked.is_empty():
			var last: Card = game.hand.filter(func(c: Card) -> bool: return c in game.marked)[-1]
			await tap(at(last))
			if last in game.marked:
				need(false, "%s: outro toque nao desmarcou" % name)
				break
		game.unmark()
		await _toggle()
		need(not game.auto_sort, "%s: nao passou ao Manual" % name)
		await check(name + " manual")
		await _toggle()
		need(game.auto_sort, "%s: nao voltou ao Auto" % name)
		await check(name + " de volta")
	await _discard_and_new()
	await _reorder()
	await _strategy_gestures()


func _discard_and_new() -> void:
	await deal(HANDS.cheia[0])
	stack([9, 0])
	await tap(at(one(5)))
	await tap(at(one(2)))
	await tap(game.b_toss.position + game.b_toss.size * 0.5)
	await wait(0.2)
	await calm()
	need(game.engine.state.players[0].discards == 2, "o descarte nao saiu")
	need(way.born.size() == 2, "%d cartas marcadas como novas, e chegaram 2" % way.born.size())
	await wait(2.5)
	need(way.born.size() == 2, "a marca da nova acabou cedo")
	await wait(0.7)
	need(way.born.is_empty(), "a marca da nova passou de 3 segundos")
	await check("depois do descarte")
	# O limite do turno e o das regras.
	for i in 3:
		var free: Array = game.hand.filter(func(c: Card) -> bool: return not c in game.marked)
		await tap(at(one(Ties.key(free[0]))))
	need(game.marked.size() == game.engine.config.discard_limit - 2, "passou do limite de descartes: %d" % game.marked.size())
	await check("no limite")
	game.unmark()
	# Arrastar ao Cemiterio continua valendo, pela opcao do jogo.
	game.toss_by = 1
	var c := one(5)
	await touch(at(c))
	await glide(game.rig.unproject_position(Arena.GRAVE) - game.DRAG_LIFT, 0.5)
	await wait(0.1)
	lift()
	await wait(0.3)
	await calm()
	need(game.engine.state.players[0].discards == 3, "arrastar ao Cemiterio nao descartou")
	game.toss_by = 0
	# E a compra manual: um toque curto no baralho compra, um longo so pergunta.
	game.draw_by = 1
	await tap(at(one(Ties.key(game.hand[0]))))
	await tap(game.b_toss.position + game.b_toss.size * 0.5)
	await wait(0.6)
	await calm()
	var had: int = game.hand.size()
	await touch(game.rig.unproject_position(Arena.DECK))
	await wait(0.05)
	lift()
	await wait(0.2)
	await calm()
	need(game.hand.size() == had + 1, "o toque no baralho nao comprou")
	game.draw_by = 0
	await check("compra manual")


## O dedo muda a ordem, a carta nova entra no fim e o resto nao se mexe.
func _reorder() -> void:
	game.engine.state.players[0].discards = 0
	await deal(HANDS.cheia[0])
	var before: Array = game.hand.map(func(c: Card) -> int: return c.id)
	var c: Card = one(902)
	await _carry(c)
	var now: Array = game.hand.map(func(v: Card) -> int: return v.id)
	need(not game.auto_sort and now.find(c.id) < before.find(c.id), "a carta nao mudou de lugar: %s -> %s" % [before, now])
	need(game._held.is_empty() and way.grabbed == null and game.engine.state.players[0].field.all(func(s: FieldSlot) -> bool: return s.is_empty()), "arrumar deixou algo preso ou jogou a carta")
	await check("arrumada")
	stack([3])
	var gone := one(9)
	await tap(at(gone))
	await tap(game.b_toss.position + game.b_toss.size * 0.5)
	await wait(0.2)
	await calm()
	now.erase(gone.id)
	var after: Array = game.hand.map(func(v: Card) -> int: return v.id)
	need(after.slice(0, 7) == now and Ties.key(game.hand[7]) == 4, "no Manual a nova nao entrou no fim: %s -> %s" % [now, after])
	await check("nova no manual")
	await _toggle()
	need(game.auto_sort, "nao voltou ao Auto")
	await check("de volta ao auto")
	# Uma carta com selo tambem muda de lugar.
	await deal(HANDS.reveladas[0], HANDS.reveladas[1], HANDS.reveladas[2])
	var tied: Card = game.hand[-1]
	await _carry(tied)
	need(game.hand[-1] != tied, "a carta com selo nao mudou de lugar")
	await check("selo arrumado")
	way.set_auto(true)


## Leva a carta para o comeco da mao, com o gesto desta opcao.
func _carry(c: Card) -> void:
	await touch(at(c))
	await wait(0.75)
	await glide(Vector2(150, 1650.0 + game.vs.y - 1920.0), 0.8)
	await wait(0.3)
	lift()
	await wait(0.6)


## Os gestos de sempre na Estrategia: levantar, tocar no slot, arrastar, copiar com o As e segurar a carta com selo.
func _strategy_gestures() -> void:
	game.engine.state.players[0].discards = 0
	await deal([7, 0, 7, 4, 2, 10, 4, 12])
	await strategy()
	await wait(0.5)
	await check("estrategia")
	var c := one(5)
	var low: float = way.on_card(c, Vector2.ZERO).y
	await tap(at(c))
	need(game.selected == c, "o toque nao levantou a carta")
	await wait(0.3)
	need(way.on_card(c, Vector2.ZERO).y < low - 10.0, "a levantada nao subiu")
	await tap(at(c))
	need(game.selected == null, "outro toque nao a baixou")
	await tap(at(c))
	await tap(game.rig.unproject_position(Arena.slot_pos(0, 0)))
	await wait(0.4)
	await calm()
	need(not game.engine.state.players[0].field[0].is_empty(), "tocar no slot nao jogou a carta")
	await check("uma no campo")
	# Devolvida a mao, ela nao e carta nova.
	await tap(game.rig.unproject_position(Arena.slot_pos(0, 0)))
	await wait(0.2)
	await tap(game.b_back.position + game.b_back.size * 0.5)
	await wait(0.8)
	await calm()
	need(c in game.hand and way.born.is_empty(), "a carta devolvida ganhou a marca de nova: %s" % way.born)
	await tap(at(c))
	await tap(game.rig.unproject_position(Arena.slot_pos(0, 0)))
	await wait(0.5)
	await calm()
	need(not game.engine.state.players[0].field[0].is_empty(), "a carta nao voltou para o slot")
	c = one(3)
	await touch(at(c))
	await glide(game.rig.unproject_position(Arena.slot_pos(0, 1)) - game.lift(), 0.45)
	await wait(0.1)
	lift()
	await wait(0.6)
	await calm()
	need(not game.engine.state.players[0].field[1].is_empty(), "arrastar ate o slot nao jogou a carta")
	await check("duas no campo")
	# O As levado ate um 8 vira 8 e vai para junto dos outros.
	var ace := one(Ties.ACE)
	var eight := cards(8)[0] as Card
	await touch(at(ace))
	await glide(at(eight) + Vector2(0, 90), 0.6)
	await wait(0.2)
	lift()
	await wait(1.0)
	await calm()
	need(ace.copied == 8, "o As nao copiou o 8: %d" % ace.copied)
	need(way.born.has(ace.id), "o As alterado nao ganhou a marca")
	need(cards(8).size() == 3, "o As que vale 8 nao conta com os 8")
	await check("As que vale 8")
	await ask_all("As que vale 8")
	# Segurar a carta com selo continua abrindo a explicacao dela.
	await touch(at(ace))
	await wait(0.9)
	need(game.keywords._open == ace, "segurar a carta com selo nao a explicou")
	lift()
	await wait(0.6)
	need(game.keywords._open == null and game._held.is_empty(), "a explicacao nao fechou")
	# Segurada e levada para cima, a carta ainda e jogada.
	c = one(8, [ace])
	if not c.revealed:
		await touch(at(c))
		await wait(0.8)
		await glide(game.rig.unproject_position(Arena.slot_pos(0, 2)), 0.5)
		await wait(0.15)
		lift()
		await wait(0.6)
		await calm()
		need(not game.engine.state.players[0].field[2].is_empty(), "segurar e levar para cima nao jogou a carta")
	await _limit()


## O limite muda na partida: a Bencao Eterna e a Municao Infinita. A tela le das regras.
func _limit() -> void:
	var me: PlayerState = game.engine.state.players[0]
	me.permanent_bonus = 2
	await check("com a Bencao Eterna")
	me.hand_bonus = 3
	await check("com a Municao Infinita")
	me.hand_bonus = 0
	me.permanent_bonus = 0
	await check("de volta a 8")


# -------------------------------------------------------------------------- video

func _caption() -> void:
	title.position = Vector2(24, 116)
	title.size = Vector2(770, 120)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", Kit.FONT)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Kit.CREAM)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	demo.add_child(title)


func say(t: String) -> void:
	title.text = t


func _video() -> void:
	say("A mão se arruma sozinha")
	await calm()
	await wait(1.6)
	say("O laço amarra as iguais; a quantidade e o limite estão no painel")
	await wait(2.4)
	say("Segurar a carta: o laço diz quantas iguais restam")
	await _film_ask()
	say("Compra: marcadas, descartes do turno e o que sobra")
	await wait(0.6)
	for k in [5, 5, 2]:
		await tap(at(one(k)))
		await wait(0.55)
	await wait(1.6)
	stack([8, 0, 4])
	await tap(game.b_toss.position + game.b_toss.size * 0.5)
	say("A carta nova fica marcada por %d segundos" % Ties.NEW)
	await wait(0.4)
	await calm()
	await wait(4.6)
	say("Segure e arraste: a ordem passa a ser a sua")
	await wait(0.4)
	await _carry(one(902))
	await wait(1.0)
	say("No Manual, a nova entra no fim")
	stack([2])
	await tap(at(one(900)))
	await wait(0.3)
	await tap(game.b_toss.position + game.b_toss.size * 0.5)
	await wait(0.4)
	await calm()
	await wait(1.8)
	say("De volta ao Auto")
	await _toggle()
	await wait(1.6)
	say("Na Estratégia: tocar e arrastar como sempre")
	await tap(game.b_ready.position + game.b_ready.size * 0.5)
	await strategy()
	await wait(0.8)
	var c := one(5)
	await touch(at(c))
	await glide(game.rig.unproject_position(Arena.slot_pos(0, 0)) - game.lift(), 0.6)
	await wait(0.1)
	lift()
	await wait(1.2)
	await calm()
	say("O Ás copia um valor e vai para junto dos iguais")
	var ace := one(Ties.ACE)
	await touch(at(ace))
	await glide(at(cards(9)[0]) + Vector2(0, 90), 0.8)
	await wait(0.25)
	lift()
	await wait(1.0)
	await calm()
	await wait(2.4)


func _film_ask() -> void:
	for k in [5, 902]:
		await touch(at(one(k)), 0.6)
		await wait(2.0)
		lift()
		await wait(0.6)
