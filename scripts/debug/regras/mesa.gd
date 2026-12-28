extends "res://scripts/debug/regras/tela.gd"
## Opcao 1, Mesa: as proprias cartas dizem a regra. Quantas estao na fileira e quantas valem por turno: toque numa casa
## ou corra o dedo. O baralho no fim da fileira das compras e "sem limite". O Coringa cai e se levanta com um toque, e a
## seta do Cemiterio ao baralho se apaga e se risca de novo.

const ROW_Y := [508.0, 902.0]
const LABEL_Y := [330.0, 722.0]
const CARD := 100.0              ## largura de uma casa das fileiras, em pixels
const HELD := 126.0              ## e de uma carta nelas: maior que a casa, uma por cima da outra, como na mao
const JOKER := Vector2(270, 1368)
const PIT := Vector2(655, 1405)
const PACK := Vector2(935, 1405)
const FOOT_Y := 1606.0
const LEAN := 38.0               ## quanto as cartas das fileiras se levantam da mesa, em graus

var rows := [[], []]
var _state: Array[Node3D] = []
var _names: Array[Node3D] = []
var _deck: Array[Card] = []      ## o baralho no fim da fileira das compras
var _whole: Node3D                ## o nome do baralho no fim da fileira
var _joker: Card
var _pit: Array[Card] = []
var _pack: Array[Card] = []
var _arrow: MeshInstance3D
var _arrow_mat := ShaderMaterial.new()
var _arrow_on := 0.0
var _finger := -1
var _loop := 0.0


func build() -> void:
	look(64.0, 0.31)
	table(220, 1735, 522, Kit.PRIMARY[0])
	for r in 2:
		_names.append(Escrita.new().setup(self, Vector2(70, LABEL_Y[r]), 62, Kit.CREAM, -1, 600))
		_state.append(Escrita.new().setup(self, Vector2(1000, LABEL_Y[r] - 4), 128, Kit.ACCENT[0], 1, 330))
		for i in 8:
			_house(house_px(r, i + 1), CARD)
			var c := _card([1, 5, 8, 3, 6, 2, 9, 4][i], i % 4) if r == TOSS else _card(0, 0)
			c.param("front", 0.5 + 0.05 * i)
			rows[r].append(c)
	_names.append(Escrita.new().setup(self, Vector2(270, 1100), 60, Kit.CREAM, 0, 430))
	_names.append(Escrita.new().setup(self, Vector2(795, 1100), 60, Kit.CREAM, 0, 480))
	_state.append(Escrita.new().setup(self, Vector2(270, FOOT_Y), 54, Kit.ACCENT[0], 0, 460))
	_state.append(Escrita.new().setup(self, Vector2(795, FOOT_Y), 54, Kit.ACCENT[0], 0, 500))
	for i in 7:
		_deck.append(_card(0, 0))
		_deck[i].param("front", 1.0)
		_deck[i].global_transform = pose(house_px(DRAW, 9), CARD, 0.0, i, false)
	_whole = Escrita.new().setup(self, Vector2(1010, 618), 54, Kit.CREAM, 1)
	_house(JOKER, 205)
	_joker = _card(54, 0)
	for i in 10:
		_pit.append(_card([2, 7, 4, 9, 1, 6, 3, 8, 5, 7][i], i % 4))
		_pack.append(_card(0, 0))
	for at: Vector2 in [PIT, PACK]:
		_house(at, 165)
	_arrow_mat.shader = Escrita.SHADER
	_arrow_mat.set_shader_parameter("ink", Kit.ACCENT[0])
	_arrow_mat.set_shader_parameter("box", Vector4(-1.05, -0.2, 2.1, 0.9))
	_arrow_mat.set_shader_parameter("front", 0.6)
	_arrow_mat.set_shader_parameter("drawn", 0.0)
	_arrow = MeshInstance3D.new()
	_arrow.mesh = _bow()
	_arrow.material_override = _arrow_mat
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arrow)
	var mid := Vector2(795, 1275)
	var u := unit(mid)
	_arrow.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3.ONE * 128.0 * u), floor_at(mid) + Vector3.UP * 0.02)
	for c: Card in get_tree().get_nodes_in_group("cards"):
		if is_ancestor_of(c):
			c.param("reveal", 0.0)


