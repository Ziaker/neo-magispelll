class_name Throws
extends Node3D
## 3 versoes de lancar e 3 de chegar. Qualquer lancamento combina com qualquer chegada, e os dois lados usam as
## mesmas. Da mao ate tocar a mesa passam no maximo 0,4 s.
##
## Todo voo e a continuacao do arraste: a carta sai com o lugar, a velocidade, o giro, o tamanho e a forma que
## tinha na mao. A rota e desenhada na tela, para nenhum quadro pular, e a distancia da camera muda por fora dela.

const LAUNCHES := ["Rasante", "Giro", "Cometa"]
const LANDINGS := ["Cravar", "Onda", "Redesenho"]
const GRAZE := 0.50 / 1.5
const WHIRL := 0.52 / 1.5
const COMET := 0.52 / 1.5
const HASTE := 1.3              ## quanto as chegadas correm, com as lascas e a onda delas
const DROP := 0.055 / HASTE     ## queda final da Onda
const SETTLE := 0.2             ## tempo que o Giro leva para assentar
const DIVES := [Vector2(210, 110), Vector2(170, 150), Vector2(120, 190)]   ## a volta do Giro da Besta em cada slot, em pixels
const FALL := [10.0, 1.0 / DROP, 3.0]      ## velocidade com que ele e o Cometa entregam a carta a cada chegada
const TOUCH := 0.36                        ## quando o Rasante encosta na mesa
const RISE := 0.50                         ## o Cometa sobe ate aqui, trava no alto e
const DIVE := 0.60                         ## daqui em diante mergulha
const LOUD := 8                 ## valor revelado que ja levanta onda na mesa
const TIP := Vector3(0.5, 0.715, 0)        ## quina da carta, de onde sai o rastro
const APEX := 5.0               ## a que distancia da camera o cometa trava
const OVER_ALL := 99.0          ## "front" de quem passa ate por cima da sua mao
const OVER_TAIL := 3.0          ## e de quem mergulha com a cauda do cometa entre ele e a camera
## Os sete tracos da cauda do cometa: quanto de branco e a largura de cada um.
const BEAM := [[0.0, 0.07], [0.5, 0.035], [0.1, 0.09], [0.9, 0.05], [0.1, 0.09], [0.5, 0.035], [0.0, 0.07]]

var fx: Fx
var arena: Arena
var rig: Rig
var desk := 1408.0              ## topo do seu painel, em pixels: abaixo dele o rastro nao aparece


## Leva a carta de onde esta ate "to", que e a posicao final dela, deitada no slot. "flick" e o puxao de
## quem lancou, na tela: direcao e forca, de 0 a 1. "way", se houver, faz o voo no lugar do lancamento escolhido.
func play(card: Card, to: Transform3D, launch: int, landing: int, flick := Vector2.ZERO, way := Callable()) -> void:
	var from := card.global_transform
	var enter := _entry(landing, to)
	if way.is_valid():
		launch = -1
		await way.call(enter)
	match launch:
		0: await _graze(card, from, enter, to, landing, flick)
		1:
			if card.side == Kit.Side.MAGO:
				await _whirl(card, to if landing == 1 else enter, landing, flick)
			else:
				await _swing(card, from, enter, to, landing)
		2: await _comet(card, from, enter, to, landing, flick)
	card.stretch(1.0, 1.0)
	card.param("bend", 0.0)
	card.lie_down(to.origin.y)  # daqui em diante ela sobe e desce com a mesa
	if launch == 2:
		card.front = OVER_TAIL
	match landing:
		0: await _stick(card, to)
		1:
			if launch == 1 and card.side == Kit.Side.MAGO:
				await _smack(card, to)
			else:
				await _slam(card, to, launch != 0)
		2: await _redraw(card, to)
	card.global_transform = to
	card.front = Card.ON_TABLE


## O lado de la fica mais longe da camera: os efeitos dele crescem o bastante para terem o mesmo tamanho na tela.
static func _far(side: int) -> float:
	return 1.0 if side == Kit.Side.MAGO else 1.15


func _ribbon(side: int, ink: Color, width: float, seconds: float) -> Ribbon:
	return fx.ribbon(ink, width * _far(side), seconds)


func _sparks(side: int, count: int, white: float, params: Dictionary) -> void:
	params["size"] *= _far(side)
	params["speed"] *= _far(side)
	fx.sparks(count, Kit.hot(side, white), params)


## Lascas da chegada: o mesmo desenho no ar, percorrido mais depressa.
func _chips(side: int, count: int, white: float, params: Dictionary) -> void:
	params["speed"] *= HASTE
	params["gravity"] = params.get("gravity", 9.0) * HASTE * HASTE
	params["life"] /= HASTE
	_sparks(side, count, white, params)


