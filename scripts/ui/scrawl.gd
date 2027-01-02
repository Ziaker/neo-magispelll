class_name Scrawl
extends MeshInstance3D
## Borda rabiscada em volta de uma carta: quatro lados repassados que cruzam nas quinas e um
## vaivem de giz sem interrupcao por fora deles. E refeita 8 vezes por segundo.

const POSES := 8               ## desenhos diferentes; no fim deles a onda andou um passo inteiro e o ciclo emenda
const RATE := 8.0
const STROKES := 118           ## idas e voltas do giz em volta da carta

static var _poses: Array[ArrayMesh] = []

var card: Card
var drawn := 0.0
var _seed := 0
var _t := 0.0
var _mat: ShaderMaterial
var _drawn_sent := -1.0
var _front_sent: Variant = null


func wrap(c: Card, which: int) -> Scrawl:
	card = c
	_seed = which
	while _poses.size() < POSES:
		prepare()
	_mat = Kit.material("rabisco", {"ink": Kit.CREAM, "seed": which * 7.3})
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.z = 0.006
	c.body.add_child(self)
	return self


## Monta mais um desenho, se ainda falta algum: a abertura pede um por quadro.
static func prepare() -> void:
	if _poses.size() < POSES:
		_poses.append(_pose(_poses.size()))


func _process(delta: float) -> void:
	_t += delta
	var pose := _poses[(int(_t * RATE) + _seed * 3) % POSES]
	if mesh != pose:
		mesh = pose
	var on := drawn > 0.001
	if visible != on:
		visible = on
	if _drawn_sent != drawn:
		_drawn_sent = drawn
		_mat.set_shader_parameter("drawn", drawn)
	if _front_sent != card.front:
		_front_sent = card.front
		_mat.set_shader_parameter("front", card.front)


## Ponto na volta da carta: u de 0 a 1, a partir do canto de cima a esquerda.
static func _edge(u: float) -> Vector2:
	var w := Card.W
	var h := Card.H
	var s := fposmod(u, 1.0) * 2.0 * (w + h)
	if s < w:
		return Vector2(-w * 0.5 + s, h * 0.5)
	s -= w
	if s < h:
		return Vector2(w * 0.5, h * 0.5 - s)
	s -= h
	if s < w:
		return Vector2(w * 0.5 - s, -h * 0.5)
	return Vector2(-w * 0.5, -h * 0.5 + s - w)


static func _pose(i: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + i
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# O vaivem: um risco so, sem levantar o giz, que vai e volta inclinado por toda a borda. As pontas
	# crescem e encolhem em ondas que correm em volta da carta.
	for layer in 2:
		var zig := PackedVector2Array()
		var n: int = [STROKES, STROKES / 2][layer]
		for j in n * 2 + 1:
			var u := j / (n * 2.0)
			var wave := 0.5 + 0.5 * sin((u * 6.0 - float(i) / POSES) * TAU)
			var reach := 0.0
			if j % 2 == 0:
				reach = 0.030 + 0.048 * wave + rng.randf_range(-0.012, 0.020)
				u += [0.0085, -0.0100][layer]
			else:
				reach = rng.randf_range(-0.022, 0.006)
			var e: Vector2 = _edge(u + rng.randf_range(-0.0012, 0.0012))
			zig.append(e * (Vector2.ONE + Vector2(reach / 0.5, reach / 0.715)))
		_ribbon(st, zig, [0.0082, 0.0062][layer], 0.0, 1.0, [0.92, 0.74][layer])
	# Os quatro lados, duas vezes cada um, passando das quinas.
	var c := [Vector2(-0.5, 0.715), Vector2(0.5, 0.715), Vector2(0.5, -0.715), Vector2(-0.5, -0.715)]
	for lap in 2:
		for side in 4:
			var a: Vector2 = c[side]
			var b: Vector2 = c[(side + 1) % 4]
			var dir := (b - a).normalized()
			var out := Vector2(-dir.y, dir.x)
			var off: float = [0.004, 0.022][lap]
			a += -dir * rng.randf_range(0.02, 0.085) + out * (off + rng.randf_range(-0.012, 0.012))
			b += dir * rng.randf_range(0.02, 0.085) + out * (off + rng.randf_range(-0.012, 0.012))
			var bow := rng.randf_range(-0.014, 0.014)
			var p1 := rng.randf() * TAU
			var line := PackedVector2Array()
			for j in 19:
				var u := j / 18.0
				line.append(a.lerp(b, u) + out * (sin(u * PI) * bow + sin(u * 11.0 + p1) * 0.0045))
			_ribbon(st, line, [0.0185, 0.0120][lap], side * 0.25, side * 0.25 + 0.25, [1.0, 0.92][lap])
	return st.commit()


## Traco com largura: afina nas pontas. from/to: quando ele e desenhado.
static func _ribbon(st: SurfaceTool, line: PackedVector2Array, half: float, from: float, to: float, light: float) -> void:
	var last := line.size() - 1
	var rows := []
	for j in last + 1:
		var dir := (line[mini(j + 1, last)] - line[maxi(j - 1, 0)]).normalized()
		var u := float(j) / last
		var w := half * (0.35 + 0.65 * minf(1.0, minf(j, last - j) / 3.0)) * (1.0 + 0.22 * sin(j * 1.7))
		rows.append([line[j], Vector2(-dir.y, dir.x) * w, lerpf(from, to, u)])
	st.set_color(Color(light, 0, 0))
	for j in last:
		for v: Array in [[j, -1.0], [j, 1.0], [j + 1, 1.0], [j, -1.0], [j + 1, 1.0], [j + 1, -1.0]]:
			var r: Array = rows[v[0]]
			var p: Vector2 = r[0] + r[1] * v[1]
			st.set_uv(Vector2(r[2], v[1]))
			st.add_vertex(Vector3(p.x, p.y, 0.0))
