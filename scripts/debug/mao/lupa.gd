extends "res://scripts/debug/mao/leque.gd"
## Opcao 6, Lupa: nada escrito na mao parada. Correr o dedo pelas cartas abre o leque em volta dele: a carta cresce e, de
## um lado e do outro dela, o giz diz quantas ha na mao e quantas restam no baralho. Soltar fecha; subir com o dedo joga.
##   Segurar parado mostra o mesmo; dali, arrastar para o lado muda a carta de lugar.
##   Na Compra a mao se parte em duas: de um lado as que ficam, do outro as que saem.
##   A carta nova chega maior e com o numero claro, e encolhe em 3 segundos.

const BIG := 1.22
const SIDE := 168.0              ## o vao de cada lado da carta aberta

var sliding := false             ## o dedo corre pelas cartas
var _ink := 0.0                  ## e o que se escreve ao lado
var _open := 0.0                 ## quanto o leque ja abriu
var _last: Card                  ## a ultima aberta, enquanto ele fecha
var _rest := []                  ## o lugar de cada carta com o leque fechado
var _new := {}
var _pale := {}


## As marcadas vao para a ponta direita.
func sort_key(c: Card) -> Array:
	return [1 if leaving(c) else 0, CONTAS.key(c)]


func _place() -> void:
	var n: int = game.hand.size()
	var out: int = game.hand.filter(leaving).size()
	var split := 70.0 if game.auto and out > 0 and out < n else 0.0
	var g := gap()
	if split > 0.0:
		g = minf(118.7, (826.0 - split) / maxf(n - 1, 1))
	var x := -(g * (n - 1) + split) * 0.5
	for i in n:
		if i > 0:
			x += g + (split if leaving(game.hand[i]) and not leaving(game.hand[i - 1]) else 0.0)
		_x.append(x)
	_rest = _x.duplicate()
	var at: int = game.hand.find(_last) if is_instance_valid(_last) else -1
	if _open <= 0.0 or at < 0:
		return
	# A aberta fica onde esta, sem sair da tela, e as outras se apertam nas pontas.
	var half := CARD.x * BIG * 0.5
	var edge: float = 540.0 - 14.0
	var here_ := clampf(_x[at], -edge + half + (SIDE if at > 0 else 0.0) + (36.0 if at > 0 else 0.0), edge - half - (SIDE + 52.0 if at < n - 1 else SIDE))
	if at == 0:
		here_ = maxf(here_, -edge + half + SIDE)
	var u := smoothstep(0.0, 1.0, _open)
	for i in n:
		var to := here_
		if i < at:
			var end := here_ - half - SIDE - CARD.x * 0.5
			var from := -edge + CARD.x * 0.5
			to = minf(_x[i], end) if at == 1 else lerpf(minf(from, end), end, i / float(at - 1))
		elif i > at:
			var begin_ := here_ + half + SIDE + CARD.x * 0.5
			var stop := edge - CARD.x * 0.5
			to = maxf(begin_, stop) if i == n - 1 else lerpf(begin_, maxf(begin_, stop), (i - at - 1) / float(maxi(n - 2 - at, 1)))
		_x[i] = lerpf(_x[i], to, u)


func spot(i: int) -> Transform3D:
	lay()
	var c: Card = game.hand[i]
	var x := _x[i]
	var y: float = game.vs.y - 208.0 + 22.0 + x * x * 0.00030
	var roll := -x * 0.00028
	var near := 0.0
	if c == game.selected:
		y -= 66.0 if not game._digs(c) else 50.0
		if not game._digs(c):
			roll = 0.0
			near = 0.10
	elif leaving(c) and not game.auto:
		y -= 44.0
	if c == _last and _open > 0.0:
		var u := smoothstep(0.0, 1.0, _open)
		y = lerpf(y, game.vs.y - 398.0 + CARD.y * BIG * 0.5, u)
		roll *= 1.0 - u
		near = lerpf(near, 0.06, u)
	y -= 46.0 * game.numeral.raised(c)
	return pose(Vector2(game.vs.x * 0.5 + x, y), i, roll, near)


## Correndo o dedo, vale o lugar das cartas com o leque fechado: elas nao fogem dele.
func _closed_at(p: Vector2) -> Card:
	var n: int = game.hand.size()
	if n == 0:
		return null
	lay()
	var best := 0
	for i in n:  # cada carta vale a partir do canto que a vizinha nao tapa
		if p.x - game.vs.x * 0.5 >= _rest[i] - CARD.x * 0.5:
			best = i
	return game.hand[best]


