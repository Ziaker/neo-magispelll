class_name Lesson
extends Node
## A base das tres aulas da aba Tutorial: Mao na mao (lesson_hands.gd), Assistir (lesson_watch.gd) e Desafios (lesson_dares.gd). A
## partida e a de verdade, sempre Mago contra Besta, com o motor de regras e a mao arrumada; o oponente joga pelo roteiro. Todo toque passa por "gate", que so deixa chegar a mesa o que a licao aceita agora.
## Nenhum passo tem prazo: quem demora ve o risco de giz de novo, e quem toca no lugar errado tambem.

const DARK := Color8(6, 6, 6)      ## o vazio como a camera o mostra: a cor crua sairia mais clara
const TOP := 128.0                ## onde a frase comeca

var game: Node3D
var rig: Rig
var vs := Vector2(1080, 1920)
var layer := CanvasLayer.new()
var gate := Control.new()
var chalk := Control.new()
var line := ""                    ## a frase no alto
var fresh := 0.0                  ## ha quanto tempo ela esta la
var now := 0.0
var idle := 0.0                   ## ha quanto tempo ninguem toca
var plates: Array = []            ## botoes que podem ser tocados agora
var may_press := func(_p: Vector2) -> bool: return false
var may_drop := func(_c: Card, _s: int) -> bool: return true
var hint := func() -> void: pass  ## riscos que mostram o que fazer; usa ring, frame e arrow
var calm := 0.0                   ## ha quanto tempo a mesa esta parada: o giz so volta com a camera no lugar
var wrong := 0                    ## toques recusados
var leaving := 0.0                ## 1 = a aula acabou e a tela escureceu
var _inside := false              ## o dedo que esta na tela chegou a mesa

signal touched
signal stage(name: String)        ## em que ponto a aula esta, para os roteiros de teste
signal done


## which: 1 = Mao na mao, 2 = Assistir, 3 = Desafios.
static func make(which: int) -> Lesson:
	return [LessonHands, LessonWatch, LessonDares][clampi(which, 1, 3) - 1].new()


## Antes de a partida comecar: as cartas ja saem do baralho arrumadas.
func setup(main: Node3D) -> Lesson:
	game = main
	rig = game.rig
	game.script_ranks = {"hold": true}
	prepare()
	return self


func _ready() -> void:
	layer.layer = 3
	add_child(layer)
	for c: Control in [gate, chalk]:
		layer.add_child(c)
	chalk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chalk.draw.connect(_draw_chalk)
	gate.gui_input.connect(_touch)
	get_viewport().size_changed.connect(_fit)
	_fit()
	for n: CanvasItem in [game.b_glossary, game.pacer, game.journal.strip]:
		n.visible = false
	await lesson()
	while leaving < 1.0:
		leaving = minf(1.0, leaving + get_process_delta_time() / 0.35)
		await get_tree().process_frame
	done.emit()


func _fit() -> void:
	vs = game.vs
	for c: Control in [gate, chalk]:
		c.size = vs


func prepare() -> void:
	pass

func lesson() -> void:
	pass

func paint() -> void:
	pass


# ---------------------------------------------------------------- arrumar a partida

## Maos e as proximas do baralho. Valores de face, de 2 a 10.
func rig_hands(mine: Array, foes: Array, next := []) -> void:
	var state: MatchState = game.engine.state
	for ps in state.players:       # as duas maos voltam antes: a carta pedida podia estar na outra
		state.deck.append_array(ps.hand)
		ps.hand.clear()
	var take := func(v: int) -> CardData:
		for c: CardData in state.deck:
			if c.rank == v:
				state.deck.erase(c)
				return c
		push_error("a aula pede mais cartas %d do que ha" % v)
		return state.deck.pop_front()
	for v: int in mine:
		state.players[0].hand.append(take.call(v))
	for v: int in foes:
		state.players[1].hand.append(take.call(v))
	var top := next.map(take)
	top.reverse()                  # o topo do baralho e o fim da lista
	state.deck.append_array(top)


func foe_card(v: int) -> CardData:
	return game.engine.state.players[1].hand.filter(func(c: CardData) -> bool: return c.rank == v)[0]


