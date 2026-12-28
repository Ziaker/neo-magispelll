class_name Cleave
extends Rage
## Fúria Selvagem (o Monstro da Besta), Cisão: o Coringa racha a carta ao meio. Garras saem pela fenda e puxam as metades, que
## se arrancam uma da outra. Cada metade cria de novo o lado que perdeu: agora são duas cartas iguais. Elas recuam, batem uma na outra e
## viram uma só, com o "×2" riscado. O movimento vem de magias_besta/fera.py, no Blender.

const RIP := 0.94
const CLAP := 1.64
const SLAM := 2.20

var _half: Array[Card] = []            ## 0 = a da esquerda, 1 = a da direita


func plan() -> String:
	return "cisao"


func act() -> void:
	chop()
	if t < SLAM:
		climb()
		halves()
		fibers()
		hooks()
		merge()
	fall(SLAM)


# ---------------------------------------------------------------- o golpe

func chop() -> void:
	var j := piece("J")
	var q := px(_pet_at.origin)
	if not _done.has("em_casa"):
		if j[0] <= 0.0:
			var before := joker.global_position
			leap(joker, _joker_at, stage(q + Vector2(0, -300.0 + 330.0 * j[1]), 215.0), j[2], 120.0 * sin(PI * clampf(j[2], 0.0, 1.0)), 0.0, 1.0, j[5])  # de perfil, como um machado
			follow(before, joker, clampf(j[2], 0.0, 0.9), 41)
			joker.param("glow", 0.7)
		else:
			go_home(j[0])
	var k := piece("K")
	var deep := depth(_pet_at.origin) - 0.4
	var path := func(u: float) -> Vector3: return spot(q + Vector2(18.0 * sin(u * PI), lerpf(-360.0, 210.0, u)), deep)
	cut(path, k[0], k[2], 62.0)
	if once("racha", 0.22):
		fx.sfx("card-shatter", 0.65, -2.0)
		fx.sfx("besta-k", 1.0, -8.0)
		rig.shake(0.05, 0.14)
		pet.tween_param("flash", 0.8, 0.0, 0.18)
		motes(_pet_at.origin, 12, 150.0, Vector3.UP, ABOVE)
	spikes(_pet_at.origin, 170.0, t - 0.22, 12, 4)


func climb() -> void:
	if t < 0.28 or _done.has("arranca"):
		return
	if once("sobe", 0.28):
		fx.sfx("card-flip", 0.9, -4.0)
	var a := piece("A")
	pet.front = ABOVE - 2.0
	pet.param("glow", 0.35 * ramp(0.4, 0.6))
	leap(pet, _pet_at, facing(stage(MID, WIDE)), a[2], 110.0 * sin(PI * clampf(a[2], 0.0, 1.0)), a[5])
	if t < 0.56:
		slit(seen_xf(), Vector2(0.01, 0.68), Vector2(-0.01, -0.68), 0.012, 34.0, ramp(0.28, 0.34), 1.0 - ramp(0.30, 0.46), ABOVE - 1.0)


# ---------------------------------------------------------------- as metades

## Onde está cada uma: way = -1, a da esquerda; 1, a da direita.
func place(way: float) -> Transform3D:
	var h := piece("H")
	var tug := ramp(0.58, 0.64) * (1.0 - ramp(RIP, RIP + 0.08))
	var shake_ := Vector2(sin(t * 88.0 + way), cos(t * 73.0 + way)) * 5.0 * tug
	return stage(MID + shake_ + Vector2(way * h[2] * WIDE, h[1] * -WIDE), WIDE * h[3], -way * h[5])


