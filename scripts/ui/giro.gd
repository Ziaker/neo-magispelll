class_name Giro
extends RefCounted
## O voo da sua carta no Giro, so a conta: do estado em que ela saiu da mao ate a pose exata do slot.
##
## A rota e uma curva unica desenhada na tela, que abre para um lado e fecha no slot. Tudo e funcao do tempo,
## entao a taxa de quadros nao muda o movimento. No primeiro instante lugar, velocidade, giro, tamanho e forma sao
## os que ela tinha na mao.

const LEASH := Vector2(55, 135)            ## quanto a carta cede ao puxao enquanto esta presa, em pixels
const REACH := Vector2(160, 230)           ## e o puxao em que ela ja cedeu quase tudo
const REST := 0.15                         ## forca de quem solta parado; o puxao com tudo vale 1
const FORCES := [0.15, 0.55, 1.0]
## Quanto o centro da carta se afasta do slot nas tres forcas, em pixels: nos slots dos lados e no do meio.
const OPENS := [[105.0, 173.0, 240.0], [225.0, 318.0, 410.0]]
## Pontos que fecham a curva: quanto do caminho ja andou e quanto da largura, nos lados e no meio.
const CLOSES := [[0.291, 0.7, 0.519, 0.931, 0.911, 0.53], [0.3, 1.049, 0.902, 1.204, 1.113, 0.217]]
const TURNS := 2.0
const SIDEWAYS := 0.12                     ## fracao do puxao com tudo: daqui para cima o lado vem do gesto
const FLIP := Quaternion(0.0, 1.0, 0.0, 0.0)
const SAMPLES := 160
const MARGIN := 125.0                      ## o centro da carta nao chega mais perto que isso da borda da tela

var time := Throws.WHIRL
var force := REST
var side := 1.0                            ## para que lado a curva abre
var way := -1.0                            ## sentido das voltas
var apex := 0.6                            ## quando ela esta mais aberta, de 0 a 1
var length := 0.0                          ## da curva, em pixels
var _rig: Rig
var _view: Transform3D
var _points := PackedVector2Array()
var _along := PackedFloat32Array()         ## distancia andada em cada amostra da curva
var _d0: float
var _d1: float
var _size0: float
var _size1: float
var _rot0: Quaternion
var _axis := Vector3.UP
var _angle := 0.0
var _spin: Vector3                         ## giro que ela trazia da mao: eixo vezes radianos por segundo
var _flip := Quaternion.IDENTITY
var _body: Vector3
var _bend: float
var _speed0: float
var _aside: Vector2                        ## parte da velocidade da mao que nao segue a curva
var _push: float
var _held: float                           ## quanto o arranque espera, para nao somar com a velocidade da mao


## Quanto a carta presa se afasta do lugar dela na mao com o dedo a "pull" pixels de onde pegou.
static func give(pull: Vector2) -> Vector2:
	return Vector2(LEASH.x * tanh(pull.x / REACH.x), LEASH.y * tanh(pull.y / REACH.y))


## "flick" e o puxao na tela, de 0 a 1. "lying" e a pose final dela, no slot.
func setup(card: Card, lying: Transform3D, flick: Vector2, rig: Rig) -> Giro:
	_rig = rig
	_view = rig.goal
	_flip = Quaternion.IDENTITY if card.revealed else FLIP
	force = lerpf(REST, 1.0, minf(flick.length(), 1.0))
	var from := card.global_transform
	var middle := absf(lying.origin.x) < Arena.SLOT_X * 0.5
	if absf(flick.x) > SIDEWAYS:
		side = signf(flick.x)
	elif absf(card.speed.x) > 300.0:
		side = signf(card.speed.x)  # o dedo virou no fim: vale para onde a carta ia
	else:
		side = -1.0 if lying.origin.x < 0.0 and not middle else 1.0
	_d0 = _depth(from.origin)
	_d1 = _depth(lying.origin)
	_size0 = from.basis.get_scale().x
	_size1 = lying.basis.get_scale().x
	_rot0 = from.basis.get_rotation_quaternion()
	var turn := lying.basis.get_rotation_quaternion() * _flip * _rot0.inverse()
	if turn.w < 0.0:
		turn = -turn
	_angle = turn.get_angle()
	if _angle > 0.0001:
		_axis = turn.get_axis()
	_spin = _view.basis * card.spin
	way = signf(card.twirl) if absf(card.twirl) > deg_to_rad(30.0) else -side
	_body = card.body.scale
	_bend = card.bend() * (1.0 if card.revealed else -1.0)
	_draw(rig.to_px(from.origin), rig.to_px(lying.origin), 1 if middle else 0, card.speed)
	return self


