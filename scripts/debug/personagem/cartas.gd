extends "escolha.gd"
## Opcao 2, Cartas na mao: cada personagem e uma carta. A primeira lancada e voce, a segunda e o oponente; depois da sua, entra na
## mao a carta "?" do sorteio. Quem cai na mesa se levanta da carta.

const CELL := Vector2i(360, 514)
const HOMES := [Vector3(-1.05, 0.02, 2.05), Vector3(1.05, 0.02, -1.75)]
const SIZE := 1.30
const WIDE := 256.0              ## largura das cartas na mao
const DEEP := 2.9
const TALL := [275.0, 270.0]      ## altura de quem se levanta, na sua casa e na dele

var cards: Array[Card] = []      ## os quatro e o "?"
var figures: Array = []
var hand: Array[int] = []
var ask := {}
var labels := []
var homes: Array[MeshInstance3D] = []
var near: Array[Label3D] = []
var b_go: Plate
var b_back: Plate
var _busy := true
var _sink := 0.0                 ## 1 = a mao desceu
var _gone := false


func build() -> void:
	see(0.96, -70.0)
	arena._mat.set_shader_parameter("slot_half", Vector2(-9, -9))
	for h: Vector3 in HOMES:      # uma casa para cada um, na diagonal, para ninguem tapar ninguem
		homes.append(tray(h, Vector2(0.60, 0.80) * SIZE, Kit.CREAM))
	for i in 5:
		var f := figure(i, Vector2.ZERO, 300.0)
		figures.append(f)
	for t: String in ["Quem é você?", "Contra quem?"]:
		var c := Title.Chalk.new().make(t, 128, Kit.CREAM)
		c.position = Vector2(540.0 - c.wide() * 0.5, 320)
		page.add_child(c)
		ask[t] = c
	labels = [word("Oponente", Vector2(250, 505), 72, Kit.CREAM, 440.0), word("", Vector2(250, 600), 100, Kit.CREAM, 440.0)]
	near = [laid("Você", Vector3(1.05, 0.04, 1.4), 0.85, Kit.CREAM), laid("", Vector3(1.05, 0.04, 2.5), 1.0, Kit.CREAM)]
	for l in near:
		l.visible = false
	for l: Control in labels:
		l.modulate.a = 0.0
	b_go = plate("Jogar", Rect2(140, 1500, 800, 170), 96, Kit.CREAM)
	b_back = plate("Voltar", Rect2(24, 1372, 230, 88), 48, Kit.CREAM)
	for b: Plate in [b_go, b_back]:
		b.modulate.a = 0.0
	arena._mat.set_shader_parameter("ink_near", ink_of(-1).darkened(0.35))
	arena._mat.set_shader_parameter("ink_far", ink_of(-1).darkened(0.35))


func open() -> void:
	var sheet := await _faces()
	for i in 5:
		var c := Card.new().setup(4, 0, 0)
		c.revealed = true
		c._face = Vector2(i, 0)
		c._mats[0].set_shader_parameter("atlas", sheet)
		c.conceal(false)
		c.param("ink", ink_of(i))
		c.front = Throws.OVER_ALL
		add_child(c)
		cards.append(c)
		c.global_transform = rig.goal * _in_hand(0, 1, 1.0)
		c.visible = false
	for i in 4:
		_deal(i)
		fx.sfx("card-flip", 1.0 + 0.08 * i, -10.0)
		await wait(0.09)
	_question("Quem é você?")
	_await(0)
	await wait(0.7)
	_busy = false


func _deal(i: int) -> void:
	hand.append(i)
	cards[i].global_transform = rig.goal * _in_hand(hand.size() - 1, 4, 1.0)
	cards[i].visible = true


