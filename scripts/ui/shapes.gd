class_name Shapes
extends RefCounted
## Malhas geradas por codigo: mesa inteira e quebrada, cartas, icone, lascas e tracos.


static func star(r: float, inner := 0.28, points := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := PI * i / points
		out.append(Vector2(sin(a), -cos(a)) * (r if i % 2 == 0 else r * inner))
	return out


static func heart(r: float, seg := 28) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in seg:
		var t := TAU * i / seg
		out.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * r / 17.0)
	return out


static func closed(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(poly)
	out.append(poly[0])
	return out


static func _tri_facing(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, dir: Vector3) -> void:
	# No Godot a frente e horaria: normal = (c - a) x (b - a).
	if (c - a).cross(b - a).dot(dir) < 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


# ------------------------------------------------------------------------ mesa

static func _table_tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom(0, Color(0, 0, 0, 0))
	st.set_uv2(Vector2.ONE)
	return st


static func _table_vertex(st: SurfaceTool, p: Vector2, y: float) -> void:
	st.set_uv(p)
	st.add_vertex(Vector3(p.x, y, p.y))


## Parede vertical entre dois pontos da borda. O UV nao muda na altura.
static func _table_wall(st: SurfaceTool, a: Vector2, b: Vector2, thick: float) -> void:
	var out := (b - a).orthogonal().normalized()
	st.set_normal(Vector3(out.x, 0, out.y))
	for v in [[a, 0.0], [b, -thick], [b, 0.0], [a, 0.0], [a, -thick], [b, -thick]]:
		_table_vertex(st, v[0], v[1])


## Tampo inteiro, em grade fina para a onda passar.
static func table_top(half: Vector2, nx: int, nz: int, thick: float) -> ArrayMesh:
	var st := _table_tool()
	var cell := Vector2(half.x * 2.0 / nx, half.y * 2.0 / nz)
	st.set_normal(Vector3.UP)
	for ix in nx:
		for iz in nz:
			var a := -half + Vector2(ix, iz) * cell
			for d in [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2(0, 1)]:
				_table_vertex(st, a + d * cell, 0.0)
	var corners := [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]
	for i in 4:
		for s in 12:
			_table_wall(st, corners[i].lerp(corners[(i + 1) % 4], s / 12.0), corners[i].lerp(corners[(i + 1) % 4], (s + 1) / 12.0), thick)
	return st.commit()


## O mesmo tampo partido em cacos: pequenos no centro, onde o golpe cai, e grandes nas bordas.
static func table_broken(half: Vector2, thick: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var seeds := PackedVector2Array([Vector2(0.04, -0.03)])
	for ring in [[0.42, 6], [0.92, 9], [1.50, 12], [2.20, 14], [2.95, 14], [3.70, 12]]:
		for i in ring[1]:
			var p: Vector2 = Vector2.from_angle(TAU * (i + rng.randf_range(-0.32, 0.32)) / ring[1]) * ring[0] * rng.randf_range(0.88, 1.12)
			if absf(p.x) < half.x and absf(p.y) < half.y:
				seeds.append(p)
	var cells := []
	for i in seeds.size():
		var cell := PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
		for j in seeds.size():
			if j != i:
				cell = _cut(cell, (seeds[i] + seeds[j]) * 0.5, seeds[j] - seeds[i])
		var c := Vector2.ZERO
		for p in cell:
			c += p / cell.size()
		cells.append([cell, c, rng.randf()])
	# Os tampos primeiro, e os de ca antes dos de la: o que fica escondido atras deles a placa de video nem calcula.
	cells.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y > b[1].y)
	var st := _table_tool()
	for part in 3:   # tampo, parede e fundo
		for one: Array in cells:
			var cell: PackedVector2Array = one[0]
			var c: Vector2 = one[1]
			st.set_custom(0, Color(c.x, c.y, one[2], 1.0))
			for k in cell.size():
				var a := cell[k]
				var b := cell[(k + 1) % cell.size()]
				if a.distance_to(b) < 0.001:
					continue
				if part == 1:
					st.set_uv2(Vector2.ONE)
					_table_wall(st, a, b, thick)
					continue
				var tall := absf((c - a).dot((b - a).orthogonal().normalized()))
				st.set_normal(Vector3.UP if part == 0 else Vector3.DOWN)
				for v in [[c, 1.0], [a, 0.0], [b, 0.0]] if part == 0 else [[c, 1.0], [b, 0.0], [a, 0.0]]:
					st.set_uv2(Vector2(v[1], tall))
					_table_vertex(st, v[0], 0.0 if part == 0 else -thick)
	return st.commit()


## Fica com a parte do poligono que esta do lado de ca da reta.
static func _cut(poly: PackedVector2Array, at: Vector2, normal: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := (a - at).dot(normal)
		var db := (b - at).dot(normal)
		if da <= 0.0:
			out.append(a)
		if da * db < 0.0:
			out.append(a.lerp(b, da / (da - db)))
	return out


# ---------------------------------------------------------------------- cartas

## Superficies 0 frente (+Z), 1 verso (-Z), 2 borda. Dividida na altura para poder envergar.
static func card(w: float, h: float, thick: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var rows := 8
	for face in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := thick * (0.5 if face == 0 else -0.5)
		for i in rows:
			for d in ([[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]] if face == 0 else [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]):
				var u := float(d[0])
				var v := float(i + d[1]) / rows
				st.set_uv(Vector2(u if face == 0 else 1.0 - u, 1.0 - v))
				st.add_vertex(Vector3((u - 0.5) * w, (v - 0.5) * h, z))
		st.commit(mesh)
	var edge := SurfaceTool.new()
	edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := PackedVector2Array()
	for i in rows + 1:
		line.append(Vector2(w * 0.5, (float(i) / rows - 0.5) * h))
	for i in rows + 1:
		line.append(Vector2(-w * 0.5, (0.5 - float(i) / rows) * h))
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var out := Vector3(a.x + b.x, a.y + b.y, 0)
		var a0 := Vector3(a.x, a.y, thick * 0.5)
		var b0 := Vector3(b.x, b.y, thick * 0.5)
		var d := Vector3(0, 0, -thick)
		_tri_facing(edge, a0, b0, b0 + d, out)
		_tri_facing(edge, a0, b0 + d, a0 + d, out)
	edge.commit(mesh)
	return mesh


# --------------------------------------------------------------------- efeitos

static var _sparks := {}

## Quads de lascas: x = -1 ou 1, y = 0 ou 1, e 8 sorteios por lasca em CUSTOM0 e CUSTOM1.
static func sparks(n: int) -> ArrayMesh:
	if _sparks.has(n):
		return _sparks[n]
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i in n:
		st.set_custom(0, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		st.set_custom(1, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		for v in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)]:
			st.add_vertex(v)
	var mesh := st.commit()
	# As lascas voam para longe da malha original.
	mesh.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	_sparks[n] = mesh
	return mesh


# ----------------------------------------------------------------------- icone

static func _leaf(length: float, width: float, seg := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in seg + 1:
		var t := float(i) / seg
		out.append(Vector2((t - 0.5) * length, -sin(PI * t) * width * 0.42))
	for i in range(1, seg):
		var t := 1.0 - float(i) / seg
		out.append(Vector2((t - 0.5) * length, sin(PI * t) * width * 0.58))
	return out


## Icone da Besta no original: dois olhos inclinados e o sorriso com presas.
## Ordem: olho da esquerda da tela, olho da direita, boca. Y para baixo.
static func beast_icon() -> Array[PackedVector2Array]:
	var parts: Array[PackedVector2Array] = []
	for sx in [-1.0, 1.0]:
		var eye := PackedVector2Array()
		for p in _leaf(0.62, 0.42):
			eye.append(p.rotated(0.62) * Vector2(-sx, 1) + Vector2(0.62 * sx, -0.42))
		parts.append(eye)
	var grin := PackedVector2Array()
	for i in 13:
		var t := -1.0 + 2.0 * i / 12.0
		grin.append(Vector2(t * 0.82, 0.12 + 0.30 * (1.0 - t * t)))
	for p in [Vector2(0.55, 0.86), Vector2(0.45, 0.50), Vector2(0.0, 0.62), Vector2(-0.45, 0.50), Vector2(-0.55, 0.86)]:
		grin.append(p)
	parts.append(grin)
	return parts


## Placa deitada (plano XZ) com o contorno dado.
static func slab(poly: PackedVector2Array, top: float, bottom: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tris := Geometry2D.triangulate_polygon(poly)
	for t in range(0, tris.size(), 3):
		var v: Array[Vector3] = []
		for k in 3:
			v.append(Vector3(poly[tris[t + k]].x, top, poly[tris[t + k]].y))
		_tri_facing(st, v[0], v[1], v[2], Vector3.UP)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var out := Vector3(a.x + b.x, 0, a.y + b.y)
		_tri_facing(st, Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(b.x, bottom, b.y), out)
		_tri_facing(st, Vector3(a.x, top, a.y), Vector3(b.x, bottom, b.y), Vector3(a.x, bottom, a.y), out)
	st.generate_normals()
	return st.commit()


## Linha de giz: fita tremida deitada, passando varias vezes pelo mesmo caminho.
static func scribble(paths: Array, width: float, jitter: float, passes: int, seed_value: int, y := 0.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for path in paths:
		for pass_i in passes:
			var pts := PackedVector2Array()
			for i in path.size() - 1:
				var a: Vector2 = path[i]
				var b: Vector2 = path[i + 1]
				var steps := maxi(1, int(a.distance_to(b) / 0.16))
				for s in steps:
					pts.append(a.lerp(b, float(s) / steps) + Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter)))
			pts.append(path[path.size() - 1] + Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter)))
			for i in pts.size() - 1:
				var d := (pts[i + 1] - pts[i]).normalized()
				var n := Vector2(-d.y, d.x) * width * rng.randf_range(0.35, 0.65)
				var e := d * width * 0.3
				var q := [pts[i] - n - e, pts[i] + n - e, pts[i + 1] + n + e, pts[i + 1] - n + e]
				for idx in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(Vector3(q[idx].x, y, q[idx].y))
	return st.commit()
