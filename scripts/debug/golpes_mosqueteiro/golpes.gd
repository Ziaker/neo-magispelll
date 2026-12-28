extends Strikes
## PROTOTIPO, fora da partida: tres ideias para o golpe do Mosqueteiro. O movimento vem do Blender (golpes_mosqueteiro.py) e o
## giz e daqui. O instante 0 e o clarao do mosquete dele; do seu lado, o tiro sai de baixo da tela.
##   chumbo    uma bala enorme se achata no alvo, escorre e cai
##   corrente  duas balas presas por uma corrente dao a volta no alvo, apertam e a corrente arrebenta
##   picote    a carga fura o contorno de uma carta em volta do alvo, e ela tomba na mesa

const IDEAS: JSON = preload("res://scripts/debug/golpes_mosqueteiro/golpes.json")
const NAMED := {"chumbo": "Chumbo", "corrente": "Corrente", "picote": "Picote"}
const BEATS := {"chumbo": [[[0.70, "card-play", 0.7, -6.0]], [[0.72, "card-play", 0.7, -5.0], [0.94, "card-play", 0.95, -10.0]]],
		"corrente": [[[0.44, "combat-tie", 1.7, -4.0], [0.64, "card-shatter", 1.5, -8.0]], [[0.44, "combat-tie", 1.7, -4.0], [0.64, "card-shatter", 1.5, -8.0]]],
		"picote": [[[0.28, "card-flip", 0.8, -4.0], [0.60, "card-play", 0.6, -2.0]], [[0.28, "card-flip", 0.8, -4.0], [0.60, "card-play", 0.7, -3.0]]]}  ## os outros sons, por lado de quem apanha
const COLS := 4                        ## furos do picote em cada lado da carta
const ROWS := 6
const TALL := 1.4                      ## altura da carta, em larguras
const BITE := 0.036

var fx: Node                           ## para os sons
var arena: Arena                       ## e a onda da mesa
var _beats := []
var _holes := PackedVector2Array()     ## os furos, no plano da carta: x de -0,5 a 0,5 e y para baixo
var _paper := PackedVector2Array()     ## o contorno picotado
var _paper_idx := PackedInt32Array()
var _inks := []                        ## o que ha na carta: linha e grossura


func play(_version: int, side: int, last: bool, which := "chumbo") -> void:
	super(0, side, last, "garra")  # so prepara: o desenho daqui entra antes do primeiro quadro
	strike = which
	_plan = IDEAS.data[which]
	_beats = BEATS[which][side].duplicate()
	if which == "picote":
		_cut_paper()
	fx.sfx("combat-tie", 1.25, -3.0)
	fx.sfx("card-shatter", 1.9, -13.0)
	await done


func _process(delta: float) -> void:
	super(delta)
	while running and not _beats.is_empty() and _t >= _beats[0][0]:
		var beat: Array = _beats.pop_front()
		fx.sfx(beat[1], beat[2], beat[3])
		if strike == "picote" and beat[1] == "card-play":
			arena.wave(_flat().origin, 0.05)


## Da boca do mosquete dele, ou de baixo da sua tela.
func _origin() -> Vector2:
	return _face().get_center() + Vector2(0, _face().size.y * 0.24) if _side == 0 else Vector2(size.x * 0.5, size.y * 0.76)


func _muzzle() -> void:
	if _side == 1 and _t < 0.09:
		_star(_origin(), 170.0, _ink(0.6), 1.0 - _t / 0.09)


# ---------------------------------------------------------------------- chumbo

