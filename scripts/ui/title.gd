class_name Title
extends CanvasLayer
## A tela de titulo: um oponente sorteado aparece no escuro, a mesa se desenha e os botoes sao cartas na sua mao: Novo Jogo,
## Partida Rapida e Regras. As duas primeiras voam para a mesa com o Giro; Regras abre a tela dela (rulebook.gd) e volta. A engrenagem no canto abre as opcoes (settings.gd). O nome tem um L por personagem de Kit.HEROES, na cor dele.

signal chosen(which: int)        ## 0 = Novo Jogo, 1 = Partida Rapida

const Quadros := preload("res://scripts/ui/quadros.gd")
const WORD := "MAGISPE"
const HAND := preload("res://assets/fonts/Giz.ttf")  ## o nome e sempre a giz, qualquer que seja a fonte equipada
const FACES := 67                ## lugar das duas cartas na folha; as duas em ingles vem logo depois
const WIDE := 960.0              ## largura do nome
const BASE := 330.0              ## e a linha em que ele se apoia
const STEM := 0.76               ## altura da haste do L, em tamanhos de fonte
const STEP := 0.47               ## e de um L ao outro
const FACE := Vector2(540, 610)  ## centro do rosto do oponente
const FACE_WIDE := 300.0
const RULES := 2                 ## a terceira carta, com folha propria
const RULES_SHEET := preload("res://assets/cards/regras.png")
const CARD := 326.0              ## largura das cartas na mao
const STEP_X := 336.0            ## e de uma a outra
const DEPTH := 2.9
const DEAL := 2.05               ## instante em que a primeira sobe
const READY := 2.75              ## e em que elas ja respondem

var game: Node3D
var cards: Array[Card] = []
var settings: Settings
var away := 0.0                  ## 1 = as opcoes abertas: o nome apagado e as cartas abaixo da tela
var t := -1.0                    ## negativo: ainda nao comecou
var _left := INF                 ## instante do toque
var _picked := -1                ## a carta tocada
var reading := false             ## as Regras estao abertas
var _foe := 1                    ## quem estava do outro lado antes do sorteio
var _drawn := 1                  ## o sorteado, enquanto a tela de estilos usa a mesa
var _hold := Control.new()       ## segura todo toque
var _page := Control.new()       ## a tela de 1080 x 1920 dentro da de verdade
var _logo: Array[Chalk] = []
var _beat := 0.13
var _done := {}


## Palavra, ou um L de haste alta, riscados a giz.
class Chalk extends Control:
	var _text := ""
	var _fs := 100
	var _ink := Kit.CREAM
	var _tall := 0.0

	func make(text: String, fs: int, ink: Color, tall := 0.0) -> Chalk:
		_text = text
		_fs = fs
		_ink = ink
		_tall = tall
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := Vector4(0, -fs * 0.9, wide(), fs * 1.1) if tall <= 0.0 else Vector4(-10, -tall, wide(), tall + 20.0)
		material = Kit.material("giz2d", {"box": box, "down": 1.0 if tall > 0.0 else 0.0})
		draw_to(0.0)
		return self

	func wide() -> float:
		return _fs * STEP if _tall > 0.0 else HAND.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x

	func draw_to(v: float) -> void:
		visible = v > 0.0
		(material as ShaderMaterial).set_shader_parameter("drawn", v)

	func fade_to(v: float) -> void:
		(material as ShaderMaterial).set_shader_parameter("gone", v)

	func _draw() -> void:
		if _tall <= 0.0:
			draw_string_outline(HAND, Vector2.ZERO, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, int(_fs * 0.03), _ink)
			draw_string(HAND, Vector2.ZERO, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, _ink)
			return
		var w := _fs * 0.115
		var line := PackedVector2Array()
		for i in 13:
			line.append(Vector2(_fs * (0.055 + 0.018 * sin(i * 0.25)), lerpf(-_tall, -w * 0.4, i / 12.0)))
		for i in 7:
			var u := (i + 1) / 7.0
			line.append(Vector2(_fs * (0.06 + 0.30 * u), -w * 0.4 - _fs * 0.035 * u * u))
		draw_polyline(line, _ink, w, true)
		for k in [0, 12, 19]:
			draw_circle(line[k], w * 0.5, _ink, true, -1.0, true)


## Quem aparece no titulo. "who" o fixa nos roteiros de teste; 0 = sorteia entre todos os que existem.
static func lot(me: int, who := 0) -> int:
	return who % Kit.HEROES.size() if who > 0 else range(Kit.HEROES.size()).filter(func(i: int) -> bool: return i != me).pick_random()


