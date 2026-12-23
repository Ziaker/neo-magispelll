class_name Arena
extends Node3D
## A mesa: lugares das cartas, giz apagado por elas, ondas e o estrago do golpe.

const SLOT_X := 1.90
const ROW_Z := 1.91              ## as duas fileiras ficam a mesma distancia do meio
const CARD_Y := 0.04
## O 4o campo, so do Monstro: ao lado do terceiro e um pouco mais para frente. O da Besta e espelhado.
const MONSTER := Vector2(3.80, 1.62)
const MONSTER_SIZE := 0.85
## Fora do campo, na ponta direita e centralizados: baralho em cima e Cemiterio embaixo.
const DECK := Vector3(5.48, 0.0, -1.26)
const GRAVE := Vector3(5.48, 0.0, 1.26)
const PILE := 0.80               ## tamanho da carta nos dois montes
## Casas da mesa: 0 a 2 suas, 3 a 5 da Besta, 6 e 7 os Monstros (seu e dela), 8 baralho, 9 Cemiterio.
const ZONES := 10
const WIPES := 8
const WAVES := 3
const WAVE_SPEED := 10.5
const WAVE_START := 1.0          ## raio em que a onda nasce, na borda da carta que bateu
const UNDER := 0.6               ## mais perto que isso da batida, a carta esta debaixo de quem bateu
const WIPE_HEAL := 0.45          ## segundos para o giz voltar

const HALF := Vector2(4.62, 3.67) ## metade dos dois campos juntos; o baralho e o Cemiterio ficam fora
const GAP := 0.77                ## do meio da mesa ate o comeco de cada campo: o vao e da roleta
const THICK := 0.13

var board: Board
var _mat: ShaderMaterial
var _whole := MeshInstance3D.new()
var _broken := MeshInstance3D.new()
var _marks := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
var _wipe_line := PackedVector4Array()
var _wipe_data := PackedVector2Array()
var _wipe_hold := PackedFloat32Array()
var _next_wipe := 0
var _waves := PackedVector4Array()
var _wave_pace := PackedFloat32Array()
var _next_wave := 0
var _hit_time := 99.0


func _ready() -> void:
	_wipe_line.resize(WIPES)
	_wipe_data.resize(WIPES)
	_wipe_hold.resize(WIPES)
	_waves.resize(WAVES)
	_wave_pace.resize(WAVES)
	var zones := PackedVector4Array()
	for i in ZONES:
		var at := zone_pos(i)
		var half := zone_half(i)
		zones.append(Vector4(at.x, at.z, half.x, half.y))
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/table.gdshader")
	for p in [["ink_near", Kit.PRIMARY[0]], ["ink_far", Kit.PRIMARY[1]], ["ink_mid", Kit.CREAM], ["paper", Kit.VOID], ["zone", zones], ["mark", _marks], ["field", HALF], ["vao", GAP]]:
		_mat.set_shader_parameter(p[0], p[1])
	var outlines: Array[PackedVector2Array] = [_rect(Vector2.ZERO, HALF)]
	for pile in [8, 9]:
		outlines.append(_rect(Vector2(zones[pile].x, zones[pile].y), zone_half(pile) + Vector2(0.05, 0.05)))
	_whole.mesh = Shapes.table_top(outlines, 0.24, THICK)
	_broken.mesh = Shapes.table_broken(outlines, THICK)
	_broken.custom_aabb = AABB(Vector3(-9, -3, -8), Vector3(18, 10, 16))
	board = Board.new(_mat)
	for mi in [_whole, _broken]:
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_broken.visible = false
	RenderingServer.frame_pre_draw.connect(_settle)


static func _rect(at: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)])


static func slot_pos(side: int, slot: int) -> Vector3:
	return Vector3((slot - 1) * SLOT_X, CARD_Y, ROW_Z * toward(side))


## +1 na direcao do Mago, -1 na direcao da Besta.
static func toward(side: int) -> float:
	return 1.0 if side == Kit.Side.MAGO else -1.0


