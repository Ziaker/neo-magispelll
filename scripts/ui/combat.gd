class_name Combat
extends Node3D
## O golpe: as duas cartas saltam dos slots, se chocam sobre o meio da mesa e a vencedora esmaga
## a outra contra ela. Quanto maior o total de quem vence, maior o estrago.

## O duelo e montado na tela, igual nas 3 visoes: da camera ate ele, e a altura em pixels de 1080 x 1920.
static var DEPTH := 5.3
const LINE := 840.0
const APART := 270.0           ## do meio da tela ate cada carta, em pixels
const SIZE := 1.25
## Quem fica por cima de quem: a vencedora, a perdedora e so depois as cartas da mesa e os cacos.
static var CHAMP := 3.2
static var RIVAL := 2.4

var fx: Fx
var arena: Arena
var rig: Rig
var ui: CanvasLayer
var _eye: Basis            ## orientacao da camera do golpe


## Forca do golpe: 2 so marca a mesa, 10 racha, 20 arrebenta tudo.
static func force(total: int) -> float:
	return clampf((total - 1.0) / 19.0, 0.0, 1.0)


## cards e extras podem ter null (slot vazio vale 1). Devolve quem venceu, ou -1 no empate. "decisive": este
## golpe tira uma vida, e ela sai logo depois do impacto.
func clash(cards: Array, extras: Array, totals: Array, decisive := false) -> int:
	_eye = rig.goal.basis
	var win := -1
	if totals[0] != totals[1]:
		win = 0 if totals[0] > totals[1] else 1
	var peak := force(maxi(totals[0], totals[1]))
	arena.dim(0.45)
	var tallies := await _rise(cards, extras, totals)
	await _charge(cards, extras, totals, peak)
	await _collide(cards, extras, tallies, peak)
	if win < 0:
		await _draw_out(cards, extras, tallies)
	else:
		await _crush(win, cards, extras, tallies, force(totals[win]), decisive)
	for t in tallies:
		t.leave()
	arena.dim(1.0)
	return win


## x e y em pixels a partir do centro do duelo, com y para cima; z em metros para perto da camera.
func _spot(x: float, y: float, z := 0.0) -> Vector3:
	return rig.goal * rig.at(Vector2(540.0 + x, LINE - y), DEPTH - z * Rig.FAR)


## De frente para a camera, com guinada e giro.
func _turn(yaw: float, roll: float) -> Quaternion:
	return _eye.get_rotation_quaternion() * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.BACK, roll)


func _pose(card: Card, pos: Vector3, rot: Quaternion, size: float) -> void:
	card.global_transform = Transform3D(Basis(rot.normalized()).scaled(Vector3.ONE * size), pos)


## Move a carta de onde esta ate a pose pedida.
func _to(card: Card, pos: Vector3, rot: Quaternion, size: float, time: float, eased: Callable) -> void:
	var p0 := card.global_position
	var q0 := card.global_transform.basis.get_rotation_quaternion()
	var s0 := card.global_transform.basis.get_scale().x
	create_tween().tween_method(func(t: float):
		var e: float = eased.call(t)
		_pose(card, p0.lerp(pos, e), q0.slerp(rot, e), lerpf(s0, size, e)), 0.0, 1.0, time)


static func _snap(t: float) -> float:
	return 1.0 - pow(1.0 - t, 4.0)


static func _fall(t: float) -> float:
	return t * t


func _shiver(card: Card, amount: float, time: float, growing := true) -> void:
	var tw := create_tween()
	tw.tween_method(func(t: float): card.body.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * amount * (t if growing else 1.0), 0.0, 1.0, time)
	tw.tween_callback(func(): card.body.position = Vector3.ZERO)


## As cartas de um lado: a principal e, atras dela, o reforco atravessado. Carta, recuo, giro e tamanho.
func _pair(cards: Array, extras: Array, side: int) -> Array:
	var out := [[cards[side], 0.0, 0.0, 1.0], [extras[side], -0.10, PI * 0.5, 0.92]].filter(func(p): return p[0] != null)
	if extras[side] != null:
		for i: int in extras[side].mates.size():  # os outros reforcos, em leque atras do primeiro
			out.append([extras[side].mates[i], -0.16 - 0.06 * i, PI * 0.5 + 0.30 * (i + 1), 0.92])
	return out


func _bring_forward(parts: Array, front: float) -> void:
	for part in parts:
		part[0].front = front + part[1] * 2.0


# ----------------------------------------------------------------------- etapas

