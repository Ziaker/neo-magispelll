extends Node3D
## A tela da partida, em rabisco: voce e o Mago, em primeira pessoa, contra a Besta.
##
## Quem manda e o motor de regras (scripts/core): a tela pede cada jogada a ele e mostra o que aconteceu. A Besta
## joga pela IA. Por enquanto o baralho so tem numerais, Ases e Valetes, e a Compra e automatica: as outras magias,
## o J da Besta, o Monstro e a fase de Compra esperam o visual deles.

enum View { HIGH, TILTED, LOW }
enum Phase { BUSY, STRATEGY, PICK }

const VIEW_NAMES := ["Alta", "Inclinada", "Baixa"]
## Inclinacao em graus, distancia ate a borda de ca, altura dela na tela, e altura e distancia do inimigo.
const VIEWS := [[54.0, 9.5, 1405.0, 368.0, 23.5], [37.0, 8.2, 1390.0, 400.0, 18.0], [21.0, 7.8, 1350.0, 520.0, 17.0]]
static var FIGHT_DEPTH := 6.0         ## distancia da camera ate o meio da mesa durante o golpe
static var HAND_DEPTH := 2.87
const HAND_SCALE := 0.36
const DEAL_PACK := 0.55          ## Compra: quanto o maco leva do baralho ate abrir
const DEAL_DROP := 1.20          ## e quando o seu leque comeca a descer para a mao
const HAND_FRONT := 1.9          ## nem caco voando perto da camera tapa a mao
const DRAG_LIFT := Vector2(0, -70)  ## a carta anda acima do dedo
const MAGNET := 170.0            ## a esta distancia, em pixels, o slot comeca a puxar a carta
const FLICK := 450.0             ## pixels por segundo: daqui para cima soltar e arremessar
const FULL_FLICK := 3500.0       ## puxao com forca total
const FLICK_WINDOW := 0.15       ## so o fim do gesto conta
const PANEL := 492.0             ## do topo do seu painel ate o pe da tela
const PANEL_FIGHT := 250.0       ## no golpe ele e a mao descem para dar palco
const TOAST_TABLE := 0.44        ## no meio da mesa (fracao da altura), sem tapar o rosto da Besta
const TOAST_LOW := 0.655         ## abaixo dos seus slots, quando e para tocar num deles
## Distancia de cada um ate o campo, em relacao a da visao escolhida.
const AWAY_ME := Vector2(0.90, 1.60)
const AWAY_FOE := Vector2(0.60, 1.80)
const SAVE := "user://opcoes.cfg"

var view := View.TILTED
var gear := [[1, 1], [1, 1]]     ## efeitos do Mago e da Besta: lancamento e chegada
var entrance := 0                ## e os universais: entrada da Magia Numeral
var font := 0                    ## e fonte
var launch: int:
	get:
		return gear[role(0)][0]
var landing: int:
	get:
		return gear[role(0)][1]
var _saves := true               ## nos roteiros de teste ninguem mexe nas opcoes do jogador
var _dresses := true             ## a tela de efeitos abre antes de cada partida
var loss := 0                    ## versao de perder vida
var away := [1.15, 1.8]          ## distancia escolhida: a sua e a da Besta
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
## A mao da Besta, sempre a vista abaixo do rosto: um leque fechado que se abre com o toque (da mesa nova).
const FOE_CARD := 78.0           ## largura da carta na mao da Besta, em pixels
const FOE_Y := 700.0             ## e a altura dela na tela
const FOE_FAN := Vector2(207.0, 0.105)  ## leque fechado: raio, em pixels, e o giro de uma carta para a outra
const SAVED := ["view", "gear", "entrance", "font", "loss", "away", "reactions", "pause", "pace", "only_seen"]
const SPELL_TEXT := {"Destruição de Reforço": ["Escolha um slot do oponente que ainda não lutou.", "O reforço dele é destruído."],
		"Revelação Forçada": ["Escolha 1 carta da mão do oponente.", "Se estiver oculta, ela é revelada.", "Se já estiver revelada, ela é descartada."],
	"Substituição Arcana": ["Troque a carta de um slot por uma numeral.", "A nova entra revelada.", "A antiga volta para a mão do dono do slot."]}
const FOE_OPEN := 4.0            ## segundos que ela fica aberta depois do toque
var foe_hand: Array[Card] = []
var foe_open := 0.0
var foe_face := 172.5            ## largura do rosto na tela, em pixels
var turn := 1
var phase := Phase.BUSY
var engine: MatchEngine
var ai: AiPlayer
var dragging: Card
var selected: Card
var fresh: Card                  ## a numeral ja escolhida para o Q levantado
var _lit := {}                   ## o que pode ser tocado agora -> como as regras o chamam
var _lit_for: Array              ## e para que escolha
var drag_pos := Vector2.ZERO
var press_pos := Vector2.ZERO
var pointer_down := false
var _path := []                  ## por onde o dedo passou: instante e lugar
var _held := {}                  ## cartas que o Carimbo leva
var _raised := {}                ## e as que ele copia, um pouco para fora da mao
var _model: Card                 ## a que o As copia, ou o J atinge, se for solto agora
var _spell: Node                 ## a magia que esta acontecendo, sua ou do oponente, no anuncio (Voice) ou no efeito (Runes)
var reactions := 0               ## reacoes de cada um por fase, na proxima partida; 0 = desligadas
var pause := 0                   ## segundos do aviso depois de cada magia; 0 = desligado
var pace := Pace.WAIT           ## o que o combate faz quando a escolha do slot seria automatica
var pacer: Pace
var numeral := Numeral.new()
var keywords := Keywords.new()
var only_seen := false          ## o glossario oculta as palavras que nao estao a vista
var _acting := false            ## o oponente esta no meio de uma jogada
var _round := 0                 ## conta as Estrategias: a IA de uma que ja acabou se cala
var _deals := {}                 ## cartas a caminho da mao na Compra: instante, ordem, quantas sao e de onde saem
var _pulse := 0.0                ## relogio do gesto: um engasgo do aparelho nao conta como dedo parado
var _tail: Array[Ribbon] = []
var picked := -1
var chosen := -1                 ## slot seu cuja carta foi tocada: os botoes dela estao abertos
var chosen_extra := false        ## a tocada foi o reforco
var swapping := -1               ## slot que espera a carta da mao que vai tomar o lugar
var grave: Array[Card] = []
var foe_mago := false            ## teste: o oponente joga com as magias do Mago, e voce com as da Besta
var script_ranks := {}           ## roteiro de gravacao: "hand" fixa a mao, "picks" os slots da Besta, "hold" a impede de jogar

var ui := CanvasLayer.new()
var panels: Array[Plate] = []
var b_options: Plate
var menu: Options
var b_glossary: Plate
var glossary: Glossary
var wound := Wound.new()
var _samples := 0                ## conta as amostras de perder vida: so a ultima continua
var _real_loss := false          ## falso quando e so amostra
var b_ready: Plate
var b_back: Plate
var b_swap: Plate
var l_phase: Plate
var toast: Plate
var foe_tag: Plate               ## "Pronta", ao lado do leque da Besta
var _foe_ready := false          ## ela ja bateu na mesa e espera o combate
var _toasts := 0                 ## conta os avisos: so o ultimo se esconde sozinho
var vs: Vector2
var _time := 0.0
var _flying := 0
var _coming_back := []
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
	_saves = not args.has("demo")
	if _saves:
		_load()
	view = int(args.get("view", view)) as View
	foe_mago = args.get("foe", "") == "mago"
	reactions = int(args.get("reactions", reactions))
	pause = int(args.get("pause", pause))
	for worn: Array in gear:
		worn[0] = int(args.get("launch", worn[0]))
		worn[1] = int(args.get("landing", worn[1]))
	font = int(args.get("fonte", font))
	numeral.entrance = entrance
	_dresses = args.get("demo", "efeitos") == "efeitos"
	if font > 0:
		Kit.use_font(font)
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
	sky.position.z = -70.0
	rig.add_child(sky)
	Arena.arrange(args.get("mesa", "1"))
	Rig.sit(args.get("persp", "longe"))
	foe_face = float(args.get("rosto", foe_face))
	if not Rig.seat.is_empty():
		HAND_DEPTH *= Rig.FAR
		FIGHT_DEPTH *= Rig.FAR
		Combat.DEPTH *= Rig.FAR  # senao o duelo fica atras das cartas da mesa
		Combat.RIVAL = 1.90
		Combat.CHAMP = 2.15
		Arena.AIR = 0.35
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
	add_child(numeral.setup(self))
	add_child(keywords.setup(self))
	_interface(not args.has("demo"))
	_arrange()
	get_viewport().size_changed.connect(_arrange)
	RenderingServer.frame_pre_draw.connect(_open_panel)
	if args.has("demo"):
		add_child(Demo.new().setup(self, args))
	elif OS.has_feature("windows") and not args.has("grava"):
		get_window().size = Vector2i(540, 960)
		get_window().move_to_center()
	_new_match()
	_status("Compra")
	_sync()
	await fx.warm_up()
	await _dress()
	_draw_phase(0.8)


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
	b_glossary.place(Rect2(vs.x - 270, 194, 250, 68))
	glossary.place(Rect2(20, vs.y - glossary.tall() - 20, vs.x - 40, glossary.tall()))
	menu.place(Rect2(20, vs.y - menu.tall() - 20, vs.x - 40, menu.tall()))
	wound.place(Rect2(Vector2.ZERO, vs))
	panels[0].place(Rect2(20, vs.y - (PANEL_FIGHT if _fighting else PANEL), 610, 80))
	l_phase.place(Rect2(vs.x - 430, 18, 410, 80))
	b_ready.place(Rect2(vs.x - 430, vs.y - PANEL, 410, 80))
	pacer.position = Vector2(82, vs.y - PANEL - 192)
	toast.place(Rect2(vs.x * 0.5 - 380, toast.position.y, 760, 104))
	foe_tag.place(Rect2(vs.x * 0.5 + 230, FOE_Y + 42.0 + (vs.y - 1920.0) * 0.5, 170, 60))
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
	enemy.room = Vector2(_ref(208.0), FOE_Y - 75.0) if on else Enemy.ANYWHERE


