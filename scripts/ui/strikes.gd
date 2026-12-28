class_name Strikes
extends Wound
## O golpe proprio de cada personagem ao tirar uma vida. O primeiro de cada um e a base e os outros sao extras, escolhidos
## na tela de efeitos. A Garra e so da Besta e fica em Wound. O movimento dos outros vem do Blender
## (prototypes/visual_base/tools/golpes_blender); o giz e daqui, e o do Mosqueteiro fica em Shots.

const PLANS: JSON = preload("res://assets/models/golpes.json")
const OWN := [["circulo", "estrela", "raio"], ["garra"], ["aureola", "coluna", "penas"], ["chumbo", "corrente", "picote"]]  ## na ordem de Kit.HEROES
const TITLE := {"garra": "Garra", "aureola": "Auréola", "coluna": "Coluna de luz", "penas": "Penas",
		"circulo": "Círculo arcano", "estrela": "Estrela", "raio": "Raio",
		"chumbo": "Chumbo", "corrente": "Corrente", "picote": "Picote"}  ## e a ordem dos desenhos em golpes.png
const RUNES := [[[-0.35, 1.0, -0.35, -1.0, 0.35, -0.55, -0.35, -0.05, 0.40, 1.0]],
		[[-0.45, 1.0, 0.45, -0.25, 0.0, -1.0, -0.45, -0.25, 0.45, 1.0]],
		[[-0.40, 1.0, -0.40, -1.0], [0.40, 1.0, 0.40, -1.0], [-0.40, -0.25, 0.40, 0.25]],
		[[-0.45, 1.0, -0.45, -1.0, 0.45, 0.0], [0.45, 1.0, 0.45, -1.0, -0.45, 0.0]]]

var strike := ""                       ## vazio quando quem desenha e Wound
var _plan := {}
var _halo: Variant                     ## a aureola que o rosto do Anjo emprestou


## Quanto tempo o golpe leva ate o instante que cai junto com o gesto de quem bate: a pancada ou, nos do Mosqueteiro, o tiro.
static func delay(version: int, which: String) -> float:
	return PLANS.data[which].get("tiro", PLANS.data[which].hit) if version == 0 and which in PLANS.data else HIT[version]


## "which" so vale na versao 0, a do golpe proprio.
func play(version: int, side: int, last: bool, which := "garra") -> void:
	stop()
	strike = which if version == 0 and which in PLANS.data else ""
	_plan = PLANS.data.get(strike, {})
	await super(version, side, last)


func stop() -> void:
	_lend(false)
	_halo = null
	super()


func _hit() -> float:
	return _plan.hit if strike != "" else super()


func _length() -> float:
	return _plan.fim if strike != "" else super()


func _ink(white := 0.0, alpha := 1.0) -> Color:
	return Color(Kit.hot(1 - _side, white), alpha)


## Tamanho de uma peca de tamanho 1, em pixels.
func _unit() -> float:
	return (maxf(_face().size.x * 0.62, 140.0) if _side == 1 else 455.0) * (1.2 if _last else 1.0)


## De onde sai o golpe: do rosto dele, ou do seu lado da mesa.
func _origin() -> Vector2:
	return _face().get_center() if _side == 0 else Vector2(size.x * 0.5, size.y * 0.76)


## Onde esta uma peca: lugar, largura, altura e giro. O que sai de perto de quem ve sai grande.
func _at(piece: String, t: float) -> Array:
	var rows: Array = _plan.pecas[piece]
	var f := clampf(t * 60.0, 0.0, rows.size() - 1.001)
	var a: Array = rows[int(f)]
	var b: Array = rows[int(f) + 1]
	var v := []
	for i in 6:
		v.append(lerpf(a[i], b[i], f - int(f)))
	var near := 1.0
	if _side == 1 and v[2] < 0.999 and v[3] > 0.001:
		near = lerpf(1.5 * minf(t / 0.04, 1.0) / v[3], 1.0, v[2])
	var turn := deg_to_rad(v[5])
	return [_origin().lerp(_spot(), v[2]) + Vector2(v[0], -v[1]) * _unit() * 1.35, v[3] * near * _unit(), v[4] * near * _unit(), turn]


