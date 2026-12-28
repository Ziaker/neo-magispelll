class_name Duster
extends Toss
## Apagador: o apagador da lousa passa pelas cartas de uma vez e só deixa a mancha de giz. Ele vai até o Cemitério, bate duas vezes, e do pó
## que cai as cartas se desenham de novo no monte.

const LONG := 1.72                     ## medidas dele, em larguras da carta: comprido, largo e grosso
const WIDE := 0.62
const FAT := 0.50

var _gone := {}


func kind() -> int:
	return 2


func _init() -> void:
	gap = 0.0


func leaves() -> float:
	return 0.70


func act() -> void:
	var e := piece("E")
	var w := card_px(perch(0).origin, perch(0).basis.get_scale().x)
	var first := px(perch(0).origin)
	var last := px(perch(old.size() - 1).origin)
	var a := first - Vector2(w * 1.05, 0)
	var b := last + Vector2(w * 0.78, 0)
	var pit := Arena.GRAVE + Vector3.UP * 0.10
	var here := a.lerp(b, minf(e[2], 1.0))
	var deep := depth(perch(0).origin) - 0.45
	var size := w * e[3]
	if e[2] > 1.0:
		var k := e[2] - 1.0
		var over := px(pit) + Vector2(0, -200.0 * e[1])
		here = b.lerp(over, k) - Vector2(0, 110.0 * sin(PI * k))
		deep = lerpf(deep, depth(pit) - 0.4, k)
		size *= lerpf(1.0, 0.62, k)
	smear(a, b, here.x if e[2] <= 1.0 else INF, w)
	for i in old.size():
		var c := old[i]
		if _gone.has(c):
			continue
		rise(i)
		wipe(i, c, here, deep, w, e[5])
	dust(a, b, pit)
	if e[3] > 0.02:
		box(here, deep, size, e[5] + (8.0 if e[2] <= 1.0 else 90.0 * smoothstep(1.0, 1.9, e[2])), smoothstep(1.2, 2.0, e[2]))
	if once("passa", 0.28):
		fx.sfx("card-play", 0.7, -6.0)
		fx.sfx("card-flip", 0.6, -6.0)
	for k in 2:
		var when: float = [0.97, 1.11][k]
		if once("bate%d" % k, when):
			fx.sfx("card-play", 0.75 + 0.1 * k, -4.0)
			rig.shake(0.02, 0.08)
			motes(pit, 7 - 2 * k, 130.0, Vector3.UP, 7.0)
		spikes(pit, 120.0 - 25.0 * k, t - when, 11, 40 + k, 7.0)
	for i in old.size():
		if once("deita%d" % i, 0.99 + 0.05 * i):
			old[i].param("cut_a", Vector4.ZERO)
			settle(old[i], 0.0)


## O que já ficou para trás do apagador some da carta.
func wipe(i: int, c: Card, here: Vector2, deep: float, w: float, _tilt: float) -> void:
	if t < 0.24:
		return
	var local := c.global_transform.affine_inverse() * spot(here, depth(c.global_position))
	var turn := c.global_transform.basis.orthonormalized().inverse() * rig.goal.basis.x
	var n := Vector2(turn.x, turn.y).normalized()
	c.param("cut_a", Vector4(n.x, n.y, Vector2(local.x, local.y).dot(n) - 0.10, 1.0))
	if once("mancha%d" % i, 0.33 + 0.20 * (i + 0.5) / old.size()):
		motes(spot(px(c.global_position), deep), 5, w * 0.7, -rig.goal.basis.y, ABOVE - 1.0)
	if px(c.global_position).x + w * 0.66 < here.x:
		_gone[c] = true
		c.visible = false


## A mancha no lugar das cartas: passadas largas de giz quase apagado, que somem.
func smear(a: Vector2, b: Vector2, reach: float, w: float) -> void:
	var left := 1.0 - ramp(0.55, 1.05)
	if t < 0.28 or left <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var deep := depth(perch(0).origin) + 0.05
	for k in 9:
		var y := (k / 8.0 - 0.5) * w * 1.42 + rng.randf_range(-8.0, 8.0)
		var x0 := a.x + w * rng.randf_range(0.42, 0.62)
		var x1 := minf(b.x - w * rng.randf_range(0.42, 0.62), reach)
		if x1 - x0 < 20.0:
			continue
		var line := PackedVector3Array()
		for j in 13:
			var u := j / 12.0
			line.append(spot(Vector2(lerpf(x0, x1, u), a.y + y + 7.0 * sin(u * 5.0 + k)), deep))
		ribbon(line, w * 0.115, ink(0.1, 0.34 * left), ABOVE - 6.0, false, true, 0.62 * left + 0.05)


