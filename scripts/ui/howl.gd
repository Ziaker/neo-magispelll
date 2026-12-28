class_name Howl
extends Rage
## Fúria Selvagem (o Monstro da Besta), Rugido: o Coringa dá uma garrada na carta. Ela sobe com o corte aberto, bate duas
## vezes como um coração e cresce; o corte vira uma boca, que ruge "×2". A boca se fecha com uma mordida e a carta bate no slot.
## Oculta, ela continua de costas o tempo todo. O movimento vem de magias_besta/fera.py, no Blender.

const BITE := 1.76
const SLAM := 2.18


func plan() -> String:
	return "rugido"


func act() -> void:
	claw()
	var xf := frame()
	if t < SLAM:
		climb(xf)
		talons(xf)
		mouth(xf)
		pulse(xf)
	shout(xf)
	fall(SLAM)


# ---------------------------------------------------------------- a garrada do Coringa

func claw() -> void:
	var j := piece("J")
	var k := piece("K")
	var q := px(_pet_at.origin)
	var over := stage(q + Vector2(150, -190), 235.0)
	if not _done.has("em_casa"):
		if j[0] <= 0.0:
			var before := joker.global_position
			leap(joker, _joker_at, over, j[2], 90.0 * sin(PI * clampf(j[2], 0.0, 1.0)), -j[5])
			follow(before, joker, clampf(j[2], 0.0, 1.0), 41)
			joker.param("glow", 0.6)
		else:
			go_home(j[0])
	# três unhas saem da borda dele e riscam a carta de lado a lado
	var out := ramp(0.08, 0.15) * (1.0 - ramp(0.26, 0.34))
	if out > 0.03:
		var w := card_px(joker.global_position, joker.global_transform.basis.get_scale().x)
		for i in 4:
			var m := i - 1.5
			var root := px(joker.global_transform * Vector3(-0.30 + 0.05 * absf(m), -0.62 + 0.25 * i, 0))
			talon(root, root + Vector2(-w * 0.72, w * 0.34) * out * (1.0 - 0.10 * absf(m)), w * 0.13, w * 0.20, depth(joker.global_position) - 0.05, ABOVE, 0.4)
	var size := maxf(card_px(_pet_at.origin, 1.0), 170.0)
	rake(q + Vector2(size * 1.25, -size * 0.75), q + Vector2(-size * 1.20, size * 0.60), Vector2(-20, size * 0.25), depth(_pet_at.origin) - 0.4, k[0], k[2], size * 0.27, 36.0)
	if once("garra", 0.17):
		fx.sfx("card-shatter", 0.8, -3.0)
		fx.sfx("besta-k", 1.1, -8.0)
		rig.shake(0.045, 0.14)
		motes(_pet_at.origin, 12, 140.0, Vector3.UP, ABOVE)
		pet.tween_param("flash", 0.8, 0.0, 0.18)
	spikes(_pet_at.origin, 170.0, t - 0.18, 12, 4)


# ---------------------------------------------------------------- a carta

## No palco, com o tamanho e o tremor do momento.
func frame() -> Transform3D:
	var b := piece("B")
	var roaring := ramp(1.24, 1.32) * (1.0 - ramp(1.68, BITE))
	var beat := maxf(1.0 - absf(t - 0.72) / 0.08, 1.0 - absf(t - 0.98) / 0.09)
	var shake_ := Vector2(sin(t * 91.0), cos(t * 77.0)) * (7.0 * roaring + 4.0 * maxf(beat, 0.0))
	return stage(MID + shake_, WIDE * b[3], b[5])


func climb(xf: Transform3D) -> void:
	if t < 0.30:
		return
	if once("sobe", 0.30):
		fx.sfx("card-flip", 0.9, -4.0)
		motes(_pet_at.origin, 7, 100.0, Vector3.UP, ABOVE)
	var a := piece("A")
	var v := piece("V")
	var face := facing(xf)
	pet.front = ABOVE - 2.0
	pet.param("glow", 0.30 * ramp(0.4, 0.6) + 0.45 * ramp(0.9, 1.3) * (1.0 - ramp(1.9, 2.1)))
	pet.param("bend", 0.0)
	if v[2] == 0.0:
		leap(pet, _pet_at, face, a[2], 110.0 * sin(PI * clampf(a[2], 0.0, 1.0)), a[5] * (1.0 if not pet.concealed else -1.0))
		return
	var before := pet.global_position
	leap(pet, face, _pet_at, v[2], 60.0 * sin(PI * clampf(v[2], 0.0, 1.0)), v[5])
	if v[2] > 0.05:
		streaks(before.lerp(xf.origin, 0.5), pet.global_position, 110.0, 6, 13.0, v[2], 34, ABOVE - 3.0)


