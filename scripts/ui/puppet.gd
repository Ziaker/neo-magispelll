class_name Puppet
extends Illusion
## Ilusão Arcana, Marionete, o efeito de base: o Coringa sobe com uma cruzeta na mão e desce fios nas duas cartas. Elas saltam da mesa e
## ficam penduradas; a que recebe imita cada movimento da outra. Rodopiam juntas, os fios se torcem, e param iguais. Os fios
## arrebentam e elas caem nos slots.

const WIDE := 262.0
const LOW := 940.0                    ## altura do meio das cartas penduradas
const BAR := 226.0                     ## meia cruzeta
const TURN_AT := 1.25                  ## em que volta a face muda: a carta está de perfil


var room := 0.0                        ## na tela de efeitos, quanto descer para não ficar atrás dos botões


func plan() -> String:
	return "marionete"


func top() -> Vector2:
	return Vector2(540, 262.0 + room)  # acima do rosto do oponente, sem o tapar


func act() -> void:
	var j := piece("J")
	var q := piece("Q")
	var a := piece("A")
	var b := piece("B")
	var hub := top() + Vector2(0, 142.0 - 60.0 * j[1])
	var ends := [_end(hub, q[5], -_hand), _end(hub, q[5], _hand)]
	_monster(j)
	_card(source, _s0, a, piece("C")[2], ends[0], 0.56, 2.86)
	_card(target, _t0, b, piece("D")[2], ends[1], 0.56, 2.92)
	if t < 2.70:
		_bar(hub, q)
	_threads(source, _s0, a, ends[0])
	_threads(target, _t0, b, ends[1])
	_beats(b)
	on_back(piece("N")[3])


func _end(hub: Vector2, tilt: float, way: float) -> Vector2:
	return hub + Vector2(BAR * way, 0).rotated(deg_to_rad(tilt))


## Ele voa para o alto, manda nos fios e no fim bate de volta na Zona Monstro.
func _monster(j: PackedFloat32Array) -> void:
	var up := stage(top() + Vector2(0, -60.0 * j[1]), 168.0, -j[5])
	if t < 2.62:
		var from: Transform3D = rig.goal * game._bow(_joker, _joker, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0)
		monster.front = ABOVE - 1.0
		monster.param("glow", 0.35)
		leap(monster, from, up, j[2], 70.0 * sin(PI * clampf(j[2], 0.0, 1.0)), 0.0)
	else:
		if once("solta_coringa", 2.62):
			_joker = game._seen(rig.goal.affine_inverse() * monster.global_transform)
		dock(_joker, piece("V")[2], 2.96)


## Pendurada: o meio dela balança em volta da ponta da cruzeta. x = voltas, y = salto, r = balanço, z = subida.
func _hung(p: PackedFloat32Array, end: Vector2) -> Transform3D:
	var long := LOW - 142.0 - 262.0 - 0.3 * room
	var swing := deg_to_rad(p[5])
	var at := end + Vector2(0, long).rotated(-swing) - Vector2(0, 90.0 * p[1])
	return stage(at, WIDE * p[3], p[5]) * Transform3D(Basis(Vector3.UP, TAU * p[0]), Vector3.ZERO)


func _card(c: Card, home: Transform3D, p: PackedFloat32Array, fall: float, end: Vector2, start: float, land: float) -> void:
	lands(c, home, land)
	if t < start or t >= land:
		return
	if once("puxa%d" % c.get_instance_id(), start):
		fx.sfx("card-flip", 0.9 if c == source else 1.05, -3.0)
		motes(home.origin, 7, 100.0, Vector3.UP, ABOVE)
	c.front = ABOVE - (2.0 if c == source else 1.9)
	c.param("glow", 0.35 * clampf(p[2], 0.0, 1.0))
	var hang := _hung(p, end)
	if fall > 0.0:
		leap(c, hang, home, fall, 0.0, (-18.0 if c == source else 18.0) * sin(PI * clampf(fall, 0.0, 1.0)))
		c.front = 8.0 if fall > 0.6 else c.front
		return
	if p[2] >= 1.0 or t > 1.0:
		c.global_transform = hang
	else:
		leap(c, home, hang, p[2], 0.0, 0.0)


func _corner(c: Card, way: float) -> Vector2:
	return px(c.global_transform * Vector3(0.42 * way, 0.68, 0))


## A cruzeta: uma ripa de giz, pendurada nos dois cantos do Coringa.
func _bar(hub: Vector2, q: PackedFloat32Array) -> void:
	if q[3] < 0.03:
		return
	var deep := depth(stage(hub, 100).origin) - 0.05
	var tilt := deg_to_rad(q[5])
	for way: float in [-1.0, 1.0]:
		var hook := px(monster.global_transform * Vector3(0.36 * way, -0.70, 0))
		_thread(PackedVector3Array([spot(hook, deep), spot(hub + Vector2(96.0 * way * q[3], 0).rotated(tilt), deep)]), 0.4)
	var line := PackedVector3Array()
	for i in 13:
		line.append(spot(hub + Vector2((BAR + 18.0) * q[3] * (i / 6.0 - 1.0), 0).rotated(tilt), deep))
	ribbon(line, 27.0, hollow(1.0), ABOVE - 1.05)
	ribbon(line, 17.0, ink(0.1), ABOVE - 1.05)
	for way: float in [-1.0, 0.0, 1.0]:  # os nos
		var mid := hub + Vector2(BAR * q[3] * way, 0).rotated(tilt)
		ribbon(PackedVector3Array([spot(mid + Vector2(0, -13).rotated(tilt), deep), spot(mid + Vector2(0, 13).rotated(tilt), deep)]), 9.0, ink(0.75), ABOVE - 1.0)


