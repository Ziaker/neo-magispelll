class_name Rend
extends SpellFx
## Recuperação Selvagem (J), Rasgo: quatro garras rasgam a carta da magia e, com ela, a mesa. Outra garrada abre o Cemitério, que perde as
## cartas escolhidas pelo rasgo pequeno; elas sobem pelo grande, cada uma puxada por um talho, e voam reveladas para a mão.
## O movimento vem de prototypes/visual_base/tools/magias_besta/feiticos.py, no Blender.

const PLANS: JSON = preload("res://assets/spells/besta.json")
const WIND := 0.24                     ## do lado dela o relógio começa antes, para o gesto tomar impulso
const REST := [1.66, 1.80]             ## quando cada carta chega à mão

var spell: Card
var cards: Array[Card] = []            ## uma ou duas, já fora do Cemitério da tela
var _home_spell: Transform3D
var _from: Array[Transform3D] = []     ## de onde cada uma sai
var _strips: Array[Card] = []
var _loose := {}                       ## onde cada uma estava quando foi solta


func play(main: Node3D, magic: Card, prizes: Array[Card]) -> void:
	spell = magic
	cards = prizes
	_home_spell = magic.global_transform
	magic.front = ABOVE
	main._held[magic] = self
	for c in cards:
		_from.append(c.global_transform)
		c.pick_up()
		main._held[c] = self
	t = -WIND if magic.side == 1 else 0.0
	await _open(main, magic.side, PLANS.data["rasgo"])


func big_hole() -> Vector3:
	return Vector3(0, 0, 2.05) if side == 0 else Vector3(0, 0, -0.05)


func step() -> void:
	if side == 1 and once("gesto dela", -WIND):
		game.enemy.cast("magic_j")
	strips()
	if once("deita", 1.25):
		lay(spell, true)
	var mid := big_hole()
	var axis := Vector3(1.0, 0, -0.16 if side == 0 else 0.16).normalized()
	var o := piece("O")
	var p := piece("P")
	var long := 3.7 if side == 0 else 3.9
	var hot := maxf(1.0 - ramp(0.24, 0.60), 1.0 - absf(t - 1.71) / 0.12)
	gash(mid, axis, long * lerpf(1.0, 0.92, ramp(1.55, 1.75)), 0.86, o[3], 4, 5.0, o[4], clampf(hot, 0.0, 1.0), ramp(0.16, 0.30))
	var pit := Arena.GRAVE + Vector3.UP * 0.10
	gash(pit, Vector3(1, 0, -0.10).normalized(), 1.50, 0.50, p[3], 9, 6.0, p[4], clampf(1.0 - ramp(0.44, 0.75), 0.0, 1.0), ramp(0.38, 0.48))
	# a garrada na carta da magia, que continua até a mesa
	var a := px(_home_spell.origin)
	var s1 := piece("S1")
	rake(a + Vector2(330, -330), a + Vector2(-330, 360), Vector2(70, 60), depth(_home_spell.origin), s1[0], s1[2], 86.0, 40.0)
	if once("rasga", 0.12):
		fx.sfx("besta-rasga", 1.0, 0.0)
		rig.shake(0.045, 0.14)
		motes(_home_spell.origin, 14, 150.0, -rig.goal.basis.x, ABOVE)
	if once("abre", 0.30):
		fx.ring(mid + Vector3.UP * 0.03, 1.75, Kit.hot(side, 0.25), 0.42, true, 0.35, 0.95, {"width": 0.06})
		motes(mid, 9, 130.0, Vector3.UP, 6.0)
	# a garrada no Cemitério
	var s2 := piece("S2")
	var q := px(pit)
	rake(q + Vector2(-190, -190), q + Vector2(170, 200), Vector2(-40, 30), depth(pit), s2[0], s2[2], 52.0, 26.0)
	spikes(pit, 150.0, t - 0.44, 11, 3)
	if once("cemiterio", 0.42):
		fx.sfx("besta-cova", 1.0, 0.0)
		rig.shake(0.03, 0.10)
		motes(pit, 8, 90.0, Vector3.UP, ABOVE)
	# e os talhos correm pela mesa, do rasgo pequeno ao grande: é por ali que elas vêm
	var s5 := piece("S5")
	var far := Vector3(pit.x, 0.03, pit.z)
	var way := (mid - far).normalized()
	for i in 4:
		var k := i - 1.5
		var o_ := Vector3.UP.cross(way) * k * 0.24
		var road := func(u: float) -> Vector3: return far.lerp(mid + axis * 1.25 * signf(axis.dot(-way)), u) + o_ * (0.8 + 0.4 * sin(PI * u)) + Vector3(0, 0, 0.35 * sin(PI * u) * Arena.toward(side))
		cut(road, clampf(s5[0] - 0.05 * absf(k), 0.0, 1.0), clampf(s5[2] - 0.05 * absf(k), 0.0, 1.0), 26.0 - 4.0 * absf(k), 6.2, 1.0 - ramp(0.95, 1.30), 1.0 - ramp(0.80, 0.95))
	if once("corre", 0.62):
		fx.sfx("besta-corre", 1.0, 0.0)
	for i in cards.size():
		sink(i, pit)
		rise(i, mid + axis * (0.0 if cards.size() == 1 else 0.72 if i == 0 else -0.72))
	if once("fecha", 1.70):
		fx.sfx("besta-fecha", 1.0, 0.0)
		fx.burst(mid + Vector3.UP * 0.05, wide(170.0, depth(mid)), Kit.hot(side, 0.8), 0.14, false, 9.0, 6.0)
		rig.shake(0.03, 0.10)
	spikes(mid, 170.0, t - 1.70, 11, 6, 6.0)


