extends "res://scripts/ui/main.gd"
## A partida de verdade com uma das tres propostas para a mao. O jogo nao muda: esta mesa so troca o lugar das cartas na
## mao, a ordem delas e o que se escreve em volta.

const CONTAS := preload("res://scripts/debug/mao/contas.gd")
const WAYS := ["montes", "estante", "regua"]
const NEW := 4.0                 ## segundos da marca na carta nova, como no original

var way: Plate                   ## a opcao: montes.gd, estante.gd ou regua.gd
var auto := true                 ## a mao se arruma sozinha
var ids: Array[int] = []         ## a ordem do jogador: quem chega entra no fim
var born := {}                   ## carta nova -> quantos segundos a marca ainda dura
var grabbed: Card                ## a carta que o dedo esta mudando de lugar
var grab_at := Vector2.ZERO
var _known := {}
var _whose: MatchEngine
var _pressing := false
var _mine := false               ## este toque e da opcao, e nao do jogo


func _ready() -> void:
	super()
	by_hand = true
	way = load("res://scripts/debug/mao/%s.gd" % WAYS[clampi(int(_arg("opcao", "1")), 1, 3) - 1]).new()
	ui.add_child(way)
	ui.move_child(way, 0)
	way.join(self)
	set_process_input(true)
	set_process_unhandled_input(true)


func _arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.get_slice("=", 1)
	return other


# ----------------------------------------------------------------------- ordem

func _process(delta: float) -> void:
	_meet(delta)
	order()
	super(delta)
	if grabbed != null:
		_bring(delta)
	way.after(delta)


## Quem chegou a mao agora. A primeira mao da partida nao conta, como no original.
func _meet(delta: float) -> void:
	if engine != _whose and not hand.is_empty():
		_whose = engine
		_known.clear()
		born.clear()
		ids.clear()
		for c in hand:
			_known[c.id] = true
	var here := {}
	for c in hand:
		here[c.id] = true
		if not _known.has(c.id):
			_known[c.id] = true
			born[c.id] = NEW
		elif born.has(c.id) and not _deals.has(c) and not _held.has(c):  # o tempo so corre com ela ja na mao
			born[c.id] -= delta
			if born[c.id] <= 0.0:
				born.erase(c.id)
	for id: int in _known.keys():
		if not here.has(id):
			_known.erase(id)
			born.erase(id)


## No meio de um efeito ninguem muda de lugar.
func order() -> void:
	var here := hand.map(func(c: Card) -> int: return c.id)
	ids.assign(ids.filter(func(id: int) -> bool: return id in here))
	for id: int in here:
		if not id in ids:
			ids.append(id)
	if _spell != null or numeral.busy or not _held.is_empty() or not _raised.is_empty():
		return
	var rank := {}
	for c in hand:
		rank[c] = (way.sort_key(c) if auto else []) + [ids.find(c.id)]
	hand.sort_custom(func(a: Card, b: Card) -> bool: return rank[a] < rank[b])


func set_auto(on: bool) -> void:
	auto = on
	order()
	fx.sfx("card-flip", 1.2, -10.0)


## O jogador muda uma carta de lugar: dali em diante a ordem e a dele, a partir do que esta na tela.
func move_card(c: Card, to: int) -> void:
	auto = false
	hand.erase(c)
	hand.insert(to, c)
	ids.assign(hand.map(func(v: Card) -> int: return v.id))


## As cartas ja se abrem arrumadas diante de voce: a ordem na abertura e a mesma da mao.
func deal(mine: int, foes: int, quick := false) -> float:
	var last := super(mine, foes, quick)
	order()
	var coming := hand.filter(func(c: Card) -> bool: return _deals.has(c) and not _deals[c].quick and _time == _deals[c].t0)
	var steps := coming.map(func(c: Card) -> Dictionary: return _deals[c])
	steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.o < b.o)
	for i in coming.size():
		_deals[coming[i]] = steps[i]
	return last


func _hand_xf(i: int) -> Transform3D:
	return way.spot(i) if way != null else super(i)


# ----------------------------------------------------------------------- toque

func free_to_touch() -> bool:
	return not menu.visible and not glossary.visible and not numeral.busy and not _spell is Voice and keywords._open == null and not _fighting


func press(p: Vector2) -> void:
	if free_to_touch() and way.touch(p):
		_mine = true
		pacer.close()
		return
	_pressing = true
	super(p)
	_pressing = false


## Onde segurar uma carta tem uso, a marca do descarte espera o dedo sair, como ja e nas cartas com selo.
func _mark(c: Card) -> void:
	if _pressing and way.patient:
		keywords.later = _mark.bind(c)
	else:
		super(c)


## Um toque curto que a opcao segurou para ver se era longo: vale o que sempre valeu.
func plain_tap(p: Vector2) -> void:
	super.press(p)
	super.release(p)


func _input(e: InputEvent) -> void:
	if _mine and e is InputEventMouseMotion:
		way.move(e.position)
	elif _mine and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_mine = false
		way.let(e.position)
		get_viewport().set_input_as_handled()
	else:
		super(e)


## Pega a carta para mudar de lugar. Ela sai do comando do jogo ate ser solta.
func grab(c: Card, p: Vector2) -> void:
	grabbed = c
	grab_at = p
	_held[c] = true
	fx.sfx("card-flip", 1.25, -11.0)


func _bring(delta: float) -> void:
	if not is_instance_valid(grabbed) or not grabbed in hand or _spell != null:
		drop()
		return
	var to: int = way.nearest(grab_at)
	if to != hand.find(grabbed):
		move_card(grabbed, to)
	var at := Vector2(grab_at.x, clampf(grab_at.y - 40.0, vs.y - 250.0, vs.y - 120.0))
	var goal: Transform3D = way.pose(at, hand.size(), 0.0, 0.10 * Rig.FAR)
	var w := 1.0 - exp(-delta * 26.0)
	grabbed.position = grabbed.position.lerp(goal.origin, w)
	grabbed.quaternion = grabbed.quaternion.slerp(Quaternion.IDENTITY, w)
	grabbed.scale = grabbed.scale.lerp(Vector3.ONE * HAND_SCALE, w)


func drop() -> void:
	_held.erase(grabbed)
	grabbed = null
