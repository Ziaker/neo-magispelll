class_name Runes
extends Node
## A Revelacao Forcada do Mago: o J se desfaz, as quatro runas dele voam em orbita ate uma carta da mao do outro e se
## fecham nela. A oculta se mostra e volta para a mao; a que ja estava revelada queima e vai para o Cemiterio.
## Vale nos dois sentidos: do seu J para a mao do oponente e do J dele para a sua.

const MARKS := [Vector2(0.205, 0.162), Vector2(0.80, 0.162), Vector2(0.205, 0.837), Vector2(0.80, 0.837)]  ## no verso
const RISE := 0.30               ## o J sobe para o meio da tela
const BREAK := 0.34              ## se desfaz, e as runas partem
const REACH := 0.80              ## elas chegam a carta
const HIT := 0.92                ## e se fecham nela
const LAID := 1.24               ## o J, e a carta que queimou, reaparecem no Cemiterio
const SHOWN := 1.24              ## a revelada chega ao meio da tela
const BACK := 1.62               ## e volta para o leque
const END_SHOWN := 2.04
const END_BURNT := 1.70

var tracks := {}                 ## trecho -> onde esta quem se move, para quem mede o movimento
var _game: Node3D
var _spell: Card
var _prey: Card
var _side := 0                   ## de quem e o J
var _row: Array[Card]            ## a mao atingida
var _burns := false              ## a carta ja estava revelada: vai para o Cemiterio
var _from: Array
var _on: Array                   ## a carta no leque, no instante em que as runas se fecham
var _runes: Array[MeshInstance3D] = []
var _t := 0.0
var _done := {}
signal finished


## A mao ja mudou nas regras; na tela, "prey" so sai dela quando acaba de queimar.
func play(game: Node3D, spell: Card, prey: Card, burns: bool) -> void:
	_game = game
	_spell = spell
	_prey = prey
	_burns = burns
	_side = spell.side
	_row = game.foe_hand if _side == 0 else game.hand
	_from = game._seen(game.rig.goal.affine_inverse() * spell.global_transform)  # de onde o anuncio a deixou
	spell.reparent(game)
	spell.front = 6.0
	game.add_child(self)
	_step()
	await finished
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_step()


func _step() -> void:
	tracks.clear()
	if _side == 0:
		_game.foe_open = maxf(_game.foe_open, 0.5)
	_break_up()
	if _t < HIT:
		_prey.param("glow", 0.9 * smoothstep(0.55, HIT, _t))
	else:
		if _once("fecha", HIT):
			_close()
		if _burns:
			_burn()
		else:
			_show()
	if _t >= (END_BURNT if _burns else END_SHOWN):
		set_process(false)
		finished.emit()


## As runas no ar, para o painel se abrir no caminho delas.
func flying() -> Array[MeshInstance3D]:
	return _runes


func _once(key: String, at: float) -> bool:
	if _t < at or _done.has(key):
		return false
	_done[key] = true
	return true


func _put(what: Node3D, xf: Transform3D, part: String) -> void:
	what.global_transform = _game.rig.goal * xf
	tracks[part] = xf


func _still(a: Array) -> Transform3D:
	return _game._bow(a, a, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0)


## Lugar da carta na mao, visto da camera.
func _home() -> Array:
	return _place(1 - _side, _row.find(_prey), _row.size())


func _place(side: int, i: int, n: int) -> Array:
	if side == 0:
		return _game._seen(_game._hand_xf(i).scaled_local(Vector3.ONE * _game.HAND_SCALE))
	return _game._seen(_game.rig.goal.affine_inverse() * _game._foe_xf(i, n))


## Onde uma carta fica em destaque: a sua, perto de voce; a dele, na frente do leque.
func _spot(side: int, big: float) -> Array:
	if side == 0:
		return _stage()
	var fan := _place(1, 0, 1)
	return [Vector2(540, 825 if _side == 0 else 915), fan[1] - 0.4, fan[2] * big, Quaternion.IDENTITY]


func _stage() -> Array:
	return [Vector2(540, 1195), _game.HAND_DEPTH - 0.30 * Rig.FAR, _game.HAND_SCALE / _game.HAND_DEPTH * 1.22, Quaternion.IDENTITY]


# ----------------------------------------------------------- o J e as runas

func _break_up() -> void:
	var stage := _spot(_side, 3.0)
	var way := 1.0 if _side == 0 else -1.0
	if _t < 0.64:
		var u := smoothstep(0.0, RISE, _t)
		_put(_spell, _game._bow(_from, stage, Vector2(0, 60 * way), Vector2(0, -80 * way), u, u), "j_sobe" if _t < RISE else "j_parado")
		if _t < BREAK:
			_spell.param("glow", 0.9 * smoothstep(0.10, 0.35, _t))
	if _once("desfaz", BREAK):
		var fx: Fx = _game.fx
		var k: float = _spell.global_basis.x.length() / (_stage()[1] * _stage()[2])  # longe da camera, tudo maior
		_spell.tween_param("burn", 0.0, 1.0, 0.30)
		fx.sfx("card-shatter", 1.3, -8.0)
		fx.sparks(110, Kit.hot(_side, 0.4), {"from": _spell.global_position, "radius": 0.20 * k, "aim": _game.rig.goal.basis.y * way, "spread": 0.7,
				"speed": 1.6 * k, "gravity": -1.0 * k * way, "life": 0.7, "size": Vector2(0.008 * k, 0.07), "front": 6.2, "floor_y": -9.0})
		for at: Vector2 in MARKS:
			_runes.append(_rune(at))
	if _once("solto", 0.64):
		_spell.visible = false  # ja virou po: nao recorta mais o painel
		_game._held.erase(_spell)
	if _t >= BREAK and _t < HIT:
		_orbit(stage, _home())
	if _once("j_deita", LAID):
		_lay(_spell)