func _draw_chumbo() -> void:
	_muzzle()
	var u := _unit()
	var age := _since_hit()
	var form := _at("P2", _t)
	var flat: float = form[1] / u
	var stays := clampf(form[2] / u, 0.0, 1.0)
	var b := _at("A" if _side == 0 else "P1", _t)
	var at := _spot()
	if age < 0.0:  # o rastro reto do tiro
		var old := _at("A", maxf(_t - 0.035, 0.0))
		_blade(old[0].lerp(_origin(), 0.5), b[0], 0.0, maxf(b[1] * 0.5, 8.0), 0.0, 1.0, _ink(0.0, 0.4))
	elif stays > 0.02:  # o amassado que ela deixa: o anel partido, os vincos e o que escorreu
		for i in 10:
			var a := TAU * i / 10.0 + 0.13
			_ribbon(_oval(at, u * 1.05, u * 0.98, 0.0, 0.012, a, a + 0.42 * lerpf(0.4, 1.0, stays)), u * 0.032 * stays, _ink(0.15, stays), false, true)
			var way := Vector2.from_angle(a - 0.12)
			var far := 1.36 if i % 2 == 0 else 1.22
			_blade(at + way * u * 1.10, at + way * u * lerpf(1.10, far, minf(age / 0.05, 1.0)), 0.0, u * 0.045 * stays, 0.0, 1.0, _ink(0.45, stays), true)
		var low: float = minf(b[0].y, at.y + u * 0.60)
		if _t > 0.42 or low > at.y + 4.0:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for i in 7:
				var x := (i - 3.0) / 3.0
				var top := at + Vector2(x * u * 0.66, -u * (0.55 * sqrt(1.0 - x * x * 0.8) - rng.randf() * 0.12))
				var end := Vector2(at.x + x * u * 0.60, low + u * rng.randf_range(0.0, 0.25))
				var line := PackedVector2Array()
				for j in 9:
					line.append(top.lerp(end, j / 8.0) + Vector2(rng.randf_range(-0.012, 0.012) * u, 0))
				_ribbon(line, u * rng.randf_range(0.018, 0.042) * stays, _ink(0.0, 0.85 * stays), false, true)
	if _side == 1:  # onde ela quica na mesa
		for k in 2:
			var since: float = _t - [0.72, 0.94][k]
			if since > 0.0 and since < 0.4:
				var spot: Vector2 = _at("P1", [0.72, 0.94][k])[0] + Vector2(0, u * 0.42)
				var left: float = 1.0 - since / 0.4
				_ribbon(_oval(spot, u * [0.62, 0.40][k] * (1.0 + since), u * [0.15, 0.10][k] * (1.0 + since), 0.0), u * 0.035 * left, _ink(0.2, left), true)
	if age >= 0.0 and age < 0.10:
		_star(at, u * (1.35 + age * 2.0), _ink(0.7), 1.0 - age / 0.10)
	var alpha := 1.0 - smoothstep(1.02, 1.12, _t) if _side == 1 else 1.0
	if b[0].y - b[2] < size.y + 40.0:
		_ball(b[0], b[1], b[2], b[3], flat, alpha)


## O respingo da borda, torto de proposito.
func _lobe(a: float) -> float:
	return 0.085 * sin(a * 7.0 + 1.0) + 0.07 * sin(a * 4.0 + 2.2) + 0.035 * sin(a * 13.0 + 0.4) + 0.05 * sin(a * 2.0 + 0.7)