## Duas batidas: ela incha, o contorno salta e o corte se abre um pouco mais.
func pulse(xf: Transform3D) -> void:
	for i in 2:
		var at: float = [0.68, 0.94][i]
		if once("bate%d" % i, at):
			fx.sfx("card-play", 0.5 - 0.05 * i, -1.0)
			rig.shake(0.018 + 0.012 * i, 0.10)
			pet.tween_param("flash", 0.45 + 0.2 * i, 0.0, 0.16)
		var age := (t - at) / 0.34
		if age > 0.0 and age < 1.0:
			var grown := xf.scaled_local(Vector3.ONE * (1.0 + 0.42 * (1.0 - pow(1.0 - age, 2.0))))
			dashes(grown, 9.0 * (1.0 - age), 1.0, ABOVE - 2.6, 1.0 - 0.5 * age, 0.4)


## As unhas furam a borda por dentro, três de cada lado, e se abrem no rugido.
func talons(xf: Transform3D) -> void:
	var g := piece("G")
	var v := piece("V")
	if g[4] <= 0.03 or v[2] > 0.05:
		return
	var w := card_px(xf.origin, xf.basis.get_scale().x)
	if once("unhas", 0.98):
		fx.sfx("card-shatter", 1.1, -7.0)
		for way: float in [-1.0, 1.0]:
			motes(xf * Vector3(0.5 * way, 0, 0), 5, 120.0, rig.goal.basis.x * way, ABOVE)
	for way: float in [-1.0, 1.0]:
		for i in 3:
			var y := 0.46 - 0.44 * i
			var root := px(xf * Vector3(0.45 * way, y, 0))
			var aim := Vector2(way, -0.34 + 0.40 * i).normalized()
			talon(root, root + aim.rotated(deg_to_rad(xf_roll())) * w * 0.44 * g[4] * (1.0 - 0.10 * absf(i - 1.0)), -way * w * 0.07 * g[4], w * 0.17 * clampf(g[4] * 1.4, 0.0, 1.0), depth(xf.origin) + 0.02, ABOVE - 2.2, 0.35)


func xf_roll() -> float:
	return -piece("B")[5]


# ---------------------------------------------------------------- a boca

## A beirada da boca, nas medidas da carta: de canto a canto, por cima (up = 1) ou por baixo (-1).
func lip(u: float, up: float, open: float) -> Vector2:
	var x := lerpf(-0.60, 0.60, u)
	var arch := pow(maxf(1.0 - pow(absf(x) / 0.60, 2.6), 0.0), 0.75)
	return Vector2(x, up * arch * open * (0.50 if up > 0.0 else 0.46) + 0.05 * sin(x * 5.0) * (1.0 - clampf(open, 0.0, 1.0)) - 0.10 * x * x)


func mouth(xf: Transform3D) -> void:
	var m := piece("M")
	var open := m[4]
	var v := piece("V")
	if t < 0.18:
		return
	var live := seen_xf()
	var born := ramp(0.17, 0.26)
	var hot := maxf(1.0 - ramp(0.24, 0.50), 1.0 - absf(t - BITE - 0.04) / 0.16)
	if t < 0.62 or t > BITE:  # o corte da garrada, e depois a cicatriz da mordida
		slit(live, Vector2(-0.47 * born, 0.03), Vector2(0.47 * born, -0.05), 0.02, 40.0 * (0.8 if t > BITE else 1.0), born, clampf(hot, 0.0, 1.0), ABOVE - 1.0 if t > 0.30 else 7.0)
		if t > BITE:
			teeth(live, 0.0, 1.0)
		return
	var rim := PackedVector3Array()
	var low := PackedVector3Array()
	for i in 25:
		var a := lip(i / 24.0, 1.0, open)
		var b := lip(i / 24.0, -1.0, open)
		rim.append(live * Vector3(a.x, a.y, 0.03))
		low.append(live * Vector3(b.x, b.y, 0.03))
	var top := rim.duplicate()
	var under := low.duplicate()
	low.reverse()
	rim.append_array(low)
	if open > 0.03:
		fill(rim, hollow(1.0), ABOVE - 1.8)
		throat(live, open)
	teeth(live, open, 1.0)
	for line: PackedVector3Array in [top, under]:
		ribbon(line, 20.0, hollow(0.9), ABOVE - 1.7, false, true)
		ribbon(line, 12.0, ink(0.35 + 0.4 * ramp(1.2, 1.3)), ABOVE - 1.7, false, true)
	if open > 0.35:  # a pele repuxada nos cantos
		for way: float in [-1.0, 1.0]:
			for i in 3:
				var a := live * Vector3(way * (0.60 + 0.02 * i), -0.03 + 0.05 * (i - 1), 0.03)
				var b := live * Vector3(way * (0.74 + 0.03 * (1 - absi(i - 1))), -0.02 + 0.13 * (i - 1), 0.03)
				blade(a, b, 9.0, ink(0.4), ABOVE - 1.7)


## O fundo da boca: riscos que correm da garganta para a beirada.
func throat(live: Transform3D, open: float) -> void:
	if open < 0.3:
		return
	var rng := dice(8)
	for i in 14:
		var ang := TAU * (i + rng.randf_range(-0.2, 0.2)) / 14.0
		var way := Vector2(cos(ang) * 0.46, sin(ang) * 0.40 * open)
		var a := live * Vector3(way.x * 0.92, way.y * 0.92, 0.03)
		var b := live * Vector3(way.x * 0.62, way.y * 0.62, 0.03)
		blade(a, b, 5.0, ink(0.0, 0.8), ABOVE - 1.75)


