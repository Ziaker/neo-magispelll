extends "res://scripts/debug/mao/jeito.gd"
## Opcao 1, Montes: as cartas iguais viram um monte so, com quantas ele tem escrito embaixo. Menos lugares, cada um mais largo.
##   Tocar ou arrastar um monte usa a carta da frente dele. Na Compra, cada toque tira mais uma do monte.
##   Segurar o baralho: cada monte diz quantas iguais ainda estao la.
##   A roda a direita tem a quantidade e o limite. Um toque solta os montes para arrumar com o dedo; outro guarda; outro volta.

const MID := 175.0               ## do pe da tela ao meio das cartas
const PEEK := 20.0               ## quanto cada carta de tras aparece por cima da da frente
const OUT := 88.0                ## quanto a marcada sai do monte

var sorting := false             ## os montes estao soltos, e o dedo so muda as cartas de lugar
var _row := []                   ## a mao para a qual os lugares foram feitos
var _made := -1
var _at: Array[Vector2] = []
var _roll: Array[float] = []
var _tags := {}                  ## valor -> onde ele e escrito
var _step := 0.0
var _down := -1.0                ## ha quanto tempo o dedo esta no baralho
var _from := Vector2.ZERO
var _moved := false


## No monte ficam juntas as que servem para o mesmo: ocultas de um lado, reveladas ou trancadas do outro. As marcadas passam para tras.
func sort_key(c: Card) -> Array:
	return [CONTAS.key(c), _kind(c), 0 if up(c) else 2 if game.born.has(c.id) else 1]  # a nova fica na frente


func _kind(c: Card) -> int:
	return (1 if c.revealed else 0) + (2 if game._locked(c) else 0) + (4 if c.copied > 0 else 0)


func _same(a: Card, b: Card) -> bool:
	return game.auto and CONTAS.key(a) == CONTAS.key(b) and _kind(a) == _kind(b)


func _lay() -> void:
	if _made == Engine.get_process_frames() and _row == game.hand:
		return
	_made = Engine.get_process_frames()
	_row = game.hand.duplicate()
	_at.clear()
	_roll.clear()
	_tags.clear()
	var piles: Array = []
	for c: Card in game.hand:
		if piles.is_empty() or not _same(piles[-1][-1], c):
			piles.append([])
		piles[-1].append(c)
	var n := piles.size()
	_step = minf(214.0, 794.0 / maxf(n - 1, 1))
	for g in n:
		var x := (g - (n - 1) * 0.5) * _step
		var base := Vector2(game.vs.x * 0.5 + x, game.vs.y - MID + x * x * 0.0002)
		var pile: Array = piles[g]
		var out := pile.filter(up).size()
		for j in pile.size():
			var c: Card = pile[j]
			var back := pile.size() - 1 - j
			var lift := minf(PEEK, 46.0 / maxf(pile.size() - 1, 1)) * back
			if up(c):
				lift = OUT - 15.0 * j
			elif c == game.selected:
				lift = 28.0 if game._digs(c) else 72.0
			else:
				lift += 46.0 * game.numeral.raised(c)
			_at.append(base + Vector2(26.0 * (out - 1 - j) if up(c) else 0.0, -lift))
			_roll.append(0.0 if c == game.selected and not game._digs(c) else -x * 0.00031)
		var k := CONTAS.key(pile[0])
		if not _tags.has(k):
			_tags[k] = base + Vector2(-CARD.x * 0.5 + 56.0 - x * 0.012, 38.0 if k != CONTAS.JOKER else -92.0)  # o Coringa tem o canto do numero vazio


func spot(i: int) -> Transform3D:
	_lay()
	var c: Card = game.hand[i]
	return pose(_at[i], i, _roll[i], 0.12 if c == game.selected and not game._digs(c) else 0.0)


func strip(i: int) -> float:
	_lay()
	return _at[i].x - CARD.x * 0.5 + _step * 0.5


# --------------------------------------------------------------------------- toque

func _wheel() -> Vector2:
	return Vector2(game.vs.x - 68.0, game.vs.y - game.PANEL - 134.0)