## Os quatro desenhos e o "?" viram faces de carta, na mesma disposicao da folha do jogo.
func _faces() -> ImageTexture:
	var sheet := Image.create(CELL.x * 9, CELL.y * 8, false, Image.FORMAT_RG8)
	for i in 5:
		var room := SubViewport.new()
		room.own_world_3d = true
		room.size = CELL
		room.msaa_3d = Viewport.MSAA_4X
		room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(room)
		var eye := Rig.new()
		room.add_child(eye)
		eye.widen(1080.0)
		eye.move(Transform3D(), 0.0)
		eye.make_current()
		var f := Figura.new()
		room.add_child(f)
		f.setup(eye, i)
		f.white = true
		f.place(Vector2(540, 850), 640.0 if i != 0 else 700.0)
		f._set_reveal(1.25)
		var ink := Control.new()
		ink.draw.connect(func() -> void:
			var rng := RandomNumberGenerator.new()
			rng.seed = i
			for pass_ in 2:
				var line := PackedVector2Array()
				var corners: Array[Vector2] = [Vector2(12, 12), Vector2(CELL.x - 12, 12), Vector2(CELL) - Vector2(12, 12), Vector2(12, CELL.y - 12)]
				for e in 4:
					for k in 8:
						line.append(corners[e].lerp(corners[(e + 1) % 4], k / 8.0) + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)))
				line.append(line[0])
				ink.draw_polyline(line, Color.WHITE, 5.0, true)
			var fs := 62
			var w := Title.HAND.get_string_size(NOMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			fs = floori(fs * minf(1.0, 312.0 / w))
			w = Title.HAND.get_string_size(NOMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			ink.draw_string(Title.HAND, Vector2(CELL.x * 0.5 - w * 0.5, 462), NOMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE))
		room.add_child(ink)
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var shot := room.get_texture().get_image()
		shot.convert(Image.FORMAT_L8)
		var from := shot.get_data()
		var to := PackedByteArray()
		to.resize(from.size() * 2)
		for p in from.size():
			to[p * 2] = from[p]
			to[p * 2 + 1] = p / CELL.x * 255 / CELL.y
		sheet.blit_rect(Image.create_from_data(CELL.x, CELL.y, false, Image.FORMAT_RG8, to), Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
		room.queue_free()
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)


func _question(t: String) -> void:
	for k: String in ask:
		var c: Title.Chalk = ask[k]
		if k == t:
			c.fade_to(0.0)
			create_tween().tween_method(c.draw_to, 0.0, 1.0, 0.5)
		elif c.visible:
			create_tween().tween_method(c.fade_to, 0.0, 1.0, 0.25).finished.connect(func() -> void: c.draw_to(0.0))


## A carta na mao, no espaco da camera.
func _in_hand(i: int, n: int, down: float) -> Transform3D:
	var off := i - (n - 1) * 0.5
	var at := Vector2(540.0 + off * 264.0, 1672.0 + off * off * 7.0 + sin(time * 1.6 + i * 1.4) * 5.0 + down * 640.0)
	return Transform3D(Basis(Vector3.BACK, -off * 0.022) * Basis.from_scale(Vector3.ONE * WIDE * Rig.HALF * DEEP / 540.0), rig.at(at, DEEP - 0.012 * i))


func _process(delta: float) -> void:
	super(delta)
	var w := 1.0 - exp(-delta * 11.0)
	for i in hand.size():
		var c := cards[hand[i]]
		c.global_transform = c.global_transform.interpolate_with(rig.goal * _in_hand(i, hand.size(), _sink), w)


## A casa que espera a proxima carta fica mais forte.
func _await(side: int) -> void:
	for i in 2:
		homes[i].material_override.set_shader_parameter("mark", 1.0 if i == side else 0.0)


func _slot(side: int) -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * SIZE), HOMES[side] + Vector3.UP * 0.03)


