class_name Beam
extends AngelFx
## Visão Celestial (Q), o facho: o Q vira uma argola que joga um facho de luz direto na carta certa. Ele fecha o foco nela e a
## ergue, revelada. Se for J, Q, K ou Coringa, duas auréolas descem pelo facho e se cruzam nela como corrente.
## No Anjo a argola é a auréola dele, que no gesto virou um olho.

const LAID := 0.60
const WAIT := 0.05                     ## as auréolas esperam o jogo carimbar o selo de Trancada

var _spell: Card
var _prey: Card
var _locked := false
var _from: Transform3D
var _spot: Vector3                     ## onde ela está no mundo
var _slot := -1                        ## o slot dela; -1 = está na mão
var _start: Array
var _taken := false
var _back := false                     ## já voltou ao lugar dela: dali em diante quem manda na carta é o jogo


func play(main: Node3D, spell: Card, prey: Card, locked: bool) -> void:
	_spell = spell
	_prey = prey
	_locked = locked
	_from = spell.global_transform
	main._held[spell] = self
	spell.front = ABOVE
	_slot = main.field[prey.side].find(prey)
	await _open(main, spell.side, PLANS.data["visao"])


func gesture() -> void:
	if side == 1:
		game.enemy.cast("magic_q_direto")


func step() -> void:
	if side == 0 and _slot < 0:
		game.foe_open = maxf(game.foe_open, 0.5)
	melt(_spell, _from, piece("Q")[3])
	if not _taken:
		_look()
	if t >= 1.05 and not _back:
		_raise()
	elif _back and _locked:
		_draw_lock()
	_draw_beam()  # depois da carta, para a luz não ficar um quadro atrás dela
	if once("nasce", 0.02):
		fx.sfx("card-flip", 1.3, -8.0)
	if once("abre", 0.64):
		fx.sfx("phase-change", 1.4, -13.0)
	if once("deita", LAID):
		lay(_spell)


func lingers() -> bool:
	return _locked


func rest() -> void:
	_draw_lock()
	if t >= _plan.fim + WAIT:
		set_process(false)
		queue_free()


## O leque pode se mexer até a carta sair dele: o lugar é lido de novo a cada quadro.
func _look() -> void:
	if _slot >= 0:
		_spot = Arena.slot_pos(1 - side, _slot) + Vector3.UP * 0.05
		return
	var row := hand_of(1 - side)
	var i := row.find(_prey)
	var here := home(1 - side, i, row.size())
	if side == 1 and i < row.size() - 1:  # na sua mão o facho aponta para a faixa da carta que a vizinha não tapa
		var step_ := here.origin.distance_to(home(0, i + 1, row.size()).origin)
		here.origin -= here.basis.x * maxf(0.0, 1.0 - step_ / here.basis.x.length()) * 0.5
	_spot = here.origin


## De onde sai o facho: do seu lado da mesa, ou da auréola dele.
func _lamp() -> Vector2:
	return Vector2(540, 1212) if side == 0 else Vector2(540, 508)


# ---------------------------------------------------------------------- facho

func _draw_beam() -> void:
	var h := piece("H")
	var f := piece("F")
	var deep := 3.0
	var goal := spot(_lamp(), deep)
	var at := _from.origin.bezier_interpolate(_from.origin + rig.goal.basis.y * 0.25 * (1.0 if side == 1 else -1.0), goal, goal, h[2])
	var merge := 1.0 if side == 0 else float(t < 0.58)  # do lado dele ela se junta à auréola do rosto
	var tilt := lerpf(88.0, 28.0, smoothstep(0.45, 0.66, t)) if side == 0 else 92.0
	var r: float = lerpf(112.0, 86.0 if side == 0 else 59.0, h[2]) * h[3]
	var lamp := px(at)
	var pool := _pool(f)
	var target := Vector2.ZERO
	for p in pool:
		target += p / pool.size()
	var on: float = f[4] * (1.0 if side == 0 else 1.0 - smoothstep(1.23, 1.38, t))  # no Anjo o olho se fecha antes
	if on > 0.01:
		var mouth := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			mouth.append(lamp + Vector2(cos(a) * r, sin(a) * r * sin(deg_to_rad(tilt))) if side == 0 else _lamp() + Vector2.from_angle(a) * 54.0)
		_light(mouth, pool, on)
	if h[3] < 0.02 or merge <= 0.0:
		return
	halo(ring_at(at, wide(r, deep), tilt), 9.0 if side == 0 else lerpf(9.0, 4.0, h[2]), [], ABOVE, -1.0, merge)
	var ready := smoothstep(0.50, 0.66, t) * (1.0 - smoothstep(1.67, 1.85, t)) if side == 0 else 0.0
	if ready <= 0.02:
		return
	for i in 3:  # os três traços ficam atrás dela, do lado de quem usa
		var dir := (lamp - target).normalized().rotated((i - 1) * 0.62)
		var edge := r / Vector2(dir.x, dir.y / sin(deg_to_rad(tilt))).length()
		var a := lamp + dir * (edge + 24.0)
		chalk(PackedVector3Array([spot(a, deep), spot(a + dir * 17.0 * ready, deep), spot(a + dir * 34.0 * ready, deep)]), 9.0, ABOVE)


