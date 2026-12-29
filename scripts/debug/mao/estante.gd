extends "res://scripts/debug/mao/jeito.gd"
## Opcao 2, Estante: a mao em duas fileiras, com as cartas quase inteiras, e um lugar tracejado no fim que guarda os numeros.
##   Segurar uma carta: ela vira e diz, no verso, quantas iguais ainda estao no baralho. Sem soltar, arraste para o lado
##   e ela muda de lugar; para cima, e o arrasto de sempre.
##   Um toque no lugar tracejado arruma a mao ou volta para a ordem do jogador.
##   A carta nova chega torta e so depois se ajeita. A marcada desce e e riscada.

const ONE_ROW := 5               ## ate aqui, com o lugar tracejado, cabe uma fileira so
const TOPS := [1532.0, 1730.0]   ## alto de cada fileira numa tela de 1920
const SINGLE := 1590.0
const BIG := 1.16                ## tamanho da carta virada

var turned: Card                 ## a que mostra o verso
var _v := 0.0                    ## quanto ela ja virou
var _down := -1.0
var _was: Card                   ## a que o jogo tinha na mao quando o toque virou longo
var _row := []
var _made := -1
var _place: Array[Vector2] = []  ## canto de cima de cada carta, e o do lugar tracejado no fim
var _cut := 0
var _step := 0.0
var _pale := {}                  ## e as que estao com o numero claro
var _lean := {}                  ## carta -> quanto ainda esta torta


func begin() -> void:
	patient = true


func _lay() -> void:
	if _made == Engine.get_process_frames() and _row == game.hand:
		return
	_made = Engine.get_process_frames()
	_row = game.hand.duplicate()
	_place.clear()
	var m: int = game.hand.size() + 1
	var one := m <= ONE_ROW
	_cut = 0 if one else ceili(m / 2.0)
	if not one and game.auto and _cut < m - 1 and _cut > 1:  # as iguais nao se separam, se couber
		var key := func(i: int) -> int: return CONTAS.key(game.hand[i])
		if key.call(_cut - 1) == key.call(_cut) and m % 2 == 1 and key.call(_cut - 2) != key.call(_cut - 1):
			_cut -= 1
	# O lugar tracejado nunca fica por cima de uma carta: so elas se apertam.
	var room: float = game.vs.x - 28.0 - CARD.x
	_step = minf(212.0, minf(room / maxf(_cut - 1, 1), (room - 212.0) / maxf(m - _cut - 2, 1)))
	for i in m:
		var back := i < _cut
		var n := _cut if back else m - _cut
		var k := i - (0 if back else _cut)
		var y: float = (SINGLE if one else TOPS[0 if back else 1]) + game.vs.y - 1920.0
		var wide := (n - 1) * _step if back else maxf(n - 2, 0) * _step + (212.0 if n > 1 else 0.0)
		var x := k * _step if i < m - 1 else wide
		_place.append(Vector2(game.vs.x * 0.5 - wide * 0.5 + x - CARD.x * 0.5, y))


## A parte da carta que a vizinha nao tapa.
func _open(i: int) -> float:
	return CARD.x if i == _cut - 1 or i >= _place.size() - 2 else minf(CARD.x, _step)


func spot(i: int) -> Transform3D:
	_lay()
	var c: Card = game.hand[i]
	var back := i < _cut
	var at: Vector2 = _place[i] + CARD * 0.5
	var near := 0.0 if back else 0.03
	if leaving(c):
		at.y += 20.0
	elif c == game.selected and game._digs(c):
		at.y -= 12.0
	elif c == game.selected:
		at.y -= 12.0 if back else 60.0
		near += 0.06
	elif game.casting.lifted(c) or c == game._model or c == game.fresh or game._raised.has(c):
		at.y += 17.0 if back else -10.0  # o jogo ja a ergue: a de tras nao pode entrar no painel
	at.y -= (8.0 if back else 34.0) * game.numeral.raised(c)
	return pose(at, i, ((c.id * 37) % 7 - 3) * 0.0035 + 0.12 * _lean.get(c.id, 0.0), near)


func nearest(p: Vector2) -> int:
	_lay()
	var best := 0
	var gap := INF
	for i in game.hand.size():
		var mid := _place[i] + Vector2(_step * 0.5, 100.0)
		var off := (p - mid) * Vector2(1.0, 1.3)
		if off.length() < gap:
			gap = off.length()
			best = i
	return best


# --------------------------------------------------------------------------- toque

func _hole() -> Rect2:
	_lay()
	return Rect2(_place[-1], Vector2(CARD.x, game.vs.y - _place[-1].y))


