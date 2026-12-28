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

static var _mesh: ArrayMesh

var rank: int               ## 0 = As, 1 a 9 = 2 a 10, 10 a 12 = J, Q, K
var side: int
var copied := 0              ## valor que o As copiou; 0 = As cru ou outra carta
var label := ""              ## como as regras a chamam, se ela veio da mao da Besta
var _printed := false        ## e se ele ja aparece na face
var id := -1                 ## a carta do motor de regras; -1 = ainda nao se sabe qual e
var body := Node3D.new()
var thrust := 1200.0         ## quanto do embalo de um oponente o voo aproveita, no maximo, em pixels por segundo
var leads := false          ## sai da boca por cima de tudo, em vez de por tras dela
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
var rest := 0.0             ## altura em que ela descansa; acima disso esta no ar
var drift := Vector2.ZERO    ## velocidade dela na tela enquanto alguem a segura, em pixels por segundo
var twirl := 0.0             ## e a do giro, em radianos por segundo: o lancamento continua as duas
var speed := Vector2.ZERO    ## o mesmo, exato no ultimo quadro, para quem esta presa na mao pelo Giro
var spin := Vector3.ZERO     ## e o giro dela visto da camera: eixo vezes radianos por segundo
var pull := Vector2.ZERO     ## quanto ela ja cedeu ao puxao, em pixels
var tilt := 0.0              ## e para que lado ela pende, de -1 a 1
var revealed := false        ## ja revelada: entra no campo com a face para cima
var spot := Vector3.ZERO    ## centro do slot ou do monte: quem divide o mesmo salta como um corpo so
var mates: Array[Card] = []    ## os outros reforcos do mesmo slot, quando esta e o primeiro deles
var _rise := 0.0
var _seen := Vector2.INF     ## onde ela estava na tela no quadro anterior
var _rolled := 0.0
var _turn := Quaternion.IDENTITY  ## giro do salto
var _face: Vector2
var _scratches: Array[MeshInstance3D] = []
var concealed := false       ## o valor dela esta escondido dos dois lados
var _seals: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _hops: Array[Tween] = []


func setup(r: int, suit: int, owner_side: int) -> Card:
	rank = r
	side = owner_side
	add_to_group("cards")
	if _mesh == null:
		_mesh = Shapes.card(W, H, 0.035)
	add_child(body)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mats = [Kit.card(54 if r == 54 else suit * 13 + r, side), Kit.card(52 + side, side), Kit.card(52 + side, side)]
	_mats[2].set_shader_parameter("solid", 1.0)
	for i in 3:
		mi.set_surface_override_material(i, _mats[i])
	body.add_child(mi)
	_face = _mats[0].get_shader_parameter("cell")
	return self


## A face de uma carta das regras: valor (0 = As, 54 = Coringa) e naipe na folha de desenhos.
static func face_of(card_rank: int, card_suit: int) -> Array:
	if card_rank == CardData.JOKER:
		return [54, 0]
	return [0 if card_rank == CardData.ACE else card_rank - 1, (card_suit + 3) % 4]


## So agora se sabe que carta e esta: a do oponente chega a mesa sem que a tela conheca o valor dela.
func become(said: String) -> void:
	label = said
	var ranks := CardData.LETTERS.values()
	var parts := said.split("=")  # As transformado: "A♠=8"
	var letter := parts[0] if parts[0] in ranks else parts[0].left(-1)  # o Coringa nao tem naipe
	var r: int = CardData.LETTERS.keys()[ranks.find(letter)] if letter in ranks else int(letter)
	var face := face_of(r, CardData.SUITS.find(parts[0].right(1)))
	rank = face[0]
	var index: int = face[1] * 13 + rank
	_face = Vector2(index % Kit.ATLAS_COLS, index / Kit.ATLAS_COLS)
	copied = int(parts[1]) if parts.size() > 1 else 0
	_printed = copied > 0


## Carta oculta tem verso dos dois lados: nenhuma animacao consegue mostrar o valor dela.
func conceal(on: bool) -> void:
	concealed = on
	_mats[0].set_shader_parameter("cell", _mats[1].get_shader_parameter("cell") if on else _face)
	_mats[0].set_shader_parameter("to_rank", copied - 1.0 - rank)  # contado a partir do numero dela na folha
	_mats[0].set_shader_parameter("base", _face.y * Kit.ATLAS_COLS + _face.x if _printed and not on else -1.0)