func _burst() -> void:
	if strike == "":
		super()
		return
	for i in 12:
		var way := Vector2.from_angle(_dice.randf() * TAU) * _reach() * _dice.randf_range(0.5, 1.5)
		_chips.append([_spot() + way * 0.25, way, _dice.randf_range(0.04, 0.09), _ink(_dice.randf() * 0.6)])


func _draw() -> void:
	if strike == "":
		super()
		return
	if not running:
		return
	_begin()
	call("_draw_" + strike)
	_draw_chips()
	if _side == 0:
		_edges()
	if not _idx.is_empty():
		_drawn = _finish()
		draw_mesh(_drawn, null)


## A dor nas bordas da tela, mais contida que a da Garra.
func _edges() -> void:
	var age := _since_hit()
	if age < 0.0 or age > 0.5:
		return
	var on := pow(1.0 - age / 0.5, 1.4) * minf(age / 0.04, 1.0)
	var rng := _rng(77)
	var mid := size * 0.5
	for i in 36:
		var way := Vector2.from_angle(TAU * (i + rng.randf_range(-0.4, 0.4)) / 36.0)
		var edge := mid + way * minf(mid.x / maxf(absf(way.x), 0.001), mid.y / maxf(absf(way.y), 0.001))
		_blade(edge + way * 30.0, edge - way * rng.randf_range(60.0, 220.0) * on, 0.0, 13.0 * on, 0.0, 1.0, _ink(rng.randf() * 0.3), true)


## Fita com as juntas lisas. "thin" afina as pontas.
func _ribbon(line: PackedVector2Array, w: float, col: Color, shut := false, thin := false) -> void:
	var n := line.size()
	if n < 2 or w < 0.3:
		return
	var clear := Color(col, 0.0)
	var first := _pts.size()
	for i in n:
		var before := line[posmod(i - 1, n)] if shut else line[maxi(i - 1, 0)]
		var after := line[(i + 1) % n] if shut else line[mini(i + 1, n - 1)]
		var across := (after - before).normalized().orthogonal()
		var half := w * 0.5 * (pow(sin(PI * clampf(float(i) / (n - 1), 0.03, 0.97)), 0.6) if thin else 1.0)
		for d: float in [-half - SOFT, -half, half, half + SOFT]:
			_pts.append(line[i] + across * d)
		_cols.append_array([clear, col, col, clear])
	for i in n if shut else n - 1:
		var j := (i + 1) % n
		for q in 3:
			for v: int in [i * 4 + q, j * 4 + q, i * 4 + q + 1, i * 4 + q + 1, j * 4 + q, j * 4 + q + 1]:
				_idx.append(first + v)


## Traco de giz: o vazio por baixo, a cor e o miolo claro.
func _chalk(line: PackedVector2Array, w: float, alpha := 1.0, shut := false, core := 0.34, thin := false) -> void:
	_ribbon(line, w * 1.8, Color(Kit.VOID, alpha * 0.9), shut, thin)
	_ribbon(line, w, _ink(0.0, alpha), shut, thin)
	if core > 0.0:
		_ribbon(line, w * core, _ink(0.85, alpha), shut, thin)


func _oval(at: Vector2, rx: float, ry: float, turn: float, wobble := 0.012, from := 0.0, to := TAU) -> PackedVector2Array:
	var rng := _rng(int(rx) % 7 + 3)
	var n := maxi(4, int(56.0 * (to - from) / TAU))
	var out := PackedVector2Array()
	for i in n if to - from >= TAU else n + 1:
		var a := from + (to - from) * i / n - PI * 0.5
		var k := 1.0 + rng.randf_range(-wobble, wobble)
		out.append(at + Vector2(cos(a) * rx * k, sin(a) * ry * k).rotated(-turn))
	return out


## Tira ou devolve a aureola do rosto do Anjo.
func _lend(out: bool) -> void:
	if out == (_halo != null) or not enemy is Angel:
		return
	if out:
		_halo = enemy._mats[0].get_shader_parameter("ring")
	var ring: Vector4 = _halo
	enemy._param("ring", Vector4(0.0, ring.y, ring.z, ring.w) if out else ring)
	if not out:
		_halo = null


