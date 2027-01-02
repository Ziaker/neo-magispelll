class_name Heist
extends Swap
## Roubo Brutal (K da Besta), Naco: as garras rasgam o K e cortam a mesa em volta das duas cartas. Quatro unhas de cada ponta
## agarram o pedaço, dão dois puxões e o arrancam com as cartas em cima. Ele gira meia-volta diante de quem joga e é cravado no
## mesmo buraco: cada carta cai no slot da outra e toma a cor do novo dono, as duas sempre de costas. O movimento vem de magias_besta/fera.py, no Blender.

const FERA: JSON = preload("res://assets/spells/fera.json")
const MID := Vector2(540, 800)
const HALF_W := 0.68                   ## meia largura do pedaço: passa entre os slots vizinhos
const LONG := 1.80                     ## da linha do meio até a ponta dele
const NECK := 0.13                     ## meia espessura da ponte, quando as cartas não estão na mesma coluna
const THICK := 0.46
const RIP := 0.98
const SLAM := 2.02
const SCORE := [["garrada", 0.12], ["risca", 0.24], ["agarra", 0.66], ["puxa0", 0.76], ["puxa1", 0.91], ["arranca", RIP], ["gira", 1.42], ["crava", SLAM]]
const SLAB := ABOVE - 3.0              ## o pedaço, atrás das cartas dele

var mine: Card                         ## a de quem usa
var theirs: Card
var own_slot := 0
var foe_slot := 0
var _rim := PackedVector2Array()       ## o contorno rasgado, em volta do meio (x, z). Meia-volta o leva nele mesmo
var _hub: Vector3                      ## o meio das duas cartas, na mesa
var _rest: Array[Transform3D] = []     ## as duas, vistas do pedaço
var _hatch := PackedVector3Array()     ## de dois em dois pontos, no pedaço: a hachura do tampo, só fora dos slots
var _slots := PackedVector3Array()     ## o tracejado dos dois slots
var _walls := PackedVector3Array()     ## e, já na mesa, a parede do buraco
var _riders: Array = []                ## os reforços dos dois slots: a carta e o lugar dela


func steal(main: Node3D, magic: Card, a: Card, b: Card, sa: int, sb: int) -> void:
	spell = magic
	mine = a
	theirs = b
	own_slot = sa
	foe_slot = sb
	var who := magic.side
	_home_spell = magic.global_transform
	magic.front = ABOVE
	var pa := Arena.slot_pos(who, sa)
	var pb := Arena.slot_pos(1 - who, sb)
	_hub = Vector3((pa.x + pb.x) * 0.5, 0.0, 0.0)
	main._held[magic] = self
	for c: Card in [a, b]:
		main._held[c] = self
		c.pick_up()
		c.front = Card.ON_TABLE
		main.keywords.forget(c)
		_rest.append(Transform3D(Basis.IDENTITY, -_hub) * c.global_transform)
	for at: Array in [[who, sa], [1 - who, sb]]:
		for c: Card in main.pile(at[0], at[1]):
			main._held[c] = self
			c.pick_up()
			_riders.append([c, c.global_transform])
	main.field[who][sa] = b
	main.field[1 - who][sb] = a
	_tear_line(pa - _hub, Arena.toward(who))
	t = -WIND if who == 1 else 0.0
	await _open(main, who, FERA.data["naco"])


## O contorno: um retângulo, ou um Z com a ponte entre as fileiras. A segunda metade é a primeira com meia-volta, dentes e tudo.
func _tear_line(a: Vector3, z: float) -> void:
	var s := -1.0 if a.x > 0.01 else 1.0
	var c: Array[Vector2] = [Vector2(a.x - s * HALF_W, LONG * z), Vector2(a.x + s * HALF_W, LONG * z)]
	if absf(a.x) > 0.01:
		c.append(Vector2(a.x + s * HALF_W, NECK * z))
		c.append(Vector2(-a.x + s * HALF_W, NECK * z))
	var n := c.size()
	for i in n:
		c.append(-c[i])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var half := PackedVector2Array()
	for i in n:
		var from := c[i]
		var to := c[i + 1]
		var steps := maxi(2, roundi(from.distance_to(to) / 0.17))
		var o := (to - from).normalized().orthogonal()
		for k in steps:
			var tooth := (0.035 if k % 2 == 0 else -0.045) + rng.randf_range(-0.018, 0.018)
			half.append(from.lerp(to, (k + rng.randf_range(-0.2, 0.2) * float(k > 0)) / steps) + o * tooth)
	_rim = half.duplicate()
	for p in half:
		_rim.append(-p)
	_plot()