## As cartas saltam dos slots com o verso para nos e so viram la em cima.
func _rise(cards: Array, extras: Array, totals: Array) -> Array[Tally]:
	var tallies: Array[Tally] = []
	var boosted := false
	fx.sfx("card-flip", 1.0, -3.0)
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		_bring_forward(_pair(cards, extras, side), RIVAL)
		for part in _pair(cards, extras, side):
			part[0].param("rim", 0.15)  # de frente, a espessura vira um risco solto ao lado do contorno
		var follow: Node3D = cards[side]
		if follow == null:
			# Slot vazio: so o numero 1 aparece no lugar da carta.
			follow = Node3D.new()
			add_child(follow)
			follow.global_position = _spot(APART * sx, 0.0)
			get_tree().create_timer(5.0).timeout.connect(follow.queue_free)
		else:
			fx.sparks(48, Kit.hot(side, 0.2), {"from": cards[side].global_position, "radius": 0.45, "aim": Vector3.UP, "spread": 0.35, "speed": 4.5, "life": 0.45, "size": Vector2(0.026, 0.08)})
			_flip_up(cards[side], _spot(APART * sx, 0.0), 0.0, SIZE)
		if extras[side] != null:
			# O reforco aparece inteiro, abaixo da principal, para dar tempo de ler o valor dele.
			boosted = true
			_flip_up(extras[side], _spot(APART * sx, -445.0), PI * 0.5, SIZE * 0.78)
			for i: int in extras[side].mates.size():
				_flip_up(extras[side].mates[i], _spot(APART * sx, -445.0 - 215.0 * (i + 1)), PI * 0.5, SIZE * 0.78)
		var t := Tally.new().setup(rig, follow, side)
		ui.add_child(t)
		ui.move_child(t, 0)
		tallies.append(t)
	await fx.wait(0.26)
	for side in 2:
		tallies[side].show_value(cards[side].value() if cards[side] != null else 1)
	await fx.wait(0.30 if boosted else 0.14)
	# O reforco encaixa atras da principal e o total salta.
	if boosted:
		for side in 2:
			if extras[side] != null:
				for part: Array in _pair([null, null], extras, side):
					_to(part[0], _spot(APART * (-1.0 if side == 0 else 1.0), 0.0, part[1]), _turn(0.0, part[2]), SIZE * 0.92, 0.09, _fall)
		await fx.wait(0.09)
		for side in 2:
			if extras[side] != null:
				tallies[side].show_value(totals[side])
				cards[side].squash(1.20, 1.20)
				cards[side].tween_param("flash", 0.9, 0.0, 0.18)
				fx.burst(_spot(APART * (-1.0 if side == 0 else 1.0), 0.0, -0.3), 1.75, Kit.hot(side, 0.1), 0.24, false, 13.0, RIVAL - 0.5)
				fx.sfx("card-play", 0.8, -1.0)
				rig.shake(0.08, 0.18)
		await fx.wait(0.16)
	# Um marcador muda o valor da carta: o numero dela vira o que ela vale agora.
	var changed := [0, 1].filter(func(side: int) -> bool: return cards[side] != null and extras[side] == null and cards[side].value() != totals[side])
	if not changed.is_empty():
		for side: int in changed:
			tallies[side].show_value(totals[side])
			cards[side].squash(1.12, 1.12)
			cards[side].tween_param("flash", 0.9, 0.0, 0.18)
		fx.sfx("card-play", 0.8, -1.0)
		await fx.wait(0.20)
	return tallies


func _flip_up(card: Card, pos: Vector3, roll: float, size: float) -> void:
	var p0 := card.global_position
	var q0 := card.global_transform.basis.get_rotation_quaternion()
	var s0 := card.global_transform.basis.get_scale().x
	var way := 1.0 if card.side == 0 else -1.0
	create_tween().tween_method(func(t: float):
		var e := _snap(t)
		var rot := q0.slerp(_turn(PI * way, roll), e / 0.55) if e < 0.55 else _turn(PI * way * (1.0 - (e - 0.55) / 0.45), roll)
		if e >= 0.55:
			card.conceal(false)
		_pose(card, p0.lerp(pos, e) + Vector3.UP * sin(PI * t) * 0.35, rot, lerpf(s0, size, e)), 0.0, 1.0, 0.30)


## Recuam para longe da camera, se encaram e tremem. Valor alto treme mais e puxa mais linhas.
func _charge(cards: Array, extras: Array, totals: Array, peak: float) -> void:
	var time := 0.18 + 0.14 * peak
	fx.aim_focus(_spot(0.0, 0.0))
	fx.focus(0.20 + 0.70 * peak, Kit.hot(0 if totals[0] >= totals[1] else 1, 0.2), time)
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var p := force(totals[side])
		# Com reforco o conjunto e mais largo: fica mais para dentro, para caber na tela.
		var x := 285.0 if extras[side] == null else 258.0
		for part in _pair(cards, extras, side):
			_to(part[0], _spot(x * sx, 0.0, -1.2 + part[1]), _turn(-0.50 * sx, -0.20 * sx + part[2]), SIZE * (1.0 + 0.10 * p) * part[3], time * 0.7, _snap)
			part[0].param("glow", p)
			_shiver(part[0], 0.055 * p, time)
	await fx.wait(time)


