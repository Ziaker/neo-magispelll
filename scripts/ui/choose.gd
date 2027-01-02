class_name Choose
extends CanvasLayer
## A tela de escolha de personagem, entre o titulo e a de efeitos (Gear): cada personagem e uma carta na mao. A primeira lancada
## e voce, a segunda e o oponente, e quem cai na mesa se levanta da carta. Para o oponente, a mao ganha o "?" do aleatorio nas duas
## pontas; o sorteado so aparece quando a partida comeca (main.draw_lots). A mao corre com o dedo e aguenta qualquer quantidade de
## personagens. Abre com a ultima escolha, e Voltar a desfaz. O livrinho no canto de cada carta abre a ficha dela (profiles.gd).

signal done

const Quadros := preload("res://scripts/ui/quadros.gd")
const CELL := Vector2i(288, 412)
const HOMES := [Vector3(-1.05, 0.02, 2.05), Vector3(1.05, 0.02, -1.75)]  ## a sua casa e a dele, na diagonal
const SIZE := 1.30
const WIDE := 300.0              ## largura das cartas na mao
const STEP := 312.0              ## de uma carta a outra: a cortada na beirada diz que ha mais
const EDGE := 178.0              ## o centro da primeira, com a mao toda para um lado
const HAND_TOP := 1440.0         ## daqui para baixo o arraste leva a mao
const DEEP := 2.9
const TALL := [275.0, 270.0]     ## altura de quem se levanta, na sua casa e na dele
const TAP := 40.0
const BOOK := Vector2(84, 74)     ## o livrinho no canto da carta
const NEAR := 0.96               ## a camera chega um pouco mais perto da mesa
const DOWN := -70.0              ## e a mesa sobe um pouco

static var _sheet: ImageTexture  ## as faces das cartas, desenhadas uma vez por idioma
static var _said := -1           ## o idioma dos nomes nelas

var game: Node3D
var total := Kit.HEROES.size()
var draw := total                ## o "?" do fim; o do comeco e o seguinte
var cards: Array[Card] = []      ## uma por personagem, na ordem de Kit.HEROES, e os dois "?"
var figures := {}                ## quem -> Figure
var hand: Array[int] = []
var you := -1                    ## as cartas escolhidas
var foe := -1
var ask := {}
var labels := []
var homes: Array[MeshInstance3D] = []
var near: Array[Label3D] = []
var b_go: Plate
var b_back: Plate
var _books := Control.new()
var _shelf: Array[Book] = []     ## um livrinho para cada lugar da mao
var _weaving := -1               ## a tarefa que monta as faces
var _page := Control.new()       ## a tela de 1080 x 1920 dentro da de verdade
var _hold := Control.new()       ## segura todo toque
var _stage := Node3D.new()       ## tudo o que e so desta tela, em cima da mesa
var _away := []    ## o que da partida se escondeu
var _time := 0.0
var _busy := true
var _gone := false
var _sink := 0.0                 ## 1 = a mao desceu
var _at := 0.0                   ## quanto a mao ja correu, em cartas
var _goal := 0.0                 ## e onde ela vai parar
var _grab := -1.0                ## onde estava quando o dedo pegou; negativo = solta
var _speed := 0.0
var _pulled := 0.0
var _down := Vector2.INF         ## onde o dedo encostou


## O livrinho de uma carta. Node2D e nao Control, que andaria de pixel em pixel com o balanco dela.
class Book extends Node2D:
	var slot := -1
	var beat := -1
	var ink := Kit.CREAM

	func show_on(card: int, now: int, tone: Color) -> void:
		visible = true
		if card == slot and now == beat and tone == ink:
			return
		slot = card
		beat = now
		ink = tone
		queue_redraw()

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = beat + slot * 5
		HelpArt.frame(self, Rect2(Vector2.ZERO, BOOK), ink, 4.0, rng, true, 2.0)
		Settings.chalk_sign(self, "livro", BOOK * 0.5, 27.0, Kit.CREAM, beat + slot)


func setup(main: Node3D) -> Choose:
	game = main
	layer = 2
	return self


func who(slot: int) -> int:
	return Figure.DRAW if slot >= draw else slot


