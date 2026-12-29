extends Node3D
## Prototipo das comodidades da mesa: o que as tres opcoes tem em comum. O jogo nao muda; isto se apoia nele por fora.
##   os montes com a altura de verdade, a volta das cartas ao baralho, o anuncio das fases, a conta do valor e o dedo.
## Cada opcao (giz.gd, pecas.gd, debrucar.gd) diz como tudo isso aparece e com que gesto.

const Letra := preload("res://scripts/debug/mesa/letra.gd")
const Leitura := preload("res://scripts/debug/mesa/leitura.gd")
const Aviso := preload("res://scripts/debug/mesa/aviso.gd")
const UP := Color("6CC47A")
const DOWN := Color("D45D4A")
const THICK := 0.008           ## altura de uma carta no monte
const LAYERS := 12             ## cartas desenhadas em cada monte, no maximo
const SEEN := 12               ## quantas o jogo guarda no monte do Cemiterio
const MOVED := 60.0

var demo: Demo
var game: Node3D
var reader: Keywords
var deck_count := 0            ## o que esta escrito agora
var grave_count := 0
var locked := false            ## ha um anuncio na tela
var announced := []            ## os anuncios que ja sairam, para a conferencia
var returned := 0              ## quantas cartas ja voltaram ao baralho na tela
var fixes := 0                 ## vezes em que a conta da tela precisou ser acertada com a das regras

var _engine: MatchEngine
var _layers: Array[Card] = []
var _landed := {}
var _queue: Array[Dictionary] = []
var _coming := 0               ## cartas que as regras ja puseram no baralho e a tela ainda nao
var _back := false             ## a volta esta acontecendo
var _calm := 0.0
var _reading := false
var _stalled := 0.0
var _said := ""
var _eater := Control.new()
var _pending := false          ## o toque espera para saber se e toque, leitura ou gesto
var _from := Vector2.ZERO
var _taken := false            ## o gesto da opcao ficou com este toque


func run(d: Demo) -> void:
	demo = d
	game = d.game
	reader = Leitura.new()
	reader.desk = self
	game.keywords.queue_free()
	game.keywords = reader
	game.glossary.keywords = reader
	game.add_child(reader.setup(game))
	for c: Card in get_tree().get_nodes_in_group("cards"):
		if c.spot == Arena.DECK:
			c.queue_free()
	for i in LAYERS:
		var c := Card.new().setup(1, 0, 0)
		c.remove_from_group("cards")
		game.add_child(c)
		c.basis = Basis(Quaternion(Vector3.UP, ((i * 5) % 7 - 3) * 0.014) * Card.lying(false)).scaled(Vector3.ONE * Arena.PILE)
		c.position = Arena.DECK
		c.spot = Arena.DECK
		c.lie_down(0.0)
		c.visible = false
		_layers.append(c)
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	_eater.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eater.mouse_filter = Control.MOUSE_FILTER_STOP
	_eater.visible = false
	top.add_child(_eater)
	RenderingServer.frame_pre_draw.connect(_stack_up)
	build()


# ----------------------------------------------------------- o que cada opcao diz

func build() -> void: pass
func show_counts(_delta: float) -> void: pass
func show_first(_who: int, _picking: bool, _bright: bool) -> void: pass
func show_slots(_delta: float) -> void: pass
func announce(_aviso: Control, _title: String, _phrase: String) -> void: pass
func carry(_cards: Array[Card]) -> void: pass
func account(_r: Keywords, _sum: Dictionary, _c: Card, _round: int) -> void: pass
func crew(_c: Card, _side: int, _s: int) -> Array: return []
func grabs(_p: Vector2) -> bool: return false          ## este ponto da mesa comeca o gesto da opcao?
func gesture(_from: Vector2, _to: Vector2) -> bool: return false
func gesture_end() -> void: pass


## Lendo uma carta, o rosto dele sai de tras da conta.
func reading(on: bool) -> void:
	_reading = on
	game.foe_tag.modulate.a = 0.0 if on else 1.0
	if not on:
		game.stand.visible = true
	game.enemy.appear(not on)
	if on:
		await game.fx.wait(0.16)
		game.stand.visible = not _reading  # nem um grao dele sobra


# ------------------------------------------------------------------------ contas

func state() -> MatchState:
	return game.engine.state