## O contorno que se abre no pouso, do tamanho e na posicao da carta.
func _outline(to: Transform3D, size: float, ink: Color, time: float, from: float, width: float) -> void:
	_ring(to.origin + Vector3.UP * 0.05, size * to.basis.x.length(), ink, time, from, 0.95, {"boxy": 1.0, "width": width, "across": absf(to.basis.x.z) > 0.1})


## Contorno ou anel riscado na mesa: passa por cima da onda e acaba na borda.
func _ring(at: Vector3, size: float, ink: Color, time: float, from: float, to: float, params := {}) -> void:
	params["border"] = Arena.HALF if absf(at.x) < Arena.HALF.x else Vector2(99, 99)  # a Zona Monstro fica fora da mesa
	if not params.has("front"):
		params["front"] = 0.8
	fx.ring(at, size, ink, time, true, from, to, params)


func _pose(card: Card, pos: Vector3, rot: Quaternion, size: float) -> void:
	card.global_transform = Transform3D(Basis(rot.normalized()).scaled(Vector3.ONE * size), pos)


## No comeco a sua carta ainda passa por cima da mao.
func _lead(card: Card, t: float, front := Card.FLYING) -> void:
	if card.leads:
		card.front = OVER_ALL + 1.0 if t < 0.45 else front
		return
	card.front = OVER_ALL if card.side == Kit.Side.MAGO and t < 0.30 else front


func _in_sight(p: Vector3) -> bool:
	return rig.to_px(p).y < desk


## Pose em que o voo entrega a carta para cada chegada.
func _entry(landing: int, to: Transform3D) -> Transform3D:
	match landing:
		0: return _standing(to, deg_to_rad(108.0))
		1: return to.translated(Vector3.UP * 1.0)
	return to.translated(Vector3.UP * 0.30)


## Borda da carta mais perto da camera, onde ela crava.
func _foot(to: Transform3D) -> Vector3:
	return to.origin + Vector3.BACK * (absf(to.basis.y.z) * Card.H + absf(to.basis.x.z) * Card.W) * 0.5


## A carta girada em volta dessa borda: 0 = deitada, PI / 2 = em pe, sempre com o verso para nos.
func _standing(to: Transform3D, angle: float) -> Transform3D:
	var foot := _foot(to)
	var turn := Basis(Vector3.RIGHT, angle)
	return Transform3D(turn * to.basis, foot + turn * (to.origin - foot) + Vector3.DOWN * 0.13 * sin(angle))


## Na chegada "Redesenho" a carta se desfaz em giz no fim do voo.
func _dissolve(card: Card, t: float, enter: Transform3D, seconds: float, state: Dictionary) -> void:
	card.param("burn", smoothstep(0.55, 0.97, t))
	if t > 0.62 and not state.has("dust"):
		state["dust"] = true
		_sparks(card.side, 96, 0.2, {"from": card.global_position, "to": enter.origin, "sweep": seconds * 0.36, "aim": Vector3.UP * 0.3,
			"spread": 0.9, "speed": 1.6, "gravity": 3.0, "life": 0.45, "size": Vector2(0.026, 0.09)})


# ---------------------------------------------------------------------- lancar

