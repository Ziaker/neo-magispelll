class_name TableText
extends MeshInstance3D
## Numero ou texto curto a giz, preso ao mundo da mesa. "high" = altura de um algarismo, em metros; "tall" estica o texto deitado, para a
## perspectiva nao o achatar.

const LAID := Quaternion(-0.70710678, 0.0, 0.0, 0.70710678)

static var _digit := 0.0       ## altura de um algarismo na malha, com a fonte de agora
static var _kept := {}          ## texto -> malha: montar uma leva varios milissegundos, e os mesmos numeros voltam o tempo todo
static var _signs := {}         ## e cada letra, ja em triangulos: um texto novo so as poe lado a lado
static var _kept_font: Font     ## a fonte das guardadas

var text := ""
var high := 0.5
var wide := 9.0                ## largura maxima: texto maior encolhe
var tall := 1.0
var ink := Kit.CREAM
var goal := 1.0                ## 1 = a vista, 0 = apagado; no meio, mais fraco
var box := Vector2.ZERO        ## o fundo cobre este tamanho exato, em metros, em vez de seguir o texto
var back: MeshInstance3D       ## o que ha atras do texto, apagado para ele ser lido
var _now := 0.0
var _pop := 1.0
var _fit := 1.0
var _mat := Kit.material("tampo")
var _sent := []                ## o que ja foi para os materiais


func setup(height: float, most := 9.0, stretch := 1.0, front := 0.3) -> TableText:
	high = height
	wide = most
	tall = stretch
	_mat.set_shader_parameter("front", front)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	return self


## Apaga o que esta atras do texto. Com "size", um retangulo desse tamanho.
func wiped(front := 0.12, size := Vector2.ZERO) -> TableText:
	box = size
	_sent = []
	back = MeshInstance3D.new()
	back.mesh = QuadMesh.new()
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back.material_override = Kit.material("apagado", {"front": front, "crisp": 1.0 if size != Vector2.ZERO else 0.0})
	back.material_override.render_priority = -1
	back.position.z = -0.002
	add_child(back)
	return self


## Deitado no tampo, com o pe para quem joga.
func lay(at: Vector3) -> void:
	if position == at and quaternion.is_equal_approx(LAID):
		return
	position = at
	quaternion = LAID


static func _mesh(t: String) -> Mesh:
	if _kept_font != Kit.FONT:
		_kept_font = Kit.FONT
		_kept.clear()
		_signs.clear()
	if not _kept.has(t):
		if _kept.size() > 200:
			_kept.clear()
		_kept[t] = _made(t)
	return _kept[t]


## O motor nao monta em malha alguns algarismos da Fredoka e da Playfair, que tem contornos cruzados: nelas a malha e feita aqui.
static func _made(t: String) -> Mesh:
	if not Kit.FONT.resource_path.ends_with("Giz.ttf"):
		return _built(t)
	var ts := TextServerManager.get_primary_interface()
	var line := ts.create_shaped_text()
	ts.shaped_text_add_string(line, t, Kit.FONT.get_rids(), 96)
	var pen := -ts.shaped_text_get_size(line).x / 2.0
	var at := PackedVector3Array()
	for g: Dictionary in ts.shaped_text_get_glyphs(line):
		at.append_array(Transform3D(Basis(), Vector3(pen * 0.01, 0.0, 0.0)) * _sign(t.substr(g.start, g.end - g.start)))
		pen += g.advance * g.repeat
	ts.free_rid(line)
	return _flat(at)


## Uma letra sozinha, que comeca na origem.
static func _sign(one: String) -> PackedVector3Array:
	if not _signs.has(one):
		var m := TextMesh.new()
		m.text = one
		m.font = Kit.FONT
		m.font_size = 96
		m.pixel_size = 0.01
		m.depth = 0.0
		var out := PackedVector3Array()
		if m.get_aabb().size.x > 0.0:  # o espaco nao tem desenho
			var data := m.surface_get_arrays(0)
			var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var half := Vector3(Kit.FONT.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * 0.005, 0.0, 0.0)
			for v: int in data[Mesh.ARRAY_INDEX]:
				out.append(points[v] + half)
		_signs[one] = out
	return _signs[one]