func _orbit(stage: Array, home: Array) -> void:
	var u := smoothstep(BREAK, REACH, _t)
	var close := smoothstep(0.64, 0.94, _t)
	var mid := (stage[0] as Vector2).bezier_interpolate(Vector2(540, 980 if _side == 0 else 1040), home[0] + Vector2(0, 160 if _side == 0 else -160), home[0], u)
	var depth: float = lerpf(stage[1], home[1], u)
	var wide := lerpf(130.0, 92.0 if _side == 0 else 150.0, u) * (1.0 - 0.6 * close) * smoothstep(BREAK, 0.44, _t)
	var away := (170.0 * sin(PI * minf(u * 1.1, 0.5)) - 50.0 * u) * (1.0 - 0.85 * close)
	for i in 4:
		var px := mid + Vector2.from_angle(i * PI * 0.5 + 15.0 * (_t - BREAK) - PI * 0.25) * away
		_put(_runes[i], Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(wide, 1.0) * Rig.HALF * depth / 540.0), _game.rig.at(px, depth)), "runa%d" % i)


func _rune(center: Vector2) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.mesh = QuadMesh.new()
	mark.mesh.size = Vector2.ONE
	mark.material_override = Kit.material("rune", {"atlas": Kit.ATLAS, "ink": Kit.hot(_side, 0.7), "center": center, "front": 99.0})
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_game.add_child(mark)
	return mark


# --------------------------------------------------------------- a carta dela

func _close() -> void:
	for mark in _runes:
		mark.queue_free()
	_runes.clear()
	_on = _home()
	_game._held[_prey] = self
	_prey.front = 5.0
	_prey.global_transform = _game.rig.goal * _still(_on)
	var fx: Fx = _game.fx
	var at := _prey.global_position
	var unit: float = _on[2] * _on[1]
	_game.rig.shake(0.14, 0.24)
	fx.sfx("card-play", 0.7, -3.0)
	fx.sparks(70, Kit.hot(_side, 0.5), {"from": at, "radius": 0.35 * unit, "aim": _game.rig.goal.basis.z, "spread": 1.0,
			"speed": 4.0 * unit, "gravity": 4.0, "life": 0.5, "size": Vector2(0.022 * unit, 0.07), "front": 6.2, "floor_y": -9.0})
	if _side == 1:
		unit *= 0.6  # de perto, o mesmo clarao taparia a sua mao inteira
	fx.burst(at, 1.7 * unit, Kit.hot(_side, 0.5), 0.24, false, 13.0, 6.0)
	fx.ring(at, 2.4 * unit, Kit.hot(_side, 0.4), 0.32, false, 0.2, 0.95, {"width": 0.08 * unit, "front": 5.5})
	_prey.conceal(false)
	if _burns:
		_prey.tween_param("burn", 0.0, 1.0, 0.30)


func _show() -> void:
	var big := _spot(1 - _side, 2.6)
	var way := 1.0 if _side == 0 else -1.0
	if _t < SHOWN:
		var back := _on.duplicate()
		if _side == 0:  # ela estava de costas: vira enquanto vem
			back[3] = (_on[3] as Quaternion) * Stamp.TURNED
		var u := smoothstep(HIT, SHOWN, _t)
		_put(_prey, _game._bow(back, big, Vector2(0, -40), Vector2(0, -60), u, u), "carta_mostra")
	elif _t < BACK:
		if _once("brilho", SHOWN):
			_prey.tween_param("glow", 0.9, 0.0, 0.25)
		_put(_prey, _still(big), "carta_parada")
	else:
		var u := smoothstep(BACK, END_SHOWN - 0.02, _t)
		_put(_prey, _game._bow(big, _home(), Vector2(0, -40), Vector2(0, 110 * way), u, u), "carta_volta")
		if u >= 1.0:
			_prey.front = 0.0 if _side == 0 else _game.HAND_FRONT


func _burn() -> void:
	if _t < LAID:
		_put(_prey, _still(_on), "carta_queima")
	elif _once("carta_deita", LAID):
		_game._held.erase(_prey)
		_row.erase(_prey)
		if _prey.get_parent() != _game:
			_prey.reparent(_game)
		_game._sync()
		_lay(_prey)


## Reaparece ja deitada no topo do Cemiterio.
func _lay(c: Card) -> void:
	var game := _game
	c.visible = true
	c.param("burn", 0.0)
	c.param("glow", 0.0)
	c.param("rim", 1.0)
	c.clean(0.0001)
	c.spot = Arena.GRAVE
	var height: float = game._stack(game.grave.size())
	c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * 0.76), Arena.GRAVE + Vector3.UP * height)
	game.grave.append(c)
	c.lie_down(height)
	c.tween_param("reveal", 0.0, 1.0, 0.35)
	game.fx.sfx("card-discard", 1.0, 0.0)
	game.fx.sparks(30, Kit.hot(c.side, 0.3), {"from": Arena.GRAVE, "radius": 0.45, "aim": Vector3.UP, "spread": 0.9, "speed": 2.6,
			"gravity": 7.0, "life": 0.4, "size": Vector2(0.02, 0.07)})