func house_px(r: int, n: int) -> Vector2:
	return Vector2(98 + (n - 1) * 109, ROW_Y[r]) if r == DRAW else Vector2(113 + (n - 1) * 122, ROW_Y[r])


func _card(rank: int, suit: int) -> Card:
	var c := Card.new().setup(rank, suit, 0)
	c.param("ink", Kit.CREAM)
	for back in [1, 2]:
		c._mats[back].set_shader_parameter("ink", Kit.ACCENT[0])
	c.param("front", 0.5)
	add_child(c)
	return c


## Casa tracejada, como a do baralho na partida.
func _house(at: Vector2, wide: float) -> void:  # aparece quando o risco da mesa chega nela
	var u := unit(at)
	var half := Vector2(0.60, 0.80) * wide * u
	var quad := PlaneMesh.new()
	quad.size = half * 2.0 + Vector2(0.10, 0.10)
	var m := MeshInstance3D.new()
	m.mesh = quad
	m.material_override = Kit.material("pile", {"ink": Kit.PRIMARY[0], "paper": Kit.VOID, "half_size": half * 0.93, "quad": quad.size, "seed": at.x})
	m.position = floor_at(at) + Vector3.UP * 0.008
	m.visible = false
	get_tree().create_timer(0.15 + 0.7 * inverse_lerp(220.0, 1735.0, at.y)).timeout.connect(m.show)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Uma carta sobre um pixel da mesa: "lean" graus levantada, a "pile"-esima do monte.
func pose(at: Vector2, wide: float, lean: float, pile := 0, up := true, roll := 0.0) -> Transform3D:
	var u := unit(at)
	var size := wide * u
	var b := Basis(Vector3.RIGHT, -deg_to_rad(90.0 - lean)) * Basis(Vector3.BACK, roll)
	if not up:
		b = b * Basis(Vector3.UP, PI)
	return Transform3D(b.scaled_local(Vector3.ONE * size), floor_at(at) + Vector3.UP * (0.03 + pile * 0.05 * size + sin(deg_to_rad(lean)) * Card.H * 0.5 * size))


func shown(r: int) -> int:
	return 8 if r == DRAW and value(r) == 0 else value(r)


func said(r: int) -> String:
	var v := value(r)
	match r:
		DRAW: return "sem limite" if v == 0 else str(v)
		TOSS: return str(v)
		MONSTER: return "2 Coringas\nno baralho" if v else "Coringas fora\ndo baralho"
	return "Com 20 no Cemitério,\nmetade volta" if v else "Só volta quando\no baralho acaba"


# -------------------------------------------------------------------- entrada

func enter() -> void:
	await fx.wait(0.45)
	for r in 4:
		_names[r].write(NAMES[r] if r < MONSTER else ["Cartas\nMonstro", "Embaralhamento\nautomático"][r - MONSTER], Kit.CREAM, 0.35, 0.10 * r)
	for c in _deck + _pit + _pack:
		c.tween_param("reveal", 0.0, 1.0, 0.45)
	_piles(true, 0.0)
	_joker.global_transform = pose(JOKER + Vector2(0, 38), 196, 46.0)
	_joker.tween_param("reveal", 0.0, 1.0, 0.45, 0.2)
	for r in 2:
		for i in 8:
			var c: Card = rows[r][i]
			c.param("reveal", 1.0)
			c.set_meta("in", false)
			c.visible = false
		_fill(r)
	for r in 4:
		_state[r].write(said(r), Kit.ACCENT[0], 0.3, 0.3 + 0.1 * r)
	_draw_arrow(true)
	_glow_deck()
	await fx.wait(0.9)