func foe_puts(v: int, s: int, sideways := false) -> void:
	game.enemy.stay("look")
	await game.fx.wait(0.55)
	await game.foe_throws({"type": "play", "player": 1, "card": foe_card(v).id, "slot": s, "horizontal": sideways})


func foe_tosses(values: Array) -> void:
	await game.foe_discards({"type": "discard", "player": 1, "cards": values.map(func(v: int) -> int: return foe_card(v).id)})
	await game._draw_up(0.0, [1])


func mine(v: int) -> Card:
	for c: Card in game.hand:
		if c.value() == v and not c in game.marked:
			return c
	return null


func settled() -> void:
	while game._flying > 0 or game._spell != null or not game._deals.is_empty() or game._acting:
		await get_tree().process_frame


func until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame


## Um passo: a frase, o que pode ser tocado e quando acaba. Sem prazo.
func step(text: String, done: Callable, options := {}) -> void:
	say(text)
	plates = options.get("plates", [])
	may_press = options.get("press", func(_p: Vector2) -> bool: return false)
	may_drop = options.get("drop", func(_c: Card, _s: int) -> bool: return true)
	hint = options.get("hint", func() -> void: pass)
	idle = 0.0
	await until(done)
	rest()


func rest() -> void:
	plates = []
	may_press = func(_p: Vector2) -> bool: return false
	hint = func() -> void: pass


func say(text: String) -> void:
	if text != line:
		line = text
		fresh = 0.0


## Tempo de ler, contado pelo tamanho da frase.
func read(text: String) -> void:
	say(text)
	await game.fx.wait(maxf(1.7, 0.7 + Lang.say(text).length() * 0.055))


# ---------------------------------------------------------------- o toque

func _process(delta: float) -> void:
	now += delta
	fresh += delta
	idle += delta
	calm = 0.0 if game._fighting or game.toast.visible else calm + delta
	chalk.queue_redraw()


func _touch(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press(e.position)
		elif _inside:
			_release(e.position)
	elif e is InputEventMouseMotion and _inside:
		game.drag(e.position)


func _press(p: Vector2) -> void:
	_inside = false
	if game.l_phase.get_global_rect().has_point(p):   # a pausa vale aqui tambem: Reiniciar recomeca a aula e Sair volta para as opcoes
		game.halt.touch()
		return
	touched.emit()
	for b: Plate in plates:
		if b.visible and b.enabled and Rect2(b.position, b.size).grow(18.0).has_point(p):
			idle = 0.0
			b.press()
			return
	if may_press.call(p):
		idle = 0.0
		_inside = true
		game.press(p)
	else:
		wrong += 1
		idle = 99.0              # mostra de novo, na hora
		fresh = minf(fresh, 0.12)


func _release(p: Vector2) -> void:
	_inside = false
	var c: Card = game.dragging
	if c != null and game.phase == game.Phase.STRATEGY and p.distance_to(game.press_pos) > 24.0:
		var s: int = game._aim(p, game._velocity(p))
		if s < 0 or not may_drop.call(c, s):
			game._let_go()       # solta fora do lugar: volta para a mao
			idle = 99.0
			return
	game.release(p)


func hand_at(p: Vector2) -> Card:
	return game._hand_at(p)


func slot_at(p: Vector2) -> int:
	return Arena.nearest_slot(game._table_at(p), 0, 1.0)


func slot_px(side: int, s: int) -> Vector2:
	return rig.unproject_position(Arena.slot_pos(side, s))


func card_px(c: Card) -> Vector2:
	return rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0))


# ---------------------------------------------------------------- o giz

func _draw_chalk() -> void:
	if line != "" and not game._fighting:       # no choque das cartas nada fica por cima
		var a := smoothstep(0.0, 0.25, fresh)
		write(Vector2(50, TOP), Lang.say(line), vs.x - 100.0, 70, Color(Kit.CREAM, a))
	if idle > 0.45:
		hint.call()
	paint()
	if leaving > 0.0:
		chalk.draw_rect(Rect2(Vector2.ZERO, vs), Color(DARK, leaving))