## De onde vem o valor de um slot. Os termos sao [texto, legenda, cor]. "known" = nada nele esta oculto para voce.
func sum(side: int, s: int) -> Dictionary:
	var slot: FieldSlot = state().players[side].field[s]
	var out := {"terms": [], "steps": [], "total": 0, "base": 0, "known": true, "plain": true}
	if slot.main == null:
		return out
	var face_up := func(card: CardData) -> bool: return side == 0 or card.revealed
	var now := 0
	if face_up.call(slot.main):
		var m := slot.main
		var was: int = m.rank if m.transformed > 0 and m.rank != CardData.ACE else m.value()
		out.base = was
		now = m.value()
		out.terms.append([str(now), "era %d" % was if was != now else "Ás virou\n%d" % now if m.rank == CardData.ACE else "carta", UP if now > was else DOWN if now < was else Kit.CREAM])
		out.steps.append(now)
		out.plain = was == now
		for mod: Dictionary in m.modifiers:
			var amount := int(mod.amount)
			var good := amount > 1 if mod.mode == "mul" else amount > 0
			now = now * amount if mod.mode == "mul" else now + amount
			out.terms.append(["×%d" % amount if mod.mode == "mul" else signed(amount), _source(str(mod.source)), UP if good else DOWN])
			out.steps.append(now)
			out.plain = false
	else:
		out.known = false
		out.terms.append(["?", "oculta", Kit.CREAM])
		out.steps.append(0)
	for h in slot.horizontals:
		out.plain = false
		if face_up.call(h):
			var v := h.combat_value()
			now += v
			out.terms.append([signed(v), "reforço" if h.modifiers.is_empty() else "reforço\n" + _short(h), UP if v >= 0 else DOWN])
		else:
			out.known = false
			out.terms.append(["+?", "reforço\noculto", Kit.CREAM])
		out.steps.append(now)
	out.total = now if out.known else -1
	return out


static func signed(v: int) -> String:
	return "+%d" % v if v >= 0 else "–%d" % -v


static func number(v: int) -> String:
	return str(v) if v >= 0 else "–%d" % -v


func _short(card: CardData) -> String:
	var t := str(card.value())
	for mod: Dictionary in card.modifiers:
		t += " ×%d" % int(mod.amount) if mod.mode == "mul" else " " + signed(int(mod.amount))
	return t


func _source(who: String) -> String:
	return {"besta": "Fúria\nSelvagem", "mosqueteiro": "Tiro\nCerteiro"}.get(who, who.capitalize())


func tone(it: Dictionary) -> Color:
	return Kit.CREAM if not it.known or it.total == it.base else UP if it.total > it.base else DOWN


## A conta em uma linha: "7 ×2 +3".
func line_of(it: Dictionary) -> String:
	return " ".join(it.terms.map(func(t: Array) -> String: return t[0]))


# ---------------------------------------------------------------------- o quadro

func _process(delta: float) -> void:
	if game == null:
		return
	if _engine != game.engine:
		_meet()
	for c: Card in game._deals:
		var d: Dictionary = game._deals[c]
		if _back or not _queue.is_empty():  # primeiro as cartas voltam, depois saem do baralho
			d.t0 += delta
			c.visible = false
			d.erase("mesa")
		elif not d.has("mesa"):  # sai de cima do monte, com a altura que ele tem
			d["mesa"] = true
			c.visible = true
			d.from = game.rig.goal.affine_inverse() * Transform3D(Basis(Card.lying(false)).scaled(Vector3.ONE * Arena.PILE), Arena.DECK + Vector3.UP * (_height(deck_count) + 0.02 * (d.n - d.o)))
	_count(delta)
	_phase()
	var fighting: bool = game._fighting
	visible = not fighting and game.ui.visible
	show_counts(delta)
	show_slots(delta)
	var st := state()
	var fits: bool = st.turn == game.turn and st.winner < 0
	var picking: bool = fits and st.phase == MatchState.Phase.COMBAT
	show_first(st.first_player if fits else -1, picking, picking and (game.phase == game.Phase.PICK or st.selection != [-1, -1]))
	if locked:
		game.b_ready.enabled = false


func _meet() -> void:
	_engine = game.engine
	_engine.event_emitted.connect(_heard.bind(_engine))
	_queue.clear()
	_landed.clear()
	_coming = 0
	grave_count = 0
	_said = ""


func _heard(e: Dictionary, which: MatchEngine) -> void:
	if which == game.engine and e.type == "deck_reshuffled":
		_coming += int(e.count)
		var rest := state().discard
		_queue.append({"count": int(e.count), "rest": rest.size(), "ids": rest.map(func(c: CardData) -> int: return c.id), "labels": rest.map(func(c: CardData) -> String: return c.label())})


## Nada no ar e nenhuma magia no meio: a tela e as regras tem de dizer o mesmo.
func quiet() -> bool:
	return (game._spell == null or game._spell is Aviso) and game._flying == 0 and game._held.is_empty() and game._raised.is_empty() and game._deals.is_empty() \
			and not game._fighting and not game._acting and game.phase in [game.Phase.DRAW, game.Phase.STRATEGY, game.Phase.PICK] and state().turn == game.turn


