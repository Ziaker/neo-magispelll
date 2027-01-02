class_name Casting
extends Node
## O toque de seis magias suas: J, Q e K da Besta, J e K do Anjo e Q do Mosqueteiro. Aqui se juntam as escolhas de cada uma;
## as regras sao sempre as do motor, e quem mostra a magia e o jogo.
##   Besta J: toque nela e em Usar; no Cemiterio aberto, uma ou duas cartas e Pegar.   Besta Q: ela, o slot e a carta que entra.
##   Besta K: ela, a sua carta e a dele, em qualquer ordem.   Anjo J e K: arraste para a mesa.
##   Mosqueteiro Q: ela, ate tres suas, os alvos dele e Atirar.

const OF := {["besta", 10]: "bj", ["besta", 11]: "bq", ["besta", 12]: "bk", ["anjo", 10]: "aj", ["anjo", 12]: "ak", ["mosqueteiro", 11]: "mq"}
const WHEN := {"bj": "Só na Compra", "aj": "Só na Compra", "bq": "Só na Estratégia", "ak": "Só na Estratégia", "mq": "Só na Estratégia", "bk": "Só no Combate"}
const LOW := 0.605               ## os avisos ficam acima dos botoes, e nao por baixo deles
const MOVED := 24.0              ## daqui para cima o dedo arrastou, e nao tocou

var game: Node3D
var card: Card                   ## a magia levantada, a espera das escolhas
var mine: Array[Card] = []       ## Rajada: as que voce descarta. Roubo: a sua
var theirs: Array[Card] = []     ## Rajada: as que se revelam. Roubo: a dele
var aimed := {}                  ## Troca: o slot ja escolhido, {target_player, slot}
var book: Book                   ## o Cemiterio aberto
var taken: Array[int] = []       ## e o que ja foi escolhido nele
var b_go: Plate
var eye: Eye                     ## no canto do Cemiterio aberto: tira-o da frente da mesa e o traz de volta
var _lit := {}                   ## carta -> brilho
var _tweens := {}                ## e a mudanca de brilho em andamento: a nova toma o lugar dela
var _step := 0                   ## Rajada com a Recarga: 0 = o que ele descarta, 1 = o que se revela
var _ready_drop := false         ## solta aqui, a magia sai
var _waits: Card                 ## o J ja pedido, a espera de uma carta que ainda esta no ar
var _reach := []                 ## os slots que as regras aceitam para a magia levantada: [de quem, qual]
var _reached := []               ## e a partida, o momento dela e a magia em que foram contados


func setup(main: Node3D) -> Casting:
	game = main
	return self


func dress() -> void:
	b_go = game._plate("Usar", 44, true)
	b_go.visible = false
	b_go.pressed.connect(_go)
	eye = Eye.new().make()
	eye.visible = false
	eye.pressed.connect(_peek)
	game.ui.add_child(eye)


func key(c: Card) -> String:
	return OF.get([game.engine.state.players[0].character, c.rank], "") if c != null and c.side == 0 else ""


func owns(c: Card) -> bool:
	return key(c) != ""


## O Cemiterio aberto esta na frente da mesa.
func covers() -> bool:
	return book != null and book.visible


## Mostra a mesa sem perder o que ja foi marcado, ou volta ao Cemiterio.
func _peek() -> void:
	if book == null:
		return
	book.show_up(not book.visible)
	eye.awake = not book.visible
	eye.queue_redraw()
	game.enemy.appear(eye.awake)


## A hora desta magia nas regras e na tela.
func _now(k: String) -> bool:
	return game.phase == {"bj": game.Phase.DRAW, "aj": game.Phase.DRAW, "bk": game.Phase.PICK}.get(k, game.Phase.STRATEGY)


func _free() -> bool:
	return game._spell == null and not game.numeral.busy


## Na Compra o toque marca a carta para o descarte, como as outras. O J da Besta marcado sozinho e o que se pode usar.
func _armed() -> Card:
	if game.phase != game.Phase.DRAW:
		return null
	var c: Card = game.marked[0] if game.marked.size() == 1 else game.selected if game.marked.is_empty() else null
	return c if key(c) == "bj" else null


# ---------------------------------------------------------------- o dedo

