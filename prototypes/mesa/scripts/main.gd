extends Node3D
## Prototipo da mesa nova, sobre o jogo do visual_base: voce e o Mago, em primeira pessoa, contra a Besta.
##
## Duas cenas: "Jogar" e a partida simplificada (numerais, 1 reforco, 3 combates e vidas), e "Cheia" mostra a
## mesa com torres, Monstros, cartas reveladas e a roleta do Spotlight, para julgar o desenho lotado.

enum View { TOP, TILTED, LOW }
enum Phase { BUSY, STRATEGY, PICK, SHOW }

const VIEW_NAMES := ["De cima", "Inclinada", "Baixa"]
## Inclinacao em graus, distancia ate o meio do campo, altura dele na tela e distancia da Besta.
const VIEWS := [[89.0, 29.0, 945.0, 62.0], [58.0, 29.0, 945.0, 62.0], [40.0, 29.0, 945.0, 62.0]]
const MIDDLE := 0.64             ## o baralho e o Cemiterio pesam para a direita: a camera se centra na mesa toda
const FACE_TOP := 118.0          ## o rosto dela comeca logo abaixo do painel
const SCENES := ["Jogar", "Cheia"]
const FOE_CARD := 64.0           ## largura da carta na mao da Besta, em pixels
const FOE_Y := 318.0             ## e a altura dela na tela
const FOE_FAN := Vector2(170.0, 0.105)  ## leque fechado: raio, em pixels, e o giro de uma carta para a outra
const FOE_OPEN := 4.0            ## segundos que ela fica aberta depois do toque
const FIGHT_DEPTH := 7.9 * Rig.FAR         ## distancia da camera ate o meio da mesa durante o golpe
const HAND_DEPTH := 2.87 * Rig.FAR
const HAND_SCALE := 0.36
const HAND_FRONT := 1.9          ## nem caco voando perto da camera tapa a mao
const DRAG_LIFT := Vector2(0, -70)  ## a carta anda acima do dedo
const MAGNET := 170.0            ## a esta distancia, em pixels, o slot comeca a puxar a carta
const FLICK := 450.0             ## pixels por segundo: daqui para cima soltar e arremessar
const FULL_FLICK := 3500.0       ## puxao com forca total
const FLICK_WINDOW := 0.15       ## so o fim do gesto conta
const PANEL := 420.0             ## do topo do seu painel ate o pe da tela
const PANEL_FIGHT := 250.0       ## no golpe ele e a mao descem para dar palco
const MENU := 660.0              ## altura das opcoes: cobrem a mao e a beirada de ca da mesa
const TOAST_TABLE := 0.44        ## no meio da mesa (fracao da altura), sem tapar o rosto da Besta
## Distancia de cada um ate o campo, em relacao a da visao escolhida.
const AWAY_ME := Vector2(1.0, 1.6)
const AWAY_FOE := Vector2(0.6, 1.4)
const SAVE := "user://opcoes.cfg"

var view := View.TOP
var scene := 0
var launch := 1
var landing := 1
var loss := 0                    ## versao de perder vida
var away := [1.0, 1.0]          ## distancia escolhida: a sua e a da Besta
var rig := Rig.new()
var arena := Arena.new()
var fx := Fx.new()
var throws := Throws.new()
var combat := Combat.new()
var enemy := Enemy.new()
var stand := Node3D.new()
var holder := Node3D.new()       ## suporte da mao, preso a camera
var hand: Array[Card] = []
var field := [[null, null, null], [null, null, null]]
var extra := [[null, null, null], [null, null, null]]
var lives := [3, 3]
var points := [0, 0]
var foe_hand: Array[Card] = []   ## a mao da Besta, sempre a vista abaixo do rosto
var foe_open := 0.0              ## quanto falta para a mao dela se fechar em leque
var towers := {}                 ## casa -> cartas da torre, de baixo para cima (so na cena cheia)
var totals := {}                 ## casa -> numero escrito ao lado da torre
var turn := 1
var phase := Phase.BUSY
var extra_used := false
var dragging: Card
var selected: Card
var drag_pos := Vector2.ZERO
var press_pos := Vector2.ZERO
var pointer_down := false
var _path := []                  ## por onde o dedo passou: instante e lugar
var _pulse := 0.0                ## relogio do gesto: um engasgo do aparelho nao conta como dedo parado
var _tail: Array[Ribbon] = []
var picked := -1
var opp_done := false
var grave: Array[Card] = []
var script_ranks := {}           ## roteiro de gravacao: "hand" fixa a mao, "picks" os slots da Besta, "hold" a impede de jogar

