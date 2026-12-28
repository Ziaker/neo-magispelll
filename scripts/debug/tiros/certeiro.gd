extends "res://scripts/debug/tiros/tiro.gd"
## Protótipo. A base do Tiro Certeiro: a espera, um tiro só na carta do campo e o "−N" que fica nela até a próxima Compra.
## N é o número de cartas que as magias dele descartaram neste turno e no anterior. O movimento vem de certeiro.py, no Blender.

const SHOT_K: JSON = preload("res://scripts/debug/tiros/certeiro.json")
var stand := Vector2(540, 1255)        ## onde a sua magia fica para atirar
const DIGITS := [
	[[0.0, 0.5, -0.24, 0.3, -0.26, -0.25, 0.0, -0.5, 0.25, -0.25, 0.24, 0.3, 0.0, 0.5]],
	[[-0.14, 0.32, 0.03, 0.5, 0.03, -0.5], [-0.16, -0.5, 0.22, -0.5]],
	[[-0.24, 0.28, -0.08, 0.5, 0.16, 0.44, 0.22, 0.2, -0.26, -0.48, 0.28, -0.48]],
	[[-0.24, 0.42, 0.04, 0.5, 0.23, 0.3, 0.02, 0.04, 0.25, -0.18, 0.06, -0.5, -0.26, -0.4]],
	[[0.12, -0.5, 0.12, 0.5, -0.27, -0.16, 0.28, -0.16]],
	[[0.24, 0.5, -0.2, 0.5, -0.22, 0.08, 0.12, 0.12, 0.26, -0.16, 0.08, -0.48, -0.25, -0.4]],
	[[0.2, 0.46, -0.12, 0.3, -0.26, -0.18, -0.02, -0.5, 0.24, -0.26, 0.04, 0.02, -0.24, -0.12]],
	[[-0.26, 0.5, 0.26, 0.5, -0.06, -0.5]],
	[[0.02, 0.04, -0.2, 0.28, 0.02, 0.5, 0.22, 0.28, 0.02, 0.04, -0.26, -0.24, 0.0, -0.5, 0.26, -0.24, 0.02, 0.04]],
	[[0.24, 0.12, -0.02, -0.02, -0.24, 0.24, 0.02, 0.5, 0.24, 0.2, 0.12, -0.5]]]

var count := 3
var at_shot := 1.58
var _base: Transform3D
var _line: Array = []


func start_k(main: Node3D, magic: Card, target: Card, counted: int, plan: String) -> void:
	PLANS.data.merge(SHOT_K.data, true)
	spell = magic
	prey = target
	count = counted
	home_spell = magic.global_transform
	home_prey = target.global_transform
	_base = home_prey
	magic.front = ABOVE
	main._held[magic] = self
	main._held[target] = self
	target.param("prey", Color(Kit.hot(magic.side, 0.15), 1.0))
	at_shot = 1.15 if magic.side == 0 else 1.58
	stay = 1.2  # no jogo, até a próxima Compra
	await _open(main, magic.side, plan + ("_seu" if magic.side == 0 else ""))


func gesture() -> void:
	if side == 1:
		game.enemy.cast("magic_k")


## A magia desce para junto da sua mão, respira e atira. Do lado dele quem atira é o mosquete.
func arm() -> void:
	if side == 1:
		melt(spell, home_spell, lerpf(1.08, 0.5, smoothstep(0.14, 0.40, t)))
		if once("deita", 0.60):
			lay(spell)
		return
	if not _done.has("deita"):
		var v := piece("J")
		var down := smoothstep(0.0, 0.36, t)
		var here := px(home_spell.origin).lerp(stand, down)
		var a := (px(home_prey.origin) - here).normalized()
		var lean := Vector2.UP.angle_to(a) * 0.55 * smoothstep(0.05, 0.40, t) * (1.0 - smoothstep(at_shot + 0.25, at_shot + 0.5, t))
		spell.global_transform = Transform3D(Basis(rig.goal.basis.z.normalized(), -lean + deg_to_rad(v[5]) * 0.4) * home_spell.basis * Basis.from_scale(Vector3.ONE * v[3] * lerpf(1.0, 0.78, down)),
				spot(here + Vector2.UP.rotated(lean) * v[1] * 75.0, depth(home_spell.origin)))
		spell.param("glow", lerpf(0.35, 0.9, smoothstep(0.0, at_shot, t)))
	fade(at_shot + 0.50)


func mouth() -> Vector3:
	return muzzle(Vector3.ZERO) if side == 1 else spell.global_transform * Vector3(0, 0.74, 0)


