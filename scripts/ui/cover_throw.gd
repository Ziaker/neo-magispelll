class_name CoverThrow
extends Ricochet
## O reforco extra do Tiro de Cobertura: a carta sobe da mao, o Mosqueteiro atira nela e ela vai quicando ate o slot.
## Do seu lado quem atira e voce: o tiro vem de baixo da tela.

const PATHS: JSON = preload("res://assets/spells/cobre.json")
const AIR := [Vector2(700, 1130), Vector2(262, 452)]   ## onde a carta para no ar, em pixels
const SHOT := [0.267, 0.45]
const HIT := [0.317, 0.483]
const LIFT := 0.55                                       ## altura do salto entre uma quina e outra
const BIG := [1.25, 1.25]                                ## tamanho no ar

var _from: Transform3D
var _enter: Transform3D
var _way: Array
var _bullet: Array
var _spin := 0.0


func fly(main: Node3D, card: Card, start: Transform3D, enter: Transform3D, slot: int) -> void:
	prey = card
	side = card.side
	_from = start
	_enter = enter
	rig = main.rig
	var near := 9.0 if side == 0 else depth(main.enemy._skeleton.global_position) - 0.6
	var up := spot(AIR[side], near)
	var out := Vector3(-2.55 if side == 1 else 2.55, 0.35, 0)
	if side == 1:
		_way = [start.origin, up, spot(Vector2(40, 760), near), table(2.45, 1.15) + Vector3.UP * 0.25]
		if slot == 2:
			_way.append(table(-2.45, 0.55) + Vector3.UP * 0.25)
	else:
		_way = [start.origin, up, table(2.45, 0.15) + Vector3.UP * 0.25, table(-2.45, 0.75) + Vector3.UP * 0.25]
		if slot == 0:
			_way.append(table(2.45, 1.30) + Vector3.UP * 0.25)
	_way.append(enter.origin)
	card.front = ABOVE - 1.0
	var plan: Dictionary = PATHS.data[("meu" if side == 0 else "dele") + ("_longo" if _way.size() == 6 else "")]
	await _open(main, side, plan)
	card.stretch(1.0, 1.0)


func lingers() -> bool:
	return false


func gesture() -> void:
	if side == 1:
		game.enemy.cast("cover")


func step() -> void:
	var c := piece("C")
	var k := c[2]
	var last := _way.size() - 1
	var at := _on(_way, k) + Vector3.UP * c[1] * LIFT
	var facing := rig.goal.basis.get_rotation_quaternion() * Quaternion(Vector3.UP, 0.0 if prey.revealed else PI)
	var a := _from.basis.get_rotation_quaternion()
	var b := _enter.basis.get_rotation_quaternion()
	var q := a.slerp(facing, smoothstep(0.0, 0.8, k)) if k < 1.0 else facing.slerp(b, smoothstep(1.0, 2.6, k))
	var size := lerpf(_from.basis.get_scale().x, BIG[side], smoothstep(0.0, 1.0, k)) if k < 1.0 else lerpf(BIG[side], _enter.basis.get_scale().x, smoothstep(1.0, last, k))
	prey.global_transform = Transform3D(Basis(q * Quaternion(Vector3.BACK, deg_to_rad(c[5]))) * Basis.from_scale(Vector3.ONE * size * maxf(c[3], 0.2)), at)
	if t >= HIT[side]:
		prey.front = Card.FLYING
	if once("tiro", SHOT[side]):
		var mouth := muzzle(at) if side == 1 else spot(Vector2(540, 1400), 6.0)
		_bullet = [mouth, at]
		bang(mouth, at)
	if _bullet.size() > 0:
		_bullet[1] = _bullet[1] if t > HIT[side] else at
		shot("B", _bullet)
	if once("acerta", HIT[side]):
		prey.tween_param("flash", 0.9, 0.0, 0.16)
		ping("p_tiro", 0.0, at, 1.6)
	_wake(k)
	for i in range(2, last):
		if k >= i:
			ping("q%d" % i, 0.0, _way[i], 1.2)


## O rastro da carta: retas de quina em quina, que se apagam.
func _wake(k: float) -> void:
	if t < HIT[side]:
		return
	var line := PackedVector3Array()
	var rows: Array = _plan.pecas["C"]
	var now := t * 60.0
	var first := maxi(int(HIT[side] * 60.0), int(now) - 14)
	var prev := -1.0
	for f in range(first, mini(int(now) + 1, rows.size())):
		var z: float = maxf(rows[f][2], 1.0)
		if prev >= 0.0 and floorf(z) > floorf(prev) and floorf(z) < z:
			line.append(_way[int(z)])
		line.append(_on(_way, z) + Vector3.UP * rows[f][1] * LIFT)
		prev = z
	if line.size() > 1:
		ribbon(line, 5.0, ink(0.35, 0.8), 4.0, false, true)


func wideness(u: float) -> float:
	return u * 540.0 / (Rig.HALF * depth(prey.global_position))