var ui := CanvasLayer.new()
var panels: Array[Plate] = []
var b_options: Plate
var menu: Options
var wound := Wound.new()
var _samples := 0                ## conta as amostras de perder vida: so a ultima continua
var _real_loss := false          ## falso quando e so amostra
var b_ready: Plate
var l_phase: Plate
var toast: Plate
var _toasts := 0                 ## conta os avisos: so o ultimo se esconde sozinho
var vs: Vector2
var _time := 0.0
var _flying := 0
var _launched: Card              ## a sua carta em voo, que ainda pode estar sobre o painel
var _cut := Kit.material("plate")
var _fighting := false
var _stand_move: Tween
var _stage_move: Tween


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if not args.has("demo"):
		_load()
	view = int(args.get("view", view)) as View
	scene = int(args.get("scene", scene))
	launch = int(args.get("launch", launch))
	landing = int(args.get("landing", landing))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Kit.VOID
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(rig)
	rig.add_child(holder)
	# O vazio e desenhado como a mesa e as cartas, para o preto ser o mesmo em qualquer aparelho.
	var sky := MeshInstance3D.new()
	sky.mesh = QuadMesh.new()
	sky.mesh.size = Vector2(200, 200)
	sky.material_override = Kit.flat(Kit.VOID)
	sky.position.z = -95.0
	rig.add_child(sky)
	add_child(arena)
	add_child(fx.setup(rig))
	throws.fx = fx
	throws.arena = arena
	throws.rig = rig
	add_child(throws)
	combat.fx = fx
	combat.arena = arena
	combat.rig = rig
	combat.ui = ui
	add_child(combat)
	add_child(stand)
	stand.add_child(enemy)
	enemy.setup(rig)
	_deck()
	_interface(not args.has("demo"))
	_arrange()
	get_viewport().size_changed.connect(_arrange)
	RenderingServer.frame_pre_draw.connect(_open_panel)
	if args.has("demo"):
		add_child(Demo.new().setup(self, args))
	elif OS.has_feature("windows"):
		get_window().size = Vector2i(540, 960)
		get_window().move_to_center()
	await fx.warm_up()
	_foe_draws(8)
	if scene == 1:
		_showcase()
	else:
		_deal()


# --------------------------------------------------------------------- camera

## Encaixa tudo na tela atual, e de novo se ela mudar: janela, barra do navegador, celular girado.
func _arrange() -> void:
	vs = get_viewport().get_visible_rect().size
	for tw in [_stand_move, _stage_move]:
		if tw != null:
			tw.custom_step(9.0)  # o que estava a caminho chega antes
	rig.widen(vs.x)
	panels[1].place(Rect2(20, 18, 610, 80))
	b_options.place(Rect2(vs.x - 270, 112, 250, 68))
	menu.place(Rect2(20, vs.y - MENU, vs.x - 40, MENU - 20))
	wound.place(Rect2(Vector2.ZERO, vs))
	panels[0].place(Rect2(20, vs.y - (PANEL_FIGHT if _fighting else PANEL), 610, 80))
	l_phase.place(Rect2(vs.x - 430, 18, 410, 80))
	b_ready.place(Rect2(vs.x - 430, vs.y - PANEL, 410, 80))
	toast.place(Rect2(vs.x * 0.5 - 380, toast.position.y, 760, 104))
	throws.desk = _ref(vs.y - PANEL - 20.0)
	_place_camera()


func _place_camera() -> void:
	rig.move(_fight_xf() if _fighting else _view_xf(), 0.0)
	stand.global_transform = _stand_xf()
	_give_room(not _fighting)


## Altura na tela de verdade -> altura na tela de 1080 x 1920 em que a camera foi montada.
func _ref(y: float) -> float:
	return y - (vs.y - 1920.0) * 0.5


## O icone dela vive entre o painel e a borda de la da mesa. No golpe e na troca de visao, sem limite.
func _give_room(on: bool) -> void:
	enemy.room = Vector2(_ref(FACE_TOP), _ref(FOE_Y) - FOE_CARD * 0.72 - 18.0) if on else Enemy.ANYWHERE


func _view_xf() -> Transform3D:
	var v: Array = VIEWS[view]
	var b := Basis(Vector3.RIGHT, -deg_to_rad(v[0]))
	return Transform3D(b, Vector3(MIDDLE, 0, 0) - b * rig.at(Vector2(540, v[2] + _tall() * 0.10), v[1] * away[0]))


## Quanto a tela passa de 1080 x 1920.
func _tall() -> float:
	return maxf(0.0, vs.y - 1920.0)


## A mesma inclinacao da visao escolhida, mais perto e centrada no meio da mesa.
func _fight_xf() -> Transform3D:
	var b := Basis(Vector3.RIGHT, -deg_to_rad(VIEWS[view][0]))
	return Transform3D(b, b * -rig.at(Vector2(540, 1130), FIGHT_DEPTH))


## A Besta fica no vazio, bem alem da mesa, virada para a camera.
func _stand_xf() -> Transform3D:
	var v: Array = VIEWS[view]
	var tilt := Basis(Vector3.RIGHT, -deg_to_rad(v[0] - 8.0))
	return Transform3D(tilt, _view_xf() * rig.at(Vector2(540, _ref(FOE_Y) - 140.0), v[3] * away[1]) - tilt * enemy.anchor())


func next_view() -> void:
	set_view((view + 1) % 3)