func _view_xf() -> Transform3D:
	if not Rig.seat.is_empty():
		return Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(Rig.seat[2])), Vector3(0, Rig.seat[0], Rig.seat[1]))
	var v: Array = VIEWS[view]
	var b := Basis(Vector3.RIGHT, -deg_to_rad(v[0]))
	return Transform3D(b, Vector3(0, 0, Arena.HALF.y) - b * rig.at(Vector2(540, v[2] + _tall() * 0.35), v[1] * away[0] * Arena.ZOOM))


## Quanto a tela passa de 1080 x 1920. A mesa desce para perto do seu painel.
func _tall() -> float:
	return maxf(0.0, vs.y - 1920.0)


## A mesma inclinacao da visao escolhida, mais perto e centrada no meio da mesa.
func _fight_xf() -> Transform3D:
	var b := Basis(Vector3.RIGHT, -deg_to_rad(VIEWS[view][0]))
	return Transform3D(b, b * -rig.at(Vector2(540, 1130), FIGHT_DEPTH))


## A Besta fica no vazio, bem alem da mesa, virada para a camera.
func _stand_xf() -> Transform3D:
	if not Rig.seat.is_empty():
		# Logo atras da borda de la, com o rosto na altura dos olhos de quem senta.
		var tip := Basis(Vector3.RIGHT, -deg_to_rad(Rig.seat[2] * 0.80))
		return Transform3D(tip, _view_xf() * rig.at(Vector2(540, FOE_Y - 85.0 - foe_face * 0.62), 11.4 * 310.0 / foe_face) - tip * enemy.anchor())
	var v: Array = VIEWS[view]
	var tilt := Basis(Vector3.RIGHT, -deg_to_rad(v[0] * 0.80))
	# A distancia dela e contada a partir do campo: afastar voce nao a traz para perto da mesa.
	var far: float = v[1] * away[0] * Arena.ZOOM + (v[4] - v[1]) * away[1]
	return Transform3D(tilt, _view_xf() * rig.at(Vector2(540, v[3] + _tall() * 0.05), far) - tilt * enemy.anchor())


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
	b_glossary = _plate("Glossário", 36, true)
	b_glossary.pressed.connect(func(): open_glossary(not glossary.visible))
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
	pacer = Pace.new()
	pacer.start(pace)
	pacer.changed.connect(_on_pace)
	ui.add_child(pacer)
	b_back = _plate("Devolver", 38, true)
	b_back.pressed.connect(_take_back)
	b_swap = _plate("Trocar", 38, true)
	b_swap.pressed.connect(_start_swap)
	_close_choice()
	panels[0].material = _cut
	b_ready.material = _cut
	toast = _plate("", 50)
	toast.visible = false
	foe_tag = _plate("Pronta", 30)
	foe_tag.color = Kit.ACCENT[1]
	foe_tag.visible = false
	var rows := [[3, "Perder vida", Wound.NAMES],
			[4, "Reações", ["Desligadas", "1", "2", "3"]], [5, "Pausa", ["Não", "1 s", "2 s", "3 s", "4 s", "5 s"]]]
	var distances := []
	if Rig.seat.is_empty():  # sentado a mesa, a camera e uma so
		rows.push_front([0, "Visão", VIEW_NAMES])
		distances = [["Você", AWAY_ME.x, AWAY_ME.y], ["Besta", AWAY_FOE.x, AWAY_FOE.y]]
	menu = Options.new().build(rows, distances)
	menu.visible = false
	menu.picked.connect(_on_option)
	menu.moved.connect(_on_distance)
	ui.add_child(menu)
	glossary = Glossary.new().build(keywords)
	glossary.visible = false
	glossary.only_seen = only_seen
	glossary.filtered.connect(func(on: bool) -> void:
		only_seen = on
		_save())
	ui.add_child(glossary)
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


## A carta arrastada, recem-lancada ou que volta para a mao passa por cima do seu painel: ele se abre no contorno dela.
func _open_panel() -> void:
	_coming_back = _coming_back.filter(func(c): return is_instance_valid(c) and c in hand and c != dragging and c.position.distance_to(_hand_xf(hand.find(c)).origin) > 0.05)
	var over := _coming_back.slice(-2)
	over.append_array(_deals.keys().filter(func(c): return is_instance_valid(c) and c.side == 0))
	over.append_array(_held.keys().filter(func(c): return is_instance_valid(c) and c.side == 0 and c.visible))
	over = over.slice(-11)
	if dragging != null or _launched != null:
		over.append(dragging if dragging != null else _launched)
	var corners := PackedVector2Array()
	for c: Card in over:
		for p: Vector3 in Card.CORNERS:
			corners.append(rig.unproject_position(c.body.global_transform * p))
	if _spell is Voice or _spell is Redraw:
		corners.append_array(_spell.cuts().slice(0, 48 - corners.size()))
	elif _spell != null and _spell.is_inside_tree():
		for mark: MeshInstance3D in _spell.flying().slice(0, 12 - over.size()):
			for p: Vector3 in Card.CORNERS:
				corners.append(rig.unproject_position(mark.global_transform * Vector3(p.x, signf(p.y) * 0.5, 0)))
	_cut.set_shader_parameter("open", corners.size() / 4)
	corners.resize(48)
	_cut.set_shader_parameter("corner", corners)


## As opcoes so abrem quando o jogo espera por voce. Elas ficam no lugar da mao.
func open_menu(on: bool) -> void:
	if on and (phase == Phase.BUSY or _spell is Voice):
		return
	if on:
		open_glossary(false)
	if not on and menu.visible:
		_save()
		_samples += 1
		wound.stop()
		_face(true)
	selected = null
	_close_choice()
	if phase == Phase.STRATEGY:
		arena.clear_marks()
	menu.visible = on
	b_options.text = "Fechar" if on else "Opções"
	for node in [holder, panels[0], b_ready]:
		node.visible = not on


## O glossario ocupa o mesmo lugar das opcoes: um fecha o outro.
func open_glossary(on: bool) -> void:
	if on == glossary.visible or on and (phase == Phase.BUSY or _spell is Voice):
		return
	if on:
		open_menu(false)
		glossary.open()
	else:
		glossary.visible = false
	b_glossary.text = "Fechar" if on else "Glossário"
	for node in [holder, panels[0], b_ready]:
		node.visible = not on


func _close_menus() -> void:
	if menu.visible:
		open_menu(false)
	open_glossary(false)


func _on_option(row: int, choice: int) -> void:
	match row:
		0: set_view(choice)
		3: _sample_loss(choice)
		4:
			reactions = choice
			_show_options()
			_say("Vale na próxima partida", -1, 1.6)
		5:
			pause = choice
			_show_options()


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
	menu.show_values([view, launch, landing, loss, reactions, pause], away)


func _save() -> void:
	if not _saves:
		return
	var file := ConfigFile.new()
	for k in SAVED:
		file.set_value("opcoes", k, get(k))
	file.save(SAVE)


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		var before := [file.get_value("opcoes", "launch", 1), file.get_value("opcoes", "landing", 1)]
		gear = [before.duplicate(), before]  # guardados quando valiam para os dois
		for k in SAVED:
			set(k, file.get_value("opcoes", k, get(k)))


func pick_versions(new_launch: int, new_landing: int, both := false) -> void:
	gear[role(0)] = [new_launch, new_landing]
	if both:
		gear[role(1)] = [new_launch, new_landing]
	_show_options()


func _status(name: String) -> void:
	l_phase.text = "Turno %d · %s" % [turn, name]


func _sync() -> void:
	for side in 2:
		panels[side].lives = lives[side]
		panels[side].points = points[side]
	# As que ainda estao no ar nao contam.
	panels[0].hand = hand.filter(func(c: Card): return not _deals.has(c)).size()
	panels[1].hand = foe_hand.filter(func(c: Card): return not _deals.has(c)).size()


func _say(t: String, side := -1, time := 1.1, y := TOAST_TABLE) -> void:
	_toasts += 1
	var mine := _toasts
	toast.text = t
	toast.position.y = vs.y * y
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
		c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (i % 3 - 1) * 0.04) * Card.lying(false)).scaled(Vector3.ONE * 0.76), Arena.DECK + Vector3.UP * _stack(i))
		c.spot = Arena.DECK
		c.lie_down(c.global_position.y)


## Altura de cada carta em um monte, contando de baixo.
func _stack(i: int) -> float:
	return 0.03 + i * 0.022


func _new_match() -> void:
	var config := MatchConfig.new()
	config.characters.assign(["besta", "mago"] if foe_mago else ["mago", "besta"])
	config.numerals_only = true  # e os Ases e Valetes
	config.reactions = reactions
	engine = MatchEngine.new(config)
	# A Magia Numeral da Besta ainda nao tem visual: so o Mago guarda cartas para a dele.
	ai = AiPlayer.new(engine, 1, {} if foe_mago else {"numeral_reserve_at": 99})
	if script_ranks.has("hand"):
		Demo.rig(engine, 0, script_ranks["hand"])
	turn = engine.state.turn
	lives = [engine.state.players[0].lives, engine.state.players[1].lives]
	points = [0, 0]


