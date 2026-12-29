class_name Rounds
extends SpellFx
## O contador do Mosqueteiro: um tambor pequeno ao lado do baralho com a soma das cartas que o J e o Q dele descartaram neste
## turno e nos dois anteriores. Cada carta que cai no Cemiterio vira um cartucho e gira o tambor um dente; quando o turno mais
## velho sai da conta, os cartuchos dele sao cuspidos. As regras andam na frente: ele so acerta a conta quando a tela chega la.

const PLANS: JSON = preload("res://assets/spells/mosqueteiro.json")
const SPOTS: Array[Vector2] = [Vector2(78, 1100), Vector2(78, 838)]  ## o seu e o do oponente, em uma tela de 1080 x 1920
const BIG := 62.0
const LONG := 44.0                     ## o cartucho, em pixels
const FLY := 0.36                      ## do Cemiterio ate a camara
const NEAR := 2.0                      ## os cartuchos voam por cima de tudo
const GAP := 0.09                      ## entre um cartucho cuspido e o seguinte

var said := 0                          ## o que esta escrito
var _engine: MatchEngine
var _coming: Array[float] = []         ## quando cada cartucho a caminho saiu do Cemiterio
var _turns := []                       ## os dentes que ainda giram: instante e lado
var _going := []                       ## os cuspidos: instante e lugar na fila
var _jump := -9.0
var _seat := Transform3D()             ## a camera para a qual o desenho foi feito
var _left := 1.0                       ## quanto do giz esta a vista
var _drawn := -1.0                     ## ate quando ele ainda precisa ser refeito


func setup(main: Node3D, who: int) -> Rounds:
	_open(main, who, {"fim": 0.0, "gesto": -1.0, "pecas": PLANS.data["contador"].pecas})
	_shell.material_override.render_priority = 19  # os efeitos passam por cima
	process_priority = 10  # depois da camera
	visible = false
	return self


## Uma carta descartada pela magia dele acabou de cair no Cemiterio.
func take() -> void:
	_coming.append(t)
	motes(Arena.GRAVE + Vector3.UP * 0.2, 4, 40.0)


func _process(delta: float) -> void:
	t += delta
	var state: MatchState = game.engine.state
	var was := visible
	visible = game.ui.visible and state.players[side].character == "mosqueteiro" \
			and game.tabletop._went <= 0.05  # as telas de titulo e de efeitos escondem a ui; com a mesa de perto o baralho passaria por baixo dele
	if _engine != game.engine:  # outra partida
		_engine = game.engine
		_coming.clear()
		_turns.clear()
		_going.clear()
		said = _sum()
		was = false
	if not visible:
		return
	if not was:
		_drawn = t + 0.05
	while not _coming.is_empty() and t - _coming[0] >= FLY:
		_coming.pop_front()
		_change(1)
	if game._spell == null and state.turn == game.turn:
		while said + _coming.size() < _sum():
			take()
		if said > _sum() and _coming.is_empty() and (_going.is_empty() or t - _going[-1][0] >= GAP):
			_change(-1)
	# ele se apaga durante o golpe, e o do oponente tambem enquanto o nome de uma magia, que passaria por cima, e dito
	var clear := 0.0 if game._fighting or (side == 1 and game._spell is Voice) else 1.0
	if not _coming.is_empty() or t <= _drawn or _left != clear:
		_left = move_toward(_left, clear, delta / 0.18)
		_draw_all()
	# preso a tela, mesmo com a camera a caminho ou tremendo
	_shell.global_transform = rig.global_transform * _seat.affine_inverse()


func _sum() -> int:
	return _engine.state.players[side].spell_discards.reduce(func(a: int, b: int) -> int: return a + b, 0)


func _change(by: int) -> void:
	said += by
	_jump = t
	_drawn = t + 0.6
	_turns = _turns.filter(func(e: Array) -> bool: return t - e[0] < 0.2)
	_turns.append([t, by])
	_going = _going.filter(func(e: Array) -> bool: return t - e[0] < 0.5)
	if by < 0:
		_going.append([t, _going[-1][1] + 1 if not _going.is_empty() else 0])
	fx.sfx("combat-tie", minf(1.5 + 0.12 * (said % 6), 2.1) if by > 0 else maxf(1.1 - 0.1 * _going[-1][1], 0.7), -9.0 if by > 0 else -14.0)


