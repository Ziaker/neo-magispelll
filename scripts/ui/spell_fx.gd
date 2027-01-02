class_name SpellFx
extends Node3D
## A base dos efeitos riscados a giz: o tempo, o movimento que vem do Blender (assets/spells) e o giz solto no espaco.
## Tudo que se risca aqui tem a largura em pixels de uma tela de 1080 x 1920, perto ou longe da camera.

const SOFT := 1.2                      ## borda esfumada dos tracos, em pixels
const CHALK := preload("res://shaders/giz3d.gdshader")
const ABOVE := 99.0                    ## por cima de tudo, ate da sua mao

signal finished

var game: Node3D
var rig: Rig
var fx: Fx
var side := 0                          ## quem usa a magia
var t := 0.0
var over := false                      ## a magia acabou; o que ainda fica na mesa e so um lembrete
var _plan := {}
var _shell := MeshInstance3D.new()
var _shape := ArrayMesh.new()
var _pts := PackedVector3Array()
var _cols := PackedColorArray()
var _uv := PackedVector2Array()
var _more := PackedVector2Array()
var _idx := PackedInt32Array()
var _done := {}
var _tick := 0
var _key: Array = [null]               ## do que o desenho parado na mesa foi feito: veja still()
var _last: Array = [null]
var _still := false


func _open(main: Node3D, who: int, plan: Dictionary) -> void:
	game = main
	rig = game.rig
	fx = game.fx
	side = who
	_plan = plan
	_shell.mesh = _shape
	_shell.top_level = true
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
	_shell.material_override = ShaderMaterial.new()
	_shell.material_override.shader = CHALK
	_shell.material_override.render_priority = 20
	_shell.material_override.set_shader_parameter("ink", Kit.hot(side, 0.0))
	_shell.material_override.set_shader_parameter("paper", Kit.VOID)
	add_child(_shell)
	game.add_child(self)
	_frame()
	await finished


func _process(delta: float) -> void:
	t += delta
	_frame()
	if t >= _plan.fim and not over:
		over = true
		_shell.sorting_offset = -0.1  # o que fica na mesa passa por baixo da magia que vier; empatados, quem decide e a sorte
		finished.emit()
		if not lingers():
			set_process(false)
			queue_free()


## Se algo ainda fica desenhado na mesa depois que a magia acaba. Quem fica sai sozinho.
func lingers() -> bool:
	return false


func _frame() -> void:
	_tick = int(t * 7.0)
	_pts.clear()
	_cols.clear()
	_uv.clear()
	_more.clear()
	var was := _idx
	_idx = PackedInt32Array()
	if _plan.gesto >= 0.0 and once("gesto", _plan.gesto):
		gesture()
	if over:
		_last = _key
		_key = [null]
		_still = false
		rest()
		if _still:
			_idx = was
			return
	else:
		step()
	_build()


## Para quem espera parado na mesa: "now" e tudo de que o desenho depende. Se nada mudou, o do quadro anterior fica e
## nada se risca de novo; o tremor do giz e do shader.
func still(now: Array) -> bool:
	_key = now
	_still = now == _last
	return _still


func _build() -> void:
	_shape.clear_surfaces()
	if _idx.is_empty():
		return
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _pts
	data[Mesh.ARRAY_COLOR] = _cols
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_TEX_UV2] = _more
	data[Mesh.ARRAY_INDEX] = _idx
	_shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)


## O que cada magia faz em um quadro.
func step() -> void:
	pass


## O que fica na mesa depois dela.
func rest() -> void:
	pass


## O gesto dele, quando a magia é do oponente.
func gesture() -> void:
	pass


## O painel de baixo nao precisa se abrir para nada daqui.
func flying() -> Array[MeshInstance3D]:
	return []


func once(key: String, at: float) -> bool:
	if t < at or _done.has(key):
		return false
	_done[key] = true
	return true