## Bala de chumbo riscada: bola quando voa, bolacha torta quando se achata.
func _ball(at: Vector2, rx: float, ry: float, turn: float, flat: float, alpha := 1.0) -> void:
	var rim := PackedVector2Array()
	var n := 96 if flat > 0.0 else 40
	for i in n:
		var a := TAU * i / n
		var lobe := _lobe(a)
		rim.append(at + Vector2(cos(a) * rx, sin(a) * ry) * (1.0 + lobe * flat))
	var r := maxf(rx, ry)
	var w := clampf(r * 0.045, 2.5, 14.0)
	_ribbon(rim, w * 2.6, Color(Kit.VOID, 0.9 * alpha), true)
	_fill(rim, Color(Kit.VOID, 0.985 * alpha))
	var axis := Vector2.from_angle(-turn)
	for i in 6:  # os paralelos giram com ela
		var k := (i - 2.5) / 3.0
		var half := sqrt(1.0 - k * k) * 0.93
		var line := PackedVector2Array()
		for j in 11:
			var s := (j / 10.0 - 0.5) * 2.0
			var p := axis * (s * half) + axis.orthogonal() * (k + 0.20 * (1.0 - s * s) * (1.0 - flat * 0.5))
			line.append(at + Vector2(p.x * rx, p.y * ry) * 0.93)
		_ribbon(line, w * 0.62, _ink(0.0, (0.75 - 0.35 * flat) * alpha), false, true)
	if flat < 0.98:  # o brilho some quando ela se achata
		_ribbon(_oval(at, rx * 0.72, ry * 0.72, 0.0, 0.01, -1.15, -0.25), w * 1.3 * (1.0 - flat), _ink(0.9, alpha), false, true)
	if flat > 0.05:  # amassada: as pregas correm da borda para dentro, e a sombra fica embaixo
		for i in 13:
			var a := TAU * i / 13.0 + 0.2
			var way := Vector2(cos(a) * rx, sin(a) * ry)
			_blade(at + way * (0.97 + _lobe(a) * flat), at + way * (0.56 if i % 3 == 0 else 0.72), 0.03, w * 1.2 * flat, 0.0, 1.0, _ink(0.2, alpha), true)
		var x := at.x - r * 0.35
		while x < at.x + r * 2.2:  # a sombra riscada, como a das cartas, do meio para baixo
			for slash in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x - r * 1.4, at.y + r * 1.4), Vector2(x + r * 1.4, at.y - r * 1.4)]), rim):
				var from: Vector2 = slash[0].lerp(slash[-1], 0.02)
				_ribbon(PackedVector2Array([from, from.lerp(slash[-1], 0.5), slash[-1].lerp(from, 0.02)]), w * 0.42 * flat, _ink(0.0, 0.6 * alpha))
			x += r * 0.105
		var again := PackedVector2Array()  # o giz passa duas vezes na borda
		for i in n:
			again.append(at + (rim[i] - at) * (0.965 + 0.022 * sin(i * 0.9 + _tick % 3)))
		_ribbon(again, w * 0.45, _ink(0.0, 0.8 * alpha * flat), true)
	_ribbon(rim, w, _ink(0.35, alpha), true)


# -------------------------------------------------------------------- corrente

func _draw_corrente() -> void:
	_muzzle()
	var u := _unit()
	var age := _since_hit()
	var wide := size.x * 0.5 + 90.0 if _side == 0 else u * 1.45
	var gap := u * (0.62 if _side == 0 else 0.56)
	var long := u * (0.165 if _side == 0 else 0.24)   # um elo
	var shot := u * (0.215 if _side == 0 else 0.30)   # uma bala
	if age < 0.0:
		var c := _at("A", _t)
		var grown: float = c[1] / u
		if grown < 0.03:  # ainda dentro do cano
			return
		var way := Vector2.from_angle(-c[3])
		var arm := wide * grown * 0.8
		for back: float in [0.030, 0.015]:  # o giro deixa dois arcos
			var from: float = -c[3] - back * 40.0
			for s: float in [-1.0, 1.0]:
				var arc := PackedVector2Array()
				for i in 7:
					arc.append(c[0] + Vector2.from_angle(from + back * 40.0 * i / 6.0) * arm * s)
				_ribbon(arc, shot * grown * 0.5, _ink(0.0, 0.30), false, true)
		_chain(PackedVector2Array([c[0] - way * arm, c[0], c[0] + way * arm]), long * minf(grown, 1.6), 1.0)
		for s: float in [-1.0, 1.0]:
			_ball(c[0] + way * arm * s, shot * grown, shot * grown, c[3], 0.0)
		return
	var turn: float = rad_to_deg(_at("P1", _t)[3])
	var tight: float = _at("P2", _t)[1] / u
	var broke: float = _at("P3", _t)[1] / u
	var shiver := _rough(u * 0.012) if tight > 0.02 and broke <= 0.0 else Vector2.ZERO
	var at := _spot() + shiver
	var body := [wide * (1.0 - (0.0 if _side == 0 else 0.20) * tight), gap * (1.0 - 0.50 * tight), u * 0.17 * (1.0 - 0.55 * tight), at]
	turn = minf(turn, 720.0 - rad_to_deg(asin(clampf(shot * 0.98 / body[0], 0.0, 1.0))))  # param encostadas
	var bands := [_loop(body, 0.0, -90.0, 90.0)]
	for s: float in [1.0, -1.0]:
		if turn > 272.0:
			bands.append(_loop(body, s, 270.0, minf(turn, 450.0)))
		if turn > 632.0:
			bands.append(_loop(body, s, 630.0, turn))
	if age < 0.10:
		_star(at, u * (1.0 + age * 2.0), _ink(0.6), 1.0 - age / 0.10)
	if broke <= 0.0:
		for band: PackedVector2Array in bands:
			_chain(band, long, 1.0, tight)
	else:  # arrebenta no meio: os elos saltam para os lados e caem, e fica a marca das voltas
		var since := _t - 0.64
		var left := 1.0 - smoothstep(0.12, 0.47, since)
		for band: PackedVector2Array in bands:
			_dashes(band, long, u * 0.045 * minf(left * 2.0, 1.0), _ink(0.0, minf(left * 1.8, 0.9)))
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for band: PackedVector2Array in bands:
			for link: Array in _steps(band, long * 0.80):
				var side := signf(link[0].x - at.x + 0.01)
				var off: Vector2 = Vector2(side * rng.randf_range(0.4, 2.2), rng.randf_range(-1.6, 0.5)) * u * since * 1.6 + Vector2(0, u * 10.0 * since * since)
				_link(link[0] + off, link[1] + rng.randf_range(-9.0, 9.0) * since, long, rng.randf() < 0.6, 1.0 - smoothstep(0.30, 0.46, since))
	var clack := _t - 0.44
	for s: float in [1.0, -1.0]:
		var ball: Vector2 = _where(body, s, turn)
		var front := cos(deg_to_rad(turn))
		if front < -0.12:  # por tras do alvo
			continue
		var alpha := 1.0
		if broke > 0.0:
			var since := _t - 0.64
			ball += Vector2(-s * u * 1.6 * since, u * (-1.2 * since + 15.0 * since * since))
			alpha = 1.0 - smoothstep(0.40, 0.47, since)
		var r := shot * lerpf(0.72, 1.0, clampf(front, 0.0, 1.0))
		_ball(ball, r, r, deg_to_rad(turn * s), 0.0, alpha)
	if clack > 0.0 and clack < 0.12:
		_star(at + Vector2(0, body[2]), u * (0.75 + clack * 2.0), _ink(0.8), 1.0 - clack / 0.12)


