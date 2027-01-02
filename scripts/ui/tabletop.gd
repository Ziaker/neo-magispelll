class_name Tabletop
extends Node3D
## O que a mesa conta por si (Comodidades da mesa, docs/GDD.md 13.3): os montes com a altura e o total de verdade, a volta das cartas do
## Cemiterio ao baralho, o valor de cada slot a giz, o 1 dos vazios, quem escolhe primeiro, o anuncio das fases e o olho que mostra de perto
## as suas cartas. E ele quem espera o dedo sair de uma carta do campo, para saber se foi um toque ou se era para ler.

const UP := Color("6CC47A")
const DOWN := Color("D45D4A")
const DECK_INK := Color("EFE7D6")
const THICK := 0.008           ## altura de uma carta no monte
const LAYERS := 12             ## cartas desenhadas no baralho cheio
const KEPT := 12               ## quantas o monte do Cemiterio guarda na mesa
const MOVED := 60.0            ## o dedo andou mais que isto: nao foi um toque
const NEAR := 6.25             ## a vista de perto: distancia da camera ate o meio da mesa
const TIP := 64.0              ## e a inclinacao, em graus

var game: Node3D
var speaks := true             ## anuncia a Compra e a Estrategia; nos roteiros antigos, nao
var locked := false            ## ha um anuncio na tela
var leaning := false
var bare := false              ## sem o baralho: a tela de escolha de personagem usa a mesa
var eye: Eye
var badge := Label.new()
var deck_count := 0            ## o que esta escrito agora
var grave_count := 0

var _engine: MatchEngine
var _layers: Array[Card] = []
var _landed := {}              ## as que ja pousaram no Cemiterio -> altura de agora
var _queue: Array[Dictionary] = []  ## voltas ao baralho que a mesa ainda nao mostrou
var _coming := 0               ## cartas que as regras ja puseram no baralho e a mesa ainda nao
var _back := false             ## uma volta esta acontecendo
var _calm := 0.0               ## ha quanto tempo nada acontece
var _asked := false            ## a Compra espera pela volta
var _stalled := 0.0            ## e ha quanto tempo
var _said := ""                ## o ultimo anuncio: fase e turno
var _eater := Control.new()    ## durante o anuncio nenhum toque passa
var _pending := false          ## o dedo esta numa carta do campo
var _from := Vector2.ZERO
var _through := {}             ## as suas ocultas vistas de perto -> o verso delas
var _went := 0.0               ## quanto a mesa ja chegou perto
var _deck := TableText.new().setup(0.36, 0.56, 1.45, 1.42)
var _grave := TableText.new().setup(0.33, 0.48, 1.45, 1.42).wiped(1.38, Vector2(0.70, 0.67) * Arena.PILE)
var _total := [[], []]
var _line := [[], []]
var _ones := [[], []]
var _sums := [[{}, {}, {}], [{}, {}, {}]]  ## a conta de cada slot, guardada enquanto nada nele muda
var _ids := {}  ## os ids do Cemiterio conferidos no quadro, reaproveitados
var _dead := []  ## cartas que saem de _landed neste quadro
var _under: Array[MeshInstance3D] = []  ## o lado de baixo das cartas do baralho, menos o da ultima

static var _top_mesh: ArrayMesh     ## carta so com o verso e a borda
static var _under_mesh: ArrayMesh   ## e so com a face


func setup(main: Node3D) -> Tabletop:
	game = main
	return self


