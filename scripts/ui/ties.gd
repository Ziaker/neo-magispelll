class_name Ties
extends Plate
## A sua mao: a ordem das cartas, o lugar de cada uma no leque e o que o giz escreve em volta (Lacos, escolhido entre seis).
##
## Um traco amarra as cartas iguais e diz quantas sao; carta sozinha nao leva nada. Segurar uma carta: o laco dela diz quantas
## iguais ainda estao no baralho. Dali, para o lado ela muda de lugar, e para cima e jogada. A marcada para o descarte desce, e
## o laco conta so as que ficam. A nova tem o contorno claro. As contas sao as do original (src/app/lib/handQol.ts).

const ACE := 800                 ## o valor de cada carta e tambem a ordem dela: 2 a 10, As cru, J, Q, K e Coringa
const JACK := 900
const JOKER := 1000
const NEW := 3.0                 ## segundos da marca na carta nova
const HOLD := 0.30               ## o mesmo toque longo das palavras-chave
const ZONE := 392.0              ## a mao, do pe da tela para cima
const WIDE := 208.5              ## a carta da mao, em pixels
const RISE := 17.0               ## quanto o traco passa por cima das cartas

var game: Node3D
var ids: Array[int] = []         ## a ordem do jogador: quem chega entra no fim
var born := {}                   ## carta nova -> segundos que a marca ainda dura
var asked: Card                  ## a carta sobre a qual o jogador pergunta
var grabbed: Card                ## a que o dedo esta mudando de lugar
var said := {}                   ## o que esta escrito agora, para os testes compararem com as regras
var plain := false               ## nos roteiros antigos a mao fica na ordem de chegada, sem o botao de arrumar
var top := Control.new()         ## escrito por cima da carta que o jogo levanta
var _pressing := false
var _mine := false               ## este toque e daqui, e nao do jogo
var _finger := Vector2.ZERO
var _down := 0.0                 ## ha quanto tempo o dedo esta parado
var _was: Card                   ## a que o jogo tinha no dedo quando o toque virou longo
var _known := {}                 ## as que estao na mao -> o valor copiado
var _placed := {}                ## as suas que foram para o campo: se voltarem, nao sao novas
var _whose: MatchEngine
var _show := 0.0
var _row: Array = []
var _made := -1
var _x: Array[float] = []        ## centro de cada carta, a partir do meio da tela
var _outlined := {}
var _drawn: ArrayMesh            ## guardada: o desenho so a le no fim do quadro


func join(main: Node3D) -> Ties:
	game = main
	setup(Rect2())
	material = game._cut  # a carta arrastada passa por cima, como no painel
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(_draw_top)
	return self


func _process(delta: float) -> void:
	_acc += delta
	_tick = int(_acc * 7.0)
	color = Kit.ACCENT[0]
	size = game.vs
	top.size = game.vs
	var on: bool = not game.reading() and not game._fighting and game.keywords._open == null and not game.hand.is_empty()
	_show = move_toward(_show, 1.0 if on else 0.0, delta * 7.0)
	modulate.a = _show
	queue_redraw()
	top.queue_redraw()
	_free_sealed()


# -------------------------------------------------------------------------- contas

## Quanto a carta vale agora: o As que copiou um 8 conta com os 8.
static func key(c: Card) -> int:
	if c.rank == 54:
		return JOKER
	if c.rank >= 10:
		return JACK + c.rank - 10
	if c.rank == 0:
		return c.copied if c.copied > 0 else ACE
	return c.rank + 1


## Quantas deste valor ainda estao no baralho. So nele: nem Cemiterio, nem campo, nem a mao do oponente.
static func left(state: MatchState, k: int) -> int:
	var rank: int = {ACE: CardData.ACE, JACK: CardData.JACK, JACK + 1: CardData.QUEEN, JACK + 2: CardData.KING, JOKER: CardData.JOKER}.get(k, k)
	return state.deck.filter(func(card: CardData) -> bool: return card.rank == rank).size()


func holding(k: int) -> int:
	return game.hand.filter(func(c: Card) -> bool: return key(c) == k and not game._deals.has(c)).size()


## E quantas ficam se o descarte marcado for confirmado.
func staying(k: int) -> int:
	return game.hand.filter(func(c: Card) -> bool: return key(c) == k and not game._deals.has(c) and not c in game.marked).size()


func _remains(k: int) -> String:
	var n := left(game.engine.state, k)
	return Lang.say("resta %d no baralho" if n == 1 else "restam %d no baralho") % n


# --------------------------------------------------------------------------- ordem

