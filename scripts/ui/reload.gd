class_name Reload
extends SpellFx
## A Recarga Rapida do Mosqueteiro: o Coringa cospe tres capsulas, que quicam pela mesa ate a mao do outro, e cada carta dela
## vira municao. O cartucho riscado fica na mao inteira ate o proximo J ou Q, ou ate o fim do turno. Nos dois sentidos.

const PLANS: JSON = preload("res://assets/spells/mosqueteiro.json")
const NEAR := 2.0                      ## as capsulas voam nesta distancia da camera, por cima da mao
const LOCK := 1.66                     ## a trava do mosquete: as cartas ganham o cartucho
const MARK := Vector2(-0.29, -0.22)    ## onde ele fica, em larguras de carta
const LEAVE := 0.18
const SHAPE: Array[Vector2] = [Vector2(-0.17, 0.5), Vector2(-0.17, -0.10), Vector2(-0.12, -0.30), Vector2(0.0, -0.5), Vector2(0.12, -0.30),
	Vector2(0.17, -0.10), Vector2(0.17, 0.5)]

var joker: Card
var row: Array[Card] = []
var pace := 1.0                        ## o seu lado corre mais
var _rest: Array[Transform3D] = []
var _roads := []
var _windows: Array[MeshInstance3D] = []
var _engine: MatchEngine
var _off := false                      ## a municao ja foi usada, ou o turno acabou
var _size := {}                        ## quanto do cartucho cada carta ja tem


## Os seis estalos das capsulas, em segundos, no ritmo do oponente (pace 1.0).
const CLICKS := [0.53, 0.77, 0.97, 1.17, 1.33, 1.53]


func reload(main: Node3D, monster: Card) -> void:
	joker = monster
	_engine = main.engine
	pace = 0.80 if monster.side == 0 else 1.0
	row.assign(main.hand if monster.side == 1 else main.foe_hand)
	for c in row:
		_rest.append(c.global_transform)
		main._held[c] = self
	await _open(main, monster.side, PLANS.data["capsulas_seu" if monster.side == 0 else "capsulas"])


func gesture() -> void:
	if side == 1:
		game.enemy.cast("monster")


func lingers() -> bool:
	return true


## A placa da sua vida se abre onde as capsulas passam a caminho da sua mao.
func flying() -> Array[MeshInstance3D]:
	return _windows


func step() -> void:
	joker.body.scale = Vector3.ONE * piece("J")[3]
	joker.param("glow", 0.5 * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(1.4 * pace, 1.8 * pace, t)))
	for i in 3:
		if once("soco%d" % i, [0.51, 0.765, 0.93][i] * pace):
			motes(joker.global_position, 5, 55.0, Vector3.UP, 6.0)
	for i in CLICKS.size():
		if once("conta%d" % i, CLICKS[i] * pace):
			fx.sfx("mosqueteiro-recarga-conta%d" % i, 1.0, 0.0)
	if _roads.is_empty():
		_pave()
	for i in row.size():
		var lag := 0.035 * (row.size() - 1 - i)
		var v := piece_at("M", t - lag)
		var xf := _rest[i]
		xf.origin += xf.basis.y.normalized() * v[1] * xf.basis.get_scale().x
		row[i].global_transform = Transform3D(xf.basis * Basis(Vector3.BACK, deg_to_rad(v[5])) * Basis.from_scale(Vector3.ONE * v[3]), xf.origin)
		_mark(row[i], piece_at("I", t - lag)[3], 1.0)
	for i in 3:
		_shell_flies(i)
	if once("trava", LOCK * pace):
		fx.sfx("mosqueteiro-recarga-bate", 1.0, 0.0)
	if once("solta", _plan.fim - 0.03):
		joker.body.scale = Vector3.ONE
		joker.param("glow", 0.0)
		for i in row.size():
			row[i].global_transform = _rest[i]
			game._held.erase(row[i])
			_size[row[i]] = 1.0


## Os tres caminhos, em pixels: do Coringa a mesa, a mesa de novo e a mao.
func _pave() -> void:
	var there := Arena.toward(1 - side)
	for i in 3:
		var goal := Vector2(540, 1650 if side == 1 else 720)
		if not row.is_empty():
			goal = _on(row[clampi(roundi((row.size() - 1) * [0.82, 0.18, 0.50][i]), 0, row.size() - 1)], Vector2(-0.28, -0.18))
		_roads.append([px(joker.global_position), px(Vector3([1.7, 0.9, 1.9][i], 0.10, -there * (0.9 if side == 0 else 0.6))),
				px(Vector3([-0.3, -1.5, 0.4][i], 0.10, there * (1.1 if side == 0 else 1.4))), goal])