func _ready() -> void:
	for i in LAYERS:
		var c := Card.new().setup(1, 0, 0)
		c.remove_from_group("cards")  # o baralho nao e de ninguem: nao toma a cor dos jogadores
		game.add_child.call_deferred(c)
		c.basis = Basis(Quaternion(Vector3.UP, ((i * 5) % 7 - 3) * 0.014) * Card.lying(false)).scaled(Vector3.ONE * Arena.PILE)
		c.position = Arena.DECK
		c.spot = Arena.DECK
		c.lie_down(0.0)
		c.visible = false
		c.param("ink", DECK_INK.darkened(0.12))
		c._mats[1].set_shader_parameter("blank", 1.0)  # o total fica no lugar da estrela
		_layers.append(c)
		for m in c._mats:
			m.render_priority = -i  # a de cima primeiro: o que ela tapa nao precisa ser pintado
		if i > 0:
			_split(c)
	add_child(_deck)
	add_child(_grave)
	for side in 2:
		for s in 3:
			_total[side].append(TableText.new().setup([0.34, 0.476][side], 1.2, 1.35).wiped())
			_line[side].append(TableText.new().setup([0.204, 0.306][side], 1.32, 1.35).wiped())
			_ones[side].append(TableText.new().setup(0.527, 1.0, 1.3, 0.1))
			for t: TableText in [_total[side][s], _line[side][s], _ones[side][s]]:
				t.goal = 0.0
				add_child(t)
			_ones[side][s].lay(Arena.slot_pos(side, s))
	badge.text = "1º"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_font_size_override("font_size", 44)
	badge.modulate.a = 0.0
	eye = Eye.new().make()
	eye.modulate.a = 0.0
	eye.pressed.connect(func() -> void: sit_back() if leaning else lean())
	badge.add_theme_color_override("font_color", Color.WHITE)  # a cor de verdade vem em self_modulate
	for node: Control in [badge, eye]:
		game.ui.add_child(node)
		game.ui.move_child(node, 0)
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	_eater.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eater.visible = false
	top.add_child(_eater)
	wear_font()