static func monster_pos(side: int) -> Vector3:
	return Vector3(MONSTER.x, CARD_Y, MONSTER.y) * Vector3(toward(side), 1.0, toward(side))


static func zone_pos(zone: int) -> Vector3:
	match zone:
		6, 7: return monster_pos(zone - 6)
		8: return DECK
		9: return GRAVE
	return slot_pos(zone / 3, zone % 3)


## Metade do tamanho de cada casa, com a folga em volta da carta.
static func zone_half(zone: int) -> Vector2:
	var size := 1.0 if zone < 6 else MONSTER_SIZE if zone < 8 else PILE
	return Vector2(0.56, 0.785) * size


## Lugar da carta "i" (0 = a de baixo) de uma torre de "n". Ela sobe em degraus para o lado do dono e
## mostra so a beirada das de baixo: o valor e o mesmo em todas.
static func tower_xf(side: int, slot: int, i: int, n: int) -> Transform3D:
	var step := minf(0.16, 0.64 / maxf(n - 1, 1))
	var order := i if side == 0 else i - (n - 1)
	return Transform3D(Basis(Card.lying(true)), slot_pos(side, slot) + Vector3(0, 0.045 * i, step * order))


## Ponta da mesa por onde a carta entra.
static func tip(side: int, x: float) -> Vector3:
	return Vector3(x * 0.30, 0.09, (HALF.y - 0.10) * toward(side))


static func nearest_slot(p: Vector3, side: int, reach := 1.05) -> int:
	var best := -1
	var dist := reach
	for i in 3:
		var at := slot_pos(side, i)
		var d := Vector2(p.x - at.x, (p.z - at.z) * 0.8).length()
		if d < dist:
			dist = d
			best = i
	return best


## 1 acende o slot; menos que 0.75 so contorna.
func mark(side: int, slot: int, on: float) -> void:
	_marks[side * 3 + slot] = on
	_mat.set_shader_parameter("mark", _marks)


func clear_marks() -> void:
	_marks.fill(0.0)
	_mat.set_shader_parameter("mark", _marks)


## A mesa recua (menos que 1) para o golpe aparecer.
func dim(amount: float, time := 0.25) -> void:
	var from: float = _mat.get_shader_parameter("focus") if _mat.get_shader_parameter("focus") != null else 1.0
	create_tween().tween_method(func(v: float): _mat.set_shader_parameter("focus", v), from, amount, time)


# ------------------------------------------------------------- giz e ondas

## Abre uma faixa sem giz. Devolve o indice para a carta puxar a outra ponta.
func wipe(from: Vector3, to: Vector3, width: float, hold := 0.10) -> int:
	var i := _next_wipe
	_next_wipe = (i + 1) % WIPES
	_wipe_line[i] = Vector4(from.x, from.z, to.x, to.z)
	_wipe_data[i] = Vector2(width, 1.0)
	_wipe_hold[i] = hold
	return i


func pull_wipe(i: int, to: Vector3, hold := 0.10) -> void:
	_wipe_line[i] = Vector4(_wipe_line[i].x, _wipe_line[i].y, to.x, to.z)
	_wipe_hold[i] = hold


## Onda que corre pela mesa a partir do ponto e joga as cartas para cima quando passa. "pace" a acelera.
func wave(at: Vector3, height: float, pace := 1.0) -> void:
	_wave_pace[_next_wave] = pace
	_waves[_next_wave] = Vector4(at.x, at.z, WAVE_START, height)
	_next_wave = (_next_wave + 1) % WAVES
	for c: Card in get_tree().get_nodes_in_group("field"):
		var d := Vector2(c.spot.x - at.x, c.spot.z - at.z).length()
		if d > UNDER:
			c.hop(height * 1.7 * exp(-d * 0.22), 0.30 / pace, maxf(0.0, d - WAVE_START) / (WAVE_SPEED * pace), 0.10)