## Onde esta a bala de um lado (1 ou -1) nesse angulo da volta: 0 e a frente do alvo e 180 as costas. "s" 0 e a primeira volta.
func _where(body: Array, s: float, deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	var drop := 0.0 if deg < 90.0 else (deg - 90.0) / 270.0 if deg < 360.0 else maxf(0.0, (710.0 - deg) / 350.0)
	return body[3] + Vector2(sin(a) * body[0] * (s if s != 0.0 else 1.0), s * drop * body[1] + cos(a) * body[2])


func _loop(body: Array, s: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(2, int((to - from) / 9.0))
	for i in n + 1:
		out.append(_where(body, s, lerpf(from, to, float(i) / n)))
	return out


## Lugares e angulos a cada "gap" pixels de uma linha.
func _steps(line: PackedVector2Array, gap: float) -> Array:
	var out := []
	var want := gap * 0.5
	for i in line.size() - 1:
		var d := line[i].distance_to(line[i + 1])
		while want <= d and out.size() < 60:
			out.append([line[i].lerp(line[i + 1], want / d), (line[i + 1] - line[i]).angle()])
			want += gap
		want -= d
	return out


func _chain(line: PackedVector2Array, long: float, alpha: float, tight := 0.0) -> void:
	_ribbon(line, long * 0.62, Color(Kit.VOID, 0.85 * alpha))
	var links := _steps(line, long * 0.80)
	for flip: bool in [false, true]:  # os de lado passam por cima dos de frente
		for i in links.size():
			if (i % 2 == 1) == flip:
				_link(links[i][0], links[i][1], long, flip, alpha, tight)


## Um elo: de frente e um aro comprido; de lado, um traco grosso.
func _link(at: Vector2, turn: float, long: float, side: bool, alpha: float, tight := 0.0) -> void:
	var way := Vector2.from_angle(turn)
	var w := maxf(long * 0.13, 2.4)
	if side:
		_ribbon(PackedVector2Array([at - way * long * 0.46, at + way * long * 0.46]), w * 2.4, Color(Kit.VOID, alpha))
		_ribbon(PackedVector2Array([at - way * long * 0.44, at + way * long * 0.44]), w * 1.4, _ink(0.35 + 0.4 * tight, alpha))
		return
	var ring := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		ring.append(at + Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.8) * long * 0.52, sin(a) * long * 0.27).rotated(turn))
	_ribbon(ring, w, _ink(0.05 + 0.4 * tight, alpha), true)