func set_view(v: int) -> void:
	view = v as View
	_show_options()
	_give_room(false)
	rig.move(_view_xf(), 0.6, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	var from := stand.global_transform
	var to := _stand_xf()
	if _stand_move != null:
		_stand_move.kill()
	_stand_move = create_tween()
	_stand_move.tween_method(func(t: float): stand.global_transform = from.interpolate_with(to, t), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_stand_move.tween_callback(func(): _give_room(not _fighting))


# ------------------------------------------------------------------ interface

func _plate(t := "", fs := 36, button := false) -> Plate:
	var p := Plate.new().setup(Rect2(), t, fs, button)
	ui.add_child(p)
	return p


## Cria as placas; quem poe cada uma no lugar e _arrange().
func _interface(playable: bool) -> void:
	add_child(ui)
	b_options = _plate("Opções", 36, true)
	b_options.pressed.connect(func(): open_menu(not menu.visible))
	for side in 2:
		var p := _plate()
		p.player = side
		p.color = Kit.ACCENT[side]
		panels.append(p)
	l_phase = _plate()
	b_ready = _plate("Pronto", 44, true)
	b_ready.pressed.connect(_on_ready)
	b_ready.enabled = false
	panels[0].material = _cut
	b_ready.material = _cut
	toast = _plate("", 50)
	toast.visible = false
	menu = Options.new().build([["Cena", SCENES], ["Visão", VIEW_NAMES], ["Lançar", Throws.LAUNCHES], ["Chegar", Throws.LANDINGS], ["Perder vida", Wound.NAMES]],
		[["Você", AWAY_ME.x, AWAY_ME.y], ["Besta", AWAY_FOE.x, AWAY_FOE.y]])
	menu.visible = false
	menu.picked.connect(_on_option)
	menu.moved.connect(_on_distance)
	ui.add_child(menu)
	var over := CanvasLayer.new()
	over.layer = 3
	add_child(over)
	wound.setup(Rect2())
	wound.visible = false
	wound.enemy = enemy
	wound.rig = rig
	wound.hit.connect(_on_wound)
	over.add_child(wound)
	_show_options()
	set_process_input(playable)
	set_process_unhandled_input(playable)
	_status("Estratégia")


## A carta arrastada ou recem-lancada passa por cima do seu painel: ele se abre no contorno dela.
func _open_panel() -> void:
	var c := dragging if dragging != null else _launched
	_cut.set_shader_parameter("open", c != null)
	if c != null:
		var corners := PackedVector2Array()
		for p: Vector3 in Card.CORNERS:
			corners.append(rig.unproject_position(c.body.global_transform * p))
		_cut.set_shader_parameter("corner", corners)


## As opcoes so abrem quando o jogo espera por voce. Elas ficam no lugar da mao.
func open_menu(on: bool) -> void:
	if on and phase == Phase.BUSY:
		return
	if not on and menu.visible:
		_save()
		_samples += 1
		wound.stop()
		_face(true)
	selected = null
	if phase == Phase.STRATEGY:
		arena.clear_marks()
	menu.visible = on
	b_options.text = "Fechar" if on else "Opções"
	for node in [holder, panels[0], b_ready]:
		node.visible = not on


func _on_option(row: int, choice: int) -> void:
	match row:
		0: _restart(choice)
		1: set_view(choice)
		2: pick_versions(choice, landing)
		3: pick_versions(launch, choice)
		4: _sample_loss(choice)


## Outra cena comeca do zero.
func _restart(new_scene: int) -> void:
	scene = new_scene
	_save()
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


## Escolher como se perde vida mostra na hora: primeiro na Besta, depois em voce. Nenhuma vida sai.
func _sample_loss(choice: int) -> void:
	_samples += 1
	var mine := _samples
	wound.stop()
	_face(true)  # a amostra cortada pode ter deixado so os cacos
	loss = choice
	_show_options()
	_real_loss = false
	for side in [1, 0]:
		await wound.play(loss, side, false)
		if mine != _samples:
			return
		_face(true)
		await fx.wait(0.25)
		if mine != _samples:
			return


func _on_distance(who: int, value: float) -> void:
	away[who] = value
	if _stand_move != null:
		_stand_move.kill()
	_place_camera()


func _show_options() -> void:
	menu.show_values([scene, view, launch, landing, loss], away)


func _save() -> void:
	var file := ConfigFile.new()
	for k in ["scene", "view", "launch", "landing", "loss", "away"]:
		file.set_value("opcoes", k, get(k))
	file.save(SAVE)


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		for k in ["scene", "view", "launch", "landing", "loss", "away"]:
			set(k, file.get_value("opcoes", k, get(k)))
		if launch >= Throws.LAUNCHES.size():
			launch = 1  # guardada quando havia mais giros


func pick_versions(new_launch: int, new_landing: int) -> void:
	launch = new_launch
	landing = new_landing
	_show_options()


func _status(name: String) -> void:
	l_phase.text = "Turno %d · %s" % [turn, name]


func _sync() -> void:
	for side in 2:
		panels[side].lives = lives[side]
		panels[side].points = points[side]
	panels[0].hand = hand.size()
	panels[1].hand = foe_hand.size()


func _say(t: String, side := -1, time := 1.1) -> void:
	_toasts += 1
	var mine := _toasts
	toast.text = t
	toast.position.y = vs.y * TOAST_TABLE
	toast.color = Kit.ACCENT[side] if side >= 0 else Kit.CREAM
	toast.visible = true
	toast.pop(0.6)
	await fx.wait(time)
	if mine == _toasts:
		toast.visible = false


# ----------------------------------------------------------------------- mao

func _deck() -> void:
	for i in 6:
		var c := Card.new().setup(1, 0, 0)
		add_child(c)
		c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (i % 3 - 1) * 0.04) * Card.lying(false)).scaled(Vector3.ONE * Arena.PILE), Arena.DECK + Vector3.UP * _stack(i))
		c.spot = Arena.DECK
		c.lie_down(c.global_position.y)


## Altura de cada carta em um monte, contando de baixo.
func _stack(i: int) -> float:
	return 0.03 + i * 0.022


func _deal() -> void:
	var ranks: Array = script_ranks.get("hand", [])
	if ranks.is_empty():
		# Mao de teste: um As e uma magia, que nao vao ao campo.
		for i in 6:
			ranks.append(randi_range(1, 9))
		ranks.append_array([0, randi_range(10, 12)])
	_fill(ranks)
	_sync()
	await fx.wait(0.8)
	if not script_ranks.has("fight"):
		_strategy()


func _fill(ranks: Array) -> void:
	for r in ranks:
		var c := Card.new().setup(r, randi() % 4, 0)
		c.front = HAND_FRONT
		c.param("rim", 0.3)
		holder.add_child(c)
		c.position = Vector3(-1.6, -2.4, -HAND_DEPTH)
		c.scale = Vector3.ONE * HAND_SCALE
		hand.append(c)
	fx.sfx("card-flip", 1.0, -10.0)