## Antes de o jogo mover as cartas, a cada quadro.
func step(delta: float) -> void:
	_meet(delta)
	order()


## So a carta comprada, criada ou alterada e nova. A primeira mao da partida nao conta, nem a que volta do campo.
func _meet(delta: float) -> void:
	if game.engine != _whose and not game.hand.is_empty():
		_whose = game.engine
		_known.clear()
		_placed.clear()
		born.clear()
		ids.clear()
		for c: Card in game.hand:
			_known[c.id] = c.copied
	var here := {}
	for c: Card in game.hand:
		here[c.id] = true
		if not _known.has(c.id) or _known[c.id] != c.copied:
			if _known.has(c.id) or not _placed.has(c.id):
				born[c.id] = NEW
			_known[c.id] = c.copied
		elif born.has(c.id) and not game._deals.has(c) and not game._held.has(c):  # o tempo so corre com ela ja na mao
			born[c.id] -= delta
			if born[c.id] <= 0.0:
				born.erase(c.id)
	var me: PlayerState = game.engine.state.players[0]
	var lying := {}
	for slot: FieldSlot in me.field:
		for card: CardData in slot.cards():
			lying[card.id] = true
	if me.monster != null:
		lying[me.monster.id] = true
	_placed.merge(lying)
	for id: int in _placed.keys():
		if not lying.has(id) and me.find_in_hand(id) == null:
			_placed.erase(id)
	for id: int in _known.keys():
		if not here.has(id):
			_known.erase(id)
			born.erase(id)


## No meio de um efeito ninguem muda de lugar.
func order() -> void:
	var here: Array = game.hand.map(func(c: Card) -> int: return c.id)
	ids.assign(ids.filter(func(id: int) -> bool: return id in here))
	for id: int in here:
		if not id in ids:
			ids.append(id)
	if plain or game._spell != null or game.numeral.busy or not game._held.is_empty() or not game._raised.is_empty():
		return
	var rank := {}
	for c: Card in game.hand:
		rank[c] = [key(c) if game.auto_sort else 0, ids.find(c.id)]
	game.hand.sort_custom(func(a: Card, b: Card) -> bool: return rank[a] < rank[b])


## As cartas ja se abrem arrumadas diante de voce: a ordem na abertura e a mesma da mao.
func order_deal() -> void:
	order()
	var coming: Array = game.hand.filter(func(c: Card) -> bool: return game._deals.has(c) and not game._deals[c].quick and game._deals[c].t0 == game._time)
	var steps := coming.map(func(c: Card) -> Dictionary: return game._deals[c])
	steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.o < b.o)
	for i in coming.size():
		game._deals[coming[i]] = steps[i]


func set_auto(on: bool) -> void:
	if game.auto_sort != on:
		game.auto_sort = on
		game._save()
	order()


## O jogador muda uma carta de lugar: dali em diante a ordem e a dele, a partir do que esta na tela.
func _move_card(c: Card, to: int) -> void:
	game.hand.erase(c)
	game.hand.insert(to, c)
	ids.assign(game.hand.map(func(v: Card) -> int: return v.id))
	set_auto(false)


# --------------------------------------------------------------------------- lugar

func _gap() -> float:
	return minf(118.7, 787.5 / maxf(game.hand.size() - 1, 1))


func _parts(i: int) -> bool:
	return key(game.hand[i]) != key(game.hand[i - 1])


## Entre um grupo e outro ha um respiro, sem apertar ninguem.
func _lay() -> void:
	if _made == Engine.get_process_frames() and _row == game.hand:
		return
	_made = Engine.get_process_frames()
	_row = game.hand.duplicate()
	_x.clear()
	var n: int = game.hand.size()
	var groups := 0
	for i in range(1, n):
		groups += int(_parts(i))
	var room := minf(26.0, (826.0 - _gap() * (n - 1)) / maxf(groups, 1)) if game.auto_sort and not plain else 0.0
	var x := -(_gap() * (n - 1) + room * groups) * 0.5
	for i in n:
		if i > 0:
			x += _gap() + (room if _parts(i) else 0.0)
		_x.append(x)


func spot(i: int) -> Transform3D:
	_lay()
	var c: Card = game.hand[i]
	var x := _x[i]
	var y: float = game.vs.y - 172.0 + x * x * 0.00016
	var roll := -x * 0.00024
	var near := 0.0
	if c in game.marked:
		y += 58.0
	elif c == game.selected and game._digs(c):
		y -= 34.0
	elif c == game.selected:
		y -= 58.0
		roll = 0.0
		near = 0.10
	elif asked != null and key(c) == key(asked):
		y -= 16.0
	y -= 40.0 * game.numeral.raised(c)
	return _pose(Vector2(game.vs.x * 0.5 + x, y), i, roll, near)