# --------------------------------------------------------------------- aureola

func _draw_aureola() -> void:
	var age := _since_hit()
	if _side == 0:  # e a mesma aureola: enquanto esta fora, a do rosto some
		_lend(_t < 0.55)
	var u := _unit()
	if age > 0.0 and age < 0.62:  # a marca do anel fica na tela, com os tres tracos dele, e se desfaz
		var left := 1.0 - age / 0.62
		var spread := 1.0 + 0.05 * age / 0.62
		for i in 9:
			var a := TAU * i / 9.0 + 0.2
			_ribbon(_oval(_spot(), u * spread, u * 0.97 * spread, 0.0, 0.010, a, a + 0.62 * lerpf(0.35, 1.0, left)), u * 0.055 * left, _ink(0.25 * left, minf(left * 1.6, 1.0)), false, true)
		var out := 1.0 - pow(1.0 - clampf(age / 0.10, 0.0, 1.0), 3.0)
		for a: float in [-0.62, 0.0, 0.62]:
			var way := Vector2.UP.rotated(a)
			_blade(_spot() + way * u * 1.12, _spot() + way * u * (1.12 + 0.34 * out), 0.0, u * 0.085 * left, 1.0 - left, 1.0, _ink(0.2 * left))
	for back: float in [0.034, 0.017]:  # o rastro da ida
		if _t - back > 0.0 and age < 0.03:
			var old := _at("A", _t - back)
			_ribbon(_oval(old[0], old[1], old[2], old[3]), maxf(old[1] * 0.05, 2.0), _ink(0.0, 0.34), true)
	var ring := _at("A", _t)
	var fade := 1.0 - smoothstep(0.50, 0.58, _t)
	if fade > 0.0:
		_chalk(_oval(ring[0], ring[1], ring[2], ring[3]), clampf(ring[1] * 0.105, 6.0, u * 0.13), fade, true)


# ---------------------------------------------------------------------- coluna

func _draw_coluna() -> void:
	var beam := _at("A", _t)
	var base := _at("P1", _t)
	var x := _spot().x
	var foot := size.y * 0.80 if _side == 0 else _face().end.y + 18.0
	var end := lerpf(-30.0, foot, clampf(beam[2] / _unit(), 0.0, 1.0))
	var w: float = beam[1] * (1.55 if _side == 0 else 1.75)
	var rng := _rng(9)
	var age := _since_hit()
	if age > 0.0:  # o anel de luz no pe da coluna
		var left := 1.0 - clampf(age / 0.56, 0.0, 1.0)
		_ribbon(_oval(Vector2(x, foot), base[1], base[2], 0.0), _unit() * 0.05 * left, _ink(0.3 * left, minf(left * 1.5, 1.0)), true)
		_ribbon(_oval(Vector2(x, foot), base[1] * 0.68, base[2] * 0.68, 0.0), _unit() * 0.025 * left, _ink(0.0, left), true)
	if w < 1.0 or end < 0.0:
		return
	var round_foot: float = w * 0.14
	var body := PackedVector2Array([Vector2(x - w * 0.5, -30.0), Vector2(x + w * 0.5, -30.0)])
	for i in 9:
		var a := PI * i / 8.0
		body.append(Vector2(x + cos(a) * w * 0.5, end + sin(a) * round_foot))
	_fill(body, Color(Kit.VOID, 0.82))
	# A luz sao riscos de giz de cima a baixo: o do meio cheio e branco, os de fora finos e dourados.
	for strip: Array in [[-0.47, 0.035, 0.0], [-0.37, 0.075, 0.0], [-0.24, 0.13, 0.30], [0.0, 0.27, 0.92], [0.23, 0.12, 0.30], [0.36, 0.085, 0.0], [0.47, 0.030, 0.0]]:
		var foot_y: float = end + sqrt(1.0 - pow(strip[0] * 2.0, 2.0)) * round_foot * 0.8
		var line := PackedVector2Array()
		var wide: float = maxf(w * strip[1], 2.5)
		for i in 13:
			line.append(Vector2(x + w * strip[0] + rng.randf_range(-1.0, 1.0) * minf(wide * 0.10, 5.0), lerpf(-60.0, foot_y, i / 12.0)))
		_ribbon(line, wide, _ink(strip[2]), false, strip[2] < 0.5)
	if w > 40.0:  # falhas no giz que descem com ela
		var gaps := RandomNumberGenerator.new()
		gaps.seed = 21
		for i in 11:
			var gap_x := x + w * gaps.randf_range(-0.42, 0.42)
			var tall := gaps.randf_range(0.10, 0.22) * end
			var y := fposmod(gaps.randf() * (end + tall) + _t * 2400.0, end + tall) - tall
			_blade(Vector2(gap_x, y), Vector2(gap_x, minf(y + tall, end)), 0.0, minf(w * 0.030, 13.0), 0.0, 1.0, Kit.VOID)


