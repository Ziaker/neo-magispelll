class_name Glider
extends Toss
## Aviãozinho: a carta se dobra num avião de papel e voa em curva até o Cemitério, deixando um tracejado de giz. O seu dá a volta por cima
## da mesa; o do oponente passa rente a quem joga. No monte ele se abre de novo.

const KEEL := 0.115                    ## altura do corpo, em larguras de carta
const NOSE := Vector2(0, 0.715)

static var _panels: Array = []         ## cada pedaço da folha: os cantos dela, e as dobras que o levam

var _routes := {}
var _was := {}
var _folds := {}                       ## carta -> as três dobras como a folha dela está agora


func kind() -> int:
	return 1


func _init() -> void:
	gap = 0.16


func act() -> void:
	for i in old.size():
		if not _down.has(old[i]):
			one(i, old[i], t - gap * i)
	for i in old.size():
		trail(i, t - gap * i)


func one(i: int, c: Card, u: float) -> void:
	var v := piece_at("V", u)
	var p := piece_at("P", u)
	if once("folha%d" % i, gap * i + 0.16):
		sheet(c, ArrayMesh.new())
		_folds.erase(c)
	if u >= 0.16:
		var d := piece_at("D", u)
		var left := 1.0 - clampf(p[2], 0.0, 1.0)
		var now: Array = [d[0] * minf(left * 2.0, 1.0), d[1] * minf(left * 1.5, 1.0), d[2] * left]
		if _folds.get(c) != now:  # aberta no voo ela não muda: só se refaz enquanto se dobra
			_folds[c] = now
			folded(_sheets[c].mesh, now[0], now[1], now[2])
		c.param("crease", smoothstep(0.0, 0.25, d[0]) * smoothstep(0.0, 0.3, left))
	if once("dobra%d" % i, gap * i + 0.25):
		fx.sfx("card-flip", 1.0, 0.0)
	rise(i)
	if u < 0.40:
		return
	if not _routes.has(c):
		_routes[c] = route(i)
	var road: Curve3D = _routes[c]
	var far := clampf(v[2], 0.0, 1.0)
	var turned := piece_at("T", u)[2]
	var stand := c.global_transform
	var pose := aim(road, far)
	var size := lerpf(stand.basis.get_scale().x, Arena.PILE * 1.12, smoothstep(0.0, 0.45, far) if side == 0 else smoothstep(0.35, 0.95, far))
	pose = pose.scaled_local(Vector3.ONE * size)
	if v[2] < 0.0:
		pose.origin += pose.basis.y * v[2] * 4.0
	var open := pile()
	var set_ := Transform3D(Basis(pose.basis.get_rotation_quaternion().slerp(open.basis.get_rotation_quaternion(), smoothstep(0.0, 0.75, p[2]))).scaled(Vector3.ONE * lerpf(size, Arena.PILE, p[2])), pose.origin.lerp(open.origin + Vector3.UP * p[1], smoothstep(0.0, 0.5, p[2])))
	c.global_transform = Transform3D(Basis(stand.basis.get_rotation_quaternion().slerp(set_.basis.get_rotation_quaternion(), turned)).scaled(Vector3.ONE * lerpf(stand.basis.get_scale().x, set_.basis.get_scale().x, turned)), stand.origin.lerp(set_.origin, turned))
	if once("voa%d" % i, gap * i + 0.66):
		fx.sfx("card-throw", 1.0, -2.0)
	c.front = ABOVE - 4.0 + 0.05 * i if far < 0.96 else 5.0 + 0.1 * i
	if once("pousa%d" % i, gap * i + 1.52):
		motes(open.origin, 4, 80.0, Vector3.UP, 6.0)
	spikes(open.origin, 70.0, u - 1.52, 6, 30 + i, 6.0)
	if u >= 1.80:
		settle(c)


