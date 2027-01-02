class_name Graveyard
extends Node3D
## O Cemiterio aberto, so para olhar: o monte se abre em fileiras grandes e as cartas do mesmo valor se empilham, com um selo que diz
## quantas sao. A pilha da carta mais nova vem primeiro, com ela em cima; o botao de ordem troca para do 2 ao As e de volta.
## Cada carta tem a cor de quem a usou por ultimo, e o anel do selo tem um pedaco por copia, na mesma cor.
## Abre com um toque no monte, so quando o jogo espera por voce, e fecha sozinho quando o oponente usa uma magia.

const LAYER := 2                  ## enquanto ele esta aberto, a camera so ve esta camada: a partida segue por tras sem aparecer
const DEPTH := 3.0
const TIME := 0.70
const COLS := 4
const WIDE := 212.0               ## largura da carta aberta, em pixels
const SHIFT := 0.55                ## quanto dura a troca de ordem
const PEEK := Vector2(-8, 9)      ## quanto cada carta de baixo aparece
const GROWN := 0.22               ## quanto o selo leva para estalar

var game: Node3D
var rig: Rig
var open := false
var u := 0.0                      ## 0 = no monte, 1 = aberto
var at := 0.0                     ## quanto ja correu, em pixels
var speed := 0.0
var held := false
var cards: Array[Card] = []       ## a primeira e a mais nova
var stacks: Array = []            ## cada pilha: as cartas de um valor, a mais nova em cima
var place := {}                   ## carta -> [pilha, quantas ha por cima dela]
var _ready_at: Array[float] = []  ## quando cada pilha ficou completa, para o selo dela estalar
var layer := CanvasLayer.new()
var catcher := Control.new()      ## com a tela aberta, nenhum toque chega na partida
var title := Label.new()
var none := Label.new()
var close: Plate
var order: Plate
var whose := {}                   ## numero da carta -> quem a usou por ultimo
var came := {}                    ## numero da carta -> a vez em que ela chegou; as regras embaralham as que ficam
var _turns := 0
var by_value := false             ## falso = mais novas primeiro
var spot: Array[int] = []         ## pilha -> lugar dela na ordem de agora
var was_spot: Array[int] = []     ## e o lugar de onde ela vem
var turned := 1.0                 ## 0 = acabou de trocar a ordem, 1 = todas no lugar
var board := Control.new()
var _posed := []                  ## o que as poses de agora levaram em conta
var _engine: MatchEngine


func setup(main: Node3D) -> Graveyard:
	game = main
	rig = game.rig
	return self


func _ready() -> void:
	layer.layer = 3
	add_child(layer)
	layer.add_child(catcher)
	catcher.gui_input.connect(_on_drag)
	catcher.visible = false
	_label(title, 84)
	_label(none, 54)
	none.text = "Nenhuma carta ainda"
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	catcher.add_child(board)
	close = Plate.new().setup(Rect2(310, 1720, 460, 140), "Fechar", 60, true)
	close.color = Kit.CREAM
	close.pressed.connect(_shut)
	catcher.add_child(close)
	order = Plate.new().setup(Rect2(40, 1720, 560, 140), "", 50, true)
	order.color = Kit.CREAM
	order.pressed.connect(_reorder)
	catcher.add_child(order)


## Quem usou cada carta. As regras nao guardam isso; aqui se ve quem a tinha no campo, ou de que mao ela saiu, a cada acontecimento.
func follow(engine: MatchEngine) -> void:
	if _engine != null and _engine.event_emitted.is_connected(_on_event):
		_engine.event_emitted.disconnect(_on_event)
	_engine = engine
	whose.clear()
	came.clear()
	engine.event_emitted.connect(_on_event)


func _on_event(e: Dictionary) -> void:
	for side in 2:
		var ps := _engine.state.players[side]
		if ps.monster != null:
			whose[ps.monster.id] = side
		for slot in ps.field:
			for card: CardData in slot.cards():
				whose[card.id] = side
	if e.type in ["cards_discarded", "cards_burned", "magic_cast", "magic_countered", "numeral_cast"]:
		for shown: Dictionary in e.cards:
			whose[int(shown.id)] = int(e.player)
	_note()


func _note() -> void:
	var there := {}
	for d in _engine.state.discard:
		there[d.id] = true
		if not came.has(d.id):
			_turns += 1
			came[d.id] = _turns
	for id: int in came.keys():
		if not there.has(id):
			came.erase(id)


## As cartas que estao nele, da mais antiga para a mais nova.
func inside() -> Array[CardData]:
	_note()
	var out: Array[CardData] = _engine.state.discard.duplicate()
	out.sort_custom(func(a: CardData, b: CardData) -> bool: return came[a.id] < came[b.id])
	return out