# ----------------------------------------------------------------------- penas

func _draw_penas() -> void:
	for i in 5:
		var name := "P%d" % (i + 1)
		var start := 0.045 * i
		var stuck := _t - start - 0.115
		var fade := 1.0 - smoothstep(0.66, 0.88, _t - start * 0.4)
		if _t < start or fade <= 0.0:
			continue
		var f := _at(name, _t)
		if _side == 1:
			f[3] = PI - f[3]
		if stuck < 0.0:  # riscos da velocidade
			var old := _at(name, maxf(_t - 0.045, start))
			_blade(old[0], f[0], 0.0, f[1] * 0.18, 0.0, 1.0, _ink(0.0, 0.45))
		elif stuck < 0.34:  # a tela trinca onde ela crava
			var left := 1.0 - stuck / 0.34
			var rng := RandomNumberGenerator.new()
			rng.seed = i + 40
			for k in 6:
				var way := Vector2.from_angle(TAU * (k + rng.randf_range(-0.3, 0.3)) / 6.0)
				_blade(f[0] + way * f[1] * 0.06, f[0] + way * f[1] * rng.randf_range(0.28, 0.52), 0.0, f[1] * 0.05 * left, 0.0, 1.0, _ink(0.7), true)
		_feather(f[0], f[1] * 0.92, f[2] * 1.35, -f[3], fade)


## A ponta do cabo fica em "tip", e a pena se estende para tras.
func _feather(tip: Vector2, wide: float, tall: float, turn: float, alpha: float) -> void:
	var xf := Transform2D(turn, tip)
	var edge := [PackedVector2Array(), PackedVector2Array()]
	for i in 13:
		var k := i / 12.0
		var y := lerpf(0.24, 1.0, k)
		var bulge := pow(sin(PI * pow(k, 0.72)), 0.75) * 0.20
		for s in 2:
			var cut := 0.045 if (i == 5 and s == 0) or (i == 8 and s == 1) else 0.0  # as falhas que fazem dela uma pena
			edge[s].append(xf * Vector2((bulge - cut) * wide * (s * 2 - 1) + 0.05 * wide * sin(k * 2.4), y * tall))
	var poly: PackedVector2Array = edge[0].duplicate()
	var back: PackedVector2Array = edge[1].duplicate()
	back.reverse()
	poly.append_array(back.slice(1, 12))
	_fill(poly, Color(Kit.VOID, 0.94 * alpha))
	var w := maxf(2.5, wide * 0.026)
	var shaft := PackedVector2Array()
	for i in 9:
		var k := i / 8.0
		shaft.append(xf * Vector2(0.05 * wide * sin(maxf(0.0, (k - 0.24) / 0.76) * 2.4), k * tall * 0.97))
	for i in range(2, 11):  # as barbas
		for s in 2:
			var from := shaft[clampi(int(lerpf(0.24, 1.0, i / 12.0) * 8.0) - 1, 1, 7)]
			_ribbon(PackedVector2Array([from, (edge[s][i] as Vector2).lerp(from, 0.12)]), w * 0.6, _ink(0.0, 0.75 * alpha))
	_ribbon(poly, w * 1.3, _ink(0.0, alpha), true)
	_ribbon(shaft, w * 1.5, _ink(0.75, alpha))


