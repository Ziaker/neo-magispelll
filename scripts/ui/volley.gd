class_name Volley
extends Ricochet
## A Rajada Reveladora do Mosqueteiro: cada carta descartada vira um cartucho, e cada bala fura o verso de um alvo. O furo
## cresce ate sobrar so a face, que fica revelada. A carta da sua mao vira de costas antes de levar o tiro. Nos dois sentidos.

const SHOTS := [0.45, 0.72, 0.99]      ## um tiro para cada alvo
const FLIGHT := 0.07                   ## da boca ao alvo
const STAND := Vector2(540, 1255)      ## onde a sua magia fica para atirar

var ammo: Array[Card] = []
var marks: Array[Card] = []
var _from: Array[Transform3D] = []     ## de onde sai cada descartada
var _at: Array[Transform3D] = []       ## onde estava cada alvo
var _front: Array[float] = []          ## e na frente de quem
var _lines: Array = [[], [], []]
var _veils: Array[Card] = [null, null, null]
var _short := 0.0                      ## com menos de tres descartes tudo acaba antes


## Os alvos vem da esquerda para a direita, como a varredura do gesto dele.
func fire(main: Node3D, magic: Card, discards: Array[Card], targets: Array[Card]) -> void:
	spell = magic
	home_spell = magic.global_transform
	magic.front = ABOVE
	main._held[magic] = self
	ammo = discards
	marks = targets
	for i in ammo.size():
		var c := ammo[i]
		_from.append(c.global_transform)
		(main.hand if c.side == 0 else main.foe_hand).erase(c)
		c.reparent(main)
		c.global_transform = _from[i]
		c.front = ABOVE - 1.0 - 0.1 * i
		main._held[c] = self
	for c in marks:
		_at.append(c.global_transform)
		_front.append(c.front)
		main._held[c] = self
		c.param("prey", Color(Kit.hot(magic.side, 0.15), 1.0))
	main._sync()
	_short = SHOTS[2] - SHOTS[ammo.size() - 1]
	var plan: Dictionary = PLANS.data.furo.duplicate()
	plan.fim -= _short
	await _open(main, magic.side, plan)


func gesture() -> void:
	if side == 1:
		game.enemy.cast("magic_q")


func lingers() -> bool:
	return false


func step() -> void:
	if side == 0:
		game.foe_open = maxf(game.foe_open, smoothstep(0.0, 0.3, t))
	_arm()
	for i in ammo.size():
		if i < marks.size():
			_shoot(i)
		_cartridge(i)
		if i < marks.size() and not _done.has("pousa%d" % i):
			_target(i)


## A magia aponta para cada alvo e recua a cada tiro. Do lado dele quem atira e o mosquete, que se recolhe depois do ultimo.
func _arm() -> void:
	if side == 1:
		melt(spell, home_spell, lerpf(1.08, 0.5, smoothstep(0.14, 0.40, t)))
		if once("deita", 0.60):
			lay(spell)
		if marks.size() < 3 and once("recolhe", SHOTS[marks.size() - 1] + 0.20 if not marks.is_empty() else SHOTS[0] - 0.10):  # sem alvo, antes do primeiro tiro
			game.enemy.drop_cast("magic_q")
		return
	if not _done.has("deita"):
		var v := piece("J")
		var down := smoothstep(0.0, 0.32, t)  # desce para junto da mao: nao tapa os alvos do campo
		var here := px(home_spell.origin).lerp(STAND, down)
		var a := (px(place(0).origin) - here).normalized() if not marks.is_empty() else Vector2.UP
		for i in range(1, marks.size()):
			a = a.lerp((px(place(i).origin) - here).normalized(), smoothstep(SHOTS[i] - 0.20, SHOTS[i] - 0.04, t))
		var last: float = SHOTS[marks.size() - 1] if not marks.is_empty() else 0.0
		var lean := Vector2.UP.angle_to(a) * 0.55 * smoothstep(0.05, 0.35, t) * (1.0 - smoothstep(last + 0.11, last + 0.31, t))
		var kick := v if t < last + 0.25 else PackedFloat32Array([0.0, 0.0, 0.0, 1.0, 0.0, 0.0])
		spell.global_transform = Transform3D(Basis(rig.goal.basis.z.normalized(), -lean) * home_spell.basis * Basis.from_scale(Vector3.ONE * kick[3] * lerpf(1.0, 0.78, down)),
				spot(here + Vector2.UP.rotated(lean) * kick[1] * 75.0, depth(home_spell.origin)))
		spell.param("glow", lerpf(0.35, 0.8, smoothstep(0.0, 0.3, t)))
	fade(1.22 - _short)