func _ready() -> void:
	game.ui.visible = false
	game.stand.visible = false
	game.tabletop.bare = true
	game.pointer_down = false
	_hold.gui_input.connect(_touch)
	add_child(_hold)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_books.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_books)
	game.add_child(_stage)
	for c: Card in get_tree().get_nodes_in_group("cards"):
		_away.append(c)
	_away.append_array(game.arena.get_children().slice(2))   # o baralho, o Cemiterio e as Zonas Monstro
	_away = _away.filter(func(n: Node3D) -> bool: return n.visible)
	for n in _away:
		n.visible = false
	game.arena._mat.set_shader_parameter("slot_half", Vector2(-9, -9))
	for h: Vector3 in HOMES:
		homes.append(_tray(h))
	for i in range(Figure.DRAW, total):
		figures[i] = Figure.new()
		_stage.add_child(figures[i])
		figures[i].setup(game.rig, i)
	for t: String in ["Quem é você?", "Contra quem?"]:
		var c := Title.Chalk.new().make(Lang.say(t), 128, Kit.CREAM)
		c.position = Vector2(540.0 - c.wide() * 0.5, 320)
		_page.add_child(c)
		ask[t] = c
	labels = [_word("Oponente", Vector2(250, 420), 72), _word("", Vector2(250, 512), 100)]
	near = [_laid("Você", Vector3(1.05, 0.04, 1.4), 0.85), _laid("", Vector3(1.05, 0.04, 2.5), 1.0)]
	for l in near:
		l.visible = false
	for l: Control in labels:
		l.modulate.a = 0.0
	b_go = _plate("Jogar", Rect2(140, 1500, 800, 170), 96)
	b_back = _plate("Voltar", Rect2(24, 1358, 230, 88), 48)
	for b: Plate in [b_go, b_back]:
		b.modulate.a = 0.0
	for side in 2:
		_tint(side, Figure.DRAW)
	get_viewport().size_changed.connect(_place)
	_place()
	game.rig.move(_view(), 0.45)
	_open()




func _place() -> void:
	var vs := get_viewport().get_visible_rect().size
	_hold.size = vs
	_page.position = (vs - Vector2(1080, 1920)) * 0.5
	game.rig.move(_view(), 0.0)


func _view() -> Transform3D:
	var seat: Transform3D = game._view_xf()
	return Transform3D(seat.basis, seat.origin * NEAR + seat.basis * Vector3(0, DOWN / 540.0 * Rig.HALF * 7.0, 0))


func _open() -> void:
	if _sheet == null or _said != Lang.now():
		_said = Lang.now()
		_sheet = await _faces()
	for i in total + 2:
		var c := Card.new().setup(4, 0, 0)      # cai na mesa com a forca de um 5: sem onda
		c.revealed = true
		c._face = Vector2(who(i) if who(i) >= 0 else total, 0)
		c._mats[0].set_shader_parameter("atlas", _sheet)
		c._mats[0].set_shader_parameter("GRID", Vector2(total + 1, 1))
		c.conceal(false)
		c.param("ink", _ink(who(i)))
		c.front = Throws.OVER_ALL
		_stage.add_child(c)
		cards.append(c)
		c.visible = false
	if not game.has_chosen:
		for i in total:
			_deal(i)
			if i < 5:
				game.fx.sfx("card-deal", 1.0, -3.0)
				await game.fx.wait(0.09)
		_question("Quem é você?")
		_await(0)
		await game.fx.wait(0.7)
	else:
		_sink = 1.0
		var before := [game.me, draw if game.lots else game.foe]
		for i: int in [draw + 1] + range(total + 1):
			if not i in before:
				_deal(i)
		you = before[0]
		foe = before[1]
		for side in 2:
			var c := cards[before[side]]
			c.visible = true
			c.spot = _slot(side).origin
			c.global_transform = _slot(side)
			c.lie_down(c.spot.y)
			_tint(side, who(before[side]))
			_stand(side, before[side])
		_fade(b_go, 1.0)
		_fade(b_back, 1.0)
		await game.fx.wait(0.6)
	_busy = false