## O que é risco do pedaço e do buraco não muda enquanto ele voa: fica traçado de uma vez.
func _plot() -> void:
	var way := Vector2(0.70, 0.71).normalized()
	var o := way.orthogonal()
	for i in range(-22, 23):
		var from := o * i * 0.125 - way * 3.4
		for part: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([from, from + way * 6.8]), _rim):
			for at in _rest:
				var c := Vector2(at.origin.x, at.origin.z)
				if absf(part[0].lerp(part[-1], 0.5).y - c.y) > 1.0:
					continue
				var box := PackedVector2Array([c + Vector2(-0.6, -0.8), c + Vector2(0.6, -0.8), c + Vector2(0.6, 0.8), c + Vector2(-0.6, 0.8)])
				for bit: PackedVector2Array in Geometry2D.clip_polyline_with_polygon(part, box):
					if bit.size() > 1 and signf(bit[0].lerp(bit[-1], 0.5).y) == signf(c.y):
						_hatch.append(Vector3(bit[0].x, 0, bit[0].y))
						_hatch.append(Vector3(bit[-1].x, 0, bit[-1].y))
	var k: Array[Vector2] = [Vector2(-0.6, -0.8), Vector2(0.6, -0.8), Vector2(0.6, 0.8), Vector2(-0.6, 0.8)]
	for at in _rest:
		var c := Vector2(at.origin.x, at.origin.z)
		for e in 4:
			var a := c + k[e]
			var b := c + k[(e + 1) % 4]
			var count := 5 if e % 2 == 0 else 7
			for i in count:
				var p := a.lerp(b, (i + 0.15) / count)
				var q := a.lerp(b, (i + 0.80) / count)
				_slots.append(Vector3(p.x, 0, p.y))
				_slots.append(Vector3(q.x, 0, q.y))
	var n := _rim.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in n:
		var a := _rim[i]
		var b := _rim[(i + 1) % n]
		var side_ := (b - a).orthogonal()  # a beirada é do fundo quando o buraco está entre ela e quem vê
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + side_.normalized() * 0.08, _rim):
			side_ = -side_
		var deep := rng.randf_range(0.16, 0.34)
		if side_.y < -0.01:
			for j in 2:
				var p := ground(a.lerp(b, 0.25 + 0.5 * j))
				_walls.append(p)
				_walls.append(p + Vector3.DOWN * deep)


## Um traço para cada dois pontos.
func _strokes(pairs: PackedVector3Array, w: float, col: Color, front: float) -> void:
	var seg := PackedVector3Array()
	seg.resize(2)
	for i in range(0, pairs.size(), 2):
		seg[0] = pairs[i]
		seg[1] = pairs[i + 1]
		ribbon(seg, w, col, front)


func score() -> Array:
	return SCORE


func act() -> void:
	strips()
	var a := px(_home_spell.origin)
	var s1 := piece("S1")
	rake(a + Vector2(260, -330), a + Vector2(-330, 360), Vector2(70, 60), depth(_home_spell.origin), s1[0], s1[2], 86.0, 40.0)
	if once("rasga", 0.12):
		rig.shake(0.045, 0.14)
		motes(_home_spell.origin, 14, 150.0, -rig.goal.basis.x, ABOVE)
	carve()
	var at := slab()
	if t >= RIP and t < SLAM:
		hole()
		body(at)
	ride(at)
	claws(at)
	float_riders()
	finish_spell(1.30)
	crash()


# ---------------------------------------------------------------- o corte e o buraco

func ground(p: Vector2) -> Vector3:
	return _hub + Vector3(p.x, 0.03, p.y)


