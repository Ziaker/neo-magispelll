class_name Rig
extends Camera3D
## Camera: a visao escolhida, a aproximacao do golpe e o tremor.

static var HALF := 0.32491970       ## tangente de meia tela: 540 pixels, a 1 metro da camera

## Lente aberta e camera baixa, perto da mesa: altura, distancia ao meio, inclinacao e lente. Vazio = visao antiga.
const LENS := 0.32491970             ## e a de fabrica
const SEATS := {"forte": [2.23, 3.680, 42.7, 0.9391], "media": [3.0, 4.586, 36.4, 0.7105],
	"afastado": [3.880, 4.652, 41.99, 0.7714, 9.6], "longe": [4.829, 5.915, 36.54, 0.6353, 11.4]}
static var seat: Array = []
static var FAR := 1.0           ## o que e medido a partir da camera chega esse tanto mais perto, do mesmo tamanho


static func sit(name: String) -> void:
	seat = SEATS.get(name, [])
	if not seat.is_empty():
		FAR = LENS / float(seat[3])
		HALF = seat[3]


var inv := Transform3D()      ## o inverso de "goal", feito uma vez por mudanca
var goal := Transform3D():    ## para onde a camera vai, sem tremor
	set(v):
		goal = v
		inv = v.affine_inverse()
var here := Transform3D()     ## onde ela esta agora, sem tremor
var _move: Tween
var _shake := 0.0
var _shake_time := 1.0
var _left := 0.0
var _next := 0.0
var _jolt := Vector3.ZERO     ## x, y e giro sorteados
var _was := Vector3.ZERO      ## e o sorteio anterior


func _ready() -> void:
	keep_aspect = Camera3D.KEEP_WIDTH
	fov = 36.0
	near = 0.3
	far = 80.0


## Tela mais larga que 1080 mostra mais vazio dos lados, com tudo do mesmo tamanho.
func widen(width: float) -> void:
	fov = rad_to_deg(2.0 * atan(HALF * width / 1080.0))


## Ponto no espaco da camera a partir de pixels de uma tela de 1080 x 1920.
func at(px: Vector2, depth: float) -> Vector3:
	var half := HALF * depth
	return Vector3((px.x / 540.0 - 1.0) * half, (960.0 - px.y) / 540.0 * half, -depth)


## Onde um ponto do mundo aparece nessa mesma tela quando a camera chegar.
func to_px(p: Vector3) -> Vector2:
	return _flat(inv * p)


func px_from(view: Transform3D, p: Vector3) -> Vector2:
	return _flat(view.affine_inverse() * p)


func _flat(local: Vector3) -> Vector2:
	var k := 540.0 / (HALF * -local.z)
	return Vector2(540.0 + local.x * k, 960.0 - local.y * k)


func move(to: Transform3D, time: float, trans := Tween.TRANS_CUBIC, eased := Tween.EASE_OUT) -> void:
	goal = to
	if _move != null:
		_move.kill()
	if time <= 0.0:
		here = to
		global_transform = to
		return
	var from := here
	_move = create_tween()
	_move.tween_method(func(t: float): here = from.interpolate_with(to, t), 0.0, 1.0, time).set_trans(trans).set_ease(eased)


## O tremor mais forte manda. E erratico: um sorteio novo a cada 1/40 de segundo, em tempo real. Na camera
## lenta ele continua vivo, so que menor.
func shake(strength: float, time: float) -> void:
	if Prefs.shake and strength >= _shake * _left / _shake_time:
		_shake = strength
		_shake_time = time
		_left = time


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	_next -= delta / maxf(Engine.time_scale, 0.01)
	if _next <= 0.0:
		_next = 1.0 / 40.0
		_was = _jolt
		_jolt = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
	var j := _was.lerp(_jolt, 1.0 - _next * 40.0)
	if _left <= 0.0 and global_transform == here:
		return  # parada: escrever a mesma pose faria a mesa inteira ser refeita a toa
	var s := _shake * pow(_left / _shake_time, 1.5) * lerpf(0.22, 1.0, Engine.time_scale)
	global_transform = here * Transform3D(Basis(Vector3.BACK, j.z * s * 0.16), Vector3(j.x * s, j.y * s, 0))