## A carta da magia é cortada em cinco tiras, com o desenho dela, que se afastam e viram giz.
func strips() -> void:
	if _done.has("deita"):
		return
	spell.global_transform = _home_spell
	spell.param("glow", 0.9)
	spell.visible = t < 0.15
	var n := Vector2(0.72, 0.69).normalized()      # atravessado ao talho; na carta o y desce
	# uma tira por quadro antes do talho, ainda escondidas: as cinco de uma vez pesavam justo nele
	while _strips.size() < 5:
		var c := Card.new().setup(spell.rank, 0, side)
		c.param("ink", Kit.hot(side, 0.0))
		c.visible = false
		game.add_child(c)
		c._face = spell._face
		c.conceal(false)
		c.front = ABOVE - 0.6
		var lo := (_strips.size() - 2.5) * 0.24
		c.param("cuts", [Vector4(n.x, n.y, lo, 1.0), Vector4(-n.x, -n.y, -lo - 0.24, 1.0), Vector4.ZERO, Vector4.ZERO])
		_strips.append(c)
		if t < 0.15:
			break
	if once("tiras", 0.15):
		for c in _strips:
			c.tween_param("flash", 0.8, 0.0, 0.18)
	if not _done.has("tiras"):
		return
	for i in _strips.size():
		var c := _strips[i]
		var age := clampf((t - 0.15) / 0.46, 0.0, 1.0)
		var k := i - 2.0
		var off := Vector3(n.x, -n.y, 0.0) * k * 0.24
		var out := 1.0 - pow(1.0 - age, 2)
		var push := Vector3(n.x, -n.y, 0.0) * k * 0.42 * out + Vector3(-n.y, -n.x, 0.0) * (0.55 + 0.12 * absf(k)) * age + Vector3(0, -0.7 * age * age, 0)
		c.global_transform = _home_spell * Transform3D(Basis(Vector3.BACK, -k * 0.30 * age), off + push) * Transform3D(Basis.IDENTITY, -off)
		c.param("burn", smoothstep(0.35, 1.0, age))
		c.visible = age < 0.98


func _exit_tree() -> void:
	for c in _strips:
		if is_instance_valid(c):
			c.queue_free()


## As duas do topo do monte escorregam para dentro do rasgo pequeno.
func sink(i: int, pit: Vector3) -> void:
	var c := cards[i]
	var d := piece("D%d" % (i + 1))
	if t < 0.50 or t >= 0.86 + 0.02 * i:
		return
	c.front = 6.5
	c.visible = d[1] < 0.98
	c.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(d[5])) * _from[i].basis * Basis.from_scale(Vector3(1.0 - 0.75 * d[1], 1.0 - 0.92 * d[1], 1.0)), _from[i].origin.lerp(pit, d[1]))
	c.param("glow", 0.8 * d[1])