func _dashes(line: PackedVector2Array, gap: float, w: float, col: Color) -> void:
	for step: Array in _steps(line, gap):
		var way := Vector2.from_angle(step[1]) * gap * 0.28
		_ribbon(PackedVector2Array([step[0] - way, step[0] + way]), w, col)


# ---------------------------------------------------------------------- picote

## A carta que o chumbo recorta. Na sua ha um coracao; na dele, o retrato dele.
func _cut_paper() -> void:
	_holes.clear()
	_paper.clear()
	_inks.clear()
	var corners := [Vector2(-0.5, -TALL * 0.5), Vector2(0.5, -TALL * 0.5), Vector2(0.5, TALL * 0.5), Vector2(-0.5, TALL * 0.5)]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var out := (b - a).normalized()
		var before: Vector2 = (a - corners[(k + 3) % 4]).normalized()
		var n := COLS if k % 2 == 0 else ROWS
		for i in n:
			var p := a.lerp(b, float(i) / n)
			_holes.append(p)
			if i == 0:
				_paper.append_array([p - before * BITE, p + (out - before).normalized() * BITE, p + out * BITE])
			else:
				for q in 5:
					_paper.append(p + (-out).rotated(-PI * q / 4.0) * BITE)
	_paper_idx = Geometry2D.triangulate_polygon(_paper)
	var x := -0.5 - TALL
	while x < 0.5:  # o riscado, como o das cartas
		for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, TALL * 0.5), Vector2(x + TALL, -TALL * 0.5)]), _paper):
			_inks.append([line, 0.0045, 0.0])
		x += 0.075
	if _side == 0:
		var heart := Shapes.heart(0.25)
		_inks.append([heart, 0.022, 0.5])
	else:
		var face := _face()
		var box := enemy.box()
		for part: PackedVector2Array in enemy.parts():
			var line := PackedVector2Array()
			for p in part:
				line.append((p - box.get_center()) * face.size / box.size / _wide_px())
			_inks.append([line, 0.013, 0.35])


func _wide_px() -> float:
	return (590.0 if _side == 0 else maxf(maxf(_face().size.x * 1.30, _face().size.y * 1.22 / TALL), 250.0)) * (1.15 if _last else 1.0)


func _world_wide() -> float:
	return 2.2 if _side == 0 else 1.7


## Deitada na mesa: a sua do seu lado, a dele no meio, para nao tapar o aviso.
func _flat() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0.03, 1.75 if _side == 0 else 0.25))


## O lugar da carta no espaco: de pe diante da camera, do tamanho do picote, ate deitada na mesa.
func _pose_at(turn: float, down: float) -> Transform3D:
	var off := (size - Vector2(1080, 1920)) * 0.5
	var deep := _world_wide() * 540.0 / (Rig.HALF * _wide_px())
	var up := Transform3D(rig.here.basis.orthonormalized(), rig.here * rig.at(_spot() - off, deep))
	var lying := _flat()
	var k := turn / 90.0
	var b := Basis(up.basis.get_rotation_quaternion().slerp(lying.basis.get_rotation_quaternion(), k))
	var lift := sin(deg_to_rad(90.0 - turn)) * TALL * 0.5 * _world_wide() if down >= 1.0 else 0.0
	return Transform3D(b, up.origin.lerp(lying.origin, down) + Vector3.UP * lift)


func _on_paper(xf: Transform3D, line: PackedVector2Array) -> PackedVector2Array:
	var off := (size - Vector2(1080, 1920)) * 0.5
	var out := PackedVector2Array()
	for p in line:
		out.append(rig.px_from(rig.here, xf * (Vector3(p.x, -p.y, 0) * _world_wide())) + off)
	return out


