class_name Winged
extends AngelFx
## Reforço Angelical (K), a vaga alada: o K cria as asas do Anjo e vira o contorno de uma carta deitada, com "+1". Ela pula de
## slot em slot, mostrando que cabe em qualquer um, e pousa ao lado da fileira, onde espera enquanto a vaga vale no turno.

const LAID := 0.60
const PARK := Vector3(-2.97, 0.06, 1.36)  ## ao lado da fileira de quem usou, junto do baralho
const LEAVE := 0.30                    ## a vaga se apaga

var _spell: Card
var _from: Transform3D
var _engine: MatchEngine
var _turn := 0
var _order := 0                        ## quantas vagas dele ja esperavam na mesa
var _gone := 0.0


func play(main: Node3D, spell: Card) -> void:
	_spell = spell
	_from = spell.global_transform
	_engine = main.engine
	_turn = _engine.state.turn
	_order = main.get_children().filter(func(n: Node) -> bool: return n is Winged and n.side == spell.side).size()
	main._held[spell] = self
	spell.front = ABOVE
	await _open(main, spell.side, PLANS.data["reforco"])


func gesture() -> void:
	if side == 1:
		game.enemy.cast("magic_k")


func step() -> void:
	var v := piece("V")
	# O K encolhe um nada, acende e se desfaz: o que fica dele é o contorno.
	if t < LAID:
		_spell.global_transform = _pose(v)
		_spell.param("glow", lerpf(0.35, 0.9, smoothstep(0.0, 0.14, t)))
		_spell.param("burn", smoothstep(0.14, 0.40, t))
		_spell.visible = t < 0.40
	if once("deita", LAID):
		lay(_spell)
	_draw_touches()
	_draw_ticket(v)
	if once("abre", 0.13):
		fx.sfx("card-flip", 0.8, -6.0)
	for i in 3:
		if once("toca%d" % i, [0.68, 0.90, 1.12][i]):
			fx.sfx("card-play", 1.3 + 0.1 * i, -13.0)
			var c: Card = game.field[side][2 - i]
			if c != null:
				c.hop(0.05, 0.16, 0.0, 0.03)
	if once("pousa", 1.46):
		fx.sfx("card-play", 0.9, -5.0)
		rig.shake(0.04, 0.12)


func lingers() -> bool:
	return true


## A vaga ainda vale: e a Estrategia do mesmo turno, e falta o reforco que ela libera.
func _open_slot() -> bool:
	var state := _engine.state
	return game.engine == _engine and state.turn == _turn and state.phase == MatchState.Phase.STRATEGY \
			and _engine.max_horizontals(side) - state.players[side].horizontal_count() > _order


func rest() -> void:
	if _gone > 0.0 or not _open_slot():
		_gone += get_process_delta_time()
	_draw_ticket(piece("V"), 1.0 - _gone / LEAVE)
	if _gone >= LEAVE:
		set_process(false)
		queue_free()


## As paradas do voo: a carta anunciada, os slots da direita para a esquerda e o lugar de espera.
func _stop(i: int) -> Transform3D:
	if i == 0:
		return _from
	if i == 4:
		var at := Vector3(PARK.x + 0.10 * _order, PARK.y + 0.02 * _order, (PARK.z + 0.10 * _order) * Arena.toward(side))
		return Transform3D(Basis(Card.lying(true, true)).scaled(Vector3.ONE * 0.80), at)
	var s := 3 - i
	var xf: Transform3D = game.slot_xf(side, s, true, true)
	if game.extra[side][s] != null:  # já há um reforço ali: a vaga é por cima dele, um pouco para fora
		xf.origin += Vector3(0, 0.08, 0.22 * Arena.toward(side))
	return xf.translated(Vector3.UP * 0.03)


func _pose(v: PackedFloat32Array) -> Transform3D:
	var i := clampi(int(v[2]), 0, 3)
	var a := _stop(i)
	var b := _stop(i + 1)
	var u: float = clampf(v[2] - i, 0.0, 1.0)
	var size := lerpf(a.basis.get_scale().x, b.basis.get_scale().x, u)
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, u) if i == 0 else u)
	var lean := Quaternion(rig.goal.basis.z.normalized(), deg_to_rad(v[5]))
	var high: float = v[1] * (1.0 if side == 0 else 0.95)
	return Transform3D(Basis(lean * q).scaled_local(Vector3(size, size * v[4], size)), a.origin.lerp(b.origin, u) + Vector3.UP * high)


func _draw_ticket(v: PackedFloat32Array, left := 1.0) -> void:
	var drawn := smoothstep(0.12, 0.36, t)
	if drawn <= 0.0:
		return
	var xf := _pose(v)
	var rested := t > 1.46
	var front := 1.6 if t > 0.60 else ABOVE
	var breath := left * (1.0 - 0.25 * (0.5 - 0.5 * cos((t - 1.6) * 3.4)) if t > 1.6 else 1.0)
	var paper := PackedVector3Array()
	for c: Vector2 in [Vector2(-0.48, 0.69), Vector2(0.48, 0.69), Vector2(0.48, -0.69), Vector2(-0.48, -0.69)]:
		paper.append(xf * Vector3(c.x, c.y, 0))
	_draw_wings(xf, v, front, rested, left)  # por trás da carta
	fill(paper, hollow(0.90 * left * smoothstep(0.24, 0.42, t)), front)  # escura como uma carta, para o "+1" ler por cima das outras
	dashes(xf, 8.0 if side == 0 else 6.5, drawn, front, breath, 0.35)
	# O "+1" acompanha a carta, mas nunca fica de lado para quem lê.
	var flat := Quaternion(Vector3.RIGHT, -PI * 0.5)
	var read := rig.goal.basis.get_rotation_quaternion().slerp(flat, v[3] * 0.45)
	var tall := xf.basis.x.length() * lerpf(0.62, 0.64, v[3])
	plus_one(Transform3D(Basis(read).scaled_local(Vector3.ONE * tall), xf.origin + Vector3.UP * 0.01), 11.0 if side == 0 else 9.0, front, drawn * left)


func _draw_wings(xf: Transform3D, v: PackedFloat32Array, front: float, rested: bool, left: float) -> void:
	var w := piece("W")
	if w[3] < 0.03:
		return
	var out := lerpf(0.52, 0.735, v[3]) * xf.basis.x.length()
	var tilt := deg_to_rad(v[5]) * 0.6
	for way: float in [-1.0, 1.0]:
		var root := xf.origin + (rig.goal.basis * Basis(Vector3.BACK, tilt)).x * out * way
		var basis_ := rig.goal.basis * Basis(Vector3.BACK, tilt + deg_to_rad(w[0]) * way)
		var size: float = xf.basis.x.length() * 0.92 * w[3]
		var bend := [0.0, w[0] * 0.10, w[0] * 0.22, w[0] * 0.05, w[0] * 0.14, -w[0] * 0.05, w[0] * 0.05]
		wing(Transform3D(basis_.scaled_local(Vector3(size * way, size, size)), root), bend, 6.5 if side == 0 else 5.0, front, left if not rested else left * clampf(w[3] * 1.4, 0.0, 1.0))


## Onde ela encostou fica um contorno que se apaga.
func _draw_touches() -> void:
	for i in 3:
		var m := piece("M%d" % (i + 1))
		if m[4] > 0.02:
			dashes(_stop(i + 1), 7.0, 1.0, 1.2, m[4], 0.45)