# --------------------------------------------------------------------- estrela

func _draw_estrela() -> void:
	var age := _since_hit()
	if age < 0.06:  # o rastro do voo
		var line := PackedVector2Array()
		for i in 12:
			line.append(_at("A", maxf(_t - 0.012 * i, 0.0))[0])
		if line[0].distance_to(line[11]) > 8.0:
			var wide: float = _at("A", _t)[1] * 0.55
			for i in 11:
				var k := 1.0 - i / 11.0
				_ribbon(PackedVector2Array([line[i], line[i + 1]]), wide * k * k, _ink(0.1, 0.55 * k))
	if age > 0.02:
		for i in 5:
			var s := _at("P%d" % (i + 1), _t)
			if s[1] > 3.0:
				var small: PackedVector2Array = Transform2D(-s[3], s[0]) * Shapes.star(s[1], 0.36)
				_fill(small, _ink(0.15))
				_ribbon(small, 3.0, _ink(0.7), true)
	if age > -0.017 and age < 0.09:  # o estalo do impacto, para ela nao sumir no clarao
		var left := 1.0 - clampf(age / 0.09, 0.0, 1.0)
		_star(_spot(), _unit() * 1.25, Kit.VOID, left)
		_star(_spot(), _unit() * 1.05, Color.WHITE, left)
	var star := _at("A", _t)
	if star[1] < 3.0:
		return
	var burst := clampf(age / 0.06, 0.0, 1.0)
	var poly: PackedVector2Array = Transform2D(-star[3], star[0]) * Shapes.star(star[1], lerpf(0.36, 0.13, burst))
	var fade := 1.0 - smoothstep(0.20, 0.41, age)
	_fill(poly, Color(Kit.VOID, 0.94 * fade))
	if burst > 0.0:
		_fill(poly, _ink(0.75 * (1.0 - clampf(age / 0.16, 0.0, 1.0)), 0.85 * fade * (1.0 - 0.6 * clampf(age / 0.30, 0.0, 1.0))))
	_hatched(poly, _ink(0.0, fade), clampf(star[1] * 0.045, 3.0, 14.0))
	_ribbon(poly, clampf(star[1] * 0.05, 3.0, 15.0), _ink(0.35 + 0.5 * burst, fade), true)


# --------------------------------------------------------------------- circulo

func _draw_circulo() -> void:
	var c := _at("A", _t)
	var age := _since_hit()
	var drawn := clampf(_t / 0.20, 0.0, 1.0)
	var gone := clampf((age - 0.03) / 0.44, 0.0, 1.0)
	if gone >= 1.0:
		return
	var r: float = c[1] * (1.0 if _side == 0 else 1.25)
	var w := _unit() * 0.024 * (1.0 - gone * 0.7)
	var turn: float = -c[3]
	for ring in [[0.955, 1.3], [0.905, 0.6], [0.665, 1.0], [0.30, 1.0]]:
		_ring_of(c[0], r * ring[0], w * ring[1], turn, drawn, gone)
	for q in 3:
		var half: float = [0.47, 0.47, 0.21][q]
		var spin: float = [0.8, -0.8, -2.0][q] * turn + [0.0, PI * 0.25, 0.0][q]
		var line := PackedVector2Array()
		for i in 5:
			line.append(c[0] + Vector2.from_angle(spin + PI * 0.5 * i + PI * 0.25) * half * r * sqrt(2.0))
		_pieces(line, w * (0.8 if q == 2 else 1.0), drawn, gone, q)
	for i in 8:
		if drawn * 8.0 < i + 0.5:
			continue
		var a := TAU * i / 8.0 + turn
		var xf := Transform2D(a, c[0] + Vector2.UP.rotated(a) * r * (0.785 + 0.5 * gone))
		for path: Array in RUNES[i % 4]:
			var line := PackedVector2Array()
			for k in path.size() / 2:
				line.append(xf * (Vector2(path[k * 2], path[k * 2 + 1]) * r * 0.075))
			_ribbon(line, w * 0.9 * (1.0 - gone), _ink(0.35, 1.0 - gone))
	if age > 0.0 and age < 0.16:
		_star(c[0], _unit() * (0.8 + age * 4.0), _ink(0.6), 1.0 - age / 0.16)