## Numa pilha deitada, a face virada para a mesa nunca aparece: ela vira uma peca a parte, so desenhada quando a pilha salta e gira.
func _split(c: Card) -> void:
	var mi: MeshInstance3D = c.body.get_child(0)
	if _top_mesh == null:
		_top_mesh = ArrayMesh.new()
		_under_mesh = ArrayMesh.new()
		for s in 3:
			(_under_mesh if s == 0 else _top_mesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
	mi.mesh = _top_mesh
	for s in 2:
		mi.set_surface_override_material(s, c._mats[s + 1])
	var face := MeshInstance3D.new()
	face.mesh = _under_mesh
	face.material_override = c._mats[0]
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.visible = false
	c.body.add_child(face)
	_under.append(face)


func wear_font() -> void:
	badge.add_theme_font_override("font", Kit.FONT)
	for t: TableText in [_deck, _grave] + _total[0] + _total[1] + _line[0] + _line[1] + _ones[0] + _ones[1]:
		t.redo()


# --------------------------------------------------------------------- as contas

## De onde vem o valor de um slot. Os termos sao [texto, nome, cor]. "known" = nada nele esta oculto para voce; "plain" = nada mexeu na carta.
func sum(side: int, s: int) -> Dictionary:
	var slot: FieldSlot = game.engine.state.players[side].field[s]
	var out := {"terms": [], "total": 0, "base": 0, "known": true, "plain": true}
	if slot.main == null:
		return out
	var now := 0
	var m := slot.main
	if side == 0 or m.revealed:
		var was: int = m.rank if m.transformed > 0 and m.rank != CardData.ACE else m.value()  # a Ilusao Arcana muda o valor impresso
		now = m.value()
		out.base = was
		out.plain = was == now
		var name := Lang.say("era %d") % was if was != now else Lang.say("Ás virou\n%d") % now if m.rank == CardData.ACE else Lang.say("carta")
		out.terms.append([str(now), name, UP if now > was else DOWN if now < was else Kit.CREAM])
		for mod: Dictionary in m.modifiers:
			var by := int(mod.amount)
			var times: bool = mod.mode == "mul"
			now = now * by if times else now + by
			out.terms.append(["×%d" % by if times else signed(by), _source(mod.source), UP if by > (1 if times else 0) else DOWN])
			out.plain = false
	else:
		out.known = false
		out.terms.append(["?", Lang.say("oculta"), Kit.CREAM])
	for h in slot.horizontals:
		out.plain = false
		if side == 0 or h.revealed:
			var v := h.combat_value()
			now += v
			out.terms.append([signed(v), Lang.say("reforço") + ("" if h.modifiers.is_empty() else "\n" + _short(h)), UP if v >= 0 else DOWN])
		else:
			out.known = false
			out.terms.append(["+?", Lang.say("reforço\noculto"), Kit.CREAM])
	out.total = now if out.known else -1
	return out


## A letra Giz nao tem o sinal de menos: vai o travessao.
static func signed(v: int) -> String:
	return "+%d" % v if v >= 0 else "–%d" % -v


static func number(v: int) -> String:
	return str(v) if v >= 0 else "–%d" % -v


static func tone(it: Dictionary) -> Color:
	return Kit.CREAM if not it.known or it.total == it.base else UP if it.total > it.base else DOWN


func _short(card: CardData) -> String:
	var t := str(card.value())
	for mod: Dictionary in card.modifiers:
		t += " ×%d" % int(mod.amount) if mod.mode == "mul" else " " + signed(int(mod.amount))
	return t


func _source(who: String) -> String:
	var name: String = Lang.say({"besta": "Fúria Selvagem", "mosqueteiro": "Tiro Certeiro"}.get(who, who.capitalize()))
	var cut := name.find(" ")
	return name if cut < 0 else name.left(cut) + "\n" + name.substr(cut + 1)


# ---------------------------------------------------------------------- o quadro

func _process(delta: float) -> void:
	if game.engine == null:
		return
	if _engine != game.engine:
		_meet()
	_count(delta)
	_stack_up()
	_announce_phase()
	visible = game.ui.visible and not game._fighting
	_show_values()
	_show_first(delta)
	_show_eye(delta)
	if locked:
		game.b_ready.enabled = false


func _meet() -> void:
	if _engine != null and _engine.event_emitted.is_connected(_heard):
		_engine.event_emitted.disconnect(_heard)
	_engine = game.engine
	_engine.event_emitted.connect(_heard)
	_queue.clear()
	_landed.clear()
	_coming = 0
	_stalled = 0.0
	grave_count = 0
	_said = ""


func _heard(e: Dictionary) -> void:
	if _engine == game.engine and e.type == "deck_reshuffled":
		_coming += int(e.count)
		var rest := _engine.state.discard
		_queue.append({"count": int(e.count), "need": rest.size() + int(e.count), "ids": rest.map(func(c: CardData) -> int: return c.id),
				"labels": rest.map(func(c: CardData) -> String: return c.label())})


## Nada no ar e nenhuma magia no meio: a mesa e as regras tem de dizer o mesmo.
func quiet() -> bool:
	return (game._spell == null or game._spell is Notice) and game._flying == 0 and game._held.is_empty() and game._raised.is_empty() and game._deals.is_empty() \
			and not game._fighting and not game._acting and game.phase != game.Phase.BUSY and game.engine.state.turn == game.turn


## O monte da mesa ja mostra o que as regras dizem.
func settled() -> bool:
	return _queue.is_empty() and not _back and _calm > 0.12


## Espera o dedo ou outra coisa parecida: nada levantado, nada no meio.
func idle() -> bool:
	return game.phase in [game.Phase.STRATEGY, game.Phase.PICK] and game._spell == null and game.selected == null and game.summon == null and game.swapping < 0 \
			and game.casting.card == null and game.casting.book == null and not game.numeral.busy and not locked and not game.reading()


# ---------------------------------------------------------------------- os montes

func _height(n: int) -> float:
	return 0.03 + n * THICK


## De onde uma carta sai do baralho.
func deck_top() -> float:
	return _height(deck_count)


## A altura em que a carta "i" do monte do Cemiterio descansa.
func grave_y(i: int) -> float:
	return 0.03 + maxi(grave_count, game.grave.size()) * THICK * (i + 1) / maxf(game.grave.size(), 1)


## A Compra espera por isto: primeiro as cartas voltam ao baralho, depois saem dele.
func restored() -> void:
	_asked = true
	while not _queue.is_empty() or _back:
		await get_tree().process_frame
	_asked = false


func _near_grave(c: Card) -> bool:
	return Vector2(c.global_position.x - Arena.GRAVE.x, c.global_position.z - Arena.GRAVE.z).length() < 0.3


func _count(delta: float) -> void:
	_dead.clear()
	for c: Variant in _landed:
		if not is_instance_valid(c) or not c in game.grave:
			_dead.append(c)
	for c: Variant in _dead:
		_landed.erase(c)
		if is_instance_valid(c) and not c.is_queued_for_deletion():  # uma magia a tirou do monte; a que so foi para o fundo dele continua contando
			grave_count = maxi(0, grave_count - 1)
	for c: Card in game.grave:
		if not _landed.has(c) and c.is_in_group("field") and _near_grave(c):
			_landed[c] = c.global_position.y
			grave_count += 1
	_calm = _calm + delta if quiet() else 0.0
	if not _queue.is_empty() and not _back:
		_stalled = _stalled + delta if _asked else 0.0
		# Nunca por cima do golpe: na hora calma, ou logo antes de as cartas da Compra sairem do baralho.
		var buying: bool = _asked and not game._fighting and (grave_count >= _queue[0].need or _stalled > 2.0)
		if buying or _calm > 0.0 and game.grave.all(_near_grave):
			_return(_queue.pop_front())
	if _calm > 0.12 and not _back and _queue.is_empty():
		var kept: Array = game.engine.state.discard
		grave_count = kept.size()
		_ids.clear()
		for d: CardData in kept:
			_ids[d.id] = true
		var all := true
		var stray := false
		for c: Card in game.grave:
			all = all and _landed.has(c)
			stray = stray or c.id >= 0 and not _ids.has(c.id)
		if all and stray:
			_restock()  # uma carta que caiu depois da volta, e ja esta no baralho
	deck_count = maxi(0, game.engine.state.deck.size() - _coming)


func _stack_up() -> void:
	var n := ceili(deck_count / 54.0 * LAYERS)
	for i in LAYERS:
		var c := _layers[i]
		c.visible = i < n and game.arena.visible and not bare
		c.rest = 0.03 + deck_count * THICK * (i + 1) / maxf(n, 1)
		if not is_equal_approx(c.position.y, c.rest):
			c.position.y = c.rest
		if i > 0:
			_under[i - 1].visible = c._rise > 0.0
	for i in game.grave.size():
		var c: Card = game.grave[i]
		if _landed.has(c) and c.is_in_group("field"):
			var y := grave_y(i)
			_landed[c] = lerpf(_landed[c], y, 0.25)
			if absf(_landed[c] - y) < 0.001:
				_landed[c] = y
			if not is_equal_approx(c.global_position.y, _landed[c]):
				c.global_position.y = _landed[c]
			c.rest = _landed[c]
	_deck.goal = 1.0 if game.arena.visible else 0.0
	_deck.write(str(deck_count), DECK_INK)
	_deck.lay(Arena.DECK + Vector3(0, deck_top() + 0.02, 0))
	_grave.write(str(grave_count), Kit.CREAM)
	_mark_grave()


## O total do Cemiterio entra no lugar do naipe grande da carta do topo, que e so desenho: o numero e o naipe pequeno dela continuam a vista.
## Ele acompanha a carta, torta como ela caiu.
func _mark_grave() -> void:
	var top: Card = null
	for c: Card in game.grave:
		if _landed.has(c) and c.is_in_group("field"):
			top = c
	_grave.back.visible = top != null
	if top == null:
		_grave.lay(Arena.GRAVE + Vector3(0, 0.02, 0))
		return
	var at := top.global_transform * Vector3(0.115, -0.338, 0.0) + Vector3.UP * 0.02
	var turn := top.global_transform.basis.get_rotation_quaternion()
	if _grave.position != at or not _grave.quaternion.is_equal_approx(turn):
		_grave.position = at
		_grave.quaternion = turn


# --------------------------------------------------------- a volta para o baralho

func _return(q: Dictionary) -> void:
	_back = true
	_stalled = 0.0
	var out: Array[Card] = []
	for c: Card in game.grave.duplicate():
		if out.size() < q.count and _landed.has(c) and not (c.id in q.ids or c.id < 0 and c.label in q.labels):
			out.append(c)
			game.grave.erase(c)
			_landed.erase(c)
			game.keywords.forget(c)
	while out.size() < q.count:  # as do fundo, que a mesa ja nao guardava
		var c := Card.new().setup(1, 0, 0)
		game.add_child(c)
		c.conceal(true)
		c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * 0.04)
		out.push_front(c)
	_restock()
	await _carry(out)
	_back = false