## A mao da Besta: um leque fechado de costas entre o rosto e a mesa. Tocar nela abre as cartas lado a lado
## por alguns segundos. Carta revelada fica de frente.
func _foe_draws(count: int) -> void:
	for i in count:
		var c := Card.new().setup(randi_range(1, 9), randi() % 4, 1)
		c.conceal(true)
		c.param("rim", 0.3)
		c.enlarge(true, 0.0)
		c.peek = 1.0
		add_child(c)
		foe_hand.append(c)
		c.global_transform = _foe_xf(foe_hand.size() - 1, foe_hand.size())
		c.tween_param("reveal", 0.0, 1.0, 0.30, 0.03 * i)


func _foe_xf(i: int, n: int) -> Transform3D:
	var view_xf := _view_xf()
	var k := i - (n - 1) * 0.5
	var px := Vector2(540.0 + sin(k * FOE_FAN.y) * FOE_FAN.x, FOE_Y + (1.0 - cos(k * FOE_FAN.y)) * FOE_FAN.x)
	var roll := k * FOE_FAN.y
	if foe_open > 0.0:
		px = Vector2(540.0 + k * minf(FOE_CARD * 1.2, 900.0 / maxf(n - 1, 1)), FOE_Y + k * k * 1.4)
		roll = k * 0.028
	var depth := -(view_xf.affine_inverse() * Vector3(MIDDLE, 0, -Arena.HALF.y)).z - 0.2 - 0.03 * i
	var size := FOE_CARD * Rig.HALF * depth / 540.0
	return Transform3D((view_xf.basis * Basis(Vector3.BACK, -roll)).scaled(Vector3.ONE * size), view_xf * rig.at(Vector2(px.x, _ref(px.y)), depth))


## O toque nela vale no rosto e na mao.
func _on_foe(p: Vector2) -> bool:
	return absf(p.x - vs.x * 0.5) < (320.0 if foe_open > 0.0 else 150.0) and p.y > FACE_TOP - 10.0 and p.y < FOE_Y + 90.0


func _hand_xf(i: int) -> Transform3D:
	var n := hand.size()
	var k := i - (n - 1) * 0.5
	var step := minf(0.205, 1.36 / maxf(n - 1, 1))
	var half := Rig.HALF * HAND_DEPTH * vs.y / 1080.0
	var pos := Vector3(k * step, -half + 0.26 - k * k * 0.0075, -HAND_DEPTH + i * 0.012)
	var rot := -k * 0.035
	if hand[i] == selected:
		pos += Vector3(0, 0.13, 0.12)
		rot = 0.0
	return Transform3D(Basis(Vector3.BACK, rot), pos)


func _process(delta: float) -> void:
	_time += delta
	_pulse += minf(delta, 1.0 / 30.0)
	b_options.enabled = phase != Phase.BUSY
	var w := 1.0 - exp(-delta * 13.0)
	for i in hand.size():
		var c := hand[i]
		if c == dragging:
			_carry(c, delta)
		else:
			var xf := _hand_xf(i)
			c.position = c.position.lerp(xf.origin, w)
			c.quaternion = c.quaternion.slerp(xf.basis.get_rotation_quaternion(), w)
			c.scale = c.scale.lerp(Vector3.ONE * HAND_SCALE, w)
			c.body.scale = c.body.scale.lerp(Vector3.ONE, w)
			if c.bend() != 0.0:
				c.param("bend", move_toward(c.bend(), 0.0, delta * 2.0))
			c.forget()
	foe_open = maxf(0.0, foe_open - delta)
	for i in foe_hand.size():
		var peek: float = foe_hand[i].peek
		if peek != (0.0 if foe_open > 0.0 else 1.0):
			foe_hand[i].peek = move_toward(peek, 0.0 if foe_open > 0.0 else 1.0, delta * 6.0)
		foe_hand[i].global_transform = foe_hand[i].global_transform.interpolate_with(_foe_xf(i, foe_hand.size()), w)
	# A Besta acompanha com o olhar a carta que voce arrasta.
	if phase == Phase.STRATEGY:
		enemy.look(Vector2(drag_pos.x / vs.x * 2.0 - 1.0, 0.6) if dragging != null else Vector2(sin(_time * 0.7) * 0.25, 0.2))


## A carta vai colada no dedo: gira para o lado do puxao, estica e enverga com a velocidade. Sobre a mesa ela
## se deita e fica do tamanho do slot, que a puxa quando esta perto.
func _carry(c: Card, delta: float) -> void:
	var v := _velocity(drag_pos)
	var at := drag_pos + DRAG_LIFT
	for s in 3:
		var slot := rig.unproject_position(Arena.slot_pos(0, s))
		if _can(s) and at.distance_to(slot) < MAGNET:
			at = at.lerp(slot, 0.6 * (1.0 - at.distance_to(slot) / MAGNET))
			break
	var over := smoothstep(vs.y - 520.0, vs.y - 820.0, at.y)
	var depth := HAND_DEPTH - 0.32
	var slot_depth := -(rig.goal.affine_inverse() * Arena.slot_pos(0, 1)).z
	var quick := clampf(v.length() / FULL_FLICK, 0.0, 1.0)
	var lean := Quaternion(Vector3.RIGHT, -deg_to_rad(90.0 - VIEWS[view][0]) * 0.55 * over)
	var roll := clampf(-v.x * 0.00030, -1.3, 1.3)
	c.position = c.position.lerp(_screen_to_hand(at, depth), 1.0 - exp(-delta * 60.0))
	c.quaternion = c.quaternion.slerp(Quaternion(Vector3.BACK, roll) * lean, 1.0 - exp(-delta * 22.0))
	c.scale = c.scale.lerp(Vector3.ONE * lerpf(HAND_SCALE, 1.15 * depth / slot_depth, over), 1.0 - exp(-delta * 18.0))
	c.follow(rig.px_from(rig.global_transform, c.global_position), c.rotation.z, delta)  # sem o tremor da mesa
	c.stretch(1.0 - 0.10 * quick, 1.0 + 0.22 * quick)
	c.param("bend", clampf(-v.y / FULL_FLICK, -1.0, 1.0) * 0.22)
	# Puxao rapido deixa rastro, como no original.
	if quick > 0.30:
		if _tail.is_empty():
			_tail = [fx.ribbon(Kit.hot(0, 0.1), 0.08, 0.16), fx.ribbon(Kit.hot(0, 0.6), 0.05, 0.13)]
		for k in 2:
			_tail[k].add(c.global_transform * Vector3(k - 0.5, -0.5, 0))
	else:
		_drop_tail()