func _deal(i: int) -> void:
	hand.append(i)
	_order()
	cards[i].global_transform = game.rig.goal * _in_hand(hand.find(i), 1.0)
	cards[i].visible = true


## Os personagens na ordem deles, com um "?" em cada ponta.
func _order() -> void:
	hand.sort_custom(func(a: int, b: int) -> bool: return (-1 if a > draw else a) < (-1 if b > draw else b))


## Os desenhos e o "?" viram faces de carta, lado a lado numa folha so deles.
func _faces() -> ImageTexture:
	var rooms: Array[SubViewport] = []
	for i in total + 1:
		var them := i if i < total else Figure.DRAW
		var room := SubViewport.new()
		room.own_world_3d = true
		room.size = CELL
		room.msaa_3d = Viewport.MSAA_4X
		room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(room)
		rooms.append(room)
		var eye := Rig.new()
		room.add_child(eye)
		eye.widen(1080.0)
		eye.move(Transform3D(), 0.0)
		eye.make_current()
		var f := Figure.new()
		room.add_child(f)
		f.setup(eye, them)
		f.white = true
		f.place(Vector2(540, 850), 640.0 if them != 0 else 700.0)
		f.reveal(1.25)
		var ink := Control.new()
		ink.scale = Vector2.ONE * CELL.x / 360.0      # o desenho da carta e feito em 360 x 514
		ink.draw.connect(_print.bind(ink, _name(them), i))
		room.add_child(ink)
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	for room in rooms:
		room.render_target_update_mode = SubViewport.UPDATE_DISABLED
		room.process_mode = Node.PROCESS_MODE_DISABLED
	var shots: Array[Image] = []
	for room in rooms:       # uma por quadro: ler da placa de video prende o jogo
		shots.append(room.get_texture().get_image())
		room.queue_free()
		await get_tree().process_frame
	var sheet := Image.create(CELL.x * (total + 1), CELL.y, false, Image.FORMAT_RG8)
	_weaving = WorkerThreadPool.add_task(_weave.bind(shots, sheet), true)
	while not WorkerThreadPool.is_task_completed(_weaving):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(_weaving)
	_weaving = -1
	return ImageTexture.create_from_image(sheet)


