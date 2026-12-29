extends "res://scripts/debug/mao/leque.gd"
## Opcao 4, Lacos: um traco de giz amarra as cartas iguais, e nele esta quantas sao. Carta sozinha nao tem nada escrito.
##   Segurar uma carta: o laco dela se solta e diz quantas iguais ainda estao no baralho.
##   Marcada para o descarte, a carta desce, e o laco passa a amarrar so as que ficam.
##   A carta nova tem o contorno claro, que se apaga em 3 segundos.

var _marks := {}


func _place() -> void:
	var n: int = game.hand.size()
	var groups := 0
	for i in range(1, n):
		groups += int(_parts(i))
	var room := minf(26.0, (826.0 - gap() * (n - 1)) / maxf(groups, 1)) if game.auto else 0.0
	var x := -(gap() * (n - 1) + room * groups) * 0.5
	for i in n:
		if i > 0:
			x += gap() + (room if _parts(i) else 0.0)
		_x.append(x)


func _parts(i: int) -> bool:
	return CONTAS.key(game.hand[i]) != CONTAS.key(game.hand[i - 1])


func spot(i: int) -> Transform3D:
	lay()
	var c: Card = game.hand[i]
	var x := _x[i]
	var y: float = game.vs.y - 172.0 + x * x * 0.00016
	var roll := -x * 0.00024
	var near := 0.0
	if leaving(c):
		y += 58.0
	elif c == game.selected:
		y -= 58.0 if not game._digs(c) else 34.0
		if not game._digs(c):
			roll = 0.0
			near = 0.10
	elif asked != null and CONTAS.key(c) == CONTAS.key(asked):
		y -= 16.0
	y -= 40.0 * game.numeral.raised(c)
	return pose(Vector2(game.vs.x * 0.5 + x, y), i, roll, near)


func after(delta: float) -> void:
	super(delta)
	for c: Card in game.hand:
		if game.born.has(c.id) and not game._deals.has(c) and not game._held.has(c):
			_marks[c] = true
			c.param("prey", Color(Kit.CREAM, minf(1.0, game.born[c.id] * 1.6)))
	for c: Variant in _marks.keys():
		if not is_instance_valid(c):
			_marks.erase(c)
		elif not c in game.hand or not game.born.has(c.id):
			c.param("prey", Color(0, 0, 0, 0))
			_marks.erase(c)


## Os lacos de agora: [valor, meio do traco, comeco, fim]. As que estao no ar, na mao do jogador ou saindo ficam de fora.
func _ties() -> Array:
	var out := []
	var run: Array = []
	for i in game.hand.size() + 1:
		var c: Card = game.hand[i] if i < game.hand.size() else null
		var bound: bool = c != null and not (leaving(c) or c == game.selected or c == game.dragging or game._held.has(c) or game._deals.has(c) or c in game.numeral.nines)
		if c != null and not bound:
			continue
		if not run.is_empty() and (c == null or CONTAS.key(c) != CONTAS.key(run[0])):
			var a := on_card(run[0], Vector2(0.03, 0.0)) + Vector2(0, -17.0)
			var last: Card = run[-1]
			var tight: bool = game.hand.find(last) < game.hand.size() - 1
			var b := on_card(last, Vector2(minf(1.0, (gap() + 14.0) / CARD.x) if tight else 0.97, 0.0)) + Vector2(0, -17.0)
			out.append([CONTAS.key(run[0]), (a + b) * 0.5, a, b, run.size()])
			run = []
		if c != null:
			run.append(c)
	return out


func sketch() -> void:
	var seen := {}
	for t: Array in _ties():
		var again := seen.has(t[0])  # o numero vai so no primeiro laco de cada valor
		seen[t[0]] = true
		var mine: bool = asked != null and CONTAS.key(asked) == t[0]
		if t[4] < 2 or mine:
			continue
		var rng := _rng(t[0])
		var a: Vector2 = t[2]
		var b: Vector2 = t[3]
		var mid: Vector2 = t[1] + Vector2(0, -5.0)
		var dir := (b - a).normalized()
		var ink := Color.WHITE if staying(t[0]) < holding(t[0]) else color
		var half := 34.0
		_line(a + Vector2(0, 13), a, ink, 3.6, rng, 1.0)
		_line(b + Vector2(0, 13), b, ink, 3.6, rng, 1.0)
		if again:
			_line(a, b, ink, 3.6, rng, 1.2)
		elif a.distance_to(b) > half * 2.0:
			_line(a, mid - dir * half, ink, 3.6, rng, 1.2)
			_line(mid + dir * half, b, ink, 3.6, rng, 1.2)


func words() -> void:
	var seen := {}
	for t: Array in _ties():
		var k: int = t[0]
		if seen.has(k):
			continue
		seen[k] = true
		var stay := staying(k)
		if asked != null and CONTAS.key(asked) == k:
			continue
		if stay > 1 or stay < holding(k):
			write("valor:%s" % CONTAS.label(k), "×%d" % stay, t[1] + Vector2(0, -8.0), 50, Color.WHITE if stay < holding(k) else Kit.CREAM)
	if asked != null:
		var k := CONTAS.key(asked)
		var s := remains(k)
		var half := _width(s, 52) * 0.5 + 20.0
		var x := 0.0
		var row := cards(k)
		for c: Card in row:
			x += on_card(c, Vector2(0.3, 0)).x / row.size()
		write("", s, Vector2(clampf(x, half, game.vs.x - half), game.vs.y - 377.0), 52, Kit.CREAM)
		if _show > 0.99:
			said["resta:%s" % CONTAS.label(k)] = str(left(k))


func cards(k: int) -> Array:
	return game.hand.filter(func(c: Card) -> bool: return CONTAS.key(c) == k)