func touch(p: Vector2) -> bool:
	var c: Card = game._hand_at(p)
	if _hole().has_point(p) and (c == null or game.hand.find(c) < _cut):
		game.set_auto(not game.auto)
		return true
	return false


func after(delta: float) -> void:
	for c: Card in game.hand:
		_lean[c.id] = move_toward(_lean.get(c.id, 0.0), 1.0 if game.born.has(c.id) else 0.0, delta * (99.0 if game.born.has(c.id) else 4.0))
		if c.rank != 54 and not c in game.numeral.nines and (_lean[c.id] > 0.0 or _pale.has(c)):
			c.param("pale", _lean[c.id])
			_pale[c] = true
			if _lean[c.id] == 0.0:
				_pale.erase(c)
	_seals()
	_hold(delta)


func _hold(delta: float) -> void:
	var still: bool = game.pointer_down and game.drag_pos.distance_to(game.press_pos) <= 24.0
	if turned == null:
		_down = _down + delta if still else 0.0
		if _down >= HOLD and still and game.grabbed == null and game.keywords._free():
			var c: Card = game._hand_at(game.press_pos)
			if c != null and not game.keywords.has(c) and c in game.hand:  # a que tem selo quem traz e o jogo, com a explicacao
				_turn(c)
		return
	if not is_instance_valid(turned) or not turned in game.hand or game._spell != null:
		_back()
		return
	_v = move_toward(_v, 1.0, delta * 4.5)
	_pose_turned(delta)
	if not game.pointer_down:
		_back()
	elif not still:
		var c := turned
		var up_there: bool = game.drag_pos.y < game.vs.y - 412.0
		if up_there and _was == c:
			_back()
			game.dragging = c
		elif absf(game.drag_pos.x - game.press_pos.x) > 30.0:
			_back()
			_carry(c)


func _turn(c: Card) -> void:
	turned = c
	_v = 0.0
	asking = true
	_was = game.dragging
	game.keywords.later = Callable()
	game.dragging = null
	game.selected = null
	game._set_model(null)
	game.arena.clear_marks()
	game._held[c] = true
	c.forget()
	game.fx.sfx("card-flip", 0.9, -8.0)


func _back() -> void:
	if turned != null and is_instance_valid(turned):
		turned.param("blank", 0.0)
		if _v > 0.5:  # na volta tambem: ela reabre de frente, sem girar por cima das outras
			turned.quaternion = Quaternion.IDENTITY
			turned.scale.x = 0.01
		game._held.erase(turned)
	turned = null
	asking = false
	_down = 0.0


## Dali em diante o dedo e da opcao, e nao do jogo: nada e jogado.
func _carry(c: Card) -> void:
	game.dragging = null
	game.pointer_down = false
	game._mine = true
	game.grab(c, game.drag_pos)


func _pose_turned(delta: float) -> void:
	var c := turned
	var home: Vector2 = _place[maxi(game.hand.find(c), 0)] + CARD * 0.5
	var half := CARD * BIG * 0.5
	var at := Vector2(clampf(home.x, half.x + 14.0, game.vs.x - half.x - 14.0), game.vs.y - 408.0 + half.y + 22.0)
	var goal := pose(at, game.hand.size(), 0.0, 0.16 * Rig.FAR)
	var w := 1.0 - exp(-delta * 16.0)
	c.position = c.position.lerp(goal.origin, w)
	# Tao perto da camera, girar de verdade jogaria a quina dela por cima do painel: ela se estreita e reabre do outro lado.
	c.quaternion = Quaternion(Vector3.UP, PI if _v > 0.5 else 0.0)
	c.scale = c.scale.lerp(Vector3.ONE * game.HAND_SCALE * BIG, w)
	c.scale.x = c.scale.y * maxf(absf(cos(PI * smoothstep(0.0, 1.0, _v))), 0.02)
	c.param("blank", 1.0 if _v > 0.5 else 0.0)


## Com selo, segurar abre a explicacao do jogo. Se o dedo anda para o lado, ela se fecha e a carta muda de lugar.
func _process(delta: float) -> void:
	super(delta)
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


## Na fileira de tras o pe da carta fica tapado: na mao, os selos sobem para o canto de cima a direita.
func _seals() -> void:
	for i in game.hand.size():
		var c: Card = game.hand[i]
		if game._held.has(c) or game._deals.has(c):
			continue
		for j in c._seals.size():
			var q: MeshInstance3D = c._seals[j]
			var x := (_open(i) if i < _place.size() else CARD.x) / CARD.x - 0.5 - 0.17
			var at := Vector2(x, 0.545 - 0.25 * j)
			q.position.x = at.x
			q.position.y = at.y
			q.material_override.set_shader_parameter("mid", at)