## Verdadeiro quando o toque era para uma destas magias.
func press(p: Vector2) -> bool:
	_waits = null  # outro toque desiste do pedido
	if not _free():
		return false
	if book != null:
		_press_book(p)
		return true
	var c: Card = game._hand_at(p)
	if game.phase == game.Phase.DRAW:
		return _press_draw(p, c)
	if card != null:
		return _press_raised(p, c)
	if not owns(c) or game._locked(c) or game._held.has(c) or game._raised.has(c):
		return false
	if not _now(key(c)):
		game._say(WHEN[key(c)], -1, 1.3)
		return true
	game._close_choice()
	game.arena.clear_marks() if game.phase == game.Phase.STRATEGY else null
	game.dragging = c
	return true


func _press_draw(p: Vector2, c: Card) -> bool:
	if not owns(c) or not _now(key(c)) or game._deals.has(c) or game._held.has(c) or game._locked(c):
		if game.selected != null:
			game.selected = null
		return false
	game.dragging = c
	return true


## Com a magia levantada: as escolhas dela.
func _press_raised(p: Vector2, c: Card) -> bool:
	if c == card:
		cancel()
		return true
	var hit := _touched(p) if c == null else c
	match key(card):
		"bq":
			if _lit.has(hit):
				aimed = {"target_player": hit.side, "slot": game.field[hit.side].find(hit)}
				_open_book()
				return true
		"bk":
			if _lit.has(hit):
				_pick_rob(hit)
				return true
		"mq":
			if _lit.has(hit) or hit in mine or hit in theirs:
				_pick_shot(hit)
				return true
			if hit != null and not mine.is_empty():  # um toque errado nao joga fora o que ja foi marcado
				game._say(_why(hit), -1, 1.4, LOW)
				return true
	cancel()
	return c == null


func drag(p: Vector2) -> void:
	var c: Card = game.dragging
	if p.distance_to(game.press_pos) <= MOVED:
		return
	if game.selected == c:
		game.selected = null
	var good := key(c) in ["aj", "ak"] and _over_table(p)
	if good != _ready_drop:
		_ready_drop = good
		c.tween_param("glow", 0.0 if good else 0.7, 0.7 if good else 0.0, 0.12)


## A magia que estava no dedo foi solta.
func release(c: Card, p: Vector2) -> void:
	var k := key(c)
	var moved: bool = p.distance_to(game.press_pos) > MOVED
	if _ready_drop:
		_ready_drop = false
		c.tween_param("glow", 0.7, 0.0, 0.12)
	if not moved:
		if game.phase == game.Phase.DRAW:
			_tap_jack(c)
		else:
			_raise(c)
		return
	game._coming_back.append(c)
	_glow_all([])
	if game.phase == game.Phase.DRAW and game._over_grave(p) and game.toss_by == 1:
		if game._why_not(c) == "":
			var one: Array[Card] = [c]
			game._toss(one, true)
	elif k in ["aj", "ak"] and _over_table(p) and _now(k):
		if k == "aj":
			_use_jack(c)
		else:
			card = c
			_fire({})


func _over_table(p: Vector2) -> bool:
	return p.y < game.vs.y - game.PANEL - 40.0 and p.y > 500.0


## A carta debaixo do dedo: na mesa ou na mao dele.
func _touched(p: Vector2) -> Card:
	var there: Card = game._under(p)
	if there != null:
		if not _lit.has(there) and not there in theirs:  # outra do mesmo slot pode valer
			for side in 2:
				for s in 3:
					var stack: Array = [game.field[side][s]] + game.pile(side, s)
					if there in stack:
						for one: Card in stack:
							if one != null and _lit.has(one):
								return one
		return there
	return game._prey_at(game._seek_px(p) + Vector2(0, 90))


# ---------------------------------------------------------------- levantar e desistir

func _options(c: Card) -> Array:
	var action := {"type": "magic", "player": 0, "card": c.id}
	return game.engine.rules_of(0).magic_options(game.engine, 0, game.engine.state.players[0].find_in_hand(c.id)).map(func(o: Dictionary) -> Dictionary: return o.merged(action)).filter(func(o: Dictionary) -> bool: return game.engine.check(o) == "")


## Os slots em que a magia levantada pode mirar. As regras so mudam quando algo acontece: ate la, a conta de antes vale.
func _targets() -> Array:
	var when := [game.engine, game.engine.events.size(), game.engine.actions.size(), card.id]
	if when == _reached:
		return _reach
	_reached = when
	_reach = []
	for o: Dictionary in _options(card):
		for spot: Array in [[int(o.target_player), int(o.slot)]] if key(card) == "bq" else [[0, int(o.slot)], [1, int(o.target_slot)]]:
			if not spot in _reach:
				_reach.append(spot)
	return _reach


