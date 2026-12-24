class_name Redraw
extends Node
## A Substituicao Arcana do Mago, o Redesenho: o Q se desfaz em dois tracos de giz, que apagam os desenhos das duas
## cartas, trocam de lado e os refazem trocados. Nenhuma carta voa. Vale nos dois sentidos e para os slots dos dois.

const RISE := 0.30               ## o Q sobe para o meio da tela
const BREAK := 0.34              ## se desfaz, e os dois tracos partem
const ERASE := 0.62              ## os desenhos comecam a sumir
const GO := 0.72                 ## os tracos partem de novo, cada um com o desenho do outro
const COME := 1.14               ## e chegam
const SMACK := 1.44              ## a nova bate no slot
const LAID := 1.50               ## o Q reaparece no Cemiterio
const END := 1.92

var tracks := {}                 ## trecho -> onde esta quem se move, para quem mede o movimento
var _game: Node3D
var _spell: Card
var _fresh: Card                 ## a numeral que entra, sempre revelada
var _old: Card                   ## a que sai do slot e volta para a mao do dono dele
var _side := 0                   ## de quem e o Q
var _giver := 0                  ## de que mao vem a numeral
var _own := 0                    ## de quem e o slot
var _slot := 0
var _from: Array
var _lent: Array                 ## a numeral na mao de onde ela sai
var _seat: Array                 ## o slot
var _tips: Array[Ribbon] = []
var _t := 0.0
var _done := {}
signal finished


## As regras ja trocaram as duas; na tela, "fresh" ainda esta na mao e "old", no slot.
func play(game: Node3D, spell: Card, fresh: Card, old: Card, own: int, slot: int) -> void:
	_game = game
	_spell = spell
	_fresh = fresh
	_old = old
	_side = spell.side
	_giver = fresh.side
	_own = own
	_slot = slot
	_from = _eye(spell.global_transform)  # de onde o anuncio a deixou
	_lent = _eye(fresh.global_transform)
	_seat = _eye(game.slot_xf(own, slot, false, true))
	if not fresh.revealed:
		fresh.conceal(false)
		if _giver == 1:  # a face dela so aparece no slot: ate la, ela mostra o verso
			_lent[3] = (_lent[3] as Quaternion) * Stamp.TURNED
	_hand(_giver).erase(fresh)
	for c: Card in [spell, fresh]:
		c.reparent(game)
		c.front = 99.0
		c.param("rim", 1.0)
		game._held[c] = self
	old.pick_up()
	old.front = Card.ON_TABLE
	game.field[own][slot] = fresh  # o slot nunca fica livre para outra carta
	game._sync()
	game.add_child(self)
	_step()
	await finished
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_step()


## O caminho dos tracos, para o painel se abrir nele.
func cuts() -> PackedVector2Array:
	var out := PackedVector2Array()
	for r in _tips:
		if not is_instance_valid(r):
			continue
		var n := r._pts.size()
		for i in range(maxi(1, n - 5), n):
			var a: Vector2 = _game.rig.unproject_position(r._pts[i - 1])
			var b: Vector2 = _game.rig.unproject_position(r._pts[i])
			var d := (b - a).normalized() * 16.0
			var w := d.orthogonal()
			for p: Vector2 in [a - d - w, b + d - w, b + d + w, a - d + w]:
				out.append(p)
	return out


func _once(key: String, at: float) -> bool:
	if _t < at or _done.has(key):
		return false
	_done[key] = true
	return true


func _eye(xf: Transform3D) -> Array:
	return _game._seen(_game.rig.goal.affine_inverse() * xf)


func _hand(side: int) -> Array:
	return _game.hand if side == 0 else _game.foe_hand


func _home() -> Array:
	return _place(_own, _hand(_own).find(_old))


func _place(side: int, i: int) -> Array:
	if side == 0:
		return _game._seen(_game._hand_xf(i).scaled_local(Vector3.ONE * _game.HAND_SCALE))
	return _eye(_game._foe_xf(i, _game.foe_hand.size()))


func _put(c: Card, a: Array, b: Array, u: float, part: String) -> void:
	var xf: Transform3D = _game._bow(a, b, Vector2.ZERO, Vector2.ZERO, u, u)
	c.global_transform = _game.rig.goal * xf
	tracks[part] = xf


func _trail(i: int, from: Array, to: Array, u: float, bow: Vector2, part: String) -> void:
	var px: Vector2 = (from[0] as Vector2).bezier_interpolate(from[0] + bow, to[0] + bow, to[0], u)
	var depth := 1.0 / lerpf(1.0 / from[1], 1.0 / to[1], u) - 0.3
	var at: Vector3 = _game.rig.at(px, depth)
	_tips[i].add(_game.rig.goal * at)
	_tips[i].material_override.set_shader_parameter("front", 99.0)
	tracks[part] = Transform3D(Basis.IDENTITY, at)


func _puff(at: Array) -> void:
	var k: float = at[2] * at[1]
	_game.fx.sparks(70, Kit.hot(_side, 0.5), {"from": _game.rig.goal * _game.rig.at(at[0], at[1]), "radius": 0.35 * k, "aim": _game.rig.goal.basis.z,
			"spread": 1.0, "speed": 4.0 * k, "gravity": 3.0 * k, "life": 0.45, "size": Vector2(0.025 * k, 0.07), "front": 99.0, "floor_y": -9.0})