func _drop_tail() -> void:
	for r in _tail:
		r.finish()
	_tail.clear()


## Velocidade do dedo, em pixels por segundo, nos ultimos instantes. Dedo parado e zero.
func _velocity(p: Vector2) -> Vector2:
	var start := _pulse - FLICK_WINDOW
	var from := p
	var since := _pulse
	for i in range(_path.size() - 1, -1, -1):
		from = _path[i][1]
		since = maxf(_path[i][0], start)
		if _path[i][0] <= start:
			break
	return (p - from) / maxf(_pulse - since, 1.0 / 60.0)


## Slot em que a carta cai se for solta agora: o que esta debaixo dela ou, num puxao rapido para a mesa, o
## que esta na linha do puxao, sem precisar chegar la.
func _aim(p: Vector2, v: Vector2) -> int:
	var best := Arena.nearest_slot(_table_at(p + DRAG_LIFT), 0, 1.3)
	if v.length() < FLICK or v.y > -0.35 * v.length():
		return best
	var gap := INF
	for s in 3:
		var at := rig.unproject_position(Arena.slot_pos(0, s))
		var off := absf(p.x + v.x / v.y * minf(at.y - p.y, 0.0) - at.x)
		if _can(s) and off < gap:
			gap = off
			best = s
	return maxi(best, 0)


func _screen_to_hand(p: Vector2, depth: float) -> Vector3:
	return rig.at(Vector2(p.x - vs.x * 0.5 + 540.0, _ref(p.y)), depth)


## A carta de cima ganha o toque: a levantada primeiro, depois da direita para a esquerda.
func _hand_at(p: Vector2) -> Card:
	var order := hand.duplicate()
	order.reverse()
	if selected != null:
		order.erase(selected)
		order.push_front(selected)
	for c: Card in order:
		var local := c.transform.affine_inverse() * _screen_to_hand(p, -c.position.z)
		if absf(local.x) < Card.W * 0.5 and absf(local.y) < Card.H * 0.5 + 0.08:
			return c
	return null


func _table_at(p: Vector2) -> Vector3:
	var o := rig.project_ray_origin(p)
	var d := rig.project_ray_normal(p)
	return o + d * (-o.y / d.y) if d.y < -0.01 else Vector3(0, 0, 99)


# ------------------------------------------------------------------- entrada

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			press(e.position)
		elif e.canceled:
			if dragging != null:
				selected = null
			_let_go()
		else:
			release(e.position)


## O arraste e lido antes da interface: os botoes no caminho engoliriam o movimento.
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and pointer_down:
		drag(e.position)


func press(p: Vector2) -> void:
	pointer_down = true
	press_pos = p
	drag_pos = p
	_path = [[_pulse, p]]
	if menu.visible:
		open_menu(false)  # tocar na mesa fecha as opcoes
		pointer_down = false
		return
	if _on_foe(p):
		foe_open = FOE_OPEN
		fx.sfx("card-flip", 1.25, -12.0)
	if phase == Phase.SHOW:
		if _on_wheel(_table_at(p)):
			roll()
		pointer_down = false
		return
	if phase == Phase.PICK:
		picked = Arena.nearest_slot(_table_at(p), 0)
		return
	if phase != Phase.STRATEGY:
		return
	var c := _hand_at(p)
	if c != null:
		if c.playable():
			dragging = c
		else:
			_say("Ás e magias não entram neste protótipo", -1, 1.3)
	elif selected != null:
		var s := Arena.nearest_slot(_table_at(p), 0)
		if s >= 0:
			_try_place(selected, s)
		selected = null
		arena.clear_marks()


func drag(p: Vector2) -> void:
	drag_pos = p
	_path.append([_pulse, p])
	if _path.size() > 24:
		_path.pop_front()
	if dragging != null and p.distance_to(press_pos) > 24.0:
		selected = null
		_marks(_aim(p, _velocity(p)))


## A carta arrastada volta para a mao.
func _let_go() -> void:
	pointer_down = false
	if dragging != null:
		dragging = null
		_drop_tail()
		arena.clear_marks()


func release(p: Vector2) -> void:
	var c := dragging
	_let_go()
	if c == null:
		return
	if p.distance_to(press_pos) <= 24.0:
		selected = null if selected == c else c
		if selected != null:
			_marks(-1)
		return
	var v := _velocity(p)
	var s := _aim(p, v)
	if s >= 0 and phase == Phase.STRATEGY:
		_try_place(c, s, v.limit_length(FULL_FLICK) / FULL_FLICK)


func _can(s: int) -> bool:
	return field[0][s] == null or (extra[0][s] == null and not extra_used)


func _marks(only: int) -> void:
	for i in 3:
		arena.mark(0, i, 1.0 if _can(i) and (only < 0 or only == i) else 0.0)