func _label(l: Label, letters: int) -> void:
	l.add_theme_font_override("font", Kit.FONT)
	l.add_theme_font_size_override("font_size", letters)
	l.add_theme_color_override("font_color", Kit.CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	catcher.add_child(l)


# ------------------------------------------------------------------ abrir e fechar

func _process(delta: float) -> void:
	var vs: Vector2 = game.vs
	catcher.size = vs
	board.size = vs
	if not open and u <= 0.0:
		return
	u = clampf(u + delta / (TIME if open else -TIME * 0.7), 0.0, 1.0)
	if not held:
		at += speed * delta
		speed *= exp(-4.0 * delta)
		var end := clampf(at, 0.0, _last())
		if at != end:
			speed *= exp(-20.0 * delta)
		at = lerpf(at, end, 1.0 - exp(-14.0 * delta))
	# Passa so um pouco do fim, para a carta nunca sair da vista.
	var kept := clampf(at, -40.0, _last() + 40.0)
	if at != kept:
		at = kept
		speed = 0.0
	var seen := smoothstep(0.35, 0.9, u)
	title.position = Vector2(0, 190)
	title.size = Vector2(vs.x, 100)
	title.text = "%s  %d" % [Lang.say("Cemitério"), cards.size()]
	none.visible = cards.is_empty()
	none.position = Vector2(0, vs.y * 0.45)
	none.size = Vector2(vs.x, 80)
	order.visible = stacks.size() > 1
	order.text = "Ordem: do 2 ao Ás" if by_value else "Ordem: mais novas"
	order.place(Rect2(vs.x * 0.5 - 500, vs.y - 200, 600, 140))
	close.place(Rect2(vs.x * 0.5 + 130, vs.y - 200, 370, 140) if order.visible else Rect2(vs.x * 0.5 - 230, vs.y - 200, 460, 140))
	turned = minf(turned + delta / SHIFT, 1.0)
	for n: CanvasItem in [title, none, close, order]:
		n.modulate.a = seen
	var from := rig.unproject_position(Arena.GRAVE)
	var now := [u, at, turned, vs, from, rig.here, cards.size(), Kit.FONT]
	var moved := now != _posed
	if moved:
		_posed = now
		for i in cards.size():
			_pose(i, from)
	for k in stacks.size():
		var was := minf(_ready_at[k], GROWN)
		_ready_at[k] = _ready_at[k] + delta if _landed(k) and turned >= 1.0 else 0.0
		moved = moved or was != minf(_ready_at[k], GROWN)
	if moved:
		board.queue_redraw()
	if u <= 0.0:
		_closed()


## O dedo caiu no monte?
func touches(p: Vector2) -> bool:
	return Rect2(rig.unproject_position(Arena.GRAVE) - Vector2(95, 80), Vector2(190, 160)).has_point(p)


func unfold() -> void:
	if open or u > 0.0 or not game.may_read():
		return
	game._close_menus()
	var discard := inside()
	for i in range(discard.size() - 1, -1, -1):
		var d := discard[i]
		var face := Card.face_of(d.rank, d.suit)
		var c := Card.new().setup(face[0], face[1], int(whose.get(d.id, 0)))
		c.id = d.id
		c.remove_from_group("cards")
		add_child(c)
		for part: VisualInstance3D in c.find_children("*", "VisualInstance3D", true, false):
			part.layers = LAYER
		cards.append(c)
		var k := 0
		while k < stacks.size() and stacks[k][0].rank != c.rank:
			k += 1
		if k == stacks.size():
			stacks.append([])
			_ready_at.append(0.0)
		place[c] = [k, stacks[k].size()]
		stacks[k].append(c)
	by_value = false
	turned = 1.0
	spot = _ranking()
	was_spot = spot.duplicate()
	at = 0.0
	speed = 0.0
	open = true
	catcher.visible = true
	_cover(true)


## Troca a ordem: cada pilha desliza inteira para o lugar novo.
func _reorder() -> void:
	if not open or turned < 1.0:
		return
	by_value = not by_value
	was_spot = spot.duplicate()
	spot = _ranking()
	turned = 0.0


## Pilha -> lugar. As pilhas ja nascem com a mais nova primeiro; por valor, vai do 2 ao As e o Coringa fecha.
func _ranking() -> Array[int]:
	var by: Array = range(stacks.size())
	if by_value:
		by.sort_custom(func(a: int, b: int) -> bool: return _worth(a) < _worth(b))
	var out: Array[int] = []
	out.resize(by.size())
	for n in by.size():
		out[by[n]] = n
	return out


func _worth(k: int) -> int:
	var rank: int = stacks[k][0].rank
	return 13 if rank == 0 else rank


func _shut() -> void:
	if not open:
		return
	open = false
	speed = 0.0


## Sem espera nem som: o jogo precisa da tela agora.
func dismiss() -> void:
	if open or u > 0.0:
		open = false
		u = 0.0
		_closed()


func _closed() -> void:
	for c in cards:
		c.queue_free()
	cards.clear()
	stacks.clear()
	place.clear()
	_ready_at.clear()
	_posed.clear()
	held = false
	catcher.visible = false
	_cover(false)


## A partida some por inteiro enquanto ele esta aberto: nada dela aparece por tras das cartas.
func _cover(on: bool) -> void:
	rig.cull_mask = LAYER if on else 0xFFFFF
	game.ui.visible = not on


# ------------------------------------------------------------------ onde fica cada carta

func _last() -> float:
	return maxf(0.0, (ceilf(stacks.size() / float(COLS)) - 4.0) * 340.0)   # ha 14 valores: cabem sempre em 4 fileiras


func _home(k: int) -> Vector2:
	var late := spot[k] * 0.02
	var e := smoothstep(late, 0.72 + late, turned)
	return _cell(was_spot[k]).lerp(_cell(spot[k]), e)


func _cell(n: int) -> Vector2:
	return Vector2(game.vs.x * 0.5 - 380.0 + (n % COLS) * 256.0, 500.0 + floorf(n / float(COLS)) * 340.0 - at)


## Quanto a carta ja saiu do monte e chegou ao lugar. As pilhas saem uma depois da outra.
func _gone(c: Card) -> float:
	var late := minf(place[c][0], 13) * 0.020 + minf(place[c][1], 4) * 0.012
	var e := clampf((u - late) / (1.0 - 0.32), 0.0, 1.0)
	return e * e * (3.0 - 2.0 * e)


func _landed(k: int) -> bool:
	return open and _gone(stacks[k][-1]) >= 1.0


func _pose(i: int, from: Vector2) -> void:
	var c := cards[i]
	var k: int = place[c][0]
	var under: int = place[c][1]
	var px := _home(k) + PEEK * minf(under, 3)
	var deep := DEPTH + k * 0.002 + under * 0.0004
	var e := _gone(c)
	var way_px := from.lerp(px, e) + Vector2(0, -170.0 * sin(PI * e))
	var size := lerpf(118.0, WIDE, e) * 2.0 * Rig.HALF * deep / 1080.0
	var spin := Basis.from_euler(Vector3(-0.10, 0, 0.022 * sin(k * 2.3)) * e + Vector3(-0.8 * (1.0 - e), 0, (1.0 - e) * 0.4))
	c.global_transform = rig.here * Transform3D(spin.scaled(Vector3.ONE * size), rig.at(way_px + (Vector2(1080, 1920) - game.vs) * 0.5, deep))
	c.front = 9.0 - k * 0.3 - under * 0.05
	c.param("dim", 0.0 if under == 0 else 0.45 * e)


## O selo de cada pilha com mais de uma carta: um circulo riscado no canto vazio da carta de cima.
func _draw_board() -> void:
	for k in stacks.size():
		var n: int = stacks[k].size()
		if n < 2 or _ready_at[k] <= 0.0:
			continue
		var grow := minf(_ready_at[k] / GROWN, 1.0)
		grow = grow * (1.0 + 0.35 * sin(PI * grow))
		var c := _home(k) + Vector2(WIDE * 0.5 - 14.0, -WIDE * 0.5 * Card.H + 16.0)
		board.draw_set_transform(c, 0.0, Vector2.ONE * grow)
		board.draw_circle(Vector2.ZERO, 45.0, Kit.VOID)
		var rng := RandomNumberGenerator.new()
		rng.seed = k * 7 + 3
		var gap := 0.16
		var owners: Array = stacks[k].map(func(one: Card) -> int: return one.side)
		owners.sort()                                  # as suas juntas, depois as do oponente
		for i in n:
			for again in 2:
				var arc := PackedVector2Array()
				for a in 13:
					arc.append(Vector2.from_angle(-PI * 0.5 + TAU * i / n + lerpf(gap, TAU / n - gap, a / 12.0)) * (42.0 + rng.randf_range(-1.4, 1.4)))
				board.draw_polyline(arc, Kit.ACCENT[owners[i]], 8.0, true)
		var fs := 62
		var w := Kit.FONT.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		board.draw_string(Kit.FONT, Vector2(-w * 0.5, (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Kit.CREAM)
	board.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------------ toque

func _on_drag(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		held = e.pressed
		if held:
			speed = 0.0
	elif e is InputEventMouseMotion and held:
		var step: float = -e.relative.y
		if at + step < 0.0 or at + step > _last():
			step *= 0.25
		at += step
		speed = lerpf(speed, step * 60.0, 0.5)
