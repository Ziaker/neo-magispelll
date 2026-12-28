extends "res://scripts/debug/magias/magia.gd"
## Protótipo. A base das magias do Mosqueteiro: a bala, o rastro reto, o clarão da boca, o furo e a vaga de mais um reforço.
## O tempo e o giz solto vêm da base das magias do Anjo, só lida; o movimento vem de tiros.py, no Blender.

const MINE: JSON = preload("res://scripts/debug/tiros/plano.json")
const PARK := Vector3(-2.97, 0.06, 1.36)   ## onde a vaga espera: ao lado da fileira de quem usou, junto do baralho
const HOLE := Vector3(0.10, -0.08, 0.0)
const TAIL := 0.075                        ## segundos de rastro forte atrás da bala

var spell: Card
var prey: Card
var home_spell: Transform3D
var home_prey: Transform3D
var _holed := false


## A carta escolhida sai da mão assim que o efeito começa.
func start(main: Node3D, magic: Card, chosen: Card, plan: String) -> void:
	var plans: Dictionary = PLANS.data
	plans.merge(MINE.data, true)
	spell = magic
	prey = chosen
	home_spell = magic.global_transform
	home_prey = chosen.global_transform
	(main.hand if chosen.side == 0 else main.foe_hand).erase(chosen)
	chosen.reparent(main)
	chosen.global_transform = home_prey
	chosen.front = ABOVE - 0.5
	magic.front = ABOVE
	main._held[magic] = self
	main._held[chosen] = self
	stay = 0.6  # no jogo, enquanto a vaga vale
	await _open(main, magic.side, plan)


func gesture() -> void:
	if side == 1:
		game.enemy.cast("magic_j")


# -------------------------------------------------------------------- lugares

## A boca do mosquete dele, ou a borda da carta da magia mais perto do alvo.
func muzzle(aim: Vector3) -> Vector3:
	if side == 1:
		var bones: Skeleton3D = game.enemy._skeleton
		return bones.global_transform * bones.get_bone_global_pose(bones.find_bone("Clarao")).origin
	var way := (px(aim) - px(home_spell.origin)).normalized()
	return spot(px(home_spell.origin) + way * 125.0, depth(home_spell.origin))


## Para onde a boca dele aponta: a beira da tela daquele lado.
func wall() -> Vector3:
	var at := muzzle(Vector3.ZERO)
	var here := px(at)
	return spot(Vector2(24.0 if here.x < 540.0 else 1056.0, here.y + 70.0), depth(at))


func park() -> Transform3D:
	return Transform3D(Basis(Card.lying(true, true)).scaled(Vector3.ONE * 0.80), Vector3(PARK.x, PARK.y, PARK.z * Arena.toward(side)))


func table(x: float, z: float) -> Vector3:
	return Vector3(x, 0.10, z * Arena.toward(side))


# --------------------------------------------------------------------- cartas

## A magia faz as vezes da arma: recua a cada tiro. y = recuo contra a mira, r = tranco.
func gun(name: String, aim: Vector3) -> void:
	if _done.has("deita"):
		return
	var v := piece(name)
	var way := (px(aim) - px(home_spell.origin)).normalized()
	var at := px(home_spell.origin) + way * v[1] * 75.0
	var lean := Quaternion(rig.goal.basis.z.normalized(), deg_to_rad(v[5]) * (1.0 if way.x < 0.0 else -1.0))
	spell.global_transform = Transform3D(Basis(lean) * home_spell.basis * Basis.from_scale(Vector3.ONE * maxf(v[3], 0.05)), spot(at, depth(home_spell.origin)))
	spell.param("glow", lerpf(0.35, 0.8, smoothstep(0.0, 0.3, t)))


## A magia se desfaz em giz e reaparece no Cemitério.
func fade(from: float) -> void:
	if _done.has("deita"):
		return
	spell.param("burn", smoothstep(from, from + 0.28, t))
	spell.visible = t < from + 0.28
	if once("deita", from + 0.34):
		lay(spell)


func grave_xf() -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(game.grave.size()))