## O pó cai da mancha e corre até o monte.
func dust(a: Vector2, b: Vector2, pit: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var deep := depth(perch(0).origin)
	for j in 40:
		var x := rng.randf()
		var born := 0.32 + 0.24 * x + rng.randf() * 0.05
		var life := 0.46 + rng.randf() * 0.12
		var side_ := rng.randf_range(-1.0, 1.0)
		var u := (t - born) / life
		if u <= 0.0 or u >= 1.0:
			continue
		var from := a.lerp(b, lerpf(0.12, 0.88, x)) + Vector2(0, side_ * 150.0)
		var to := px(pit) + Vector2(rng.randf_range(-60, 60), rng.randf_range(-40, 40))
		var bow_ := Vector2(rng.randf_range(-40, 60), 130.0 + 90.0 * rng.randf())
		var go := func(v: float) -> Vector3:
			var e := v * v * (3.0 - 2.0 * v)
			return spot(from.lerp(to, e) + bow_ * 4.0 * v * (1.0 - v), 1.0 / lerpf(1.0 / deep, 1.0 / depth(pit), e))
		blade(go.call(u), go.call(maxf(u - 0.10, 0.0)), rng.randf_range(4.0, 9.0) * (1.0 - 0.4 * u), ink(rng.randf_range(0.1, 0.7), minf(1.0, (1.0 - u) * 4.0)), ABOVE - 5.5)


## O apagador em perspectiva: madeira para quem vê, feltro contra a carta. "lie" de 0 (em pé diante de quem joga) a 1 (deitado sobre o monte).
func box(at: Vector2, deep: float, w: float, tilt: float, lie: float) -> void:
	var u := wide(w, deep)
	var look := rig.goal.basis.orthonormalized()
	var up_ := look * Basis(Vector3.BACK, deg_to_rad(-tilt)) * Basis(Vector3.UP, deg_to_rad(-30.0)) * Basis(Vector3.RIGHT, deg_to_rad(-14.0))
	var flat := Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, deg_to_rad(-tilt))
	var b := Basis(up_.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), lie))
	var o := spot(at, deep)
	var half := Vector3(WIDE, LONG, FAT) * 0.5
	var corner := func(x: float, y: float, z: float) -> Vector3:
		return o + b * (Vector3(x, y, z) * half) * u
	var eye := rig.goal.origin
	# a madeira é o terço de trás (z de 0.1 a 1), o feltro o resto; de cada parte só as faces que se veem
	for part: Array in [[-1.0, 0.05, 0.94, true], [0.05, 1.0, 1.0, false]]:
		var lo: float = part[0]
		var hi: float = part[1]
		var s: float = part[2]
		for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.BACK], [Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
				[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
			var spin := func(p: Vector3) -> Vector3:
				return corner.call(p.x * s, p.y * s, lerpf(lo, hi, p.z * 0.5 + 0.5))
			var mid: Vector3 = spin.call(f[0])
			if (b * (f[0] as Vector3)).dot(eye - mid) <= 0.0:
				continue
			var face := PackedVector3Array()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				face.append(spin.call(f[0] + f[1] * q.x + f[2] * q.y))
			fill(face, hollow(1.0), ABOVE)
			var rng := RandomNumberGenerator.new()
			rng.seed = 4
			if part[3]:  # o feltro: riscos curtos e juntos
				for k in 15:
					var x := lerpf(-0.94, 0.94, (k + 0.5) / 15.0)
					ribbon(PackedVector3Array([spin.call(f[0] + f[1] * x + f[2] * -0.85), spin.call(f[0] + f[1] * (x + 0.05) + f[2] * 0.85)]), 5.0, ink(0.75, 0.75), ABOVE)
			else:
				var fill_ := 0.55 if f[0] == Vector3.BACK else 0.25
				for k in 7 if f[0] == Vector3.BACK else 3:  # os veios da madeira
					var y := lerpf(-0.8, 0.8, (k + 0.5) / (7.0 if f[0] == Vector3.BACK else 3.0)) + rng.randf_range(-0.05, 0.05)
					var line := PackedVector3Array()
					for j in 9:
						var v := j / 8.0
						line.append(spin.call(f[0] + (f[2] if f[0] == Vector3.BACK else f[1]) * lerpf(-0.9, 0.9, v) + (f[1] if f[0] == Vector3.BACK else f[2]) * (y + 0.06 * sin(v * 6.0 + k))))
					ribbon(line, 4.0, ink(0.0, fill_), ABOVE)
			ribbon(face, 9.0, ink(0.15 if part[3] else 0.35), ABOVE, true)