## Rasante: o puxao leva a carta ate a mesa e ela corre rente, arrancando o giz. O embalo que sobra vira uma
## derrapagem em volta do slot; solta parada perto dele, ela recua num arco para tomar distancia.
func _graze(card: Card, from: Transform3D, enter: Transform3D, to: Transform3D, landing: int, flick: Vector2) -> void:
	var side := card.side
	var way := signf(flick.x) if absf(flick.x) > 0.12 else 1.0
	var force := flick.length()
	var view := rig.goal
	var end := Vector3(to.origin.x, 0.09, to.origin.z)
	var p0 := rig.to_px(from.origin)
	var p1 := rig.to_px(end)
	var d0 := _depth(from.origin)
	var v0 := _push(card) * GRAZE
	# Chega ainda correndo para a frente, e mais devagar quanto mais forte foi o puxao.
	var near := Vector3.BACK * Arena.toward(side)
	var v1 := (p1 - rig.to_px(end + near)) * lerpf(2.2, 0.8, minf(force * 2.0, 1.0))
	var back := (rig.to_px(end + near) - p1).normalized() * clampf(430.0 - p0.distance_to(p1), 0.0, 270.0) * (1.0 - smoothstep(0.0, 0.35, force))
	if card.thrust > 1200.0:
		back = Vector2.ZERO  # ja vem embalada: nada de recuar
	var skid := Vector2(minf(150.0, 380.0 - way * (p1.x - 540.0)) * way, -110.0) * smoothstep(0.05, 0.45, force)
	# Puxao forte demais para a distancia perde o embalo mais cedo, para nao passar do slot.
	var brake := clampf(0.5 * v0.length() / maxf(p0.distance_to(p1), 60.0), 2.0, 6.0)
	var s0 := from.basis.get_scale().x
	var size := to.basis.get_scale().x
	var q0 := from.basis.get_rotation_quaternion()
	var q1 := enter.basis.get_rotation_quaternion()
	var body := card.body.scale
	var bent := card.bend()
	var place := func(t: float) -> Vector3:
		var s := sin(PI * t)
		var px := p0 * _keep(t) + p1 * (1.0 - _keep(t)) + v0 * t * pow(1.0 - t, brake) + v1 * _reach(t) + back * s * s * (1.0 + 0.6 * cos(PI * t)) \
				+ Vector2(skid.x, skid.y * 2.6 * cos(PI * t)) * s * s
		return view * rig.at(px, lerpf(d0, _on_table(px), smoothstep(0.0, TOUCH, t)))
	# O giz so comeca dentro da mesa: a carta da Besta chega rente antes da borda.
	var touch := TOUCH
	var hit: Vector3 = place.call(touch)
	while touch < 0.7 and absf(hit.z) > Arena.HALF.y:
		touch += 0.02
		hit = place.call(touch)
	var dir := (end - hit).normalized()
	if dir.dot(-near) < 0.6:
		dir = -near  # derrapando, ela continua virada para a frente
	var across := dir.cross(Vector3.UP)
	var flat := Quaternion(Vector3.UP, atan(dir.x / dir.z)) * Card.lying(false)
	var ink := Kit.hot(side, 0.15)
	var trail: Array[Ribbon] = []
	for r in [[ink, 0.060, 0.30], [ink, 0.060, 0.30], [Kit.hot(side, 0.6), 0.034, 0.22], [Kit.hot(side, 0.6), 0.026, 0.18], [Color.WHITE, 0.040, 0.24]]:
		trail.append(_ribbon(side, r[0], r[1], r[2]))
	var state := {}
	fx.sfx("card-throw", 1.15 + 0.25 * force, -5.0)
	var run := func(t: float):
		_lead(card, t)
		var pos: Vector3 = place.call(t)
		var down := smoothstep(0.0, TOUCH, t)
		var w := smoothstep(0.80, 1.0, t)
		var rot := _roll_over(card, q0, flat, down, card.twirl * GRAZE * _leave(t), way, smoothstep(0.02, TOUCH, t)).slerp(_same_side(q1, flat), w)
		var seen := lerpf(s0 / d0, size / _depth(pos), down)
		var lean := Quaternion(Vector3.UP, -0.5 * way * smoothstep(0.05, 0.45, force) * sin(PI * t) * sin(PI * t))
		_pose(card, pos.lerp(enter.origin, w), lean * rot, seen * _depth(pos))
		var kept := 1.0 - smoothstep(0.0, 0.30, t)
		var fast := smoothstep(0.10, 0.45, t) * (1.0 - w)
		card.stretch(lerpf(1.0 - 0.14 * fast, body.x, kept), lerpf(1.0 + (0.45 + 0.25 * force) * fast, body.y, kept))
		card.param("bend", bent * kept - 0.22 * fast)
		if t >= touch:
			if not state.has("wipe"):
				state["wipe"] = arena.wipe(hit, hit, 0.54 * size)
				_wake(hit, end, across, dir, side)
				rig.shake(0.06 + 0.05 * force, 0.34)
				fx.sfx("card-deal", 1.18, -5.0)
			arena.pull_wipe(state["wipe"], pos)
			# Os rastros ficam na mesa: param quando a carta levanta para chegar.
			if w < 0.10:
				var going: Vector3 = pos - place.call(t - 0.03)
				going = Vector3(going.x, 0.0, going.z).normalized()
				var aside := going.cross(Vector3.UP)
				var tail := pos - going * 0.55 * size
				for i in 5:
					trail[i].add(tail + [aside * 0.50, aside * -0.50, aside * 0.26 + Vector3.UP * 0.22, aside * -0.18 + Vector3.UP * 0.34, Vector3.UP * 0.12][i])
		if landing == 2:
			_dissolve(card, t, enter, GRAZE, state)
	var tw := create_tween()
	tw.tween_method(run, 0.0, 1.0, GRAZE)
	await tw.finished
	for r in trail:
		r.finish()


## Esteira de giz que espirra para os dois lados, como a de um barco.
func _wake(from: Vector3, to: Vector3, across: Vector3, dir: Vector3, side: int) -> void:
	for sx in [-1.0, 1.0]:
		_sparks(side, 96, 0.1, {"from": from + across * 0.42 * sx, "to": to + across * 0.42 * sx, "sweep": GRAZE * (0.98 - TOUCH),
			"aim": (across * sx + Vector3.UP * 0.85 + dir * 0.35).normalized(), "spread": 0.30, "speed": 4.6, "gravity": 11.0, "drag": 1.4,
			"life": 0.55, "size": Vector2(0.034, 0.075)})