func _draw_picote() -> void:
	_muzzle()
	var wide := _wide_px()
	var at := _spot()
	var age := _since_hit()
	if age < 0.0:  # a carga abre no ar, um graozinho para cada furo
		var fly: float = _at("A", _t)[1] / _unit() if _side == 0 else _t / _hit()
		for hole in _holes:
			var to := at + hole * wide
			var p := _origin().lerp(to, fly)
			var tail := _origin().lerp(to, maxf(fly - 0.22, 0.0))
			var r := lerpf(5.0, 17.0, fly) if _side == 0 else lerpf(24.0, 7.0, fly)
			_blade(tail, p, 0.0, r * 1.1, 0.0, 1.0, _ink(0.0, 0.6))
			_dot(p, r, _ink(0.6))
		return
	var rip := clampf(_at("P1", _t)[1] / _unit(), 0.0, 1.0)
	var fall := _at("P2", _t)
	var turn := rad_to_deg(fall[3])
	var gone := clampf(fall[1] / _unit(), 0.0, 1.0)
	var holds := 1.0 - smoothstep(0.80, 1.16, _t)
	# O picote que fica no ar, e os furos do chumbo.
	for i in _holes.size():
		var p := at + _holes[i] * wide
		var r := wide * BITE * (1.0 + 0.7 * exp(-age * 22.0))
		if holds > 0.0:
			var rng := RandomNumberGenerator.new()
			rng.seed = i + 70
			var hole := PackedVector2Array()
			for k in 9:
				hole.append(p + Vector2.from_angle(TAU * (k + rng.randf_range(-0.25, 0.25)) / 9.0) * r * (0.62 if k % 2 == 0 else 1.0) * rng.randf_range(0.85, 1.15))
			var crack := maxf(holds * 0.6, exp(-age * 9.0))
			for k in 7:
				var way := Vector2.from_angle(TAU * (k + rng.randf_range(-0.35, 0.35)) / 7.0)
				_blade(p + way * r * 0.7, p + way * r * rng.randf_range(1.5, 2.5) * (1.0 + 1.2 * exp(-age * 16.0)), 0.0, wide * 0.016 * crack, 0.0, 1.0, _ink(0.4 + 0.6 * exp(-age * 10.0), holds), true)
			_fill(hole, Color(Kit.VOID, holds))
			_ribbon(hole, wide * 0.008, _ink(0.25 + 0.7 * exp(-age * 14.0), holds), true)
		if rip * _holes.size() > i and holds > 0.0:  # o rasgo corre de furo em furo
			var next := at + _holes[(i + 1) % _holes.size()] * wide
			var way := (next - p).normalized()
			var k := minf(rip * _holes.size() - i, 1.0)
			_ribbon(PackedVector2Array([p + way * r, (p + way * r).lerp(next - way * r, k)]), wide * 0.008, _ink(0.2, 0.8 * holds))
	if rip <= 0.0 or gone >= 1.0:
		return
	var xf := _pose_at(turn, fall[2] / _unit())
	var land := _t - 0.60
	if land > 0.0 and land < 0.30:  # a pancada na mesa levanta riscos em volta
		var left := 1.0 - land / 0.30
		var lying := _flat()
		for i in _holes.size():
			var out: Vector2 = _holes[i] * (1.06 + 0.20 * (1.0 - left))
			var ray := _on_paper(lying, PackedVector2Array([out, out * (1.0 + 0.16 * left)]))
			_blade(ray[0], ray[1], 0.0, 9.0 * left, 0.0, 1.0, _ink(0.4, left))
	var ink: Color = Kit.ACCENT[_side]
	var show := rip * (1.0 - gone)
	var edge := _on_paper(xf, _paper)
	var first := _pts.size()
	for p in edge:
		_pts.append(p)
		_cols.append(Color(Kit.VOID, 0.96 * show))
	for v in _paper_idx:
		_idx.append(first + v)
	# As linhas afinam com a distancia, como as das cartas da mesa.
	var span := _on_paper(xf, PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0)]))
	var scale_px := span[0].distance_to(span[1])
	for line: Array in _inks:
		_ribbon(_on_paper(xf, line[0]), maxf(scale_px * line[1], 2.0), Color(ink.lerp(Color.WHITE, line[2] * 0.4), (0.65 if line[2] == 0.0 else 1.0) * show), line[2] > 0.0)
	_ribbon(edge, maxf(scale_px * 0.012, 2.5), Color(ink, show), true)


func _ring12(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 12:
		out.append(at + Vector2.from_angle(TAU * i / 12.0) * r)
	return out


func _dot(at: Vector2, r: float, col: Color) -> void:
	_fill(_ring12(at, r), col)
