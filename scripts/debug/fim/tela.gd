extends Node3D
## PROTOTIPO da tela de fim: o que as tres opcoes tem em comum. Nao esta ligada a partida.
## Cada opcao diz como o palco entra, onde ficam os botoes ("corners") e o que acontece quando um e tocado ("leave").

signal chosen(which: int)
signal gone

const Letra := preload("res://scripts/debug/fim/letra.gd")
const Giz := preload("res://scripts/debug/fim/giz.gd")
const TABLE := preload("res://scripts/debug/fim/mesa.gdshader")
const HAND := preload("res://assets/fonts/Giz.ttf")
const LABELS := ["Revanche", "Escolher Personagens", "Voltar ao título"]
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  ## deitado na mesa, com o alto da letra para longe

var game: Node3D
var rig: Rig
var foe: Enemy
var won := true
var turns := 8
var left := 2                    ## vidas de quem venceu
var t := -1.0
var ready_at := 3.0              ## daqui em diante os botoes respondem
var pressed := -1
var pressed_at := INF
var tone: Color                  ## a cor de quem venceu
var pen: SpellFx                 ## giz nessa cor
var cream: SpellFx
var board: ShaderMaterial        ## a mesa do prototipo, quando a opcao a usa
var _once := {}
var _hold := Control.new()


func setup(main: Node3D, victory: bool, how_many: int, lives: int) -> Node3D:
	game = main
	rig = main.rig
	foe = main.enemy
	won = victory
	turns = how_many
	left = lives
	tone = Kit.ACCENT[0 if won else 1]
	return self


func start() -> void:
	pen = Giz.new().open(game, tone)
	cream = Giz.new().open(game, Kit.CREAM)
	var over := CanvasLayer.new()
	over.layer = 2
	add_child(over)
	_hold.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hold.gui_input.connect(_touch)
	over.add_child(_hold)
	foe.room = Enemy.ANYWHERE
	_sweep_ui()
	build()
	t = 0.0


func _process(delta: float) -> void:
	if t < 0.0:
		return
	t += delta
	pen.begin(t)
	cream.begin(t)
	frame(delta)
	pen.flush()
	cream.flush()


## A opcao cria o que e dela.
func build() -> void:
	pass


func frame(_delta: float) -> void:
	pass


## Os quatro cantos de um botao no mundo.
func corners(_i: int) -> PackedVector3Array:
	return []


func leave(_which: int) -> void:
	pass


## Ele se apaga. O chapeu, quando grande, passa do alto em que o apagar comeca: no fim ele some inteiro.
func dismiss(wait: float) -> void:
	create_tween().tween_callback(func() -> void: foe.appear(false, 0.30)).set_delay(wait)
	create_tween().tween_callback(func() -> void: game.stand.visible = false).set_delay(wait + 0.27)


func once(key: String, at: float) -> bool:
	if t < at or _once.has(key):
		return false
	_once[key] = true
	return true


## 0 a 1 entre dois instantes, com saida suave.
func ease_out(from: float, time: float) -> float:
	return 1.0 - pow(1.0 - clampf((t - from) / time, 0.0, 1.0), 3.0)


func part(from: float, time: float) -> float:
	return clampf((t - from) / time, 0.0, 1.0)


## 1 a 0 depois do toque.
func fading(wait := 0.25, time := 0.35) -> float:
	return 1.0 - clampf((t - pressed_at - wait) / time, 0.0, 1.0)


## A placa, o leque dele e a sua mao saem; a mesa fica.
func _sweep_ui() -> void:
	game.toast.visible = false
	for n: Node in game.ui.get_children():
		if n is CanvasItem and n.visible:
			game.create_tween().tween_property(n, "modulate:a", 0.0, 0.25)
	game.create_tween().tween_callback(func() -> void: game.ui.visible = false).set_delay(0.27)
	for c: Card in game.hand + game.foe_hand:
		c.tween_param("reveal", 1.0, 0.0, 0.18).tween_callback(c.queue_free)
	game.hand.clear()
	game.foe_hand.clear()


## Baralho e Cemiterio se desfazem, e os lugares deles tambem.
func clear_piles(keep: Array[Card] = []) -> void:
	for c: Card in get_tree().get_nodes_in_group("cards"):
		if c not in keep and c.visible:
			c.tween_param("burn", 0.0, 1.0, 0.30).tween_callback(c.queue_free)
	game.grave.clear()
	for m: ShaderMaterial in game.arena._piles:
		var from: Color = m.get_shader_parameter("ink")
		game.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("ink", from.lerp(Kit.VOID, v)), 0.0, 1.0, 0.30)
	game.create_tween().tween_callback(func() -> void:
		for n: Node in game.arena.get_children():
			if n is MeshInstance3D and n.material_override in game.arena._piles:
				n.visible = false).set_delay(0.32)