## A carta lancada cai na casa dela, e quem esta desenhado nela se levanta.
func choose(i: int) -> void:
	_busy = true
	var side := 0 if you < 0 else 1
	hand.erase(i)
	var c := cards[i]
	Kit.ACCENT[0] = ink_of(i)
	_await(-1)
	_question("")
	if side == 0:
		you = i
	else:
		foe = i
		create_tween().tween_property(self, "_sink", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		fade(b_back, 0.0, 0.1)
	c.spot = _slot(side).origin
	await throws.play(c, _slot(side), 1, 1)
	tint(side, i)
	var at := rig.to_px(c.spot)
	var tall: float = TALL[side]
	var f: Figura = figures[i]
	f.dark = 0.0
	f.place(at, tall * 0.35)
	f.slide(at - Vector2(0, tall * 0.5 + (62.0 if side == 0 else 44.0)), tall, 0.40)
	f.appear(true, 0.40)
	f.act("laugh")
	if side == 1:
		labels[1].text = NOMES[i]
		labels[1].ink = ink_of(i)
		for k in 2:
			fade(labels[k], 1.0, 0.25)
	else:
		near[1].text = NOMES[i]
		near[1].modulate = ink_of(i)
		near[1].pixel_size = minf(1.0 / 200.0, 2.2 / Title.HAND.get_string_size(NOMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x)
		for l in near:
			l.visible = true
	if side == 0:
		_deal(SORTEIO)
		fx.sfx("card-flip", 1.2, -9.0)
		_question("Contra quem?")
		_await(1)
	else:
		figures[you].act("react")
		await wait(0.2)
		_buttons(true)
	fade(b_back, 1.0)
	await wait(0.3)
	_busy = false


func _buttons(on: bool) -> void:
	fade(b_go, 1.0 if on else 0.0)


## Desfaz a ultima: a carta volta para a mao.
func back() -> void:
	_busy = true
	b_back.pop()
	fx.sfx("card-flip", 0.9, -8.0)
	var side := 1 if foe >= 0 else 0
	var i := foe if side == 1 else you
	figures[i].appear(false, 0.18)
	for k in 2:
		if side == 1:
			fade(labels[k], 0.0, 0.15)
		else:
			near[k].visible = false
	tint(side, -1)
	_await(-1)
	_await(side)
	var c := cards[i]
	c.pick_up()
	c.front = Throws.OVER_ALL
	if side == 1:
		foe = -1
		_buttons(false)
		create_tween().tween_property(self, "_sink", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_question("Contra quem?")
	else:
		you = -1
		hand.erase(SORTEIO)
		cards[SORTEIO].visible = false
		fade(b_back, 0.0)
		_question("Quem é você?")
	hand.append(i)
	hand.sort()
	await wait(0.45)
	_busy = false


func touched(at: Vector2) -> void:
	if _busy or _gone:
		return
	if hit(b_back, at):
		back()
	elif hit(b_go, at):
		start()
	elif foe < 0:
		for i in range(hand.size() - 1, -1, -1):
			var off := (at - card_px(hand[i])).abs()
			if off.x < WIDE * 0.5 and off.y < WIDE * 0.5 * Card.H:
				choose(hand[i])
				return


func card_px(who: int) -> Vector2:
	return rig.to_px(cards[who].global_position)


func start() -> void:
	_gone = true
	b_go.pop()
	fx.sfx("card-play", 0.9, -5.0)
	fade(b_go, 0.0, 0.25)
	fade(b_back, 0.0, 0.2)
	figures[foe].act("laugh")


func _pick(who: int) -> void:
	await tap(card_px(who))
	while _busy:
		await get_tree().process_frame


func _back() -> void:
	await tap(b_back.position + b_back.size * 0.5)
	while _busy:
		await get_tree().process_frame


func _through(last: int) -> void:
	for i: int in [0, 1, 2, 3]:
		await _pick(i)
		await wait(0.55)
		mark("voce_%d" % i)
		await wait(0.35)
		if i != last:
			await _back()


func fixo() -> void:
	await _through(3)
	await _pick(2)
	await wait(0.8)
	mark("oponente_2")
	await wait(0.4)
	await tap(b_go.position + b_go.size * 0.5)
	await wait(0.6)
	mark("jogar")
	await wait(1.2)


func sorteio() -> void:
	await _through(-1)
	await _pick(1)
	await wait(0.5)
	await _pick(SORTEIO)
	await wait(0.8)
	mark("aleatorio")
	await wait(0.4)
	await tap(b_go.position + b_go.size * 0.5)
	await wait(0.6)
	mark("jogar")
	await wait(1.2)