func _raise(c: Card) -> void:
	var k := key(c)
	if not c in game.hand or not _now(k) or not _free():
		return
	if _options(c).is_empty():
		game._say({"bq": "Nada para trocar agora", "bk": "Falta uma carta oculta de cada lado", "mq": "Nada para revelar agora"}.get(k, "Agora não"), -1, 1.3, LOW)
		return
	game.selected = c
	card = c
	_step = 0
	_refresh()
	var says: String = {"bq": "Escolha o slot", "bk": "Escolha a sua carta e a dele", "ak": "Arraste a carta para a mesa",
			"mq": "Marque as que ele descarta" if _robs() else "Marque as suas e as dele"}[k]
	game._say(says, -1, 1.8, game.TOAST_LOW)


func cancel() -> void:
	for c in theirs:
		if is_instance_valid(c):
			_aim_at(c, false)
	if game.selected == card:
		game.selected = null
	card = null
	mine.clear()
	theirs.clear()
	aimed = {}
	_reached = []
	taken.clear()
	_step = 0
	if book != null:
		book.queue_free()
		book = null
		game.enemy.appear(true)
	_glow_all([])


## A magia sai: a tela larga tudo antes, e quem a mostra e o jogo.
func _fire(option: Dictionary) -> void:
	var magic := card
	var k := key(magic)
	var action := option.merged({"type": "magic", "player": 0, "card": magic.id})
	var spent := mine.duplicate()
	var marks := theirs.duplicate()
	cancel()
	game.toast.visible = false
	if game.engine.check(action) != "":
		game._say("Agora não", -1, 1.3)
		return
	match k:
		"bj": await game._recover(action, magic)
		"bq": await game._trade(action, magic)
		"bk": await game._rob(action, magic)
		"aj", "ak": await game._grant(action, magic)
		"mq": await game._burst(action, magic, spent, marks)
	if k in ["bj", "aj"] and game.phase == game.Phase.DRAW:
		game._refill(0.0, true)  # anulada, ela tira uma carta de cada mao


func _process(_delta: float) -> void:
	if b_go == null:
		return
	if card != null and (game.selected != card or not card in game.hand or not _now(key(card)) or not _free()):
		cancel()  # outra carta, a vez do oponente ou o fim da fase tomou o lugar
	if book != null:  # o Cemiterio pode voltar ao baralho com ele aberto
		var there: Array = game.engine.state.discard.map(func(d: CardData) -> int: return d.id)
		if book.cards.any(func(c: Card) -> bool: return not c.id in there):
			cancel()
			game._say("O Cemitério mudou: escolha de novo", -1, 1.6)
	if _waits != null:
		if not is_instance_valid(_waits) or not _waits in game.hand or not _now(key(_waits)) or game.engine.state.players[0].ready:
			_waits = null
		elif not _busy():
			var c := _waits
			_waits = null
			_use_jack(c)
	if card != null and book == null:
		_prune()
		_refresh()
	_buttons()


func _buttons() -> void:
	var text := ""
	var j := _armed()
	if book != null:
		if covers() and key(card) == "bj" and not taken.is_empty():
			text = "Pegar"
	elif j != null:
		text = "Usar"
	elif card != null and key(card) == "mq" and not mine.is_empty():
		text = Lang.say("Descartar %d") % mine.size() if _robs() and _step == 0 else "Atirar"
	b_go.visible = text != "" and _waits == null and _free() and not game.glossary.visible
	b_go.text = text
	eye.visible = book != null
	if b_go.visible and game.warns_low():
		game.toast.visible = false  # o botao usa o mesmo lugar
	var y: float = game.vs.y - game.PANEL - 118.0
	var both: bool = b_go.visible and game.b_toss.visible
	game.b_toss.place(Rect2(game.vs.x * 0.5 - (410.0 if both else 200.0), y, 400, 92))
	b_go.place(Rect2(game.vs.x * 0.5 + (10.0 if both else -200.0), y, 400, 92))
	if book != null:
		game.b_toss.visible = false


func _go() -> void:
	if not _free():
		return
	var j := _armed()
	if book != null:
		_fire({"cards": taken.duplicate()})
	elif j != null:
		_use_jack(j)
	elif card != null and _robs() and _step == 0:
		_step = 1
		game._say("Agora as que se revelam", -1, 1.8, LOW)
	elif card != null:
		_shoot()


