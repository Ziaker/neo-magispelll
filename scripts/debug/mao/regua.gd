extends "res://scripts/debug/mao/jeito.gd"
## Opcao 3, Regua: o leque de sempre e, acima dele, uma regua de giz com cada valor da mao e quantas ha.
##   Correr o dedo pela regua: as cartas daquele valor sobem, e o baralho diz, na mesa, quantas iguais ainda tem.
##   Na ponta direita, Auto ou Manual. Em Manual, arrastar um valor pela regua muda as cartas dele de lugar.
##   Os descartes do turno ficam ao lado do Cemiterio. A carta nova tem o contorno claro, e a casa dela na regua se esvazia.

const TOP := 406.0               ## do pe da tela ao alto da regua
const TALL := 90.0
const COUNT := 118.0             ## largura da ponta esquerda
const MODE := 138.0              ## e da direita

var pointed := -1                ## o valor debaixo do dedo
var _finger := Vector2.ZERO
var _moving := false             ## em Manual, o valor vai com o dedo
var _drawn: ArrayMesh
var _marks := {}                 ## cartas que estao com o contorno claro


func spot(i: int) -> Transform3D:
	var c: Card = game.hand[i]
	var n: int = game.hand.size()
	var k := i - (n - 1) * 0.5
	var x := k * minf(118.7, 787.5 / maxf(n - 1, 1))
	var y: float = game.vs.y - 133.0 + x * x * 0.00025
	var roll := -x * 0.00028
	if leaving(c):
		y -= 34.0 + x * x * 0.0001
	elif c == game.selected:
		y -= 30.0
		roll = 0.0
	elif pointed >= 0 and CONTAS.key(c) == pointed:
		y -= 34.0
	y -= 30.0 * game.numeral.raised(c)
	return pose(Vector2(game.vs.x * 0.5 + x, y), i, roll, 0.08 if c == game.selected and not game._digs(c) else 0.0)


# -------------------------------------------------------------------------- a regua

func _rail() -> Rect2:
	return Rect2(16.0, game.vs.y - TOP, game.vs.x - 32.0, TALL)


## Os valores na ordem em que aparecem na mao.
func _keys() -> Array:
	var out := []
	for c: Card in here():
		if not CONTAS.key(c) in out:
			out.append(CONTAS.key(c))
	return out


func _cell(i: int, n: int) -> Rect2:
	var r := _rail()
	var room := r.size.x - COUNT - MODE
	var wide := minf(170.0, room / maxf(n, 1))
	return Rect2(r.position.x + COUNT + (room - wide * n) * 0.5 + wide * i, r.position.y, wide, TALL)


func _under(p: Vector2) -> int:
	var keys := _keys()
	for i in keys.size():
		var r := _cell(i, keys.size())
		if p.x >= r.position.x and p.x < r.end.x:
			return keys[i]
	return -1


# --------------------------------------------------------------------------- toque

func touch(p: Vector2) -> bool:
	var r := _rail()
	if p.y < r.position.y or p.y > r.end.y + 4.0:
		return false
	if p.x > r.end.x - MODE:
		var on: bool = not game.auto
		game.set_auto(on)
		if not on:
			game._say("Arraste os valores na régua", -1, 1.8)
		return true
	_finger = p
	game.toast.visible = false
	_point(_under(p))
	return true


func _point(k: int) -> void:
	if k >= 0 and k != pointed:
		game.fx.sfx("card-flip", 1.4, -14.0)
	pointed = k
	asking = k >= 0


func move(p: Vector2) -> void:
	if pointed < 0:
		return
	_finger = p
	if game.auto:
		if _under(p) >= 0:
			_point(_under(p))
		return
	_moving = true
	if game._spell != null or not game._held.is_empty():
		return
	var other := _under(p)
	if other < 0 or other == pointed:
		return
	# As do valor arrastado, juntas, passam para o outro lado das do valor debaixo do dedo.
	var keys := _keys()
	var ahead := keys.find(other) > keys.find(pointed)
	var mine: Array = game.hand.filter(func(c: Card) -> bool: return CONTAS.key(c) == pointed)
	var rest: Array = game.hand.filter(func(c: Card) -> bool: return CONTAS.key(c) != pointed)
	var at := 0
	for i in rest.size():
		if CONTAS.key(rest[i]) == other:
			at = i + 1 if ahead else i
			break
	var next := rest.slice(0, at) + mine + rest.slice(at)
	game.hand.assign(next)
	game.ids.assign(next.map(func(c: Card) -> int: return c.id))
	game.fx.sfx("card-flip", 1.5, -15.0)


func let(_p: Vector2) -> void:
	_moving = false
	_point(-1)


func after(_delta: float) -> void:
	if pointed >= 0 and holding(pointed) == 0:
		_point(-1)
	for c: Card in game.hand:
		if game.born.has(c.id) and not game._deals.has(c) and not game._held.has(c):
			var t: float = game.born[c.id]
			_marks[c] = true
			c.param("prey", Color(Kit.CREAM, minf(1.0, t * 1.6)))
	for c: Variant in _marks.keys():
		if not is_instance_valid(c):
			_marks.erase(c)
		elif not c in game.hand or not game.born.has(c.id):
			c.param("prey", Color(0, 0, 0, 0))
			_marks.erase(c)


# ------------------------------------------------------------------------- desenho