func _count(delta: float) -> void:
	for c: Variant in _landed.keys():
		if not is_instance_valid(c):
			_landed.erase(c)
		elif not c in game.grave:
			_landed.erase(c)
			if not c.is_queued_for_deletion():  # uma magia a tirou do monte; a que so foi para o fundo dele continua contando
				grave_count = maxi(0, grave_count - 1)
	for c: Card in game.grave:
		if not _landed.has(c) and c.is_in_group("field") and Vector2(c.global_position.x - Arena.GRAVE.x, c.global_position.z - Arena.GRAVE.z).length() < 0.15:
			_landed[c] = true
			grave_count += 1
	_calm = _calm + delta if quiet() else 0.0
	if not _back and not _queue.is_empty():
		_stalled = _stalled + delta if not game._deals.is_empty() else 0.0
		# Nunca por cima do golpe: na hora calma, ou logo antes de as cartas da Compra sairem do baralho.
		var buying: bool = not game._deals.is_empty() and not game._fighting
		if _calm > 0.0 or buying and (grave_count >= _queue[0].rest + _queue[0].count or _stalled > 0.7):
			_return(_queue.pop_front())
	elif _queue.is_empty():
		_stalled = 0.0
	if _calm > 0.12 and not _back and _queue.is_empty() and grave_count != state().discard.size():
		fixes += 1
		print("ACERTO %d -> %d depois de %s" % [grave_count, state().discard.size(), game.engine.events.slice(-4).map(func(e: Dictionary) -> String: return e.type)])
		grave_count = state().discard.size()
	deck_count = maxi(0, state().deck.size() - _coming)


func _height(n: int) -> float:
	return 0.03 + n * THICK


## Os dois montes com a altura do que eles tem de verdade, por cima do que o jogo lhes deu.
func _stack_up() -> void:
	if game == null or not is_instance_valid(game):
		return
	var n := ceili(deck_count / 54.0 * LAYERS)
	for i in LAYERS:
		var c := _layers[i]
		c.visible = i < n and game.ui.visible
		c.rest = 0.03 + deck_count * THICK * (i + 1) / maxf(n, 1)
		c.position.y = c.rest
	var there: Array = game.grave.filter(func(c: Card) -> bool: return is_instance_valid(c) and _landed.has(c) and c.is_in_group("field"))
	for i in there.size():
		var c: Card = there[i]
		var to: float = 0.03 + maxi(grave_count, there.size()) * THICK * (i + 1) / there.size()
		var was: float = c.get_meta("mesa_y", c.global_position.y)
		was = lerpf(was, to, 0.25)
		c.set_meta("mesa_y", was)
		c.global_position.y = was
		c.rest = was


# --------------------------------------------------------- a volta para o baralho

func _return(q: Dictionary) -> void:
	_back = true
	_stalled = 0.0
	var out: Array[Card] = []
	for c: Card in game.grave.duplicate():
		if out.size() < q.count and _landed.has(c) and not (c.id in q.ids or c.label != "" and c.label in q.labels):
			out.append(c)
			game.grave.erase(c)
			_landed.erase(c)
	while out.size() < q.count:  # as do fundo, que a tela ja nao guardava
		var c := Card.new().setup(1, 0, 0)
		game.add_child(c)
		c.conceal(true)
		c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * 0.04)
		out.push_front(c)
	_fill_grave()
	for c in out:
		c.pick_up()
		c.rest = 0.0
		c.clean(0.10)
		c.front = Card.FLYING
	await carry(out)
	_back = false


## O monte continua com o que ficou nele de verdade.
func _fill_grave() -> void:
	var here: Array = game.grave.map(func(c: Card) -> String: return c.label)
	var ids: Array = game.grave.map(func(c: Card) -> int: return c.id)
	for card: CardData in state().discard:
		if game.grave.size() >= mini(SEEN, state().discard.size()):
			return
		if card.id in ids or card.label() in here:
			continue
		var c := lay_grave(card)
		game.grave.erase(c)
		game.grave.push_front(c)
		_landed[c] = true


## De quem e a cor desta carta no Cemiterio.
func owner_of(_card: CardData) -> int:
	return 0


## Uma carta aberta deitada no Cemiterio.
func lay_grave(card: CardData) -> Card:
	var face := Card.face_of(card.rank, card.suit)
	var c := Card.new().setup(face[0], face[1], owner_of(card))
	game.add_child(c)
	c.id = card.id
	c.label = card.label()
	c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, randf_range(-0.22, 0.22)) * Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * 0.03)
	c.spot = Arena.GRAVE
	c.lie_down(0.03)
	game.grave.append(c)
	return c


## A carta deixou o Cemiterio, e a carta chegou ao baralho.
func leaves(_c: Card) -> void:
	grave_count = maxi(0, grave_count - 1)


func arrives(c: Card) -> void:
	_coming = maxi(0, _coming - 1)
	returned += 1
	c.queue_free()


func grave_xf() -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * (_height(grave_count) + 0.01))


