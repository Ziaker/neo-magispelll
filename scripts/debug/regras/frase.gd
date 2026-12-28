extends "res://scripts/debug/regras/tela.gd"
## Opcao 2, Frase: as regras sao um texto a giz na mesa. As palavras azuis mudam: um toque troca as que so tem dois
## valores; as de numero abrem os valores no pe da mesa.

const TOP := 335.0
const STEP := 118.0
const SIZE := 98.0
const ROOM := 930.0
## Cada linha: pedacos de texto; um numero e a regra que fica ali.
const LINES := [["Cada um compra"], [DRAW], ["e descarta", TOSS], ["por turno."], ["As cartas Monstro"], [MONSTER], ["Com 20 no Cemitério,"], [SHUFFLE], ["ao baralho."]]
const GAPS := [0.0, 0.0, 0.0, 0.0, 22.0, 22.0, 44.0, 44.0, 44.0]  ## respiro entre as frases

var _bits := []                  ## por linha: [Escrita, regra ou -1]
var _open_rule := -1
var _hint: Node3D
var _picks := {}                 ## valor -> Escrita
var _ring := MeshInstance3D.new()
var _mat := ShaderMaterial.new()


func build() -> void:
	look(66.0, 0.30)
	table(215, 1735, 470, Kit.PRIMARY[0])
	for i in LINES.size():
		var line := []
		for bit in LINES[i]:
			var w: Node3D = Escrita.new().setup(self, Vector2(540, _y(i)), SIZE, Kit.CREAM, -1)
			w.under = bit is int
			line.append([w, bit if bit is int else -1])
		_bits.append(line)
	_hint = Escrita.new().setup(self, Vector2(540, 1560), 70, Kit.CREAM, 0, 900)
	_mat.shader = Escrita.SHADER
	_mat.set_shader_parameter("ink", Kit.ACCENT[0])
	_mat.set_shader_parameter("box", Vector4(-1.2, -1.2, 2.4, 2.4))
	_ring.mesh = _circle()
	_ring.material_override = _mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


func _y(i: int) -> float:
	return TOP + i * STEP + GAPS[i]


func said(r: int) -> String:
	var v := value(r)
	match r:
		DRAW: return "até encher a mão" if v == 0 else "até %s" % cards(v)
		TOSS: return "até %d" % v
		MONSTER: return "entram no baralho." if v else "ficam de fora."
	return "metade volta" if v else "nada volta"