## Antes da partida o jogador equipa os efeitos.
func _dress() -> void:
	if _dresses:
		var screen := Gear.new().setup(self)
		add_child(screen)
		await screen.done
		screen.queue_free()


## Quem joga daquele lado: 0 = Mago, 1 = Besta.
func role(side: int) -> int:
	return 1 - side if foe_mago else side


func wear_font(i: int) -> void:
	font = i
	Kit.use_font(i)
	for c in get_tree().get_nodes_in_group("cards"):
		(c as Card).param("atlas", Kit.ATLAS)
	numeral.text.font = Kit.FONT
	menu.wear_font()
	glossary.wear_font()


## Compra automatica: os dois enchem a mao e a Estrategia comeca.
func _draw_phase(time: float) -> void:
	for p in 2:
		engine.apply({"type": "draw", "player": p, "count": PlayerState.BASE_HAND_LIMIT})
		engine.apply({"type": "ready", "player": p, "value": true})
	_status("Compra")
	var had := [hand.size(), foe_hand.size()]
	_foe_draws(engine.state.players[1].hand.size() - foe_hand.size())
	for i in range(had[1], foe_hand.size()):  # sob a Visao Arcana elas ja chegam reveladas
		var card := engine.state.players[1].hand[i - foe_hand.size()]
		if card.revealed:
			_unmask(foe_hand[i], card)
			foe_hand[i].revealed = true
			foe_hand[i].conceal(false)
	_fill(engine.state.players[0].hand.filter(func(card: CardData): return hand.all(func(c: Card): return c.id != card.id)))
	time = maxf(time, deal(hand.size() - had[0], foe_hand.size() - had[1]))
	_sync()
	await fx.wait(time)
	if not script_ranks.has("fight"):
		_strategy()


## As ultimas "mine" da sua mao e as ultimas "foes" da dela saem do baralho em um maco so. O seu abre em leque diante
## de voce, vira uma carta apos a outra e desce para a mao; o dela abre ja no lugar. Devolve quanto isso dura.
func deal(mine: int, foes: int) -> float:
	var last := 0.0
	for side in 2:
		var row: Array[Card] = hand if side == 0 else foe_hand
		var n: int = mine if side == 0 else foes
		for o in n:
			var i := row.size() - n + o
			var c := row[i]
			var top := Transform3D(Basis(Card.lying(false)).scaled(Vector3.ONE * 0.76), Arena.DECK + Vector3.UP * (_stack(6) + 0.02 * (n - o)))
			var end: float = DEAL_DROP + 0.03 * o + 0.42 if side == 0 else DEAL_PACK + 0.34
			_deals[c] = {"t0": _time, "o": o, "n": n, "from": rig.goal.affine_inverse() * top, "end": end, "heard": false}
			c.front = HAND_FRONT if side == 0 else Card.FLYING
			last = maxf(last, end + 0.15)
			_deal_step(c, i)
	if last > 0.0:
		fx.sfx("card-play", 1.1, -12.0)
	return last


func _deal_step(c: Card, i: int) -> void:
	var d: Dictionary = _deals[c]
	var t: float = _time - d.t0
	var landed: bool = t >= d.end
	c.param("bend", 0.0)
	if c.side == 0:
		var goal := _hand_xf(i).scaled_local(Vector3.ONE * HAND_SCALE)
		c.transform = goal if landed else _deal_mine(c, d, t, goal)
	else:
		var goal := rig.goal.affine_inverse() * _foe_xf(i, foe_hand.size())
		c.global_transform = rig.goal * (goal if landed else _deal_foe(d, t, goal))
	if landed:
		_deals.erase(c)
		c.front = HAND_FRONT if c.side == 0 else 0.0
		_sync()


func _deal_mine(c: Card, d: Dictionary, t: float, goal: Transform3D) -> Transform3D:
	var k: float = d.o - (d.n - 1) * 0.5
	var depth: float = HAND_DEPTH - 0.02 * Rig.FAR * (d.o + 1)
	var wide := HAND_SCALE / HAND_DEPTH * 0.95
	# De costas, e vira com a borda esquerda para a frente: assim ela nao fura a vizinha.
	var pack := [Vector2(540 + 2.0 * k, 1200 - 3.0 * k), depth, wide, Quaternion(Vector3.UP, PI - 0.0005)]
	var step := minf(112.0, 700.0 / maxf(d.n - 1, 1))
	var open := [Vector2(540 + k * step, 1200 + k * k * 5.0), depth, wide, Quaternion(Vector3.BACK, -k * 0.055)]
	if t < DEAL_PACK:
		var u := smoothstep(0.0, DEAL_PACK, t)
		c.param("bend", 0.12 * sin(PI * u))
		return _bow(_seen(d.from), pack, Vector2(20, -420), Vector2(-160, -300), u, u)
	var drop: float = DEAL_DROP + 0.03 * d.o
	if t < drop:
		var flip := smoothstep(0.0, 0.26, t - DEAL_PACK - 0.07 - 0.04 * d.o)
		if flip > 0.0 and not d.heard:
			d.heard = true
			fx.sfx("card-flip", 0.95 + 0.04 * d.o, -11.0)
		c.param("bend", 0.10 * sin(PI * flip))
		return _bow(pack, open, Vector2(k * step * 0.33, 0), Vector2(-k * step * 0.33, 0), smoothstep(0.0, 0.30, t - DEAL_PACK), flip)
	var u := smoothstep(0.0, 0.42, t - drop)
	return _bow(open, _seen(goal), Vector2(0, -50), Vector2(0, -170), u, u)


func _deal_foe(d: Dictionary, t: float, goal: Transform3D) -> Transform3D:
	var place := _seen(goal)
	var pack := [Vector2(540, FOE_Y), place[1], place[2], Quaternion.IDENTITY]
	if t < DEAL_PACK:
		var u := smoothstep(0.0, DEAL_PACK, t)
		return _bow(_seen(d.from), pack, Vector2(-60, -300), Vector2(-260, -160), u, u)
	var u := smoothstep(0.0, 0.34, t - DEAL_PACK)
	return _bow(pack, place, Vector2.ZERO, Vector2.ZERO, u, u)


## Uma pose como a tela a ve: lugar em pixels, profundidade, largura a um metro e giro.
func _seen(xf: Transform3D) -> Array:
	return [rig.px_from(Transform3D.IDENTITY, xf.origin), -xf.origin.z, xf.basis.x.length() / -xf.origin.z, xf.basis.get_rotation_quaternion()]


## Entre as poses "a" e "b", pela curva com os desvios "ha" e "hb". "u" leva o lugar e "turn", o giro.
func _bow(a: Array, b: Array, ha: Vector2, hb: Vector2, u: float, turn: float) -> Transform3D:
	var px: Vector2 = (a[0] as Vector2).bezier_interpolate(a[0] + ha, b[0] + hb, b[0], u)
	var depth: float = 1.0 / lerpf(1.0 / a[1], 1.0 / b[1], u)
	var from: Quaternion = a[3]
	var to: Quaternion = b[3]
	var q := from.slerp(to, turn)
	if to.angle_to(Quaternion.IDENTITY) < 0.6:
		# Todas viram pelo mesmo caminho e so depois se inclinam: o maco nao se desfaz.
		q = from.slerp(Quaternion.IDENTITY, turn) * Quaternion.IDENTITY.slerp(to, turn)
	return Transform3D(Basis(q).scaled(Vector3.ONE * lerpf(a[2], b[2], u) * depth), rig.at(px, depth))


func _fill(cards: Array) -> void:
	if cards.is_empty():
		return
	for card: CardData in cards:
		var face := Card.face_of(card.rank, card.suit)
		var c := Card.new().setup(face[0], face[1], 0)
		c.id = card.id
		c.revealed = card.revealed
		c.front = HAND_FRONT
		c.param("rim", 0.3)
		holder.add_child(c)
		c.position = Vector3(-1.6, -2.4, -HAND_DEPTH)
		c.scale = Vector3.ONE * HAND_SCALE
		hand.append(c)
	fx.sfx("card-flip", 1.0, -10.0)


## A tela nao sabe que cartas a Besta tem.
func _foe_draws(count: int) -> void:
	for i in count:
		var c := Card.new().setup(1, 0, 1)
		c.conceal(true)
		c.param("rim", 0.3)
		add_child(c)
		foe_hand.append(c)
		c.global_transform = _foe_xf(foe_hand.size() - 1, foe_hand.size())


## Lugar da carta "i" de "n" na mao dela, logo atras da borda de la da mesa.
func _foe_xf(i: int, n: int) -> Transform3D:
	var view_xf := _view_xf()
	var k := i - (n - 1) * 0.5
	var px := Vector2(540.0 + sin(k * FOE_FAN.y) * FOE_FAN.x, FOE_Y + (1.0 - cos(k * FOE_FAN.y)) * FOE_FAN.x)
	var roll := k * FOE_FAN.y
	if foe_open > 0.0:
		px = Vector2(540.0 + k * minf(FOE_CARD * 1.2, 900.0 / maxf(n - 1, 1)), FOE_Y + k * k * 1.4)
		roll = k * 0.028
	var depth := -(view_xf.affine_inverse() * Vector3(0, 0, -Arena.HALF.y)).z - 0.2 - 0.03 * i
	var size := FOE_CARD * Rig.HALF * depth / 540.0
	return Transform3D((view_xf.basis * Basis(Vector3.BACK, -roll)).scaled(Vector3.ONE * size), view_xf * rig.at(px, depth))