func after(delta: float) -> void:
	if sliding:
		_slide()
	else:
		_start_slide()
		if not sliding:
			super(delta)
	if asked != null:
		_last = asked
	_open = move_toward(_open, 1.0 if asked != null else 0.0, delta * (9.0 if asked != null else 6.0))
	for c: Card in game.hand:
		var on: bool = game.born.has(c.id) and not game._deals.has(c)
		_new[c.id] = move_toward(_new.get(c.id, 0.0), 1.0 if on else 0.0, delta * 5.0)
		if game._held.has(c) or game._deals.has(c) or c == game.dragging:
			continue
		var big: float = 1.0 + 0.10 * _new[c.id]
		if c == _last:
			big = lerpf(big, BIG, smoothstep(0.0, 1.0, _open))
		if big > 1.0:
			c.scale = Vector3.ONE * game.HAND_SCALE * big
		if c.rank != 54 and not c in game.numeral.nines and (_new[c.id] > 0.0 or _pale.has(c)):
			c.param("pale", _new[c.id])
			_pale[c] = true
			if _new[c.id] == 0.0:
				_pale.erase(c)


## O dedo saiu de lado antes de o toque virar longo: e uma olhada.
func _start_slide() -> void:
	if asked != null or not game.pointer_down or game.grabbed != null or game.swapping >= 0 or not game.keywords._free():
		return
	var off: Vector2 = game.drag_pos - game.press_pos
	if absf(off.x) < 26.0 or absf(off.x) < absf(off.y) * 1.5 or not in_zone(game.drag_pos):
		return
	var c: Card = game.dragging if game.dragging != null else game._hand_at(game.press_pos)
	if c == null or c.raw_ace() and game.phase == game.Phase.STRATEGY:  # o As levado ate outra carta copia o valor dela
		return
	sliding = true
	ask(_closed_at(game.drag_pos))


func _slide() -> void:
	if not game.pointer_down or game._spell != null or game.hand.is_empty():
		sliding = false
		leave()
		return
	if game.drag_pos.y < game.vs.y - 372.0:  # subiu: a carta aberta vai com o dedo, pelas regras do jogo
		var c := asked
		sliding = false
		leave()
		if c != null and (game.phase != game.Phase.DRAW or game.toss_by == 1):
			game.take(c)
		else:
			game.pointer_down = false
		return
	var next := _closed_at(game.drag_pos)
	if next != asked:
		ask(next)


func sketch() -> void:
	var out: Array = game.hand.filter(leaving)
	if game.auto and not out.is_empty() and out.size() < game.hand.size() and _open <= 0.0:
		var x: float = game.vs.x * 0.5 + _x[game.hand.size() - out.size()] - CARD.x * 0.5 - 34.0
		var rng := _rng(8)
		_line(Vector2(x, game.vs.y - 372.0), Vector2(x, game.vs.y - 40.0), Kit.CREAM, 4.0, rng, 3.0)


func words() -> void:
	var out: Array = game.hand.filter(leaving)
	if not out.is_empty() and _open <= 0.0:
		var stay: int = game.hand.size() - out.size()
		write("ficam", "%s %d" % ["fica" if stay == 1 else "ficam", stay], Vector2(150.0, game.vs.y - 378.0), 50, Kit.CREAM)
		write("saem", "%s %d" % ["sai" if out.size() == 1 else "saem", out.size()], Vector2(game.vs.x - 130.0, game.vs.y - 378.0), 50, Color.WHITE)
	if asked == null or _open < 1.0 or not asked in game.hand:
		_ink = 0.0
		return
	# So se escreve com o vao ja aberto: a carta e as duas vizinhas chegaram ao lugar.
	var i: int = game.hand.find(asked)
	var there := range(maxi(i - 1, 0), mini(i + 2, game.hand.size())).all(func(j: int) -> bool: return absf(on_card(game.hand[j], Vector2(0.5, 0.5)).x - game.vs.x * 0.5 - _x[j]) < 14.0)
	_ink = move_toward(_ink, 1.0 if there else 0.0, get_process_delta_time() * 9.0)
	if _ink <= 0.0:
		return
	var k := CONTAS.key(asked)
	var ink := Color(Kit.CREAM, _ink)
	var y: float = game.vs.y - 300.0
	var a: float = on_card(asked, Vector2(0, 0.2)).x - SIDE * 0.5
	var b: float = on_card(asked, Vector2(1, 0.2)).x + SIDE * 0.5
	var stay := staying(k)
	if stay > 1 or stay < holding(k):
		write("valor:%s" % CONTAS.label(k), "×%d" % stay, Vector2(a, y), 96, ink, self, SIDE - 10.0)
		write("", "na mão" if stay == holding(k) else "ficam" if stay != 1 else "fica", Vector2(a, y + 74.0), 42, ink, self, SIDE - 8.0)
	write("resta:%s" % CONTAS.label(k), str(left(k)), Vector2(b, y), 96, ink, self, SIDE - 10.0)
	write("", "resta no" if left(k) == 1 else "restam no", Vector2(b, y + 74.0), 42, ink, self, SIDE - 4.0)
	write("", "baralho", Vector2(b, y + 116.0), 42, ink, self, SIDE - 8.0)