func _draw_all() -> void:
	_seat = rig.goal
	_shell.material_override.set_shader_parameter("ink", Kit.hot(side, 0.0))
	_pts.clear()
	_cols.clear()
	_uv.clear()
	_more.clear()
	_idx.clear()
	_wheel()
	for from in _coming:
		_arrive(t - from)
	for e: Array in _going:
		_leave(t - e[0], e[1])
	_build()


# ------------------------------------------------------------------- desenho

## O tambor fica na distancia do baralho: as cartas que voce arrasta passam na frente dele.
func _on(p: Vector2) -> Vector3:
	return spot(p, _deep())


func _deep() -> float:
	return depth(Arena.DECK) if Rig.seat.is_empty() else 6.0


func _wheel() -> void:
	var at := SPOTS[side]
	var spin := 40.0 * said
	var r := BIG
	for e: Array in _turns:
		var g := piece_at("G", t - e[0])
		spin += (g[5] - 40.0) * e[1]
		r += BIG * g[1] * maxf(e[1], 0.0)
	var edge := PackedVector3Array()
	for i in 72:
		var a := TAU * i / 72.0
		edge.append(_on(at + Vector2.from_angle(a + deg_to_rad(spin) - PI * 0.5 + PI / 9.0) * r * (1.0 - 0.09 * pow(maxf(0.0, cos(a * 9.0)), 6.0))))
	fill(edge, hollow(0.97 * _left))
	chalk(edge, 4.5, 3.0, true, false, _left)
	for i in 9:
		var hole := at + Vector2.from_angle(deg_to_rad(spin - 90.0 - 40.0 * i)) * r * 0.76
		if i < said:
			fill(_circle(hole, r * 0.125), ink(0.55, _left))
		ribbon(_circle(hole, r * 0.135), 2.6, ink(0.3), 3.0, true, false, _left)
	var text := str(said)
	var high := (52.0 if text.length() == 1 else 40.0) * piece_at("N", t - _jump)[3]
	for i in text.length():
		for path: Array in Scar.DIGITS[int(text[i])]:
			var line := PackedVector3Array()
			for k in path.size() / 2:
				line.append(_on(at + Vector2(path[k * 2] + (i - (text.length() - 1) * 0.5) * 0.66, -path[k * 2 + 1]) * high))
			chalk(line, clampf(high * 0.085, 4.0, 17.0), 3.0, false, false, _left, 0.4, 0.45)


func _circle(at: Vector2, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 20:
		out.append(_on(at + Vector2.from_angle(TAU * i / 20.0) * r))
	return out


## Do Cemiterio a camara de cima, em arco.
func _arrive(u: float) -> void:
	var v := piece_at("E", u)
	var from := px(Arena.GRAVE + Vector3.UP * 0.2)
	var goal := SPOTS[side] + Vector2(0, -BIG * 0.76)
	var bend := Vector2(lerpf(from.x, goal.x, 0.5), minf(from.y, goal.y) - 150.0)
	var a := from.lerp(bend, v[2])
	var b := bend.lerp(goal, v[2])
	_cartridge(a.lerp(b, v[2]), (b - a).angle() + PI * 0.5, LONG * v[3], 1.0, 0.6)


## Os que saem da conta sao cuspidos para o lado, tombam e se apagam.
func _leave(u: float, order: int) -> void:
	if u >= 0.46:
		return
	var v := piece_at("S", u)
	var at := SPOTS[side] + Vector2(BIG * 1.1 + 26.0 * (order % 5) - 26.0 * u / 0.46, -BIG * 0.75 - v[1] * LONG)
	_cartridge(at, deg_to_rad(v[5]), LONG, v[4], 0.2)


func _cartridge(at: Vector2, a: float, long: float, left: float, white: float) -> void:
	if long < 2.0:
		return
	var edge := PackedVector3Array()
	for p in Reload.SHAPE:
		edge.append(spot(at + p.rotated(a) * long, NEAR))
	fill(edge, hollow(left), ABOVE)
	ribbon(edge, 3.6, ink(white), ABOVE, true, false, left)
	for y: float in [-0.10, 0.36]:
		ribbon(PackedVector3Array([spot(at + Vector2(-0.17, y).rotated(a) * long, NEAR), spot(at + Vector2(0.17, y).rotated(a) * long, NEAR)]),
				2.9, ink(white), ABOVE, false, false, left)