## O monte fica com as mais novas das que as regras deixaram, cada uma na cor de quem a usou.
func _restock() -> void:
	var old: Array = game.grave.duplicate()
	game.grave.clear()
	for card: CardData in game.graveyard.inside().slice(-KEPT):
		var side: int = game.graveyard.whose.get(card.id, 0)
		var c: Card = null
		for i in range(old.size() - 1, -1, -1):
			if old[i].side == side and (old[i].id == card.id or old[i].id < 0 and old[i].label == card.label()):
				c = old.pop_at(i)
				break
		game.grave.append(c if c != null else lay_grave(card, side))
	for c: Card in old:
		game.keywords.forget(c)
		_landed.erase(c)
		c.queue_free()


## Uma carta aberta deitada no Cemiterio, que ja estava nele sem a mesa mostrar.
func lay_grave(card: CardData, side: int) -> Card:
	var face := Card.face_of(card.rank, card.suit)
	var c := Card.new().setup(face[0], face[1], side)
	game.add_child(c)
	c.id = card.id
	c.label = card.label()
	c.revealed = true
	c.param("rim", 0.3)
	c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, randf_range(-0.22, 0.22)) * Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * 0.03)
	c.spot = Arena.GRAVE
	c.lie_down(0.03)
	_landed[c] = 0.03
	return c


