class_name Wound
extends Plate
## Perder uma vida: 3 versoes, e cada uma muda conforme quem apanha. Na Besta o golpe cai no rosto dela;
## em voce, na tela inteira. Quem bate da a cor.

signal hit(side: int, last: bool)      ## o instante em que a vida sai
signal done

const NAMES := ["Garra", "Estilhaço", "Coração"]
const HIT := [0.07, 0.04, 0.24]
const LENGTH := [0.80, 1.00, 0.95]
const RAYS := 13
const RINGS := [0.0, 110.0, 250.0, 470.0, 800.0, 1300.0]
const ICON_BOX := Rect2(-0.95, -0.72, 1.90, 1.58)  ## contorno do icone no desenho original

var enemy: Enemy
var rig: Rig
var running := false
var _kind := 0
var _side := 0
var _last := false             ## a ultima vida: maior, e a Besta nao volta
var _t := 0.0
var _struck := false
var _cuts := []                ## Garra: de, ate, curva, atraso e largura
var _shards := []              ## Estilhaco: forma, centro, saida e giro
var _chips := []               ## lascas: lugar, velocidade, tamanho e cor
var _dice := RandomNumberGenerator.new()
var _drawn: ArrayMesh          ## o desenho nao segura a malha


func play(version: int, side: int, last: bool) -> void:
	stop()
	_kind = version
	_side = side
	_last = last
	_t = 0.0
	_struck = false
	_dice.randomize()
	_cuts.clear()
	_shards.clear()
	_chips.clear()
	match version:
		0: _plan_cuts()
		1: _plan_shards()
	running = true
	visible = true
	queue_redraw()
	await done


func stop() -> void:
	if running:
		running = false
		visible = false
		done.emit()


func _process(delta: float) -> void:
	if not running:
		return
	_t += delta
	_tick = int(_t * 14.0)
	if not _struck and _t >= HIT[_kind]:
		_struck = true
		_burst()
		hit.emit(_side, _last)
	if _t >= LENGTH[_kind]:
		stop()
	queue_redraw()


## O rosto da Besta na tela, agora.
func _face() -> Rect2:
	var r := enemy._span(rig.here)
	r.position += (size - Vector2(1080, 1920)) * 0.5
	return r


## Onde o golpe cai, e o tamanho dele.
func _spot() -> Vector2:
	return _face().get_center() if _side == 1 else size * 0.5


func _reach() -> float:
	var r := maxf(_face().size.x * 0.72, 150.0) if _side == 1 else 760.0
	return r * (1.35 if _last else 1.0)


func _rough(amount: float) -> Vector2:
	return Vector2(_dice.randf_range(-amount, amount), _dice.randf_range(-amount, amount))


func _burst() -> void:
	var r := _reach()
	var at := _spot() if _kind != 2 else _heart_at()
	for i in 70 if _last else 44:
		var from := at + _rough(r * 0.25)
		if _kind == 0:
			var cut: Array = _cuts[i % _cuts.size()]
			from = at + (cut[0] as Vector2).lerp(cut[1], _dice.randf()) * r
		var way := Vector2.from_angle(_dice.randf() * TAU) * r * _dice.randf_range(0.6, 2.6)
		_chips.append([from, way, _dice.randf_range(0.05, 0.13), Kit.hot(1 - _side, _dice.randf() * 0.8)])


# --------------------------------------------------------------------- desenho

func _draw() -> void:
	if not running:
		return
	_begin()
	match _kind:
		0: _claw()
		1: _shatter()
		2: _break_heart()
	_draw_chips()
	if _side == 0:
		_fringe()
	if not _idx.is_empty():
		_drawn = _finish()
		draw_mesh(_drawn, null)


func _since_hit() -> float:
	return _t - HIT[_kind]


func _draw_chips() -> void:
	var age := _since_hit()
	if not _struck or age > 0.55:
		return
	var r := _reach()
	for c in _chips:
		var way: Vector2 = c[1]
		var p: Vector2 = c[0] + way * (1.0 - exp(-age * 5.0)) / 2.4 + Vector2(0, r * 2.2 * age * age)
		var left := 1.0 - age / 0.55
		_blade(p, p + way.normalized() * r * c[2] * (0.4 + left), 0.0, r * 0.014 * left + 1.0, 0.0, 1.0, c[3])