func halves() -> void:
	if once("metades", 0.56):
		for i in 2:
			var c := Card.new().setup(pet.rank, 0, pet.side)
			c.param("ink", Kit.hot(pet.side, 0.0))
			game.add_child(c)
			c._face = pet._face
			c.copied = pet.copied
			c._printed = pet._printed
			c.conceal(pet.concealed)
			_bits.append(c)
			_half.append(c)
		pet.visible = false
	if _half.is_empty():
		return
	if t >= CLAP:
		return
	var g := piece("R")[2]
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var c := _half[i]
		c.global_transform = place(way)
		c.front = ABOVE - 2.0 - 0.1 * i
		c.param("glow", 0.35 + 0.3 * ramp(1.30, 1.55))
		var cuts := [Vector4(way, 0.0, -g, 1.0), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
		if g >= 0.55:
			cuts[0] = Vector4.ZERO
		c.param("cuts", cuts)
		if g > 0.0 and g < 0.55:  # o lado novo nasce em riscos, da borda rasgada para fora
			var rng := dice(20 + i)
			for k in 17:
				var y := lerpf(0.68, -0.68, (k + rng.randf_range(-0.3, 0.3)) / 16.0)
				var a := c.global_transform * Vector3(-way * (g - 0.03), y, 0.02)
				var b := c.global_transform * Vector3(-way * minf(g + rng.randf_range(0.08, 0.24), 0.52), y + rng.randf_range(-0.05, 0.05), 0.02)
				blade(a, b, 17.0, ink(rng.randf_range(0.4, 1.0)), ABOVE - 1.4)
	if once("arranca", RIP):
		fx.sfx("card-shatter", 0.5, 0.0)
		fx.sfx("besta-k", 0.8, -3.0)
		rig.shake(0.06, 0.18)
		var mid := stage(MID, WIDE)
		motes(mid.origin, 14, 220.0, rig.goal.basis.y, ABOVE)
		for c in _half:
			c.tween_param("flash", 0.8, 0.0, 0.18)
	spikes(stage(MID, WIDE).origin, 260.0, t - RIP, 14, 8, ABOVE - 2.6)
	for i in 2:
		if once("puxa%d" % i, [0.60, 0.76][i]):
			fx.sfx("card-shatter", 1.1 - 0.2 * i, -6.0)
			rig.shake(0.022 + 0.012 * i, 0.09)
	if once("cresce", 1.08):
		fx.sfx("card-flip", 0.7, -3.0)
	if once("inteiras", 1.36):
		fx.sfx("card-play", 0.8, -4.0)
		for c in _half:
			c.tween_param("flash", 0.9, 0.0, 0.20)
			c.squash(1.12, 1.08, 0.2)
	if t > CLAP - 0.09:
		for way: float in [-1.0, 1.0]:
			streaks(stage(MID + Vector2(way * 330.0, 0), 100).origin, place(way).origin, 170.0, 8, 15.0, 1.0, 44 + int(way), ABOVE - 2.6)


## As fibras que ainda prendem uma metade na outra: esticam, afinam e arrebentam.
func fibers() -> void:
	if t < 0.58 or t > RIP + 0.16:
		return
	var a := place(-1.0)
	var b := place(1.0)
	var gap := (px(b.origin) - px(a.origin)).length()
	var torn := ramp(RIP, RIP + 0.14)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 13:
		var y := lerpf(0.62, -0.62, (i + rng.randf_range(-0.3, 0.3)) / 12.0)
		var p := a * Vector3(-0.02, y, 0.0)
		var q := b * Vector3(0.02, y + rng.randf_range(-0.10, 0.10), 0.0)
		var w := clampf(15.0 - gap * 0.05, 4.0, 13.0) * rng.randf_range(0.6, 1.1)
		if torn <= 0.0:
			var line := PackedVector3Array()
			for k in 7:
				var u := k / 6.0
				line.append(p.lerp(q, u) + rig.goal.basis.y * wide(sin(u * PI * 2.0 + i) * 7.0, depth(p)))
			chalk(line, w, ABOVE - 1.6, false, false, 1.0, 0.4, 0.3)
		else:
			blade(p, p.lerp(q, 0.34 * (1.0 - torn)), w, ink(0.5), ABOVE - 1.6)
			blade(q, q.lerp(p, 0.34 * (1.0 - torn)), w, ink(0.5), ABOVE - 1.6)


## As garras que saem da fenda, três para cada lado, e puxam as metades.
func hooks() -> void:
	var g := piece("G")
	if g[4] <= 0.03:
		return
	for way: float in [-1.0, 1.0]:
		var xf := place(way)
		var w := card_px(xf.origin, xf.basis.get_scale().x)
		var across := (px(xf * Vector3(way, 0, 0)) - px(xf.origin)).normalized()
		for i in 3:
			var y := 0.44 - 0.40 * i - 0.06 * way
			var root := px(xf * Vector3(-0.045 * way, y, 0))
			talon(root, root + (across * w * 0.38 + Vector2(0, w * 0.10)) * g[4] * (1.0 - 0.10 * absf(i - 1.0)), way * w * 0.10, w * 0.17 * clampf(g[4] * 1.5, 0.0, 1.0), depth(xf.origin) - 0.1, ABOVE - 1.0, 0.85)


# ---------------------------------------------------------------- as duas viram uma

func merge() -> void:
	if t < CLAP:
		return
	var m := piece("M")
	var v := piece("V")
	var n := piece("N")
	var shake_ := Vector2(sin(t * 91.0), cos(t * 77.0)) * 9.0 * (1.0 - ramp(CLAP, CLAP + 0.22))
	var xf := stage(MID + shake_, WIDE * m[3], m[5])
	if once("bate palma", CLAP):
		pet.visible = true
		pet.tween_param("flash", 1.0, 0.0, 0.24)
		for c in _half:
			c.param("cuts", [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
		fx.sfx("card-shatter", 0.5, 0.0)
		fx.sfx("card-play", 0.55, 0.0)
		fx.sfx("besta-k", 0.62, -2.0)
		rig.shake(0.065, 0.24)
		fx.burst(xf.origin, wide(360.0, depth(xf.origin)), Kit.hot(side, 0.8), 0.16, false, 15.0, ABOVE - 3.2)
		motes(xf.origin, 14, 240.0, rig.goal.basis.y, ABOVE)
		startle(0.17)
	spikes(xf.origin, 380.0, t - CLAP, 17, 6, ABOVE - 3.1)
	pet.front = ABOVE - 2.0
	pet.param("glow", 0.6 * (1.0 - ramp(2.0, 2.15)))
	var way := 1.0 if not pet.concealed else -1.0
	if v[2] == 0.0:
		pet.global_transform = facing(xf)
	else:
		var before := pet.global_position
		leap(pet, facing(xf), _pet_at, v[2], 70.0 * sin(PI * clampf(v[2], 0.0, 1.0)), v[5] * way)
		if v[2] > 0.05:
			streaks(before.lerp(xf.origin, 0.5), pet.global_position, 120.0, 6, 13.0, v[2], 34, ABOVE - 3.4)
	for i in 2:  # as duas ainda aparecem por trás, e se recolhem na carta
		var side_ := -1.0 if i == 0 else 1.0
		var c := _half[i]
		c.visible = m[2] > 0.02
		c.front = ABOVE - 2.3 - 0.1 * i
		c.param("glow", 0.2)
		c.global_transform = xf * Transform3D(Basis(Vector3.BACK, deg_to_rad(-side_ * 11.0 * m[2])), Vector3(side_ * 0.17 * m[2], -0.02 * m[2], -0.04 - 0.02 * i))
	if n[2] > 0.0:
		var to := mark_at()
		var live := seen_xf()
		var put := ramp(1.92, 2.02)
		two_marks(live * Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.66, 0.47 * mark_size(), put) * n[3]), Vector3(to.x * put, lerpf(-0.10, to.y, put), 0.05)), Vector2.ZERO, n[2])
		if once("risca", 1.70):
			fx.sfx("card-shatter", 1.1, -6.0)
		if once("risca2", 1.79):
			fx.sfx("card-shatter", 0.9, -6.0)
