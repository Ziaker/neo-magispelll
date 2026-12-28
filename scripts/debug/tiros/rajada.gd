extends "res://scripts/debug/tiros/tiro.gd"
## Protótipo. A base da Rajada Reveladora: até três cartas descartadas, até três alvos ocultos, um tiro para cada.
## Os alvos vão da esquerda para a direita, como a varredura do gesto dele. O movimento vem de rajada.py, no Blender.

const BURST: JSON = preload("res://scripts/debug/tiros/rajada.json")
const SHOTS := [0.45, 0.72, 0.99]
const STAND := Vector2(540, 1255)      ## onde a sua magia fica para atirar

var ammo: Array[Card] = []
var marks: Array[Card] = []
var _from: Array[Transform3D] = []      ## de onde sai cada descartada
var _at: Array[Transform3D] = []        ## onde estava cada alvo
var _front: Array[float] = []           ## e na frente de quem
var _lines: Array = [[], [], []]


func start3(main: Node3D, magic: Card, discards: Array[Card], targets: Array[Card], plan: String) -> void:
	PLANS.data.merge(BURST.data, true)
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
	stay = 0.3
	await _open(main, magic.side, plan)


func gesture() -> void:
	if side == 1:
		game.enemy.cast("magic_q")


func in_hand(i: int) -> bool:
	return marks[i] in hand_of(1 - side)


## O lugar do alvo agora: a mão dele se abre enquanto isso.
func rest(i: int) -> Transform3D:
	if not in_hand(i):
		return _at[i]
	var row := hand_of(1 - side)
	var goal := home(1 - side, row.find(marks[i]), row.size())
	return _at[i].interpolate_with(goal, smoothstep(0.0, 0.3, t))


func open_fan() -> void:
	if side == 0:
		game.foe_open = maxf(game.foe_open, smoothstep(0.0, 0.3, t))


func wideness(u: float) -> float:
	return u * 540.0 / (Rig.HALF * depth(ammo[0].global_position))


## A magia aponta para cada alvo e recua a cada tiro. Do lado dele quem atira é o mosquete.
func arm() -> void:
	if side == 1:
		melt(spell, home_spell, lerpf(1.08, 0.5, smoothstep(0.14, 0.40, t)))
		if once("deita", 0.60):
			lay(spell)
		return
	if not _done.has("deita"):
		var v := piece("J")
		var down := smoothstep(0.0, 0.32, t)  # desce para junto da mão: não tapa os alvos do campo
		var here := px(home_spell.origin).lerp(STAND, down)
		var a := (px(aim_of(0)) - here).normalized()
		a = a.lerp((px(aim_of(1)) - here).normalized(), smoothstep(0.52, 0.68, t))
		a = a.lerp((px(aim_of(2)) - here).normalized(), smoothstep(0.79, 0.95, t))
		var on := smoothstep(0.05, 0.35, t) * (1.0 - smoothstep(1.10, 1.30, t))
		var lean := Vector2.UP.angle_to(a) * 0.55 * on
		var way := Vector2.UP.rotated(lean)
		spell.global_transform = Transform3D(Basis(rig.goal.basis.z.normalized(), -lean) * home_spell.basis * Basis.from_scale(Vector3.ONE * v[3] * lerpf(1.0, 0.78, down)),
				spot(here + way * v[1] * 75.0, depth(home_spell.origin)))
		spell.param("glow", lerpf(0.35, 0.8, smoothstep(0.0, 0.3, t)))
	fade(1.22)


func aim_of(i: int) -> Vector3:
	return rest(i).origin


## A boca da arma: do lado dele, o mosquete; do seu, a borda da carta que aponta para o alvo.
func mouth(_i: int) -> Vector3:
	if side == 1:
		return muzzle(Vector3.ZERO)
	return spell.global_transform * Vector3(0, 0.74, 0)


## O alvo em cima do lugar dele: y = salto, x = tranco para longe de quem atira, r = giro em graus no eixo em pé.
func put(i: int, v: PackedFloat32Array, spin: float) -> void:
	var base := rest(i)
	var big := base.basis.get_scale().x
	var up := Vector3.UP if not in_hand(i) else rig.goal.basis.z * 0.2 + rig.goal.basis.y * (0.10 if side == 0 else 0.50)
	var away := Vector3(0, 0, -Arena.toward(side)) if not in_hand(i) else rig.goal.basis.y * (1.0 if side == 0 else -1.0)
	marks[i].global_transform = Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(spin)) * Basis.from_scale(Vector3.ONE * v[3]),
			base.origin + up * v[1] * big + away * v[0] * big * 0.5)


func hit(i: int) -> void:
	var c := marks[i]
	c.param("prey", Color(0, 0, 0, 0))
	if not in_hand(i):
		c.front = ABOVE - 2.0
	elif c == hand_of(1 - side)[-1]:
		c.front = ABOVE - 0.5  # a última do leque não passa para trás da vizinha enquanto gira
	c.tween_param("flash", 0.8, 0.0, 0.14)
	rig.shake(0.03, 0.10)


## A face apareceu e fica: agora os dois a veem.
func show_face(i: int) -> void:
	marks[i].revealed = true
	marks[i].conceal(false)
	marks[i].tween_param("glow", 0.9, 0.0, 0.5)
	fx.sfx("card-flip", 1.3 + 0.12 * i, -9.0)


func settle(i: int, when: float) -> void:
	if not once("pousa%d" % i, when):
		return
	var c := marks[i]
	var there := rest(i)
	if not in_hand(i):
		there.basis = Basis(Card.lying(true)).scaled(Vector3.ONE * there.basis.get_scale().x)
	c.global_transform = there
	c.front = _front[i]
	game._held.erase(c)
	_at[i] = there


func landed(i: int) -> bool:
	return _done.has("pousa%d" % i)


## A descartada chega ao Cemitério.
func bury(i: int, when: float) -> void:
	if not once("cai%d" % i, when):
		return
	var c := ammo[i]
	c.visible = true
	c.revealed = true
	c.conceal(false)
	c.spot = Arena.GRAVE
	c.param("rim", 0.3)
	c.global_transform = grave_xf()
	game.grave.append(c)
	c.lie_down(c.global_position.y)
	game._held.erase(c)
	fx.sfx("card-play", 0.9 + 0.08 * i, -8.0)


func buried(i: int) -> bool:
	return _done.has("cai%d" % i)


## Entre dois lugares, com salto e giro no plano da carta.
func fly(c: Card, a: Transform3D, b: Transform3D, u: float, high: float, turn: float, size: float) -> void:
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, u))
	var big := lerpf(a.basis.get_scale().x, b.basis.get_scale().x, clampf(u, 0.0, 1.0)) * size
	var up := (rig.goal.basis.y * 0.6 + Vector3.UP).normalized() * high
	c.global_transform = Transform3D(Basis(q) * Basis(Vector3.BACK, deg_to_rad(turn)) * Basis.from_scale(Vector3.ONE * maxf(big, 0.01)), a.origin.lerp(b.origin, u) + up)


## O mesmo estalo, por cima da carta que leva o tiro.
func ping(key: String, when: float, at: Vector3, big := 1.0) -> void:
	if not once(key, when):
		return
	fx.sfx("combat-tie", 1.9 + 0.12 * _done.size() / 6.0, -11.0)
	fx.burst(at, wide(80.0 * big, depth(at)), Kit.hot(side, 0.7), 0.13, false, 7.0, ABOVE)
	motes(at, 7, 60.0 * big, Vector3.UP, ABOVE)
