class_name Arena
extends Node3D
## Mesa comprida e igual dos dois lados: slots, giz apagado pelas cartas, ondas e o estrago do golpe.

static var SLOT_X := 1.42
const ROW_Z := 0.94              ## as duas fileiras ficam a mesma distancia do meio
static var HALF := Vector2(2.42, 3.55)
const THICK := 0.13
const CARD_Y := 0.04
## Fora do campo, na altura da linha do meio.
static var DECK := Vector3(-3.0, 0.0, 0.0)
static var GRAVE := Vector3(3.0, 0.0, 0.0)
const PILE := 0.76               ## tamanho da carta nos dois montes
## Lugar do Monstro, fora do campo e na coluna do Cemiterio: o do Mago abaixo dele, o da Besta acima.
const MONSTER_SIZE := 0.85
const MONSTER_GAP := 0.18        ## vao entre o Cemiterio e o lugar do Monstro
static var ZOOM := 1.0           ## quanto a camera recua para a mesa caber
const WIPES := 8
const WAVES := 3
const WAVE_SPEED := 10.5
const WAVE_START := 1.0          ## raio em que a onda nasce, na borda da carta que bateu
const UNDER := 0.6               ## mais perto que isso da batida, a carta esta debaixo de quem bateu
const WIPE_HEAL := 0.45          ## segundos para o giz voltar
const FLASH := 0.9               ## depois disto, o clarao do golpe ja nao muda cor nenhuma

static var _shapes := {}         ## tamanho da mesa -> [a malha inteira, a quebrada]: recomecar a partida nao as refaz

var _mat: ShaderMaterial
var _piles: Array[ShaderMaterial] = []
var _whole := MeshInstance3D.new()
var _broken := MeshInstance3D.new()
var _marks := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _wipe_line := PackedVector4Array()
var _wipe_data := PackedVector2Array()
var _wipe_hold := PackedFloat32Array()
var _next_wipe := 0
var _waves := PackedVector4Array()
var _wave_pace := PackedFloat32Array()
var _next_wave := 0
var _hit_time := 99.0
var _wiping := true              ## ha giz apagado, ou o material ainda nao recebeu as listas
var _waving := true              ## o mesmo, para as ondas
var _busy := false               ## o que o material sabe


func _ready() -> void:
	_wipe_line.resize(WIPES)
	_wipe_data.resize(WIPES)
	_wipe_hold.resize(WIPES)
	_waves.resize(WAVES)
	_wave_pace.resize(WAVES)
	_mat = Kit.material("table", {"ink_near": Kit.PRIMARY[0], "ink_far": Kit.PRIMARY[1], "paper": Kit.VOID,
		"half_size": HALF, "slot_x": SLOT_X, "row_z": ROW_Z, "mark": _marks})
	_mat.render_priority = 10  # depois das cartas: o que elas tapam nao precisa ser pintado
	if not _shapes.has(HALF):
		_shapes[HALF] = [Shapes.table_top(HALF, 20, 30, THICK), Shapes.table_broken(HALF, THICK)]
	_whole.mesh = _shapes[HALF][0]
	_broken.mesh = _shapes[HALF][1]
	_broken.custom_aabb = AABB(Vector3(-6, -3, -7), Vector3(12, 10, 14))
	for mi in [_whole, _broken]:
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	for place in [[DECK, PILE, Kit.CREAM], [GRAVE, PILE, Color("9BA0B5")], [monster_pos(0), MONSTER_SIZE, Kit.PRIMARY[0]], [monster_pos(1), MONSTER_SIZE, Kit.PRIMARY[1]]]:
		var at := Vector3(place[0].x, 0.0, place[0].z)
		var mi := MeshInstance3D.new()
		var half := Vector2(0.60, 0.80) * float(place[1])
		var quad := PlaneMesh.new()
		quad.size = half * 2.0 + Vector2(0.14, 0.14)
		mi.mesh = quad
		mi.material_override = Kit.material("pile", {"ink": place[2], "paper": Kit.VOID, "half_size": half, "quad": quad.size, "seed": at.x + at.z})
		mi.position = at
		add_child(mi)
		_piles.append(mi.material_override)
	_broken.visible = false
	RenderingServer.frame_pre_draw.connect(_settle)