func _draw(p0: Vector2, p1: Vector2, kind: int, speed: Vector2) -> void:
	var d := p1 - p0
	# Em cada ponto: quanto do caminho ate o slot ele ja andou e quanto da largura ele se abre.
	var plan := PackedVector2Array([Vector2.ZERO, Vector2(0.05, 0.0), Vector2(0.13 + 0.03 * force, 0.06 - 0.03 * force), Vector2(0.26 + 0.05 * force, 0.62 - 0.08 * force)])
	for i in 3:
		plan.append(Vector2(CLOSES[kind][i * 2], CLOSES[kind][i * 2 + 1]))
	plan.append(Vector2(1.0, 0.0))
	# A largura que leva a carta ate a abertura pedida, sem sair da tela.
	var opens: float = lerpf(OPENS[kind][0], OPENS[kind][1], inverse_lerp(FORCES[0], FORCES[1], force)) if force < FORCES[1] \
			else lerpf(OPENS[kind][1], OPENS[kind][2], inverse_lerp(FORCES[1], FORCES[2], force))
	# Quem vem do outro lado da mao ja atravessa a tela: abre menos, para a curva nao apertar no fim.
	var off := side * (p0.x - p1.x)
	opens *= 1.0 - 0.4 * smoothstep(60.0, 400.0, -off)
	var over := 1.0 - 0.6 * smoothstep(60.0, 400.0, absf(off))
	# Quem ja sai aberto para esse lado sobe por fora, em vez de cortar reto para o slot.
	opens = minf(maxf(opens, off + 40.0), 540.0 - MARGIN - side * (p1.x - 540.0))
	var width := INF
	for i in range(1, SAMPLES):
		var at := _spline(plan, float(i) / SAMPLES)
		if at.y > 0.25:
			width = minf(width, (opens - side * (p0.x + d.x * minf(at.x, 1.0) - p1.x)) / at.y)
	width = maxf(width, 50.0)
	_points.clear()
	for k in plan:
		# So a altura passa do slot, para a carta chegar por cima; de lado ela nunca passa e volta.
		_points.append(p0 + Vector2(d.x * minf(k.x, 1.0) + side * width * k.y, d.y * (minf(k.x, 1.0) + maxf(k.x - 1.0, 0.0) * over)))
	# A curva nasce na direcao em que a mao ia, e vira aos poucos.
	var follow := smoothstep(60.0, 400.0, speed.length())
	var turned := speed.normalized() - d.normalized()
	_points[1] += turned * d.length() * 0.05 * follow
	_points[2] += turned * d.length() * 0.14 * follow
	_points[3] += turned * d.length() * 0.10 * follow
	for i in [2, 3]:  # sem levar a carta para fora da tela
		_points[i].x = clampf(_points[i].x, MARGIN, 1080.0 - MARGIN)
	_along.clear()
	_along.append(0.0)
	var last := p0
	for i in SAMPLES:
		var at := _spline(_points, (i + 1.0) / SAMPLES)
		_along.append(_along[-1] + last.distance_to(at))
		last = at
	length = _along[-1]
	# A velocidade da mao se divide: o que ja vai na direcao da curva corre por ela, e o resto se apaga aos poucos.
	var ahead := (_points[1] - p0).normalized()
	_speed0 = clampf(speed.dot(ahead) * time, 0.0, length)
	_aside = speed * time - ahead * _speed0
	_held = smoothstep(0.0, 200.0, speed.length())
	_push = (length - _speed0 * 0.25) / (7.0 / 12.0)
	var far := -INF
	for i in range(1, 60):
		var x := side * _screen(i / 60.0).x
		if x > far:
			far = x
			apex = i / 60.0