## O fio desce da ponta da cruzeta, se abre em dois acima da carta e prende os cantos. Rodopiando, os dois se torcem.
func _threads(c: Card, home: Transform3D, p: PackedFloat32Array, end: Vector2) -> void:
	var f := piece("F")
	if f[0] <= 0.02 or t >= 2.86:
		return
	var deep := depth(stage(end, 100).origin) - 0.02
	var white := 0.55
	if t < 0.56:  # caindo, solto, até a carta deitada
		var to := px(home.origin)
		var line := PackedVector3Array()
		for i in 25:
			var u := i / 24.0 * f[0]
			var loose := sin(u * 11.0 - t * 26.0) * 34.0 * u * (1.0 - f[0] * 0.75)
			line.append(spot(end.lerp(to, u) + Vector2(loose, 0), lerpf(deep, depth(home.origin), u)))
		_thread(line, white)
		return
	if f[1] > 0.0:  # arrebentado: a ponta chicoteia de volta para cima
		if f[1] < 1.0:
			var line := PackedVector3Array()
			for i in 17:
				var u := i / 16.0
				line.append(spot(end + Vector2(sin(u * 9.0 + t * 40.0) * 46.0 * u, lerpf(210.0, -40.0, f[1]) * u), deep))
			_thread(line, white, 1.0 - f[1] * 0.6)
		return
	var l := _corner(c, -1.0)
	var r := _corner(c, 1.0)
	var mid := (l + r) * 0.5
	var knot := mid + (end - mid).normalized() * minf(74.0, end.distance_to(mid) * 0.5)
	var turns := absf(p[0] - roundf(p[0])) if t < 1.5 else maxf(0.0, sin(PI * clampf((t - 1.52) / 0.86, 0.0, 1.0)))
	for way: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		for i in 25:
			var u := i / 24.0
			line.append(spot(end.lerp(knot, u) + Vector2(way * sin(u * PI * (1.0 + 5.0 * turns)) * 11.0 * turns, 0), deep))
		if way < 0.0 or turns > 0.05:
			_thread(line, white)
		_thread(PackedVector3Array([spot(knot, deep), spot(l if way < 0.0 else r, deep)]), white)


func _thread(line: PackedVector3Array, white: float, left := 1.0) -> void:
	ribbon(line, 9.0, hollow(0.9), ABOVE - 1.1, false, false, left)
	ribbon(line, 4.2, ink(white), ABOVE - 1.1, false, false, left)


func _beats(b: PackedFloat32Array) -> void:
	if once("fios", 0.28):
		fx.sfx("card-flip", 1.5, -8.0)
	if once("prende", 0.52):
		fx.sfx("card-play", 1.5, -8.0)
		for h: Transform3D in [_s0, _t0]:
			motes(h.origin, 5, 80.0, Vector3.UP, ABOVE)
	for h: Transform3D in [_s0, _t0]:
		spikes(h.origin, 120.0, t - 0.52, 9, 4)
	if once("aceno", 1.12):
		fx.sfx("card-flip", 1.2, -9.0)
	if once("imita", 1.32):
		fx.sfx("card-flip", 1.0, -8.0)
	if once("gira", 1.56):
		fx.sfx("card-flip", 0.7, -3.0)
	if b[0] >= TURN_AT and once("muda", 0.0):
		imprint(target)
	var whirl := ramp(1.58, 1.76) * (1.0 - ramp(2.12, 2.34))
	if whirl > 0.02:  # o ar em volta das duas
		for c: Card in [source, target]:
			var mid := px(c.global_position)
			var deep := depth(c.global_position) - 0.1
			for i in 4:
				var from := t * 15.0 + i * 1.9
				ribbon(arc(mid + Vector2(0, -135.0 + 92.0 * i), Vector2(182.0 - 12.0 * absf(i - 1.5), 26.0), from, from + 1.9, deep), 8.0 * whirl, ink(0.35), ABOVE - 1.6, false, true)
	if once("para", 2.36):
		target.tween_param("flash", 0.8, 0.0, 0.22)
		fx.sfx("card-play", 0.7, -2.0)
		rig.shake(0.03, 0.10)
		motes(target.global_position, 12, 190.0, rig.goal.basis.y, ABOVE)
	target.param("pale", 0.0 if target.concealed else ramp(2.34, 2.40) * (1.0 - ramp(2.62, 2.80)))
	spikes(target.global_position, 250.0, t - 2.36, 13, 5)
	if once("arrebenta", 2.70):
		fx.sfx("card-shatter", 1.5, -5.0)
		for way: float in [-1.0, 1.0]:
			motes(spot(_end(top() + Vector2(0, 142), 0.0, way), depth(stage(top(), 100).origin)), 5, 90.0, -rig.goal.basis.y, ABOVE)