func _step() -> void:
	tracks.clear()
	if _side == 0 and _giver == 1 and _t < GO:
		_game.foe_open = maxf(_game.foe_open, 0.1)
	_break_up()
	_erase()
	_swap()
	if _once("bate", SMACK):
		_game.throws._impact(_fresh, _game.slot_xf(_own, _slot, false, true))
	if _once("deita", LAID):
		_lay()
	if _t >= END:
		_old.front = _game.HAND_FRONT if _own == 0 else 0.0
		_old.param("rim", 0.3)
		if _own == 0:
			_old.reparent(_game.holder)
		_game._held.erase(_old)
		set_process(false)
		finished.emit()


func _stage() -> Array:
	if _side == 0:
		return [Vector2(540, 1195), _game.HAND_DEPTH - 0.30 * Rig.FAR, _game.HAND_SCALE / _game.HAND_DEPTH * 1.22, Quaternion.IDENTITY]
	var fan := _eye(_game._foe_xf(0, 1))
	return [Vector2(540, 915), fan[1] - 0.4, fan[2] * 3.0, Quaternion.IDENTITY]


func _break_up() -> void:
	if _t < ERASE:
		_put(_spell, _from, _stage(), smoothstep(0.0, RISE, _t), "q_sobe" if _t < RISE else "q_parado")
		if _t < BREAK:
			_spell.param("glow", 0.9 * smoothstep(0.10, 0.35, _t))
	if _once("desfaz", BREAK):
		var k := _spell.global_basis.x.length()
		_spell.tween_param("burn", 0.0, 1.0, 0.26)
		_game.fx.sfx("card-shatter", 1.3, -8.0)
		_game.fx.sparks(100, Kit.hot(_side, 0.4), {"from": _spell.global_position, "radius": 0.45 * k, "aim": _game.rig.goal.basis.y, "spread": 0.9,
				"speed": 3.2 * k, "gravity": 2.0 * k, "life": 0.6, "size": Vector2(0.02 * k, 0.07), "front": 6.2, "floor_y": -9.0})
		for i in 2:
			_tips.append(_game.fx.ribbon(Kit.hot(_side, 0.55), 0.19, 0.42))
	if _once("solto", ERASE):
		_spell.visible = false
		_game._held.erase(_spell)


func _erase() -> void:
	if _t < 0.60:
		var up := _lent.duplicate()
		up[0] += Vector2(0, -50 if _giver == 0 else 50)
		_put(_fresh, _lent, up, smoothstep(0.0, 0.26, _t), "nova_sobe" if _t < 0.26 else "nova_parada")
	if _t >= 0.36 and _t < GO:
		var u := smoothstep(0.30, GO, _t)
		_trail(0, _stage(), _lent, u, Vector2(-220, 0), "traco0_apaga")
		_trail(1, _stage(), _seat, u, Vector2(220, 0), "traco1_apaga")
	if _once("apaga", ERASE):
		_fresh.tween_param("reveal", 1.0, 0.0, 0.26)
		_old.tween_param("reveal", 1.0, 0.0, 0.26)
		_game.fx.sfx("card-flip", 0.8, -6.0)
	if _once("sumiu", 0.90):
		_fresh.visible = false  # em branco, ela ainda recortaria o painel


func _swap() -> void:
	if _once("volta", GO - 0.02):
		_game._held[_old] = self
		var row := _hand(_own)
		row.insert(mini(4, row.size()), _old)
		_game._sync()
	if _once("parte", GO):
		_puff(_lent)
		_puff(_seat)
	if _t >= GO and _t < COME:
		var u := smoothstep(GO, COME, _t)
		_trail(0, _lent, _seat, u, Vector2(-240, 0), "traco0_troca")
		_trail(1, _seat, _home(), u, Vector2(260, 0), "traco1_troca")
	if _once("desenha", COME):
		_puff(_seat)
		_puff(_home())
		for r in _tips:
			r.finish()
		_tips.clear()
		_land()
		_old.front = 99.0
		_old.conceal(_own == 1 and not _old.revealed)
		for c: Card in [_fresh, _old]:
			c.tween_param("reveal", 0.0, 1.0, 0.34)
			c.tween_param("glow", 0.9, 0.0, 0.5)
		_game.fx.sfx("card-play", 0.8, -4.0)
	if _t >= COME:
		_put(_old, _home(), _home(), 0.0, "antiga_surge")


## A nova passa a ser do dono do slot, e a cor dela tambem.
func _land() -> void:
	var c := _fresh
	_game._held.erase(c)
	c.side = _own
	c.revealed = true
	c.visible = true
	c.param("ink", Kit.ACCENT[_own])
	c.conceal(false)
	c.spot = Arena.slot_pos(_own, _slot)
	c.global_transform = _game.slot_xf(_own, _slot, false, true)
	c.lie_down(c.global_position.y)


## O Q reaparece ja deitado no topo do Cemiterio.
func _lay() -> void:
	var c := _spell
	c.visible = true
	c.param("burn", 0.0)
	c.param("glow", 0.0)
	c.spot = Arena.GRAVE
	var height: float = _game._stack(_game.grave.size())
	c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * 0.76), Arena.GRAVE + Vector3.UP * height)
	_game.grave.append(c)
	c.lie_down(height)
	c.tween_param("reveal", 0.0, 1.0, 0.35)