## Texto no meio de uma largura, que encolhe ate cada linha dele caber: ha letras mais largas que o giz, e outro idioma.
func write(at: Vector2, text: String, wide: float, fs: int, ink: Color) -> void:
	for l in text.split("\n"):
		fs = mini(fs, int(fs * wide / maxf(Kit.FONT.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0, 1.0)))
	chalk.draw_multiline_string(Kit.FONT, at + Vector2(0, Kit.FONT.get_ascent(fs)), text, HORIZONTAL_ALIGNMENT_CENTER, wide, fs, -1, ink)


func rough(salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(now * 7.0) % 3 + salt * 13
	return rng


func _beat() -> float:
	return 0.5 + 0.5 * sin(now * 4.2)


## Um circulo riscado em volta do que se deve tocar.
func ring(at: Vector2, r := 86.0, ink := Kit.CREAM) -> void:
	var rng := rough(int(at.x))
	r += 7.0 * _beat()
	for again in 2:
		var pts := PackedVector2Array()
		for i in 27:
			pts.append(at + Vector2.from_angle(TAU * i / 25.0 - 1.9) * (r + rng.randf_range(-3.0, 3.0)))
		chalk.draw_polyline(pts, ink, 6.0, true)


func frame(b: Control) -> void:
	HelpArt.frame(chalk, Rect2(b.position, b.size).grow(12.0 + 5.0 * _beat()), Kit.CREAM, 6.0, rough(4), false, 3.0)


## Uma seta que se risca de um lugar ao outro, espera e se risca de novo.
func arrow(a: Vector2, b: Vector2) -> void:
	var t := fmod(now, 2.2)
	var go := smoothstep(0.0, 0.9, t)
	var ink := Color(Kit.CREAM, 1.0 - smoothstep(1.8, 2.2, t))
	var mid := (a + b) * 0.5 + (b - a).orthogonal().normalized() * 70.0
	var rng := rough(9)
	var pts := PackedVector2Array()
	for i in 25:
		var k := i / 24.0 * go
		pts.append(a.lerp(mid, k).lerp(mid.lerp(b, k), k) + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0)))
	chalk.draw_polyline(pts, ink, 9.0, true)
	var d := (pts[24] - pts[20]).normalized() * 42.0
	for turn: float in [0.6, -0.6]:
		chalk.draw_line(pts[24], pts[24] - d.rotated(turn), ink, 9.0, true)


func word(at: Vector2, text: String, fs: int, ink := Kit.CREAM) -> void:
	HelpArt.word(chalk, at, text, fs, ink)


## O valor escrito em giz por cima da carta virada.
func tag(at: Vector2, text: String, side: int) -> void:
	var parts := text.split("+")
	var sum := 0
	for n in parts:
		sum += int(n)
	var two := parts.size() > 1            # em cima o total, embaixo a conta
	var high := 116.0 if two else 78.0
	chalk.draw_rect(Rect2(at - Vector2(58, high * 0.5), Vector2(116, high)), Color(Kit.VOID, 0.9))
	word(at - Vector2(0, 22 if two else 0), str(sum), 82, Kit.hot(side, 0.55))
	if two:
		word(at + Vector2(0, 34), text, 46, Kit.hot(side, 0.55))


# ---------------------------------------------------------------- cartas postas na mesa sem ninguem jogar

## Poe na mesa, ja aberta, a carta de valor "v" tirada do baralho.
func seat(v: int, side: int, s: int, sideways := false) -> void:
	var state: MatchState = game.engine.state
	var card: CardData = state.deck.filter(func(c: CardData) -> bool: return c.rank == v)[0]
	state.deck.erase(card)
	card.revealed = true
	if sideways:
		state.players[side].field[s].horizontals.append(card)
	else:
		state.players[side].field[s].main = card
	var face := Card.face_of(card.rank, card.suit)
	var c := Card.new().setup(face[0], face[1], side)
	game.add_child(c)
	(game.extra if sideways else game.field)[side][s] = c
	c.id = card.id
	c.become(card.label())
	c.revealed = true
	c.conceal(false)
	c.spot = Arena.slot_pos(side, s)
	c.global_transform = game.slot_xf(side, s, sideways, true)
	c.lie_down(c.global_position.y)


## Mostra uma carta da mao dela.
func expose(i: int) -> void:
	var card: CardData = game.engine.state.players[1].hand[i]
	card.revealed = true
	var c: Card = game.foe_hand[i]
	c.id = card.id
	c.become(card.label())
	c.revealed = true
	c.conceal(false)