# ---------------------------------------------------------------- os brilhos

## O que se pode tocar agora fica aceso; o ja escolhido, mais forte.
func _refresh() -> void:
	var good: Array = []
	match key(card):
		"bq", "bk":
			for spot: Array in _targets():
				var c: Card = game.field[spot[0]][spot[1]]
				if c != null and c.is_in_group("field") and not c in good:
					good.append(c)
		"mq": good = _shots()
	_glow_all(good)


## O oponente continua jogando: a carta marcada que ele levou embora deixa de estar marcada.
func _prune() -> void:
	for row: Array in [mine, theirs]:
		for i in range(row.size() - 1, -1, -1):
			var c: Variant = row[i]
			if is_instance_valid(c) and (c in game.hand or c in game.foe_hand or c.is_in_group("field")) and not (is_same(row, theirs) and c.revealed):
				continue
			if is_instance_valid(c) and c in theirs:
				_aim_at(c, false)
			row.remove_at(i)
	while key(card) == "mq" and theirs.size() > mine.size():
		_aim_at(theirs.pop_back(), false)
	if _step == 1 and mine.is_empty():
		_step = 0


func _glow_all(good: Array) -> void:
	var next := {}
	for c: Card in good + (mine as Array):
		if is_instance_valid(c):
			next[c] = 0.85 if c in mine or c in theirs else 0.5
	for c: Variant in _lit:
		if is_instance_valid(c) and not next.has(c):
			_shine(c, _lit[c], 0.0)
	for c: Card in next:
		if _lit.get(c, 0.0) != next[c]:
			_shine(c, _lit.get(c, 0.0), next[c])
	_lit = next


func _shine(c: Card, from: float, to: float) -> void:
	for was: Variant in _tweens.keys():
		if not is_instance_valid(was) or not _tweens[was].is_valid():
			_tweens.erase(was)
	if _tweens.has(c) and _tweens[c].is_valid():
		_tweens[c].kill()
	_tweens[c] = c.tween_param("glow", from, to, 0.13)


func _aim_at(c: Card, yes: bool) -> void:
	c.param("prey", Color(Kit.hot(0, 0.15), 1.0) if yes else Color(0, 0, 0, 0))


## Com alvos na mao dele, o leque fica aberto.
func opens_hand() -> bool:
	return card != null and key(card) == "mq"


## A Rainha da Rajada sobe sem passar na frente: as vizinhas dela tambem se escolhem.
func digs(c: Card) -> bool:
	return key(c) == "mq"


func lifted(c: Card) -> bool:
	return c in mine


# ---------------------------------------------------------------- J: na Compra

func _tap_jack(c: Card) -> void:
	if game._why_not(c) == "":  # tambem pode ser descartada: marca, como as outras
		game.selected = null
		game._mark(c)
	else:
		game.unmark()
		game.selected = null if game.selected == c else c
	if key(c) == "aj" and (game.marked.size() == 1 and c in game.marked or game.selected == c):  # com o botao a vista nao e preciso dizer nada
		game._say("Arraste para a mesa para usar", -1, 1.6, LOW)


func _busy() -> bool:
	return not _free() or game._flying > 0 or not game._deals.is_empty()


func _use_jack(c: Card) -> void:
	if game.engine.state.players[0].ready:
		game._say("Você já está pronto", -1, 1.3)
		return
	if _busy():
		_waits = c
		return
	if _options(c).is_empty():
		game._say("Nenhuma numeral no Cemitério" if key(c) == "bj" else "Não há mais Ás para buscar", -1, 1.3)
		return
	game.unmark()
	game.selected = c
	card = c
	if key(c) == "aj":
		_fire({})
	else:
		_open_book()


# ---------------------------------------------------------------- o Cemiterio aberto

func _open_book() -> void:
	var copies := 2 if key(card) == "bj" else 1  # de cada valor so interessam tantas quantas se pode levar
	var row: Array[CardData] = []
	var pile: Array = game.engine.state.discard.filter(func(d: CardData) -> bool: return d.is_plain_numeral())
	pile.sort_custom(func(a: CardData, b: CardData) -> bool: return a.rank > b.rank or a.rank == b.rank and a.id < b.id)
	for d: CardData in pile:
		if row.filter(func(r: CardData) -> bool: return r.rank == d.rank).size() < copies:
			row.append(d)
	book = Book.new()
	game.add_child(book)
	book.open(game, row, _title())
	game.ui.move_child(eye, -1)
	eye.awake = false
	eye.color = Kit.ACCENT[0]
	eye.position = Vector2((game.vs.x - 1080.0) * 0.5, (game.vs.y - 1920.0) * 0.5) + Book.ROOM.end - Vector2.ONE * (Eye.R + 12.0) - eye.size * 0.5
	game.toast.visible = false
	game.enemy.appear(false)  # o rosto passaria por cima do quadro
	_glow_all([])


