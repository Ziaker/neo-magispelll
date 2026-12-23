class_name Card
extends Node3D
## Uma carta fisica. "body" recebe achatamento, salto e tremor sem mexer na posicao.

const W := 1.0
const H := 1.43
const FACE_UP := Quaternion(-0.70710678, 0.0, 0.0, 0.70710678)
const CORNERS := [Vector3(-0.5, -0.715, 0), Vector3(0.5, -0.715, 0), Vector3(0.5, 0.715, 0), Vector3(-0.5, 0.715, 0)]
## Valores de "front": quem voa passa por cima de quem esta na mesa, e quem esta na mesa, dos cacos.
const ON_TABLE := 1.2
const FLYING := 1.8
const STAR := 19.0            ## casas do atlas de numeros: a estrela do verso, o Coringa e uma vazia
const HAT := 20.0
const BLANK := 21.0

static var _mesh: ArrayMesh

var rank: int               ## 0 = As, 1 a 9 = 2 a 10, 10 a 12 = J, Q, K, 54 = Coringa
var side: int
var body := Node3D.new()
var front := 0.0:           ## quantos metros ela vence, em profundidade, o que esta na frente dela
	set(v):
		if v != front:
			front = v
			param("front", v)
var lift := 0.0:            ## altura da mesa debaixo dela, quando passa uma onda
	set(v):
		if v != lift:
			lift = v
			param("lift", v)
var peek := 0.0:            ## 1 = numero no canto, para o leque fechado
	set(v):
		peek = v
		param("peek", v)
var rest := 0.0             ## altura em que ela descansa; acima disso esta no ar
var drift := Vector2.ZERO    ## velocidade dela na tela enquanto alguem a segura, em pixels por segundo
var twirl := 0.0             ## e a do giro, em radianos por segundo: o lancamento continua as duas
var spot := Vector3.ZERO    ## centro do slot ou do monte: quem divide o mesmo salta como um corpo so
var _rise := 0.0
var _seen := Vector2.INF     ## onde ela estava na tela no quadro anterior
var _rolled := 0.0
var _turn := Quaternion.IDENTITY  ## giro do salto
var _face: Vector2
var _hidden := false
var _large := false          ## desenho simples, de quem esta em campo ou na mao da Besta
var _suit := 13.0
var _scratches: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _hops: Array[Tween] = []


func setup(r: int, suit: int, owner_side: int) -> Card:
	rank = r
	side = owner_side
	if _mesh == null:
		_mesh = Shapes.card(W, H, 0.035)
	add_child(body)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mats = [Kit.card(suit * 13 + r, side), Kit.card(52 + side, side), Kit.card(52 + side, side)]
	_mats[2].set_shader_parameter("solid", 1.0)
	for i in 3:
		mi.set_surface_override_material(i, _mats[i])
	body.add_child(mi)
	_face = _mats[0].get_shader_parameter("cell")
	_mats[0].set_shader_parameter("rank", HAT if r == 54 else float(r % 13))
	_suit = 13.0 + suit
	_mats[0].set_shader_parameter("suit", _suit)
	_mats[1].set_shader_parameter("rank", STAR)
	_mats[1].set_shader_parameter("suit", BLANK)
	return self


## Carta oculta tem verso dos dois lados: nenhuma animacao consegue mostrar o valor dela.
func conceal(on: bool) -> void:
	_hidden = on
	_mats[0].set_shader_parameter("cell", _mats[1].get_shader_parameter("cell") if on else _face)
	_mats[0].set_shader_parameter("rank", STAR if on else HAT if rank == 54 else float(rank))
	_mats[0].set_shader_parameter("suit", BLANK if on or rank == 54 else _suit)
	_grow(0.0)


## Desenho simples, para se ler de longe: numero no meio, ou so a estrela no verso.
func enlarge(on: bool, time := 0.15) -> void:
	_large = on
	_grow(time)


func _grow(time: float) -> void:
	for i in 2:
		var goal := 1.0 if _large else 0.0
		var now: Variant = _mats[i].get_shader_parameter("large")
		var from: float = now if now != null else 0.0
		if time <= 0.0 or from == goal:
			_mats[i].set_shader_parameter("large", goal)
		else:
			create_tween().tween_method(func(v: float): _mats[i].set_shader_parameter("large", v), from, goal, time)


## Debaixo de outra da torre so a beirada aparece: sem pedaco de numero nela.
func bury_number() -> void:
	for p in ["rank", "suit"]:
		_mats[0].set_shader_parameter(p, BLANK)


func add_scratch(mark: MeshInstance3D) -> void:
	body.add_child(mark)
	_scratches.append(mark)
	_mats.append(mark.material_override)
	param("front", front)