## Batem uma na outra e disputam forca por um instante.
func _collide(cards: Array, extras: Array, tallies: Array[Tally], peak: float) -> void:
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		tallies[side].paired = true
		for part in _pair(cards, extras, side):
			_to(part[0], _spot(132.0 * sx, 0.0, part[1]), _turn(-0.95 * sx, 0.10 * sx + part[2]), SIZE * 1.08 * part[3], 0.055, _fall)
	await fx.wait(0.055)
	if cards[0] == null or cards[1] == null:
		return
	# O clarao e as lascas do choque passam por cima das duas cartas, sem fatiar.
	var at := _spot(0.0, 0.0, 0.45)
	fx.burst(at, 0.9 + 1.3 * peak, Color.WHITE, 0.20, false, 13.0, CHAMP + 0.4)
	fx.ring(at, 1.2 + 2.0 * peak, Kit.hot(0, 0.5), 0.30, false, 0.30, 0.95, {"width": 0.05 + 0.05 * peak, "front": CHAMP + 0.3})
	fx.sparks(48 if peak < 0.3 else 160, Kit.hot(0, 0.15), {"ink_b": Kit.hot(1, 0.15), "mixed": 0.5, "from": at, "aim": Vector3.UP * 0.2, "spread": 1.0, "speed": 5.0 + 4.0 * peak, "gravity": 7.0, "life": 0.55, "size": Vector2(0.036, 0.075), "front": CHAMP + 0.5})
	arena.wave(Vector3.ZERO, 0.06 + 0.18 * peak)
	rig.shake(0.08 + 0.16 * peak, 0.28)
	fx.sfx("combat-tie", 0.75, 0.0)
	fx.sfx("card-shatter", 0.9, -4.0)
	for t in tallies:
		t.pop(1.35)
	fx.slow(0.03, 0.04 + 0.05 * peak, 0.04)
	await fx.wait(0.010)
	for side in 2:
		_shiver(cards[side], 0.05, 0.10, false)
	fx.sparks(48, Color.WHITE, {"from": at, "to": at, "sweep": 0.10, "aim": Vector3.UP * 0.3, "spread": 1.0, "speed": 5.0, "life": 0.35, "size": Vector2(0.026, 0.06), "front": CHAMP + 0.5})
	await fx.wait(0.10)


## Empate: as duas sao jogadas para tras e rasuradas.
func _draw_out(cards: Array, extras: Array, tallies: Array[Tally]) -> void:
	fx.focus(0.0, Color.WHITE, 0.15)
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		for part in _pair(cards, extras, side):
			_to(part[0], Vector3(1.15 * sx, 0.08 + part[1] * 0.4, 0.25 * -sx), Quaternion(Vector3.UP, 0.5 * sx + part[2]) * Card.lying(true), part[3], 0.20, _fall)
			fx.scratch(part[0], Kit.CREAM)
			part[0].param("glow", 0.0)
			part[0].tween_param("dim", 0.0, 0.5, 0.3)
		tallies[side].fall()
	await fx.wait(0.20)
	arena.wave(Vector3.ZERO, 0.14)
	rig.shake(0.10, 0.25)
	fx.sfx("card-play", 0.7, -2.0)
	await fx.wait(0.40)


