class_name Stamp
extends Node
## O Carimbo: o As vira de costas, bate em cima da carta que copia e descola com o numero dela impresso.
## A carta copiada fica revelada: se estava oculta, na mesa ou na mao da Besta, ela se vira antes da batida.

const HIGH := 0.34               ## ate aqui ele sobe, de costas
const HIT := 0.46                ## bate
const PEEL := 0.62               ## comeca a descolar
const SHOW := 1.02               ## mostra o valor
const BACK := 1.24               ## e volta para a mao
const END := 1.64
const TURNED := Quaternion(0.0, 0.9999999686, 0.0, 0.00025)  ## de costas, com a borda esquerda virando para a frente

var part := ""                   ## trecho em que ele esta, para quem mede o movimento
var pose: Transform3D            ## onde o As esta, visto da camera sem tremor
var _game: Node3D
var _ace: Card
var _ref: Card
var _slot := -1                  ## slot da carta copiada; -1 = ela esta na mao
var _flip := false
var _from: Array
var _t := 0.0
var _done := {}
signal finished


func play(game: Node3D, ace: Card, ref: Card, slot: int, hidden: bool) -> void:
	_game = game
	_ace = ace
	_ref = ref
	_slot = slot
	_flip = hidden
	_from = game._seen(_here(ace))
	if ace.side == 1:
		ace.front = 6.0  # ela aparece por cima da mesa, que esta mais perto
		ref.front = Card.FLYING
	game.add_child(self)
	_step()
	await finished
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_step()


func _step() -> void:
	if _flip:
		_turn_up(smoothstep(0.0, 0.30, _t))
	_move()
	if _t >= END:
		_ref.param("glow", 0.0)
		if _ace.side == 1:
			_ace.front = 0.0
			_ref.front = 0.0
		set_process(false)
		finished.emit()


func _once(key: String, at: float) -> bool:
	if _t < at or _done.has(key):
		return false
	_done[key] = true
	return true


## Vista da camera. O que esta na sua mao anda preso a ela.
func _here(c: Card) -> Transform3D:
	return c.transform if c.get_parent() == _game.holder else _game.rig.goal.affine_inverse() * c.global_transform


func _put(c: Card, xf: Transform3D) -> void:
	if c.get_parent() == _game.holder:
		c.transform = xf
	else:
		c.global_transform = _game.rig.goal * xf


func _turn_up(u: float) -> void:
	if _once("vira", 0.0):
		_ref.conceal(false)
		_game.fx.sfx("card-flip", 1.0, 0.0)
		var over: Card = _game.extra[0][_slot] if _slot >= 0 else null
		if over != null:
			over.hop(1.7, 0.36)  # o reforco sai do caminho
	var away := Quaternion(Vector3.UP, PI * (1.0 - u))
	if _slot >= 0:
		if _done.has("virou"):
			return
		if u >= 1.0:
			_done["virou"] = true
		var xf: Transform3D = _game.slot_xf(0, _slot, false, true)
		_ref.global_transform = Transform3D(Basis(Card.FACE_UP * away), xf.origin + Vector3.UP * 0.62 * sin(PI * u))
	else:
		var xf: Transform3D = _game.rig.goal.affine_inverse() * _game._foe_xf(_game.foe_hand.find(_ref), _game.foe_hand.size())
		_put(_ref, xf * Transform3D(Basis(away), Vector3(0, 0.35 * u * (1.0 - smoothstep(BACK, END, _t)), 0)))


func _move() -> void:
	var game := _game
	var row: Array = game.hand if _ace.side == 0 else game.foe_hand
	var i := row.find(_ace)
	var home: Array = game._seen(game._hand_xf(i).scaled_local(Vector3.ONE * game.HAND_SCALE) if _ace.side == 0
			else game.rig.goal.affine_inverse() * game._foe_xf(i, row.size()))
	var place: Array = game._seen(_here(_ref) if _slot < 0 else game.rig.goal.affine_inverse() * game.slot_xf(0, _slot, false, true))
	var near: float = game.HAND_DEPTH - 0.45 * Rig.FAR
	var wide: float = game.HAND_SCALE / game.HAND_DEPTH
	var rise := -250.0
	var size: float = place[2] * 1.45
	var show := [Vector2(540, 1170), near, wide * 1.7, Quaternion.IDENTITY]
	if _slot >= 0:
		rise = -170.0
		show = [Vector2(540, 1360), near, wide * 1.45, Quaternion.IDENTITY]
	elif _ace.side == 1:
		near = place[1] - 0.4
		rise = -110.0
		show = [Vector2(540, 930), near, home[2] * 2.4, Quaternion.IDENTITY]
	var high := [place[0] + Vector2(0, rise), near, size, TURNED]
	var on := [place[0], place[1] - 0.05, place[2] * 1.03, (place[3] as Quaternion) * TURNED]
	if _t < HIGH:
		var u := smoothstep(0.0, HIGH, _t)
		_go("sobe", game._bow(_from, high, Vector2(0, -60), Vector2(0, 40), u, u))
	elif _t < HIT:
		var u := pow((_t - HIGH) / (HIT - HIGH), 2.0)
		_go("bate", game._bow(high, on, Vector2.ZERO, Vector2.ZERO, u, u))
	elif _t < PEEL:
		_go("colado", game._bow(on, on, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0))
		if _once("bate", HIT):
			_hit()
	elif _t < SHOW:
		if _once("puxa", PEEL):
			game.fx.sfx("card-return", 1.0, 0.0)
			_ref.tween_param("flash", 0.7, 0.0, 0.25)
		var u := smoothstep(PEEL, SHOW, _t)
		_ace.param("bend", 0.26 * sin(PI * u))
		_go("descola", game._bow(on, show, Vector2(0, -20), Vector2(0, 90), u, u))
	elif _t < BACK:
		if _once("mostra", SHOW):
			_ace.param("bend", 0.0)
			_ace.tween_param("glow", 0.9, 0.0, BACK - SHOW)
		_go("mostra", game._bow(show, show, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0))
	else:
		if _once("volta", BACK):
			_ref.tween_param("glow", 0.7, 0.0, END - BACK)
			game._raised.erase(_ref)
		var u := smoothstep(BACK, END, _t)
		_go("volta", game._bow(show, home, Vector2(0, -60), Vector2(0, -180) if _ace.side == 0 else Vector2(0, 90), u, u))


func _go(name: String, xf: Transform3D) -> void:
	part = name
	pose = xf
	_put(_ace, xf)


func _hit() -> void:
	var fx: Fx = _game.fx
	var at := _ref.global_position
	var unit := _ref.global_basis.x.length()
	var flat_on := _slot >= 0
	_ace.imprint()
	_ace.squash(1.12, 1.08, 0.16)
	_ref.param("glow", 0.7)
	_game.rig.shake(0.10, 0.22)
	fx.sfx("card-land-heavy", 1.0, 0.0)
	fx.sparks(70, Kit.hot(_ace.side, 0.5), {"from": at, "radius": 0.40 * unit, "aim": Vector3.UP if flat_on else _game.rig.goal.basis.z,
			"spread": 1.0, "speed": 4.5 * unit, "gravity": 5.0, "life": 0.5, "size": Vector2(0.025 * unit, 0.07), "front": 2.0, "floor_y": -9.0})
	fx.ring(at, 1.45 * unit, Kit.hot(_ace.side, 0.4), 0.30, flat_on, 0.3, 0.95, {"width": 0.07 * unit, "front": 1.7})
	if _ace.side == 0 and not flat_on:
		for c: Card in _game.hand:
			if c != _ace and c != _ref:
				c.position.y -= 0.035