# ------------------------------------------------------------------- as fileiras

## As cartas que faltam chegam uma a uma; as que sobram voltam por onde vieram.
func _fill(r: int) -> void:
	var n := shown(r)
	var order := 0
	for i in 8:
		var c: Card = rows[r][i if n > i else 7 + n - i]
		var k: int = rows[r].find(c)
		var want := k < n
		if c.get_meta("in", false) == want:
			continue
		c.set_meta("in", want)
		c.visible = true
		var rest := pose(house_px(r, k + 1), HELD, LEAN, 0, r == TOSS)
		var away := _source(r, k)
		_fly(c, away if want else c.global_transform, rest if want else away, 0.24, 0.035 * order, not want)
		order += 1


## As compras saem do baralho; os descartes, da beira de quem joga.
func _source(r: int, k: int) -> Transform3D:
	if r == DRAW:
		return pose(house_px(DRAW, 9), CARD, 0.0, 7, false)
	return pose(house_px(TOSS, k + 1) + Vector2(0, 95), CARD * 0.5, 0.0, 0, true)


func _fly(c: Card, from: Transform3D, to: Transform3D, time: float, delay: float, leaves: bool) -> void:
	if c.has_meta("tw") and is_instance_valid(c.get_meta("tw")):
		c.get_meta("tw").kill()
	var tw := c.create_tween()
	c.set_meta("tw", tw)
	if not leaves:
		c.visible = false
	tw.tween_interval(delay + 0.001)
	tw.tween_callback(func() -> void: c.visible = true)
	var high := 0.35
	tw.tween_method(func(v: float) -> void:
		var x := from.interpolate_with(to, v)
		x.origin.y += sin(v * PI) * high
		c.global_transform = x, 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if leaves:
		tw.tween_callback(c.hide)
	else:
		tw.tween_callback(func() -> void: c.squash(1.08, 0.92, 0.16))


## O baralho aceso quer dizer que ele inteiro vale.
func _glow_deck() -> void:
	var on := value(DRAW) == 0
	_whole.write("sem limite", Kit.ACCENT[0] if on else Kit.CREAM.darkened(0.35))
	for i in _deck.size():
		var c := _deck[i]
		c.param("dim", 0.0 if on else 0.55)
		var to := pose(house_px(DRAW, 9), CARD * (1.08 if on else 1.0), 0.0, i, false)
		c.create_tween().tween_property(c, "global_transform", to, 0.2)


# ------------------------------------------------------------- Coringa e montes

func _tip_joker() -> void:
	var on := value(MONSTER) == 1
	var from := _joker.global_transform
	var to := pose(JOKER + Vector2(0, 38), 196, 46.0) if on else pose(JOKER, 190, 0.0)
	if on:
		_joker.clean(0.15)
	var tw := _joker.create_tween()
	tw.tween_method(func(v: float) -> void: _joker.global_transform = from.interpolate_with(to, v), 0.0, 1.0, 0.32 if on else 0.24) \
		.set_trans(Tween.TRANS_BACK if on else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if on else Tween.EASE_IN)
	if not on:
		tw.tween_callback(func() -> void:
			if value(MONSTER) == 0:
				_joker.squash(1.05, 0.95, 0.18)
				_joker.param("dim", 0.45)
				fx.scratch(_joker, Kit.ACCENT[1])
				fx.sfx("card-play", 0.7, -8.0))


## Ligado, os dois montes ficam parecidos; desligado, o Cemiterio so cresce. A carta vira no caminho.
func _piles(on: bool, time := 0.35) -> void:
	var many := [5, 6] if on else [10, 2]
	for side in 2:
		var pile: Array[Card] = [_pit, _pack][side]
		for i in pile.size():
			var there: bool = i < many[side]
			var to := pose([PIT, PACK][side], 150, 0.0, i, side == 0, (i * 37 % 7 - 3) * 0.035)
			var c := pile[i]
			if time == 0.0:
				c.global_transform = to
				c.visible = there
				continue
			if c.visible and not there:
				_fly(c, c.global_transform, pose([PACK, PIT][side], 150, 0.0, i, side == 1), time, 0.02 * i, true)
			elif there and not c.visible:
				_fly(c, pose([PACK, PIT][side], 150, 0.0, i, side == 1), to, time, 0.02 * i, false)


func _draw_arrow(on: bool) -> void:
	_arrow_on = 1.0 if on else 0.0
	if on:
		_arrow_mat.set_shader_parameter("gone", 0.0)
		_arrow.create_tween().tween_method(func(v: float) -> void: _arrow_mat.set_shader_parameter("drawn", v), 0.0, 1.0, 0.35)
	else:
		_arrow.create_tween().tween_method(func(v: float) -> void: _arrow_mat.set_shader_parameter("gone", v), 0.0, 1.0, 0.25)


## Arco com ponta, da esquerda para a direita, riscado duas vezes.
func _bow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stroke := func(pts: Array, half: float) -> void:
		for i in pts.size() - 1:
			var n: Vector2 = (pts[i + 1] - pts[i]).normalized().orthogonal() * half
			for v: Vector2 in [pts[i] - n, pts[i] + n, pts[i + 1] + n, pts[i] - n, pts[i + 1] + n, pts[i + 1] - n]:
				st.add_vertex(Vector3(v.x, v.y, 0))
	for lap in 2:
		var pts := []
		for i in 25:
			var x := lerpf(-0.95, 0.93, i / 24.0)
			pts.append(Vector2(x, (0.50 - lap * 0.05) * (1.0 - x * x) + 0.02 * sin(i * 1.3 + lap * 2.0)))
		stroke.call(pts, 0.030)
	stroke.call([Vector2(0.58, 0.02), Vector2(0.80, 0.0), Vector2(1.0, -0.08), Vector2(0.97, 0.12), Vector2(0.93, 0.36)], 0.034)
	return st.commit()


func show_rule(r: int) -> void:
	_state[r].write(said(r), Kit.ACCENT[0], 0.22)
	match r:
		DRAW, TOSS:
			_fill(r)
			fx.sfx("card-flip", 0.9 + shown(r) * 0.06, -9.0)
			if r == DRAW:
				_glow_deck()
		MONSTER:
			_tip_joker()
			fx.sfx("card-flip", 0.8, -9.0)
		SHUFFLE:
			_draw_arrow(value(r) == 1)
			_piles(value(r) == 1)
			fx.sfx("card-flip", 1.1, -9.0)


# ----------------------------------------------------------------------- toque

func down(p: Vector2) -> void:
	_finger = -1
	for r in 2:
		if absf(p.y - ROW_Y[r]) < 135.0:
			_finger = r
			_run(p)
			return
	if p.y > 1040.0 and p.y < 1680.0:
		var r := MONSTER if p.x < 520.0 else SHUFFLE
		put(r, 1 - value(r))


func move(p: Vector2) -> void:
	if _finger >= 0:
		_run(p)


func up(_p: Vector2) -> void:
	_finger = -1


func _run(p: Vector2) -> void:
	var r := _finger
	var first := house_px(r, 1).x
	var n := roundi((p.x - first) / (house_px(r, 2).x - first)) + 1
	if r == DRAW:
		put(r, 0 if n > 8 else maxi(n, 1))
	else:
		if n < 4 and value(r) == 4:  # quatro e o minimo: as primeiras nao saem
			for i in 4:
				rows[r][i].squash(1.10, 0.90, 0.2)
		put(r, clampi(n, 4, 8))


func way(r: int, v: int) -> Array:
	if v == value(r):
		return []
	if r < MONSTER:
		return ["tap", house_px(r, 9 if v == 0 and r == DRAW else v)]
	return ["tap", JOKER if r == MONSTER else (PIT + PACK) * 0.5]
