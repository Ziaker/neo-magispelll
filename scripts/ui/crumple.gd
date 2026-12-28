class_name Crumple
extends Toss
## Bolinha: a carta é amassada em três apertos, vira uma bola de papel e é arremessada no Cemitério, onde quica e se desamassa.

const COLS := 6
const ROWS := 8
const BALL := 0.30                     ## raio, em larguras de carta

static var _paper: ArrayMesh           ## a folha com o lugar de cada ponto na bola: o amasso acontece no shader


func act() -> void:
	for i in old.size():
		var c := old[i]
		if not _down.has(c):
			one(i, c, t - gap * i)


func one(i: int, c: Card, u: float) -> void:
	var v := piece_at("V", u)
	var b := piece_at("B", u)
	var a := piece_at("A", u)
	var p := piece_at("P", u)
	if once("folha%d" % i, gap * i + 0.17):
		sheet(c, paper())
	if u < 0.52:
		rise(i)
		c.global_transform = c.global_transform.scaled_local(Vector3.ONE * a[3])
	var here := c.global_position
	for k in 3:
		var when: float = [0.23, 0.34, 0.45][k]
		if once("aperta%d%d" % [i, k], gap * i + when):
			fx.sfx("card-shatter", 1.5 + 0.2 * k, -13.0 + 2.0 * k)
		if k == 2:
			spikes(here, card_w(c) * 0.46, u - when, 7, 3 * i, ABOVE - 1.3)
	c.param("crush", minf(a[2], p[2]))
	c.param("crease", 1.0)
	if u < 0.52:
		return
	var from := perch(i)
	var to := pile()
	var before := c.global_position
	var far := clampf(v[2], -0.2, 1.0)
	leap(c, from, to, far, (300.0 if side == 0 else 230.0) * 4.0 * maxf(far, 0.0) * (1.0 - far) if not near else 170.0 * 4.0 * maxf(far, 0.0) * (1.0 - far), 0.0)
	var up := Vector3.UP * Arena.PILE * (BALL * minf(p[2] * 1.4, 1.0) * smoothstep(0.75, 1.0, far) + b[1])
	var axis := Vector3(1.0, 0.35, 0.2 * (1 - 2 * (i % 2))).normalized()
	c.global_transform = Transform3D(c.global_transform.basis * Basis(axis, deg_to_rad(v[5])), c.global_position + up)
	c.body.scale = Vector3(1.0, 1.0, 1.0) * lerpf(1.0, b[3], 0.6)
	if far > 0.04 and far < 0.98:
		streaks(spot(px(c.global_position) - (px(c.global_position) - px(before)) * 5.0, depth(before)), c.global_position, card_w(c) * 0.24, 4, 9.0, 0.9 * sin(PI * far), 60 + i, ABOVE - 5.0)
	if once("arremessa%d" % i, gap * i + 0.60):
		fx.sfx("card-play", 1.25 + 0.05 * i, -6.0)
	if once("bate%d" % i, gap * i + 0.96):
		fx.sfx("card-play", 0.85 + 0.05 * i, -5.0)
		motes(to.origin, 5, 90.0, Vector3.UP, 6.0)
		rig.shake(0.018, 0.08)
	spikes(to.origin, 80.0, u - 0.96, 6, 20 + i, 6.0)
	c.front = ABOVE - 4.0 + 0.05 * i if far < 0.9 else 5.0 + 0.1 * i
	if u >= 1.28:
		c.body.scale = Vector3.ONE
		settle(c)
		fx.sfx("card-flip", 1.2, -12.0)


## Largura da carta na tela agora.
func card_w(c: Card) -> float:
	return card_px(c.global_position, maxf(c.global_transform.basis.get_scale().x, 0.01))


## A folha em grade torta. CUSTOM0 leva cada ponto para a casca de uma bola irregular, com a face para fora.
static func paper() -> ArrayMesh:
	if _paper != null:
		return _paper
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var flat: Array[Vector3] = []
	var ball: Array[Color] = []
	for y in ROWS + 1:
		for x in COLS + 1:
			var p := Vector2(float(x) / COLS, float(y) / ROWS)
			if x > 0 and x < COLS:
				p.x += rng.randf_range(-0.34, 0.34) / COLS
			if y > 0 and y < ROWS:
				p.y += rng.randf_range(-0.34, 0.34) / ROWS
			flat.append(Vector3((p.x - 0.5) * Card.W, (p.y - 0.5) * Card.H, 0))
			var turn := (p.x - 0.5) * TAU
			var high := (p.y - 0.5) * PI
			var r := BALL * rng.randf_range(0.74, 1.12)
			var at := Vector3(sin(turn) * cos(high), sin(high), cos(turn) * cos(high)) * r
			var inner := 1.0 - maxf(absf(p.x - 0.5), absf(p.y - 0.5)) * 2.0
			ball.append(Color(at.x, at.y, at.z, clampf(inner * 0.75 + rng.randf() * 0.25, 0.0, 1.0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for y in ROWS:
		for x in COLS:
			var a := y * (COLS + 1) + x
			var b := a + 1
			var c := a + COLS + 1
			var d := c + 1
			for tri: Array in ([[a, c, d], [a, d, b]] if (x + y) % 2 == 0 else [[a, c, b], [b, c, d]]):
				var kept := [_ridge(tri[1], tri[2]), _ridge(tri[0], tri[2]), _ridge(tri[0], tri[1])]  # so parte dos vincos leva giz
				for k in 3:
					st.set_color(Color(1.0 if k == 0 or not kept[0] else 0.0, 1.0 if k == 1 or not kept[1] else 0.0, 1.0 if k == 2 or not kept[2] else 0.0, 1.0))
					st.set_uv(Vector2(flat[tri[k]].x / Card.W + 0.5, 0.5 - flat[tri[k]].y / Card.H))
					st.set_custom(0, ball[tri[k]])
					st.add_vertex(flat[tri[k]])
	_paper = st.commit()
	return _paper


## O mesmo sorteio dos dois lados do vinco.
static func _ridge(a: int, b: int) -> bool:
	return (mini(a, b) * 31 + maxi(a, b) * 17) % 10 < 7
