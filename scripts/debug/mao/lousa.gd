extends "res://scripts/debug/mao/leque.gd"
## Opcao 5, Lousa: a mao fica limpa, so em ordem. Um toque no seu painel sobe uma lousa no lugar dela, com tudo escrito
## grande: cada valor, quantas ha na mao, quantas restam no baralho e a escolha entre Auto e Manual.
##   Com cartas marcadas, a lousa mostra a mao como ela fica depois do descarte.
##   Em Manual, arrastar um valor na lousa muda as cartas dele de lugar. Segurar e arrastar a carta na mao tambem.
##   A carta nova fica erguida por 3 segundos e depois desce.

const TALL := 392.0
const NAMES_ := 214.0            ## a coluna da esquerda, com os nomes das linhas

var open := false
var _k := 0.0                    ## quanto ela ja subiu
var _held_key := -1
var _new := {}


func spot(i: int) -> Transform3D:
	lay()
	var c: Card = game.hand[i]
	var x := _x[i]
	var y: float = game.vs.y - 196.0 + x * x * 0.00034
	var roll := -x * 0.00031
	var near := 0.0
	if leaving(c):
		y -= 48.0 + x * x * 0.0002
	elif c == game.selected:
		y -= 66.0 if not game._digs(c) else 50.0
		if not game._digs(c):
			roll = 0.0
			near = 0.10
	else:
		y -= 44.0 * _new.get(c.id, 0.0)
	if c == asked:
		y -= 30.0
	y -= 46.0 * game.numeral.raised(c)
	return pose(Vector2(game.vs.x * 0.5 + x, y + 60.0 * _k), i, roll, near)


func after(delta: float) -> void:
	super(delta)
	for c: Card in game.hand:
		_new[c.id] = move_toward(_new.get(c.id, 0.0), 1.0 if game.born.has(c.id) else 0.0, delta * 6.0)
	if open and (game.menu.visible or game.glossary.visible or game._fighting or game._spell is Voice or game.numeral.busy or game.phase == game.Phase.BUSY and game._deals.is_empty()):
		open = false
	_k = move_toward(_k, 1.0 if open else 0.0, delta * 6.0)
	if not game.menu.visible and not game.glossary.visible:
		game.holder.visible = _k < 1.0


## Aqui so a lousa responde o que resta: segurar uma carta serve para mudar ela de lugar.
func _board() -> Rect2:
	var up := smoothstep(0.0, 1.0, _k)
	return Rect2(16.0, game.vs.y - 12.0 - TALL * up, game.vs.x - 32.0, TALL)


func _keys() -> Array:
	var out := []
	for c: Card in here():
		if not CONTAS.key(c) in out:
			out.append(CONTAS.key(c))
	return out


func _cell(i: int, n: int) -> Rect2:
	var r := _board()
	var room := r.size.x - NAMES_ - 14.0
	var wide := minf(150.0, room / maxf(n, 1))
	return Rect2(r.position.x + NAMES_ + (room - wide * n) * 0.5 + wide * i, r.position.y, wide, 286.0)


func _button(i: int) -> Rect2:
	var r := _board()
	var wide := (r.size.x - 60.0) * 0.5
	return Rect2(r.position.x + 20.0 + (wide + 20.0) * i, r.position.y + 298.0, wide, 78.0)


func _under(p: Vector2) -> int:
	var keys := _keys()
	for i in keys.size():
		if _cell(i, keys.size()).has_point(p):
			return keys[i]
	return -1


func _wheel_on() -> bool:
	return false


func touch(p: Vector2) -> bool:
	var plate: Plate = game.panels[0]
	if Rect2(plate.position, plate.size).grow(6.0).has_point(p) and game.phase != game.Phase.BUSY:
		open = not open
		game.fx.sfx("card-play" if open else "card-flip", 0.9, -9.0)
		return true
	if not open:
		return false
	if not _board().has_point(p):
		open = false  # tocar na mesa fecha, e o toque segue
		return false
	for i in 2:
		if _button(i).has_point(p):
			game.set_auto(i == 0)
	if not game.auto:
		_held_key = _under(p)
	return true