## Giro: a carta sai de perto da mao num arco largo, da duas voltas no plano dela e bate seca no slot.
func _whirl(card: Card, to: Transform3D, landing: int, flick: Vector2) -> void:
	var path := Giro.new().setup(card, to, flick, rig)
	card.conceal(not card.revealed)
	card.front = OVER_ALL
	var trail: Array[Ribbon] = [_ribbon(card.side, Kit.hot(card.side, 0.1), 0.080, 0.20), _ribbon(card.side, Kit.hot(card.side, 0.65), 0.045, 0.16)]
	var state := {"last": 0.0, "apex": false}
	fx.sfx("card-throw", 0.95 + 0.2 * path.force, -4.0)
	var run := func(t: float):
		var steps := clampi(ceili((t - state["last"]) * WHIRL * 240.0), 1, 24)
		for i in steps:
			var at := lerpf(state["last"], t, (i + 1.0) / steps)
			var xf := path.pose(at)
			var out := lerpf(1.0, 0.22, smoothstep(0.52, 0.80, at))
			var tips := [xf * (TIP * -out), xf * (TIP * out)]
			if at > 0.10 and at < 0.98 and tips.all(_in_sight):
				for k in 2:
					trail[k].add(tips[k])
			elif at <= 0.98:
				for r in trail:
					r.restart()  # passou atras do painel: nada de um traco reto ligando os dois lados
		state["last"] = t
		card.global_transform = path.pose(t)
		var shape := path.body(t)
		card.stretch(shape.x, shape.y)
		card.param("bend", path.bend(t))
		if t >= path.apex and not state["apex"]:
			state["apex"] = true
			_sparks(card.side, 24, 0.3, {"from": card.global_position, "aim": Vector3.UP * 0.2, "spread": 1.0, "flat_disc": 1.0, "speed": 4.5, "gravity": 5.0, "life": 0.30, "size": Vector2(0.026, 0.07)})
			fx.sfx("card-apex", 1.05, -6.0)
		if landing == 2:
			_dissolve(card, t, to, WHIRL, state)
	var tw := create_tween()
	tw.tween_method(run, 0.0, 1.0, WHIRL)
	await tw.finished
	for r in trail:
		r.finish()


