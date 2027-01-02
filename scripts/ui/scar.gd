class_name Scar
extends SpellFx
## O que o Tiro Certeiro deixa na carta: um furo por carta contada e o "−N". Anda com ela, no golpe tambem, e so sai quando o
## marcador acaba ou quando ela vai para o Cemiterio.

## Onde os furos caem: x para a direita e y para quem joga, em larguras de carta. Longe do numero dela, dos dois lados.
const HOLES: Array[Vector2] = [Vector2(-0.22, -0.12), Vector2(0.05, -0.24), Vector2(0.19, 0.06), Vector2(-0.05, 0.16),
	Vector2(-0.02, -0.56), Vector2(-0.34, 0.05), Vector2(0.32, -0.10), Vector2(-0.10, 0.00)]
const CORNER := Vector2(0.26, 0.46)    ## e o numero
const LEAVE := 0.18
const DIGITS := [
	[[0.0, 0.5, -0.24, 0.3, -0.26, -0.25, 0.0, -0.5, 0.25, -0.25, 0.24, 0.3, 0.0, 0.5]],
	[[-0.14, 0.32, 0.03, 0.5, 0.03, -0.5], [-0.16, -0.5, 0.22, -0.5]],
	[[-0.24, 0.28, -0.08, 0.5, 0.16, 0.44, 0.22, 0.2, -0.26, -0.48, 0.28, -0.48]],
	[[-0.24, 0.42, 0.04, 0.5, 0.23, 0.3, 0.02, 0.04, 0.25, -0.18, 0.06, -0.5, -0.26, -0.4]],
	[[0.12, -0.5, 0.12, 0.5, -0.27, -0.16, 0.28, -0.16]],
	[[0.24, 0.5, -0.2, 0.5, -0.22, 0.08, 0.12, 0.12, 0.26, -0.16, 0.08, -0.48, -0.25, -0.4]],
	[[0.2, 0.46, -0.12, 0.3, -0.26, -0.18, -0.02, -0.5, 0.24, -0.26, 0.04, 0.02, -0.24, -0.12]],
	[[-0.26, 0.5, 0.26, 0.5, -0.06, -0.5]],
	[[0.02, 0.04, -0.2, 0.28, 0.02, 0.5, 0.22, 0.28, 0.02, 0.04, -0.26, -0.24, 0.0, -0.5, 0.26, -0.24, 0.02, 0.04]],
	[[0.24, 0.12, -0.02, -0.02, -0.24, 0.24, 0.02, 0.5, 0.24, 0.2, 0.12, -0.5]]]

var card: Card
var amount := 0                        ## quanto a carta perdeu ate agora
var pop := 1.0                         ## o salto do numero a cada tiro
var _spots: Array[Vector2] = []        ## os furos, no plano da carta
var _seed: Array[int] = []
var _gone := 0.0
var _fight := 0.0                      ## 1 com a carta no golpe, de pe e perto da camera
var _under := false                    ## e um reforco: no golpe vai atras da principal
var _ref := 1.0                        ## quantos pixels tem uma carta da sua fileira


## A marca que a carta ja tem, ou uma nova.
static func of(main: Node3D, target: Card, who: int) -> Scar:
	for n in main.get_children():
		if n is Scar and n.card == target and n._gone == 0.0:
			return n
	var out := Scar.new()
	out.card = target
	out._open(main, who, {"fim": 0.0, "gesto": -1.0, "pecas": {}})
	out._ref = 1.0 / out.wide(1.0, out.depth(Arena.slot_pos(0, 1)))
	return out


func lingers() -> bool:
	return true


## O proximo furo, no mundo. Debaixo de um reforco so a metade de cima da carta esta a vista.
func aim(i: int) -> Vector3:
	var h := HOLES[(_spots.size() + i) % HOLES.size()]
	if covered():
		h.y = -absf(h.y)
	var s := card.global_transform.basis.get_scale().x
	return card.global_position + Vector3(h.x * s, 0.06, h.y * s)


func bore(at: Vector3) -> void:
	var p := card.global_transform.affine_inverse() * at
	_seed.append(_spots.size())
	_spots.append(Vector2(p.x, p.y))
	amount += 1


func covered() -> bool:
	return range(3).any(func(s: int) -> bool: return game.field[card.side][s] == card and game.extra[card.side][s] != null)


## O marcador ainda vale. A tela anda atras das regras: enquanto o turno dela nao vira, a marca fica.
func _holds() -> bool:
	if card in game.grave:
		return false
	if game._held.has(card) or game.engine.state.turn != game.turn:
		return true
	for s in 3:
		var slot: FieldSlot = game.engine.state.players[card.side].field[s]
		if game.field[card.side][s] == card:
			return slot.main == null or _marked(slot.main)
		var i: int = game.pile(card.side, s).find(card)
		if i >= 0:
			return i >= slot.horizontals.size() or _marked(slot.horizontals[i])
	return not card.is_in_group("field") and not card in game.hand and not card in game.foe_hand  # no golpe