func fire(line: Array) -> bool:
	if not once("tiro", at_shot):
		return false
	_line = line
	bang(line[0], line[1])
	rig.shake(0.07, 0.20)
	return true


## A carta no lugar dela, com o tranco do plano: x para longe de quem atira, y para cima, r no plano da mesa.
func jolt() -> void:
	var v := piece("T")
	var away := Vector3(0, 0, -Arena.toward(side))
	prey.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(v[5])) * home_prey.basis * Basis.from_scale(Vector3.ONE * v[3]),
			home_prey.origin + away * v[0] * 0.5 + Vector3.UP * v[1])


func struck(key: String, when: float, at: Vector3, big := 1.3) -> bool:
	if not once(key, when):
		return false
	prey.param("prey", Color(0, 0, 0, 0))
	prey.tween_param("flash", 0.9, 0.0, 0.14)
	rig.shake(0.05, 0.14)
	fx.sfx("card-shatter", 1.5, -10.0)
	fx.burst(at, wide(95.0 * big, depth(at)), Kit.hot(side, 0.7), 0.13, false, 8.0, ABOVE)
	motes(at, 8, 70.0 * big, Vector3.UP, ABOVE)
	return true


## Um ponto da carta visto de quem joga: x para a direita, y para baixo na tela, em larguras de carta.
func on_card(x: float, y: float) -> Vector3:
	return prey.global_position + Basis(Vector3.UP, deg_to_rad(piece("T")[5])) * Vector3(x, 0.03, y)


## Deitado na mesa e um pouco virado para a câmera, para se ler.
func leaned(at: Vector3, size: float) -> Transform3D:
	var read := rig.goal.basis.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT, -PI * 0.5), 0.5)
	return Transform3D(Basis(read).scaled_local(Vector3.ONE * size), at + Vector3.UP * 0.02)


## O furo na carta: o buraco, a borda de giz e as rachaduras.
func bore(at: Vector3, r: float, salt := 0, front := 4.0) -> void:
	var edge := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + salt
	for i in 11:
		var a := TAU * i / 11.0
		edge.append(at + Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.8, 1.2))
	fill(edge, hollow(), front)
	ribbon(edge, 4.0, ink(0.7), front, true)
	for k in 4:
		var a := 0.5 + k * 1.6 + salt
		var way := Vector3(cos(a), 0, sin(a))
		ribbon(PackedVector3Array([at + way * r * 1.2, at + way * r * 2.0 + Vector3(0.02, 0, 0), at + way * r * 2.9]), 2.6, ink(0.6), front, false, true)


## "−N" riscado à mão: "drawn" de 0 a 1. O papel escuro por trás separa do desenho da carta.
func minus(xf: Transform3D, n: int, w: float, drawn: float, front := 5.0, paper := true) -> void:
	if drawn <= 0.0:
		return
	var said := str(n)
	var wide_ := 0.5 + said.length() * 0.62
	if paper:
		var back := PackedVector3Array()
		for i in 18:
			var a := TAU * i / 18.0
			back.append(xf * Vector3(cos(a) * (wide_ * 0.5 + 0.22), sin(a) * 0.74, -0.02))
		fill(back, hollow(smoothstep(0.0, 0.3, drawn)), front)
	var strokes := [[-wide_ * 0.5, 0.0, -wide_ * 0.5 + 0.40, 0.0]]
	for i in said.length():
		var x := -wide_ * 0.5 + 0.78 + i * 0.62
		for path: Array in DIGITS[int(said[i])]:
			var moved := []
			for k in path.size() / 2:
				moved.append_array([path[k * 2] + x, path[k * 2 + 1]])
			strokes.append(moved)
	for i in strokes.size():
		var part := clampf(drawn * strokes.size() - i, 0.0, 1.0)
		if part <= 0.0:
			continue
		var line := PackedVector3Array()
		var path: Array = strokes[i]
		var last := part * (path.size() / 2 - 1)
		for k in path.size() / 2:
			if k <= last:
				line.append(xf * Vector3(path[k * 2], path[k * 2 + 1], 0))
			elif k - 1 < last:
				var p := Vector2(path[k * 2 - 2], path[k * 2 - 1]).lerp(Vector2(path[k * 2], path[k * 2 + 1]), last - (k - 1))
				line.append(xf * Vector3(p.x, p.y, 0))
		if line.size() > 1:
			chalk(line, w, front, false, false, 1.0, 0.4, 0.45)


## O campo de lá aparece menor: o que se lê nele é maior.
func far() -> float:
	return 1.45 if side == 0 else 1.0


func settle_prey(when: float) -> void:
	if once("assenta", when):
		prey.global_transform = home_prey
		game._held.erase(prey)