## Os pedacos de uma linha ficam lado a lado, e a linha no meio.
func _line_up(i: int, time := 0.0) -> void:
	var widths: Array = _bits[i].map(func(b: Array) -> float: return Escrita.measure(said(b[1]) if b[1] >= 0 else LINES[i][_bits[i].find(b)], SIZE))
	var total: float = widths.reduce(func(s: float, w: float) -> float: return s + w, 26.0 * (widths.size() - 1))
	var x := 540.0 - total * 0.5
	for k in widths.size():
		var w: Node3D = _bits[i][k][0]
		var from: float = px(w.global_position).x
		if time > 0.0 and _bits[i][k][1] < 0:
			create_tween().tween_method(func(v: float) -> void: w.put(Vector2(v, _y(i))), from, x, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			w.put(Vector2(x, _y(i)))
		x += widths[k] + 26.0


func enter() -> void:
	await fx.wait(0.45)
	for i in LINES.size():
		_line_up(i)
		for k in _bits[i].size():
			var b: Array = _bits[i][k]
			b[0].write(said(b[1]) if b[1] >= 0 else LINES[i][k], Kit.ACCENT[0] if b[1] >= 0 else Kit.CREAM, 0.26, 0.12 * k)
		await fx.wait(0.14)
	_hint.write("Toque no que está em azul", Kit.CREAM, 0.35)
	await fx.wait(0.35)


func _word(r: int) -> Array:
	for i in _bits.size():
		for b: Array in _bits[i]:
			if b[1] == r:
				return [b[0], i]
	return []


func show_rule(r: int) -> void:
	var w := _word(r)
	_line_up(w[1], 0.22)
	w[0].write(said(r), Kit.ACCENT[0], 0.28)
	fx.sfx("card-flip", 1.3, -10.0)
	if r == _open_rule:
		for v: int in _picks:
			_picks[v].write(_picks[v].text, Kit.ACCENT[0] if v == value(r) else Kit.CREAM)
		_circle_at(value(r))


# ------------------------------------------------------- os valores no pe da mesa

func pick_px(r: int, v: int) -> Vector2:
	if r == TOSS:
		return Vector2(540 + (v - 6) * 190, 1525)
	if v == 0:
		return Vector2(205, 1525)
	return Vector2(465 + (v - 1) % 4 * 160, 1458 + (v - 1) / 4 * 138)


func open(r: int) -> void:
	if r == _open_rule:
		return
	close()
	_open_rule = r
	_hint.write("")
	for v: int in values(r):
		var at := pick_px(r, v)
		var w: Node3D = Escrita.new().setup(self, at, 84 if v == 0 else 136, Kit.CREAM)
		w.write("Sem\nlimite" if v == 0 else str(v), Kit.ACCENT[0] if v == value(r) else Kit.CREAM, 0.16, 0.025 * v)
		_picks[v] = w
	_circle_at(value(r))


func close() -> void:
	for v: int in _picks:
		var w: Node3D = _picks[v]
		w.wipe()
		get_tree().create_timer(0.3).timeout.connect(w.queue_free)
	_picks.clear()
	_ring.visible = false
	_open_rule = -1


func _circle_at(v: int) -> void:
	var at := pick_px(_open_rule, v)
	var u := unit(at)
	var size := Vector2(165, 118) if v == 0 else Vector2(74, 68) if _open_rule == DRAW else Vector2(88, 88)
	_ring.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3(size.x * u, size.y * u, 1)), floor_at(at) + Vector3.UP * 0.01)
	_ring.visible = true
	create_tween().tween_method(func(k: float) -> void: _mat.set_shader_parameter("drawn", k), 0.0, 1.0, 0.25)


## Volta e meia de giz em torno do valor escolhido.
func _circle() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for i in 73:
		var a := -2.2 + TAU * 1.55 * i / 72.0
		pts.append(Vector2.from_angle(a) * (0.94 + 0.05 * sin(a * 1.7) + 0.05 * i / 72.0))
	for i in 72:
		var n: Vector2 = (pts[i + 1] - pts[i]).normalized().orthogonal() * 0.026
		for v: Vector2 in [pts[i] - n, pts[i] + n, pts[i + 1] + n, pts[i] - n, pts[i + 1] + n, pts[i + 1] - n]:
			st.add_vertex(Vector3(v.x, v.y, 0))
	return st.commit()


func down(p: Vector2) -> void:
	for v: int in _picks:
		var at := pick_px(_open_rule, v)
		var reach := Vector2(165, 150) if v == 0 else Vector2(80, 69) if _open_rule == DRAW else Vector2(95, 120)
		if absf(p.x - at.x) < reach.x and absf(p.y - at.y) < reach.y:
			_picks[v].pop()
			put(_open_rule, v)
			return
	for i in _bits.size():
		for b: Array in _bits[i]:
			if b[1] < 0 or absf(p.y - _y(i)) > STEP * 0.60:
				continue
			var x: float = px(b[0].global_position).x
			if p.x > x - 60.0 and p.x < x + b[0].width() + 60.0:
				if b[1] >= MONSTER:
					close()
					_hint.write("Toque no que está em azul", Kit.CREAM, 0.25)
					put(b[1], 1 - value(b[1]))
				else:
					b[0].pop()
					fx.sfx("card-flip", 1.0, -12.0)
					open(b[1])
				return


func word_px(r: int) -> Vector2:
	var w := _word(r)
	return Vector2(px(w[0].global_position).x + w[0].width() * 0.6, _y(w[1]))


func way(r: int, v: int) -> Array:
	if v == value(r):
		return []
	if r < MONSTER and _open_rule != r:
		return ["tap", word_px(r), "again"]
	return ["tap", word_px(r) if r >= MONSTER else pick_px(r, v)]