func _try_place(c: Card, s: int, flick := Vector2.ZERO) -> void:
	if not _can(s):
		_say("Só 1 reforço por turno" if extra[0][s] == null else "Slot cheio", -1, 0.9)
		return
	hand.erase(c)
	var sideways: bool = field[0][s] != null
	extra_used = extra_used or sideways
	to_field(c, 0, s, sideways, [launch, landing], flick)
	_sync()


## Lanca a carta de onde ela esta ate o slot. "style" = versao de lancar e versao de chegar.
func to_field(c: Card, side: int, s: int, sideways: bool, style: Array, flick := Vector2.ZERO) -> void:
	(extra if sideways else field)[side][s] = c
	c.reparent(self)
	if side == 0:
		c.tween_param("rim", 0.3, 1.0, 0.12)
	c.spot = Arena.slot_pos(side, s)
	_flying += 1
	_update_ready()
	if side == 0:
		_launched = c
	await throws.play(c, slot_xf(side, s, sideways), style[0], style[1], flick)
	c.conceal(true)
	_flying -= 1
	if _launched == c:
		_launched = null
	if side == 0 and phase == Phase.STRATEGY:
		enemy.react()
	_update_ready()


## Onde a carta fica deitada. O reforco vai atravessado, na ponta da principal que esta virada para o dono.
func slot_xf(side: int, s: int, sideways: bool) -> Transform3D:
	var pos := Arena.slot_pos(side, s)
	if sideways:
		pos += Vector3(0, 0.05, 0.70 * Arena.toward(side))
	return Transform3D(Basis(Card.lying(false, sideways)).scaled(Vector3.ONE * (0.62 if sideways else 1.0)), pos)


func _update_ready() -> void:
	b_ready.enabled = phase == Phase.STRATEGY and _flying == 0 and opp_done and field[0].any(func(c): return c != null)


# --------------------------------------------------------------------- turno

func _strategy() -> void:
	phase = Phase.STRATEGY
	_status("Estratégia")
	opp_done = false
	extra_used = false
	if not script_ranks.has("hold"):
		_opponent()


func _opponent() -> void:
	await fx.wait(1.2)
	for i in 3:
		enemy.stay("look")
		await fx.wait(randf_range(0.5, 1.1))
		await foe_throws(randi_range(1, 9), i)
		await fx.wait(0.4)
	opp_done = true
	_update_ready()


func foe_throws(rank: int, slot: int) -> void:
	await enemy.calm()
	var style := [launch, landing]
	var c := Card.new().setup(rank, randi() % 4, 1)
	c.conceal(true)
	add_child(c)
	var given: Card = foe_hand.pop_at(randi() % foe_hand.size())
	given.tween_param("reveal", 1.0, 0.0, 0.14).tween_callback(given.queue_free)
	_sync()
	await enemy.wind_up(c, style[0])
	await to_field(c, 1, slot, false, style)


func _on_ready() -> void:
	if phase != Phase.STRATEGY or not b_ready.enabled:
		return
	selected = null
	arena.clear_marks()
	phase = Phase.BUSY
	_update_ready()
	_combat()


func _combat() -> void:
	_status("Combate")
	points = [0, 0]
	_sync()
	fx.sfx("phase-change", 1.0, -8.0)
	await _say("Combate", -1, 0.7)
	for round_i in 3:
		if (field[0] + field[1]).all(func(c): return c == null):
			break
		# Quem vira primeiro alterna a cada turno.
		var opp := -1
		if turn % 2 == 0:
			opp = _opp_pick(round_i)
			if opp >= 0:
				field[1][opp].hop(0.5, 0.35)
				await fx.wait(0.35)
		var mine := await _player_pick()
		if opp < 0:
			opp = _opp_pick(round_i)
		await _clash(mine, opp)
		if points.has(2):
			_status("Fim")
			await _lose_life(1 if points[0] == 2 else 0)
			break
	_status("Fim")
	await _end_turn()


func _opp_pick(round_i: int) -> int:
	if script_ranks.has("picks"):
		return script_ranks["picks"][round_i]
	var options := [0, 1, 2].filter(func(i): return field[1][i] != null)
	return options.pick_random() if not options.is_empty() else -1


## Com 2 cartas ou mais voce escolhe, e pode ser um slot vazio, que vale 1. Com menos, e automatico.
func _player_pick() -> int:
	var left := [0, 1, 2].filter(func(i): return field[0][i] != null)
	if left.size() < 2:
		await fx.wait(0.35)
		return left[0] if left.size() == 1 else -1
	picked = -1
	phase = Phase.PICK
	for i in 3:
		arena.mark(0, i, 1.0 if field[0][i] != null else 0.6)
	while picked < 0:
		await get_tree().process_frame
	phase = Phase.BUSY
	arena.clear_marks()
	return picked if field[0][picked] != null else -1


func _clash(mine: int, opp: int) -> void:
	var slots := [mine, opp]
	var cards := [null, null]
	var extras := [null, null]
	var totals := [1, 1]
	toast.visible = false
	for side in 2:
		var s: int = slots[side]
		if s < 0:
			continue
		cards[side] = field[side][s]
		extras[side] = extra[side][s]
		field[side][s] = null
		extra[side][s] = null
		totals[side] = cards[side].value() + (extras[side].value() if extras[side] != null else 0)
		for c: Card in [cards[side], extras[side]]:
			if c != null:
				c.pick_up()
	_stage(true)
	var decisive: bool = totals[0] != totals[1] and points[0 if totals[0] > totals[1] else 1] == 1
	var win := await combat.clash(cards, extras, totals, decisive)
	if win >= 0:
		points[win] += 1
		_sync()
		panels[win].pop(1.12)
	_stage(false)
	# Quem perdeu sai primeiro, e o reforco antes da principal: a vencedora fica no topo do monte.
	var top := maxi(win, 0)
	var leaving := [extras[1 - top], cards[1 - top], extras[top], cards[top]].filter(func(c): return c != null)
	for i in leaving.size():
		_bury(leaving[i], i, 0.30 if decisive else 0.0)
	if decisive:
		return  # a vida sai agora, sem esperar as cartas
	await fx.wait(0.12)  # o numero grande acaba de sair
	_say("Empate" if win < 0 else "%s vence: %d a %d" % [Kit.NAMES[win].capitalize(), totals[win], totals[1 - win]], win, 0.9)
	await fx.wait(0.43 + 0.07 * leaving.size())