func _title() -> String:
	if key(card) == "bq":
		return "Escolha a carta que entra"
	return ["Pegue até 2 cartas", "Mais uma, ou Pegar", "Duas escolhidas"][taken.size()]


func _press_book(p: Vector2) -> void:
	if not book.visible:
		return  # olhando a mesa, so o olho responde
	var c := book.at(p)
	if c == null:
		if not book.inside(p):
			cancel()
	elif key(card) == "bq":
		_fire(aimed.merged({"numeral": c.id}))
	else:
		_take(c)


func _take(c: Card) -> void:
	if c.id in taken:
		taken.erase(c.id)
	elif taken.size() < 2:
		taken.append(c.id)
	book.chosen = taken
	book.title.text = _title()


# ---------------------------------------------------------------- o Roubo Brutal

## Uma de cada lado, na ordem que o dedo quiser.
func _pick_rob(c: Card) -> void:
	var row := mine if c.side == 0 else theirs
	var again := c in row
	for was in row:
		if was.side == 1:
			_aim_at(was, false)
	row.clear()
	if not again:
		row.append(c)
		if c.side == 1:
			_aim_at(c, true)
	if mine.size() == 1 and theirs.size() == 1:
		_fire({"slot": game.field[0].find(mine[0]), "target_slot": game.field[1].find(theirs[0])})
		return
	if not again:
		game._say("Agora a carta dele" if theirs.is_empty() else "Agora a sua carta", -1, 1.5, LOW)


# ---------------------------------------------------------------- a Rajada Reveladora

## Com a Recarga Rapida armada, quem descarta e o oponente.
func _robs() -> bool:
	return game.engine.state.players[0].redirect_discard


func _hidden(c: Card) -> bool:
	return c.side == 1 and not c.revealed and (c in game.foe_hand or c.is_in_group("field")) and not game._held.has(c)


func _shots() -> Array:
	var source: Array = game.foe_hand if _robs() else game.hand.filter(func(c: Card) -> bool: return c != card)
	var prey: Array = (game.foe_hand + game.field[1] + game.pile(1, 0) + game.pile(1, 1) + game.pile(1, 2)).filter(func(c: Card) -> bool: return c != null and _hidden(c) and not c in mine)
	if _robs():
		return (source if mine.size() < 3 else []) if _step == 0 else prey if theirs.size() < mine.size() else theirs
	return (source if mine.size() < 3 else []) + (prey if theirs.size() < maxi(mine.size(), 1) else theirs)


func _pick_shot(c: Card) -> void:
	if c in mine or (_step == 0 if _robs() else c in game.hand):
		if c in mine:
			mine.erase(c)
			if theirs.size() > mine.size():
				_aim_at(theirs.pop_back(), false)
			if _step == 1 and mine.is_empty():
				_step = 0
		elif mine.size() < 3 and not c in theirs:
			mine.append(c)
	elif c in theirs:
		theirs.erase(c)
		_aim_at(c, false)
	elif theirs.size() < mine.size():
		theirs.append(c)
		_aim_at(c, true)
	else:
		game._say("Primeiro uma carta para descartar", -1, 1.4, LOW)
		return


func _why(c: Card) -> String:
	if c.revealed and c.side == 1 and not _robs():
		return "Essa já está revelada"
	if mine.size() == 3 and (c in game.hand or _robs()):
		return "Só até 3 cartas"
	return "Descarte mais uma para revelar mais" if c.side == 1 else "Essa não vale agora"


func _shoot() -> void:
	if mine.is_empty():
		return
	var ids: Array = []
	for c: Card in mine + theirs:
		ids.append(_id(c, ids))
	_fire({"cards": ids.slice(0, mine.size()), "reveals": ids.slice(mine.size())})


