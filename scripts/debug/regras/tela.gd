extends Node3D
## O que as tres telas de regras tem em comum: os valores (os do motor), a camera, o tampo, o toque e o botao do padrao.
## So prototipo: nada daqui e usado pela partida.

const Escrita := preload("res://scripts/debug/regras/escrita.gd")
const BOARD := preload("res://scripts/debug/regras/quadro.gdshader")
enum {DRAW, TOSS, MONSTER, SHUFFLE}
const NAMES := ["Compras por turno", "Descartes por turno", "Cartas Monstro", "Embaralhamento automático"]
const FIELDS := ["draw_limit", "discard_limit", "monster_cards", "auto_shuffle"]
const HIGH := 8.0                ## altura da camera
const TAP := 24.0

var game: Node3D
var rig: Rig
var fx: Fx
var config := MatchConfig.new()
var board := MeshInstance3D.new()
var reset: Plate
var title: Title.Chalk
var ready_to_touch := false
var _page := Control.new()
var _hold := Control.new()
var _layer := CanvasLayer.new()


func setup(main: Node3D) -> Node3D:
	game = main
	rig = game.rig
	return self


func _ready() -> void:
	game.fx.muted = true         # a partida que comeca por tras desta tela nao faz barulho
	fx = Fx.new().setup(rig)
	add_child(fx)
	_hide_match()
	_layer.layer = 2
	add_child(_layer)
	_layer.add_child(_hold)
	_layer.add_child(_page)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold.gui_input.connect(_touch)
	reset = Plate.new().setup(Rect2(200, 1762, 680, 118), "", 54, true)
	reset.color = Kit.CREAM
	reset.pressed.connect(back_to_default)
	reset.modulate.a = 0.0
	_page.add_child(reset)
	title = Title.Chalk.new().make("Regras", 150, Kit.CREAM)
	title.position = Vector2(540.0 - title.wide() * 0.5, 160)
	_page.add_child(title)
	_label_reset()
	get_viewport().size_changed.connect(_place)
	_place()
	build()
	_open()


func _hide_match() -> void:
	game.ui.visible = false
	game.arena.visible = false
	game.holder.visible = false
	game.stand.visible = false
	game.fx.visible = false
	game.throws.visible = false
	rig._left = 0.0              # nem tremor dela


func _process(_delta: float) -> void:
	_hide_match()
	for c: Card in get_tree().get_nodes_in_group("cards"):
		if not is_ancestor_of(c):
			c.visible = false
	if rig.goal != _camera:
		rig.move(_camera, 0.0)


# ---------------------------------------------------------------- camera e mesa

var _camera := Transform3D()


## Lente mais fechada e camera mais alta que as da partida, para as letras serem grandes tambem no fundo da mesa.
func look(pitch: float, lens: float) -> void:
	Rig.HALF = lens
	Rig.FAR = 1.0
	rig.widen(get_viewport().get_visible_rect().size.x)
	_camera = Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(pitch)), Vector3(0, HIGH, 0))
	rig.move(_camera, 0.0)


## "half_px": metade da largura dela na beira do fundo, em pixels.
func table(far_px: float, near_px: float, half_px: float, ink: Color) -> void:
	var far := floor_at(Vector2(540, far_px))
	var near := floor_at(Vector2(540, near_px))
	var half := Vector2(half_px * unit(Vector2(540, far_px)), (near.z - far.z) * 0.5)
	board.mesh = Shapes.table_top(half, 4, 8, 0.22)
	board.position = Vector3(0, 0, (near.z + far.z) * 0.5)
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = BOARD
	mat.set_shader_parameter("half_size", half)
	mat.set_shader_parameter("ink", ink)
	mat.set_shader_parameter("paper", Kit.VOID)
	board.material_override = mat
	add_child(board)


## Ponto da mesa debaixo de um pixel da tela de 1080 x 1920.
func floor_at(px: Vector2, high := 0.0) -> Vector3:
	var dir := _camera.basis * rig.at(px, 1.0)
	return _camera.origin + dir * ((high - _camera.origin.y) / dir.y)


## Tamanho de um pixel naquele ponto da mesa.
func unit(px: Vector2) -> float:
	return -(_camera.affine_inverse() * floor_at(px)).z * Rig.HALF / 540.0


func px(p: Vector3) -> Vector2:
	return rig.px_from(_camera, p)


func _place() -> void:
	var vs := get_viewport().get_visible_rect().size
	_hold.size = vs
	_page.position = (vs - Vector2(1080, 1920)) * 0.5
	rig.widen(vs.x)


func _open() -> void:
	board.material_override.set_shader_parameter("drawn", 0.0)
	create_tween().tween_method(func(v: float) -> void: board.material_override.set_shader_parameter("drawn", v), 0.0, 1.0, 0.7).set_delay(0.1)
	create_tween().tween_method(title.draw_to, 0.0, 1.0, 0.45).set_delay(0.25)
	fx.sfx("card-flip", 0.8, -12.0)
	await enter()
	create_tween().tween_property(reset, "modulate:a", 1.0, 0.2)
	ready_to_touch = true


# --------------------------------------------------------------------- valores

func value(rule: int) -> int:
	return int(config.get(FIELDS[rule]))


static func usual(rule: int) -> int:
	return int(MatchConfig.new().get(FIELDS[rule]))


static func values(rule: int) -> Array:
	return [range(0, 9), range(4, 9), [1, 0], [1, 0]][rule]


## Quem muda uma regra passa por aqui. O motor confere.
func put(rule: int, v: int) -> bool:
	if v == value(rule):
		return false
	var before := value(rule)
	config.set(FIELDS[rule], v if rule < MONSTER else v == 1)
	if config.validate() != "":
		push_error("valor recusado: %s" % config.validate())
		config.set(FIELDS[rule], before)
		return false
	print("REGRA %s = %s" % [FIELDS[rule], config.get(FIELDS[rule])])
	_label_reset()
	show_rule(rule)
	return true


func all_usual() -> bool:
	return range(4).all(func(r: int) -> bool: return value(r) == usual(r))


func back_to_default() -> void:
	if ready_to_touch:
		fx.sfx("card-play", 0.9, -8.0)
		for r in 4:
			put(r, usual(r))


func _label_reset() -> void:
	reset.enabled = not all_usual()
	reset.text = "Voltar ao padrão" if reset.enabled else "Tudo no padrão"
	reset.redo()


static func cards(n: int) -> String:
	return "1 carta" if n == 1 else "%d cartas" % n


# ------------------------------------------------------- cada tela faz a sua parte

func build() -> void:
	pass


func enter() -> void:
	pass


func show_rule(_rule: int) -> void:
	pass


func down(_p: Vector2) -> void:
	pass


func move(_p: Vector2) -> void:
	pass


func up(_p: Vector2) -> void:
	pass


## Onde o dedo toca para esta regra chegar a este valor; o roteiro de gravacao usa. Vazio = ja esta la.
func way(_rule: int, _v: int) -> Array:
	return []


func _touch(e: InputEvent) -> void:
	if not ready_to_touch or not e is InputEventMouse:
		return
	var p: Vector2 = e.position - _page.position
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			down(p)
		else:
			up(p)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		move(p)