## Onde está uma peça agora: x, y, z, sx, sy e giro em graus.
func piece(name: String) -> PackedFloat32Array:
	var rows: Array = _plan.pecas[name]
	var f := clampf(t * 60.0, 0.0, rows.size() - 1.001)
	var at := int(f)
	var a: Array = rows[at]
	var b: Array = rows[at + 1]
	var out := PackedFloat32Array()
	out.resize(6)
	for i in 6:
		out[i] = lerpf(a[i], b[i], f - at)
	return out


## A mesma peça em outro instante.
func piece_at(name: String, when: float) -> PackedFloat32Array:
	var was := t
	t = maxf(when, 0.0)
	var out := piece(name)
	t = was
	return out


## O tom de um traço: r = quanto de branco sobre a cor de quem usa, g = 1 é o vazio. A cor mesmo quem sabe é o shader.
func ink(white := 0.0, alpha := 1.0) -> Color:
	return Color(white, 0.0, 0.0, alpha)


func hollow(alpha := 1.0) -> Color:
	return Color(0.0, 1.0, 0.0, alpha)


func _tone(col: Color, front: float, left: float) -> Vector2:
	return Vector2(front, (51.0 if col.g > 0.5 else roundf(col.r * 50.0)) * 2.0 + clampf(left, 0.0, 1.0))