## B-spline cubica presa nas pontas: uma curva so, sem quina.
static func _spline(points: PackedVector2Array, x: float) -> Vector2:
	var spans := points.size() - 3
	var at := clampf(x, 0.0, 1.0) * spans
	var i := mini(int(at), spans - 1)
	var d := [points[i], points[i + 1], points[i + 2], points[i + 3]]
	for r in range(1, 4):
		for j in range(3, r - 1, -1):
			var low := float(clampi(i - 3 + j, 0, spans))
			var high := float(clampi(i + 1 + j - r, 0, spans))
			d[j] = d[j - 1].lerp(d[j], (at - low) / (high - low))
	return d[3]


## Onde a carta aparece na tela.
func _screen(u: float) -> Vector2:
	var left := 1.0 - u
	# Com mais forca ela arranca igual ao gesto e guarda a aceleracao para o fim.
	var k := 0.75 - 0.17 * force
	var s := _speed0 * (1.0 - left * left * left * left) / 4.0 + _push * (k * u * u * (1.0 - _held * pow(left, 6.0)) + (7.0 / 12.0 - k) * u * u * u)
	var i := clampi(_along.bsearch(s), 1, SAMPLES)
	var x := (i - 1 + clampf(inverse_lerp(_along[i - 1], _along[i], s), 0.0, 1.0)) / SAMPLES
	return _spline(_points, x) + _aside * u * left * left * left * left


func _place(u: float) -> Vector3:
	return _view * _rig.at(_screen(u), lerpf(_d0, _d1, 0.62 * u * u + 0.38 * u * u * u))


func _depth(p: Vector3) -> float:
	return -(_view.affine_inverse() * p).z


## 0 a 1: sai devagar, tem o pico depois do meio e para macio.
static func _soft(u: float) -> float:
	return 0.3 * (3.0 * u * u - 2.0 * u * u * u) + 0.7 * (4.0 * u * u * u - 3.0 * u * u * u * u)


func pose(u: float) -> Transform3D:
	var ease := smoothstep(0.0, 1.0, u)
	var pos := _place(u)
	var a := maxf(u - 0.004, 0.0)
	var b := minf(u + 0.004, 1.0)
	var speed := (_screen(b) - _screen(a)) / ((b - a) * time)
	var rest := _spin * time * u * pow(1.0 - u, 4.0)
	var rot := Quaternion(_axis, _angle * ease) * _rot0
	if rest.length() > 0.00001:
		rot = Quaternion(rest.normalized(), rest.length()) * rot
	var bank := deg_to_rad(12.0 + 26.0 * force) * clampf(speed.x / 2600.0, -1.0, 1.0) * smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.62, 1.0, u))
	rot = Quaternion(_view.basis.z, -bank) * rot * Quaternion(Vector3.BACK, way * TAU * TURNS * _soft(u)) * _flip.inverse()
	# O tamanho que se ve muda liso, por mais que a carta se afaste.
	var size := lerpf(_size0 / _d0, _size1 / _d1, ease) * _depth(pos)
	var along := 1.0 + (0.05 + 0.33 * force) * minf(speed.length() / 3200.0, 1.0) * smoothstep(0.05, 0.40, u) * (1.0 - smoothstep(0.80, 1.0, u))
	return Transform3D(Throws._smear(Basis(rot.normalized()).scaled(Vector3.ONE * size), (_place(b) - _place(a)).normalized(), along), pos)


## A forma que ela tinha na mao se desfaz aos poucos.
func body(u: float) -> Vector2:
	var kept := 1.0 - smoothstep(0.0, 0.62, u)
	return Vector2(lerpf(1.0, _body.x, kept), lerpf(1.0, _body.y, kept))


## A curvatura chega um pouco depois do giro. No verso da carta ela tem o sinal trocado.
func bend(u: float) -> float:
	var late := sin(PI * maxf(u - 0.10, 0.0) / 0.9)
	var seen := -_bend if _flip != Quaternion.IDENTITY else _bend
	seen = seen * (1.0 - smoothstep(0.0, 0.62, u)) + (0.05 + 0.15 * force) * late * late * (1.0 - smoothstep(0.65, 0.92, u))
	return seen if _flip == Quaternion.IDENTITY else -seen