## O Giro da Besta: desce por fora, girando, e cai no slot ja no embalo do pouso.
func _swing(card: Card, from: Transform3D, enter: Transform3D, to: Transform3D, landing: int) -> void:
	var side := card.side
	var slot := clampi(roundi(to.origin.x / Arena.SLOT_X) + 1, 0, 2)
	var way := 1.0  # sai pelo lado da mao dela, sem passar pelo rosto
	var view := rig.goal
	var p0 := rig.to_px(from.origin)
	var p1 := rig.to_px(enter.origin)
	var d0 := _depth(from.origin)
	var d1 := _depth(enter.origin)
	# Chega com a velocidade com que o pouso continua.
	var fall: Vector3 = Vector3.DOWN * FALL[landing]
	var v0 := _push(card) * WHIRL
	var v1 := (rig.to_px(enter.origin + fall * 0.001) - p1) * 1000.0 * WHIRL
	var sink: float = (view.basis.inverse() * fall).z * -WHIRL
	var loop: Vector2 = DIVES[slot]
	var s0 := from.basis.get_scale().x
	var size := to.basis.get_scale().x
	var q0 := from.basis.get_rotation_quaternion()
	var q1 := enter.basis.get_rotation_quaternion()
	var turns := -way * TAU
	var body := card.body.scale
	var bent := card.bend()
	var trail: Array[Ribbon] = [_ribbon(side, Kit.hot(side, 0.1), 0.080, 0.20), _ribbon(side, Kit.hot(side, 0.65), 0.045, 0.16)]
	var state := {"last": 0.0, "apex": false}
	fx.sfx("card-throw", 0.95, -4.0)
	var place := func(t: float) -> Vector3:
		var s := sin(PI * t)
		var c := cos(PI * t)
		var bulge := Vector2(1.0 + 0.7 * c, 1.0 + 0.5 * c) * s * s  # desce por fora e so depois cruza
		var px := p0 * _keep(t) + p1 * (1.0 - _keep(t)) + v0 * _leave(t) + v1 * _reach(t) + loop * bulge
		return view * rig.at(px, d0 * _keep(t) + d1 * (1.0 - _keep(t)) + sink * _reach(t))
	var pose := func(t: float) -> Transform3D:
		var pos: Vector3 = place.call(t)
		var s := sin(PI * t)
		var ease := 1.0 - _keep(t)
		var spin := turns * ease + card.twirl * WHIRL * _leave(t)
		var rot := Quaternion(view.basis.y, 0.55 * way * s * s) * Quaternion(view.basis.x, 0.60 * s * s) \
				* _roll_over(card, q0, q1, ease, spin, way, smoothstep(0.10, 0.48, t))
		# O tamanho que se ve muda liso, por mais que a carta se afaste.
		var seen := lerpf(s0 / d0, size / d1, ease) * (1.0 + 0.28 * s * s)
		var b := Basis(rot.normalized()).scaled(Vector3.ONE * seen * -(view.affine_inverse() * pos).z)
		var step: Vector3 = place.call(minf(t + 0.01, 1.0)) - place.call(maxf(t - 0.01, 0.0))
		var pace := rig.to_px(pos + step * 0.5).distance_to(rig.to_px(pos - step * 0.5)) / (0.02 * WHIRL)
		var pull := minf(pace / 5000.0, 1.0) * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.88, 1.0, t))
		return Transform3D(_smear(b, step.normalized(), 1.0 + 0.30 * pull), pos)
	var run := func(t: float):
		_lead(card, t)
		var steps := clampi(ceili((t - state["last"]) * 130.0), 1, 24)
		for i in steps:
			var at := lerpf(state["last"], t, (i + 1.0) / steps)
			var xf: Transform3D = pose.call(at)
			var out := lerpf(1.0, 0.22, smoothstep(0.52, 0.80, at))
			var tips := [xf * (TIP * -out), xf * (TIP * out)]
			if at > 0.10 and at < 0.98 and tips.all(_in_sight):
				for k in 2:
					trail[k].add(tips[k])
		state["last"] = t
		card.global_transform = pose.call(t)
		# A forma que ela tinha na mao se desfaz aos poucos.
		var kept := 1.0 - smoothstep(0.0, 0.30, t)
		card.stretch(lerpf(1.0, body.x, kept), lerpf(1.0, body.y, kept))
		card.param("bend", bent * kept + 0.26 * sin(PI * t) * sin(PI * t) * cos(TAU * t))
		if t > 0.42 and not state["apex"]:
			state["apex"] = true
			_sparks(side, 24, 0.3, {"from": card.global_position, "aim": Vector3.UP * 0.2, "spread": 1.0, "flat_disc": 1.0, "speed": 4.5, "gravity": 5.0, "life": 0.30, "size": Vector2(0.026, 0.07)})
			fx.sfx("card-apex", 1.05, -6.0)
		if landing == 2:
			_dissolve(card, t, enter, WHIRL, state)
	var tw := create_tween()
	tw.tween_method(run, 0.0, 1.0, WHIRL)
	await tw.finished
	for r in trail:
		r.finish()


## Velocidade com que a carta sai da mao, em pixels por segundo. A mao da Besta chicoteia: a dela conta menos.
func _push(card: Card) -> Vector2:
	return card.drift.limit_length(6000.0 if card.side == Kit.Side.MAGO else card.thrust)


func _depth(p: Vector3) -> float:
	return -(rig.goal.affine_inverse() * p).z


## A distancia em que o ponto da tela encosta na mesa.
func _on_table(px: Vector2) -> float:
	var ray := rig.goal.basis * rig.at(px, 1.0)
	return minf((rig.goal.origin.y - 0.09) / maxf(-ray.y, 0.01), 40.0)


## Da pose na mao ate "goal", que ja e a final. A sua sai com o valor para voce e vira no caminho, para o lado
## do gesto; a da Besta ja vem de costas.
func _roll_over(card: Card, q0: Quaternion, goal: Quaternion, ease: float, spin: float, way: float, over: float) -> Quaternion:
	if card.side == Kit.Side.BESTA:
		return q0.slerp(_same_side(goal, q0), ease) * Quaternion(Vector3.BACK, spin)
	var face := _same_side(goal * Quaternion(Vector3.UP, -PI * way), q0)
	return q0.slerp(face, ease) * Quaternion(Vector3.BACK, spin) * Quaternion(Vector3.UP, PI * way * over)


## Curva de Hermite: quanto resta do comeco, e quanto pesam a velocidade de saida e a de chegada.
static func _keep(t: float) -> float:
	return 1.0 - t * t * (3.0 - 2.0 * t)


static func _leave(t: float) -> float:
	return t * (1.0 - t) * (1.0 - t)


static func _reach(t: float) -> float:
	return t * t * (t - 1.0)


## Uma rotacao tem dois quaternions: fica com o que esta do mesmo lado de "other".
static func _same_side(q: Quaternion, other: Quaternion) -> Quaternion:
	return q if q.dot(other) >= 0.0 else -q


## Estica a carta no sentido do voo, nao importa para onde ela esteja virada, e afina o resto.
static func _smear(b: Basis, dir: Vector3, along: float) -> Basis:
	var thin := 1.0 / sqrt(along)
	return Basis(b.x * thin + dir * dir.dot(b.x) * (along - thin), b.y * thin + dir * dir.dot(b.y) * (along - thin), b.z)