## Sobe de pé pelo rasgo, no embalo do talho, e voa para a mão.
func rise(i: int, at: Vector3) -> void:
	var c := cards[i]
	var v := piece("C%d" % (i + 1))
	var start: float = 0.88 + 0.20 * i
	var s := piece("S%d" % (i + 3))
	var tall := 1.62 if side == 0 else 1.75
	var foot := px(at)
	var top := px(at + Vector3.UP * tall * 1.35)
	rake(foot + Vector2(0, 60), top + Vector2(70.0 * (1 - 2 * i), -60), Vector2(46.0 * (2 * i - 1), 0), depth(at) - 0.3, s[0], s[2], 62.0, 28.0, ABOVE - 1.0)
	if t < start or _done.has("mao%d" % i):
		return
	if once("sobe%d" % i, start):
		if c.side != side:
			own(c, side)
		fx.sfx("besta-sobe", 1.0 + 0.1 * i, 0.0)
		rig.shake(0.03, 0.10)
		motes(at, 9, 120.0, Vector3.UP, ABOVE)
		c.tween_param("flash", 0.9, 0.0, 0.16)
	c.visible = true
	var look := rig.goal.basis.orthonormalized()
	var lean := Basis(Quaternion.IDENTITY.slerp(look.get_rotation_quaternion(), 0.75))
	var stand := Transform3D((lean * Basis(Vector3.BACK, deg_to_rad(v[5]))).scaled_local(Vector3.ONE * tall * 0.72 * v[3]), at + Vector3.UP * lerpf(-0.75, 0.85, v[1]) * tall * 0.72)
	c.param("glow", 0.7 * (1.0 - clampf(v[2], 0.0, 1.0)))
	if v[2] <= 0.0 and t < 1.30 + 0.14 * i:
		c.param("sunk", 1.0)
		c.global_transform = stand
		c.front = ABOVE - 1.5
		return
	c.param("sunk", 0.0)
	for k in cards.size():
		join("abre%d" % k, 0.0, cards[k])
	if not _loose.has(c):
		_loose[c] = stand
	var before := c.global_position
	leap(c, _loose[c], hand_spot(c), v[2], 60.0 * sin(PI * clampf(v[2], 0.0, 1.0)), v[5])
	c.front = ABOVE - 0.1 * i
	follow(before, c, v[2], 17 + i)
	in_hand("mao%d" % i, REST[i], c)


# --------------------------------------------------------------------- cartas

## A carta passa a ser deste lado: a cor e o verso.
func own(c: Card, who: int) -> void:
	c.side = who
	var back := 52 + (1 - who if Kit.swapped else who)
	for i in 3:
		c._mats[i].set_shader_parameter("ink", Kit.hot(who, 0.0))
		if i > 0:
			c._mats[i].set_shader_parameter("cell", Vector2(back % Kit.ATLAS_COLS, back / Kit.ATLAS_COLS))
	c.conceal(c.concealed)


## O leque abre um lugar e a carta passa a ser da mão.
func join(key: String, when: float, c: Card) -> void:
	if once(key, when):
		_row().append(c)


func _row() -> Array[Card]:
	return game.hand if side == 0 else game.foe_hand


## O lugar dela na mão, no mundo.
func hand_spot(c: Card) -> Transform3D:
	var i := maxi(_row().find(c), 0)
	if side == 1:
		return game._foe_xf(i, _row().size())
	return rig.goal * game._hand_xf(i).scaled_local(Vector3.ONE * game.HAND_SCALE)


func in_hand(key: String, when: float, c: Card) -> void:
	if not once(key, when):
		return
	c.global_transform = hand_spot(c)
	c.param("glow", 0.0)
	c.param("bend", 0.0)
	c.param("rim", 0.3)
	if side == 0:
		c.reparent(game.holder)
		c.front = game.HAND_FRONT
	else:
		c.front = 0.0
	game._held.erase(c)
	game._sync()


## Largura na tela de uma carta deitada ali.
func card_px(at: Vector3, size: float) -> float:
	return size / wide(1.0, depth(at))


## Entre dois lugares, pela tela: salto em pixels e giro no plano dela em graus. "flip" dá meia-volta em torno do eixo em pé.
func leap(c: Card, a: Transform3D, b: Transform3D, u: float, high: float, turn: float, size := 1.0, flip := 0.0) -> void:
	var p := px(a.origin).lerp(px(b.origin), u) - Vector2(0, high)
	var k := clampf(u, 0.0, 1.0)
	var deep := 1.0 / lerpf(1.0 / depth(a.origin), 1.0 / depth(b.origin), k)
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, k))
	var pa := card_px(a.origin, a.basis.get_scale().x)
	var pb := card_px(b.origin, b.basis.get_scale().x)
	c.global_transform = Transform3D((Basis(q) * Basis(Vector3.BACK, deg_to_rad(turn)) * Basis(Vector3.UP, deg_to_rad(flip))).scaled_local(Vector3.ONE * maxf(wide(lerpf(pa, pb, k), deep) * size, 0.01)), spot(p, deep))