## A carta descartada voa de "a" ao Cemitério: u = caminho, high = altura, turn = giro em graus no plano dela.
func toss(a: Transform3D, u: float, high: float, turn: float, size := 1.0) -> void:
	if _done.has("cai"):
		return
	var b := grave_xf()
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, u))
	var big := lerpf(a.basis.get_scale().x, b.basis.get_scale().x, u) * size
	var up := (rig.goal.basis.y * 0.6 + Vector3.UP).normalized() * high
	prey.global_transform = Transform3D(Basis(q) * Basis(Vector3.BACK, deg_to_rad(turn)) * Basis.from_scale(Vector3.ONE * big), a.origin.lerp(b.origin, u) + up)
	if u > 0.5:
		prey.conceal(false)


## Chegou ao Cemitério: já deitada, sem se redesenhar.
func drop(at: float) -> void:
	if not once("cai", at):
		return
	_holed = false
	prey.visible = true
	prey.revealed = true
	prey.conceal(false)
	prey.spot = Arena.GRAVE
	prey.param("rim", 0.3)
	prey.global_transform = grave_xf()
	game.grave.append(prey)
	prey.lie_down(prey.global_position.y)
	game._held.erase(prey)
	fx.sfx("card-play", 0.9, -7.0)


# ---------------------------------------------------------------------- tiros

func bang(at: Vector3, aim: Vector3) -> void:
	fx.sfx("combat-tie", 1.25, -3.0)
	fx.sfx("card-shatter", 1.9, -13.0)
	rig.shake(0.045, 0.14)
	var way := (px(aim) - px(at)).normalized()
	var d := depth(at)
	fx.burst(at, wide(150.0, d), Kit.hot(side, 0.8), 0.13, false, 9.0, ABOVE)
	var fwd := rig.goal.basis.x * way.x - rig.goal.basis.y * way.y
	fx.sparks(9, Kit.hot(side, 0.6), {"from": at, "radius": wide(8.0, d), "aim": fwd, "spread": 0.45, "speed": wide(900.0, d), "gravity": 0.0, "life": 0.28,
			"size": Vector2(wide(7.0, d), 0.05), "front": ABOVE, "floor_y": -9.0})


## O estalo curto de cada quique.
func ping(key: String, when: float, at: Vector3, big := 1.0) -> void:
	if not once(key, when):
		return
	fx.sfx("combat-tie", 1.9 + 0.12 * _done.size() / 6.0, -11.0)
	fx.burst(at, wide(80.0 * big, depth(at)), Kit.hot(side, 0.7), 0.13, false, 7.0, 6.0)
	motes(at, 7, 60.0 * big, Vector3.UP, 6.0)


## A bala e o rastro: retas, com a quina viva em cada quique. "line" são os pontos do caminho que o canal z percorre.
func shot(name: String, line: Array, front := ABOVE) -> void:
	var rows: Array = _plan.pecas[name]
	var v := piece(name)
	var now := t * 60.0
	var trail := PackedVector3Array()
	var ink_ := 0.0
	# o caminho inteiro fica um instante como um risco fino que se apaga
	for q in range(maxi(0, int(now) - 26), mini(int(now) + 1, rows.size())):
		if rows[q][3] > 0.5:
			trail.append(_on(line, rows[q][2]))
			ink_ = maxf(ink_, 1.0 - (now - q) / 26.0)
	if v[3] > 0.5:
		trail.append(_on(line, v[2]))
	trail = _corners(trail, line, name, now)
	if trail.size() > 1:
		ribbon(trail, 3.4, ink(0.3, 0.75 * ink_), front, false, false, clampf(ink_ * 1.5, 0.0, 1.0))
	if v[3] <= 0.5:
		return
	var at := _on(line, v[2])
	var back := piece_at(name, t - TAIL)
	var from := _on(line, back[2] if back[3] > 0.5 else 0.0)
	var knee := _on(line, floorf(v[2])) if floorf(v[2]) > back[2] else from
	if knee != from:
		blade(knee, from, 9.0, ink(0.5), front)
	blade(at, knee, 20.0, ink(0.9), front)
	disc(at, 11.0, front)


func piece_at(name: String, when: float) -> PackedFloat32Array:
	var was := t
	t = maxf(when, 0.0)
	var out := piece(name)
	t = was
	return out