## Cometa: o puxao vira a subida ate perto da camera, ao lado do rosto da Besta; trava no ar e despenca no slot.
func _comet(card: Card, from: Transform3D, enter: Transform3D, to: Transform3D, landing: int, flick: Vector2) -> void:
	var side := card.side
	# A carta da Besta paira do lado da mao dela, a esquerda da tela; o rosto sai para o outro lado.
	var way := -1.0 if side == Kit.Side.BESTA or to.origin.x < -0.1 else 1.0
	if absf(flick.x) > 0.12:
		way = signf(flick.x)
	var view := rig.goal
	var eye := view.basis
	var p0 := rig.to_px(from.origin)
	var top := Vector2(540.0 + 322.0 * way, 660.0)
	var p1 := rig.to_px(enter.origin)
	var d0 := _depth(from.origin)
	var d1 := _depth(enter.origin)
	var v0 := _push(card) * COMET * RISE
	var fall := Vector3.DOWN * maxf(FALL[landing], 16.0)
	var v1 := (rig.to_px(enter.origin + fall * 0.001) - p1) * 1000.0 * COMET * (1.0 - DIVE)
	var high := view * rig.at(top, APEX)
	var q0 := from.basis.get_rotation_quaternion()
	var q1 := enter.basis.get_rotation_quaternion()
	var q_high := eye.get_rotation_quaternion() * Quaternion(Vector3.UP, PI)
	var s0 := from.basis.get_scale().x
	var size := to.basis.get_scale().x
	var body := card.body.scale
	var bent := card.bend()
	var state := {"last": 0.0, "tail": _beam(side), "across": _across(from.origin, high)}
	fx.sfx("card-throw", 1.08 + 0.22 * flick.length(), -4.0)
	var pose := func(t: float) -> Transform3D:
		if t < RISE:
			var u := t / RISE
			var ease := 1.0 - _keep(u)
			var px := p0 * _keep(u) + top * ease + v0 * _leave(u)
			var depth := lerpf(d0, APEX, ease)
			# O giro acaba antes da subida: de lado, a carta nao cabe na borda da tela.
			var spin := -way * TAU * (1.0 - _keep(minf(u * 1.15, 1.0))) + card.twirl * COMET * RISE * _leave(u)
			var rot := _roll_over(card, q0, q_high, ease, spin, way, smoothstep(0.10, 0.70, u))
			return Transform3D(Basis(rot.normalized()).scaled(Vector3.ONE * lerpf(s0 / d0, size / APEX, ease) * depth), view * rig.at(px, depth))
		if t < DIVE:
			var lift := sin(PI * (t - RISE) / (DIVE - RISE))
			return Transform3D(Basis(q_high).scaled(Vector3.ONE * size * (1.0 + 0.06 * lift * lift)), high)
		var u := (t - DIVE) / (1.0 - DIVE)
		var ease := 1.0 - _keep(u)
		var depth := lerpf(APEX, d1, ease)
		return Transform3D(Basis(q_high.slerp(_same_side(q1, q_high), smoothstep(0.05, 0.90, u))).scaled(Vector3.ONE * lerpf(size / APEX, size / d1, ease) * depth),
			view * rig.at(top * _keep(u) + p1 * ease + v1 * _reach(u), depth))
	var run := func(t: float):
		_lead(card, t, Card.FLYING if t < DIVE else OVER_TAIL)
		if t >= RISE and not state.has("hold"):
			state["hold"] = true
			for r: Ribbon in state["tail"]:
				r.finish()
			_ring(Vector3(to.origin.x, 0.06, to.origin.z), 1.7, Kit.hot(side, 0.4), 0.30, 0.95, 0.36, {"width": 0.08, "front": 1.6})
			fx.burst(high - eye.z * 0.5, 1.45, Kit.hot(side, 0.2), 0.12, false, 9.0)
		if t >= DIVE and not state.has("dive"):
			state["dive"] = true
			state["tail"] = _beam(side)
			state["across"] = _across(high, enter.origin)
			fx.sfx("card-apex", 0.88, -4.0)
		if (t > (0.12 if card.leads else 0.05) and t < RISE) or t >= DIVE:
			for k in 4:
				_pull_beam(state["tail"], pose.call(lerpf(state["last"], t, (k + 1) / 4.0)), state["across"])
		state["last"] = t
		card.global_transform = pose.call(t)
		var kept := 1.0 - smoothstep(0.0, 0.25, t)
		card.param("bend", bent * kept)
		if t < RISE:
			var long := 0.28 * pow(sin(PI * t / RISE), 2.0)
			card.stretch(lerpf(1.0, body.x, kept), lerpf(1.0, body.y, kept) + long)
		elif t < DIVE:
			# Trava no alto, tremendo, enquanto a mira fecha no slot.
			card.stretch(1.0, 1.0)
			card.global_position += eye * Vector3(fx.rng.randf_range(-1, 1), fx.rng.randf_range(-1, 1), 0) * 0.02
		else:
			var u := (t - DIVE) / (1.0 - DIVE)
			card.stretch(1.0 - 0.18 * u, 1.0 + 0.45 * u)
		if landing == 2:
			_dissolve(card, t, enter, COMET, state)
	var tw := create_tween()
	tw.tween_method(run, 0.0, 1.0, COMET)
	await tw.finished
	for r: Ribbon in state["tail"]:
		r.finish()