## Em segundo plano: o traco vai em R e a ordem em que ele e feito em G, como na folha do jogo.
static func _weave(shots: Array[Image], sheet: Image) -> void:
	var order := PackedByteArray()
	order.resize(CELL.x * CELL.y * 2)
	for p in CELL.x * CELL.y:
		order[p * 2 + 1] = p / CELL.x * 255 / CELL.y
	for i in shots.size():
		shots[i].convert(Image.FORMAT_L8)
		var from := shots[i].get_data()
		var to := order.duplicate()
		for p in from.size():
			to[p * 2] = from[p]
		sheet.blit_rect(Image.create_from_data(CELL.x, CELL.y, false, Image.FORMAT_RG8, to), Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
	sheet.generate_mipmaps()


func _exit_tree() -> void:
	if _weaving >= 0:
		WorkerThreadPool.wait_for_task_completion(_weaving)
		_weaving = -1


## A moldura de giz e o nome.
func _print(ink: Control, said: String, salt: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var corners: Array[Vector2] = [Vector2(12, 12), Vector2(348, 12), Vector2(348, 502), Vector2(12, 502)]
	for again in 2:
		var line := PackedVector2Array()
		for e in 4:
			for k in 8:
				line.append(corners[e].lerp(corners[(e + 1) % 4], k / 8.0) + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)))
		line.append(line[0])
		ink.draw_polyline(line, Color.WHITE, 5.0, true)
	var fs := floori(62.0 * minf(1.0, 312.0 / Title.HAND.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x))
	var w := Title.HAND.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ink.draw_string(Title.HAND, Vector2(180.0 - w * 0.5, 462), said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


# ---------------------------------------------------------------------- pecas

func _name(them: int) -> String:
	return Lang.say("Aleatório" if them < 0 else Kit.HEROES[them])


func _ink(them: int) -> Color:
	return Kit.CREAM if them < 0 else Kit.TONES[them][1]


func _word(text: String, at: Vector2, fs: int) -> Gear.Word:
	var w := Gear.Word.new()
	w.text = text
	w.fs = fs
	w.room = 440.0
	w.position = at
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(w)
	return w


func _plate(text: String, rect: Rect2, fs: int) -> Plate:
	var p := Plate.new().setup(rect, text, fs, true)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE     # quem le o toque e a tela inteira
	p.color = Kit.CREAM
	_page.add_child(p)
	return p


## Texto deitado na mesa.
func _laid(text: String, at: Vector3, tall: float) -> Label3D:
	var l := Label3D.new()
	l.text = Lang.say(text)
	l.font = Title.HAND
	l.font_size = 200
	l.outline_size = 40
	l.outline_modulate = Kit.VOID
	l.outline_render_priority = 2
	l.render_priority = 3
	l.pixel_size = tall / 200.0
	l.modulate = Kit.CREAM
	l.position = at
	l.rotation.x = -PI * 0.5
	_stage.add_child(l)
	return l


## A casa tracejada em que a carta cai.
func _tray(at: Vector3) -> MeshInstance3D:
	var half := Vector2(0.60, 0.80) * SIZE
	var mi := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = half * 2.0 + Vector2(0.14, 0.14)
	mi.mesh = quad
	mi.material_override = Kit.material("pile", {"ink": Kit.CREAM, "paper": Kit.VOID, "half_size": half, "quad": quad.size, "seed": at.x + at.z})
	mi.position = at
	_stage.add_child(mi)
	return mi


## A metade da mesa de um lado toma a cor de quem esta nela.
func _tint(side: int, them: int, seconds := 0.30) -> void:
	var name: String = ["ink_near", "ink_far"][side]
	var mat: ShaderMaterial = game.arena._mat
	var to := Kit.CREAM.darkened(0.35) if them < 0 else Kit.TONES[them][0] as Color
	create_tween().tween_method(func(v: Color) -> void: mat.set_shader_parameter(name, v), mat.get_shader_parameter(name), to, seconds)


func _fade(node: CanvasItem, to: float, seconds := 0.2) -> void:
	node.create_tween().tween_property(node, "modulate:a", to, seconds)


func _question(t: String) -> void:
	for k: String in ask:
		var c: Title.Chalk = ask[k]
		if k == t:
			c.fade_to(0.0)
			create_tween().tween_method(c.draw_to, 0.0, 1.0, 0.5)
		elif c.visible:
			create_tween().tween_method(c.fade_to, 0.0, 1.0, 0.25).finished.connect(func() -> void: c.draw_to(0.0))


## A carta na mao, no espaco da camera.
func _in_hand(i: int, down: float) -> Transform3D:
	var x := EDGE + (i - _at) * STEP
	var off := clampf((x - 540.0) / STEP, -2.5, 2.5)
	var at := Vector2(x, 1680.0 + off * off * 5.0 + sin(_time * 1.6 + i * 1.4) * 5.0 + down * 640.0)
	return Transform3D(Basis(Vector3.BACK, -off * 0.016) * Basis.from_scale(Vector3.ONE * WIDE * Rig.HALF * DEEP / 540.0), game.rig.at(at, DEEP))


## O fim da mao: a ultima carta inteira na beirada da direita.
func _end() -> float:
	return maxf(0.0, hand.size() - 1 - (1080.0 - EDGE * 2.0) / STEP)


func _process(delta: float) -> void:
	_time += delta
	if _grab >= 0.0:
		_speed = lerpf(_speed, _pulled / maxf(delta, 0.001), 1.0 - exp(-delta * 25.0))
		_pulled = 0.0
	else:
		_goal = clampf(_goal, 0.0, _end())
		_at = lerpf(_at, _goal, 1.0 - exp(-delta * 9.0))
	var w := 1.0 - exp(-delta * (45.0 if _grab >= 0.0 else 16.0))
	for i in hand.size():
		var c := cards[hand[i]]
		c.global_transform = c.global_transform.interpolate_with(game.rig.goal * _in_hand(i, _sink), w)
	_lay_books.call_deferred()       # depois que todos andaram neste quadro


## O dedo leva a mao; nas pontas ela resiste.
func _drag(from: Vector2, at: Vector2) -> void:
	if _gone or _busy or foe >= 0 or from.y < HAND_TOP or (_grab < 0.0 and absf(at.x - from.x) < TAP):
		return
	if _grab < 0.0:
		_grab = maxf(_at, 0.0)
		_speed = 0.0
	var to := _grab - (at.x - from.x) / STEP
	if to < 0.0:
		to *= 0.3
	elif to > _end():
		to = _end() + (to - _end()) * 0.3
	_pulled += to - _at
	_at = to


## Solta, ela segue o embalo e para com uma carta inteira na beirada.
func _drop() -> void:
	if _grab < 0.0:
		return
	_grab = -1.0
	_goal = clampf(roundf(_at + _speed * 0.28), 0.0, _end())


## A casa que espera a proxima carta fica mais forte.
func _await(side: int) -> void:
	for i in 2:
		homes[i].material_override.set_shader_parameter("mark", 1.0 if i == side else 0.0)


func _slot(side: int) -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * SIZE), HOMES[side] + Vector3.UP * 0.03)