func deck_xf() -> Transform3D:
	return Transform3D(Basis(Card.lying(false)).scaled(Vector3.ONE * Arena.PILE), Arena.DECK + Vector3.UP * (_height(deck_count) + 0.01))


# ---------------------------------------------------------------------- anuncios

func _phase() -> void:
	if locked or not game.ui.visible or _back or not _queue.is_empty():
		return  # as cartas voltam ao baralho antes de a fase ser anunciada
	var t: int = game.turn
	if game._phase_name == "Compra" and state().phase == MatchState.Phase.DRAW and state().turn == t and _said != "c%d" % t:
		_said = "c%d" % t
		var most: int = game.engine.config.discard_limit
		_announce("Compra", "Descarte até %d e compre no baralho" % most if game.draw_by == 1 else "Descarte até %d e receba outras" % most)
	elif game.phase == game.Phase.STRATEGY and state().phase == MatchState.Phase.STRATEGY and _said != "e%d" % t:
		_said = "e%d" % t
		_announce("Estratégia", "Posicione até 3 cartas e 1 reforço")


func _announce(title: String, phrase: String) -> void:
	locked = true
	_pending = false
	game._let_go()
	_eater.visible = true
	var it: Control = Aviso.new()
	game.ui.add_child(it)
	var mine: bool = game._spell == null
	if mine:
		game._spell = it  # enquanto ele fala, nem voce nem o oponente jogam
	announced.append(title)
	game.fx.sfx("phase-change", 1.0, -8.0)
	announce(it, title, phrase)
	await game.fx.wait(1.75)
	await it.leave()
	if mine and game._spell == it:
		game._spell = null
	it.queue_free()
	_eater.visible = false
	locked = false
	game._update_ready()


# ------------------------------------------------------------------------ o dedo

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			press(e.position)
		else:
			release(e.position)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and game != null and game.pointer_down:
		drag(e.position)


## Nada levantado, nada no meio: segurar pode ser para ler.
func may_read() -> bool:
	return game.phase in [game.Phase.STRATEGY, game.Phase.PICK] and game._spell == null and game.selected == null and game.summon == null and game.swapping < 0 \
			and game.casting.card == null and game.casting.book == null and not game.numeral.busy and not locked


func press(p: Vector2) -> void:
	if locked:
		return
	if may_read() and not game.menu.visible and not game.glossary.visible and game._hand_at(p) == null and not game.numeral.touches(p):
		var c: Card = reader.card_at(p)
		if c != null and reader.reads(c) or grabs(p):
			_pending = true
			_taken = false
			_from = p
			game.pointer_down = true
			game.press_pos = p
			game.drag_pos = p
			game.pacer.close()
			return
	game.press(p)


func drag(p: Vector2) -> void:
	if not _pending:
		game.drag(p)
		return
	game.drag_pos = p
	if not _taken and reader.held == null and gesture(_from, p):
		_taken = true


## So agora se sabe: foi leitura, foi o gesto da opcao ou foi um toque comum, que segue para o jogo.
func release(p: Vector2) -> void:
	if not _pending:
		game.release(p)
		return
	_pending = false
	game.pointer_down = false
	gesture_end()
	if _taken or reader.used or reader.held != null or p.distance_to(_from) > MOVED:
		return
	game.press(_from)
	game.release(_from)


# ----------------------------------------------------------------------- comum

func letra(high: float, most := 9.0, stretch := 1.0, front := 0.3) -> MeshInstance3D:
	var l: MeshInstance3D = Letra.new().setup(high, most, stretch, front)
	add_child(l)
	return l


## O nome de quem escolhe primeiro, na frase.
func first_line(who: int, bright: bool) -> String:
	var her: String = Kit.NAMES[1].capitalize()
	if bright and game.phase == game.Phase.PICK:
		return "Sua vez: você escolhe primeiro" if who == 0 else "%s já escolheu. Sua vez" % her
	return "Você escolhe primeiro" if who == 0 else "%s escolhe primeiro" % her


## Slot vazio na tela, nas horas em que isso importa.
func is_empty(side: int, s: int) -> bool:
	return game.field[side][s] == null and state().phase != MatchState.Phase.DRAW and state().turn == game.turn and game.phase != game.Phase.DRAW


func in_combat() -> bool:
	return state().phase == MatchState.Phase.COMBAT


## A faixa da mesa perto de voce, abaixo dos slots.
func on_strip(p: Vector2) -> bool:
	var at: Vector3 = game._table_at(p)
	return absf(at.x) < Arena.HALF.x + 0.2 and at.z > 1.85 and at.z < Arena.HALF.y + 0.2


## O botao da Compra e a Magia Numeral usam o mesmo lugar da faixa.
func strip_free() -> bool:
	return not game.b_toss.visible and not game.casting.b_go.visible and game.numeral.k < 0.05 and not game.b_back.visible