## Dois talhos saem da ponta de quem usa e dão a volta, um por lado, até se encontrarem na outra ponta.
func carve() -> void:
	var c := piece("C")
	var n := _rim.size()
	var gone := ramp(SLAM + 0.10, SLAM + 0.62)
	var start := roundi(0.5 * HALF_W * 2.0 / 0.17)
	for way: int in [1, -1]:
		var path := func(u: float) -> Vector3:
			var f := u * n * 0.5
			var i := floori(f)
			return ground(_rim[posmod(start + way * i, n)].lerp(_rim[posmod(start + way * (i + 1), n)], f - i))
		cut(path, c[0], c[2], 34.0, ABOVE, 1.0, 1.0)
		if t < RIP or t >= SLAM:  # a rachadura que fica, e depois do estrondo se apaga
			var line := PackedVector3Array()
			var last := int(c[2] * n * 0.5)
			for i in last + 1:
				line.append(ground(_rim[posmod(start + way * i, n)]))
			var hot := maxf(1.0 - ramp(0.45, 0.70), 1.0 - ramp(SLAM, SLAM + 0.30) if t >= SLAM else 0.0)
			ribbon(line, 15.0, hollow(0.9), 6.0, false, false, 1.0 - gone)
			ribbon(line, 7.5, ink(lerpf(0.10, 1.0, hot)), 6.0, false, false, 1.0 - gone)


## O buraco: o vazio, e a parede da mesa que desce no escuro nas beiradas do fundo.
func hole() -> void:
	var line := PackedVector3Array()
	for p in _rim:
		line.append(ground(p))
	fill(line, hollow(1.0), 2.0)
	_strokes(_walls, 3.0, ink(0.0, 0.8), 2.0)
	ribbon(line, 13.0, hollow(0.9), 2.0, true)
	ribbon(line, 7.0, ink(0.25), 2.0, true)


# ---------------------------------------------------------------- o pedaço

## Onde o pedaço está: deitado no lugar dele (z = 0) ou no palco, de frente para quem vê (z = 1).
func slab() -> Transform3D:
	var p := piece("T")
	var turn := Basis(Vector3.UP, deg_to_rad(p[5]) * (1.0 if side == 0 else -1.0))
	var k := clampf(p[2], 0.0, 1.0)
	var low := _hub + Vector3.UP * p[1] * 0.5
	if t < RIP or t >= SLAM:
		return Transform3D(turn, low)
	var deep := depth(Vector3.ZERO) * 0.80
	var wide_x := absf(_rest[0].origin.x) * 2.0 + HALF_W * 2.0
	var unit := minf(236.0, 1010.0 / Vector2(wide_x, LONG * 2.0).length()) * p[3]   # pixels por metro
	var eye := rig.goal.basis.orthonormalized()
	var face := Basis(eye.x, eye.z, -eye.y)
	var q := Quaternion.IDENTITY.slerp(face.get_rotation_quaternion(), 0.76 * smoothstep(0.0, 1.0, k))
	var d := 1.0 / lerpf(1.0 / depth(low), 1.0 / deep, k)
	var size := wide(lerpf(card_px(low, 1.0), unit, p[2]), d)
	return Transform3D((Basis(q) * turn).scaled_local(Vector3.ONE * size), spot(px(low).lerp(MID, p[2]), d))


func body(xf: Transform3D) -> void:
	var n := _rim.size()
	var top := PackedVector3Array()
	var low := PackedVector3Array()
	for p in _rim:
		top.append(xf * Vector3(p.x, 0, p.y))
		low.append(xf * Vector3(p.x, -THICK, p.y))
	fill(low, hollow(1.0), SLAB)
	ribbon(low, 5.0, ink(0.0, 0.9), SLAB, true)
	var seg := PackedVector3Array()
	seg.resize(2)
	for i in n:  # as paredes, com as lascas
		var j := (i + 1) % n
		quad(top[i], top[j], low[j], low[i], hollow(1.0), SLAB)
		seg[0] = top[i]
		seg[1] = low[i]
		ribbon(seg, 3.4, ink(0.05, 0.9), SLAB)
		seg[0] = top[i].lerp(top[j], 0.5)
		seg[1] = low[i].lerp(low[j], 0.5).lerp(top[i], 0.35)
		ribbon(seg, 2.4, ink(0.0, 0.7), SLAB)
	fill(top, hollow(1.0), SLAB)
	_strokes(xf * _hatch, 2.6, ink(0.0, 0.6), SLAB)
	_strokes(xf * _slots, 4.2, ink(0.0), SLAB)
	ribbon(top, 15.0, hollow(0.9), SLAB, true)
	ribbon(top, 8.5, ink(0.30), SLAB, true)