static func _flat(at: PackedVector3Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	if not at.is_empty():
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = at
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return out


static func _built(t: String) -> ArrayMesh:
	var ts := TextServerManager.get_primary_interface()
	var line := ts.create_shaped_text()
	ts.shaped_text_add_string(line, t, Kit.FONT.get_rids(), 96)
	var pen := Vector2(-ts.shaped_text_get_size(line).x / 2.0, (ts.shaped_text_get_descent(line) - ts.shaped_text_get_ascent(line)) / 2.0)
	var all := PackedVector3Array()
	for g: Dictionary in ts.shaped_text_get_glyphs(line):
		if g.font_rid.is_valid():
			if not _signs.has(g.index):
				var one := PackedVector2Array()
				for shape: PackedVector2Array in _shapes(ts.font_get_glyph_contours(g.font_rid, 96, g.index)):
					for i in Geometry2D.triangulate_polygon(shape):
						one.append(shape[i])
				_signs[g.index] = one
			for p: Vector2 in _signs[g.index]:
				var v: Vector2 = (pen + (g.offset + p) * Vector2(1, -1)) * 0.01
				all.append(Vector3(v.x, v.y, 0.0))
		pen.x += g.advance * g.repeat
	ts.free_rid(line)
	var box := _flat(all).get_aabb()
	# na altura em que a letra a giz escreve: sem isto os algarismos antigos da Playfair, que descem da linha, saem do lugar
	var up := box.size.y * 0.1 - box.get_center().y
	return _flat(Transform3D(Basis(), Vector3(0, up, 0)) * all)


## O desenho de uma letra em poligonos simples, sem furos: cada furo e partido ao meio por um corte.
static func _shapes(drawn: Dictionary) -> Array:
	var full: Array = []
	var holes: Array = []
	var start := 0
	for end: int in drawn.get("contours", []):
		var ring := _ring(drawn.points.slice(start, end + 1))
		start = end + 1
		if ring.size() < 3:
			continue
		if Geometry2D.is_polygon_clockwise(ring) == bool(drawn.orientation):
			holes.append(ring)
			continue
		for clean in Geometry2D.offset_polygon(ring, 0.05):  # um fio de folga desfaz o contorno que cruza a si mesmo
			(holes if Geometry2D.is_polygon_clockwise(clean) else full).append(clean)
	var solid: Array = []
	for ring: PackedVector2Array in full:
		var joined: Array = [ring]
		for other: PackedVector2Array in solid:
			var both := Geometry2D.merge_polygons(joined[0], other)
			if both.size() == 1:
				joined[0] = both[0]
			else:
				joined.append(other)
		solid = joined
	for hole: PackedVector2Array in holes:
		var mid := 0.0
		for v in hole:
			mid += v.x / hole.size()
		var next: Array = []
		for part: PackedVector2Array in solid:
			for x: float in [mid - 1000.0, mid]:
				var half := PackedVector2Array([Vector2(x, -1000), Vector2(x + 1000, -1000), Vector2(x + 1000, 1000), Vector2(x, 1000)])
				for piece in Geometry2D.intersect_polygons(part, half):
					next.append_array(Geometry2D.clip_polygons(piece, hole))
		solid = next
	return solid


## As curvas do contorno em segmentos. "z" diz o que o ponto e: 1 = no contorno, 0 = controle da curva.
static func _ring(raw: PackedVector3Array) -> PackedVector2Array:
	var p: Array[Vector3] = []
	for i in raw.size():
		var a := raw[i]
		var b := raw[(i + 1) % raw.size()]
		p.append(a)
		if int(a.z) & 1 == 0 and int(b.z) & 1 == 0:
			p.append(Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, 1))
	while not p.is_empty() and int(p[0].z) & 1 == 0:
		p.append(p.pop_front())
	var out := PackedVector2Array()
	for i in p.size():
		var a := Vector2(p[i].x, p[i].y)
		if int(p[i].z) & 1:
			if out.is_empty() or out[-1].distance_to(a) > 0.05:
				out.append(a)
			continue
		var next := p[(i + 1) % p.size()]
		for k in range(1, 8):
			out.append(out[-k].lerp(a, k / 8.0).lerp(a.lerp(Vector2(next.x, next.y), k / 8.0), k / 8.0))
	return out


func write(t: String, color: Color = ink, bounce := true) -> void:
	ink = color
	if t == text:
		return
	if _digit == 0.0:
		_digit = _mesh("8").get_aabb().size.y
	text = t
	mesh = _mesh(t)
	var full := mesh.get_aabb()
	_fit = minf(high / _digit, wide / maxf(full.size.x, 0.001))
	if back != null and box == Vector2.ZERO:
		_cover(Vector2(full.size.x + 0.45, _digit * 1.75), Vector3(full.get_center().x, full.get_center().y, -0.002))
	if bounce and _now > 0.0:
		_pop = 1.35


## A fonte equipada mudou.
func redo() -> void:
	_digit = 0.0
	var t := text
	text = ""
	write(t, ink, false)


func _cover(size: Vector2, at: Vector3) -> void:
	back.mesh.size = size
	back.position = at
	back.material_override.set_shader_parameter("quad", size)


func _process(delta: float) -> void:
	_now = move_toward(_now, goal, delta / 0.22)
	_pop = move_toward(_pop, 1.0, delta * 2.2)
	visible = _now > 0.01 and text != ""
	if not visible:
		return
	var now := [_now, _pop, goal > 0.0, ink, _fit, tall]
	if now == _sent:
		return
	_sent = now
	scale = Vector3(_fit, _fit * tall, _fit) * _pop
	_mat.set_shader_parameter("shown", 1.0 if goal > 0.0 else _now)
	_mat.set_shader_parameter("ink", ink.lerp(Kit.VOID, 1.0 - _now))
	if back != null:
		if box != Vector2.ZERO:
			_cover(box / Vector2(_fit, _fit * tall), Vector3(0, 0, -0.002))
		back.material_override.set_shader_parameter("shown", _now)