## A dor nas bordas da tela: riscos que entram e recuam.
func _fringe() -> void:
	var age := _since_hit()
	if age < 0.0 or age > 0.6:
		return
	var on := pow(1.0 - age / 0.6, 1.4) * minf(age / 0.04, 1.0)
	var rng := _rng(77)
	var mid := size * 0.5
	for i in 64:
		var way := Vector2.from_angle(TAU * (i + rng.randf_range(-0.4, 0.4)) / 64.0)
		var edge := mid + way * minf(mid.x / maxf(absf(way.x), 0.001), mid.y / maxf(absf(way.y), 0.001))
		var deep := rng.randf_range(90.0, 330.0) * on * (1.4 if _last else 1.0)
		_blade(edge + way * 30.0, edge - way * deep, 0.0, 15.0 * on, 0.0, 1.0, Kit.hot(1, rng.randf() * 0.3), true)


## Corte que afina nas pontas (ou so na de la, com "spike"). "from" e "to" sao o trecho visivel.
func _blade(a: Vector2, b: Vector2, bow: float, width: float, from: float, to: float, col: Color, spike := false) -> void:
	if to - from < 0.01:
		return
	var side := (b - a).orthogonal()
	var across := side.normalized()
	var first := _pts.size()
	# Lascas e pontas sao muitas por quadro: um losango ou um triangulo basta.
	if spike or width < 9.0:
		var wide := across * (width * 0.5 + SOFT)
		var fat := a if spike else a.lerp(b, (from + to) * 0.5)
		_pts.append_array([a.lerp(b, from), fat + wide, a.lerp(b, to), fat - wide])
		_cols.append_array([col, col, col, col])
		_idx.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
		return
	var n := 14 if width > 24.0 else 6
	var clear := Color(col, 0.0)
	for i in n + 1:
		var k := float(i) / n
		var at := lerpf(from, to, k)
		var p := a.lerp(b, at) + side * bow * 4.0 * at * (1.0 - at)
		var w := width * pow(sin(PI * clampf(k, 0.02, 0.98)), 0.7) * 0.5
		for d: float in [-w - SOFT, -w, w, w + SOFT]:
			_pts.append(p + across * d)
		_cols.append_array([clear, col, col, clear])
		if i < n:
			for q in 3:
				for v in [0, 4, 1, 1, 4, 5]:
					_idx.append(first + i * 4 + q + v)


## Clarao em estrela no ponto do golpe.
func _star(at: Vector2, r: float, col: Color, life: float) -> void:
	var rng := _rng(31)
	for i in 14:
		var way := Vector2.from_angle(TAU * (i + rng.randf_range(-0.3, 0.3)) / 14.0)
		_blade(at + way * r * 0.16, at + way * r * rng.randf_range(0.55, 1.0), 0.0, r * 0.10 * life, 0.0, 1.0, col, true)


## Forma riscada por dentro, como o icone.
func _hatched(poly: PackedVector2Array, col: Color, w: float) -> void:
	if poly.size() < 3:
		return
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var x := box.position.x - box.size.y
	while x < box.end.x:
		var slash := PackedVector2Array([Vector2(x, box.end.y), Vector2(x + box.size.y, box.position.y)])
		for line in Geometry2D.intersect_polyline_with_polygon(slash, poly):
			_stroke(line, Color(col, col.a * 0.75), w * 0.75)
		x += w * 4.0
	_stroke(Shapes.closed(poly), col, w)


# ----------------------------------------------------------------------- garra

## O Mago risca um X no rosto dela; a Besta rasga a sua tela com quatro unhas.
func _plan_cuts() -> void:
	if _side == 1:
		_cuts = [[Vector2(-1.0, 0.85), Vector2(1.0, -0.85), 0.05, 0.0, 0.15], [Vector2(-1.0, -0.80), Vector2(1.0, 0.80), -0.05, 0.09, 0.15]]
		if _last:
			_cuts.append([Vector2(-1.35, 0.05), Vector2(1.35, -0.05), 0.0, 0.18, 0.22])
		return
	for i in 5 if _last else 4:
		var off := Vector2(1.0, 0.35) * (i - 1.5) * 0.27
		var tall := 1.0 - 0.13 * absf(i - 1.5)
		_cuts.append([Vector2(0.42, -1.0) * tall + off, Vector2(-0.42, 1.0) * tall + off, 0.07, 0.018 * i, 0.105])