func _draw() -> void:
	said.clear()
	_begin()
	var r := _rail()
	draw_rect(r, Kit.VOID)
	var rng := _rng(11)
	for turn in 2:
		_line(Vector2(r.position.x, r.end.y), r.end, color, 3.4, rng, 2.0)
	var keys := _keys()
	var n := keys.size()
	var ends := [r.position.x + COUNT, r.end.x - MODE]
	for x: float in ends:
		_line(Vector2(x, r.position.y + 14.0), Vector2(x, r.end.y), color, 3.0, rng, 1.5)
	# As marcas da regua, entre um valor e outro.
	for i in range(1, n):
		var x := _cell(i, n).position.x
		_line(Vector2(x, r.end.y - 20.0), Vector2(x, r.end.y), color, 2.6, rng, 1.0)
	for i in n:
		var c := _cell(i, n)
		var k: int = keys[i]
		if k == pointed:
			_fill(PackedVector2Array([c.position + Vector2(4, 6), Vector2(c.end.x - 4, c.position.y + 6), c.end - Vector2(4, 4), Vector2(c.position.x + 4, c.end.y - 4)]), Color(color, 0.34))
		if staying(k) < holding(k):  # o que muda com o descarte ganha uma moldura
			box(Rect2(c.position + Vector2(5, 8), c.size - Vector2(10, 18)), Kit.CREAM, 3.0, 1.5, k)
		var t := newest(k)
		if t > 0.0:  # a casa cheia de riscos, que se esvazia nos 4 segundos
			var x := c.position.x + 8.0
			while x < c.position.x + 8.0 + (c.size.x - 16.0) * t:
				_line(Vector2(x, c.end.y - 6.0), Vector2(x + 9.0, c.end.y - 19.0), Kit.CREAM, 3.4, rng, 1.0)
				x += 10.0
	var pit := on_table(Arena.GRAVE) + Vector2(140.0, 0)
	if buying():
		tosses(pit + Vector2(0, 14.0), 100.0)
	_drawn = _finish()
	draw_mesh(_drawn, null)
	var mid := r.get_center().y - 6.0
	write("mao", full(), Vector2(r.position.x + COUNT * 0.5, mid), 52, Kit.CREAM, self, COUNT - 14.0, 0)
	write("ordem", "Auto" if game.auto else "Manual", Vector2(r.end.x - MODE * 0.5, mid), 44, color if game.auto else Kit.CREAM, self, MODE - 14.0, 0)
	if buying():
		write("descartes", "%d/%d" % [me().discards, game.engine.config.discard_limit], pit + Vector2(0, -30.0), 46, Kit.CREAM)
	for i in n:
		_token(keys[i], _cell(i, n), mid)
	if pointed >= 0 and not _moving:  # quem arrasta esta arrumando, e nao perguntando
		var left := CONTAS.left(game.engine.state, pointed)
		var at := on_table(Arena.DECK) + Vector2(-20.0, -128.0)
		write("resta:%s" % CONTAS.label(pointed), str(left), at, 92, Kit.CREAM)
		write("", "resta" if left == 1 else "restam", at + Vector2(0, -66.0), 42, Kit.CREAM)


## Um valor e quantas ha: "5×2". Com cartas marcadas, quantas sobram, em branco.
func _token(k: int, c: Rect2, mid: float) -> void:
	var stay := staying(k)
	var less := stay < holding(k)
	var name := CONTAS.label(k)
	var many := "×%d" % stay
	var a := 56
	var b := 50 if less else 44
	var joker := k == CONTAS.JOKER
	var wide := (50.0 if joker else _width(name, a)) + _width(many, b) + 3.0
	var fit := minf(1.0, (c.size.x - 12.0) / wide)
	a = int(a * fit)
	b = int(b * fit)
	wide *= fit
	var x := c.get_center().x - wide * 0.5
	var w := 50.0 * fit if joker else _width(name, a)
	if joker:
		_jester(Vector2(x + w * 0.5, mid), 22.0 * fit)
	else:
		write("", name, Vector2(x + w * 0.5, mid), a, Color(Kit.CREAM, 0.4) if stay == 0 else Kit.CREAM, self, INF, 0)
	write("valor:%s" % name, many, Vector2(x + w + 3.0 + _width(many, b) * 0.5, mid + 4.0), b, Color.WHITE if less else color, self, INF, 0)


## O Coringa nao tem letra: um gorro de bobo, com uma ponta em pe e duas que caem.
func _jester(c: Vector2, r: float) -> void:
	for way_ in [-1.0, 1.0, 0.0]:
		var foot := Vector2(way_ * 0.32, 0.55)
		var mid := Vector2(way_ * 0.95, -1.35 if way_ != 0.0 else -0.2)
		var tip := Vector2(way_ * 1.15, 0.05 if way_ != 0.0 else -0.95)
		var last := foot
		for i in range(1, 9):
			var u := i / 8.0
			var at := foot.lerp(mid, u).lerp(mid.lerp(tip, u), u)
			draw_line(c + last * r, c + at * r, Kit.CREAM, lerpf(0.52, 0.14, u) * r, true)
			last = at
		draw_circle(c + tip * r, 0.21 * r, Kit.CREAM)
	draw_line(c + Vector2(-0.72, 0.85) * r, c + Vector2(0.72, 0.85) * r, Kit.CREAM, 0.20 * r, true)