func _hand_xf(i: int) -> Transform3D:
	var n := hand.size()
	var k := i - (n - 1) * 0.5
	var step := minf(0.205, 1.36 / maxf(n - 1, 1))
	var half := Rig.HALF * HAND_DEPTH * vs.y / 1080.0
	var pos := Vector3(k * step, -half + 0.36 - k * k * 0.0075, -HAND_DEPTH + i * 0.012 * Rig.FAR)
	var rot := -k * 0.035
	pos.y += (0.082 + k * k * 0.0030) * numeral.raised(hand[i])
	if hand[i] == selected:
		pos += Vector3(0, 0.13, 0.12)
		rot = 0.0
	return Transform3D(Basis(Vector3.BACK, rot), pos)


func _process(delta: float) -> void:
	_time += delta
	_pulse += minf(delta, 1.0 / 30.0)
	b_options.enabled = phase != Phase.BUSY
	b_glossary.enabled = b_options.enabled
	var w := 1.0 - exp(-delta * 13.0)
	for i in hand.size():
		var c := hand[i]
		if _held.has(c):
			continue
		if _deals.has(c):
			_deal_step(c, i)
		elif c == dragging and not (_seeks(c) and drag_pos.distance_to(press_pos) <= 24.0):  # um toque nao a tira da mao
			if _seeks(c):
				_seek(c, delta)
			elif launch == 1:
				_hold(c, i, delta)
			else:
				_carry(c, delta)
		else:
			var xf := _hand_xf(i)
			if c == _model or c == fresh or _raised.has(c):
				xf.origin.y += 0.05
			c.position = c.position.lerp(xf.origin, w)
			c.quaternion = c.quaternion.slerp(xf.basis.get_rotation_quaternion(), w)
			c.scale = c.scale.lerp(Vector3.ONE * HAND_SCALE, w)
			c.body.scale = c.body.scale.lerp(Vector3.ONE, w)
			if c.bend() != 0.0:
				c.param("bend", move_toward(c.bend(), 0.0, delta * 2.0))
			c.forget()
	foe_open = maxf(0.0, foe_open - delta)
	_light()
	if _casts(selected) or (_redraws(selected) and _lit.keys().any(func(c: Card): return c in foe_hand)) or (_spell is Voice and _spell.side == 0):
		foe_open = maxf(foe_open, 0.5)  # com o J levantado, da para escolher a carta dela
	foe_tag.visible = _foe_ready and foe_open == 0.0  # o leque aberto usa o mesmo lugar
	for i in foe_hand.size():
		if _held.has(foe_hand[i]):
			continue
		if _deals.has(foe_hand[i]):
			_deal_step(foe_hand[i], i)
			continue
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
	var depth := HAND_DEPTH - 0.32 * Rig.FAR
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


## O As e o J acompanham o dedo por toda a tela, a procura de uma carta. O leque da Besta se abre para o J.
func _seek(c: Card, delta: float) -> void:
	var now := _seen(c.transform)
	var w := 1.0 - exp(-delta * 30.0)
	var to := _seek_px(drag_pos)
	var px: Vector2 = now[0].lerp(to, w)
	var roll := clampf((now[0].x - to.x) * 0.0022, -0.30, 0.30)
	var q: Quaternion = now[3].slerp(Quaternion(Vector3.BACK, roll), 1.0 - exp(-delta * 16.0))
	var depth: float = lerpf(now[1], HAND_DEPTH - 0.20 * Rig.FAR, w)
	c.transform = Transform3D(Basis(q).scaled(Vector3.ONE * lerpf(now[2], HAND_SCALE / HAND_DEPTH * (0.95 if _casts(c) else 1.12), w) * depth), rig.at(px, depth))
	if _casts(c) and px.y < 1300.0:
		foe_open = maxf(foe_open, 0.5)


func _seek_px(p: Vector2) -> Vector2:
	return Vector2(p.x - vs.x * 0.5 + 540.0, _ref(p.y)) + Vector2(0, -90)


## A carta sua, da mao ou da mesa, que esta debaixo do As.
func _model_at(px: Vector2, ace: Card) -> Card:
	var best: Card = null
	var gap := 190.0
	for c: Card in hand + field[0]:
		if c == null or c == ace or not c.playable() or _held.has(c) or _raised.has(c) or not (c in hand or c.is_in_group("field")):
			continue
		var off := px.distance_to(rig.px_from(Transform3D.IDENTITY, c.position) if c in hand else rig.to_px(c.global_position))
		if off < gap:
			gap = off
			best = c
	return best


## O J do Mago e a unica magia que ja vai a mesa.
func _casts(c: Card) -> bool:
	return c != null and c.side == 0 and c.rank == 10 and engine.state.players[0].character == "mago"


## O K do Mago e do Combate: entra enquanto o jogo espera por voce.
func _breaks(c: Card) -> bool:
	return c != null and c.side == 0 and c.rank == 12 and engine.state.players[0].character == "mago"


## O Q pede duas escolhas, e as duas sao por toque.
func _redraws(c: Card) -> bool:
	return c != null and c.side == 0 and c.rank == 11 and engine.state.players[0].character == "mago"


## Com o Q levantado, acende so o que se pode tocar: primeiro as numerais, depois as cartas dos slots. Com o K, os reforcos.
func _light() -> void:
	var on := _redraws(selected) and _spell == null and phase == Phase.STRATEGY
	if fresh != null and not (on and (fresh in hand or fresh in foe_hand)):
		fresh = null
	var king := dragging if _breaks(dragging) else selected
	var breaking := _breaks(king) and _spell == null and phase == Phase.PICK
	var key := [king if on or breaking else null, fresh, engine.events.size(), _held.size(), _raised.size(), _flying]
	if key == _lit_for:
		return
	_lit_for = key
	var next := {}
	if on:
		for option in engine.rules_of(0).magic_options(engine, 0, engine.state.players[0].find_in_hand(selected.id)):
			if engine.check(option.merged({"type": "magic", "player": 0, "card": selected.id})) != "":
				continue
			if fresh == null:
				for c: Card in hand + foe_hand:
					if c.id == int(option.numeral) and not _held.has(c) and not _raised.has(c):
						next[c] = c.id
			elif fresh.id == int(option.numeral):
				var c: Card = field[option.target_player][option.slot]
				if c != null and c.is_in_group("field"):
					next[c] = option
	if breaking:
		for option in engine.rules_of(0).magic_options(engine, 0, engine.state.players[0].find_in_hand(king.id)):
			if engine.check(option.merged({"type": "magic", "player": 0, "card": king.id})) == "":
				next[_prop(1, option.slot)] = option
	for c in _lit:
		if is_instance_valid(c) and not next.has(c):
			c.tween_param("glow", 0.5, 0.0, 0.12)
	for c: Card in next:
		if not _lit.has(c):
			c.tween_param("glow", 0.0, 0.5, 0.2)
	_lit = next


## Um toque com o Q levantado: a numeral, depois o slot. Falso quando o toque nao era para ele.
func _touch_redraw(p: Vector2, c: Card) -> bool:
	if fresh != null:
		for side in 2:
			var s := Arena.nearest_slot(_table_at(p), side)
			if c == null and s >= 0 and _lit.has(field[side][s]):
				_redraw_by_hand(selected, fresh, side, s)
				return true
		if c == fresh:
			fresh = null
			return true
	var pick := c if c != null else _prey_at(_seek_px(p) + Vector2(0, 90))
	if fresh == null and _lit.has(pick):
		fresh = pick
		_say("Escolha o slot", -1, 1.3, TOAST_LOW)
		return true
	if fresh != null and pick != null and (pick in hand or pick.revealed) and pick.playable():
		fresh = pick
		return true
	return false


func _redraw_by_hand(magic: Card, numeral: Card, own: int, slot: int) -> void:
	selected = null
	fresh = null
	_light()
	toast.visible = false
	await _redraw({"type": "magic", "player": 0, "card": magic.id, "target_player": own, "slot": slot, "numeral": numeral.id}, magic, numeral)


## O que o K acerta neste slot: o reforco ou, se ele so tem marcador, a principal.
func _prop(side: int, slot: int) -> Card:
	return extra[side][slot] if extra[side][slot] != null else field[side][slot]


## O reforco aceso sob o dedo ou, no arraste, sob a carta.
func _prop_at(p: Vector2) -> Card:
	var best: Card = null
	var gap := 170.0
	for c: Card in _lit:
		for at: Vector2 in [_seek_px(p) + Vector2(0, 90), _seek_px(p) + Vector2(0, -140)] if dragging != null else [_seek_px(p) + Vector2(0, 90)]:
			var off := at.distance_to(rig.to_px(c.global_position))
			if off < gap:
				gap = off
				best = c
	return best


func _break_by_hand(magic: Card, slot: int) -> void:
	selected = null
	_set_model(null)
	_light()
	toast.visible = false
	await _break({"type": "magic", "player": 0, "card": magic.id, "slot": slot}, magic)


## O K do oponente.
func foe_breaks(action: Dictionary) -> void:
	await enemy.calm()
	await _break(action, _foe_card(int(action.card)))