## No golpe a camera se aproxima, a Besta se apaga, a mao e o seu painel descem e os botoes saem, para nada tapar a mesa.
func _stage(on: bool) -> void:
	_fighting = on
	enemy.appear(not on)
	foe_open = 0.0
	for c in foe_hand:
		c.tween_param("reveal", 1.0 if on else 0.0, 0.0 if on else 1.0, 0.16 if on else 0.30)
	if on:
		_give_room(false)
		rig.move(_fight_xf(), 0.36)
	else:
		rig.move(_view_xf(), 0.40, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
		_give_room(true)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_stage_move = tw
	for b: Plate in [b_options, b_ready]:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
		tw.tween_property(b, "modulate:a", 0.0 if on else 1.0, 0.14)
	tw.tween_property(holder, "position:y", (PANEL_FIGHT - PANEL) * Rig.HALF * HAND_DEPTH / 540.0 if on else 0.0, 0.25)
	tw.tween_property(panels[0], "position:y", vs.y - (PANEL_FIGHT if on else PANEL), 0.25)


## Voa para o descarte girando para um lado qualquer. "order" separa as que saem juntas: cada uma parte
## um pouco depois, sobe mais e passa por cima da anterior.
func _bury(c: Card, order: int, delay := 0.0) -> void:
	var height := _stack(grave.size())
	grave.append(c)
	c.spot = Arena.GRAVE
	if delay > 0.0:
		await fx.wait(delay)  # ela ainda esta caindo do golpe
	c.clean(0.40)
	c.param("rim", 1.0)
	c.front = Card.FLYING + 0.5 * order
	var p0 := c.global_position
	var q0 := c.global_transform.basis.get_rotation_quaternion()
	var s0 := c.global_transform.basis.get_scale().x
	var p1 := Arena.GRAVE + Vector3.UP * height
	var q1 := Quaternion(Vector3.UP, randf_range(-0.22, 0.22)) * Card.lying(true)
	var way := 1.0 if randf() < 0.5 else -1.0
	var tw := create_tween()
	tw.tween_interval(0.10 + 0.07 * order)
	tw.tween_method(func(t: float):
		var e := t * t * (3.0 - 2.0 * t)
		c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, TAU * way * (1.0 - e)) * q0.slerp(q1, e)).scaled(Vector3.ONE * lerpf(s0, Arena.PILE, e)), p0.lerp(p1, e) + Vector3.UP * sin(PI * t) * (0.6 + 0.4 * order)), 0.0, 1.0, 0.40)
	await tw.finished
	c.lie_down(height)


## O monte fica com as 12 ultimas e desce para a mesa.
func _trim_grave() -> void:
	while grave.size() > 12:
		grave.pop_front().queue_free()
	for i in grave.size():
		grave[i].rest = _stack(i)
		create_tween().tween_property(grave[i], "global_position:y", _stack(i), 0.2)


func _lose_life(side: int) -> void:
	if side == 1:
		_face(true)
		await fx.wait(0.14)  # o rosto dela volta antes de apanhar
	_real_loss = true
	var last: bool = lives[side] == 1
	await wound.play(loss, side, last)
	_face(not (last and side == 1))
	await fx.wait(1.5 if last else 0.25)


## O instante do golpe: a vida sai do painel junto com ele.
func _on_wound(side: int, last: bool) -> void:
	if not enemy.throwing():
		enemy.act("hurt" if side == 1 else "laugh")
	if side == 1:
		enemy.flash()
		if loss == 1:
			enemy.appear(false, 0.01)  # quem aparece agora sao os cacos
		elif last:
			enemy.appear(false, 0.45)
	else:
		for c in hand:
			c.position += Vector3(randf_range(-0.16, 0.16), randf_range(-0.22, -0.05), 0)
			c.rotate_z(randf_range(-0.35, 0.35))
	rig.shake(0.30 if last else 0.22, 0.45)
	fx.sfx("card-shatter", 0.7, -1.0)
	fx.sfx("besta-k", 0.8 if side == 1 else 1.1, -3.0)
	panels[side].pop(1.25)
	if not _real_loss:
		return
	fx.invert(Kit.hot(1 - side, 0.15), 0.05)
	lives[side] -= 1
	_sync()
	if last:
		fx.sfx("victory")
		_say("%s vence o duelo!" % Kit.NAMES[1 - side].capitalize(), 1 - side, 2.2)
	else:
		_say("%s perde 1 vida" % Kit.NAMES[side].capitalize(), 1 - side, 1.1)


## O rosto da Besta, que durante um golpe continua apagado. Os cacos ja o entregam inteiro.
func _face(on: bool) -> void:
	enemy.appear(on and not _fighting, 0.01 if loss == 1 else 0.12)