## "real" = quem voce vai enfrentar, quando a mesa ja foi montada com o sorteado; negativo = quem esta nela, e o sorteio e aqui.
func setup(main: Node3D, who := 0, real := -1) -> Title:
	game = main
	layer = 2
	_foe = game.foe if real < 0 else real
	if real < 0:
		game.meet(lot(game.me, who))
	return self


func _ready() -> void:
	Quadros.request(Quadros.FILM)  # a tela de escolha vai precisar do Mago
	game.ui.visible = false
	game.arena.visible = false
	for c: Card in get_tree().get_nodes_in_group("cards"):
		c.visible = false  # o baralho
	game.enemy.appear(false, 0.0001)
	game.enemy._param("reveal", 0.0)
	_hold.gui_input.connect(_touch)
	add_child(_hold)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_write()
	for i in 3:
		var c := Card.new().setup(FACES - 65 + i + 2 * Lang.now(), 5, 0)
		c.rank = 9  # bate na mesa com a forca de um 10
		c.revealed = true
		c.param("ink", Kit.CREAM)
		if i == RULES:
			c._mats[0].set_shader_parameter("GRID", Vector2(2, 1))
			c._mats[0].set_shader_parameter("atlas", RULES_SHEET)
			c._mats[0].set_shader_parameter("cell", Vector2(Lang.now(), 0))
		c.visible = false
		game.add_child(c)
		cards.append(c)
	settings = Settings.new().setup(self)
	add_child(settings)
	get_viewport().size_changed.connect(_place)
	_place()


func _place() -> void:
	var vs := get_viewport().get_visible_rect().size
	_hold.size = vs
	_page.position = (vs - Vector2(1080, 1920)) * 0.5