func move(p: Vector2) -> void:
	super(p)
	if _held_key < 0 or game._spell != null or not game._held.is_empty():
		return
	var other := _under(p)
	if other < 0 or other == _held_key:
		return
	var keys := _keys()
	var ahead := keys.find(other) > keys.find(_held_key)
	var mine: Array = game.hand.filter(func(c: Card) -> bool: return CONTAS.key(c) == _held_key)
	var rest: Array = game.hand.filter(func(c: Card) -> bool: return CONTAS.key(c) != _held_key)
	var at := 0
	for i in rest.size():
		if CONTAS.key(rest[i]) == other:
			at = i + 1 if ahead else i
			if not ahead:
				break
	var next := rest.slice(0, at) + mine + rest.slice(at)
	game.hand.assign(next)
	game.ids.assign(next.map(func(c: Card) -> int: return c.id))
	game.fx.sfx("card-flip", 1.5, -15.0)


func let(p: Vector2) -> void:
	super(p)
	_held_key = -1


func _draw_top() -> void:
	super()


func sketch() -> void:
	if _k <= 0.0:
		return
	var r := _board()
	var rng := _rng(5)
	draw_rect(r, Kit.VOID)
	for turn in 2:
		box(r, color, 3.6, 3.0, turn)
	var x := r.position.x + NAMES_
	_line(Vector2(r.position.x + 18.0, r.position.y + 104.0), Vector2(r.end.x - 18.0, r.position.y + 104.0), color, 3.0, rng, 2.0)
	_line(Vector2(r.position.x + 18.0, r.position.y + 194.0), Vector2(r.end.x - 18.0, r.position.y + 194.0), Color(color, 0.5), 2.6, rng, 2.0)
	_line(Vector2(x, r.position.y + 18.0), Vector2(x, r.position.y + 284.0), color, 3.0, rng, 2.0)
	for i in 2:
		var b := _button(i)
		var on: bool = game.auto == (i == 0)
		box(b, color if on else Color(color, 0.45), 3.4, 2.0, i)
		if on:
			var h := b.position.x
			while h < b.end.x - b.size.y:
				_line(Vector2(h, b.end.y), Vector2(h + b.size.y, b.position.y), Color(color, 0.30), 2.5, rng, 1.5)
				h += 22.0
	var keys := _keys()
	for i in keys.size():
		if keys[i] == _held_key:
			var c := _cell(i, keys.size())
			_fill(PackedVector2Array([c.position + Vector2(3, 12), Vector2(c.end.x - 3, c.position.y + 12), c.end - Vector2(3, 6), Vector2(c.position.x + 3, c.end.y - 6)]), Color(color, 0.30))


func words() -> void:
	if _k <= 0.0:
		return
	var r := _board()
	var mid := r.position.x + NAMES_ * 0.5
	var out: bool = not game.marked.is_empty()
	write("", full() if not out else "%d/%d" % [here().size() - game.marked.size(), me().hand_limit()], Vector2(mid, r.position.y + 58.0), 58, Color.WHITE if out else Kit.CREAM, self, NAMES_ - 30.0, 0)
	write("", "sobra" if out else "na mão", Vector2(mid, r.position.y + 150.0), 46, Color.WHITE if out else Kit.CREAM, self, NAMES_ - 30.0, 0)
	write("", "no baralho", Vector2(mid + 3.0, r.position.y + 238.0), 46, Kit.CREAM, self, NAMES_ - 36.0, 0)
	for i in 2:
		var on: bool = game.auto == (i == 0)
		write("", ["Auto", "Manual"][i], _button(i).get_center(), 48, Color(Kit.CREAM, 1.0 if on else 0.6), self, INF, 0)
	var keys := _keys()
	for i in keys.size():
		var c := _cell(i, keys.size())
		var k: int = keys[i]
		var x := c.get_center().x
		var stay := staying(k)
		var wide := c.size.x - 12.0
		if k == CONTAS.JOKER:
			_jester(Vector2(x, r.position.y + 60.0), minf(32.0, wide * 0.38))
		else:
			write("", CONTAS.label(k), Vector2(x, r.position.y + 58.0), 76, color if stay > 0 else Color(color, 0.4), self, wide, 0)
		if stay != 1 or stay < holding(k):  # carta sozinha nao leva numero
			write("valor:%s" % CONTAS.label(k) if _k >= 1.0 else "", "×%d" % stay, Vector2(x, r.position.y + 150.0), 58, Color.WHITE if stay < holding(k) else Kit.CREAM, self, wide, 0)
		write("resta:%s" % CONTAS.label(k) if _k >= 1.0 else "", str(left(k)), Vector2(x, r.position.y + 238.0), 58, Kit.CREAM, self, wide, 0)
