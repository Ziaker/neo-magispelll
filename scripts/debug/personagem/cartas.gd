extends "escolha.gd"
## Cartas na mao: cada personagem e uma carta. A primeira lancada e voce, a segunda e o oponente; depois da sua, a mao
## ganha a carta "?" do sorteio nas duas pontas: a primeira e a ultima. Quem cai na mesa se levanta da carta. A mao corre para o lado com o dedo e aguenta qualquer
## quantidade: aqui os quatro se repetem, so para fazer o lugar dos proximos (cartas=12). A tela abre com a ultima escolha
## (ultima=0,1 a fixa nos roteiros; o ultimo numero, igual a cartas, e o "?").

const CELL := Vector2i(360, 514)
const HOMES := [Vector3(-1.05, 0.02, 2.05), Vector3(1.05, 0.02, -1.75)]
const SIZE := 1.30
const WIDE := 300.0              ## largura das cartas na mao
const STEP := 312.0              ## de uma carta a outra: a cortada na beirada diz que ha mais
const EDGE := 178.0              ## o centro da primeira, com a mao toda para um lado
const MAO := 1440.0              ## daqui para baixo o arraste leva a mao
const SAVE := "user://escolha_prototipo.cfg"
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
var total := 12                  ## quantos personagens; a carta "?" vem depois deles
var draw := 12                   ## o "?" do fim; o do comeco e o seguinte
var _at := 0.0                   ## quanto a mao ja correu, em cartas
var _goal := 0.0                 ## e onde ela vai parar
var _grab := -1.0                ## onde estava quando o dedo pegou; negativo = solta
var _speed := 0.0
var _pulled := 0.0


func who(slot: int) -> int:
	return SORTEIO if slot >= draw else slot % 4 if slot >= 0 else -1


func build() -> void:
	total = maxi(4, int(args.get("cartas", 12)))
	draw = total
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
	labels = [word("Oponente", Vector2(250, 420), 72, Kit.CREAM, 440.0), word("", Vector2(250, 512), 100, Kit.CREAM, 440.0)]
	near = [laid("Você", Vector3(1.05, 0.04, 1.4), 0.85, Kit.CREAM), laid("", Vector3(1.05, 0.04, 2.5), 1.0, Kit.CREAM)]
	for l in near:
		l.visible = false
	for l: Control in labels:
		l.modulate.a = 0.0
	b_go = plate("Jogar", Rect2(140, 1500, 800, 170), 96, Kit.CREAM)
	b_back = plate("Voltar", Rect2(24, 1358, 230, 88), 48, Kit.CREAM)
	for b: Plate in [b_go, b_back]:
		b.modulate.a = 0.0
	arena._mat.set_shader_parameter("ink_near", ink_of(-1).darkened(0.35))
	arena._mat.set_shader_parameter("ink_far", ink_of(-1).darkened(0.35))


func open() -> void:
	var sheet := await _faces()
	for i in total + 2:
		var c := Card.new().setup(4, 0, 0)
		c.revealed = true
		c._face = Vector2(who(i), 0)
		c._mats[0].set_shader_parameter("atlas", sheet)
		c.conceal(false)
		c.param("ink", ink_of(who(i)))
		c.front = Throws.OVER_ALL
		add_child(c)
		cards.append(c)
		c.visible = false
	var before := _last()
	if before.is_empty():
		for i in total:
			_deal(i)
			if i < 5:
				fx.sfx("card-flip", 1.0 + 0.08 * i, -10.0)
				await wait(0.09)
		_question("Quem é você?")
		_await(0)
		await wait(0.7)
	else:
		_sink = 1.0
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
			tint(side, who(before[side]))
			_stand(side, before[side])
		_buttons(true)
		fade(b_back, 1.0)
		await wait(0.8)
	_busy = false


## A ultima escolha: os lugares de voce e do oponente.
func _last() -> Array:
	var said: PackedStringArray = []
	if args.has("ultima"):
		said = args["ultima"].split(",")
	elif not args.has("roteiro"):
		var file := ConfigFile.new()
		if file.load(SAVE) == OK and file.get_value("escolha", "total", 0) == total:
			said = str(file.get_value("escolha", "quem", "")).split(",")
	return [int(said[0]), int(said[1])] if said.size() == 2 else []