## As cores de quem joga: a metade de cada um e o lugar do Monstro dele.
func tint() -> void:
	for side in 2:
		_mat.set_shader_parameter(["ink_near", "ink_far"][side], Kit.PRIMARY[side])
		_piles[2 + side].set_shader_parameter("ink", Kit.PRIMARY[side])


## 1 = baralho a esquerda e Cemiterio a direita. 2 = os dois a direita, baralho em cima.
static var AIR := 1.0            ## quanto as cartas sobem no ar, para nao passarem da camera baixa


static func arrange(layout: String) -> void:
	if layout == "2":
		DECK = Vector3(3.0, 0.0, -0.72)
		GRAVE = Vector3(3.0, 0.0, 0.72)


static func monster_pos(side: int) -> Vector3:
	return Vector3(GRAVE.x, CARD_Y, GRAVE.z + (0.80 * (PILE + MONSTER_SIZE) + MONSTER_GAP) * toward(side))


static func slot_pos(side: int, slot: int) -> Vector3:
	return Vector3((slot - 1) * SLOT_X, CARD_Y, ROW_Z * toward(side))


## +1 na direcao do Mago, -1 na direcao da Besta.
static func toward(side: int) -> float:
	return 1.0 if side == Kit.Side.MAGO else -1.0


## Ponta da mesa por onde a carta entra.
static func tip(side: int, x: float) -> Vector3:
	return Vector3(x * 0.30, 0.09, (HALF.y - 0.10) * toward(side))


static func nearest_slot(p: Vector3, side: int, reach := 0.95) -> int:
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


## O lugar do Cemiterio se acende enquanto uma carta e arrastada para la.
func mark_grave(on: float) -> void:
	_piles[1].set_shader_parameter("mark", on)


## A sua Zona Monstro espera o Coringa.
func mark_monster(on: bool) -> void:
	_piles[2].set_shader_parameter("awaits", 1.0 if on else 0.0)


func clear_marks() -> void:
	mark_monster(false)
	_marks.fill(0.0)
	_mat.set_shader_parameter("mark", _marks)


## A mesa recua (menos que 1) para o golpe aparecer.
func dim(amount: float, time := 0.25) -> void:
	var from: float = _mat.get_shader_parameter("focus") if _mat.get_shader_parameter("focus") != null else 1.0
	create_tween().tween_method(func(v: float):
		for m in [_mat] + _piles:
			m.set_shader_parameter("focus", v), from, amount, time)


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
	if not is_inside_tree():
		return   # a cena esta recomecando
	var moving := false
	var alive := false
	for w in _waves:
		moving = moving or w.w > 0.001
		alive = alive or w.w > 0.0
	var busy := moving or (_broken.visible and _hit_time < FLASH) or _marks.has(1.0)
	if busy != _busy:
		_busy = busy
		_mat.set_shader_parameter("busy", busy)
	if not alive and not _waving:
		return  # parada desde o quadro anterior: as cartas ja pousaram
	_waving = alive
	var cards := get_tree().get_nodes_in_group("field")
	var high := {}
	if moving:
		for c: Card in cards:
			high[c.spot] = maxf(high.get(c.spot, 0.0), _heave_under(c) - c.air())
	for c: Card in cards:
		c.lift = high.get(c.spot, 0.0)
	_mat.set_shader_parameter("wave", _waves)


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
	var wiping := _wiping
	_wiping = false
	for i in WIPES:
		if _wipe_data[i].y > 0.0:
			wiping = true  # tambem no quadro em que ele chega a zero
			_wipe_hold[i] -= delta
			if _wipe_hold[i] <= 0.0:
				_wipe_data[i] = Vector2(_wipe_data[i].x, maxf(0.0, _wipe_data[i].y - delta / WIPE_HEAL))
	for i in WAVES:
		var w := _waves[i]
		if w.w > 0.0:
			w.z += delta * WAVE_SPEED * _wave_pace[i]
			w.w = 0.0 if w.z > 8.0 else w.w * exp(-delta * 2.6 * _wave_pace[i])
			_waves[i] = w
	if wiping:
		_mat.set_shader_parameter("wipe_line", _wipe_line)
		_mat.set_shader_parameter("wipe_data", _wipe_data)
	if _broken.visible:
		_hit_time += delta
		_mat.set_shader_parameter("hit_time", _hit_time)
		if _hit_time > 2.0:
			_broken.visible = false
			_whole.visible = true
