extends "res://scripts/debug/mao/jeito.gd"
## O que as opcoes 4, 5 e 6 tem em comum: o leque continua como e hoje, a quantidade e o limite ficam no seu painel e os
## descartes do turno, ao lado do Cemiterio. Segurar uma carta e levar para o lado muda ela de lugar; para cima, joga.

const PANEL_ := preload("res://scripts/debug/mao/painel.gd")
const ZONE := 392.0              ## a mao, do pe da tela para cima

var asked: Card                  ## a carta sobre a qual o jogador pergunta
var _was: Card                   ## a que o jogo tinha no dedo quando o toque virou longo
var _down := 0.0
var _row := []
var _made := -1
var _x: Array[float] = []        ## centro de cada carta, a partir do meio da tela
var _drawn: ArrayMesh


func begin() -> void:
	patient = true
	var old: Plate = game.panels[0]
	var p := PANEL_.new()
	p.setup(Rect2(old.position, old.size))
	p.player = 0
	p.color = old.color
	p.material = game._cut
	p.lives = old.lives
	p.points = old.points
	old.add_sibling(p)
	old.queue_free()
	game.panels[0] = p


func _process(delta: float) -> void:
	super(delta)
	game.panels[0].limit = me().hand_limit()
	_let_sealed_go()


# --------------------------------------------------------------------------- lugar

func lay() -> void:
	if _made == Engine.get_process_frames() and _row == game.hand:
		return
	_made = Engine.get_process_frames()
	_row = game.hand.duplicate()
	_x.clear()
	_place()


func gap() -> float:
	return minf(118.7, 787.5 / maxf(game.hand.size() - 1, 1))


func _place() -> void:
	for i in game.hand.size():
		_x.append((i - (game.hand.size() - 1) * 0.5) * gap())


func strip(i: int) -> float:
	lay()
	return game.vs.x * 0.5 + _x[i] - CARD.x * 0.5 + gap() * 0.5


# --------------------------------------------------------------------------- toque

func in_zone(p: Vector2) -> bool:
	return p.y > game.vs.y - ZONE


func still() -> bool:
	return game.drag_pos.distance_to(game.press_pos) <= 24.0


## Toque longo numa carta sem selo. Nas que tem selo o jogo abre a explicacao, e o que resta aparece junto dela.
func after(delta: float) -> void:
	if asked != null and (not is_instance_valid(asked) or not asked in game.hand or game._spell != null):
		leave()
	if asked == null:
		_down = _down + delta if game.pointer_down and still() else 0.0
		if _down >= HOLD and game.grabbed == null and game.keywords._free():
			var c: Card = game._hand_at(game.press_pos)
			if c != null and c in game.hand and not game.keywords.has(c):
				_was = game.dragging
				ask(c)
		return
	if not game.pointer_down:
		leave()
	elif not still():
		var c := asked
		if not in_zone(game.drag_pos):
			if _was == c:
				leave()
				game.dragging = c
		elif absf(game.drag_pos.x - game.press_pos.x) > maxf(30.0, absf(game.drag_pos.y - game.press_pos.y)):  # subindo, ela ainda pode ser jogada
			leave()
			carry(c)


func ask(c: Card) -> void:
	asked = c
	asking = true
	game.keywords.later = Callable()
	game.dragging = null
	game.selected = null
	game._set_model(null)
	game._drop_tail()
	game.arena.clear_marks()
	c.forget()
	c.param("bend", 0.0)
	game.fx.sfx("card-flip", 1.3, -11.0)


func leave() -> void:
	asked = null
	asking = false
	_down = 0.0


## Dali em diante o dedo so arruma: nada e jogado.
func carry(c: Card) -> void:
	game.dragging = null
	game.pointer_down = false
	game._mine = true
	game.grab(c, game.drag_pos)


func _let_sealed_go() -> void:
	var shown: Card = game.keywords._open
	if shown != null and shown in game.hand and game.pointer_down and not game.keywords._busy and absf(game.drag_pos.x - game.press_pos.x) > 60.0:
		game.pointer_down = false
		game._mine = true
		while game.keywords._open != null:
			await get_tree().process_frame
		if game._mine and shown in game.hand:
			game.grab(shown, game.drag_pos)


func move(p: Vector2) -> void:
	game.drag_pos = p
	game.grab_at = p


func let(_p: Vector2) -> void:
	if game.grabbed != null:
		game.drop()


func touch(p: Vector2) -> bool:
	if not game.auto and p.distance_to(_wheel()) < 78.0:
		game.set_auto(true)
		return true
	return false


## A roda de arrumar so existe enquanto a ordem e a do jogador.
func _wheel() -> Vector2:
	return Vector2(game.vs.x - 68.0, game.vs.y - game.PANEL - 128.0)


# ------------------------------------------------------------------------- desenho

func _draw() -> void:
	said.clear()
	lay()
	_begin()
	if not game.auto and _wheel_on():
		draw_circle(_wheel(), 58.0, Kit.VOID)
		loop(_wheel(), 55.0, color)
		for i in 3:  # cartas que crescem: por em ordem
			var tall := 20.0 + 14.0 * i
			box(Rect2(_wheel() + Vector2(-31.0 + i * 22.0, 24.0 - tall), Vector2(16.0, tall)), Kit.CREAM, 3.0, 0.8, i)
	var pit := on_table(Arena.GRAVE) + Vector2(140.0, 0)
	if buying():
		tosses(pit + Vector2(0, 14.0), 100.0)
	sketch()
	if not _idx.is_empty():
		_drawn = _finish()
		draw_mesh(_drawn, null)
	if not game.auto and _wheel_on():
		write("", "Arrumar", _wheel() + Vector2(0, 80.0), 36, Kit.CREAM, self, 110.0)
	if buying():
		write("descartes", "%d/%d" % [me().discards, game.engine.config.discard_limit], pit + Vector2(0, -30.0), 46, Kit.CREAM)
	if _show > 0.99:
		said["mao"] = game.panels[0].says()
	words()


func _wheel_on() -> bool:
	return true


func sketch() -> void:
	pass


func words() -> void:
	pass


func left(k: int) -> int:
	return CONTAS.left(game.engine.state, k)


func remains(k: int) -> String:
	var n := left(k)
	return "resta %d no baralho" % n if n == 1 else "restam %d no baralho" % n


func _draw_top() -> void:
	var shown: Card = game.keywords._open
	if shown != null and shown in game.hand and not game.keywords._busy:
		var k := CONTAS.key(shown)
		said["resta:%s" % CONTAS.label(k)] = str(left(k))
		write("", remains(k).capitalize().replace(" No Baralho", " no baralho"), Vector2(330.0 + (game.vs.x - 1080.0) * 0.5, 1330.0 + (game.vs.y - 1920.0) * 0.5), 50, Kit.CREAM, top)