## A carta lancada cai na casa dela, e quem esta desenhado nela se levanta.
func choose(i: int) -> void:
	var side := 0 if you < 0 else 1
	_busy = true
	hand.erase(i)
	var c := cards[i]
	Kit.ACCENT[0] = _ink(who(i))
	_await(-1)
	_question("")
	if side == 0:
		you = i
	else:
		foe = i
		if who(i) == 0 or who(i) < 0 and who(you) != 0:   # o Mago, ou o sorteio em que ele pode sair
			Quadros.request(Quadros.MESA)
		create_tween().tween_property(self, "_sink", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_fade(b_back, 0.0, 0.1)
	c.spot = _slot(side).origin
	await game.throws.play(c, _slot(side), 1, 1)
	_tint(side, who(i))
	_stand(side, i)
	if side == 0:
		_deal(draw)
		_deal(draw + 1)
		_at += 1.0               # o "?" do comeco entra sem empurrar as outras, e a mao corre ate ele
		_goal = 0.0
		game.fx.sfx("card-deal", 1.0, 0.0)
		_question("Contra quem?")
		_await(1)
	else:
		figures[who(you)].act("react")
		await game.fx.wait(0.2)
		_fade(b_go, 1.0)
	_fade(b_back, 1.0)
	await game.fx.wait(0.3)
	_busy = false


## Quem esta desenhado na carta se levanta dela, com o nome ao lado.
func _stand(side: int, i: int) -> void:
	var at: Vector2 = game.rig.to_px(cards[i].spot)
	var tall: float = TALL[side]
	var f: Figure = figures[who(i)]
	f.dark = 0.0
	f.place(at, tall * 0.35)
	f.slide(at - Vector2(0, tall * 0.5 + (62.0 if side == 0 else 44.0)), tall, 0.40)
	f.appear(true, 0.40)
	f.act("laugh")
	if side == 1:
		labels[1].text = _name(who(i))
		labels[1].ink = _ink(who(i))
		for k in 2:
			_fade(labels[k], 1.0, 0.25)
	else:
		near[1].text = _name(who(i))
		near[1].modulate = _ink(who(i))
		near[1].pixel_size = minf(1.0 / 200.0, 2.2 / Title.HAND.get_string_size(_name(who(i)), HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x)
		for l in near:
			l.visible = true


## Desfaz a ultima: a carta volta para a mao.
func back() -> void:
	_busy = true
	b_back.pop()
	game.fx.sfx("card-return", 1.0, 0.0)
	var side := 1 if foe >= 0 else 0
	var i := foe if side == 1 else you
	figures[who(i)].appear(false, 0.18)
	for k in 2:
		if side == 1:
			_fade(labels[k], 0.0, 0.15)
		else:
			near[k].visible = false
	_tint(side, -1)
	_await(-1)
	_await(side)
	var c := cards[i]
	c.pick_up()
	c.front = Throws.OVER_ALL
	if side == 1:
		foe = -1
		_fade(b_go, 0.0)
		create_tween().tween_property(self, "_sink", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_question("Contra quem?")
	else:
		you = -1
		for q in [draw, draw + 1]:
			hand.erase(q)
			cards[q].visible = false
		for k in total:
			if k != i and not hand.has(k):
				_deal(k)
		_fade(b_back, 0.0)
		_question("Quem é você?")
	hand.append(i)
	_order()
	_goal = clampf(hand.find(i) - 1.0, 0.0, _end())      # a que voltou fica a vista
	_at = _goal if _sink > 0.5 else _at
	await game.fx.wait(0.45)
	_busy = false


func _touch(e: InputEvent) -> void:
	if e is InputEventMouseMotion and _down.is_finite():
		_drag(_down, e.position - _page.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = e.position - _page.position
		if e.pressed:
			_down = at
		elif _down.is_finite():
			var pulled := _grab >= 0.0
			var off := at.distance_to(_down)
			_down = Vector2.INF
			_drop()
			if not pulled and off < TAP and not e.canceled:
				tap(at)


func _hit(p: Plate, at: Vector2) -> bool:
	return p.modulate.a > 0.5 and Rect2(p.position, p.size).grow(14.0).has_point(at)


## Um toque, na tela de 1080 x 1920.
func tap(at: Vector2) -> void:
	if _busy or _gone:
		return
	if _hit(b_back, at):
		back()
	elif _hit(b_go, at):
		leave()
	elif foe < 0:
		for i in hand:
			if who(i) >= 0 and book(i).grow(8.0).has_point(at):
				_read(who(i))
				return
			var off := (at - card_px(i)).abs()
			if off.x < WIDE * 0.5 and off.y < WIDE * 0.5 * Card.H:
				choose(i)
				return


## O livrinho de uma carta da mao, na tela de 1080 x 1920.
func book(slot: int) -> Rect2:
	return Rect2(card_px(slot) + Vector2(WIDE * 0.5 - BOOK.x - 13.0, -WIDE * 0.5 * Card.H + 13.0), BOOK)


## Cada livrinho segue a carta dele; o desenho so muda com o tremor.
func _lay_books() -> void:
	var beat := int(_time * 7.0) % 3
	var k := 0
	for i in hand:
		if foe >= 0 or who(i) < 0 or not cards[i].visible:
			continue
		if k == _shelf.size():
			_shelf.append(Book.new())
			_books.add_child(_shelf[k])
		_shelf[k].position = book(i).position
		_shelf[k].show_on(i, beat, _ink(who(i)))
		k += 1
	for rest in range(k, _shelf.size()):
		_shelf[rest].visible = false


func _read(them: int) -> void:
	_busy = true
	var page := Profiles.new().of(them).setup(game)
	game.add_child(page)
	await page.closed
	page.queue_free()
	_busy = false


func card_px(slot: int) -> Vector2:
	return game.rig.to_px(cards[slot].global_position)


## Jogar: a escolha vai para a partida e a mesa volta a ser a dela.
func leave() -> void:
	_gone = true
	b_go.pop()
	_fade(b_go, 0.0, 0.25)
	_fade(b_back, 0.0, 0.2)
	figures[who(foe)].act("laugh")
	game.sit_down(who(you), who(foe))
	cards[foe].param("ink", _ink(who(foe)))  # a mesa pinta todas as cartas com a sua cor
	await game.fx.wait(0.9)
	for them: int in [who(you), who(foe)]:
		figures[them].appear(false, 0.25)
	for l: Control in labels:
		_fade(l, 0.0)
	for l in near:
		l.visible = false
	for slot: int in [you, foe]:
		cards[slot].remove_from_group("field")
		cards[slot].tween_param("burn", 0.0, 1.0, 0.25)
	game.rig.move(game._view_xf(), 0.40)
	await game.fx.wait(0.42)
	get_viewport().size_changed.disconnect(_place)
	game._place_camera()
	game.arena._mat.set_shader_parameter("slot_half", Vector2(0.60, 0.80))
	for n in _away:
		if is_instance_valid(n):  # as da partida que acabou somem enquanto isso
			n.visible = true
	for c in cards:
		c.remove_from_group("cards")
	_stage.queue_free()
	game.stand.visible = true
	game.tabletop.bare = false
	game.ui.visible = true
	done.emit()
