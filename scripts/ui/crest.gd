class_name Crest
extends AngelFx
## Proteção Divina (Monstro), o brasão no slot: a auréola sai do Monstro e vira a borda, as asas se fecham nela como portões e
## os três traços cravam a coroa. O brasão bate deitado na carta e se recolhe no canto, onde o jogo carimba o selo da palavra-chave;
## o contorno dourado fica no slot.

const ROUND := Vector2(0.82, 0.92)     ## meia largura e meia altura da borda, em cartas
const LEAVE := 0.30                    ## o contorno se apaga

var _engine: MatchEngine
var _gone := 0.0
var _slot := 0
var _monster: Card
var _lit := 0.0                       ## o brilho que o anúncio deixou nele


func play(main: Node3D, who: int, slot: int, monster: Card) -> void:
	_engine = main.engine
	_slot = slot
	_monster = monster
	if monster != null:
		var now: Variant = monster._mats[0].get_shader_parameter("glow")
		_lit = now if now != null else 0.0
	await _open(main, who, PLANS.data["brasao"])


func gesture() -> void:
	if side == 1:
		game.enemy.cast("monster")


func step() -> void:
	var m := piece("M")
	if _monster != null:
		_monster.body.scale = Vector3.ONE * m[3]
		_monster.param("glow", lerpf(_lit, 0.45, smoothstep(0.0, 0.16, t)) * (1.0 - smoothstep(0.3, 0.7, t)))
	_draw_border()
	_draw_crest()
	if once("sai", 0.08):
		fx.sfx("card-flip", 0.8, -6.0)
	if once("fecha", 0.56):
		fx.sfx("card-play", 0.8, -4.0)
	for i in 3:
		if once("crava%d" % i, [0.65, 0.72, 0.80][i]):
			fx.sfx("combat-tie", 1.2 + 0.14 * i, -11.0)
	if once("bate", 1.11):
		_thud()
	if once("selo", 1.72):
		fx.sfx("card-play", 1.5, -12.0)


func lingers() -> bool:
	return true


## O contorno fica enquanto a protecao vale; o brasao so espera o selo ser carimbado.
func rest() -> void:
	if _gone > 0.0 or game.engine != _engine or not _engine.is_protected(side, _slot):
		_gone += get_process_delta_time()
	var left := 1.0 - _gone / LEAVE
	if t <= _plan.fim + 0.05 or not still([_tick % 3, rig.goal, piece("B"), left]):
		_draw_border(left)
		_draw_crest()
	if _gone >= LEAVE:
		set_process(false)
		queue_free()


## A partida acabou: o contorno se apaga, mesmo com a protecao ainda valendo nas regras.
func leave() -> void:
	_gone = maxf(_gone, 0.001)


func _here() -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.RIGHT, -PI * 0.5)), Arena.slot_pos(side, _slot) + Vector3.UP * 0.06)


func _thud() -> void:
	fx.sfx("card-play", 0.6, -2.0)
	rig.shake(0.08, 0.18)
	var at := _here().origin
	fx.ring(at, 1.5, Kit.hot(side, 0.4), 0.34, true, 0.45, 0.95, {"width": 0.06})
	motes(at, 18, 120.0, Vector3.UP, 0.3)  # por baixo do brasão
	for s in 3:
		var c: Card = game.field[side][s]
		if c != null:
			c.hop(0.10 if s == _slot else 0.05, 0.20, 0.03 * absi(s - _slot), 0.03)


## O brasão inteiro: x para a direita, y para o alto dele, em unidades de carta.
func _crest() -> Transform3D:
	var a := piece("A")
	var seat := _here()
	var lift := (Vector3(0, 0.36, 0.66) if side == 0 else Vector3(0, 0.42, 0.40)) * a[1]  # um pouco para baixo na tela, para não tapar o que está atrás
	var goal := seat.origin + lift
	var from := (_monster.global_position if _monster != null else Arena.monster_pos(side)) + Vector3.UP * 0.1
	var at := from.bezier_interpolate(from + Vector3.UP * 1.1, goal + Vector3.UP * 0.6, goal, a[2])
	var q := rig.goal.basis.get_rotation_quaternion().slerp(seat.basis.get_rotation_quaternion(), clampf(a[4], -0.2, 1.0))
	return Transform3D(Basis(q).scaled_local(Vector3.ONE * lerpf(0.55, 1.0, a[2]) * a[3]), at)