## Cauda do cometa: sete tracos paralelos que saem de tras da carta.
func _beam(side: int) -> Array[Ribbon]:
	var out: Array[Ribbon] = []
	for i in 7:
		out.append(_ribbon(side, Kit.hot(side, BEAM[i][0]), BEAM[i][1], 0.24 + 0.03 * (3 - absi(i - 3))))
	return out


## Os tracos se abrem de lado em relacao ao voo, visto da camera: a carta gira e eles nao.
func _across(from: Vector3, to: Vector3) -> Vector3:
	var eye := rig.goal.basis
	var fly := eye.inverse() * (to - from)
	return eye * Vector3(-fly.y, fly.x, 0.0).normalized() * 0.155


func _pull_beam(beam: Array[Ribbon], card: Transform3D, across: Vector3) -> void:
	if _in_sight(card.origin):
		for i in 7:
			beam[i].add(card.origin + across * card.basis.x.length() * (i - 3))


# ---------------------------------------------------------------------- chegar

## Cravar: a quina entra na mesa, a carta vibra e tomba no slot.
func _stick(card: Card, to: Transform3D) -> void:
	card.param("sunk", 1.0)
	var foot := _foot(to) + Vector3.UP * 0.02
	fx.sfx("card-shatter", 1.35, -4.0)
	fx.burst(foot, 1.35, Kit.hot(card.side, 0.45), 0.42 / HASTE, true, 17.0)
	_chips(card.side, 48, 0.2, {"from": foot, "aim": Vector3(0, 1, 0.2), "spread": 0.55, "speed": 5.0, "life": 0.5, "size": Vector2(0.030, 0.06)})
	arena.wipe(foot, foot, 0.42, 0.25)
	rig.shake(0.11, 0.24)
	var tw := create_tween()
	tw.tween_method(func(t: float): card.global_transform = _standing(to, deg_to_rad(80.0 + 28.0 * exp(-t * 14.0) * cos(t * 62.0))), 0.0, 0.21, 0.21 / HASTE)
	tw.tween_method(func(t: float): card.global_transform = _standing(to, deg_to_rad(80.0) * (1.0 - t * t)), 0.0, 1.0, 0.10 / HASTE)
	await tw.finished
	card.param("sunk", 0.0)
	_pat(card, to, 0.12)
	await fx.wait(0.10 / HASTE)


## Forca da batida, de 0 a 1. Carta revelada e Torre batem pelo valor; oculta bate sempre igual, para nao contar nada.
static func weight(card: Card) -> float:
	return clampf(0.12 + 0.11 * (card.value() - 2), 0.0, 1.0) if _valued(card) else 0.3


## O Coringa vai virado para cima, mas nao tem valor: bate como uma oculta.
static func _valued(card: Card) -> bool:
	return card.revealed and card.rank != 54


## Quanto ela se achata na mesa, em relacao a batida mais forte.
static func _crush(card: Card) -> float:
	return lerpf(0.35, 1.0, weight(card)) if _valued(card) else 0.5


## Onda: bate de chapa, com a forca do valor dela. "rushing": ela ja vem caindo.
func _slam(card: Card, to: Transform3D, rushing := false) -> void:
	var top := card.global_position
	var fall := create_tween()
	fall.tween_method(func(t: float): card.global_position = top.lerp(to.origin, t if rushing else t * t), 0.0, 1.0, DROP)
	await fall.finished
	card.global_transform = to
	card.squash(lerpf(1.0, 1.40, _crush(card)), lerpf(1.0, 1.28, _crush(card)), 0.30 / HASTE)
	_impact(card, to)
	await fx.wait(0.22 / HASTE)


## A pancada seca do Giro: achata no contato e assenta com um retorno pequeno, sem escorregar.
func _smack(card: Card, to: Transform3D) -> void:
	card.global_transform = to
	_impact(card, to)
	var crush := _crush(card)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var k := exp(-t * 30.0) * cos(t * 34.0) * (1.0 - smoothstep(0.12, 0.19, t)) * crush
		card.stretch(1.0 + 0.34 * k, 1.0 + 0.26 * k), 0.0, SETTLE, SETTLE)
	await tw.finished
	card.stretch(1.0, 1.0)