## O K nos dois sentidos: anuncio com o reforco como alvo e, se ninguem o anular, o Enxame.
func _break(action: Dictionary, magic: Card) -> void:
	var own := 1 - magic.side
	var slot := int(action.slot)
	var prey := _prop(own, slot)
	var since := engine.events.size()
	var error := engine.apply(action) if _spell == null else "busy"
	if error != "":
		if magic.side == 1:
			push_error("jogada recusada (%s): %s" % [error, action])
		return
	pacer.close()
	if magic.side == 1:
		magic.become(engine.events[since].cards[0].label)
		if menu.visible or glossary.visible:
			_close_menus()  # voce pode precisar reagir
	if not await _announce(magic, prey, engine.events[since].name):
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "reinforcement_destroyed")[0]
	var burst: Card = extra[own][slot]
	if burst != null:
		burst.become(event.cards[0].label)
		extra[own][slot] = null
	_spell = Swarm.new()
	_flying += 1
	_update_ready()
	await _spell.play(self, magic, burst, field[own][slot])
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## O Q do oponente.
func foe_redraws(action: Dictionary) -> void:
	await enemy.calm()
	while not field[action.target_player][action.slot].is_in_group("field"):
		await get_tree().process_frame  # a carta do slot ainda esta chegando nele
	var id := int(action.numeral)
	var mine := hand.filter(func(c: Card): return c.id == id)
	var magic := _foe_card(int(action.card))
	await _redraw(action, magic, mine[0] if not mine.is_empty() else _foe_card(id, magic))


## O Q nos dois sentidos: anuncio com a carta do slot como alvo e, se ninguem o anular, o Redesenho.
func _redraw(action: Dictionary, magic: Card, numeral: Card) -> void:
	var own := int(action.get("target_player", action.player))
	var slot := int(action.slot)
	var old: Card = field[own][slot]
	var since := engine.events.size()
	var error := engine.apply(action) if _spell == null else "busy"
	if error != "":
		if magic.side == 1:
			push_error("jogada recusada (%s): %s" % [error, action])
		return
	if magic.side == 1:
		magic.become(engine.events[since].cards[0].label)
		if menu.visible or glossary.visible:
			_close_menus()  # voce pode precisar reagir
		_let_go()
		selected = null
		_close_choice()
		arena.clear_marks()
	_raised[numeral] = true  # ninguem a pega ate o fim
	numeral.param("prey", Color(Kit.hot(magic.side, 0.15), 1.0))
	var goes := await _announce(magic, old, engine.events[since].name)
	numeral.param("prey", Color(0, 0, 0, 0))
	_raised.erase(numeral)
	if not goes:
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "card_swapped")[0]
	numeral.id = int(event.cards[0].id)
	numeral.become(event.cards[0].label)
	if own == 1:
		old.id = int(event.returned[0].id) if old.revealed else -1
		if old.revealed:
			old.become(event.returned[0].label)
	_flying += 1
	_update_ready()
	_spell = Redraw.new()
	await _spell.play(self, magic, numeral, old, own, slot)
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## O As e o J nao vao a mesa: procuram outra carta.
func _seeks(c: Card) -> bool:
	return c.raw_ace() or _casts(c) or (_breaks(c) and phase == Phase.PICK)


## A carta da mao da Besta mais perto deste ponto da tela.
func _prey_at(px: Vector2) -> Card:
	var best: Card = null
	var gap := 170.0
	for i in foe_hand.size():
		var c := foe_hand[i]
		if _held.has(c) or _deals.has(c):
			continue
		var off := px.distance_to(rig.to_px(_foe_xf(i, foe_hand.size()).origin))
		if off < gap:
			gap = off
			best = c
	return best


## O J revela a carta escolhida ou, se ela ja esta revelada, a descarta.
func _cast(magic: Card, prey: Card) -> void:
	_model = null
	selected = null
	prey.param("glow", 0.0)
	var id := prey.id
	if id < 0:  # oculta, para a tela, pode ser qualquer uma das que ela ainda nao conhece
		var known := foe_hand.map(func(c: Card): return c.id)
		id = engine.state.players[1].hand.filter(func(c: CardData): return not known.has(c.id)).pick_random().id
	var since := engine.events.size()
	if _spell != null or engine.apply({"type": "magic", "player": 0, "card": magic.id, "target": id}) != "":
		return
	var burns := prey.revealed
	if not await _announce(magic, prey, engine.events[since].name):
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == ("cards_discarded" if burns else "cards_revealed"))[0]
	prey.id = id
	prey.become(event.cards[0].label)
	await _runes(magic, prey, burns)


## O J do oponente contra a sua mao.
func foe_casts(action: Dictionary) -> void:
	await enemy.calm()
	var since := engine.events.size()
	var error := engine.apply(action)
	if error != "":
		push_error("jogada recusada (%s): %s" % [error, action])
		return
	var prey: Card = hand.filter(func(c: Card): return c.id == int(action.target))[0]
	var magic := _foe_card(int(action.card))
	magic.become(engine.events[since].cards[0].label)
	if menu.visible or glossary.visible:
		_close_menus()  # elas ficam no lugar da mao, e voce pode precisar reagir
	_let_go()
	selected = null
	_close_choice()
	arena.clear_marks()
	if not await _announce(magic, prey, engine.events[since].name):
		return
	_raised[prey] = true  # ninguem a pega ate as runas acabarem
	await _runes(magic, prey, prey.revealed)
	_raised.erase(prey)


## Anuncio, alvo, aviso com timer e reacao. Falso quando a magia foi anulada: as duas cartas ja estao no Cemiterio.
func _announce(magic: Card, prey: Card, title: String) -> bool:
	var voice := Voice.new()
	voice.game = self
	_spell = voice
	_flying += 1
	_update_ready()
	add_child(voice)
	await voice.announce(magic.side, magic, title, SPELL_TEXT[title])
	voice.aside = prey.is_in_group("field")
	if magic.side == 0 or voice.aside:
		await voice.open_target()
	await voice.pick(prey)
	if pause > 0:
		await voice.pause(pause)
	var reply: Card = null
	if not engine.state.pending.is_empty():
		reply = await _reaction(voice, 1 - magic.side)
	if reply != null:
		await voice.react(reply)
		voice.leave()
		_spell = null
	else:
		voice.release()
	_flying -= 1
	_update_ready()
	return reply == null


## Os tres segundos de quem pode reagir. A Besta decide sozinha; voce toca na carta acesa.
func _reaction(voice: Voice, who: int) -> Card:
	var action := {"type": "pass", "player": who}
	var reply: Card = null
	if who == 1:
		if script_ranks.has("react"):
			action = {"type": "react", "player": 1, "card": engine.reaction_cards(1)[0].id}
		elif not script_ranks.has("pass"):
			action = ai.decide()
		if action.type == "react":
			reply = _foe_card(int(action.card))
			get_tree().create_timer(randf_range(0.6, 1.6)).timeout.connect(func(): voice.answered.emit(reply))
		await voice.ask([])
	else:
		var able := engine.reaction_cards(0).map(func(c: CardData): return c.id)
		reply = await voice.ask(hand.filter(func(c: Card): return able.has(c.id)))
		if reply != null:
			action = {"type": "react", "player": 0, "card": reply.id}
	var since := engine.events.size()
	var error := engine.apply(action)
	if error != "":
		push_error("reacao recusada (%s): %s" % [error, action])
		return null
	if reply != null:
		reply.become(engine.events[since].cards[0].label)
	return reply


func _runes(magic: Card, prey: Card, burns: bool) -> void:
	prey.revealed = true
	_spell = Runes.new()
	_held[magic] = _spell
	_sync()
	_flying += 1
	_update_ready()
	await _spell.play(self, magic, prey, burns)
	_held.erase(prey)
	_spell = null
	_flying -= 1
	_update_ready()


func _set_model(c: Card) -> void:
	if c == _model:
		return
	if _model != null:
		_model.tween_param("glow", 0.7, 0.0, 0.10)
	_model = c
	if c != null:
		c.tween_param("glow", 0.0, 0.7, 0.10)


## O As copia o valor de "ref". Pelas regras os dois ficam revelados.
func _copy(ace: Card, ref: Card) -> void:
	_model = null
	selected = null
	arena.clear_marks()
	if engine.apply({"type": "ace", "player": 0, "card": ace.id, "target": ref.id}) != "":
		ref.param("glow", 0.0)
		return
	await _stamp(ace, ref, field[0].find(ref), ref.value())


func _stamp(ace: Card, ref: Card, slot: int, value: int) -> void:
	var hidden := not ref.revealed and (slot >= 0 or ref.side == 1)
	ace.copied = value
	ace.revealed = true
	ref.revealed = true
	var stamp := Stamp.new()
	_held[ace] = stamp
	if ref.side == 1:
		_held[ref] = stamp
	else:
		_raised[ref] = true
	_flying += 1
	_update_ready()
	await stamp.play(self, ace, ref, slot, hidden)
	_held.erase(ace)
	_held.erase(ref)
	_flying -= 1
	_update_ready()