## Dentes que nascem das duas beiradas; os caninos são os maiores. Fechada, eles se cruzam.
func teeth(live: Transform3D, open: float, alpha: float) -> void:
	var grown := ramp(0.70, 1.26)
	if grown <= 0.02:
		return
	var shut := 1.0 - clampf(open, 0.0, 1.0)
	for up: float in [1.0, -1.0]:
		var count := 7 if up > 0.0 else 6
		for i in count:
			var u := (i + 0.5) / count
			var u0 := lerpf(0.09, 0.91, u - 0.40 / count)
			var u1 := lerpf(0.09, 0.91, u + 0.40 / count)
			var a := lip(u0, up, open)
			var b := lip(u1, up, open)
			var fang := 1.0 if (up > 0.0 and (i == 1 or i == 5)) or (up < 0.0 and (i == 1 or i == 4)) else 0.58
			var long := 0.27 * fang * grown * lerpf(1.0, 0.72, shut) * (0.7 + 0.3 * sin(PI * u))
			var tip := (a + b) * 0.5 + Vector2((u - 0.5) * -0.05, -up * long)
			var pts := PackedVector3Array([live * Vector3(a.x, a.y, 0.03), live * Vector3(tip.x, tip.y, 0.03), live * Vector3(b.x, b.y, 0.03)])
			fill(pts, hollow(1.0), ABOVE - 1.6)
			ribbon(pts, 7.0, ink(0.75, alpha), ABOVE - 1.6)
			ribbon(PackedVector3Array([pts[2].lerp(pts[0], 0.30), pts[1].lerp(pts[0], 0.28)]), 3.2, ink(0.3, 0.8 * alpha), ABOVE - 1.6, false, true)


# ---------------------------------------------------------------- o rugido

func shout(xf: Transform3D) -> void:
	if once("ruge", 1.24):
		fx.sfx("besta-k", 0.62, 0.0)
		fx.sfx("card-shatter", 0.5, -4.0)
		rig.shake(0.06, 0.42)
		fx.burst(xf.origin, wide(380.0, depth(xf.origin)), Kit.hot(side, 0.8), 0.18, false, 15.0, ABOVE - 3.0)
		motes(xf.origin, 14, 240.0, rig.goal.basis.y, ABOVE)
		startle(0.17)
	if t < SLAM:
		waves(xf)
		times_two(xf)
	if once("morde", BITE):
		fx.sfx("card-play", 0.7, 0.0)
		fx.sfx("card-shatter", 1.0, -5.0)
		rig.shake(0.05, 0.14)
		pet.tween_param("flash", 0.8, 0.0, 0.18)
		motes(xf.origin, 10, 170.0, rig.goal.basis.y, ABOVE)
	spikes(xf.origin, 300.0, t - BITE, 15, 6, ABOVE - 2.8)


## O som, em ondas partidas que se abrem dos dois lados da boca.
func waves(xf: Transform3D) -> void:
	var w := card_px(xf.origin, xf.basis.get_scale().x)
	var mid := px(xf.origin)
	for i in 4:
		var age := (t - 1.26 - 0.115 * i) / 0.42
		if age <= 0.0 or age >= 1.0:
			continue
		var r := w * lerpf(0.80, 1.42, 1.0 - pow(1.0 - age, 2.0))
		for way: float in [-1.0, 1.0]:
			var line := PackedVector3Array()
			for k in 21:
				var ang := lerpf(-0.72, 0.72, k / 20.0) + (0.0 if way > 0.0 else PI)
				var jag := 1.0 + 0.012 * sin(k * 1.9 + i * 2.0)
				line.append(spot(mid + Vector2.from_angle(ang) * Vector2(r, r * 1.12) * jag, depth(xf.origin) + 0.3))
			chalk(line, 17.0 * (1.0 - age), ABOVE - 3.0, false, true, 1.0 - 0.6 * age, 0.4, 0.3)


## "×2": dois talhos que se cruzam e um 2 riscado. Sai da garganta com o rugido e fica marcado na carta até ela bater.
func times_two(xf: Transform3D) -> void:
	var n := piece("N")
	if n[3] <= 0.03:
		return
	var live := seen_xf()
	var bitten := ramp(BITE - 0.02, BITE + 0.08)
	var to := mark_at()  # não cobre o valor de uma carta à vista
	var size := 0.47 * n[3] * lerpf(1.0, mark_size(), bitten)
	var at := live * Transform3D(Basis(Vector3.BACK, deg_to_rad(n[5])).scaled(Vector3.ONE * size), Vector3(to.x * bitten, lerpf(-0.02, to.y, bitten), 0.05))
	var buzz := dice(5)
	var j := Vector2(buzz.randf_range(-1, 1), buzz.randf_range(-1, 1)) * 0.02 * ramp(1.24, 1.3)
	two_marks(at, j)