## Pixels da tela -> lugar no suporte da mao. "i" separa as cartas em profundidade.
func _pose(px: Vector2, i: float, roll := 0.0, near := 0.0) -> Transform3D:
	var u: float = Rig.HALF * game.HAND_DEPTH / 540.0
	var z: float = -game.HAND_DEPTH + i * 0.012 * Rig.FAR + near
	var k: float = -z / game.HAND_DEPTH
	return Transform3D(Basis(Vector3.BACK, roll), Vector3((px.x - game.vs.x * 0.5) * u * k, (game.vs.y * 0.5 - px.y) * u * k, z))


## Um ponto da carta, de 0 a 1 a partir do canto de cima, onde ele aparece agora.
func on_card(c: Card, at: Vector2) -> Vector2:
	return game.rig.unproject_position(c.global_transform * Vector3(at.x - 0.5, (0.5 - at.y) * Card.H, 0))


# --------------------------------------------------------------------------- toque

func _still() -> bool:
	return game.drag_pos.distance_to(game.press_pos) <= 24.0


func wheel() -> Vector2:
	return Vector2(game.vs.x - 68.0, game.vs.y - game.PANEL - 128.0 - 78.0 * game.pacer.modulate.a)  # acima das palavras do ritmo


func wheel_on() -> bool:
	return not game.auto_sort and not plain


## Verdadeiro quando o toque era na roda de arrumar.
func touch(p: Vector2) -> bool:
	if wheel_on() and p.distance_to(wheel()) < 78.0 and _show > 0.5 and not game.numeral.busy and not game._spell is Voice:
		_mine = true
		set_auto(true)
		game.fx.sfx("card-flip", 1.2, -10.0)
		return true
	_pressing = true
	return false


func pressed_all() -> void:
	_pressing = false


## Segurar uma carta tem uso: a marca do descarte espera o dedo sair, como ja era nas cartas com selo.
func waits(c: Card) -> bool:
	if _pressing:
		game.keywords.later = game._mark.bind(c)
	return _pressing


## Enquanto a carta muda de lugar, o dedo e daqui.
func takes(e: InputEvent) -> bool:
	if not _mine:
		return false
	if e is InputEventMouseMotion:
		_finger = e.position
		game.drag_pos = e.position
		return true
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_mine = false
		_drop()
		return true
	return false


## Depois de o jogo mover as cartas, a cada quadro.
func after(delta: float) -> void:
	_carry(delta)
	_ask(delta)
	if game._spell != null:  # durante uma magia o contorno e a marca do alvo dela
		return
	for c: Card in game.hand:
		if born.has(c.id) and not game._deals.has(c) and not game._held.has(c):
			_outlined[c] = true
			c.param("prey", Color(Kit.CREAM, minf(1.0, born[c.id] * 1.6)))
	for c: Variant in _outlined.keys():
		if not is_instance_valid(c):
			_outlined.erase(c)
		elif not c in game.hand or not born.has(c.id):
			c.param("prey", Color(0, 0, 0, 0))
			_outlined.erase(c)


## O toque longo numa carta sem selo. Nas que tem selo o jogo abre a explicacao, e o que resta aparece junto dela.
func _ask(delta: float) -> void:
	if asked != null and (not is_instance_valid(asked) or not asked in game.hand or game._spell != null):
		asked = null
		_down = 0.0
	if asked == null:
		_down = _down + delta if game.pointer_down and _still() else 0.0
		if _down < HOLD or grabbed != null or not game.keywords._free():
			return
		var c: Card = game._hand_at(game.press_pos)
		if c == null or game.keywords.has(c):
			return
		asked = c
		_was = game.dragging
		game.keywords.later = Callable()
		game.dragging = null
		game.selected = null
		game._set_model(null)
		game._drop_tail()
		game.arena.clear_marks()
		c.forget()
		game.fx.sfx("card-flip", 1.3, -11.0)
		return
	var off: Vector2 = game.drag_pos - game.press_pos
	var c := asked
	if not game.pointer_down:
		asked = null
	elif _still():
		return
	elif game.drag_pos.y < game.vs.y - ZONE:
		if _was == c:
			asked = null
			game.dragging = c
	elif absf(off.x) > maxf(30.0, absf(off.y)):  # subindo, ela ainda pode ser jogada
		asked = null
		_grab(c)


## Dali em diante o dedo so arruma: nada e jogado.
func _grab(c: Card) -> void:
	game.dragging = null
	game.pointer_down = false
	_mine = true
	_finger = game.drag_pos
	grabbed = c
	game._held[c] = true
	game.fx.sfx("card-flip", 1.25, -11.0)