func _shoot(i: int) -> void:
	var goal := place(i) * HOLE if _in_hand(i) else place(i).origin
	if once("tiro%d" % i, SHOTS[i]):
		_lines[i] = [_mouth(), goal]
		bang(_mouth(), goal)
	if not _lines[i].is_empty():
		shot("B%d" % (i + 1), _lines[i])
	if once("bate%d" % i, SHOTS[i] + FLIGHT):
		_pierce(i)
	ping("q%d" % i, SHOTS[i] + FLIGHT, goal, 1.3)


## A descartada entra na arma como um cartucho e, depois do tiro, e cuspida para o Cemiterio.
func _cartridge(i: int) -> void:
	if _done.has("cai%d" % i):
		return
	var card := ammo[i]
	var c := piece("C%d" % (i + 1))
	var arm := Transform3D(rig.goal.basis, spell.global_position if side == 0 else _mouth()).scaled_local(Vector3.ONE * _bore(i))
	if c[2] <= 1.0:
		var u := c[2] * 0.15 if c[2] < 0.0 and card.side != side else c[2]  # de uma mao a outra o recuo seria enorme
		_fly(card, _from[i], arm, u, 0.0, 0.0, c[3])
		card.visible = c[2] < 0.97
		if c[2] >= 0.97 and once("carrega%d" % i, 0.0):
			fx.sfx("card-play", 1.6 + 0.15 * i, -8.0)
			if side == 0:
				spell.tween_param("flash", 0.35, 0.0, 0.10)
	else:
		card.visible = true
		card.conceal(false)
		_fly(card, arm, grave_xf(), c[2] - 1.0, c[1], c[5], c[3])
	if once("cai%d" % i, SHOTS[i] + 0.67):
		card.visible = true
		card.revealed = true
		card.conceal(false)
		card.spot = Arena.GRAVE
		card.param("rim", 0.3)
		card.global_transform = grave_xf()
		game.grave.append(card)
		card.lie_down(card.global_position.y)
		game._held.erase(card)
		game.rounds[side].take()
		fx.sfx("card-play", 0.9 + 0.08 * i, -8.0)


## O tamanho dela dentro da arma. Com a Recarga Rapida ela vem da outra mao e muda de distancia no caminho.
func _bore(i: int) -> float:
	if ammo[i].side == side:
		return _from[i].basis.get_scale().x
	return home_spell.basis.get_scale().x * 0.7 if side == 0 else game._foe_xf(0, 1).basis.get_scale().x


## A bala chega: a carta ja e a face, com o verso solto por cima e um furo nele.
func _pierce(i: int) -> void:
	var c := marks[i]
	c.param("prey", Color(0, 0, 0, 0))
	if not _in_hand(i):
		c.front = ABOVE - 2.0
		_at[i].basis = Basis(Card.lying(true, _sideways(c))).scaled(Vector3.ONE * _at[i].basis.get_scale().x)
	elif c == _hand(1 - side)[-1]:
		c.front = ABOVE - 0.5  # a ultima do leque nao passa para tras da vizinha
	c.tween_param("flash", 0.8, 0.0, 0.14)
	rig.shake(0.03, 0.10)
	var skin := Card.new().setup(0, 0, c.side)
	skin.remove_from_group("cards")
	skin.conceal(true)
	add_child(skin)
	skin.top_level = true
	skin.param("rim", c._mats[0].get_shader_parameter("rim"))
	_veils[i] = skin
	c.revealed = true
	c.conceal(false)
	c.tween_param("glow", 0.9, 0.0, 0.5)
	fx.sfx("card-flip", 1.3 + 0.12 * i, -9.0)