## O nome inteiro cabe sempre na mesma largura: com mais personagens, as letras encolhem.
func _write() -> void:
	var fs := int(WIDE / (HAND.get_string_size(WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x / 200.0 + Kit.TONES.size() * STEP))
	var word := Chalk.new().make(WORD, fs, Kit.CREAM)
	_logo.append(word)
	word.position = Vector2(540.0 - WIDE * 0.5, BASE)
	for i in Kit.TONES.size():
		var l := Chalk.new().make("L", fs, Kit.TONES[i][1], fs * STEM)
		l.position = word.position + Vector2(word.wide() + fs * (0.03 + STEP * i), 0)
		_logo.append(l)
	for part in _logo:
		_page.add_child(part)
	_beat = minf(0.13, 0.40 / Kit.TONES.size())


func play() -> int:
	t = DEAL if game.from_class else 0.0   # de volta de uma aula ninguem espera a abertura de novo
	return await chosen


func _once(key: String, at: float) -> bool:
	if t < at or _done.has(key):
		return false
	_done[key] = true
	return true


func _process(delta: float) -> void:
	var foe: Enemy = game.enemy
	foe.room = Enemy.ANYWHERE
	var tip := Basis(Vector3.RIGHT, -deg_to_rad(Rig.seat[2] * 0.80))
	game.stand.global_transform = Transform3D(tip, game.rig.goal * game.rig.at(foe.seat(FACE), 11.4 * 310.0 / FACE_WIDE) - tip * foe.anchor())
	if t < 0.0:
		return
	t += delta
	if _once("rosto", 0.25):
		foe.appear(true, 0.55)
		foe.act("laugh")
		if game.foe == 1:
			game.fx.sfx("besta-k", 1.0, -14.0)
	game.arena.visible = t > 0.70
	_light(smoothstep(0.70, 1.50, t))
	var gone := smoothstep(0.75, 1.15, t - _left)
	_page.modulate.a = 1.0 - smoothstep(0.0, 0.5, away)
	for i in _logo.size():
		_logo[i].draw_to(clampf((t - 1.0) / 0.60, 0.0, 1.0) if i == 0 else clampf((t - 1.60 - i * _beat) / 0.14, 0.0, 1.0))
		_logo[i].fade_to(gone)
	for i in 3:
		if i == _picked:
			continue
		cards[i].visible = t > DEAL + i * 0.16
		cards[i].global_transform = game.rig.goal * _in_hand(i)
		if _once("carta%d" % i, DEAL + i * 0.16):
			game.fx.sfx("card-deal", 1.0, -2.0)
	foe.look(Vector2(sin(t * 0.8) * 0.4, 0.2))


func _light(v: float) -> void:
	for m: ShaderMaterial in [game.arena._mat] + game.arena._piles:
		m.set_shader_parameter("focus", v)


## Onde a carta esta na mao, no espaco da camera. A que nao foi tocada desce.
func _in_hand(i: int) -> Transform3D:
	var s := t - DEAL - i * 0.16
	var e := 1.0 - pow(1.0 - clampf(s / 0.55, 0.0, 1.0), 3.0)
	var way := i - 1.0
	var px := Vector2(540.0 + way * lerpf(190.0, STEP_X, e), lerpf(2620.0, 1620.0 + 10.0 * absf(way), e) + sin(t * 1.6 + i * 1.4) * 7.0 * smoothstep(0.5, 1.4, s))
	px.y += 1250.0 * pow(clampf((t - _left) / 0.40, 0.0, 1.0), 2.0)
	px.y += 1250.0 * smoothstep(0.0, 0.6, away)
	var turn := Basis(Vector3.BACK, -way * (0.045 + 0.5 * (1.0 - e)))
	return Transform3D(turn * Basis.from_scale(Vector3.ONE * CARD * Rig.HALF * DEPTH / 540.0), game.rig.at(px, DEPTH))


## O centro de um dos botoes, na tela.
func card_px(i: int) -> Vector2:
	return _page.position + Vector2(540.0 + (i - 1) * STEP_X, 1620.0)


func _touch(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		for i in 3:
			var off: Vector2 = (e.position - card_px(i)).abs()
			if off.x < CARD * 0.5 and off.y < CARD * 0.5 * Card.H:
				choose(i)


func choose(which: int) -> void:
	if not waiting() or away > 0.0:
		return
	if which == RULES:
		_read()
		return
	_left = t
	_picked = which
	var c := cards[which]
	c.param("glow", 0.6)
	await game.throws.play(c, game.slot_xf(0, 1, false, true), 1, 1)
	game.enemy.react()
	while t < _left + 1.25:
		await get_tree().process_frame
	# O sorteado vai embora e a mesa volta a ser a de quem voce vai enfrentar.
	game.enemy.appear(false, 0.28)
	c.remove_from_group("field")
	c.tween_param("burn", 0.0, 1.0, 0.25)
	create_tween().tween_method(func(v: float) -> void:
		var ink: Color = Kit.TONES[game.foe][0].lerp(Kit.TONES[_foe][0], v)
		game.arena._mat.set_shader_parameter("ink_far", ink)
		game.arena._piles[3].set_shader_parameter("ink", ink), 0.0, 1.0, 0.28)
	await game.fx.wait(0.32)
	_restore()
	chosen.emit(which)


## As Regras abrem por cima, e a mao espera como estava.
func _read() -> void:
	reading = true
	cards[RULES].param("glow", 0.6)
	var page := Rulebook.new().setup(game)
	game.add_child(page)
	await page.closed
	page.queue_free()
	cards[RULES].param("glow", 0.0)
	reading = false


## As cartas na mao, a espera de um toque.
func waiting() -> bool:
	return t >= READY and _left == INF and not reading


## Quanto a engrenagem aparece: chega com as cartas e sai com a escolhida.
func ready_for_gear() -> float:
	return smoothstep(DEAL, READY, t) * (1.0 - smoothstep(0.0, 0.40, t - _left))


## Quem voce vai enfrentar de verdade; o do titulo e so um sorteio.
func rival() -> int:
	return _foe


## O idioma mudou: as palavras desenhadas nas cartas tambem.
func relabel() -> void:
	for i in 2:
		var index := FACES + i + 2 * Lang.now()
		cards[i].param("cell", Vector2(index % Kit.ATLAS_COLS, index / Kit.ATLAS_COLS))
	cards[RULES]._mats[0].set_shader_parameter("cell", Vector2(Lang.now(), 0))


## A tela de estilos usa a mesa: ela volta a ser a da partida, com o seu oponente, e depois o sorteado retorna.
func lend(on: bool) -> void:
	set_process(not on)
	visible = not on
	for c: Card in get_tree().get_nodes_in_group("cards"):
		c.visible = on and not c in cards
	if on:
		_drawn = game.foe
		game.meet(_foe)
		game.stand.global_transform = game._stand_xf()
		game._give_room(true)
		game.enemy.appear(true, 0.01)
		if game.lots:
			game.sit_down(game.me, -1)  # aleatorio: la ele tambem fica sem nome
		return
	_foe = game.foe
	game.meet(_drawn)
	game.ui.visible = false
	game.enemy._reveal = 0.0
	game.enemy._param("reveal", 0.0)
	game.enemy.appear(true, 0.30)


func _restore() -> void:
	for c in cards:
		c.remove_from_group("cards")
		c.queue_free()
	for c: Card in get_tree().get_nodes_in_group("cards"):
		c.visible = true
	_light(1.0)
	if _foe != game.foe:
		game.meet(_foe)
	else:
		game.stand.global_transform = game._stand_xf()
		game._give_room(true)
		game.enemy.appear(true, 0.01)
	game.ui.visible = true
	set_process(false)
