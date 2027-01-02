class_name Saw
extends Swap
## Fúria Sanguinária (6, 6, 6), a Magia Numeral da Besta: os três 6 se juntam num disco deitado sobre a mesa, que se ergue e vira uma serra com
## espessura. As cartas do outro ficam em pé numa fila que vai de perto da câmera até o fundo, e a serra corre por ela em profundidade: indo
## embora quando você usa, vindo para cima da câmera quando o oponente usa. Depois volta pelas novas e corta só as que passam de 6.
## Do oponente só se vê a face das que são descartadas. O movimento vem de prototypes/visual_base/tools/magias_besta/furor.py, no Blender.

const FUROR: JSON = preload("res://assets/spells/furor.json")
const R := 1.42                              ## raio, em metros de mesa
const THICK := 0.13                          ## meia espessura
const NEAR := Vector3(-1.62, 0, 2.30)        ## as duas pontas da fila
const FAR := Vector3(2.15, 0, -3.30)
const HOME := Vector3(0, 0.95, 0.75)
const BORN := 0.78
const F := 2.0                               ## o mesmo avanço para tudo: assim a profundidade entre eles é a da mesa
const TALL := 1.22                           ## tamanho da carta em pé

var n: Numeral
var vic := 1                           ## quem perde a mão
var old: Array[Card] = []              ## a mão e o campo dele, na ordem da fileira
var starts := {}                       ## quando cada uma é puxada
var froms := {}
var dead := {}                         ## as que já foram destruídas
var fresh_data: Array[CardData] = []   ## as 7 que ele comprou
var news: Array[Card] = []
var over_six := {}                     ## as novas que passam de 6
var _halves: Array = []                ## pedaços: carta, pose, normal, sentido, hora e força
var _to_lay: Array[Card] = []
var _c := HOME                               ## o centro da serra
var _was := HOME
var _x := Vector3.RIGHT                      ## os eixos dela: x e y no disco, z para quem vê
var _y := Vector3.FORWARD
var _z := Vector3.UP


## As regras já andaram: "said" é o que elas avisaram.
func unleash(numeral: Numeral, said: Array) -> void:
	n = numeral
	vic = 1 - n.side
	var burned := {}
	var ids: Array = []
	for e: Dictionary in said:
		if e.type == "cards_drawn" and int(e.player) == vic and ids.is_empty():
			ids = e.cards.map(func(c: Dictionary) -> int: return int(c.id))
		elif e.type == "cards_burned" and int(e.player) == vic:
			for c: Dictionary in e.cards:
				burned[int(c.id)] = true
	var state: MatchState = n.game.engine.state
	var all: Array = state.players[vic].hand + state.discard + state.deck
	for id: int in ids:
		fresh_data.append(all.filter(func(c: CardData) -> bool: return c.id == id)[0])
	for i in ids.size():
		if burned.has(ids[i]):
			over_six[i] = true
	old.assign(n.game.hand if vic == 0 else n.game.foe_hand)
	old.append_array(n.theirs())
	await _open(n.game, n.side, FUROR.data[plan()])


func step() -> void:
	act()
	cues()


## A serra soa mais forte quando está perto da câmera: a ida e a volta são outras quando ela usa.
func score() -> Array:
	return [["seis0", 0.10], ["seis1", 0.16], ["seis2", 0.22], ["disco", BORN], ["ida%d" % side, BORN], ["volta%d" % side, 3.35]] + ([] if over_six.is_empty() else [["acende", 3.34]])


func land(db: float) -> void:
	fx.sfx("besta-pousa%d" % (_landed % 2), 1.0, db)
	_landed += 1

var _landed := 0


func victims() -> Array[Card]:
	return game.hand if vic == 0 else game.foe_hand


# ---------------------------------------------------------------- as três cartas 6

## Elas acendem, dão um salto e se desfazem em giz.
func sixes(gone_at: float) -> void:
	if _done.has("sixes"):
		return
	var c := piece("C")
	var gone := ramp(gone_at, gone_at + 0.30)
	for i in 3:
		var seat := n._to_slot[i]
		n.nines[i].global_transform = Transform3D(seat.basis.scaled_local(Vector3.ONE * c[3]), seat.origin + Vector3.UP * maxf(c[1], 0.0))
		n.nines[i].param("glow", 0.8 * c[4])
		n.nines[i].param("burn", gone)
		n.nines[i].visible = gone < 1.0
	if once("sixes", gone_at + 0.32):
		n.bury(true)