## Em fila, rente a mesa, pela linha do meio. No caminho elas viram de costas e deixam de ter dono.
func _carry(cards: Array[Card]) -> void:
	var n := cards.size()
	var gap := minf(0.06, 0.60 / n)
	game.fx.sfx("card-return", 1.0, 0.0)
	for i in n:
		var c: Card = cards[n - 1 - i]
		c.pick_up()
		c.rest = 0.0
		c.clean(0.10)
		c.front = Card.FLYING + 0.02 * i
		var from := c.global_position
		var tw := c.create_tween()
		tw.tween_interval(gap * i + 0.001)
		tw.tween_callback(func() -> void: grave_count = maxi(0, grave_count - 1))
		tw.tween_method(func(u: float) -> void:
			var e := u * u * (3.0 - 2.0 * u)
			var q := Quaternion(Vector3.UP, PI * 0.5 * sin(PI * u)) * Card.lying(true) * Quaternion(Vector3.UP, PI * smoothstep(0.05, 0.45, u))
			c.param("ink", Kit.ACCENT[c.side].lerp(DECK_INK, smoothstep(0.0, 0.7, u)))
			c.global_transform = Transform3D(Basis(q).scaled(Vector3.ONE * Arena.PILE), from.lerp(Arena.DECK + Vector3.UP * (deck_top() + 0.01), e) + Vector3.UP * 0.55 * sin(PI * e))
			, 0.0, 1.0, 0.62)
		var match_ := _engine
		tw.tween_callback(func() -> void:
			if match_ == _engine:
				_coming = maxi(0, _coming - 1)
			c.queue_free())
	await game.fx.wait(gap * n + 0.70)


# ------------------------------------------------------------------ o que e escrito

## Slot sem carta na tela, nas horas em que isso importa.
func _is_empty(side: int, s: int) -> bool:
	return game.field[side][s] == null and game.engine.state.phase != MatchState.Phase.DRAW and game.engine.state.turn == game.turn and game.phase != game.Phase.DRAW


## A conta de "sum", ja em texto, refeita so quando muda algo que entra nela.
func _sum_of(side: int, s: int) -> Dictionary:
	var slot: FieldSlot = game.engine.state.players[side].field[s]
	var key := [Lang.now()]
	for d in slot.cards():
		key.append_array([d.id, d.rank, d.transformed, d.revealed, d.modifiers.hash(), d == slot.main])
	var kept: Dictionary = _sums[side][s]
	if kept.get("key") != key:
		var it := sum(side, s)
		kept = {"key": key, "it": it, "big": number(it.total), "small": " ".join(it.terms.map(func(t: Array) -> String: return t[0]))}
		_sums[side][s] = kept
	return kept