func _carry(delta: float) -> void:
	if grabbed == null:
		return
	if not is_instance_valid(grabbed) or not grabbed in game.hand or game._spell != null:
		_drop()
		return
	_lay()
	var to := 0
	for i in _x.size():
		if absf(_finger.x - _strip(i)) < absf(_finger.x - _strip(to)):
			to = i
	if to != game.hand.find(grabbed):
		_move_card(grabbed, to)
	var at := Vector2(_finger.x, clampf(_finger.y - 40.0, game.vs.y - 250.0, game.vs.y - 120.0))
	var goal := _pose(at, game.hand.size(), 0.0, 0.10 * Rig.FAR)
	var w := 1.0 - exp(-delta * 26.0)
	grabbed.position = grabbed.position.lerp(goal.origin, w)
	grabbed.quaternion = grabbed.quaternion.slerp(Quaternion.IDENTITY, w)
	grabbed.scale = grabbed.scale.lerp(Vector3.ONE * game.HAND_SCALE, w)


## Meio da parte da carta que a vizinha nao tapa.
func _strip(i: int) -> float:
	return game.vs.x * 0.5 + _x[i] - WIDE * 0.5 + _gap() * 0.5


## O dedo saiu sem avisar: a partida parou.
func let_go() -> void:
	_mine = false
	_drop()


func _drop() -> void:
	if grabbed != null:
		game._held.erase(grabbed)
	grabbed = null


## Com a explicacao de um selo aberta, levar o dedo para o lado a fecha, e a carta muda de lugar.
func _free_sealed() -> void:
	var shown: Card = game.keywords._open
	if shown == null or not shown in game.hand or not game.pointer_down or game.keywords._busy or absf(game.drag_pos.x - game.press_pos.x) <= 60.0:
		return
	game.pointer_down = false
	_mine = true
	while game.keywords._open != null:
		await get_tree().process_frame
	if _mine and shown in game.hand:
		_grab(shown)


# ------------------------------------------------------------------------- desenho

func _draw() -> void:
	said.clear()
	_lay()
	_begin()
	var pit: Vector2 = game.rig.unproject_position(Arena.GRAVE) + Vector2(140.0, 0)
	var me: PlayerState = game.engine.state.players[0]
	var buying: bool = game.phase == game.Phase.DRAW and game.engine.state.phase == MatchState.Phase.DRAW
	if wheel_on():
		draw_circle(wheel(), 58.0, Kit.VOID)
		_loop(wheel(), 55.0)
		for i in 3:  # cartas que crescem: por em ordem
			var tall := 20.0 + 14.0 * i
			_box(Rect2(wheel() + Vector2(-31.0 + i * 22.0, 24.0 - tall), Vector2(16.0, tall)), Kit.CREAM, 3.0, i)
	if buying:
		_tosses(pit + Vector2(0, 14.0), me.discards)
	var ties := _ties()
	_strokes(ties)
	if not _idx.is_empty():
		_drawn = _finish()
		draw_mesh(_drawn, null)
	if wheel_on():
		_write(self, "", Lang.say("Arrumar"), wheel() + Vector2(0, 80.0), 36, Kit.CREAM, 110.0)
	if buying:
		_write(self, "descartes", "%d/%d" % [me.discards, game.engine.config.discard_limit], pit + Vector2(0, -30.0), 46, Kit.CREAM)
	var seen := {}
	for t: Dictionary in ties:
		if seen.has(t.key) or t.key == _asking():
			continue
		seen[t.key] = true
		var stay := staying(t.key)
		var less := stay < holding(t.key)
		if stay > 1 or less:
			_write(self, "valor:%d" % t.key, "×%d" % stay, t.mid + Vector2(0, -8.0), 50, Color.WHITE if less else Kit.CREAM)
	if asked != null:
		var row: Array = game.hand.filter(func(c: Card) -> bool: return key(c) == _asking())
		var x := 0.0
		for c: Card in row:
			x += on_card(c, Vector2(0.3, 0)).x / row.size()
		var s := _remains(_asking())
		var half := _width(s, 52) * 0.5 + 20.0
		_write(self, "resta:%d" % _asking(), s, Vector2(clampf(x, half, game.vs.x - half), game.vs.y - 377.0), 52, Kit.CREAM)


func _asking() -> int:
	return key(asked) if asked != null and is_instance_valid(asked) else -1