# ------------------------------------------------------------------------- desenho

func _draw() -> void:
	said.clear()
	_lay()
	_begin()
	var hole := _hole()
	var x := hole.get_center().x
	draw_rect(Rect2(hole.position, CARD), Kit.VOID)  # a fileira de tras passa por baixo dele
	_dashes(Rect2(hole.position, CARD).grow(-5.0), color if game.auto else Kit.CREAM)
	var draws := buying()
	if draws:
		tosses(Vector2(x + 34.0, hole.position.y + (91.0 if game.engine.config.discard_limit <= 4 else 80.0)), 108.0)
	for i in game.hand.size():
		var c: Card = game.hand[i]
		if leaving(c) and not game._held.has(c):
			var wide := _open(i) / CARD.x
			_line(on_card(c, Vector2(0.05, 0.60)), on_card(c, Vector2(wide - 0.06, 0.05)), Color.WHITE, 6.0, _rng(c.id), 2.0)
			_line(on_card(c, Vector2(0.09, 0.62)), on_card(c, Vector2(wide - 0.03, 0.09)), Color.WHITE, 4.0, _rng(c.id + 3), 2.0)
	_drawn = _finish()
	draw_mesh(_drawn, null)
	write("mao", full(), Vector2(x, hole.position.y + 42.0), 56, Kit.CREAM, self, CARD.x - 30.0, 0)
	if draws:
		write("descartes", "%d/%d" % [me().discards, game.engine.config.discard_limit], Vector2(x - 58.0, hole.position.y + 92.0), 38, Kit.CREAM, self, 62.0, 0)
	write("ordem", "Auto" if game.auto else "Manual", Vector2(x, hole.position.y + (148.0 if draws else 120.0)), 42, color if game.auto else Kit.CREAM, self, CARD.x - 30.0, 0)
	# Quantas ha de cada valor: na ultima carta do grupo ou, na ordem do jogador, na primeira que aparece.
	var seen := {}
	for i in game.hand.size():
		var c: Card = game.hand[i]
		var k := CONTAS.key(c)
		if game._deals.has(c) or seen.has(k) or c == turned or c == game.dragging or c == game.grabbed or game._held.has(c):
			continue
		if leaving(c) and staying(k) > 0:  # na que fica, e nao na que sai
			continue
		seen[k] = true
		var stay := staying(k)
		var less := stay < holding(k)
		write("valor:%s" % CONTAS.label(k), "×%d" % stay, on_card(c, Vector2(0.27, 0.555 if k != CONTAS.JOKER else 0.14)), 56 if less else 48, Color.WHITE if less else Kit.CREAM if stay > 1 else Color(Kit.CREAM, 0.80), self, INF, 16)


var _drawn: ArrayMesh


func _dashes(r: Rect2, ink: Color) -> void:
	var rng := _rng(3)
	var c := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for i in 4:
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var n := int(a.distance_to(b) / 26.0)
		for j in n:
			_line(a.lerp(b, (j + 0.15) / n), a.lerp(b, (j + 0.80) / n), ink, 3.4, rng, 1.0)


func _draw_top() -> void:
	var left := func(c: Card) -> int: return CONTAS.left(game.engine.state, CONTAS.key(c))
	if turned != null and _v > 0.85:
		var mid := on_card(turned, Vector2(0.5, 0.5))
		var ink := Color(Kit.CREAM, smoothstep(0.85, 1.0, _v))
		var name := CONTAS.label(CONTAS.key(turned))
		write("resta:%s" % name, str(left.call(turned)), mid + Vector2(0, 16), 150, ink, top, INF, 0)
		write("", name, mid + Vector2(0, -118), 56, Color(color, ink.a), top, 200.0, 0)
		write("", "restam", mid + Vector2(0, -68), 38, ink, top, INF, 0)
		write("", "no baralho", mid + Vector2(0, 118), 42, ink, top, 220.0, 0)
	var shown: Card = game.keywords._open
	if shown != null and shown in game.hand and not game.keywords._busy:
		var at := Vector2(330.0 + (game.vs.x - 1080.0) * 0.5, 1330.0 + (game.vs.y - 1920.0) * 0.5)
		var n: int = left.call(shown)
		said["resta:%s" % CONTAS.label(CONTAS.key(shown))] = str(n)
		write("", "Resta%s %d no baralho" % ["" if n == 1 else "m", n], at, 50, Kit.CREAM, top)