func _show_values() -> void:
	var still: bool = (game._spell == null or locked) and game._held.is_empty() and game._flying == 0
	var fight: bool = game.engine.state.phase == MatchState.Phase.COMBAT
	for side in 2:
		for s in 3:
			_ones[side][s].goal = 0.0 if not _is_empty(side, s) else 1.0 if fight else 0.45
			_ones[side][s].write("1", Kit.hot(side, 0.35))
			var big: TableText = _total[side][s]
			var small: TableText = _line[side][s]
			var c: Card = game.field[side][s]
			if c != null and not still:
				continue  # no meio de um efeito a conta de antes espera
			var said := _sum_of(side, s) if c != null and c.is_in_group("field") else {}
			var it: Dictionary = said.get("it", {})
			if it.is_empty() or it.terms.is_empty() or not it.known or side == 1 and it.plain:
				big.goal = 0.0
				small.goal = 0.0
				continue
			# Muitos reforcos descem pela mesa: a conta desce com eles.
			var more: float = 0.26 * (game.extra[side][s].mates.size() if game.extra[side][s] != null else 0)
			var x := Arena.slot_pos(side, s).x
			big.goal = 1.0
			big.write(said.big, tone(it))
			small.goal = 0.0 if it.plain or side == 0 and more > 0.3 else 0.85  # sem lugar para ela, fica so o total
			small.write(said.small, Kit.CREAM, false)
			big.lay(Vector3(x, 0.02, minf((2.20 if it.plain else 2.10) + more, 2.62) if side == 0 else -2.18 - more))
			small.lay(Vector3(x, 0.02, 2.60 + more if side == 0 else -2.90 - more))


## Quem escolhe primeiro no Combate deste turno: um "1º" pequeno no vazio, a esquerda da metade dele da mesa.
func _show_first(delta: float) -> void:
	var st: MatchState = game.engine.state
	var on: bool = st.turn == game.turn and st.winner < 0 and not game._fighting and game.keywords._open == null and not game.casting.covers()
	badge.modulate.a = move_toward(badge.modulate.a, 1.0 if on else 0.0, delta / 0.16)
	if not on:
		return
	var who := st.first_player
	var picking: bool = st.phase == MatchState.Phase.COMBAT
	badge.self_modulate = Kit.hot(who, 0.5 + 0.5 * sin(game._time * 5.0) if picking else 0.15)
	var edge: Vector2 = game.rig.unproject_position(Vector3(-Arena.HALF.x, 0, 2.35 if who == 0 else -3.1))
	badge.position = edge - Vector2(badge.size.x + (28.0 if who == 0 else 24.0), badge.size.y * 0.5)


# ------------------------------------------------------------------ a vista de perto

func _show_eye(delta: float) -> void:
	_went = move_toward(_went, 1.0 if leaning else 0.0, delta / 0.35)
	if leaning and (game._spell != null or game.dragging != null or not game.phase in [game.Phase.STRATEGY, game.Phase.PICK] or game.reading()):
		sit_back()
	var mine := false
	for c: Card in game.field[0]:
		if c != null and c.is_in_group("field"):
			mine = true
			break
	var on: bool = mine and game.phase in [game.Phase.STRATEGY, game.Phase.PICK] and game.keywords._open == null and not game._fighting and not game.reading() \
			and game.casting.book == null and game._spell == null and not game.numeral.busy and not game.warns_low()  # nada escrito ali passa por baixo dele
	eye.modulate.a = move_toward(eye.modulate.a, 1.0 if on else 0.0, delta / 0.16)
	eye.visible = eye.modulate.a > 0.01
	eye.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	eye.color = Kit.ACCENT[0]
	eye.awake = leaning
	# No canto da mesa: acima das palavras do ritmo e a esquerda do Arrumar.
	eye.position = Vector2(game.vs.x * 0.5 + 354.0, game.vs.y - game.PANEL - 164.0) - eye.size * 0.5
	_see_through(leaning)


func lean() -> void:
	if leaning or not idle():
		return
	leaning = true
	game._close_choice()
	var b := Basis(Vector3.RIGHT, -deg_to_rad(TIP))
	game.rig.move(Transform3D(b, b * -game.rig.at(Vector2(540, 845), NEAR)), 0.42)


