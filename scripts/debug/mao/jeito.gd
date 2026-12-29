extends Plate
## O que as tres opcoes tem em comum: por a carta num lugar da tela, escrever com giz e guardar o que foi escrito.

const CONTAS := preload("res://scripts/debug/mao/contas.gd")
const CARD := Vector2(208.5, 298.0)  ## a carta da mao, em pixels
const HOLD := 0.30               ## o mesmo toque longo do jogo

var game: Node3D
var top := Control.new()         ## escrito por cima das cartas que o jogo levanta
var said := {}                   ## o que esta escrito agora, para comparar com as regras
var asking := false              ## o jogador quer saber o que resta no baralho
var patient := false             ## segurar uma carta da mao tambem quer dizer alguma coisa
var _show := 0.0


func join(main: Node3D) -> void:
	game = main
	setup(Rect2(Vector2.ZERO, game.vs))
	material = game._cut         # a carta arrastada passa por cima, como no painel
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(_draw_top)
	game.ui.add_child(top)
	begin()


func begin() -> void:
	pass


func _process(delta: float) -> void:
	_acc += delta
	_tick = int(_acc * 7.0)
	size = game.vs
	top.size = game.vs
	var on: bool = not game.menu.visible and not game.glossary.visible and not game._fighting and game.keywords._open == null and not game.hand.is_empty()
	_show = move_toward(_show, 1.0 if on else 0.0, delta * 7.0)
	modulate.a = _show
	queue_redraw()
	top.queue_redraw()


# ------------------------------------------------------- o que cada opcao responde

func sort_key(c: Card) -> Array:
	return [CONTAS.key(c)]


func spot(_i: int) -> Transform3D:
	return Transform3D()


func touch(_p: Vector2) -> bool:
	return false


func move(_p: Vector2) -> void:
	pass


func let(_p: Vector2) -> void:
	pass


func after(_delta: float) -> void:
	pass


func _draw_top() -> void:
	pass


## Lugar da mao mais perto do dedo.
func nearest(p: Vector2) -> int:
	var best := 0
	var gap := INF
	for i in game.hand.size():
		var off := absf(p.x - strip(i))
		if off < gap:
			gap = off
			best = i
	return best


func strip(_i: int) -> float:
	return 0.0


# ------------------------------------------------------------------------- contas

func buying() -> bool:
	return game.phase == game.Phase.DRAW and game.engine.state.phase == MatchState.Phase.DRAW


func me() -> PlayerState:
	return game.engine.state.players[0]


func leaving(c: Card) -> bool:
	return c in game.marked


func up(c: Card) -> bool:
	return leaving(c) or game.casting.lifted(c)


func here() -> Array:
	return game.hand.filter(func(c: Card) -> bool: return not game._deals.has(c))


## Quantas de cada valor ficam na mao se o descarte marcado for confirmado.
func staying(k: int) -> int:
	return here().filter(func(c: Card) -> bool: return CONTAS.key(c) == k and not leaving(c)).size()


func holding(k: int) -> int:
	return here().filter(func(c: Card) -> bool: return CONTAS.key(c) == k).size()


func full() -> String:
	return "%d/%d" % [here().size(), me().hand_limit()]


## Quanto a marca de carta nova ainda dura neste valor, de 1 a 0.
func newest(k: int) -> float:
	var t := 0.0
	for c: Card in here():
		if CONTAS.key(c) == k:
			t = maxf(t, game.born.get(c.id, 0.0) / game.NEW)
	return t


# -------------------------------------------------------------------------- lugar

## Pixels da tela -> lugar no suporte da mao. "i" separa as cartas em profundidade.
func pose(px: Vector2, i: float, roll := 0.0, near := 0.0) -> Transform3D:
	var u: float = Rig.HALF * game.HAND_DEPTH / 540.0
	var z: float = -game.HAND_DEPTH + i * 0.012 * Rig.FAR + near
	var k: float = -z / game.HAND_DEPTH
	return Transform3D(Basis(Vector3.BACK, roll), Vector3((px.x - game.vs.x * 0.5) * u * k, (game.vs.y * 0.5 - px.y) * u * k, z))


## Um ponto da carta, de 0 a 1 a partir do canto de cima, onde ele aparece agora.
func on_card(c: Card, at: Vector2) -> Vector2:
	return game.rig.unproject_position(c.global_transform * Vector3(at.x - 0.5, (0.5 - at.y) * Card.H, 0))


## Onde a mesa da camera mostra este lugar.
func on_table(at: Vector3) -> Vector2:
	return game.rig.unproject_position(at)


func over_deck(p: Vector2) -> bool:
	var off := (p - on_table(Arena.DECK)).abs()
	return off.x < 120.0 and off.y < 130.0


# --------------------------------------------------------------------------- giz

func write(name: String, s: String, mid: Vector2, fs: int, ink: Color, on: CanvasItem = self, wide := INF, edge := 14) -> void:
	fs = int(fs * minf(1.0, wide / maxf(_width(s, fs), 1.0)))
	var at := mid + Vector2(-_width(s, fs) * 0.5, (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5)
	if edge > 0:
		on.draw_string_outline(Kit.FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge, Color(Kit.VOID, ink.a))
	on.draw_string(Kit.FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if name != "" and _show > 0.99:
		said[name] = s


## Roda de giz, igual a do ritmo do combate.
func loop(c: Vector2, r: float, ink: Color, w := 3.4) -> void:
	var rng := _rng(int(c.x + r))
	for turn in 2:
		var line := PackedVector2Array()
		for i in 25:
			line.append(c + Vector2.from_angle(TAU * i / 24.0 + turn * 2.1) * (r + rng.randf_range(-1.6, 1.6)))
		_stroke(line, ink, w)


func box(r: Rect2, ink: Color, w := 3.0, j := 1.5, salt := 0) -> void:
	var rng := _rng(int(r.position.x) + salt)
	var c := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for i in 4:
		_line(c[i], c[(i + 1) % 4], ink, w, rng, j)


## Os descartes do turno, uma cartinha por descarte permitido: riscada = ja feito, cheia = marcada agora, vazia = ainda pode.
func tosses(mid: Vector2, wide: float) -> void:
	var limit: int = game.engine.config.discard_limit
	var done: int = me().discards
	var now: int = game.marked.size()
	var row := mini(limit, 4)
	var step := wide / row
	var one := Vector2(step - 7.0, (step - 7.0) * 1.35)
	for i in limit:
		var at := mid + Vector2((i % row - (row - 1) * 0.5) * step, floorf(i / float(row)) * (one.y + 7.0))
		var r := Rect2(at - one * 0.5, one)
		var used := i < done
		var ink := Color(color, 0.55) if used else Kit.CREAM if i < done + now else color
		if i >= done and i < done + now:
			_fill(PackedVector2Array([r.position, r.position + Vector2(one.x, 0), r.end, r.position + Vector2(0, one.y)]), Kit.CREAM)
		box(r, ink, 2.6, 0.8, i)
		if used:
			var rng := _rng(i * 5)
			_line(r.position - Vector2(3, 3), r.end + Vector2(3, 3), Kit.CREAM, 3.0, rng, 1.0)
	if _show > 0.99:
		said["feitos"] = done
		said["marcadas"] = now
		said["limite"] = limit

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