func _deal(i: int) -> void:
	hand.append(i)
	_order()
	cards[i].global_transform = rig.goal * _in_hand(hand.find(i), 1.0)
	cards[i].visible = true


## Os personagens na ordem deles, com um "?" em cada ponta.
func _order() -> void:
	hand.sort_custom(func(a: int, b: int) -> bool: return (-1 if a > draw else a) < (-1 if b > draw else b))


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
func _in_hand(i: int, down: float) -> Transform3D:
	var x := EDGE + (i - _at) * STEP
	var off := clampf((x - 540.0) / STEP, -2.5, 2.5)
	var at := Vector2(x, 1680.0 + off * off * 5.0 + sin(time * 1.6 + i * 1.4) * 5.0 + down * 640.0)
	return Transform3D(Basis(Vector3.BACK, -off * 0.016) * Basis.from_scale(Vector3.ONE * WIDE * Rig.HALF * DEEP / 540.0), rig.at(at, DEEP))


## O fim da mao: a ultima carta inteira na beirada da direita.
func _end() -> float:
	return maxf(0.0, hand.size() - 1 - (1080.0 - EDGE * 2.0) / STEP)


func _process(delta: float) -> void:
	super(delta)
	if _grab >= 0.0:
		_speed = lerpf(_speed, _pulled / maxf(delta, 0.001), 1.0 - exp(-delta * 25.0))
		_pulled = 0.0
	else:
		_goal = clampf(_goal, 0.0, _end())
		_at = lerpf(_at, _goal, 1.0 - exp(-delta * 9.0))
	var w := 1.0 - exp(-delta * (45.0 if _grab >= 0.0 else 16.0))
	for i in hand.size():
		var c := cards[hand[i]]
		c.global_transform = c.global_transform.interpolate_with(rig.goal * _in_hand(i, _sink), w)


## O dedo leva a mao; nas pontas ela resiste.
func moved(from: Vector2, at: Vector2) -> void:
	if _gone or _busy or foe >= 0 or from.y < MAO or (_grab < 0.0 and absf(at.x - from.x) < TAP):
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
func dropped() -> void:
	if _grab < 0.0:
		return
	_grab = -1.0
	_goal = clampf(roundf(_at + _speed * 0.28), 0.0, _end())
	fx.sfx("card-flip", 1.3, -14.0)


## A casa que espera a proxima carta fica mais forte.
func _await(side: int) -> void:
	for i in 2:
		homes[i].material_override.set_shader_parameter("mark", 1.0 if i == side else 0.0)


func _slot(side: int) -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * SIZE), HOMES[side] + Vector3.UP * 0.03)


## A carta lancada cai na casa dela, e quem esta desenhado nela se levanta.
func choose(i: int) -> void:
	var side := 0 if you < 0 else 1
	if side == 1 and who(i) == who(you):      # os dois sao sempre diferentes; aqui, a copia que faz lugar
		return
	_busy = true
	hand.erase(i)
	var c := cards[i]
	Kit.ACCENT[0] = ink_of(who(i))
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
	tint(side, who(i))
	_stand(side, i)
	if side == 0:
		_deal(draw)
		_deal(draw + 1)
		_at += 1.0               # o "?" do comeco entra sem empurrar as outras, e a mao corre ate ele
		_goal = 0.0
		fx.sfx("card-flip", 1.2, -9.0)
		_question("Contra quem?")
		_await(1)
	else:
		figures[who(you)].act("react")
		await wait(0.2)
		_buttons(true)
	fade(b_back, 1.0)
	await wait(0.3)
	_busy = false