## As duas cartas andam coladas nele, cada uma ainda na cor do dono: é o giro que as leva para o outro lado.
func ride(xf: Transform3D) -> void:
	if _done.has("crava"):
		return
	var up := t >= RIP
	for i in 2:
		var c: Card = [mine, theirs][i]
		var tremor := Vector3(sin(t * 77.0 + i), 0, cos(t * 69.0 + i)) * 0.012 * ramp(0.62, 0.72) * (1.0 - ramp(RIP, RIP + 0.1))
		c.global_transform = xf * Transform3D(Basis.IDENTITY, tremor) * _rest[i]
		c.front = ABOVE - 1.5 if up else 6.5 if t > 0.62 else Card.ON_TABLE
		c.param("glow", 0.45 * ramp(0.62, 0.95) * (1.0 - ramp(1.75, 1.95)))
	var spin_ := ramp(1.30, 1.40) * (1.0 - ramp(1.54, 1.66))
	if spin_ > 0.02:  # o ar em volta do giro
		var r := xf.basis.x.length() * (LONG + 0.25)
		var c0 := px(xf.origin)
		var long := r / wide(1.0, depth(xf.origin))
		var way := 1.0 if side == 1 else -1.0
		for i in 6:
			var from := way * t * 16.0 + TAU * i / 6.0
			var line := PackedVector3Array()
			for k in 15:
				var ang := from - way * 0.75 * k / 14.0
				line.append(spot(c0 + Vector2.from_angle(ang) * long * (0.94 + 0.07 * (i % 2)), depth(xf.origin) + 0.2))
			ribbon(line, 11.0 * spin_, ink(0.4), SLAB - 0.5, false, true)
	if once("arranca", RIP):
		rig.shake(0.06, 0.20)
		fx.burst(_hub + Vector3.UP * 0.05, wide(240.0, depth(_hub)), Kit.hot(side, 0.8), 0.16, false, 13.0, SLAB - 1.0)
		for i in range(0, _rim.size(), 3):
			motes(ground(_rim[i]), 3, 150.0, Vector3.UP, ABOVE)
		for lane: Array in game.field:
			for c: Card in lane:
				if c != null and c != mine and c != theirs and c.is_in_group("field"):
					c.hop(0.16, 0.30, 0.02 * c.global_position.distance_to(_hub), 0.18)
	for at: float in [0.76, 0.91]:  # os dois puxões
		if once("puxa%.2f" % at, at):
			rig.shake(0.022 if at < 0.8 else 0.032, 0.10)
			for i in range(0, _rim.size(), 6):
				motes(ground(_rim[i]), 2, 90.0, Vector3.UP, ABOVE)


## Quatro unhas em cada ponta: nascem do corte, se fecham sobre o pedaço e só o largam depois do estrondo.
func claws(xf: Transform3D) -> void:
	var g := piece("G")
	if g[4] <= 0.03:
		return
	var u := xf.basis.x.length()
	var deep := depth(xf.origin)
	var unit := maxf(u / wide(1.0, deep), 1.0)
	for i in 2:
		var c := Vector2(_rest[i].origin.x, 0.0)
		var z := signf(_rest[i].origin.z)
		for k4 in 4:
			var k := k4 - 1.5
			var edge := Vector2(c.x + k * 0.34, (LONG + 0.09) * z)
			var up := Vector2(c.x + k * 0.42, (LONG + 0.09) * z)
			var hold := Vector2(c.x + k * 0.30, (LONG - 0.62 + 0.08 * absf(k)) * z)
			var root := px(xf * Vector3(edge.x, 0, edge.y))
			var open := px(xf * Vector3(up.x, 0, up.y)) - Vector2(0, unit * 0.62 * (1.0 - 0.08 * absf(k)))
			var shut := px(xf * Vector3(hold.x, 0.05, hold.y))
			var tip := root.lerp(root.lerp(open, g[4]).lerp(shut, g[3]), clampf(g[4], 0.0, 1.0))
			var bow_ := unit * lerpf(0.10, 0.13, g[3]) * signf(k) * (1.0 if (shut - root).y < 0.0 else -1.0)
			talon(root, tip, bow_, unit * 0.30, deep - 0.35, ABOVE, 0.45)