## O alvo em cima do lugar dele: y = salto, x = tranco para longe de quem atira, r = giro em graus no eixo em pe.
func _target(i: int) -> void:
	var c := marks[i]
	var there := place(i)
	if once("pousa%d" % i, SHOTS[i] + FLIGHT + 0.60):
		_veils[i].queue_free()
		_veils[i] = null
		c.global_transform = there
		c.front = _front[i]
		game._held.erase(c)
		return
	var v := piece("T%d" % (i + 1))
	var spin := v[5] if side == 1 and _in_hand(i) and _veils[i] == null else 0.0
	var big := there.basis.get_scale().x
	var up := Vector3.UP
	var away := Vector3(0, 0, -Arena.toward(side))
	if _in_hand(i):
		up = rig.goal.basis.z * 0.2 + rig.goal.basis.y * (0.10 if side == 0 else 0.50)
		away = rig.goal.basis.y * (1.0 if side == 0 else -1.0)
	c.global_transform = Transform3D(there.basis * Basis(Vector3.UP, deg_to_rad(spin)) * Basis.from_scale(Vector3.ONE * v[3]),
			there.origin + up * v[1] * big + away * v[0] * big * 0.5)
	if _veils[i] != null:
		_veils[i].global_transform = c.global_transform
		_veils[i].front = c.front + 0.3
		_veils[i].param("shot", Vector4(HOLE.x, HOLE.y, piece("H%d" % (i + 1))[3], 0))


## O lugar do alvo agora: a mao dela se abre enquanto isso.
func place(i: int) -> Transform3D:
	if not _in_hand(i):
		return _at[i]
	var row := _hand(1 - side)
	var k := row.find(marks[i])
	var goal: Transform3D = game._foe_xf(k, row.size()) if side == 0 else rig.goal * game._hand_xf(k).scaled_local(Vector3.ONE * game.HAND_SCALE)
	return _at[i].interpolate_with(goal, smoothstep(0.0, 0.3, t))


func _hand(who: int) -> Array:
	return game.hand if who == 0 else game.foe_hand


func _in_hand(i: int) -> bool:
	return marks[i] in _hand(1 - side)


func _sideways(c: Card) -> bool:
	return range(3).any(func(s: int) -> bool: return c in game.pile(1 - side, s))


## A boca da arma: do lado dele, o mosquete; do seu, a borda da carta que aponta para o alvo.
func _mouth() -> Vector3:
	return muzzle(Vector3.ZERO) if side == 1 else spell.global_transform * Vector3(0, 0.74, 0)


## Entre dois lugares, com salto e giro no plano da carta.
func _fly(c: Card, a: Transform3D, b: Transform3D, u: float, high: float, turn: float, size: float) -> void:
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, u))
	var big := lerpf(a.basis.get_scale().x, b.basis.get_scale().x, clampf(u, 0.0, 1.0)) * size
	var up := (rig.goal.basis.y * 0.6 + Vector3.UP).normalized() * high
	c.global_transform = Transform3D(Basis(q) * Basis(Vector3.BACK, deg_to_rad(turn)) * Basis.from_scale(Vector3.ONE * maxf(big, 0.01)), a.origin.lerp(b.origin, u) + up)


## Cada bala e um disparo com ricochete gravado: um som so para o tiro e para a carta.
func bang_sound() -> void:
	var shots := _done.keys().filter(func(k: String) -> bool: return k.begins_with("tiro")).size()
	fx.sfx("mosqueteiro-rajada%d" % (shots - 1), 1.0, 0.0)


## O clarao por cima da carta que leva o tiro.
func ping(key: String, when: float, at: Vector3, big := 1.0) -> void:
	if not once(key, when):
		return
	fx.burst(at, wide(80.0 * big, depth(at)), Kit.hot(side, 0.7), 0.13, false, 7.0, ABOVE)
	motes(at, 7, 60.0 * big, Vector3.UP, ABOVE)