func _marked(data: CardData) -> bool:
	return data.modifiers.any(func(m: Dictionary) -> bool: return m.source == "mosqueteiro")


func rest() -> void:
	if not is_instance_valid(card) or _gone >= LEAVE:
		set_process(false)
		queue_free()
		return
	if _gone > 0.0 or not _holds():
		_gone += get_process_delta_time()
	if amount == 0 or not card.is_visible_in_tree():
		still([])
		return
	var left := clampf(1.0 - _gone / LEAVE, 0.0, 1.0)
	var xf := card.body.global_transform
	var big := xf.basis.get_scale().x
	var near := 1.0 if xf.basis.z.dot(rig.global_position - xf.origin) > 0.0 else -1.0  # a face ou o verso
	var busy: bool = game._held.has(card)
	_fight = move_toward(_fight, 0.0 if busy or card.is_in_group("field") else 1.0, get_process_delta_time() / 0.2)
	if card.is_in_group("field"):
		_under = not card in game.field[card.side]
	# no golpe a do reforco fica rente a ele, para passar junto por tras da principal
	var front := ABOVE if busy else card.front + (0.1 if _under and not card.is_in_group("field") else 0.5)
	if still([xf, rig.goal, near, front, _fight, left, pop, amount, _spots.size(), card.side, covered()]):
		return
	var far := lerpf(1.45 if card.side == 1 else 1.0, 0.78, _fight)  # o campo de la aparece menor: o que se le nele e maior
	var thick := big / wide(1.0, depth(xf.origin)) / _ref
	for i in _spots.size():
		_hole(xf, Vector3(_spots[i].x, _spots[i].y, 0.03 * near), _seed[i], thick, front if busy else front - 0.02, left)
	var normal := xf.basis.z.normalized() * near
	var face := rig.goal.basis.get_rotation_quaternion()
	var read := face.slerp(Quaternion(face * Vector3.BACK, normal) * face, lerpf(0.5, 1.0, _fight))
	var size := (0.33 + 0.03 * mini(amount, 3)) * far * big * pop * left
	_minus(Transform3D(Basis(read).scaled_local(Vector3.ONE * maxf(size, 0.001)), xf * _corner(xf, near) + normal * 0.02), 10.0 * thick * far, front)


## O canto de baixo, a direita de quem olha, esteja a carta em pe, deitada ou de costas. Com um reforco por cima, o de cima.
func _corner(xf: Transform3D, near: float) -> Vector3:
	var best := Vector3.ZERO
	var most := -INF
	var down := -1.0 if covered() else 1.0
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var p := Vector3(CORNER.x * sx, CORNER.y * sy, 0.03 * near)
			var way := xf.basis * p
			var much := way.dot(rig.goal.basis.x) - way.dot(rig.goal.basis.y) * down * 1.5
			if much > most:
				most = much
				best = p
	return best


func _hole(xf: Transform3D, at: Vector3, salt: int, thick: float, front: float, left: float) -> void:
	var edge := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + salt
	for i in 11:
		var a := TAU * i / 11.0
		edge.append(xf * (at + Vector3(cos(a), sin(a), 0) * 0.062 * rng.randf_range(0.8, 1.2)))
	fill(edge, hollow(left), front)
	ribbon(edge, 4.0 * thick, ink(0.7), front, true, false, left)
	for k in 4:
		var a := 0.5 + k * 1.6 + salt
		var way := Vector3(cos(a), sin(a), 0) * 0.062
		ribbon(PackedVector3Array([xf * (at + way * 1.2), xf * (at + way * 2.0 + Vector3(0.02, 0, 0)), xf * (at + way * 2.9)]), 2.6 * thick, ink(0.6), front, false, true, left)


## "−N" riscado a mao, com um papel escuro que o separa do desenho da carta.
func _minus(xf: Transform3D, w: float, front: float) -> void:
	var said := str(amount)
	var long := 0.5 + said.length() * 0.62
	var back := PackedVector3Array()
	for i in 18:
		var a := TAU * i / 18.0
		back.append(xf * Vector3(cos(a) * (long * 0.5 + 0.22), sin(a) * 0.74, -0.02))
	fill(back, hollow(), front)
	chalk(PackedVector3Array([xf * Vector3(-long * 0.5, 0, 0), xf * Vector3(-long * 0.5 + 0.40, 0, 0)]), w, front, false, false, 1.0, 0.4, 0.45)
	for i in said.length():
		for path: Array in DIGITS[int(said[i])]:
			var line := PackedVector3Array()
			for k in path.size() / 2:
				line.append(xf * Vector3(path[k * 2] - long * 0.5 + 0.78 + i * 0.62, path[k * 2 + 1], 0))
			chalk(line, w, front, false, false, 1.0, 0.4, 0.45)