## No Giro a carta fica presa perto da mao: cede ao puxao, cada vez menos, e so voa quando voce solta.
func _hold(c: Card, i: int, delta: float) -> void:
	var fast := 1.0 - exp(-delta * 36.0)
	var home := _hand_xf(i)
	c.pull = c.pull.lerp(Giro.give(drag_pos - press_pos), fast)
	c.tilt = lerpf(c.tilt, -1.0 if _aim(drag_pos, _velocity(drag_pos)) == 0 else 1.0, 1.0 - exp(-delta * 12.0))
	var k := c.pull.length() / Giro.LEASH.y
	var depth := lerpf(-c.position.z, HAND_DEPTH - 0.27 * Rig.FAR, 1.0 - exp(-delta * 22.0))
	var lean := Quaternion(Vector3.RIGHT, -deg_to_rad(13.0) * k) * Quaternion(Vector3.BACK, -deg_to_rad(6.0) * k * c.tilt)
	var to := Transform3D(Basis(lean) * home.basis, rig.at(rig.px_from(Transform3D.IDENTITY, home.origin) + c.pull, depth))
	c.track(rig, to, delta)
	c.position = to.origin
	c.quaternion = to.basis.get_rotation_quaternion()
	c.scale = Vector3.ONE * HAND_SCALE
	c.stretch(1.0 - 0.04 * k, 1.0 + 0.08 * k)
	c.param("bend", 0.12 * k)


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


## A carta anda acima do dedo; no Giro ela nao sai da mao, e quem aponta e o dedo.
func lift() -> Vector2:
	return Vector2.ZERO if launch == 1 else DRAG_LIFT


## Slot em que a carta cai se for solta agora: o que esta debaixo dela ou, num puxao rapido para a mesa, o
## que esta na linha do puxao, sem precisar chegar la.
func _aim(p: Vector2, v: Vector2) -> int:
	var best := Arena.nearest_slot(_table_at(p + lift()), 0, 1.3)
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
	keywords.later = Callable()
	press_pos = p
	drag_pos = p
	_path = [[_pulse, p]]
	pacer.close()
	if menu.visible or glossary.visible:
		_close_menus()  # tocar na mesa fecha as opcoes
		pointer_down = false
		return
	if numeral.busy:
		pointer_down = false
		return
	if _spell is Voice:  # so a reacao e aceita enquanto a magia e anunciada
		pointer_down = false
		var reply := _hand_at(p)
		if reply in _spell.options:
			_spell.answered.emit(reply)
		return
	if absf(p.x - vs.x * 0.5) < (430.0 if foe_open > 0.0 else 190.0) and absf(_ref(p.y) - FOE_Y) < 90.0:
		foe_open = FOE_OPEN
		fx.sfx("card-flip", 1.25, -12.0)
	if phase == Phase.PICK:
		_press_pick(p)
		return
	if phase != Phase.STRATEGY:
		return
	if numeral.touches(p):
		pointer_down = false
		numeral_by_hand()
		return
	var c := _hand_at(p)
	if _redraws(selected) and _touch_redraw(p, c):
		return
	if c != null:
		_hide_choice()
		if _held.has(c) or _raised.has(c):
			pass  # o Carimbo ainda esta com ela
		elif selected != null and selected.raw_ace() and c != selected and c.playable():
			_copy(selected, c)
		elif _redraws(c):  # so por toque: ele nao sai da mao
			keywords.after(c, _raise_queen.bind(c))
		elif _seeks(c):
			_close_choice()
			dragging = c
		elif c.playable():
			dragging = c
			# Pega ela de onde estiver, mesmo a caminho da mao.
			c.pull = rig.px_from(Transform3D.IDENTITY, c.position) - rig.px_from(Transform3D.IDENTITY, _hand_xf(hand.find(c)).origin)
		else:
			keywords.after(c, _say.bind("Só no Combate" if _breaks(c) else "Magias ainda não entram", -1, 1.3))
	elif _redraws(selected):
		selected = null
	elif _casts(selected):
		var prey := _prey_at(_seek_px(p) + Vector2(0, 90))
		if prey != null:
			_cast(selected, prey)
		selected = null
	elif selected != null:
		var s := Arena.nearest_slot(_table_at(p), 0)
		if selected.raw_ace():
			if s >= 0 and field[0][s] != null and field[0][s].is_in_group("field") and not _raised.has(field[0][s]):
				_copy(selected, field[0][s])
		elif s >= 0:
			_try_place(selected, s)
		selected = null
		arena.clear_marks()
	else:
		_touch_field(p)


func _raise_queen(c: Card) -> void:
	if phase != Phase.STRATEGY or _held.has(c) or not c in hand:
		return
	_close_choice()
	arena.clear_marks()
	selected = null if selected == c else c
	_light()
	if selected != null:
		_say("Escolha a carta que entra" if not _lit.is_empty() else "Nada para trocar agora", -1, 1.3, TOAST_LOW)


## No Combate, enquanto o jogo espera: o K, da mao ou ja levantado, ou o slot que vai lutar.
func _press_pick(p: Vector2) -> void:
	if _spell != null:
		return
	var c := _hand_at(p)
	if _breaks(c):
		dragging = c
	elif _breaks(selected):
		var prey := _prop_at(p)
		if prey != null:
			_break_by_hand(selected, int(_lit[prey].slot))
		selected = null
	elif not _waiting():
		picked = Arena.nearest_slot(_table_at(p), 0)


func drag(p: Vector2) -> void:
	drag_pos = p
	_path.append([_pulse, p])
	if _path.size() > 24:
		_path.pop_front()
	if dragging != null and p.distance_to(press_pos) > 24.0:
		if selected == dragging:
			# O lugar dela desce ao deixar de estar escolhida, mas a carta nao pula.
			var i := hand.find(dragging)
			var up := rig.px_from(Transform3D.IDENTITY, _hand_xf(i).origin)
			selected = null
			dragging.pull += up - rig.px_from(Transform3D.IDENTITY, _hand_xf(i).origin)
		selected = null
		if _breaks(dragging):
			_light()
			_set_model(_prop_at(p))
		elif _casts(dragging):
			_set_model(_prey_at(_seek_px(p) + Vector2(0, -140)))  # a que aponta acima dele, para ele nao a tapar
		elif dragging.raw_ace():
			_set_model(_model_at(_seek_px(p), dragging))
		else:
			_marks(_aim(p, _velocity(p)))


## A carta arrastada volta para a mao.
func _let_go() -> void:
	pointer_down = false
	if dragging != null:
		dragging = null
		_set_model(null)
		_drop_tail()
		arena.clear_marks()


func release(p: Vector2) -> void:
	var c := dragging
	var model := _model
	_let_go()
	if c == null:
		keywords.tap()
		return
	if p.distance_to(press_pos) <= 24.0:
		if swapping >= 0:
			_swap(c)
			return
		selected = null if selected == c else c
		if _breaks(selected):
			_light()
			_say("Escolha o reforço" if not _lit.is_empty() else "Nenhum reforço para destruir", -1, 1.3, TOAST_LOW)
		elif selected != null:
			_marks(-1)
		return
	if _breaks(c):
		if model != null and phase == Phase.PICK:
			_break_by_hand(c, extra[1].find(model) if model in extra[1] else field[1].find(model))
		return
	if _seeks(c):
		if model != null and phase == Phase.STRATEGY:
			if _casts(c):
				_cast(c, model)
			else:
				_copy(c, model)
		return
	var v := _velocity(p)
	var s := _aim(p, v)
	if s >= 0 and phase == Phase.STRATEGY and swapping >= 0:
		_swap(c, v.limit_length(FULL_FLICK) / FULL_FLICK)
	elif s >= 0 and phase == Phase.STRATEGY:
		_try_place(c, s, v.limit_length(FULL_FLICK) / FULL_FLICK)


func _can(s: int) -> bool:
	return field[0][s] == null or engine.state.players[0].horizontal_count() < engine.max_horizontals(0)


func _marks(only: int) -> void:
	if _casts(selected):
		arena.clear_marks()
		return
	if selected != null and selected.raw_ace():
		for i in 3:
			arena.mark(0, i, 1.0 if field[0][i] != null else 0.0)
		return
	for i in 3:
		arena.mark(0, i, 1.0 if (i == swapping if swapping >= 0 else _can(i) and (only < 0 or only == i)) else 0.0)


func _try_place(c: Card, s: int, flick := Vector2.ZERO) -> void:
	var sideways: bool = field[0][s] != null
	match engine.apply({"type": "play", "player": 0, "card": c.id, "slot": s, "horizontal": sideways}):
		"": pass
		"horizontal_limit":
			_say("Só 1 reforço por turno", -1, 0.9)
			return
		_: return
	hand.erase(c)
	to_field(c, 0, s, sideways, [launch, landing], flick)
	_sync()


# ----------------------------------------------------- devolver e trocar

## Tocar numa carta sua da mesa abre os botoes dela. Revelada ou modificada, ela ja nao sai dali.
func _touch_field(p: Vector2) -> void:
	var was := [chosen, chosen_extra]
	_close_choice()
	if engine.state.phase != MatchState.Phase.STRATEGY:
		return
	for sideways in [true, false]:  # o reforco esta por cima
		for s in 3:
			var c: Card = (extra if sideways else field)[0][s]
			if c == null or not c.is_in_group("field") or was == [s, sideways]:
				continue
			var at := c.global_transform.affine_inverse() * _table_at(p)
			if absf(at.x) > Card.W * 0.5 or absf(at.y) > Card.H * 0.5:
				continue
			if engine.check(_undo(s, sideways)) != "":
				keywords.after(c, _say.bind("Essa carta não sai mais daí", -1, 0.9))
				return
			_open_choice(s, sideways)
			return


func _undo(s: int, sideways: bool) -> Dictionary:
	if sideways:
		return {"type": "undo_horizontal", "player": 0, "slot": s, "card": extra[0][s].id}
	return {"type": "undo", "player": 0, "slot": s}