func _claw() -> void:
	var at := _spot()
	var r := _reach()
	for cut in _cuts:
		var age: float = _t - cut[3]
		if age < 0.0:
			continue
		var head := 1.0 - pow(1.0 - clampf(age / 0.09, 0.0, 1.0), 2.0)
		var tail := smoothstep(0.26, 0.62, age)
		var wide: float = r * cut[4] * (1.0 + 0.7 * exp(-age * 16.0)) * (1.0 - tail * 0.7)
		var a: Vector2 = at + cut[0] * r
		var b: Vector2 = at + cut[1] * r
		_blade(a, b, cut[2], wide * 1.5, tail, head, Kit.VOID)
		_blade(a, b, cut[2], wide, tail, head, Kit.hot(1 - _side, 0.0))
		_blade(a, b, cut[2], wide * 0.42, tail, head, Color.WHITE)
		# Riscos soltos ao lado do corte: a mao que rasgou.
		var rng := _rng(int(cut[3] * 1000.0))
		var beside := (b - a).orthogonal().normalized()
		for k in 3:
			var off := beside * r * rng.randf_range(-0.11, 0.11)
			_blade(a + off, b + off, cut[2], r * 0.014, maxf(tail, rng.randf() * 0.3), head * rng.randf_range(0.7, 1.0), Kit.hot(1 - _side, 0.35))


# ------------------------------------------------------------------- estilhaco

## O rosto dela se parte em cacos; na sua vez, quem se parte e a tela.
func _plan_shards() -> void:
	if _side == 1:
		_plan_face()
	else:
		_plan_glass()


func _plan_face() -> void:
	for part in Shapes.beast_icon():
		var seeds := PackedVector2Array()
		var count := 9 if part.size() < 20 else 6
		while seeds.size() < count:
			var p := Vector2(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-0.8, 0.9))
			if Geometry2D.is_point_in_polygon(p, part):
				seeds.append(p)
		for i in seeds.size():
			var cell := PackedVector2Array([Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)])
			for j in seeds.size():
				if i != j:
					cell = Shapes._cut(cell, (seeds[i] + seeds[j]) * 0.5, seeds[j] - seeds[i])
			for piece in Geometry2D.intersect_polygons(part, cell):
				var way := (seeds[i].normalized() * _dice.randf_range(0.5, 1.5) + _rough(0.45)) * (1.3 if _last else 1.0)
				_shards.append([piece, seeds[i], way, _dice.randf_range(-3.5, 3.5)])


## Em janela larga os aneis crescem ate as laterais.
func _wide() -> float:
	return maxf(1.0, size.length() * 0.5 / (RINGS[-1] * 0.82))


func _plan_glass() -> void:
	var grid := []
	for reach: float in RINGS:
		var line := PackedVector2Array()
		for i in RAYS:
			line.append(Vector2.from_angle(TAU * (i + _dice.randf_range(-0.30, 0.30)) / RAYS) * reach * _wide() * _dice.randf_range(0.82, 1.18))
		grid.append(line)
	for k in RINGS.size() - 1:
		for i in RAYS:
			var j := (i + 1) % RAYS
			var piece := PackedVector2Array([grid[k][i], grid[k + 1][i], grid[k + 1][j]])
			if k > 0:
				piece.append(grid[k][j])
			var mid := Vector2.ZERO
			for p in piece:
				mid += p / piece.size()
			_shards.append([piece, mid, mid.normalized() * _dice.randf_range(60.0, 240.0), _dice.randf_range(-2.2, 2.2)])


func _shatter() -> void:
	if not _struck:
		return
	if _side == 1:
		_face_shards()
	else:
		_glass()


## Explodem, pairam e voltam para o lugar. Na ultima vida, caem.
func _face_shards() -> void:
	var age := _since_hit()
	var face := _face()
	var k := face.size / ICON_BOX.size
	var out := 1.0 - pow(1.0 - clampf(age / 0.30, 0.0, 1.0), 3.0)
	if not _last:
		out *= 1.0 - pow(clampf((age - 0.46) / 0.38, 0.0, 1.0), 2.2)
	var fade := 1.0 - smoothstep(0.55, 0.92, age) if _last else 1.0
	for s in _shards:
		var mid: Vector2 = face.position + (s[1] - ICON_BOX.position) * k + s[2] * face.size.x * 0.62 * out
		if _last:
			mid.y += 1500.0 * age * age
		var spin := Transform2D(s[3] * out, mid)
		var piece := PackedVector2Array()
		for p: Vector2 in s[0]:
			piece.append(spin * ((p - s[1]) * k))
		_hatched(piece, Color(Kit.ACCENT[1].lerp(Color.WHITE, 0.8 * exp(-age * 9.0)), fade), 4.0)
	if age < 0.16:
		_star(_spot(), _reach() * (0.7 + age * 5.0), Kit.hot(0, 0.4), 1.0 - age / 0.16)