func _on(line: Array, k: float) -> Vector3:
	var i := clampi(int(k), 0, line.size() - 2)
	return (line[i] as Vector3).lerp(line[i + 1], clampf(k - i, 0.0, 1.0))


## Põe no rastro as quinas exatas que caíram entre dois quadros.
func _corners(trail: PackedVector3Array, line: Array, name: String, now: float) -> PackedVector3Array:
	var rows: Array = _plan.pecas[name]
	var out := PackedVector3Array()
	var last := -1.0
	for q in range(maxi(0, int(now) - 26), mini(int(now) + 1, rows.size())):
		if rows[q][3] <= 0.5:
			continue
		var k: float = rows[q][2]
		if last >= 0.0 and floorf(k) > floorf(last) and floorf(k) < k:
			out.append(line[mini(int(k), line.size() - 1)])
		out.append(_on(line, k))
		last = k
	if last >= 0.0 and piece(name)[3] > 0.5:
		out.append(trail[-1])
	return out


func disc(at: Vector3, r: float, front: float, col := ink(1.0)) -> void:
	var rim_ := PackedVector3Array()
	var u := wide(r, depth(at))
	for i in 12:
		rim_.append(at + (rig.goal.basis.x * cos(TAU * i / 12.0) + rig.goal.basis.y * sin(TAU * i / 12.0)) * u)
	fill(rim_, col, front)


## O furo na carta: um buraco escuro, a borda de giz e três rachaduras curtas.
func hole(xf: Transform3D, front := ABOVE) -> void:
	var at := xf * (HOLE + Vector3(0, 0, 0.02))
	var u := xf.basis.x.length()
	var edge := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 11:
		var a := TAU * i / 11.0
		edge.append(at + (xf.basis.x * cos(a) + xf.basis.y * sin(a)) * 0.085 * rng.randf_range(0.8, 1.2))
	fill(edge, hollow(), front)
	ribbon(edge, clampf(wideness(u) * 0.028, 2.0, 7.0), ink(0.7), front, true)
	for a: float in [0.5, 2.4, 4.3]:
		var way := xf.basis.x * cos(a) + xf.basis.y * sin(a)
		ribbon(PackedVector3Array([at + way * 0.10, at + way * 0.17 + xf.basis.x * 0.02, at + way * 0.25]), clampf(wideness(u) * 0.016, 1.5, 4.0), ink(0.6), front, false, true)


## Quantos pixels tem uma carta com esta largura no mundo, mais ou menos.
func wideness(u: float) -> float:
	return u * 540.0 / (Rig.HALF * depth(prey.global_position))


# ----------------------------------------------------------------------- vaga

## A vaga: contorno tracejado de uma carta deitada, com o "+1" riscado depois.
func ticket(xf: Transform3D, drawn: float, plus: float, front := 1.6) -> void:
	if drawn <= 0.0:
		return
	var paper := PackedVector3Array()
	for c: Vector2 in [Vector2(-0.48, 0.69), Vector2(0.48, 0.69), Vector2(0.48, -0.69), Vector2(-0.48, -0.69)]:
		paper.append(xf * Vector3(c.x, c.y, 0))
	fill(paper, hollow(0.90 * smoothstep(0.3, 1.0, drawn)), front)
	dashes(xf, 8.0 if side == 0 else 6.5, drawn, front, 1.0, 0.35)
	if plus > 0.02:
		var flat := Quaternion(Vector3.RIGHT, -PI * 0.5)
		var read := rig.goal.basis.get_rotation_quaternion().slerp(flat, 0.45)
		plus_one(Transform3D(Basis(read).scaled_local(Vector3.ONE * xf.basis.x.length() * 0.64 * plus), xf.origin + Vector3.UP * 0.01), 11.0 if side == 0 else 9.0, front)


## A vaga parada no lugar dela, com o pulo do plano.
func parked() -> Transform3D:
	var v := piece("V")
	var xf := park()
	xf.basis = xf.basis * Basis.from_scale(Vector3.ONE * maxf(v[3], 0.01))
	xf.origin.y += v[1]
	return xf


func stamp(when: float) -> void:
	if once("mais", when):
		fx.sfx("card-play", 1.25, -6.0)