## Troca o material do tampo pelo do prototipo, igual ao do jogo ate alguem mexer nele.
func take_table() -> void:
	board = ShaderMaterial.new()
	board.shader = TABLE
	for p: Array in [["ink_near", Kit.PRIMARY[0]], ["ink_far", Kit.PRIMARY[1]], ["paper", Kit.VOID], ["half_size", Arena.HALF], ["slot_x", Arena.SLOT_X], ["row_z", Arena.ROW_Z],
			["mark", PackedFloat32Array([0, 0, 0, 0, 0, 0])], ["boxes", PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])],
			["box_on", PackedFloat32Array([0, 0, 0])], ["box_lit", PackedFloat32Array([0, 0, 0])]]:
		board.set_shader_parameter(p[0], p[1])
	game.arena._whole.material_override = board
	game.arena._whole.visible = true
	game.arena._broken.visible = false


## O oponente num ponto da tela, com o tamanho pedido (1 = o da partida). "behind" deixa a mesa e as cartas passarem na frente.
func seat_foe(px: Vector2, size: float, depth := 16.0, roll := 0.0) -> void:
	var b := rig.goal.basis * Basis(Vector3.BACK, roll)
	game.stand.global_transform = Transform3D(b.scaled_local(Vector3.ONE * size), rig.goal * rig.at(px, depth))


## Onde ele estava quando o golpe caiu.
func foe_home() -> Vector2:
	return rig.to_px(game.stand.global_position)


## A camera que poe o ponto "p" do mundo no pixel "px", a tantos metros e com esta inclinacao.
func view(pitch: float, p: Vector3, px: Vector2, depth: float) -> Transform3D:
	var b := Basis(Vector3.RIGHT, -deg_to_rad(pitch))
	return Transform3D(b, p - b * rig.at(px, depth))


func word(text: String, em: float, col: Color, on: Node3D, room := INF, thick := 0.0, font: Font = null) -> MeshInstance3D:
	var w: MeshInstance3D = Letra.new().make(text, em, col, font if font != null else Kit.FONT, room, thick)
	on.add_child(w)
	w.visible = false
	return w


## O numero de turnos comeca sempre no mesmo lugar, e a palavra logo depois dele.
func line_up(number: MeshInstance3D, unit: MeshInstance3D, from: float) -> void:
	number.position.x = from + number.wide * 0.5
	unit.position.x = from + number.wide + 0.12 + unit.wide * 0.5


## O Mosqueteiro e mais alto que os outros: menor e um pouco acima, o mosquete dele nao fica atras da mesa.
func trim() -> float:
	return 0.78 if game.foe == 3 else 1.0


## "suas vidas", ou de quem sao as que sobraram.
func whose() -> String:
	var many := "vida" if left == 1 else "vidas"
	if won:
		return ("sua " if left == 1 else "suas ") + many
	return "d%s %s" % ["a" if game.foe == 1 else "o", Kit.HEROES[game.foe]]


## As linhas de um botao. Nos tres a letra e quase do mesmo tamanho: o da que mais precisou encolher, e ate um quinto maior.
func lines_of(i: int, em: float, on: Node3D, room: float, thick := 0.0) -> Array:
	var said: Array = [["Revanche"], ["Escolher", "Personagens"], ["Voltar", "ao título"]][i]
	var out := []
	em = minf(em, 1.2 * room / _wide("Personagens"))
	for line: String in said:
		em = minf(em, room / _wide(line))
	for line: String in said:
		out.append(word(line, em, Kit.CREAM, on, INF, thick))
	return out


func _wide(line: String) -> float:
	return Kit.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0


func turn_word() -> String:
	return "turno" if turns == 1 else "turnos"


## O meio de um botao na tela de verdade.
func button_px(i: int) -> Vector2:
	var mid := Vector2.ZERO
	for p in corners(i):
		mid += rig.to_px(p) * 0.25
	return mid + _off()


func _off() -> Vector2:
	return (get_viewport().get_visible_rect().size - Vector2(1080, 1920)) * 0.5


func _touch(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or t < ready_at or pressed >= 0:
		return
	for i in 3:
		var shape := PackedVector2Array()
		for p in corners(i):
			shape.append(rig.to_px(p) + _off())
		if Geometry2D.is_point_in_polygon(e.position, shape):
			pressed = i
			pressed_at = t
			game.fx.sfx("card-play", 1.1, -7.0)
			chosen.emit(i)
			leave(i)
			return
