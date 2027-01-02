class_name Swarm
extends Node
## A Destruicao de Reforco do Mago, o Enxame: o K vira luz e explode em sete misseis magicos, que giram em roda e
## disparam em rajada; o ultimo estoura o reforco. A carta principal fica. Vale nos dois sentidos.

const LIGHT := 0.28              ## a carta, ja acesa, comeca a se recolher num ponto de luz
const BORN := 0.40               ## os misseis nascem
const FIRST := 0.78              ## sai o primeiro
const GAP := 0.07                ## de um para o outro
const FLY := 0.40
const HIT := FIRST + GAP * 6.0 + FLY  ## o ultimo chega
const END := 2.45
const SPREAD: Array[float] = [-0.45, 0.4, -0.15, 0.25, -0.35, 0.45, 0.0]  ## onde cada um bate, na largura do reforco
const ARCS: Array[float] = [-2.4, 1.6, -1.2, 2.0, -1.9, 0.9, -0.3]        ## e para que lado se abre a curva dele
const SHARDS: Array[Vector2] = [Vector2(-0.24, 0.46), Vector2(0.27, 0.36), Vector2(0.02, 0.05), Vector2(-0.31, -0.22), Vector2(0.22, -0.47)]
const PUSH: Array[Vector3] = [Vector3(-2.0, 3.9, 0.9), Vector3(-1.6, 4.4, -0.9), Vector3(0.2, 5.1, 1.0), Vector3(2.1, 4.0, 0.9), Vector3(1.7, 4.3, -0.8)]
const SPIN: Array[Vector3] = [Vector3(4, 2, -3), Vector3(-5, 1, -2), Vector3(3, -4, 2), Vector3(5, 2, 4), Vector3(-4, 3, 3)]

static var _grid: ArrayMesh      ## a carta em pedacinhos, para poder torcer

var tracks := {}                 ## trecho -> onde esta quem se move, para quem mede o movimento
var _game: Node3D
var _spell: Card
var _extra: Card                 ## o reforco; null = o slot so tinha marcador
var _main: Card                  ## a principal, que fica
var _side := 0                   ## de quem e o K
var _from: Transform3D           ## onde o anuncio o deixou
var _goal: Vector3
var _pile: Array[Card] = []      ## ele e os outros do mesmo slot: o ultimo missil leva todos
var _bases: Array[Transform3D] = []  ## onde cada caco se partiu
var _shell := MeshInstance3D.new()
var _bolts: Array[Bolt] = []
var _pieces: Array[Card] = []
var _spare: Array[Card] = []     ## os cacos ja montados e escondidos, um por quadro: todos de uma vez pesavam no estouro
var _t := 0.0
var _done := {}
signal finished


## As regras ja destruiram o reforco; na tela, ele ainda esta no slot.
func play(game: Node3D, spell: Card, extra: Card, main: Card) -> void:
	_game = game
	_spell = spell
	_extra = extra
	_main = main
	_side = spell.side
	_from = spell.global_transform
	_goal = (extra if extra != null else main).global_position + Vector3.UP * 0.05
	game._held[spell] = self
	if extra != null:
		_pile.append(extra)
		_pile.append_array(extra.mates)
		extra.mates.clear()
	for c in _pile:
		c.pick_up()
		c.front = Card.ON_TABLE + 0.2
		game._held[c] = self
	_shell.mesh = _sheet()
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.material_override = Kit.material("tira", {"atlas": Kit.ATLAS, "cell": spell._face, "ink": Kit.ACCENT[_side], "paper": Kit.VOID, "front": 99.0})
	game.add_child(self)
	game.add_child(_shell)
	spell.visible = false
	game.fx.sfx("card-flip", 0.8, -5.0)
	_step()
	await finished
	_shell.queue_free()
	for c in _pieces:
		c.queue_free()
	queue_free()


## O painel de baixo nao precisa se abrir para nada daqui.
func flying() -> Array[MeshInstance3D]:
	return []


func _process(delta: float) -> void:
	_t += delta
	_step()


func _once(key: String, at: float) -> bool:
	if _t < at or _done.has(key):
		return false
	_done[key] = true
	return true


func _part(a: float, b: float) -> float:
	return clampf((_t - a) / (b - a), 0.0, 1.0)