## A caminho do descarte a carta perde rasura, brilho e revelacao pendente.
func clean(time: float) -> void:
	conceal(false)
	param("burn", 0.0)
	for p in ["glow", "dim", "flash"]:
		var now: Variant = _mats[0].get_shader_parameter(p)
		if now != null and now > 0.0:
			tween_param(p, now, 0.0, time)
	if not _scratches.is_empty():
		tween_param("fade", 1.0, 0.0, time).tween_callback(_drop_scratches)


func _drop_scratches() -> void:
	for m in _scratches:
		m.queue_free()
	_scratches.clear()
	_mats.resize(3)


## Deitada na mesa: descansa nesta altura e sobe e desce com ela.
func lie_down(height: float) -> void:
	rest = height
	front = ON_TABLE
	enlarge(true)
	add_to_group("field")


## Saiu da mesa: nenhuma onda ou salto mexe mais com ela.
func pick_up() -> void:
	remove_from_group("field")
	enlarge(false)
	for tw in _hops:
		tw.kill()
	_hops.clear()
	_rise = 0.0
	_turn = Quaternion.IDENTITY
	lift = 0.0
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO


## Quanto ela ja esta acima de onde descansa.
func air() -> float:
	return maxf(0.0, global_position.y + _rise - rest)


func value() -> int:
	return rank + 1


## Pelas regras, magias (J, Q, K) e o As cru nao vao ao campo.
func playable() -> bool:
	return rank >= 1 and rank <= 9


## Anota o movimento de quem esta na mao, visto na tela, sem os tremores de um quadro so.
func follow(px: Vector2, roll: float, delta: float) -> void:
	if _seen != Vector2.INF and delta > 0.0:
		var w := 1.0 - exp(-minf(delta, 1.0 / 30.0) * 40.0)
		drift = drift.lerp(((px - _seen) / delta).limit_length(6000.0), w)
		twirl = lerpf(twirl, clampf(angle_difference(_rolled, roll) / delta, -12.0, 12.0), w)
	_seen = px
	_rolled = roll


func forget() -> void:
	drift = Vector2.ZERO
	twirl = 0.0
	_seen = Vector2.INF


func bend() -> float:
	var now: Variant = _mats[0].get_shader_parameter("bend")
	return now if now != null else 0.0


func param(name: String, v: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(name, v)


func tween_param(name: String, from: float, to: float, time: float, delay := 0.0) -> Tween:
	var tw := create_tween()
	tw.tween_method(func(v: float): param(name, v), from, to, time).set_delay(delay)
	return tw


## Estica no sentido em que voa: y = comprimento, x = largura.
func stretch(x: float, y: float) -> void:
	body.scale = Vector3(x, y, 1.0)


## Achata no impacto e volta com estalo.
func squash(x: float, y: float, time := 0.22) -> void:
	stretch(x, y)
	create_tween().tween_property(body, "scale", Vector3.ONE, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Salto de quem esta na mesa quando algo bate perto. "bounce" acrescenta um quique ao cair.
## Se ela ja estiver no ar, o salto novo parte de onde ela esta.
func hop(height: float, time: float, delay := 0.0, twist := 0.0, bounce := false) -> void:
	var tw := create_tween()
	var before := _hops.duplicate()
	var start := {"rise": 0.0, "turn": Quaternion.IDENTITY}
	_hops.append(tw)
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback(func():
		for old: Tween in before:
			old.kill()
			_hops.erase(old)
		start["rise"] = _rise
		start["turn"] = _turn)
	tw.tween_method(_arc.bind(height, twist, start), 0.0, 1.0, time)
	if bounce:
		tw.tween_method(_arc.bind(height * 0.14, twist * 0.1, {"rise": 0.0, "turn": Quaternion.IDENTITY}), 0.0, 1.0, time * 0.30)


func _arc(t: float, height: float, twist: float, start: Dictionary) -> void:
	var up := 4.0 * t * (1.0 - t)
	var left := (1.0 - t) * (1.0 - t)
	_rise = up * height + start["rise"] * left
	_turn = Quaternion.from_euler(Vector3(up * twist, sin(t * TAU) * twist * 0.4, up * twist * 0.6)) * Quaternion.IDENTITY.slerp(start["turn"], left)
	var turn := Basis(_turn)
	body.global_transform = Transform3D((turn * global_transform.basis).scaled_local(body.scale), spot + turn * (global_position - spot) + Vector3.UP * _rise)


static func lying(face_up: bool, sideways := false) -> Quaternion:
	var q := FACE_UP
	if sideways:
		q = Quaternion(Vector3.UP, PI * 0.5) * q
	if not face_up:
		q = q * Quaternion(Vector3.UP, PI)
	return q