func _shell_flies(i: int) -> void:
	var name := "S%d" % (i + 1)
	var line: Array = _roads[i]
	var v := piece(name)
	for q in [1, 2, 3]:
		if v[3] > 0.0 and v[2] >= q - 0.02 and once("quica%d%d" % [i, q], 0.0):
			var at := spot(line[q], NEAR)
			fx.burst(at, wide(60.0 if q < 3 else 53.0 if side == 0 else 85.0, NEAR), Kit.hot(side, 0.7), 0.12, false, 7.0, ABOVE)
			motes(at, 5, 45.0, Vector3.UP, ABOVE)
	var here := _path(line, v[2])
	if side == 1:
		_window(i, spot(here, NEAR) if v[3] > 0.5 else rig.goal.origin + rig.goal.basis.z * 3.0)
	if v[3] <= 0.5:
		return
	var trail := PackedVector3Array()
	for k in 7:
		var was := piece_at(name, t - 0.10 * (1.0 - k / 6.0))
		if was[3] > 0.5:
			trail.append(spot(_path(line, was[2]), NEAR))
	ribbon(trail, 9.0, ink(0.2, 0.7), ABOVE, false, true)
	var long := 78.0 * lerpf(1.0, 0.62 if side == 0 else 1.35, v[2] / 3.0)
	var a := deg_to_rad(v[5]) * (1.0 if i != 1 else -1.0)
	_cartridge(func(p: Vector2) -> Vector3: return spot(here + p.rotated(a) * long, NEAR), 4.5, ABOVE, 1.0, 0.7)


## Em saltos: cada quique mais baixo que o anterior, e o ultimo sobe ate a mao.
func _path(line: Array, z: float) -> Vector2:
	var i := clampi(int(z), 0, 2)
	var u := clampf(z - i, 0.0, 1.0)
	return (line[i] as Vector2).lerp(line[i + 1], u) + Vector2.UP * sin(PI * u) * [170.0, 120.0, 130.0][i]


func _window(i: int, at: Vector3) -> void:
	while _windows.size() <= i:
		_windows.append(MeshInstance3D.new())
		_windows[-1].top_level = true
		add_child(_windows[-1])
	_windows[i].global_transform = Transform3D(rig.goal.basis.scaled_local(Vector3.ONE * wide(150.0, NEAR)), at)


## As regras gastam a municao quando a magia e anunciada; a marca espera o efeito dela comecar.
func _armed() -> bool:
	return game.engine == _engine and (_engine.state.players[side].redirect_discard or (game._spell is Voice and game._spell.side == side))


## A mao inteira e a municao: quem sai dela perde o cartucho, e quem entra ganha um.
func rest() -> void:
	_off = _off or not _armed()
	var now: Array = [] if _off else game.hand if side == 1 else game.foe_hand
	for c: Card in now:
		if not _size.has(c):
			_size[c] = 0.0
	var step_ := get_process_delta_time() / LEAVE
	var seen: Array = []
	var looks: Array = [rig.goal, game.foe_hand.size()]
	for c in _size.keys():
		if not is_instance_valid(c):
			_size.erase(c)
			continue
		_size[c] = move_toward(_size[c], 1.0 if c in now else 0.0, step_)
		if _size[c] == 0.0 and not c in now:
			_size.erase(c)
		elif c.is_visible_in_tree():
			seen.append(c)
			looks.append(c.get_instance_id())
			looks.append(c.global_transform)
			looks.append(c.front)
			looks.append(_facing(c))
			looks.append(_size[c])
	if not still(looks):
		for c: Card in seen:
			_mark(c, 1.0, _size[c])
	if _off and _size.is_empty():
		set_process(false)
		queue_free()


## 1 = ela mostra a face a quem ve; -1 = o verso.
func _facing(c: Card) -> float:
	var xf := c.global_transform
	return 1.0 if xf.basis.z.dot(rig.global_position - xf.origin) > 0.0 else -1.0


## O cartucho riscado no plano da carta. Na sua mao ele passa por tras da carta vizinha; na dele, pequena, fica por cima do leque.
func _mark(c: Card, size: float, left: float) -> void:
	if size < 0.02 or left <= 0.0:
		return
	var xf := c.global_transform
	var long := (0.76 if side == 0 else 0.46) * size
	var front: float = c.front + (0.03 * game.foe_hand.size() + 0.02 if side == 0 and c.front < 50.0 else 0.0)
	var tip := _facing(c)
	var over_ := xf.basis.z.normalized() * tip * (0.0176 * xf.basis.get_scale().x + 0.005 * Rig.FAR)  # rente a face, antes da carta vizinha
	_cartridge(func(p: Vector2) -> Vector3: return xf * Vector3((MARK.x + p.x * long) * tip, MARK.y - p.y * long, 0.0) + over_, 4.0 if side == 0 else 5.0, front, left, 0.35)


## O estojo com o friso e a bala na ponta. "to" poe no mundo um ponto do desenho, que tem altura 1 e a ponta para cima.
func _cartridge(to: Callable, w: float, front: float, left: float, white: float) -> void:
	var edge := PackedVector3Array()
	for p in SHAPE:
		edge.append(to.call(p))
	fill(edge, hollow(left), front)
	ribbon(edge, w, ink(white), front, true, false, left)
	for y: float in [-0.10, 0.36]:
		ribbon(PackedVector3Array([to.call(Vector2(-0.17, y)), to.call(Vector2(0.17, y))]), w * 0.8, ink(white), front, false, false, left)


func _on(c: Card, p: Vector2) -> Vector2:
	return px(c.global_transform * Vector3(p.x, p.y, 0.0))