func _end_turn() -> void:
	var order := 0
	for side in 2:
		for s in 3:
			for row in [field, extra]:
				if row[side][s] != null:
					row[side][s].pick_up()
					_bury(row[side][s], order)
					row[side][s] = null
					order += 1
	points = [0, 0]
	_sync()
	await fx.wait(0.55 + 0.07 * order)
	_trim_grave()
	if lives.has(0):
		_face(true)
		lives = [3, 3]
		turn = 0
	turn += 1
	_foe_draws(8 - foe_hand.size())
	var ranks := []
	for i in 8 - hand.size():
		ranks.append(randi_range(1, 9))
	_fill(ranks)
	_sync()
	await fx.wait(0.4)
	_strategy()


# ---------------------------------------------------------------- cena cheia

## A mesa no caso mais apertado: torre, reforco, Monstro nos dois lados, carta oculta ao lado de revelada.
func _showcase() -> void:
	_fill([1, 5, 6, 8, 10, 11, 0, 9])
	for i in [2, 5]:
		foe_hand[i].conceal(false)
	_sync()
	_status("Spotlight")
	for i in 5:
		var c := Card.new().setup(randi_range(1, 9), i % 4, i % 2)
		add_child(c)
		grave.append(c)
		c.spot = Arena.GRAVE
		c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (i % 3 - 1) * 0.10) * Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * _stack(i))
		c.lie_down(c.global_position.y)
	await fx.wait(0.5)
	await _drop(4, 1, slot_xf(1, 0, false), false)
	await _drop(7, 1, slot_xf(1, 0, true), false)
	await _raise_tower(1, 1, [3, 3])
	await _drop(8, 1, _face_up(1, 2), true)
	await _drop(54, 1, _monster_xf(1), true)
	await _raise_tower(0, 0, [6, 6, 6])
	await _drop(9, 0, _face_up(0, 1), true)
	await _drop(2, 0, slot_xf(0, 1, true), false)
	await _raise_tower(0, 2, [2, 2, 2, 2])
	await _drop(54, 0, _monster_xf(0), true)
	await fx.wait(0.25)
	phase = Phase.SHOW
	roll([[7, true], [3, false], [10, true]])


func _face_up(side: int, slot: int) -> Transform3D:
	return Transform3D(Basis(Card.lying(true)), Arena.slot_pos(side, slot))


func _monster_xf(side: int) -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.MONSTER_SIZE), Arena.monster_pos(side))


## Uma carta cai no lugar dela. 54 = Coringa.
func _drop(rank: int, side: int, to: Transform3D, face_up: bool) -> Card:
	var c := Card.new().setup(rank, 0 if rank == 54 else randi() % 4, side)
	add_child(c)
	c.conceal(not face_up)
	c.front = Card.FLYING
	c.spot = Vector3(to.origin.x, Arena.CARD_Y, to.origin.z)
	var tw := create_tween()
	tw.tween_method(func(t: float): c.global_transform = to.translated(Vector3.UP * 1.6 * (1.0 - t * t)), 0.0, 1.0, 0.11)
	await tw.finished
	c.lie_down(to.origin.y)
	c.squash(1.10, 0.94)
	fx.sfx("card-play", randf_range(0.9, 1.1), -9.0)
	fx.sparks(24, Kit.hot(side, 0.2), {"from": to.origin, "radius": 0.5, "aim": Vector3.UP, "spread": 0.9, "speed": 3.0, "life": 0.30, "size": Vector2(0.022, 0.06)})
	return c


func _raise_tower(side: int, slot: int, ranks: Array) -> void:
	var cards: Array[Card] = []
	for i in ranks.size():
		cards.append(await _drop(ranks[i], side, Arena.tower_xf(side, slot, i, ranks.size()), true))
	for c in cards.slice(0, -1):
		c.bury_number()
	towers[side * 3 + slot] = cards
	var label := Label3D.new()
	label.font = Kit.FONT
	label.font_size = 160
	label.pixel_size = 0.30 / 160.0
	label.modulate = Kit.CREAM
	label.shaded = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 0
	add_child(label)
	# No campo, depois da ponta da torre que esta virada para o dono.
	var end := Arena.tower_xf(side, slot, ranks.size() - 1 if side == 0 else 0, ranks.size()).origin
	label.position = Vector3(end.x, 0.03, end.z + (Card.H * 0.5 + 0.24) * Arena.toward(side))
	totals[side * 3 + slot] = label
	_count_towers([])


## O Spotlight muda o que cada carta vale: o triplo ou so 1. Os totais das torres acompanham.
func _count_towers(numbers: Array) -> void:
	for z in towers:
		var sum := 0
		for c: Card in towers[z]:
			var worth := c.value()
			for n in numbers:
				if n[0] == c.value():
					worth = c.value() * 3 if n[1] else 1
			sum += worth
			c.param("tint", Color(Board.GOOD, 1.0) if worth > c.value() else Color(Board.BAD, 1.0) if worth < c.value() else Color(0, 0, 0, 0))
		if totals[z].text != "total %d" % sum:
			totals[z].text = "total %d" % sum
			totals[z].scale = Vector3.ONE * 1.6
			create_tween().tween_property(totals[z], "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_wheel(p: Vector3) -> bool:
	return absf(p.x) < Arena.SLOT_X * 1.4 and absf(p.z) < Arena.GAP


func roll(numbers := []) -> void:
	if numbers.is_empty():
		var all := range(2, 11)
		all.shuffle()
		for i in randi_range(1, 3):
			numbers.append([all[i], randf() < 0.5])
	phase = Phase.BUSY
	_count_towers([])
	arena.board.spin(numbers)
	fx.sfx("card-flip", 0.8, -6.0)
	await arena.board.settled
	fx.sfx("combat-win", 1.0, -8.0)
	_count_towers(numbers)
	phase = Phase.SHOW