## Quem esta desenhado na carta se levanta dela, com o nome ao lado.
func _stand(side: int, i: int) -> void:
	var at := rig.to_px(cards[i].spot)
	var tall: float = TALL[side]
	var f: Figura = figures[who(i)]
	f.dark = 0.0
	f.place(at, tall * 0.35)
	f.slide(at - Vector2(0, tall * 0.5 + (62.0 if side == 0 else 44.0)), tall, 0.40)
	f.appear(true, 0.40)
	f.act("laugh")
	if side == 1:
		labels[1].text = NOMES[who(i)]
		labels[1].ink = ink_of(who(i))
		for k in 2:
			fade(labels[k], 1.0, 0.25)
	else:
		near[1].text = NOMES[who(i)]
		near[1].modulate = ink_of(who(i))
		near[1].pixel_size = minf(1.0 / 200.0, 2.2 / Title.HAND.get_string_size(NOMES[who(i)], HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x)
		for l in near:
			l.visible = true


func _buttons(on: bool) -> void:
	fade(b_go, 1.0 if on else 0.0)


## Desfaz a ultima: a carta volta para a mao.
func back() -> void:
	_busy = true
	b_back.pop()
	fx.sfx("card-flip", 0.9, -8.0)
	var side := 1 if foe >= 0 else 0
	var i := foe if side == 1 else you
	figures[who(i)].appear(false, 0.18)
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
		for q in [draw, draw + 1]:
			hand.erase(q)
			cards[q].visible = false
		fade(b_back, 0.0)
		_question("Quem é você?")
	hand.append(i)
	_order()
	_goal = clampf(hand.find(i) - 1.0, 0.0, _end())      # a que voltou fica a vista
	_at = _goal if _sink > 0.5 else _at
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


func card_px(slot: int) -> Vector2:
	return rig.to_px(cards[slot].global_position)


func start() -> void:
	_gone = true
	b_go.pop()
	fx.sfx("card-play", 0.9, -5.0)
	fade(b_go, 0.0, 0.25)
	fade(b_back, 0.0, 0.2)
	figures[who(foe)].act("laugh")
	if not args.has("roteiro"):
		var file := ConfigFile.new()
		file.set_value("escolha", "total", total)
		file.set_value("escolha", "quem", "%d,%d" % [you, foe])
		file.save(SAVE)


func _pick(slot: int) -> void:
	await tap(card_px(slot))
	while _busy:
		await get_tree().process_frame


func _back() -> void:
	await tap(b_back.position + b_back.size * 0.5)
	while _busy:
		await get_tree().process_frame


func _pull(from: float, to: float, seconds := 0.30) -> void:
	await drag(Vector2(from, 1690), Vector2(to, 1700), seconds)
	await wait(0.75)


func _play() -> void:
	await wait(0.6)
	await tap(b_go.position + b_go.size * 0.5)
	await wait(0.6)
	mark("jogar")
	await wait(1.2)


## Abre com Mago contra Besta; troca os dois.
func fixo() -> void:
	mark("ultima")
	await wait(0.9)
	await _back()
	await _back()
	await wait(0.4)
	mark("mao")
	await _pull(900, 250, 0.45)
	mark("correu")
	await _pull(900, 200, 0.16)
	await _pull(250, 700, 0.35)
	mark("volta")
	var shown := hand[int(roundf(_at)) + 1]
	await _pick(shown)
	await wait(0.6)
	mark("voce")
	await wait(0.6)
	await _pull(900, 200, 0.18)
	await _pull(800, 480, 0.40)
	var foes := hand.filter(func(i: int) -> bool: return who(i) not in [who(shown), SORTEIO] and card_px(i).x > 150.0 and card_px(i).x < 930.0)
	await _pick(foes[-1])
	await wait(0.7)
	mark("oponente")
	await _play()


## Abre com Anjo contra o "?"; troca so voce e escolhe o "?" de novo.
func sorteio() -> void:
	mark("ultima")
	await wait(0.9)
	await _back()
	await _back()
	await _pull(200, 900, 0.18)
	mark("mao")
	await _pull(900, 420, 0.40)
	await _pick(hand[int(roundf(_at)) + 1])
	await wait(1.2)
	mark("voce")
	for i in 3:                  # ate a outra ponta, onde esta o outro "?"
		await _pull(960, 130, 0.13)
	mark("ponta")
	await wait(0.4)
	await _pick(draw)
	await wait(0.7)
	mark("aleatorio")
	await _play()