func dice(salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = _tick % 3 * 977 + salt
	return rng


## Um ponto da tela a essa distância da câmera, no mundo.
func spot(px: Vector2, depth: float) -> Vector3:
	return rig.goal * rig.at(px, depth)


func px(p: Vector3) -> Vector2:
	return rig.to_px(p)


## O mesmo que rig.to_px, de um ponto que já está no espaço da câmera.
func _flat(local: Vector3) -> Vector2:
	var k := 540.0 / (Rig.HALF * -local.z)
	return Vector2(540.0 + local.x * k, 960.0 - local.y * k)


func depth(p: Vector3) -> float:
	return -(rig.inv * p).z


## Tamanho no mundo que ocupa tantos pixels a essa distância.
func wide(pixels: float, at: float) -> float:
	return pixels * Rig.HALF * at / 540.0


## Fita com as juntas lisas, sempre de frente para a câmera. "thin" afina as pontas; "left" é quanto do giz ainda resta.
func ribbon(line: PackedVector3Array, w: float, col: Color, front := 3.0, shut := false, thin := false, left := 1.0) -> void:
	var n := line.size()
	if n < 2 or w < 0.3 or col.a <= 0.0 or left <= 0.0:
		return
	var inv := rig.inv
	var flat := PackedVector2Array()
	var unit := PackedFloat32Array()
	flat.resize(n)
	unit.resize(n)
	for i in n:
		var local := inv * line[i]
		var d := maxf(-local.z, 0.05)
		flat[i] = Vector2(local.x, local.y) / (d * Rig.HALF) * 540.0
		unit[i] = d * Rig.HALF / 540.0
	var more := _tone(col, front, left)
	var at := _strip(n, shut, col, more)
	var run := 0.0
	var bx := rig.goal.basis.x
	var by := rig.goal.basis.y
	for i in n:
		var before := flat[posmod(i - 1, n)] if shut else flat[maxi(i - 1, 0)]
		var after := flat[(i + 1) % n] if shut else flat[mini(i + 1, n - 1)]
		var across := (after - before).normalized().orthogonal()
		var half := w * 0.5 * (pow(sin(PI * clampf(float(i) / (n - 1), 0.03, 0.97)), 0.6) if thin else 1.0)
		if i > 0:
			run += flat[i].distance_to(flat[i - 1])
		var p := line[i]
		var o := across * (half + SOFT) * unit[i]
		_pts[at] = p - bx * o.x - by * o.y
		_pts[at + 3] = p + bx * o.x + by * o.y
		o = across * half * unit[i]
		_pts[at + 1] = p - bx * o.x - by * o.y
		_pts[at + 2] = p + bx * o.x + by * o.y
		var edge := maxf(half, 1.0)
		_uv[at] = Vector2(run, -(half + SOFT) / edge)
		_uv[at + 1] = Vector2(run, -half / edge)
		_uv[at + 2] = Vector2(run, half / edge)
		_uv[at + 3] = Vector2(run, (half + SOFT) / edge)
		at += 4


## Abre lugar para uma fita de "n" juntas, com quatro pontos cada, já com a cor e as emendas. Devolve onde ela começa.
func _strip(n: int, shut: bool, col: Color, more: Vector2) -> int:
	var clear := Color(col, 0.0)
	var first := _pts.size()
	_pts.resize(first + n * 4)
	_uv.resize(first + n * 4)
	_cols.resize(first + n * 4)
	_more.resize(first + n * 4)
	for i in n:
		var a := first + i * 4
		_cols[a] = clear
		_cols[a + 1] = col
		_cols[a + 2] = col
		_cols[a + 3] = clear
		_more[a] = more
		_more[a + 1] = more
		_more[a + 2] = more
		_more[a + 3] = more
	var links := n if shut else n - 1
	var k := _idx.size()
	_idx.resize(k + links * 18)
	for i in links:
		var a := first + i * 4
		var b := first + (i + 1) % n * 4
		for q in 3:
			_idx[k] = a + q
			_idx[k + 1] = b + q
			_idx[k + 2] = a + q + 1
			_idx[k + 3] = a + q + 1
			_idx[k + 4] = b + q
			_idx[k + 5] = b + q + 1
			k += 6
	return first


## Traço de giz: o vazio por baixo, a cor e o miolo claro.
func chalk(line: PackedVector3Array, w: float, front := 3.0, shut := false, thin := false, left := 1.0, core := 0.34, white := 0.0) -> void:
	ribbon(line, w * 1.8, hollow(0.85), front, shut, thin, left)
	ribbon(line, w, ink(white), front, shut, thin, left)
	if core > 0.0:
		ribbon(line, w * core, ink(0.55 * clampf((w - 4.0) / 6.0, 0.3, 1.0)), front, shut, thin, left)  # num traço fino o miolo claro comeria a cor


## Risco que nasce grosso em "a" e termina em ponta em "b".
func blade(a: Vector3, b: Vector3, w: float, col: Color, front := 3.0) -> void:
	if w < 0.3 or col.a <= 0.0:
		return
	var inv := rig.inv
	var from := inv * a
	var n := (_flat(inv * b) - _flat(from)).normalized().orthogonal()
	var o := (rig.goal.basis.x * n.x - rig.goal.basis.y * n.y) * wide(w * 0.5 + SOFT, -from.z)
	var mid := a.lerp(b, 0.22)
	quad(a, mid + o, b, mid - o, col, front)


## Quatro cantos em volta, num plano só e sem reentrância: dispensa o recorte que fill faz.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, front := 3.0) -> void:
	var first := _pts.size()
	var more := _tone(col, front, 1.0)
	_pts.append(a)
	_pts.append(b)
	_pts.append(c)
	_pts.append(d)
	_cols.append(col)
	_cols.append(col)
	_cols.append(col)
	_cols.append(col)
	_uv.append(Vector2.ZERO)
	_uv.append(Vector2.ZERO)
	_uv.append(Vector2.ZERO)
	_uv.append(Vector2.ZERO)
	_more.append(more)
	_more.append(more)
	_more.append(more)
	_more.append(more)
	_idx.append(first)
	_idx.append(first + 1)
	_idx.append(first + 2)
	_idx.append(first)
	_idx.append(first + 2)
	_idx.append(first + 3)


func fill(poly: PackedVector3Array, col: Color, front := 3.0) -> void:
	var inv := rig.inv
	var flat := PackedVector2Array()
	for p in poly:
		flat.append(_flat(inv * p))
	var tris := Geometry2D.triangulate_polygon(flat)
	if tris.is_empty():
		return
	var first := _pts.size()
	var more := _tone(col, front, 1.0)
	_pts.append_array(poly)
	for i in poly.size():
		_cols.append(col)
		_uv.append(Vector2.ZERO)
		_more.append(more)
	for v in tris:
		_idx.append(first + v)


## Contorno tracejado de uma carta, no lugar e no tamanho de "xf". "drawn" risca de 0 a 1.
func dashes(xf: Transform3D, w: float, drawn := 1.0, front := 2.0, left := 1.0, white := 0.15) -> void:
	var half := Vector2(0.5, 0.715) * 0.96
	var c: Array[Vector2] = [Vector2(-half.x, half.y), Vector2(half.x, half.y), Vector2(half.x, -half.y), Vector2(-half.x, -half.y)]
	var rng := dice(5)
	var count := [5, 7, 5, 7]
	for e in 4:
		var a := c[e]
		var b := c[(e + 1) % 4]
		for i: int in count[e]:
			if (e + float(i) / count[e]) / 4.0 > drawn:
				return
			var jig := Vector2(rng.randf_range(-0.006, 0.006), rng.randf_range(-0.006, 0.006))
			var p := a.lerp(b, (i + 0.14) / count[e]) + jig
			var q := a.lerp(b, (i + 0.86) / count[e]) + jig
			ribbon(PackedVector3Array([xf * Vector3(p.x, p.y, 0), xf * Vector3(q.x, q.y, 0)]), w, ink(white), front, false, false, left)


## "+1" riscado à mão, com a altura 1 e o meio na origem de "xf".
func plus_one(xf: Transform3D, w: float, front := 3.0, left := 1.0) -> void:
	for path: Array in [[-0.52, 0.0, -0.08, 0.0], [-0.30, 0.24, -0.30, -0.24], [0.24, 0.35, 0.38, 0.50, 0.38, -0.50], [0.22, -0.50, 0.54, -0.50]]:
		var line := PackedVector3Array()
		for k in path.size() / 2:
			line.append(xf * Vector3(path[k * 2], path[k * 2 + 1], 0))
		chalk(line, w, front, false, false, left, 0.4, 0.35)


## A carta da magia acende e se desfaz em giz enquanto encolhe; "p" é a peça dela no plano.
func melt(spell: Card, from: Transform3D, shrink: float) -> void:
	if _done.has("deita"):
		return  # já está no Cemitério
	spell.global_transform = from.scaled_local(Vector3.ONE * maxf(shrink, 0.05))
	spell.param("glow", lerpf(0.35, 0.9, smoothstep(0.0, 0.12, t)))  # o anúncio o deixou em 0.35
	spell.param("burn", smoothstep(0.08, 0.34, t))
	spell.visible = t < 0.34


## Reaparece deitada no topo do Cemitério, desenhando-se, como nas outras magias.
## "quiet" para as magias que já têm som próprio do começo ao fim.
func lay(c: Card, quiet := false) -> void:
	if c.get_parent() != game:
		c.reparent(game)
	c.visible = true
	c.clean(0.0001)
	c.param("burn", 0.0)
	c.param("glow", 0.0)
	c.param("rim", 0.3)
	c.revealed = true
	c.conceal(false)
	c.spot = Arena.GRAVE
	var height: float = game._stack(game.grave.size())
	c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * height)
	game.grave.append(c)
	c.lie_down(height)
	game._held.erase(c)
	c.tween_param("reveal", 0.0, 1.0, 0.35)
	if not quiet:
		fx.sfx("card-discard", 1.0, 0.0)


## Poucas lascas, pequenas.
func motes(at: Vector3, count: int, pixels: float, aim := Vector3.UP, front := ABOVE) -> void:
	var u := wide(pixels, depth(at))
	fx.sparks(count, Kit.hot(side, 0.5), {"from": at, "radius": u * 0.35, "aim": aim, "spread": 1.0, "speed": u * 3.2, "gravity": u * 3.0, "life": 0.5,
			"size": Vector2(wide(5.0, depth(at)), 0.05), "front": front, "floor_y": -9.0})
