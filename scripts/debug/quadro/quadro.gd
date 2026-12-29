extends Plate
## O que as tres opcoes tem em comum: os fatos, sempre em dia, e a escrita com giz.

const FACTS := preload("res://scripts/debug/quadro/fatos.gd")

var game: Node3D
var facts: FACTS
var mine := {}                   ## tecla -> state()
var used := [{}, {}]             ## a ultima de cada um
var active: Array[Dictionary] = []
var hot := {}                    ## numero da carta da sua mao que serve de magia agora -> true
var said := {}                   ## o que esta escrito, para os testes
var _seen := -1
var _phase := -1
var _drawn: Array[ArrayMesh] = []


func join(main: Node3D) -> void:
	game = main
	facts = FACTS.new(main)
	setup(Rect2())
	begin()


func begin() -> void:
	pass


func _process(delta: float) -> void:
	_acc += delta
	_tick = int(_acc * 7.0)
	color = Kit.ACCENT[0]
	size = game.vs
	if game._spell == null and not game.numeral.busy:  # durante uma magia o quadro espera ela acabar
		_read()
	said.clear()  # aqui, e nao no desenho: ha quem escreva por outra folha
	step(delta)
	queue_redraw()


func step(_delta: float) -> void:
	pass


## As contas so se refazem quando algo aconteceu.
func _read(now := false) -> void:
	var e: MatchEngine = game.engine
	var mark := hash([e.events.size(), e.get_instance_id(), e.state.phase, e.state.players[0].hand.size(), e.state.pending.size()])
	if mark == _seen and not now:
		return
	_seen = mark
	for key: String in FACTS.KEYS:
		mine[key] = facts.state(key)
	used = [facts.last(0), facts.last(1)]
	active = facts.effects()
	hot.clear()
	for card in e.state.players[0].hand:
		if facts.usable(card):
			hot[card.id] = true


## A tecla da magia que esta carta e: J, Q, K ou M; vazio = nenhuma.
func key_of(c: Card) -> String:
	return "" if c == null else "M" if c.rank == 54 else ["J", "Q", "K"][c.rank - 10] if c.rank >= 10 else ""


# --------------------------------------------------------------------------- giz

func write(name: String, s: String, at: Vector2, fs: int, ink: Color, wide := INF, centered := true, edge := 0, on: CanvasItem = self) -> void:
	fs = int(fs * minf(1.0, wide / maxf(_width(s, fs), 1.0)))
	var from := at + Vector2(-_width(s, fs) * 0.5 if centered else 0.0, (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5)
	if edge > 0:
		on.draw_string_outline(Kit.FONT, from, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge, Color(Kit.VOID, ink.a))
	on.draw_string(Kit.FONT, from, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if name != "":
		said[name] = s


## Um paragrafo; devolve a altura dele. Se passar de "tall", a letra encolhe ate caber.
func para(s: String, at: Vector2, wide: float, fs: int, ink: Color, align := HORIZONTAL_ALIGNMENT_LEFT, on: CanvasItem = self, tall := INF) -> float:
	while fs > 24 and Kit.FONT.get_multiline_string_size(s, align, wide, fs).y > tall:
		fs -= 1
	on.draw_multiline_string(Kit.FONT, at + Vector2(0, Kit.FONT.get_ascent(fs)), s, align, wide, fs, -1, ink)
	return Kit.FONT.get_multiline_string_size(s, align, wide, fs).y


func flush() -> void:
	if _idx.is_empty():
		return
	_drawn.append(_finish())  # guardada: o desenho so a le no fim do quadro
	if _drawn.size() > 8:
		_drawn.pop_front()
	draw_mesh(_drawn[-1], null)


func box(r: Rect2, ink: Color, w := 3.2, j := 2.0, salt := 0) -> void:
	var rng := _rng(int(r.position.x + r.position.y) + salt)
	var c := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for i in 4:
		_line(c[i], c[(i + 1) % 4], ink, w, rng, j)


## A estrela de "da para usar agora", que respira devagar.
func star(c: Vector2, r: float, ink := Kit.CREAM) -> void:
	var k := 1.0 + 0.10 * sin(_acc * 3.0)
	_fill(Transform2D(0.12 * sin(_acc * 1.5), c) * Shapes.star(r * k, 0.34), ink)


## O sinal de cada magia: a letra, o gorro do Coringa ou os tres numeros.
func glyph(key: String, p: int, c: Vector2, r: float, ink: Color) -> void:
	if key == "M":
		for way: float in [-1.0, 1.0, 0.0]:
			var foot := Vector2(way * 0.32, 0.50)
			var mid := Vector2(way * 0.95, -1.30 if way != 0.0 else -0.2)
			var tip := Vector2(way * 1.10, 0.05 if way != 0.0 else -0.95)
			var last := foot
			for i in range(1, 9):
				var u := i / 8.0
				var at := foot.lerp(mid, u).lerp(mid.lerp(tip, u), u)
				draw_line(c + last * r * 0.85, c + at * r * 0.85, ink, lerpf(0.46, 0.14, u) * r, true)
				last = at
			draw_circle(c + tip * r * 0.85, 0.18 * r, ink)
		draw_line(c + Vector2(-0.6, 0.72) * r, c + Vector2(0.6, 0.72) * r, ink, 0.17 * r, true)
	elif key == "N":
		var v := str(facts.rules(p).numeral_value)
		write("", v + v + v, c, int(r * 1.55), ink, INF, true, 10)
	else:
		write("", key, c, int(r * 2.0), ink)