## O rastro da carta que voa para a mão; u = caminho andado.
func follow(before: Vector3, c: Card, u: float, salt: int) -> void:
	var here := px(c.global_position)
	streaks(spot(here - (here - px(before)) * 6.0, depth(before)), c.global_position, 75.0, 5, 11.0, sin(PI * clampf(u, 0.0, 1.0)), salt, ABOVE - 0.6)


# ---------------------------------------------------------- o rastro das garras

func ramp(a: float, b: float) -> float:
	return smoothstep(a, b, t)


## Pincelada: como a fita, mas com a largura de cada ponto. É o que dá peso ao talho.
func brush(line: PackedVector3Array, w: PackedFloat32Array, col: Color, front := ABOVE, left := 1.0) -> void:
	var n := line.size()
	if n < 2 or col.a <= 0.0 or left <= 0.0:
		return
	_trace(line)
	var at := _strip(n, false, col, _tone(col, front, left))
	for i in n:
		var p := line[i]
		var half := w[i] * 0.5
		var run := _run_of[i]
		var across := _side_of[i] * _unit_of[i]
		var off := across * (half + SOFT)
		_pts[at] = p - off
		_pts[at + 3] = p + off
		off = across * half
		_pts[at + 1] = p - off
		_pts[at + 2] = p + off
		var edge := maxf(half, 1.0)
		_uv[at] = Vector2(run, -(half + SOFT) / edge)
		_uv[at + 1] = Vector2(run, -half / edge)
		_uv[at + 2] = Vector2(run, half / edge)
		_uv[at + 3] = Vector2(run, (half + SOFT) / edge)
		at += 4


var _traced := PackedVector3Array()    ## a ultima linha medida: o mesmo traço passa varias vezes, com larguras e cores diferentes
var _traced_from := Transform3D()
var _side_of := PackedVector3Array()   ## para que lado cada ponto engrossa
var _deep_of := PackedFloat64Array()   ## a que distancia da camera ele esta
var _unit_of := PackedFloat64Array()   ## o tamanho de um pixel ali
var _run_of := PackedFloat64Array()    ## e quanto da linha ja passou


func _trace(line: PackedVector3Array) -> void:
	var goal := rig.goal
	if _traced == line and _traced_from == goal:
		return
	_traced = line.duplicate()
	_traced_from = goal
	var inv := rig.inv
	var n := line.size()
	var flat := PackedVector2Array()
	flat.resize(n)
	_side_of.resize(n)
	_deep_of.resize(n)
	_unit_of.resize(n)
	_run_of.resize(n)
	for i in n:
		var local := inv * line[i]
		flat[i] = _flat(local)
		_deep_of[i] = -local.z
		_unit_of[i] = wide(1.0, -local.z)
	var run := 0.0
	for i in n:
		var o := (flat[mini(i + 1, n - 1)] - flat[maxi(i - 1, 0)]).normalized().orthogonal()
		if i > 0:
			run += flat[i].distance_to(flat[i - 1])
		_side_of[i] = goal.basis.x * o.x - goal.basis.y * o.y
		_run_of[i] = run


## Um talho em lua, da cauda "tail" à ponta "head" (0 a 1) do caminho "path". Nasce branco e esfria na cor dela.
func cut(path: Callable, tail: float, head: float, w: float, front := ABOVE, left := 1.0, hot := 1.0) -> void:
	if head - tail < 0.02 or w < 0.5:
		return
	var line := PackedVector3Array()
	var fat := PackedFloat32Array()
	for i in 21:
		var k := i / 20.0
		line.append(path.call(lerpf(tail, head, k)))
		fat.append(maxf(pow(sin(PI * pow(k, 1.35)), 0.85), 0.02) * w)
	for layer: Array in [[1.75, hollow(0.92)], [1.18, ink(0.12)], [0.62, ink(lerpf(0.25, 1.0, hot))]]:
		var f := PackedFloat32Array()
		for v in fat:
			f.append(v * layer[0])
		brush(line, f, layer[1], front, left)


## Quatro talhos lado a lado na tela. a, b e bow em pixels; "gap" é a distância entre dedos.
func rake(a: Vector2, b: Vector2, bow_: Vector2, deep: float, tail: float, head: float, gap: float, w: float, front := ABOVE, left := 1.0, hot := 1.0) -> void:
	var over := (b - a).normalized().orthogonal()
	for i in 4:
		var k := i - 1.5
		var late := absf(k) * 0.05
		var short := (b - a) * 0.07 * absf(k)
		var path := func(u: float) -> Vector3:
			return spot((a + short).lerp(b - short, u) + bow_ * 4.0 * u * (1.0 - u) + over * k * gap * (0.72 + 0.28 * sin(PI * u)), deep)
		cut(path, clampf(tail - late, 0.0, 1.0), clampf(head - late, 0.0, 1.0), w * (1.0 - 0.16 * absf(k)), front, left, hot)