## A perdedora e jogada na mesa; a vencedora sobe, trava no alto e desce em cima dela.
func _crush(win: int, cards: Array, extras: Array, tallies: Array[Tally], power: float, decisive: bool) -> void:
	var lose := 1 - win
	var ink := Kit.hot(win, 0.15)
	var tilt := 0.32 if win == 0 else -0.32
	var champs := _pair(cards, extras, win)
	_bring_forward(champs, CHAMP)
	for part in _pair(cards, extras, lose):
		part[0].param("glow", 0.0)
		_to(part[0], Vector3(0, 0.06 + part[1] * 0.2, 0), Quaternion(Vector3.UP, tilt + part[2]) * Card.lying(true), part[3], 0.09, _fall)
	tallies[lose].fall()
	tallies[win].paired = false
	# Mortal para tras na subida.
	for part in champs:
		var p0: Vector3 = part[0].global_position
		var top := _spot(0.0, 50.0, 0.5 + part[1])
		create_tween().tween_method(func(t: float):
			var e := _snap(t)
			_pose(part[0], p0.lerp(top, e), _turn(0.0, part[2]) * Quaternion(Vector3.RIGHT.rotated(Vector3.BACK, -part[2]), TAU * (1.0 - e)), SIZE * part[3] * lerpf(1.08, 1.08 + 0.10 * power, e)), 0.0, 1.0, 0.16)
	await fx.wait(0.09)
	arena.wave(Vector3.ZERO, 0.08)
	fx.sfx("card-play", 0.9, -4.0)
	fx.aim_focus(Vector3(0, 0.1, 0))
	fx.focus(0.25 + 0.75 * power, ink, 0.08)
	await fx.wait(0.10)
	# Quanto maior o valor, mais tempo parada no alto.
	var hold := 0.03 + 0.20 * power
	for part in champs:
		part[0].param("glow", 0.35 + 0.65 * power)
		_shiver(part[0], 0.06 * power, hold)
	await fx.wait(hold)
	for part in champs:
		_to(part[0], Vector3(0, 0.14 + part[1] * 0.3, 0), Quaternion(Vector3.UP, -tilt * 0.4 + part[2]) * Card.lying(true), 1.2 * part[3], 0.045, _fall)
	await fx.wait(0.045)
	_impact(win, power, ink)
	for part in _pair(cards, extras, lose):
		fx.scratch(part[0], ink)
		part[0].param("dim", 0.25)
	tallies[win].pop(1.5 + 0.6 * power, 0.30)
	await fx.wait(0.05)
	fx.focus(0.0, ink, 0.25)
	# A vencedora quica e fica de pe sobre o estrago; a perdedora salta rasurada para o lado do dono.
	var sx := 1.0 if win == 0 else -1.0
	for part in champs:
		_to(part[0], _spot(-165.0 * sx, 40.0, part[1]), _turn(0.0, part[2]), SIZE * 1.12 * part[3], 0.30, _snap)
		part[0].tween_param("glow", 0.35 + 0.65 * power, 0.20, 0.5)
	for part in _pair(cards, extras, lose):
		_toss_out(part[0], _spot(286.0 * sx, -70.0 + 60.0 * power, 0.30 + part[1]), 0.30 * sx + part[2], sx, 0.86 * part[3], 0.28 + 0.16 * power)
	await fx.wait(0.16 if decisive else 0.40 + 0.42 * power)


## Salta girando no plano da tela, sempre com a face riscada para nos.
func _toss_out(card: Card, to: Vector3, roll: float, sx: float, size: float, time: float) -> void:
	var p0 := card.global_position
	var q0 := card.global_transform.basis.get_rotation_quaternion()
	create_tween().tween_method(func(t: float):
		var e := 1.0 - pow(1.0 - t, 2.5)
		_pose(card, p0.lerp(to, e) + _eye.y * sin(PI * t) * 0.35, q0.slerp(_turn(0.0, roll - TAU * sx * (1.0 - e)), minf(t * 4.0, 1.0)), lerpf(1.0, SIZE * size, e)), 0.0, 1.0, time)


func _impact(win: int, power: float, ink: Color) -> void:
	var at := Vector3(0, 0.10, 0)
	arena.smash(power)
	rig.shake(0.06 + 0.40 * power, 0.24 + 0.50 * power)
	fx.burst(at, 1.2 + 2.6 * power, Kit.hot(win, 0.5), 0.22 + 0.14 * power, true, 19.0)
	fx.ring(at, 1.6 + 5.0 * power, ink, 0.34 + 0.24 * power, true, 0.15, 0.95, {"width": 0.07 + 0.07 * power})
	# As lascas saem de volta da carta, nao de dentro dela: o valor de quem venceu fica a mostra.
	fx.sparks(48 if power < 0.3 else 160, ink, {"from": at, "radius": 0.95, "aim": Vector3.UP, "spread": 0.55, "speed": 3.5 + 8.0 * power, "gravity": 13.0, "drag": 1.2, "life": 0.45 + 0.65 * power, "size": Vector2(0.030 + 0.022 * power, 0.09)})
	fx.sfx("combat-win", 1.15 - 0.45 * power, -4.0)
	fx.sfx("card-shatter", 1.0 - 0.45 * power, -5.0 + 6.0 * power)
	if power > 0.30:
		fx.ring(at, 2.4 + 6.0 * power, Color.WHITE, 0.50, true, 0.05, 0.95, {"width": 0.05})
		fx.sparks(160, Kit.hot(win, 0.5), {"from": at, "radius": 1.0, "aim": Vector3.UP * 0.35, "spread": 1.0, "flat_disc": 1.0, "speed": 5.0 + 7.0 * power, "gravity": 6.0, "life": 0.4 + 0.4 * power, "size": Vector2(0.038, 0.08)})
		fx.sfx("besta-k", 0.95 - 0.35 * power, -4.0 + 6.0 * power)
		fx.invert(ink, 0.05 + 0.03 * power)
		fx.slow(0.10, 0.10 + 0.34 * power, 0.22)