## O caminho dele no mundo.
func route(i: int) -> Curve3D:
	var a := perch(i).origin
	var end := Arena.GRAVE + Vector3.UP * 0.22
	var k := i - (old.size() - 1) * 0.5
	var way: Array[Vector3]
	if near:
		way = [a, a + Vector3(-1.3, 0.35, -0.9), a + Vector3(-0.3, 0.7, -2.0), Vector3(3.5, 1.15, -1.1), end]
	elif side == 0:
		way = [a, Vector3(-1.5 + 0.35 * k, 1.15, 0.2), Vector3(-1.1 + 0.3 * k, 1.35 + 0.1 * i, -2.3), Vector3(1.5, 1.7 + 0.1 * i, -2.7), Vector3(3.3, 1.0, -1.3), end]
	else:
		way = [a, Vector3(-1.7 + 0.3 * k, 1.6, 0.9), Vector3(-0.75 + 0.2 * k, 2.25, 3.7), Vector3(1.15 + 0.15 * k, 2.35, 3.8), Vector3(2.75, 2.2, 1.5), Vector3(3.15, 1.75, -1.1), end]
	var road := Curve3D.new()
	road.bake_interval = 0.05
	for j in way.size():
		var pull := (way[mini(j + 1, way.size() - 1)] - way[maxi(j - 1, 0)]) * 0.20
		road.add_point(way[j], -pull, pull)
	return road


## A pose de voo: o bico no caminho e a asa caída para dentro da curva.
func aim(road: Curve3D, far: float) -> Transform3D:
	var long := road.get_baked_length()
	var at := road.sample_baked(far * long, true)
	var s := clampf(far, 0.02, 0.97)
	var fore := (road.sample_baked((s + 0.02) * long, true) - road.sample_baked((s - 0.02) * long, true)).normalized()
	var then := (road.sample_baked(minf(s + 0.10, 1.0) * long, true) - road.sample_baked((s + 0.02) * long, true)).normalized()
	var up := (Vector3.UP + (then - fore) * 2.6 + rig.goal.basis.z * (0.45 if side == 0 else 0.9)).normalized()
	var x := fore.cross(up).normalized()
	return Transform3D(Basis(x, fore, x.cross(fore)), at)


## O tracejado que ele deixa: nasce na cauda e se apaga do começo para o fim.
func trail(i: int, u: float) -> void:
	var c := old[i]
	if not _routes.has(c) or u < 0.60:
		return
	var road: Curve3D = _routes[c]
	var long := road.get_baked_length()
	var head := clampf(piece_at("V", u)[2], 0.0, 1.0) * long - 0.55
	var tail := maxf(piece_at("R", u)[2] * (long + 0.2), 0.7)
	var step_ := 0.42
	var j := ceili(tail / step_)
	while (j + 0.55) * step_ < head:
		var line := PackedVector3Array()
		for k in 4:
			line.append(road.sample_baked((j + 0.55 * k / 3.0) * step_, true))
		ribbon(line, 13.0, hollow(0.7), ABOVE - 6.0)
		ribbon(line, 7.0, ink(0.35, clampf((j * step_ - tail) / 0.8 + 0.3, 0.0, 1.0)), ABOVE - 6.0)
		j += 1


# ------------------------------------------------------------------- as dobras

## Refaz a folha com as três dobras (cantos, laterais, corpo e asas) de 0 a 1.
static func folded(mesh: ArrayMesh, corners: float, sides: float, body: float) -> void:
	if _panels.is_empty():
		_cut_paper()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom(0, Color(0, 0, 0, 0))
	var high := deg_to_rad(82.0) * body
	var angle := {"c": deg_to_rad(174.0) * corners, "d": deg_to_rad(173.0) * sides, "w": -(high - deg_to_rad(9.0) * body), "b": high}
	for panel: Dictionary in _panels:
		var out: Array[Vector3] = []
		for q: Vector2 in panel.poly:
			var v := Vector3(q.x, q.y, 0)
			for f: Array in panel.folds:
				var root := Vector3(f[1].x, f[1].y, 0)
				v = root + (v - root).rotated(Vector3(f[2].x, f[2].y, 0), angle[f[0]] * f[3])
			out.append(v)
		for k in range(1, out.size() - 1):
			var tri := [0, k, k + 1]
			var here: Array = [out[0], out[k], out[k + 1]]
			# lados: de fora do pedaço são vincos; os de dentro do leque, não
			var n := out.size()
			var inner := Vector3(_shut(panel, k, angle), _shut(panel, n - 1, angle) if k + 1 == n - 1 else 1.0, _shut(panel, 0, angle) if k == 1 else 1.0)
			if (panel.poly[k] - panel.poly[0]).cross(panel.poly[k + 1] - panel.poly[0]) > 0.0:
				tri = [0, k + 1, k]
				here = [out[0], out[k + 1], out[k]]
				inner = Vector3(inner.x, inner.z, inner.y)
			for j in 3:
				st.set_color(Color(maxf(1.0 if j == 0 else 0.0, inner.x), maxf(1.0 if j == 1 else 0.0, inner.y), maxf(1.0 if j == 2 else 0.0, inner.z), 0.0))
				var q: Vector2 = panel.poly[tri[j]]
				st.set_uv(Vector2(q.x / Card.W + 0.5, 0.5 - q.y / Card.H))
				st.add_vertex(here[j])
	mesh.clear_surfaces()
	st.commit(mesh)