## Os lacos de agora. As que estao no ar, no dedo ou saindo ficam de fora, e as da Magia Numeral ja tem a borda delas.
func _ties() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var run: Array[Card] = []
	for i in game.hand.size() + 1:
		var c: Card = game.hand[i] if i < game.hand.size() else null
		if c != null and (c in game.marked or c == game.selected or c == game.dragging or game._held.has(c) or game._deals.has(c) or c in game.numeral.nines):
			continue
		if not run.is_empty() and (c == null or key(c) != key(run[0])):
			var last: Card = run[-1]
			var covered: bool = game.hand.find(last) < game.hand.size() - 1
			var a := on_card(run[0], Vector2(0.03, 0.0)) + Vector2(0, -RISE)
			var b := on_card(last, Vector2(minf(1.0, (_gap() + 14.0) / WIDE) if covered else 0.97, 0.0)) + Vector2(0, -RISE)
			out.append({"key": key(run[0]), "a": a, "b": b, "mid": (a + b) * 0.5, "many": run.size()})
			run = []
		if c != null:
			run.append(c)
	return out


func _strokes(ties: Array[Dictionary]) -> void:
	var seen := {}
	for t: Dictionary in ties:
		var again := seen.has(t.key)  # na ordem do jogador as iguais podem estar separadas: o numero vai so no primeiro laco
		seen[t.key] = true
		if t.many < 2 or t.key == _asking():
			continue
		var rng := _rng(t.key)
		var ink := Color.WHITE if staying(t.key) < holding(t.key) else color
		var side: Vector2 = (t.b - t.a).normalized() * 34.0
		var mid: Vector2 = t.mid + Vector2(0, -5.0)
		_line(t.a + Vector2(0, 13), t.a, ink, 3.6, rng, 1.0)
		_line(t.b + Vector2(0, 13), t.b, ink, 3.6, rng, 1.0)
		if again:
			_line(t.a, t.b, ink, 3.6, rng, 1.2)
		elif t.a.distance_to(t.b) > 68.0:
			_line(t.a, mid - side, ink, 3.6, rng, 1.2)
			_line(mid + side, t.b, ink, 3.6, rng, 1.2)


func _draw_top() -> void:
	var shown: Card = game.keywords._open
	if shown != null and shown in game.hand and not game.keywords._busy:
		var s := _remains(key(shown))
		_write(top, "resta:%d" % key(shown), s.left(1).to_upper() + s.substr(1), Vector2(330.0 + (game.vs.x - 1080.0) * 0.5, 1330.0 + (game.vs.y - 1920.0) * 0.5), 50, Kit.CREAM)


func _write(on: CanvasItem, name: String, s: String, mid: Vector2, fs: int, ink: Color, wide := INF) -> void:
	fs = int(fs * minf(1.0, wide / maxf(_width(s, fs), 1.0)))
	var at := mid + Vector2(-_width(s, fs) * 0.5, (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5)
	on.draw_string_outline(Kit.FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(Kit.VOID, ink.a))
	on.draw_string(Kit.FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if name != "":
		said[name] = s


func _loop(c: Vector2, r: float) -> void:
	var rng := _rng(int(r))
	for turn in 2:
		var line := PackedVector2Array()
		for i in 25:
			line.append(c + Vector2.from_angle(TAU * i / 24.0 + turn * 2.1) * (r + rng.randf_range(-1.6, 1.6)))
		_stroke(line, color, 3.4)


func _box(r: Rect2, ink: Color, w: float, salt: int) -> void:
	var rng := _rng(int(r.position.x) + salt)
	var c := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for i in 4:
		_line(c[i], c[(i + 1) % 4], ink, w, rng, 0.8)


## Os descartes do turno, uma cartinha para cada um: riscada = ja feito, cheia = marcada agora, vazia = ainda pode.
func _tosses(mid: Vector2, done: int) -> void:
	var limit: int = game.engine.config.discard_limit
	var now: int = game.marked.size()
	var one := Vector2(18.0, 24.3)
	for i in limit:
		var at := mid + Vector2((i % 4 - 1.5) * 25.0, i / 4 * 31.3)
		var r := Rect2(at - one * 0.5, one)
		var full := i >= done and i < done + now
		if full:
			_fill(PackedVector2Array([r.position, r.position + Vector2(one.x, 0), r.end, r.position + Vector2(0, one.y)]), Kit.CREAM)
		_box(r, Color(color, 0.55) if i < done else Kit.CREAM if full else color, 2.6, i)
		if i < done:
			_line(r.position - Vector2(3, 3), r.end + Vector2(3, 3), Kit.CREAM, 3.0, _rng(i * 5), 1.0)
	said["feitos"] = done
	said["marcadas"] = now
	said["limite"] = limit