## O 6 riscado, com a altura 1 e o y para cima: a cauda de cima até a barriga fechar.
static func six(u: float) -> Vector2:
	if u < 0.45:
		var v := u / 0.45
		var a := Vector2(0.24, 0.52)
		var b := Vector2(-0.26, 0.24)
		var c := Vector2(-0.26, -0.22)
		return a.lerp(b, v).lerp(b.lerp(c, v), v)
	var ang := PI + TAU * (u - 0.45) / 0.55
	return Vector2(0, -0.22) + Vector2.from_angle(ang) * 0.26


# ---------------------------------------------------------------- a fileira no meio da tela

## Uma carta da mão ou do campo é arrancada de onde está.
func seize(c: Card) -> void:
	game.keywords.forget(c)
	victims().erase(c)
	for line: Array in [game.field, game.extra]:
		var s: int = line[vic].find(c)
		if s >= 0:
			line[vic][s] = null
	if c in game.monsters:
		game.monsters[vic] = null
		if game.uses.has(c):
			game.uses[c].leave()
			game.uses.erase(c)
	c.mates.clear()
	game._held[c] = self
	var here := c.global_transform
	c.pick_up()
	if c.get_parent() != game:
		c.reparent(game)
	if c.concealed and here.basis.z.normalized().dot(rig.goal.basis.z) > 0.3 and vic == 1:
		here.basis = here.basis * Basis(Vector3.UP, PI)  # estava de costas para quem vê: vira no caminho
	c.conceal(false)
	c.global_transform = here
	c.param("rim", 0.4)
	froms[c] = here
	c.tween_param("flash", 0.7, 0.0, 0.18)
	game._sync()


func pull_old() -> void:
	for i in old.size():
		var c := old[i]
		if dead.has(c) or t < starts[c]:
			continue
		if not froms.has(c):
			seize(c)
			fx.sfx("besta-leva%d" % (froms.size() % 3), 1.0, 0.0)
		c.front = ABOVE - 4.0 + 0.05 * i
		var a := piece_at("A", t - starts[c])
		var before := c.global_position
		leap(c, froms[c], old_pose(i), a[2], 90.0 * sin(PI * clampf(a[2], 0.0, 1.0)), a[5])
		if a[2] > 0.05 and a[2] < 0.95:
			streaks(before, c.global_position, 60.0, 4, 9.0, 0.7 * sin(PI * a[2]), 50 + i, ABOVE - 5.0)