## Um anel que se risca a partir do alto e, no estouro, se parte em arcos.
func _ring_of(at: Vector2, r: float, w: float, turn: float, drawn: float, gone: float) -> void:
	if gone <= 0.0:
		_ribbon(_oval(at, r, r, 0.0, 0.008, 0.0, TAU * drawn), w, _ink(0.35), drawn >= 1.0)
		return
	for i in 7:
		var a := TAU * i / 7.0 + turn
		_ribbon(_oval(at, r, r, 0.0, 0.010, a, a + TAU / 7.0 * (1.0 - gone) * 0.92), w * 1.4, _ink(0.35, 1.0 - gone), false, true)


func _pieces(line: PackedVector2Array, w: float, drawn: float, gone: float, salt: int) -> void:
	for i in line.size() - 1:
		if drawn * 4.0 < i:
			return
		var to := line[i].lerp(line[i + 1], minf(drawn * 4.0 - i, 1.0))
		var cut := gone * 0.5
		var push := Vector2.from_angle(salt + i * 1.7) * gone * 40.0
		_ribbon(PackedVector2Array([line[i].lerp(to, cut) + push, to.lerp(line[i], cut) + push]), w, _ink(0.35, 1.0 - gone))


# ------------------------------------------------------------------------ raio

func _draw_raio() -> void:
	var b := _at("A", _t)
	var second := _t > 0.165
	var from := Vector2(size.x * (0.40 if second else 0.62), -30.0)
	var to := Vector2(size.x * (0.60 if second else 0.42), size.y * 0.86) if _side == 0 else _spot() + Vector2(0, 20)
	var fallen := clampf(b[2] / _unit(), 0.0, 1.0)
	var w: float = b[1] * (0.085 if _side == 0 else 0.13)
	var age := _since_hit()
	if w > 0.5:
		var rng := RandomNumberGenerator.new()
		rng.seed = (90 if second else 60) + _tick % 2
		var line := PackedVector2Array([from])
		var side := (to - from).normalized().orthogonal()
		var wide := 105.0 if _side == 0 else 46.0
		var n := 9 if _side == 0 else 6
		for i in range(1, n):
			line.append(from.lerp(to, (i + rng.randf_range(-0.22, 0.22)) / n) + side * wide * (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(0.45, 1.0))
		line.append(to)
		var shown := PackedVector2Array()
		var reach := fallen * (line.size() - 1)
		for i in line.size():
			if i <= int(reach):
				shown.append(line[i])
			elif i == int(reach) + 1:
				shown.append(line[i - 1].lerp(line[i], reach - int(reach)))
		for i in range(2, shown.size() - 1):  # os galhos
			var way := (line[i] - line[i - 1]).normalized().rotated(0.75 if i % 2 == 0 else -0.75)
			var long := wide * rng.randf_range(1.0, 2.1)
			var fork := PackedVector2Array([line[i], line[i] + way * long * 0.45 + side * rng.randf_range(-14.0, 14.0), line[i] + way.rotated(-0.35 if i % 2 == 0 else 0.35) * long])
			_blade(fork[0], fork[1], 0.0, w * 0.55, 0.0, 1.0, _ink(0.2))
			_blade(fork[1], fork[2], 0.0, w * 0.34, 0.0, 1.0, _ink(0.0), true)
		_ribbon(shown, w * 1.9, Color(Kit.VOID, 0.9))
		_ribbon(shown, w, _ink(0.0))
		_ribbon(shown, w * 0.45, _ink(0.95))
	if age > 0.0 and age < 0.40:  # onde cai, a marca queimada
		var left := 1.0 - age / 0.40
		_star(to if _side == 0 else _spot(), _unit() * (0.55 + 0.25 * age), _ink(0.35), left)