## O numero nas regras. Uma oculta da mao dele, para a tela, pode ser qualquer das que ela nao conhece.
func _id(c: Card, but: Array) -> int:
	if c.side == 0:
		return c.id
	var foe: PlayerState = game.engine.state.players[1]
	for s in 3:
		if game.field[1][s] == c:
			return foe.field[s].main.id
		var over: Array = game.pile(1, s)
		if c in over:
			return foe.field[s].horizontals[over.find(c)].id
	if c.id >= 0:
		return c.id
	var known: Array = game.foe_hand.map(func(o: Card) -> int: return o.id)
	return foe.hand.filter(func(d: CardData) -> bool: return not d.id in known and not d.id in but and not d.revealed).pick_random().id


## O Cemiterio aberto na frente da mesa: as numerais em fileiras, da maior para a menor.
class Book extends Node3D:
	const TOP := 560.0           ## na tela de 1080 x 1920
	const ROOM := Rect2(40, 540, 1000, 800)

	var cards: Array[Card] = []
	var chosen: Array[int] = []
	var title: Plate
	var _frame: Plate
	var _homes := {}
	var _game: Node3D
	var _wide := 0.0
	var _paper := MeshInstance3D.new()
	var _depth := 0.0

	func open(main: Node3D, row: Array[CardData], says: String) -> void:
		_game = main
		_depth = main.HAND_DEPTH - 0.24 * Rig.FAR
		reparent(main.rig, false)
		_paper.mesh = QuadMesh.new()
		_paper.mesh.size = ROOM.size * _unit(_depth * 1.05)
		_paper.material_override = Kit.flat(Kit.VOID)
		_paper.position = main.rig.at(ROOM.get_center(), _depth * 1.05)
		add_child(_paper)
		title = Plate.new().setup(Rect2(), says, 46)
		title.color = Kit.ACCENT[0]
		main.ui.add_child(title)
		var frame := Plate.new().setup(Rect2(), "", 40)
		frame.paper = 0.0
		frame.color = Kit.ACCENT[0]
		main.ui.add_child(frame)
		_frame = frame
		var off := Vector2((main.vs.x - 1080.0) * 0.5, (main.vs.y - 1920.0) * 0.5)
		frame.place(Rect2(ROOM.position + off, ROOM.size))
		title.place(Rect2(Vector2(ROOM.position.x, ROOM.position.y - 96.0) + off, Vector2(ROOM.size.x, 86)))
		tree_exited.connect(func() -> void:
			title.queue_free()
			frame.queue_free())
		var cols := 5 if row.size() <= 10 else 6
		_wide = 165.0 if cols == 5 else 138.0
		var high := _wide * Card.H + 26.0
		var rows := ceili(row.size() / float(cols))
		var up := 54.0 if rows > 2 else 0.0  # a terceira fileira nao encosta no olho
		for i in row.size():
			var face := Card.face_of(row[i].rank, row[i].suit)
			var c := Card.new().setup(face[0], face[1], 0)
			c.remove_from_group("cards")
			c.id = row[i].id
			add_child(c)
			c.front = main.HAND_FRONT + 0.3
			var line := i / cols
			var n := mini(cols, row.size() - line * cols)
			_homes[c] = Vector2(540.0 + (i % cols - (n - 1) * 0.5) * (_wide + 24.0), ROOM.get_center().y + (line - (rows - 1) * 0.5) * high - up)
			c.position = main.rig.at(_homes[c], _depth)
			c.scale = Vector3.ONE * _wide * _unit(_depth)
			cards.append(c)
		title.pop(0.8)

	func show_up(on: bool) -> void:
		visible = on
		title.visible = on
		_frame.visible = on

	func _unit(depth: float) -> float:
		return Rig.HALF * depth / 540.0

	func _process(delta: float) -> void:
		var w := 1.0 - exp(-delta * 16.0)
		for c in cards:
			var yes := c.id in chosen
			c.position = c.position.lerp(_game.rig.at(_homes[c] + Vector2(0, -14.0 if yes else 0.0), _depth), w)
			c.param("glow", 0.85 if yes else 0.0)

	func at(p: Vector2) -> Card:
		for c in cards:
			var off: Vector2 = _ref(p) - _homes[c]
			if absf(off.x) < _wide * 0.5 + 10.0 and absf(off.y) < _wide * Card.H * 0.5 + 10.0:
				return c
		return null

	func inside(p: Vector2) -> bool:
		return ROOM.has_point(_ref(p))

	func _ref(p: Vector2) -> Vector2:
		return Vector2(p.x - _game.vs.x * 0.5 + 540.0, _game._ref(p.y))