## As rachaduras correm do centro para fora e os cacos do meio se soltam primeiro.
func _glass() -> void:
	var age := _since_hit()
	var at := _spot()
	var grown := 1500.0 * _wide() * (1.0 - pow(1.0 - clampf(age / 0.09, 0.0, 1.0), 2.0))
	for s in _shards:
		var far: float = s[1].length()
		if far > grown + 200.0:
			continue
		var loose := maxf(0.0, age - 0.26 - far * 0.00012)
		var fade := 1.0 - smoothstep(0.40, 0.68, loose)
		if fade <= 0.0:
			continue
		var mid: Vector2 = at + s[1] * (1.0 + 0.03 * minf(age / 0.05, 1.0)) + s[2] * loose + Vector2(0, 2600.0 * loose * loose)
		var spin := Transform2D(s[3] * loose, mid)
		var piece := PackedVector2Array()
		for p: Vector2 in s[0]:
			piece.append(spin * ((p - s[1]) * 0.97))
		if far < 380.0 or _last:
			_fill(piece, Color(Kit.PRIMARY[1], 0.22 * fade))
		_stroke(Shapes.closed(piece), Color(Kit.hot(1, 0.7 * exp(-age * 7.0)), fade), 4.0 if far > 300.0 else 5.5)
	if age < 0.14:
		_star(at, 330.0 + age * 2600.0, Color.WHITE, 1.0 - age / 0.14)


# --------------------------------------------------------------------- coracao

func _heart_at() -> Vector2:
	return _spot() if _side == 1 else size * Vector2(0.5, 0.62)


## Um coracao salta, enche e e partido ao meio pelo outro lado.
func _break_heart() -> void:
	var age := _since_hit()
	var at := _heart_at()
	var r := _reach() * 1.05 if _side == 1 else 375.0 if _last else 300.0
	var pop := clampf(_t / 0.10, 0.0, 1.0) - 1.0
	var big := 1.0 + 2.7 * pow(pop, 3.0) + 1.7 * pow(pop, 2.0) + 0.16 * sin(PI * clampf((_t - 0.11) / 0.13, 0.0, 1.0))
	var ink: Color = Kit.ACCENT[_side]
	var heart := Shapes.heart(r * maxf(big, 0.01))
	if age < 0.0:
		var whole: PackedVector2Array = Transform2D(0.0, at) * heart
		_fill(whole, Color(Kit.VOID, 0.9))
		_hatched(whole, ink, 7.0)
		return
	# heart[0] e o vale de cima e heart[14] a ponta de baixo: a rachadura liga os dois em ziguezague.
	var crack := PackedVector2Array()
	for i in 8:
		# O ziguezague se fecha na ponta, onde o coracao e estreito.
		var bite := 0.0 if i == 0 else r * 0.15 * minf(1.0, (1.0 - i / 7.0) * 2.4)
		crack.append(heart[0].lerp(heart[14], i / 7.0) + Vector2(bite if i % 2 == 0 else -bite, 0))
	var back := crack.duplicate()
	back.reverse()
	var fall := maxf(0.0, age - 0.12)
	var fade := 1.0 - smoothstep(0.42, 0.68, age)
	var shiver := _rough(14.0) if age < 0.12 else Vector2.ZERO
	for sx: float in [1.0, -1.0]:
		var piece := heart.slice(0, 15) if sx > 0.0 else heart.slice(14)
		piece.append_array(back.slice(1, 7) if sx > 0.0 else crack.slice(0, 7))
		var apart := r * (0.10 * minf(age / 0.05, 1.0) + 1.9 * fall)
		piece = Transform2D(sx * (0.07 + 1.1 * fall), at + shiver + Vector2(sx * apart, 2400.0 * fall * fall - 200.0 * fall)) * piece
		if fade > 0.0:
			_fill(piece, Color(Kit.VOID, 0.9 * fade))
			_hatched(piece, Color(ink.lerp(Color.WHITE, exp(-age * 12.0)), fade), 7.0)
	if age < 0.22:
		var left := 1.0 - age / 0.22
		_stroke(Transform2D(0.0, Vector2.ONE * 1.25, 0.0, at) * crack, Color(Kit.hot(1 - _side, 0.6), left), 26.0 * left + 4.0)
		_star(at, r * (1.3 + age * 4.0), Kit.hot(1 - _side, 0.3), left)