## Corta a folha pelos vincos. "now" é onde o pedaço está depois das dobras já feitas; "poly", o lugar dele na folha lisa.
static func _cut_paper() -> void:
	var h := Card.H * 0.5
	var all: Array = []
	for s: float in [1.0, -1.0]:
		var half := PackedVector2Array([Vector2(0, h), Vector2(0.5 * s, h), Vector2(0.5 * s, -h), Vector2(0, -h)])
		var bits: Array = [{"poly": half, "now": half.duplicate(), "folds": []}]
		bits = _crease(bits, "c", NOSE, Vector2(s, -1).normalized(), s, true)
		bits = _crease(bits, "d", NOSE, Vector2(s * sin(PI / 8.0), -cos(PI / 8.0)), s, true)
		bits = _crease(bits, "w", Vector2(KEEL * s, 0), Vector2(0, -1), s, false)
		for bit: Dictionary in bits:
			bit.folds.append(["b", Vector2.ZERO, Vector2(0, -1), s])
			bit.edges = _edges(bit, s)
		all.append_array(bits)
	_panels = all


## 1 = este lado ainda não é um vinco: a dobra dele nem começou.
static func _shut(panel: Dictionary, edge: int, angle: Dictionary) -> float:
	var name: String = panel.edges[edge]
	return 1.0 if name != "" and absf(angle[name]) < 0.45 else 0.0


## Que dobra passa em cada lado do pedaço; vazio = a borda da folha.
static func _edges(bit: Dictionary, s: float) -> Array:
	var out := []
	var stages := [["c", NOSE, Vector2(s, -1).normalized()], ["d", NOSE, Vector2(s * sin(PI / 8.0), -cos(PI / 8.0))], ["w", Vector2(KEEL * s, 0), Vector2(0, -1)], ["b", Vector2.ZERO, Vector2(0, -1)]]
	var n: int = bit.poly.size()
	for i in n:
		var a: Vector2 = bit.poly[i]
		var b: Vector2 = bit.poly[(i + 1) % n]
		var name := ""
		for st: Array in stages:
			var root: Vector2 = st[1]
			var way: Vector2 = st[2]
			if absf(way.cross(a - root)) < 0.001 and absf(way.cross(b - root)) < 0.001:
				name = st[0]
				break
			if st[0] in ["c", "d"] and bit.folds.any(func(f: Array) -> bool: return f[0] == st[0]):
				a = root + (a - root).reflect(way)
				b = root + (b - root).reflect(way)
		out.append(name)
	return out


## Divide cada pedaço pela reta e entrega à dobra o lado de fora ("s": 1 = direita).
static func _crease(bits: Array, name: String, root: Vector2, way: Vector2, s: float, over: bool) -> Array:
	var out := []
	for bit: Dictionary in bits:
		for outer in [false, true]:
			var poly := PackedVector2Array()
			var now := PackedVector2Array()
			var n: int = bit.poly.size()
			for i in n:
				var a: Vector2 = bit.now[i]
				var b: Vector2 = bit.now[(i + 1) % n]
				var da := way.cross(a - root) * s
				var db := way.cross(b - root) * s
				if (da >= -0.00001) == outer or absf(da) < 0.00001:
					poly.append(bit.poly[i])
					now.append(a)
				if da * db < -0.0000001:
					var k := da / (da - db)
					poly.append((bit.poly[i] as Vector2).lerp(bit.poly[(i + 1) % n], k))
					now.append(a.lerp(b, k))
			if poly.size() < 3 or _area(poly) < 0.0001:
				continue
			var folds: Array = bit.folds.duplicate()
			if outer:
				folds.append([name, root, way, s])
				if over:
					for i in now.size():
						now[i] = root + (now[i] - root).reflect(way)
			out.append({"poly": poly, "now": now, "folds": folds})
	return out


static func _area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for i in poly.size():
		sum += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(sum) * 0.5