func _draw_crest() -> void:
	if t < 0.10 or t > _plan.fim + 0.05:
		return
	var xf := _crest()
	var away := smoothstep(1.44, 1.70, t)
	var shrink := lerpf(1.0, 0.23, away)
	if t > 1.44:  # recolhe-se no lugar e no tamanho do selo, e espera ali até o jogo carimbá-lo
		xf = xf.scaled_local(Vector3.ONE * shrink).translated(_here().basis * Vector3(-0.42, -0.52, 0.0) * away)
	var front := ABOVE if t < 1.11 else 2.0
	var w := (10.0 if side == 0 else 8.0) * lerpf(0.5, 1.0, shrink)
	var ring := Transform3D(xf.basis * Basis(Vector3.RIGHT, PI * 0.5), xf.origin)
	var round_ := ROUND.lerp(Vector2(0.66, 0.66), 1.0 - smoothstep(0.24, 0.42, t))
	var edge := arc(ring, 0.0, TAU, 0.010, round_.x, round_.y)
	if t > 0.40:
		fill(edge, hollow(0.93 * smoothstep(0.42, 0.56, t)), front)
	var g := piece("G")
	if g[3] > 0.03:
		for way: float in [-1.0, 1.0]:
			var open: float = g[0]
			var turn := deg_to_rad(38.0 - g[5] * 1.2) * way
			var root := xf * Vector3(way * (0.29 + 0.52 * open), -0.50 + 0.10 * open, 0.01 + 0.01 * way)
			var size: float = 1.08 * g[3]
			# De porta aberta a asa está de quina, e vira para a frente ao fechar.
			var slim := lerpf(1.0, 0.45, clampf(open, 0.0, 1.0))
			wing(Transform3D((xf.basis * Basis(Vector3.BACK, turn)).scaled_local(Vector3(size * way * slim, size, size)), root), [0.0, 0.0, 0.0, -6.0, 0.0, -8.0, 0.0], w * 0.62, front)
	chalk(edge, w, front, true)
	for i in 3:
		var s := piece("T%d" % (i + 1))
		if s[4] < 0.15:
			continue
		var a := (i - 1) * 0.55
		var way := Vector2(sin(a), cos(a))
		var foot := Vector2(way.x * round_.x, way.y * round_.y) * 1.10 + way * (0.27 if side == 0 else 0.16) * s[1]
		var tip := foot + way * 0.27 * s[4]
		chalk(PackedVector3Array([xf * Vector3(foot.x, foot.y, 0), xf * Vector3((foot.x + tip.x) * 0.5, (foot.y + tip.y) * 0.5, 0), xf * Vector3(tip.x, tip.y, 0)]), w, front)


## O que fica até o fim do turno: um contorno fino em volta da carta.
func _draw_border(left := 1.0) -> void:
	var b := piece("B")
	if b[4] <= 0.01:
		return
	var xf := _here()
	xf.origin.y -= 0.03
	var half := Vector2(0.60, 0.82) * lerpf(1.18, 1.0, b[3])
	var line := PackedVector3Array()
	var rng := dice(11)
	var corners: Array[Vector2] = [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for e in 4:
		for i in 6:
			var p := corners[e].lerp(corners[(e + 1) % 4], i / 6.0) * half + Vector2(rng.randf_range(-0.008, 0.008), rng.randf_range(-0.008, 0.008))
			line.append(xf * Vector3(p.x, p.y, 0))
	ribbon(line, 26.0 if side == 0 else 20.0, hollow(0.9 * b[4] * left), 0.35, true)  # um vazio em volta separa o contorno das cartas vizinhas
	chalk(line, 10.0 if side == 0 else 7.5, 0.35, true, false, b[4] * left, 0.4, 0.3)


func _exit_tree() -> void:
	if is_instance_valid(_monster):
		_monster.body.scale = Vector3.ONE
		_monster.param("glow", 0.0)