func _step() -> void:
	tracks.clear()
	_kindle()
	if _t >= BORN and _t < HIT and _spare.size() < _pile.size() * SHARDS.size():
		_spare.append(_shard(_pile[_spare.size() / SHARDS.size()], _spare.size() % SHARDS.size()))
	if _t >= BORN:
		_swarm()
	if _t >= HIT:
		_scatter(_t - HIT)
	if _once("grave", HIT + 0.34):
		for c in _pile:
			_lay(c)
	if _once("spell", HIT + 0.62):
		_lay(_spell)
	if _t >= END:
		set_process(false)
		finished.emit()


## Onde o K se transforma: do lado de quem lanca.
func _pad() -> Vector3:
	return Vector3(1.05, 1.25, 2.7) if _side == 0 else Vector3(1.75, 1.35, -2.55)


## Do lado de la tudo e um pouco maior, para a distancia nao o encolher.
func _far() -> float:
	return 1.0 if _side == 0 else 1.15


# ---------------------------------------------------------- a carta vira luz

static func _sheet() -> ArrayMesh:
	if _grid == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ix in 12:
			for iy in 30:
				for d: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
					var uv := Vector2((ix + d[0]) / 12.0, (iy + d[1]) / 30.0)
					st.set_uv(uv)
					st.add_vertex(Vector3(uv.x - 0.5, (uv.y - 0.5) * 1.43, 0))
		_grid = st.commit()
		_grid.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	return _grid


## Ela vai para o lugar dela, acende e se recolhe num ponto.
func _kindle() -> void:
	var gather := _part(LIGHT, LIGHT + 0.30)
	_shell.visible = gather < 1.0
	if gather >= 1.0:
		return
	var u := smoothstep(0.0, 0.34, _t)
	var q := _from.basis.get_rotation_quaternion().slerp(_game.rig.goal.basis.get_rotation_quaternion(), u)
	var big := lerpf(_from.basis.get_scale().x, 1.15 * _far(), u)
	_shell.global_transform = Transform3D(Basis(q) * Basis.from_scale(Vector3.ONE * big), _from.origin.lerp(_pad(), u))
	var m: ShaderMaterial = _shell.material_override
	m.set_shader_parameter("glow", smoothstep(LIGHT - 0.14, LIGHT + 0.12, _t))
	m.set_shader_parameter("gather", gather)
	tracks["k"] = _game.rig.goal.affine_inverse() * _shell.global_transform


# --------------------------------------------------------------- os misseis

## O lugar do missil "i" na roda.
func _wheel(i: int, when: float) -> Vector3:
	var a := TAU * i / 7.0 + (when - LIGHT) * 7.5
	var eye: Basis = _game.rig.goal.basis
	return _pad() + (eye.x * cos(a) + eye.y * sin(a)) * 0.72 * _far()


func _swarm() -> void:
	var p := _pad()
	if _once("born", BORN):
		for i in 7:
			var b := Bolt.new().setup(_side, 0.155 * _far(), 0.22, i * 7.3)
			_game.add_child(b)
			_bolts.append(b)
		_game.fx.burst(p, 0.8 * _far(), Kit.hot(_side, 0.6), 0.2, false, 9.0, 6.0)
	var grow := smoothstep(BORN, LIGHT + 0.40, _t)
	for i in 7:
		var out := FIRST + GAP * i
		var end := _goal + Vector3(SPREAD[i], 0, 0)
		if _t < out:
			_fly(i, p.lerp(_wheel(i, _t), grow), grow)
		elif _t < out + FLY:
			# Sai pela tangente da roda.
			var home := _wheel(i, out)
			var tang := (_wheel(i, out + 0.01) - home).normalized()
			_fly(i, home.bezier_interpolate(home + tang * 1.3, end + Vector3(ARCS[i], 1.9, 0.9 * Arena.toward(_side)), end, pow(_part(out, out + FLY), 1.25)), grow)
		if _once("go%d" % i, out):
			_game.fx.sfx("card-flip", 1.5 + 0.07 * i, -9.0)
		if _once("hit%d" % i, out + FLY):
			_bolts[i].finish()
			if i < 6:
				_tap(end, i)
			else:
				_smash()


func _fly(i: int, at: Vector3, big: float) -> void:
	_bolts[i].go(at, big)
	tracks["missil%d" % i] = Transform3D(Basis.IDENTITY, _game.rig.goal.affine_inverse() * at)