## A poça de luz em volta da carta, na tela: deitada no campo, de frente na mão. Depois ela acompanha a carta que sobe.
func _pool(f: PackedFloat32Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var far: float = (70.0 if side == 0 else 118.0) * f[3]
	if _slot < 0:  # na carta da ponta do leque a poça não sai da tela
		far = minf(far, minf(px(_spot).x, 1080.0 - px(_spot).x) - 12.0)
	var up := smoothstep(1.05, 1.17, t) if _taken else 0.0
	for i in 40:
		var a := TAU * i / 40.0
		var p := px(_spot + Vector3(cos(a), 0.0, sin(a)) * 0.98 * f[3]) if _slot >= 0 else px(_spot) + Vector2.from_angle(a) * far
		if _taken:  # a poça vira o contorno da carta, e as bordas do facho acabam nos cantos dela
			p = p.lerp(px(_prey.global_position + rig.goal.basis * _rim(i) * _prey.global_basis.y.length()), up)
		out.append(p)
	return out


## O contorno da carta de frente, mesmo enquanto ela vira, em 40 pontos no sentido dos ponteiros, a partir do meio da direita.
func _rim(i: int) -> Vector3:
	var turns: Array[Vector2] = [Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]
	var p := turns[i / 5].lerp(turns[(i / 5 + 1) % 8], i % 5 / 5.0)
	return Vector3(p.x * 0.52, p.y * 0.735, 0.0)


## O facho são poucos riscos de giz que correm da argola para a carta. As duas bordas encostam na argola e na poça.
func _light(mouth: PackedVector2Array, pool: PackedVector2Array, on: float) -> void:
	var deep := 3.0
	var all := mouth.duplicate()
	all.append_array(pool)
	var hull := Geometry2D.convex_hull(all)
	var edges := []
	for i in hull.size() - 1:
		if mouth.has(hull[i]) and pool.has(hull[i + 1]):
			edges.append([hull[i], hull[i + 1]])
		elif pool.has(hull[i]) and mouth.has(hull[i + 1]):
			edges.append([hull[i + 1], hull[i]])
	if edges.size() == 2:
		for i in 11:
			var k := i / 10.0
			var a: Vector2 = edges[0][0].lerp(edges[1][0], k)
			var b: Vector2 = edges[0][1].lerp(edges[1][1], k)
			if i == 0 or i == 10:
				var line := PackedVector3Array()
				var rng := dice(i)
				var across := (b - a).normalized().orthogonal()
				for j in 9:
					line.append(spot(a.lerp(b, j / 8.0) + across * rng.randf_range(-1.6, 1.6), deep))
				ribbon(line, 6.0, ink(0.35, on), ABOVE, false, false, 0.96)
				continue
			for j in 2:
				var u := fposmod(t * 1.4 + i * 0.29 + j / 2.0, 1.0)
				var tail := maxf(u - 0.24, 0.0)
				ribbon(PackedVector3Array([spot(a.lerp(b, tail), deep), spot(a.lerp(b, (u + tail) * 0.5), deep), spot(a.lerp(b, u), deep)]), 4.5, ink(0.35, on * 0.55 * sin(PI * clampf(u, 0.02, 0.98))), ABOVE, false, true)
	var ring := PackedVector3Array()
	var shake := dice(31)
	var mid := Vector2.ZERO
	for p in pool:
		mid += p / pool.size()
	for p in pool:
		ring.append(spot(p + (p - mid).normalized() * shake.randf_range(-1.5, 1.5), deep))
	ribbon(ring, 6.0, ink(0.35, on * (1.0 if not _taken else 1.0 - smoothstep(1.13, 1.29, t))), ABOVE, true, false, 0.96)
	if not _taken:
		_prey.param("glow", 0.55 * on)


# ---------------------------------------------------------------------- carta

func _stage() -> Array:
	if side == 1:
		return [Vector2(540, 1152), game.HAND_DEPTH - 0.30 * Rig.FAR, game.HAND_SCALE / game.HAND_DEPTH * 1.22, Quaternion.IDENTITY]
	return [Vector2(540, 872), 3.2, 214.0 * Rig.HALF / 540.0, Quaternion.IDENTITY]


func _place() -> Array:
	if _slot >= 0:
		return eye(game.slot_xf(1 - side, _slot, false, true))
	return eye(home(1 - side, hand_of(1 - side).find(_prey), hand_of(1 - side).size()))


func _raise() -> void:
	if not _taken:
		_taken = true
		game._held[_prey] = self
		_start = eye(_prey.global_transform)
		if _slot >= 0:
			_prey.pick_up()
		elif side == 0:
			_start[3] = (_start[3] as Quaternion) * Stamp.TURNED  # estava de costas: vira enquanto vem
		_prey.conceal(false)
		_prey.front = ABOVE
		fx.sfx("card-flip", 1.0, -5.0)
	var c := piece("C")
	var stage := _stage()
	var home_ := _place()
	var back := t > 1.833
	var a: Array = home_ if back else _start
	var u: float = c[2]
	var turn := 1.0 if back else float(c[3])
	if back and u < 0.55:  # perto do lugar dela, já entra na ordem do leque
		_prey.front = game.HAND_FRONT if side == 1 and _slot < 0 else 0.0
	var xf: Transform3D = game._bow(a, stage, Vector2(0, -40), Vector2(0, 50 if side == 0 else -50), u, clampf(turn if not back else u, 0.0, 1.0))
	xf = Transform3D((xf.basis * Basis(Vector3.BACK, -deg_to_rad(c[5]))).scaled_local(Vector3(2.0 - c[4], c[4], 1.0)), xf.origin)
	_prey.global_transform = rig.goal * xf
	_prey.param("glow", 0.85 * (1.0 - smoothstep(1.33, 1.73, t)))
	_prey.revealed = true
	if _locked:
		_draw_lock()
	if t >= 2.353:
		_put_back()


## Duas auréolas descem pelo facho, passam em volta da carta e se cruzam nela.
func _draw_lock() -> void:
	var l := piece("L")
	if t < 1.163 or l[3] < 0.05:
		return
	var card := _prey.global_position
	var corner := _prey.global_transform * Vector3(-0.42, -0.52, 0.02)
	var goal := card.lerp(corner, l[1])
	var at := spot(_lamp(), 3.0).lerp(goal, l[2])
	var broad := _prey.global_basis.x.length()
	at += rig.goal.basis.z * broad * 0.80 * l[3] * minf(1.0, l[1] * 5.0)  # ao se recolher sai de dentro da carta, inteira
	for way: float in [-1.0, 1.0]:
		var ring := ring_at(at, broad * 0.70 * l[3], lerpf(15.0, 82.0, l[1] * l[1]), deg_to_rad(l[5] + 12.0) * way * (1.0 - l[1]))
		chalk(arc(ring), lerpf(10.0, 6.0, l[1]), ABOVE, true)
	if side == 1 and l[1] > 0.9:
		window(0, at, broad * 0.36 / wide(1.0, depth(at)))
	if once("tranca", 1.383):
		fx.sfx("combat-tie", 1.2, -5.0)
		rig.shake(0.05, 0.14)
		motes(card + rig.goal.basis.z * 0.1, 14, 110.0, rig.goal.basis.z)


func _put_back() -> void:
	_back = true
	game._held.erase(_prey)
	_prey.param("glow", 0.0)
	if _slot >= 0:
		_prey.global_transform = game.slot_xf(1 - side, _slot, false, true)
		_prey.lie_down(_prey.global_position.y)
		_prey.squash(1.06, 0.95)
	else:
		_prey.front = 0.0 if side == 0 else game.HAND_FRONT
	fx.sfx("card-play", 1.0, -10.0)