func _open_choice(s: int, sideways: bool) -> void:
	chosen = s
	chosen_extra = sideways
	var both := not sideways and not hand.is_empty()
	var at := rig.unproject_position(slot_xf(0, s, sideways).origin)
	var wide := 500.0 if both else 240.0
	var left := clampf(at.x - wide * 0.5, 20.0, vs.x - 20.0 - wide)
	b_back.place(Rect2(left, at.y + 90.0, 240, 80))
	b_swap.place(Rect2(left + 260.0, at.y + 90.0, 240, 80))
	b_back.visible = true
	b_swap.visible = both
	arena.mark(0, s, 1.0)
	fx.sfx("card-flip", 1.25, -12.0)


## Fecha os botoes; a troca que ja comecou continua a espera da carta.
func _hide_choice() -> void:
	chosen = -1
	b_back.visible = false
	b_swap.visible = false


func _close_choice() -> void:
	if chosen >= 0 or swapping >= 0:
		arena.clear_marks()
	swapping = -1
	_hide_choice()


func _take_back() -> void:
	var s := chosen
	var sideways := chosen_extra
	_close_choice()
	if phase != Phase.STRATEGY or s < 0 or engine.apply(_undo(s, sideways)) != "":
		return
	for row in [extra] if sideways else [field, extra]:
		if row[0][s] != null:
			_to_hand(row[0][s])
			row[0][s] = null
	_sync()
	_update_ready()


func _start_swap() -> void:
	var s := chosen
	_hide_choice()
	swapping = s
	_marks(-1)
	_say("Escolha a carta da mão", -1, 1.3)


func _swap(c: Card, flick := Vector2.ZERO) -> void:
	var s := swapping
	_close_choice()
	if engine.apply({"type": "swap", "player": 0, "card": c.id, "slot": s}) != "":
		return
	var old: Card = field[0][s]
	hand.erase(c)
	to_field(c, 0, s, false, [launch, landing], flick)
	_to_hand(old)
	_sync()


## Da mesa para a ponta da mao, de onde ela estiver: quem a leva e o mesmo movimento que arruma a mao.
func _to_hand(c: Card) -> void:
	c.pick_up()
	c.conceal(false)
	c.reparent(holder)
	c.front = HAND_FRONT
	c.param("rim", 0.3)
	c.forget()
	hand.append(c)
	# Ja na frente das outras, no mesmo lugar e do mesmo tamanho na tela.
	var near := _hand_xf(hand.size() - 1).origin.z / c.position.z
	c.position *= near
	c.scale *= near
	_coming_back.append(c)
	fx.sfx("card-flip", 1.0, -8.0)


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
	await throws.play(c, slot_xf(side, s, sideways, c.revealed), style[0], style[1], flick)
	c.conceal(not c.revealed)
	_flying -= 1
	if _launched == c:
		_launched = null
	if side == 0 and phase == Phase.STRATEGY:
		enemy.react()
	_update_ready()


## Onde a carta fica deitada. O reforco vai atravessado, na ponta da principal que esta virada para o dono.
func slot_xf(side: int, s: int, sideways: bool, face_up := false) -> Transform3D:
	var pos := Arena.slot_pos(side, s)
	if sideways:
		pos += Vector3(0, 0.05, 0.42 * Arena.toward(side))
	return Transform3D(Basis(Card.lying(face_up, sideways)).scaled(Vector3.ONE * (0.82 if sideways else 1.0)), pos)


func _update_ready() -> void:
	var fight := _waiting()
	b_ready.enabled = not numeral.busy and (_flying == 0 and _spell == null and fight or phase == Phase.STRATEGY and _flying == 0 and engine.state.phase == MatchState.Phase.STRATEGY)
	b_ready.text = "Lutar" if fight else "Esperando" if phase == Phase.STRATEGY and engine.state.players[0].ready else "Pronto"


## Pausado antes de um combate em que a sua carta iria sozinha.
func _waiting() -> bool:
	return phase == Phase.PICK and pace == Pace.WAIT and engine.automatic_slot(0) >= 0


func _on_pace(mode: int) -> void:
	pace = mode
	_save()


# --------------------------------------------------------------------- turno

func _strategy() -> void:
	phase = Phase.STRATEGY
	_round += 1
	_status("Estratégia")
	_update_ready()
	if not script_ranks.has("hold"):
		_opponent()