func sit_back() -> void:
	if not leaning:
		return
	leaning = false
	if not game._fighting:
		game.rig.move(game._view_xf(), 0.36)


## De perto, as suas ocultas mostram no verso o que tem na face, mais apagado: para o outro elas continuam ocultas.
func _see_through(on: bool) -> void:
	if on:
		for s in 3:
			for c: Card in [game.field[0][s]] + game.pile(0, s):
				if c != null and c.concealed and c.is_in_group("field") and not _through.has(c):
					_through[c] = c._mats[1].get_shader_parameter("cell")
					_print_back(c, true)
	if _through.is_empty():
		return
	for c: Variant in _through.keys():
		if not is_instance_valid(c):
			_through.erase(c)
		elif not on or not c.concealed or not c.is_in_group("field"):
			_print_back(c, false)
			_through.erase(c)


func _print_back(c: Card, face: bool) -> void:
	for p: Array in [["cell", c._face if face else _through[c]], ["to_rank", c.copied - 1.0 - c.rank],
			["base", c._face.y * Kit.ATLAS_COLS + c._face.x if face and c.copied > 0 else -1.0], ["ink", Kit.ACCENT[0].darkened(0.16) if face else Kit.ACCENT[0]]]:
		c._mats[1].set_shader_parameter(p[0], p[1])


## Lendo uma carta, o rosto do oponente e o "Pronta" dele saem de tras da conta.
func reading(on: bool) -> void:
	game.foe_tag.modulate.a = 0.0 if on else 1.0
	if not on:
		game.stand.visible = true
	game.enemy.appear(not on)
	if on:
		await game.fx.wait(0.16)
		game.stand.visible = game.keywords._open == null  # nem um grao dele sobra


# ---------------------------------------------------------------------- anuncios

func _announce_phase() -> void:
	if not speaks or locked or not game.ui.visible or _back or not _queue.is_empty():
		return  # as cartas voltam ao baralho antes de a fase ser anunciada
	var st: MatchState = game.engine.state
	if st.turn != game.turn:
		return
	if st.phase == MatchState.Phase.DRAW and game._phase_name == "Compra" and _said != "c%d" % game.turn:
		_said = "c%d" % game.turn
		_announce("Compra", Lang.say("Descarte até %d e compre no baralho" if game.draw_by == 1 else "Descarte até %d e receba outras") % game.engine.config.discard_limit)
	elif st.phase == MatchState.Phase.STRATEGY and game.phase == game.Phase.STRATEGY and _said != "e%d" % game.turn:
		_said = "e%d" % game.turn
		_announce("Estratégia", Lang.say("Posicione até 3 cartas e 1 reforço"))


func _announce(title: String, phrase: String) -> void:
	locked = true
	_pending = false
	game._let_go()
	_eater.visible = true
	var it := Notice.new()
	game.ui.add_child(it)
	var mine: bool = game._spell == null
	if mine:
		game._spell = it  # enquanto ele fala, nem voce nem o oponente jogam
	await it.play(game, title, phrase)
	if mine and game._spell == it:
		game._spell = null
	it.queue_free()
	_eater.visible = false
	locked = false
	game._update_ready()


# ------------------------------------------------------------------------ o dedo

## Numa carta do campo o toque espera: so quando o dedo sai se sabe se era para ler. Verdadeiro = este toque fica aqui.
func holds(p: Vector2) -> bool:
	_pending = false
	if locked:
		return true
	if not idle() or game._hand_at(p) != null or game.numeral.touches(p):
		return false
	var c: Card = game.keywords.on_field(p)
	if c == null or not game.keywords.reads(c):
		return false
	_pending = true
	_from = p
	game.pointer_down = true
	game.press_pos = p
	game.drag_pos = p
	return true


func moves(p: Vector2) -> bool:
	if _pending:
		game.drag_pos = p
	return _pending


## Foi leitura, ou um toque comum, que so agora segue para o jogo?
func lets_go(p: Vector2) -> bool:
	if not _pending:
		return false
	_pending = false
	game.pointer_down = false
	if not game.keywords.used and game.keywords._open == null and p.distance_to(_from) <= MOVED:
		game._press(_from)
		return false  # o resto do toque segue dali
	return true