## Contorno, anel, lascas, tremor e som da batida. So carta revelada e valiosa levanta onda na mesa.
func _impact(card: Card, to: Transform3D, quiet := false) -> void:
	var k := weight(card)
	var at := to.origin + Vector3.UP * 0.05
	if _valued(card) and card.value() >= LOUD:
		arena.wave(to.origin, 0.34 * k, HASTE)
	_outline(to, lerpf(1.25, 1.7, k), Color.WHITE, 0.20 / HASTE, 0.45, lerpf(0.05, 0.12, k))
	if k > 0.2:
		_ring(at, 3.91 * k, Kit.hot(card.side, 0.25), 0.44 / HASTE, 0.10, 0.92)
	var pace := lerpf(0.45, 1.0, k)
	var size := lerpf(0.7, 1.0, k)
	_chips(card.side, roundi(96 * k), 0.1, {"from": at, "radius": 0.60, "aim": Vector3.UP, "spread": 0.24, "speed": 6.4 * pace, "gravity": 14.0, "life": 0.62 * pace, "size": Vector2(0.042, 0.075) * size})
	_chips(card.side, roundi(96 * k), 0.4, {"from": at, "radius": 0.5, "aim": Vector3.UP * 0.2, "spread": 1.0, "flat_disc": 1.0, "speed": 6.0 * pace, "gravity": 7.0, "life": 0.45 * pace, "size": Vector2(0.032, 0.06) * size})
	rig.shake(0.17 * k * k, 0.32 / HASTE)
	if quiet:
		return
	fx.sfx("card-land-heavy" if k > 0.5 else "card-land-light", lerpf(1.08, 0.92, k), lerpf(-6.0, -1.0, k))
	if k > 0.5:
		fx.sfx("card-land-light", 0.82, lerpf(-16.0, -9.0, k))


## Redesenho: o giz que sobrou da carta corre ate o slot e desenha ela de novo, traco a traco.
func _redraw(card: Card, to: Transform3D) -> void:
	var from := card.global_position
	var corners: Array[Vector3] = []
	for c in [Vector3(-0.5, 0.715, 0), Vector3(0.5, 0.715, 0), Vector3(0.5, -0.715, 0), Vector3(-0.5, -0.715, 0)]:
		corners.append(to * c + Vector3.UP * 0.04)
	var tips: Array[Ribbon] = []
	for i in 4:
		tips.append(_ribbon(card.side, Kit.hot(card.side, 0.6), 0.042, 0.18))
	card.global_transform = to
	card.param("reveal", 0.0)
	card.param("burn", 0.0)
	fx.sfx("card-flip", 1.7, -5.0)
	var edges := create_tween()
	edges.tween_method(func(t: float):
		var u := (t - 0.32) / 0.68
		for i in 4:
			tips[i].add(from.lerp(corners[i], t / 0.32) if u < 0.0 else corners[i].lerp(corners[(i + 1) % 4], u))
		card.param("reveal", 0.34 * maxf(u, 0.0)), 0.0, 1.0, 0.16 / HASTE)
	await edges.finished
	for r in tips:
		r.finish()
	_chips(card.side, 24, 0.3, {"from": corners[0], "to": corners[2], "sweep": 0.20 / HASTE, "radius": 0.45, "aim": Vector3.UP * 0.6, "spread": 0.8, "speed": 2.4, "gravity": 8.0, "life": 0.30, "size": Vector2(0.020, 0.06)})
	fx.sfx("card-flip", 1.1, -6.0)
	await card.tween_param("reveal", 0.34, 1.0, 0.21 / HASTE).finished
	card.tween_param("flash", 0.9, 0.0, 0.18 / HASTE)
	rig.shake(0.05, 0.14)
	_pat(card, to, 0.08)
	await fx.wait(0.08 / HASTE)


## O tapinha final: a carta assenta e um contorno do tamanho dela se abre na mesa.
func _pat(card: Card, to: Transform3D, wave: float) -> void:
	card.global_transform = to
	card.squash(1.18, 1.12, 0.22 / HASTE)
	arena.wave(to.origin, wave, HASTE)
	var at := to.origin + Vector3.UP * 0.05
	_outline(to, 1.35, Kit.hot(card.side, 0.5), 0.26 / HASTE, 0.50, 0.10)
	_chips(card.side, 48, 0.2, {"from": at, "radius": 0.5, "aim": Vector3.UP * 0.25, "spread": 1.0, "flat_disc": 1.0, "speed": 3.6, "gravity": 7.0, "life": 0.36, "size": Vector2(0.026, 0.06)})
	fx.sfx("card-pat", 1.0, -4.0)