## Ponto mais alto da onda debaixo da carta inteira. E a mesma conta do shader da mesa.
func _heave_under(c: Card) -> float:
	var xf := c.global_transform
	var half := Vector2(Card.W, Card.H) * 0.5 * xf.basis.x.length()
	var top := 0.0
	for w in _waves:
		if w.w > 0.0:
			var d := Vector3(w.x - xf.origin.x, 0.0, w.y - xf.origin.z)
			var local := Vector2(d.dot(xf.basis.x.normalized()), d.dot(xf.basis.y.normalized())).abs()
			# A crista esta debaixo dela, ou a que distancia da borda?
			var gap := maxf(maxf((local - half).max(Vector2.ZERO).length() - w.z, w.z - (local + half).length()), 0.0) / 0.40
			top += w.w * exp(-gap * gap)
	return top


## Ultimo passo antes do desenho: mesa e cartas usam a mesma onda, no mesmo quadro. Cartas empilhadas
## sobem o mesmo tanto.
func _settle() -> void:
	var moving := false
	for w in _waves:
		moving = moving or w.w > 0.001
	var cards := get_tree().get_nodes_in_group("field")
	var high := {}
	if moving:
		for c: Card in cards:
			high[c.spot] = maxf(high.get(c.spot, 0.0), _heave_under(c) - c.air())
	_find_empty(cards)
	for c: Card in cards:
		c.lift = high.get(c.spot, 0.0)
	_mat.set_shader_parameter("wave", _waves)
	_mat.set_shader_parameter("busy", moving or _broken.visible or _marks.has(1.0))


## So a casa vazia aparece riscada: debaixo de carta ela so encheria a mesa de tracos.
func _find_empty(cards: Array) -> void:
	var empty := PackedFloat32Array()
	for i in ZONES:
		var at := zone_pos(i)
		empty.append(0.0 if cards.any(func(c: Card): return absf(c.spot.x - at.x) + absf(c.spot.z - at.z) < 0.1) else 1.0)
	_mat.set_shader_parameter("empty", empty)


# --------------------------------------------------------------- estrago

## Raio do estrago. E a mesma conta do shader da mesa.
static func reach(power: float) -> float:
	return lerpf(0.95, 5.0, pow(power, 1.15))


## O golpe cai no centro. power de 0 a 1: so marca, racha ou arrebenta a mesa inteira.
func smash(power: float) -> void:
	_hit_time = 0.0
	_mat.set_shader_parameter("hit_time", 0.0)
	_mat.set_shader_parameter("hit_power", power)
	_whole.visible = false
	_broken.visible = true
	for c: Card in get_tree().get_nodes_in_group("field"):
		var d := Vector2(c.spot.x, c.spot.z).length()
		var grip := clampf(1.15 - d / reach(power), 0.0, 1.0)
		if grip > 0.0:
			# O mesmo tempo de voo e o mesmo quique dos cacos, para ela cair junto com o ultimo.
			c.hop(lerpf(0.10, 2.3, pow(power, 1.3)) * grip, lerpf(0.30, 1.05, power) * 1.08, d * 0.026, lerpf(0.1, 1.5, power) * grip, true)


func _process(delta: float) -> void:
	board.step(delta)
	for i in WIPES:
		if _wipe_data[i].y > 0.0:
			_wipe_hold[i] -= delta
			if _wipe_hold[i] <= 0.0:
				_wipe_data[i] = Vector2(_wipe_data[i].x, maxf(0.0, _wipe_data[i].y - delta / WIPE_HEAL))
	for i in WAVES:
		var w := _waves[i]
		if w.w > 0.0:
			w.z += delta * WAVE_SPEED * _wave_pace[i]
			w.w = 0.0 if w.z > 8.0 else w.w * exp(-delta * 2.6 * _wave_pace[i])
			_waves[i] = w
	_mat.set_shader_parameter("wipe_line", _wipe_line)
	_mat.set_shader_parameter("wipe_data", _wipe_data)
	if _broken.visible:
		_hit_time += delta
		_mat.set_shader_parameter("hit_time", _hit_time)
		if _hit_time > 2.0:
			_broken.visible = false
			_whole.visible = true