## A carta deixa de existir na tela e fica para o Cemitério.
func kill(c: Card) -> void:
	dead[c] = true
	c.visible = false
	for p in ["glow", "bend", "sunk"]:
		c.param(p, 0.0)
	c.param("cuts", [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
	_to_lay.append(c)


## As destruídas aparecem no Cemitério, uma atrás da outra.
func pay(from: float, gap := 0.035) -> void:
	var i := 0
	while i < _to_lay.size():
		var c := _to_lay[i]
		if t < from + gap * _laid:
			return
		_to_lay.remove_at(i)
		_laid += 1
		lay(c, true)
		land(-5.0)

var _laid := 0


# ---------------------------------------------------------------- pedaços

## Corta a carta em dois ou mais pedaços com o desenho dela. "normals" é o ângulo do corte; "bands" são as faixas, de fora a fora.
func slice(c: Card, turn: float, bands: Array, push: Vector2, power := 1.0) -> void:
	var nrm := Vector2(sin(turn), cos(turn))  # nas medidas da carta o y sobe
	for i in bands.size() - 1:
		var bit := Card.new().setup(maxi(c.rank, 0) if c.rank <= 12 else 1, 0, vic)
		game.add_child(bit)
		bit._face = c._face
		bit.copied = c.copied
		bit.conceal(false)
		bit.param("ink", c._mats[0].get_shader_parameter("ink"))
		bit.front = c.front
		bit.param("cuts", [Vector4(nrm.x, nrm.y, bands[i], 1.0), Vector4(-nrm.x, -nrm.y, -bands[i + 1], 1.0), Vector4.ZERO, Vector4.ZERO])
		bit.tween_param("flash", 0.8, 0.0, 0.20)
		_bits.append(bit)
		var mid := (clampf(bands[i], -0.6, 0.6) + clampf(bands[i + 1], -0.6, 0.6)) * 0.5
		_halves.append({"c": bit, "xf": c.global_transform, "off": Vector3(nrm.x, nrm.y, 0) * mid, "way": Vector2(nrm.x, -nrm.y) * signf(mid + 0.0001) * minf(absf(mid) * 2.5, 1.0) + push, "t0": t, "power": power, "spin": signf(mid + 0.0001) * (0.7 + 0.3 * float(i % 2))})
	kill(c)


# ---------------------------------------------------------------- as sete novas

## Saem do baralho para a fileira. As dele chegam de costas.
func deal_new(when: float) -> void:
	if once("compra", when):
		var row := victims()
		var had := row.size()
		if vic == 0:
			game._fill(fresh_data, true)
		else:
			game._foe_draws(fresh_data.size())
		news.assign(row.slice(had))
		row.resize(had)
		var top := Transform3D(Basis(Card.lying(false)).scaled(Vector3.ONE * Arena.PILE), Arena.DECK + Vector3.UP * game.tabletop.deck_top())
		for j in news.size():
			var c := news[j]
			if c.get_parent() != game:
				c.reparent(game)
			if vic == 1 and over_six.has(j):
				c.id = fresh_data[j].id
				c.become(fresh_data[j].label())
				c.conceal(true)
			game._held[c] = self
			c.visible = false
			c.global_transform = top
			froms[c] = top
			starts[c] = when + 0.045 * j
	for j in news.size():
		var c := news[j]
		if dead.has(c) or t < starts[c] or _done.has("casa%d" % j):
			continue
		if not c.visible:
			c.visible = true
			fx.sfx("besta-leva%d" % (j % 3), 1.0, -2.0)
		c.front = ABOVE - 4.0 + 0.05 * j
		var d := piece_at("D", t - starts[c])
		leap(c, froms[c], new_pose(j), d[2], 150.0 * sin(PI * clampf(d[2], 0.0, 1.0)), d[5])


## As que passam de 6 acendem; as dele se viram para a frente, porque o descarte é público.
func mark_over(when: float) -> void:
	if once("marca", when):
		rig.shake(0.02, 0.12)
	if not _done.has("marca"):
		return
	for j: int in over_six:
		var c := news[j]
		if dead.has(c):
			continue
		var f := ramp(when, when + 0.24)
		if vic == 1:
			if once("vira%d" % j, when + 0.0):
				c.conceal(false)
			c.global_transform = c.global_transform * Transform3D(Basis(Vector3.UP, PI * (1.0 - f)), Vector3.ZERO)
		c.param("glow", 0.85 * f)


## As que sobraram vão para a mão.
func go_hand(when: float) -> void:
	var k := 0
	for j in news.size():
		var c := news[j]
		if over_six.has(j):
			continue
		var start := when + 0.035 * k
		k += 1
		if t < start or _done.has("mao%d" % j):
			continue
		if once("casa%d" % j, start):
			froms[c] = c.global_transform
			for other in news:  # o leque já abre no tamanho final
				if not over_six.has(news.find(other)) and not victims().has(other):
					victims().append(other)
		var h := piece_at("H", t - start)
		leap(c, froms[c], spot_in_hand(c), h[2], 70.0 * sin(PI * clampf(h[2], 0.0, 1.0)), h[5])
		if once("mao%d" % j, start + 0.42):
			c.global_transform = spot_in_hand(c)
			if vic == 0:
				c.reparent(game.holder)
				c.front = game.HAND_FRONT
			else:
				c.front = 0.0
			game._held.erase(c)
			land(0.0)
			game._sync()


func spot_in_hand(c: Card) -> Transform3D:
	var i := maxi(victims().find(c), 0)
	if vic == 1:
		return game._foe_xf(i, victims().size())
	return rig.goal * game._hand_xf(i).scaled_local(Vector3.ONE * game.HAND_SCALE)


func plan() -> String:
	return "serra"


func act() -> void:
	if once("horas", 0.0):
		for i in old.size():
			starts[old[i]] = 1.04 + 0.03 * (i if side == 1 else old.size() - 1 - i)
	sixes(0.42)
	place()
	shadow()
	groove(0)
	groove(1)
	loose()
	pull_old()
	deal_new(2.62)
	mark_over(3.24)
	for c: Card in old + news:
		if froms.has(c) and not dead.has(c) and not _done.has("mao%d" % news.find(c)):
			c.front = F
	hack()
	go_hand(4.16)
	fly_bits()
	trail()
	saw()
	pay(2.50)
	if once("cala", 1.02):
		n.hush()


# ---------------------------------------------------------------- o espaço

## Para onde a fila vai, de perto para o fundo, e o lado dela.
func along() -> Vector3:
	return (FAR - NEAR).normalized()


func aside() -> Vector3:
	return Vector3.UP.cross(along()) * -1.0


## O traço com a largura em metros: engrossa de verdade quando chega perto.
func tape(line: PackedVector3Array, w: float, col: Color, front := F, left := 1.0) -> void:
	var fat := PackedFloat32Array()
	_trace(line)
	for deep in _deep_of:
		fat.append(maxf(w / wide(1.0, maxf(deep, 0.3)), 1.6))
	brush(line, fat, col, front, left)


func inked(line: PackedVector3Array, w: float, hot := 0.6, front := F, left := 1.0) -> void:
	tape(line, w * 1.8, hollow(0.92), front, left)
	tape(line, w, ink(0.10), front, left)
	tape(line, w * 0.42, ink(lerpf(0.2, 1.0, hot)), front, left)


## O 6 riscado num plano do mundo. "c" é o meio dele.
func glyph(c: Vector3, right: Vector3, up: Vector3, size: float, w: float, hot := 0.6, front := F) -> void:
	var line := PackedVector3Array()
	for k in 65:
		var p := six(k / 64.0)
		line.append(c + (right * p.x + up * p.y) * size)
	inked(line, w, hot, front)


## As paradas da serra. De 1 a 2 ela corta a fila; de 4 a 5, corta na volta.
func stops() -> Array[Vector3]:
	var up := Vector3.UP * (R * cos(deg_to_rad(35.0)) - 0.06)
	var near := NEAR - along() * 1.75 + up
	var far := FAR + along() * 1.80 + up
	var gone := rig.goal * Vector3(-2.75, -0.80, -1.15)  # já ao lado da câmera
	if side == 0:
		return [HOME, near, far, far + along() * 0.5, far, near, gone]
	return [HOME, far, near, gone, near, far, far + along() * 2.2]


## Quanto ela já saiu da fila para cima da câmera.
func leaping() -> float:
	var z := piece("S")[2]
	if side == 0:
		return clampf(z - 5.0, 0.0, 1.0)
	return clampf(z - 2.0, 0.0, 1.0) if t < 2.74 else 0.0


func path(z: float) -> Vector3:
	var s := stops()
	if z <= 0.0:
		return s[0] + (s[0] - s[1]) * -z
	if side == 1 and t > 2.74:  # espera ao lado da câmera, fora da tela
		z = maxf(z, 3.0)
	var i := mini(int(z), s.size() - 2)
	var u := z - i
	if i == 0:
		return s[0].cubic_interpolate(s[1], s[0], s[2], u)
	if leaping() > 0.0:  # sai da mesa numa curva que passa na frente da câmera
		var bend := rig.goal * Vector3(0.15, -0.30, -1.75)
		return s[i].lerp(bend, u).lerp(bend.lerp(s[i + 1], u), u)
	return s[i].lerp(s[i + 1], u)


func place() -> void:
	var p := piece("P")
	_was = _c
	_c = path(piece("S")[2])
	var lean := deg_to_rad(p[5])
	var z := aside() * cos(lean) + Vector3.UP * sin(lean)
	var x := along() if along().dot(rig.goal.basis.x) > 0.0 else -along()
	var run := Basis(x, z.cross(x), z).orthonormalized().get_rotation_quaternion()
	var flat := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP).get_rotation_quaternion()
	var b := Basis(flat.slerp(run, clampf(p[2], -0.2, 1.1)).slerp(rig.goal.basis.get_rotation_quaternion(), smoothstep(0.0, 0.7, leaping())))
	_x = b.x
	_y = b.y
	_z = b.z


func size() -> float:
	var s := piece("S")
	return R * s[3] * (1.0 - smoothstep(5.2, 6.0, s[2]) if side == 1 else 1.0)


func rim(a: float, r: float, h := 0.0) -> Vector3:
	return _c + (_x * cos(a) + _y * sin(a)) * r + _z * h


# ---------------------------------------------------------------- os 6 soltos

func loose() -> void:
	for i in 3:
		var start := 0.10 + 0.06 * i
		var l := piece_at("L", t - start)
		if t < start or t >= BORN:
			continue
		var seat := n._to_slot[i]
		if once("solta%d" % i, start):
			rig.shake(0.02, 0.08)
			motes(seat.origin, 6, 90.0, Vector3.UP, ABOVE)
		var a := TAU * i / 3.0
		var flat := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
		var out := flat * Vector3(sin(a), cos(a), 0)
		var home := HOME + out * R * 0.50
		var k := clampf(l[2], 0.0, 1.0)
		var at := seat.origin.lerp(home, l[2]) + Vector3.UP * (0.25 + 1.5 * sin(PI * k)) * (1.0 - k * k)
		var q := seat.basis.get_rotation_quaternion().slerp((flat * Basis(Vector3.BACK, -a)).get_rotation_quaternion(), k)
		var b := Basis(q) * Basis(Vector3.BACK, deg_to_rad(l[5]) * (1.0 if k < 1.0 else 0.0))
		glyph(at, b.x, b.y, lerpf(0.95, R * 0.88, k) * l[3], 0.17 * minf(l[3], 1.0))
	if once("junta", BORN):
		rig.shake(0.05, 0.18)
		motes(HOME, 10, 240.0, Vector3.UP, F)


# ---------------------------------------------------------------- a serra

func saw() -> void:
	var s := piece("S")
	var r := size()
	if t < BORN or r < 0.05 or s[2] >= 5.99 or side == 1 and t > 2.70 and s[2] < 3.02:
		return
	var spin := -deg_to_rad(s[5])
	var h := THICK * s[3]
	var teeth := clampf(s[1], 0.0, 1.0)
	var count := 16
	var back := PackedVector3Array()
	var face := PackedVector3Array()
	for i in count:
		var a := spin * 0.61 + TAU * i / count
		for v: Array in [[0.0, 1.0], [0.86, lerpf(1.0, 1.25, teeth)]]:
			back.append(rim(a + TAU / count * v[0], r * v[1], -h))
			face.append(rim(a + TAU / count * v[0], r * v[1], h))
	var close := 99.0
	var inv := rig.inv
	for p in face + back:
		close = minf(close, -(inv * p).z)
	if close < 0.55:  # já passou da câmera
		return
	var f := clampf(close - 1.15, 0.0, F)  # a sua mão fica sempre por cima dela
	fill(back, hollow(1.0), f)
	inked(shut(back), 0.035, 0.0, f)
	for i in back.size():  # a parede entre as duas faces
		quad(back[i], back[(i + 1) % back.size()], face[(i + 1) % face.size()], face[i], hollow(1.0), f)
	for i in range(1, back.size(), 2):
		tape(PackedVector3Array([back[i], face[i]]), 0.030, ink(0.0, 0.9), f)
	fill(face, hollow(1.0), f)
	inked(shut(face), 0.060, 0.55, f)
	var ring := PackedVector3Array()
	for i in 73:
		ring.append(rim(TAU * i / 72.0, r * 0.93, h))
	tape(ring, 0.022, ink(0.0, 0.7 * teeth), f)
	for i in 5:  # riscos do giro
		var a := spin * 1.3 + TAU * i / 5.0
		var line := PackedVector3Array()
		for k in 17:
			line.append(rim(a + k * 0.0375, r * (0.84 - 0.05 * (i % 2)), h))
		tape(line, 0.045, ink(0.35, 0.8 * teeth), f)
	for i in 3:
		var a := TAU * i / 3.0 + spin
		var out := _x * sin(a) + _y * cos(a)
		var right := _x * cos(a) - _y * sin(a)
		glyph(_c + _z * h + out * r * 0.55, right, out, r * 0.80, 0.16 * s[3], 0.75, f)


func shut(line: PackedVector3Array) -> PackedVector3Array:
	var l := line.duplicate()
	l.append(line[0])
	l.append(line[1])
	return l


## Os riscos que ela deixa no ar, no sentido em que corre.
func trail() -> void:
	var v := _c - _was
	if side == 1 and t > 2.70 and piece("S")[2] < 3.02:
		return
	if t < 1.2 or v.length() < 0.07 or leaping() > 0.0:
		return
	var rng := dice(31)
	var way := v.normalized()
	for i in 8:
		var k := lerpf(-1.0, 1.0, (i + 0.5) / 8.0) + rng.randf_range(-0.08, 0.08)
		var a := _c + _y * k * R * 1.05 - way * sqrt(maxf(0.0, 1.0 - k * k)) * R
		var line := PackedVector3Array()
		for j in 7:
			line.append(a - way * minf(v.length() * 9.0, 2.8) * rng.randf_range(0.9, 1.0) * j / 6.0)
		if depth(line[0]) > 0.8 and depth(line[6]) > 0.8:
			tape(line, 0.035 * rng.randf_range(0.6, 1.2), ink(rng.randf_range(0.1, 0.5), 0.75))


## A sombra dela na mesa: é o que diz a que altura e a que distância ela está.
func shadow() -> void:
	var s := piece("S")
	if t < BORN - 0.2 or s[2] > 5.5 or absf(_c.x) > 3.6:
		return
	var up := clampf(piece("P")[2], 0.0, 1.0)
	var poly := PackedVector3Array()
	var r := R * maxf(s[3], 0.5) * ramp(BORN - 0.2, BORN)
	for i in 24:
		var a := TAU * i / 24.0
		poly.append(Vector3(_c.x, 0.05, _c.z) + along() * cos(a) * r + aside() * (sin(a) * r * lerpf(1.0, 0.62, up)))
		if depth(poly[-1]) < 0.8:
			return
	fill(poly, hollow(0.55), 0.2)


## O sulco que ela abre na mesa: largo perto, fino no fundo.
func groove(pass_: int) -> void:
	var z := piece("S")[2]
	var from := 1.0 + 3.0 * pass_
	var left := 1.0 - ramp(4.45, 4.95)
	if z <= from or t < 1.7:
		return
	var drawn := clampf(z - from, 0.0, 1.0)
	var s := stops()
	var foot := aside() * (R * sin(deg_to_rad(35.0)) - 0.05 + 0.20 * pass_)
	var a := s[int(from)] + foot
	var b := s[int(from) + 1] + foot
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + pass_
	var one := PackedVector3Array()
	var two := PackedVector3Array()
	var last := int(40.0 * drawn)
	for i in last + 1:
		var u := i / 40.0
		var p := a.lerp(b, u)
		p.y = 0.06
		if absf(p.x) > Arena.HALF.x - 0.05 or absf(p.z) > Arena.HALF.y - 0.05:  # o sulco é da mesa: acaba na beirada
			continue
		var w := 0.10 * pow(sin(PI * clampf(u, 0.02, 0.98)), 0.5) * minf(1.0, (last - i + 0.4) / 3.0)
		one.append(p + aside() * w * rng.randf_range(0.6, 1.25))
		two.append(p - aside() * w * rng.randf_range(0.6, 1.25))
	var hot := 1.0 - ramp([1.9, 3.7][pass_], [2.7, 4.4][pass_])
	if one.size() < 3:
		return
	for i in one.size() - 1:
		fill(PackedVector3Array([one[i], one[i + 1], two[i + 1], two[i]]), hollow(minf(1.0, left * 1.6)), 0.3)
	tape(one, 0.045, ink(0.8 * hot), 0.3, left)
	tape(two, 0.045, ink(0.8 * hot), 0.3, left)


# ---------------------------------------------------------------- a fila

## Uma carta em pé na mesa, no lugar "i" da fila; "off" a tira do caminho.
func lane_xf(i: int, count: int, off := 0.0, tip := 0.0) -> Transform3D:
	var u := float(i) / maxf(count - 1, 1)
	var b := Basis(Vector3.UP, deg_to_rad(-10.0)) * Basis(Vector3.RIGHT, deg_to_rad(-24.0)) * Basis(Vector3.BACK, tip)
	var at := NEAR.lerp(FAR, u) + aside() * off
	at.y = 0.06 + 0.715 * TALL * cos(deg_to_rad(24.0))
	return Transform3D(b.scaled_local(Vector3.ONE * TALL), at)


func old_pose(i: int) -> Transform3D:
	return lane_xf(i, old.size())


## As até 6 abrem alas: uma para cada lado, e a serra passa no meio.
func new_pose(j: int) -> Transform3D:
	if over_six.has(j):
		var xf := lane_xf(j, news.size())
		if _done.has("marca"):
			xf.origin += rig.goal.basis.x * sin(t * 88.0 + j) * 0.03
		return xf
	var k := 0
	for i in j:
		k += 0 if over_six.has(i) else 1
	var way := 1.0 if k % 2 == 0 else -1.0
	var go := ramp(3.30 + 0.02 * k, 3.48 + 0.02 * k)
	var over := sin(PI * go) * 0.10
	return lane_xf(j, news.size(), way * (1.32 if way > 0.0 else 1.12) * (go + over), -way * 0.12 * go)


## A lâmina chega em cada carta e a parte no ângulo em que está inclinada.
func hack() -> void:
	var z := piece("S")[2]
	var first := z > 1.0 and z < 2.6 and t > 1.7
	var again := z > 4.0 and z < 5.5
	if not first and not again:
		return
	var way := (_c - _was).normalized()
	var row: Array[Card] = old if first else news
	for i in row.size():
		var c := row[i]
		if dead.has(c) or not froms.has(c) or again and not over_six.has(i):
			continue
		if (c.global_position - _c).dot(way) < R * 0.45:
			split(c, way)


func split(c: Card, way: Vector3) -> void:
	var xf := c.global_transform
	var v3 := xf.basis.orthonormalized().inverse() * _z
	var v := Vector2(v3.x, v3.y)
	var d := clampf((_c - xf.origin).dot(_z) / (TALL * v.length()), -0.26, 0.26)
	v = v.normalized()
	var had := _halves.size()
	slice(c, atan2(v.x, v.y), [-9.0, d, 9.0], Vector2.ZERO)
	for k in range(had, _halves.size()):
		_halves[k].out = aside() * (-1.0 if k == had else 1.0)
		_halves[k].fwd = way
	motes(xf.origin, 6, 150.0, way, F + 0.5)
	fx.sfx("besta-fatia%d" % (dead.size() % 4), 1.0, 0.0)
	rig.shake(0.03, 0.10)


## As metades tombam cada uma para o seu lado e caem deitadas na mesa.
func fly_bits() -> void:
	for h: Dictionary in _halves:
		var c: Card = h.c
		if not is_instance_valid(c) or not c.visible:
			continue
		var age: float = t - h.t0
		var v := piece_at("X", age)
		var xf: Transform3D = h.xf
		var mid := xf * (h.off as Vector3)
		var fall := clampf(v[5], 0.0, 1.0)
		var at := mid + (h.out as Vector3) * v[0] * 0.85 + (h.fwd as Vector3) * v[0] * 0.45
		at.y = lerpf(mid.y - 0.5 * minf(v[1], 0.0), 0.09, clampf(v[1], 0.0, 1.0))
		var b := Basis(Vector3.UP.cross(h.out).normalized(), deg_to_rad(80.0) * fall) * xf.basis
		c.front = F
		c.global_transform = Transform3D(b, at) * Transform3D(Basis.IDENTITY, -(h.off as Vector3))
		c.param("burn", smoothstep(0.42, 0.78, age))
		c.visible = age < 0.78