## A ferida aberta na mesa: beiradas rasgadas, o vazio e a espessura dela à vista. "open" de 0 (um risco) a 1.
func gash(mid: Vector3, axis: Vector3, long: float, wide_: float, open: float, salt: int, front := 5.0, left := 1.0, hot := 0.0, drawn := 1.0) -> void:
	if left <= 0.0 or drawn <= 0.02:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var shake_ := dice(salt)
	var over := Vector3.UP.cross(axis).normalized()
	var far := PackedVector3Array()
	var near := PackedVector3Array()
	var last := int(lerpf(2.0, 26.0, clampf(drawn, 0.0, 1.0)))
	for i in last + 1:
		var u := i / 26.0
		var body := pow(sin(PI * u), 0.75)
		var here := mid + axis * (u - 0.5) * long + over * sin(u * PI * 2.0) * 0.05 * long
		for s in 2:
			var tooth := (1.0 if (i + s) % 2 == 0 else 0.66) + rng.randf_range(-0.14, 0.14)
			var off := body * wide_ * maxf(open, 0.0) * tooth + shake_.randf_range(-0.006, 0.006) + 0.006
			(far if s == 0 else near).append(here + over * off * (1.0 if s == 0 else -1.0) + Vector3.UP * 0.02)
	# "far" é a beirada do fundo na tela, seja qual for o eixo
	if px(far[far.size() / 2]).y > px(near[near.size() / 2]).y:
		var swap := far
		far = near
		near = swap
	var line := far.duplicate()
	var back := near.duplicate()
	back.reverse()
	line.append_array(back)
	var u1 := wide(1.0, depth(mid))
	if open > 0.04:
		fill(line, hollow(minf(1.0, left * 1.6)), front)
		for i in range(2, last - 1, 1):  # a parede da mesa, que desce no escuro
			var drop := far[i].lerp(near[i], 0.22 + 0.22 * rng.randf())
			ribbon(PackedVector3Array([far[i], drop]), 3.0, ink(0.0, 0.85), front, false, false, left)
		for i in range(4, last - 3, 3):
			ribbon(PackedVector3Array([far[i].lerp(near[i], 0.55), far[i + 1].lerp(near[i + 1], 0.50), far[i + 2].lerp(near[i + 2], 0.56)]), 2.4, ink(0.0, 0.55), front, false, false, left)
	var w := clampf(long / u1 * 0.017, 4.0, 11.0)
	ribbon(line, w * 1.9, hollow(0.85), front, true, false, left)
	ribbon(line, w, ink(lerpf(0.10, 1.0, hot)), front, true, false, left)


## Riscos de velocidade atrás de algo que passou de "a" para "b" (pontos no mundo).
func streaks(a: Vector3, b: Vector3, spread: float, count: int, w: float, alpha: float, salt: int, front := ABOVE - 1.5) -> void:
	var pa := px(a)
	var pb := px(b)
	if pa.distance_to(pb) < 30.0 or alpha <= 0.0:
		return
	var da := depth(a)
	var db := depth(b)
	var rng := dice(salt)
	var over := (pb - pa).normalized().orthogonal()
	for i in count:
		var k := lerpf(-1.0, 1.0, (i + 0.5) / count) + rng.randf_range(-0.10, 0.10)
		var o := over * k * spread
		blade(spot(pb + o, db), spot(pa.lerp(pb, rng.randf_range(0.0, 0.35)) + o * 0.7, da), w * rng.randf_range(0.6, 1.1), ink(rng.randf_range(0.1, 0.6), alpha), front)


## Riscos que saltam em roda, uma vez, depois do golpe. age em segundos.
func spikes(at: Vector3, r: float, age: float, count: int, salt: int, front := ABOVE - 1.3) -> void:
	if age < 0.0 or age > 0.26:
		return
	var k := age / 0.26
	var mid := px(at)
	var deep := depth(at)
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	for i in count:
		var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / count
		var way := Vector2.from_angle(a)
		var far := r * rng.randf_range(0.85, 1.35)
		var out := lerpf(0.55, 1.0, 1.0 - pow(1.0 - k, 3))
		blade(spot(mid + way * far * out, deep), spot(mid + way * far * (out + 0.55 * (1.0 - k)), deep), 15.0 * (1.0 - k), ink(0.6), front)