## A Besta decide uma jogada por vez, com um tempo para pensar, ate ficar pronta.
func _opponent() -> void:
	var mine := _round
	await fx.wait(1.2)
	while mine == _round and phase == Phase.STRATEGY and not engine.state.players[1].ready:
		enemy.stay("look")
		await fx.wait(randf_range(0.5, 1.1))
		while _spell != null or not _held.is_empty() or enemy.startled() or numeral.busy:  # o J pode levar embora justo a carta que ela ia jogar
			await get_tree().process_frame
		if mine != _round or phase != Phase.STRATEGY:
			return  # a Magia Numeral acabou com o turno
		var action: Dictionary = script_ranks["decide"].call() if script_ranks.has("decide") else ai.decide()
		_acting = true
		if action.get("type") == "numeral":
			_acting = false
			if await foe_numeral():
				return
			continue
		if action.get("type") == "play":
			await foe_throws(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "ace":
			await foe_copies(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "mago" and _foe_rank(int(action.card)) == CardData.JACK:
			await foe_casts(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "mago" and _foe_rank(int(action.card)) == CardData.QUEEN:
			await foe_redraws(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") != "ready":
			push_error("a tela ainda nao mostra esta jogada da Besta: %s" % action)
		foe_ready()
		return  # com os dois prontos, as regras ja desmarcaram o "Pronto" dela


func _foe_rank(id: int) -> int:
	return engine.state.players[1].find_in_hand(id).rank


func foe_ready() -> void:
	engine.apply({"type": "ready", "player": 1, "value": true})
	_update_ready()
	_acting = true
	await _slam_table()
	_acting = false
	_advance()


## Pronta, a Besta bate a testa na borda da mesa: a onda corre por ela, e as cartas dela saltam e ficam acesas
## ate o combate.
func _slam_table() -> void:
	await enemy.calm()
	enemy.room = Enemy.ANYWHERE
	var rest := [Vector2.ZERO, Vector2.ONE]
	var up := [Vector2(0, -75), Vector2(0.92, 1.14)]
	var down := [Vector2(0, 285), Vector2(1.55, 0.95)]
	var flat := [Vector2(0, 310), Vector2(1.85, 0.62)]
	var tw := create_tween()
	_face_move(tw, rest, up, 0.24, Tween.TRANS_SINE, Tween.EASE_OUT)
	_face_move(tw, up, down, 0.10, Tween.TRANS_QUAD, Tween.EASE_IN)
	tw.tween_callback(func():
		_face_pose(flat[0], flat[1])
		_table_hit())
	tw.tween_interval(0.14)
	_face_move(tw, flat, rest, 0.42, Tween.TRANS_BACK, Tween.EASE_OUT)
	await tw.finished
	_give_room(not _fighting)


func _table_hit() -> void:
	var at := Vector3(0, 0.05, -Arena.HALF.y + 0.1)
	enemy.flash()
	rig.shake(0.22, 0.30)
	fx.sfx("card-shatter", 0.6, -6.0)
	fx.sparks(60, Kit.hot(1, 0.3), {"from": at, "radius": 1.0, "aim": Vector3.UP, "spread": 0.8, "speed": 5.0, "gravity": 8.0, "life": 0.5, "size": Vector2(0.03, 0.09)})
	arena.wave(at, 0.30, 0.8)
	for c in foe_hand:
		c.global_position += rig.goal.basis.y * randf_range(0.15, 0.55)
	for s in 3:
		for row in [field, extra]:
			var c: Card = row[1][s]
			if c != null:
				c.hop(0.55, 0.40, 0.10 + 0.03 * s, 0.25, true)
				c.tween_param("glow", 0.0, 0.8, 0.30, 0.15)
	_foe_ready = true
	foe_tag.pop(0.5)


func _drop_ready() -> void:
	_foe_ready = false
	for row in [field, extra]:
		for c: Card in row[1]:
			if c != null:
				c.tween_param("glow", 0.8, 0.0, 0.20)


## O rosto da Besta deslocado, em pixels, e esticado em torno do proprio centro.
func _face_pose(offset: Vector2, size: Vector2) -> void:
	var home := _stand_xf()
	var eye := rig.goal.basis
	var at := home * enemy.anchor()
	var px := Enemy._depth(rig.goal, at) * Rig.HALF / 540.0
	var b := home.basis.scaled_local(Vector3(size.x, size.y, 1.0))
	at += (eye.x * offset.x - eye.y * offset.y) * px
	stand.global_transform = Transform3D(b, at - b * enemy.anchor())


## De uma pose a outra: deslocamento e tamanho.
func _face_move(tw: Tween, a: Array, b: Array, time: float, trans: Tween.TransitionType, eased: Tween.EaseType) -> void:
	tw.tween_method(func(t: float): _face_pose(a[0].lerp(b[0], t), a[1].lerp(b[1], t)), 0.0, 1.0, time).set_trans(trans).set_ease(eased)


## A carta da mao dela com este numero nas regras; se ainda nao foi revelada, uma qualquer das ocultas.
func _foe_card(id: int, but: Card = null) -> Card:
	for c in foe_hand:
		if c.id == id:
			return c
	return foe_hand.filter(func(c: Card): return c.id < 0 and c != but).pick_random()


## O As dela carimba uma carta da propria mao, e as duas ficam a mostra no leque.
func foe_copies(action: Dictionary) -> void:
	await enemy.calm()
	var error := engine.apply(action)
	if error != "":
		push_error("jogada recusada (%s): %s" % [error, action])
		return
	var shown: Array = engine.events.back().cards
	var ref := _foe_card(int(action.target))
	var ace := _foe_card(int(action.card), ref)
	for pair: Array in [[ace, shown[0]], [ref, shown[1]]]:
		pair[0].id = int(pair[1].id)
		pair[0].become(pair[1].label)
	ace.hide_copy()
	await _stamp(ace, ref, -1, engine.events.back().value)


func foe_throws(action: Dictionary) -> void:
	await enemy.calm()
	var error := engine.apply(action)
	if error != "":
		push_error("jogada recusada (%s): %s" % [error, action])
		return
	var style: Array = gear[role(1)]
	var c := Card.new().setup(1, 0, 1)
	c.conceal(true)
	add_child(c)
	var given := _foe_card(int(action.card))
	foe_hand.erase(given)
	if given.revealed:
		c.become(given.label)
		c.revealed = true
		c.conceal(false)
	given.tween_param("reveal", 1.0, 0.0, 0.14).tween_callback(given.queue_free)
	_sync()
	await enemy.wind_up(c, style[0])
	await to_field(c, 1, int(action.slot), bool(action.horizontal), style)


## O toque no botao. Uma jogada dela que ja comecou termina antes, e pode ate levar uma das tres cartas.
func numeral_by_hand() -> void:
	numeral.press()
	_calm_down()
	while _acting or _flying > 0 or _spell != null or not _held.is_empty():
		await get_tree().process_frame
	if phase != Phase.STRATEGY or engine.check({"type": "numeral", "player": 0}) != "":
		numeral.give_up()
		return
	await _numeral(0)


## A do oponente. Falso se ela deixou de valer enquanto as suas cartas pousavam.
func foe_numeral() -> bool:
	phase = Phase.BUSY
	_calm_down()
	await fx.wait(0.2)
	await enemy.calm()
	while _flying > 0 or _spell != null or not _held.is_empty():
		await get_tree().process_frame
	if engine.check({"type": "numeral", "player": 1}) != "":
		phase = Phase.STRATEGY
		_update_ready()
		return false
	await _numeral(1)
	return true


## Ninguem fica com uma carta no dedo, um botao aberto ou uma escolha pela metade.
func _calm_down() -> void:
	if menu.visible or glossary.visible:
		_close_menus()
	_let_go()
	selected = null
	_close_choice()
	arena.clear_marks()
	_update_ready()


## Magia Numeral: as regras resolvem tudo de uma vez, a tela mostra, e o turno acaba sem Combate.
func _numeral(who: int) -> void:
	phase = Phase.BUSY
	var cards: Array[Card] = []
	for card in engine.numeral_cards(who):
		var c: Card = _foe_card(card.id) if who == 1 else hand.filter(func(c: Card) -> bool: return c.id == card.id)[0]
		if who == 1:
			_unmask(c, card)
			c.conceal(false)
		cards.append(c)
	if who == 0:
		_unmask_all()
	var since := engine.events.size()
	engine.apply({"type": "numeral", "player": who})
	await numeral.play(who, cards, engine.events[since].name)
	_drop_ready()
	_status("Fim")
	await _end_turn()


## A tela passa a saber que carta e esta. Mostrar ainda e com o efeito.
func _unmask(c: Card, card: CardData) -> void:
	c.id = card.id
	c.become(card.label())


## Tudo o que ela tem vai ser revelado: campo e mao.
func _unmask_all() -> void:
	var foe := engine.state.players[1]
	for s in 3:
		if field[1][s] != null:
			_unmask(field[1][s], foe.field[s].main)
		if extra[1][s] != null:
			_unmask(extra[1][s], foe.field[s].horizontals[0])
	var known := foe_hand.map(func(c: Card) -> int: return c.id)
	var rest := foe.hand.filter(func(card: CardData) -> bool: return not known.has(card.id))
	for c in foe_hand:
		if c.id < 0:
			_unmask(c, rest.pop_front())


## Da para voltar atras enquanto a Besta nao terminou.
func _on_ready() -> void:
	if _waiting() and b_ready.enabled:
		picked = engine.automatic_slot(0)
		return
	if phase != Phase.STRATEGY or not b_ready.enabled or engine.state.phase != MatchState.Phase.STRATEGY:
		return
	selected = null
	_close_choice()
	arena.clear_marks()
	engine.apply({"type": "ready", "player": 0, "value": not engine.state.players[0].ready})
	_update_ready()
	_advance()


## Com os dois prontos, as regras ja sairam da Estrategia, e a tela vai atras.
func _advance() -> void:
	if phase != Phase.STRATEGY or (engine.state.phase == MatchState.Phase.STRATEGY and engine.state.turn == turn):
		return
	if menu.visible or glossary.visible:
		_close_menus()
	_let_go()
	selected = null
	_close_choice()
	arena.clear_marks()
	phase = Phase.BUSY
	_update_ready()
	while _flying > 0:
		await get_tree().process_frame
	while not _foe_ready:  # voce ficou pronto enquanto ela ainda erguia a cabeca
		await get_tree().process_frame
	await fx.wait(0.45)
	_drop_ready()
	_combat()


func _fighting_on() -> bool:
	return engine.state.phase == MatchState.Phase.COMBAT and engine.state.turn == turn and engine.state.winner == -1


func _combat() -> void:
	points = [0, 0]
	_sync()
	if _fighting_on():  # com os dois campos vazios nao ha combate
		_status("Combate")
		fx.sfx("phase-change", 1.0, -8.0)
		await _say("Combate", -1, 0.7)
	var round_i := 0
	while _fighting_on():
		# Quem escolhe primeiro alterna a cada turno.
		var first := engine.state.first_player
		for p in [first, 1 - first]:
			var s := await _player_pick() if p == 0 else await _opp_pick(round_i)
			if p == 1 and p == first and field[1][s] != null:
				field[1][s].hop(0.5, 0.35)
				await fx.wait(0.35)
			var error := engine.apply({"type": "select", "player": p, "slot": s})
			if error != "":
				push_error("escolha recusada: %s" % error)
				return
		round_i += 1
		var fight: Dictionary = engine.events.filter(func(e): return e.type == "combat_resolved").back()
		await _show_fight(fight)
	_status("Fim")
	await _end_turn()


func _show_fight(fight: Dictionary) -> void:
	var slots := [-1, -1]
	for side in 2:
		var s: int = fight.slots[side]
		if field[side][s] != null:
			slots[side] = s
	var foe := [field[1][fight.slots[1]], extra[1][fight.slots[1]]].filter(func(c): return c != null)
	for i in foe.size():
		foe[i].become(fight.cards[1][i].label)
	await _clash(slots[0], slots[1], fight.values)
	if points.has(MatchEngine.WINS_PER_DISPUTE):
		_status("Fim")
		await _lose_life(1 - points.find(MatchEngine.WINS_PER_DISPUTE))


func _opp_pick(round_i: int) -> int:
	if script_ranks.has("picks"):
		return script_ranks["picks"][round_i]
	while true:
		var action := ai.decide()
		if action.get("type") != "magic":
			return int(action.get("slot", 0))
		await foe_breaks(action)
		await fx.wait(0.3)
	return 0


## Com 2 cartas ou mais voce escolhe, e pode ser um slot vazio, que vale 1. Com menos, depende do Pace, que pode mudar
## enquanto o jogo espera. E a hora de usar o K.
func _player_pick() -> int:
	picked = -1
	phase = Phase.PICK
	var shown := ""
	while picked < 0:
		var only := engine.automatic_slot(0)
		if only >= 0 and pace == Pace.SKIP and _spell == null and _held.is_empty():
			await fx.wait(0.35)
			if pace == Pace.SKIP and _held.is_empty():
				picked = only
			continue
		var now := "" if _spell != null or _waiting() else "marcas"
		if now != shown:
			shown = now
			for i in 3:
				arena.mark(0, i, 0.0 if now == "" else 1.0 if field[0][i] != null else 0.6)
		_update_ready()
		await get_tree().process_frame
	phase = Phase.BUSY
	_let_go()
	selected = null
	_light()
	_update_ready()
	arena.clear_marks()
	return picked


func _clash(mine: int, opp: int, totals: Array) -> void:
	var slots := [mine, opp]
	var cards := [null, null]
	var extras := [null, null]
	toast.visible = false
	for side in 2:
		var s: int = slots[side]
		if s < 0:
			continue
		cards[side] = field[side][s]
		extras[side] = extra[side][s]
		field[side][s] = null
		extra[side][s] = null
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
	pacer.hush(on)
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
	for b: Plate in [b_options, b_glossary, b_ready, pacer]:
		if b != pacer:  # os icones dele cuidam disso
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
		c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, TAU * way * (1.0 - e)) * q0.slerp(q1, e)).scaled(Vector3.ONE * lerpf(s0, 0.76, e)), p0.lerp(p1, e) + Vector3.UP * sin(PI * t) * (0.6 + 0.4 * order) * Arena.AIR), 0.0, 1.0, 0.40)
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
	await clear_table()
	if engine.state.winner >= 0:
		_face(true)
		for c: Card in hand + foe_hand:
			c.tween_param("reveal", 1.0, 0.0, 0.14).tween_callback(c.queue_free)
		hand.clear()
		foe_hand.clear()
		await _dress()
		_new_match()
	turn = engine.state.turn
	_draw_phase(0.4)


## O que sobrou nos campos vai para o Cemiterio.
func clear_table() -> void:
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