## Os reforços não fazem parte da troca: saltam com o arranco, ficam no ar e caem com a batida.
func float_riders() -> void:
	if _done.has("crava"):
		return
	var r := piece("R")
	for i in _riders.size():
		var c: Card = _riders[i][0]
		var home: Transform3D = _riders[i][1]
		c.front = 2.5 + 0.1 * i if t >= RIP else 7.0 + 0.1 * i if t > 0.62 else Card.ON_TABLE  # no ar, atrás do pedaço
		c.global_transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(r[5] * (1.0 if i % 2 == 0 else -1.0))) * home.basis, home.origin + Vector3.UP * (r[1] * 0.55 + 0.02 * sin(t * 9.0 + i) * clampf(r[1], 0.0, 1.0)))


## O pedaço volta no próprio buraco, com as cartas trocadas.
func crash() -> void:
	if t > RIP + 0.03 and t < RIP + 0.30:  # os riscos do arranco: do buraco até as cartas
		var up := slab()
		for i in 2:
			var from := Transform3D(Basis.IDENTITY, _hub) * _rest[i].origin
			streaks(from, (up * _rest[i]).origin, 150.0, 7, 15.0, 1.0 - ramp(RIP + 0.12, RIP + 0.30), 50 + i, SLAB - 0.6)
	if t > 1.90 and t < SLAM:
		var at := slab()
		for i in 2:
			var p := at * _rest[i]
			streaks(spot(px(p.origin) - Vector2(0, 260), depth(p.origin)), p.origin, 130.0, 6, 13.0, ramp(1.90, 1.97), 30 + i, SLAB - 0.6)
	if once("crava", SLAM):
		for at: Array in [[theirs, side, own_slot], [mine, 1 - side, foe_slot]]:
			var c: Card = at[0]
			own(c, at[1])  # só na batida cada uma toma a cor do novo dono
			var to: Transform3D = game.slot_xf(at[1], at[2], false, false)
			c.revealed = false
			c.conceal(true)
			c.global_transform = to
			for p in ["glow", "sunk", "bend"]:
				c.param(p, 0.0)
			c.param("rim", 0.3)
			c.spot = Arena.slot_pos(at[1], at[2])
			c.lie_down(Arena.CARD_Y)
			c.squash(1.22, 1.16, 0.26)
			c.tween_param("flash", 0.9, 0.0, 0.18)
			game._held.erase(c)
			motes(to.origin, 9, 130.0, Vector3.UP, 6.0)
		for r: Array in _riders:
			var c: Card = r[0]
			c.global_transform = r[1]
			c.lie_down(c.global_position.y)
			c.hop(0.10, 0.22)
			game._held.erase(c)
		rig.shake(0.065, 0.22)
		fx.ring(_hub + Vector3.UP * 0.04, 3.2, Kit.hot(side, 0.3), 0.42, true, 0.30, 0.95, {"width": 0.07})
		for i in range(0, _rim.size(), 4):
			motes(ground(_rim[i]), 3, 130.0, Vector3.UP, 6.0)
		for lane: Array in game.field:
			for c: Card in lane:
				if c != null and c != mine and c != theirs and c.is_in_group("field"):
					c.hop(0.14, 0.26, 0.03 * c.global_position.distance_to(_hub), 0.14)
	for i in 2:
		spikes(ground(Vector2(_rest[i].origin.x, _rest[i].origin.z)), 170.0, t - SLAM, 13, 5 + i, 6.0)