func touch(p: Vector2) -> bool:
	_from = p
	_moved = false
	if absf(p.x - _wheel().x) < 76.0 and p.y > _wheel().y - 70.0 and p.y < _wheel().y + 118.0:
		_turn()
		return true
	if over_deck(p) and game._spell == null:
		_down = 0.0
		return true
	if sorting:
		if p.y > game.vs.y - 412.0:
			var c: Card = game._hand_at(p)
			if c != null and not game._deals.has(c) and not game._held.has(c) and game._spell == null:
				game.grab(c, p)
			return true
		_store()  # tocou em outra coisa: a ordem fica guardada e o toque segue
	return false


## Montes -> arrumar com o dedo -> guardada -> montes.
func _turn() -> void:
	if sorting:
		_store()
	elif game.auto:
		sorting = true
		game.unmark()
		game.selected = null
		game.set_auto(false)
		game._say("Arraste as cartas para arrumar", -1, 1.8)
	else:
		game.set_auto(true)


func _store() -> void:
	sorting = false
	game.fx.sfx("card-play", 1.2, -10.0)


func move(p: Vector2) -> void:
	game.grab_at = p
	if p.distance_to(_from) > 24.0:
		_moved = true


func let(p: Vector2) -> void:
	if game.grabbed != null:
		game.drop()
	if _down >= 0.0 and not asking and not _moved:
		game.plain_tap(p)
	_down = -1.0
	asking = false


func after(delta: float) -> void:
	if _down >= 0.0:
		_down += delta
		if _down >= HOLD and not asking and not _moved:
			asking = true
			game.fx.sfx("card-flip", 0.9, -9.0)
	if sorting and not game.phase in [game.Phase.DRAW, game.Phase.STRATEGY, game.Phase.PICK]:
		_store()


# ------------------------------------------------------------------------- desenho

func _draw() -> void:
	said.clear()
	_lay()
	_begin()
	var w := _wheel()
	draw_circle(w, 58.0, Kit.VOID)
	loop(w, 55.0, color if not sorting else Kit.CREAM)
	if buying():
		tosses(Vector2(58, game.vs.y - game.PANEL - 38.0 - (15.0 if game.engine.config.discard_limit > 4 else 0.0)), 96.0)
	for k: int in _tags:
		if asking:
			var at: Vector2 = _tags[k] + Vector2(6, 12)
			draw_circle(at, 45.0, Kit.VOID)
			loop(at, 43.0, Kit.CREAM)
		elif staying(k) == 0 and holding(k) > 0:
			_line(_tags[k] + Vector2(-32, 12), _tags[k] + Vector2(32, -12), Kit.CREAM, 4.0, _rng(k), 1.5)
	if not _idx.is_empty():
		draw_mesh(_keep(), null)
	write("mao", full(), w, 48, Kit.CREAM, self, 96.0, 0)
	write("ordem", "Guardar" if sorting else "Auto" if game.auto else "Manual", w + Vector2(0, 84), 38, Kit.CREAM if sorting else color, self, 108.0)
	if buying():
		write("descartes", "%d/%d" % [me().discards, game.engine.config.discard_limit], Vector2(58, game.vs.y - game.PANEL - 90.0 - (15.0 if game.engine.config.discard_limit > 4 else 0.0)), 42, Kit.CREAM)
	if asking:
		write("", "Restam no baralho", Vector2(game.vs.x * 0.5, game.vs.y - 384.0), 46, Kit.CREAM)
	for k: int in _tags:
		if holding(k) == 0:
			continue
		if asking:
			write("resta:%s" % CONTAS.label(k), str(CONTAS.left(game.engine.state, k)), _tags[k] + Vector2(6, 12), 62, Kit.CREAM, self, INF, 0)
			continue
		var stay := staying(k)
		var less := stay < holding(k)
		write("valor:%s" % CONTAS.label(k), "×%d" % stay, _tags[k], 66 if less else 58, Color.WHITE if less else Kit.CREAM if stay > 1 else Color(Kit.CREAM, 0.80), self, INF, 18)
		var t := newest(k)
		if t > 0.0:
			var many: int = here().filter(func(c: Card) -> bool: return CONTAS.key(c) == k and game.born.has(c.id)).size()
			write("nova:%s" % CONTAS.label(k), "+%d" % many, _tags[k] + Vector2(4, 62), 58, Color(Color.WHITE, minf(1.0, t * 5.0)), self, INF, 18)


var _drawn: ArrayMesh            ## guardada: o desenho so a le no fim do quadro

func _keep() -> ArrayMesh:
	_drawn = _finish()
	return _drawn