## Faiscas em ponto.
func _motes(at: Vector3, r: float, n: int, speed: float) -> void:
	_game.fx.sparks(n, Kit.hot(_side, 0.55), {"from": at, "radius": r, "aim": _game.rig.goal.basis.y, "spread": 1.0, "speed": speed, "gravity": 0.6, "life": 0.6,
			"size": Vector2(0.032, 0.034), "front": 6.2})


func _tap(at: Vector3, i: int) -> void:
	_game.fx.burst(at, 0.55, Kit.hot(_side, 0.7), 0.18, false, 9.0, 6.0)
	_motes(at, 0.05, 24, 2.2)
	_game.fx.sfx("combat-tie", 1.4 + 0.1 * i, -9.0)
	(_extra if _extra != null else _main).tween_param("flash", 0.9, 0.0, 0.14)
	_main.hop(0.07, 0.16, 0.0, 0.03)


func _smash() -> void:
	for c in _pile:
		_split(c)
	_game.fx.sfx("card-shatter", 0.95, -3.0)
	_game.fx.sfx("combat-tie", 0.8, -5.0)
	_game.rig.shake(0.055, 0.18)
	_main.hop(0.176, 0.26, 0.0, 0.06)
	_game.fx.burst(_goal + Vector3.UP * 0.1, 1.15, Kit.hot(_side, 0.65), 0.26, false, 11.0, 6.0)
	_motes(_goal, 0.12, 70, 3.6)
	_game.fx.ring(_goal, 1.15, Kit.hot(_side, 0.5), 0.34, true, 0.10, 0.92, {"front": 3.0})


# ------------------------------------------------------------------ os cacos

## Cada caco e a carta inteira, mostrando so o que esta mais perto do centro dele que do dos outros.
func _split(from: Card) -> void:
	for i in SHARDS.size():
		var c: Card = _shard(from, i) if _spare.is_empty() else _spare.pop_front()
		c.rank = from.rank
		c._face = from._face
		c.copied = from.copied
		c._printed = from._printed
		c.conceal(not from.revealed)
		c.visible = true
		c.tween_param("glow", 0.9, 0.0, 0.3)
		_pieces.append(c)
		_bases.append(from.global_transform)
	from.visible = false


func _shard(from: Card, i: int) -> Card:
	var c := Card.new().setup(from.rank, 0, from.side)
	c.visible = false
	_game.add_child(c)
	c.front = 6.0
	var planes := []
	for j in SHARDS.size():
		if i != j:
			var n := (SHARDS[i] - SHARDS[j]).normalized()
			planes.append(Vector4(n.x, n.y, ((SHARDS[i] + SHARDS[j]) * 0.5).dot(n), 1.0))
	c.param("cuts", planes)
	return c


func _exit_tree() -> void:
	for c in _spare:
		if is_instance_valid(c):
			c.queue_free()


## "s" = segundos desde a quebra.
func _scatter(s: float) -> void:
	var big := lerpf(1.0, 1.75 if _side == 0 else 1.35, smoothstep(0.0, 0.28, s))
	var gone := smoothstep(0.42, 0.84, s)
	for i in _pieces.size():
		var c := _pieces[i]
		var k := i % SHARDS.size()
		var base := _bases[i]
		var off := Vector3(SHARDS[k].x, SHARDS[k].y, 0.0)
		var p := base * off + PUSH[k] * s + Vector3.DOWN * 4.5 * s * s
		p.y = maxf(p.y, 0.10)
		var turn := Basis(Quaternion(SPIN[k].normalized(), SPIN[k].length() * s))
		c.global_transform = Transform3D((turn * base.basis).scaled(Vector3.ONE * big), p) * Transform3D(Basis.IDENTITY, -off)
		c.param("burn", gone)
		c.visible = gone < 0.98


## Reaparece deitada no Cemiterio, desenhando-se.
func _lay(c: Card) -> void:
	c.visible = true
	c.clean(0.0001)
	c.param("glow", 0.0)
	c.param("rim", 0.3)
	c.revealed = true
	c.conceal(false)
	c.spot = Arena.GRAVE
	c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * _game._stack(_game.grave.size()))
	_game.grave.append(c)
	c.lie_down(c.global_position.y)
	_game._held.erase(c)
	c.tween_param("reveal", 0.0, 1.0, 0.35)