## O numero copiado aparece no lugar do A, que fica pequeno embaixo do naipe.
func imprint() -> void:
	_printed = true
	_mats[0].set_shader_parameter("copy", 1.0)
	conceal(false)


## O valor ja e conhecido, mas so aparece na batida do Carimbo.
func hide_copy() -> void:
	_printed = false


## As que ainda nao copiou nada: nao vai a mesa.
func raw_ace() -> bool:
	return rank == 0 and copied == 0


func add_scratch(mark: MeshInstance3D) -> void:
	body.add_child(mark)
	_scratches.append(mark)
	_mats.append(mark.material_override)
	param("front", front)


## A caminho do descarte a carta perde rasura, brilho e revelacao pendente.
func clean(time: float) -> void:
	conceal(false)
	if _printed:  # no Cemiterio ele volta a ser um As cru
		create_tween().tween_method(func(v: float): _mats[0].set_shader_parameter("copy", v), 1.0, 0.0, time)
		copied = 0
		_printed = false
	for q in _seals:
		q.create_tween().tween_property(q, "scale", Vector3.ONE * 0.01, time).finished.connect(unseal.bind(q))
	param("burn", 0.0)
	for p in ["glow", "dim", "flash"]:
		var now: Variant = _mats[0].get_shader_parameter(p)
		if now != null and now > 0.0:
			tween_param(p, now, 0.0, time)
	if not _scratches.is_empty():
		tween_param("fade", 1.0, 0.0, time).tween_callback(_drop_scratches)


func _drop_scratches() -> void:
	for m in _scratches:
		_mats.erase(m.material_override)
		m.queue_free()
	_scratches.clear()


## O selo de uma palavra-chave vive na carta e recebe tudo o que ela recebe.
func seal(q: MeshInstance3D) -> void:
	body.add_child(q)
	_seals.append(q)
	_mats.append(q.material_override)
	for p in ["front", "lift", "dim", "bend"]:
		var now: Variant = _mats[0].get_shader_parameter(p)
		if now != null:
			q.material_override.set_shader_parameter(p, now)


func unseal(q: MeshInstance3D) -> void:
	_seals.erase(q)
	_mats.erase(q.material_override)
	q.queue_free()


## Deitada na mesa: descansa nesta altura e sobe e desce com ela.
func lie_down(height: float) -> void:
	rest = height
	front = ON_TABLE
	add_to_group("field")


## Saiu da mesa: nenhuma onda ou salto mexe mais com ela.
func pick_up() -> void:
	remove_from_group("field")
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
	return copied if copied > 0 else rank + 1


## Pelas regras, magias (J, Q, K) e o As cru nao vao ao campo.
func playable() -> bool:
	return (rank >= 1 and rank <= 9) or copied > 0


## Anota o movimento de quem esta na mao, visto na tela, sem os tremores de um quadro so.
func follow(px: Vector2, roll: float, delta: float) -> void:
	if _seen != Vector2.INF and delta > 0.0:
		var w := 1.0 - exp(-minf(delta, 1.0 / 30.0) * 40.0)
		drift = drift.lerp(((px - _seen) / delta).limit_length(6000.0), w)
		twirl = lerpf(twirl, clampf(angle_difference(_rolled, roll) / delta, -12.0, 12.0), w)
	_seen = px
	_rolled = roll


## O mesmo, sem amaciar: a pose "to" e a que ela vai ter agora, no espaco da camera.
func track(rig: Rig, to: Transform3D, delta: float) -> void:
	var turn := to.basis.get_rotation_quaternion() * quaternion.inverse()
	if turn.w < 0.0:
		turn = -turn
	speed = (rig.px_from(Transform3D.IDENTITY, to.origin) - rig.px_from(Transform3D.IDENTITY, position)) / delta
	spin = turn.get_axis() * turn.get_angle() / delta if turn.get_angle() > 0.0001 else Vector3.ZERO
	twirl = lerpf(twirl, spin.z, 1.0 - exp(-delta * 25.0))


func forget() -> void:
	drift = Vector2.ZERO
	twirl = 0.0
	speed = Vector2.ZERO
	spin = Vector3.ZERO
	pull = Vector2.ZERO
	tilt = 0.0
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
