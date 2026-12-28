class_name Brawl
extends Swap
## Troca Predatória, Briga: as garras rasgam o Q e acordam a numeral no Cemitério. Ela e a presa se enfrentam no meio da
## tela, numa nuvem de garradas. A que perde é atirada ao Cemitério, riscada; a que vence se vira de costas e bate no slot.

const MID := Vector2(540, 850)
const WIDE := 262.0
const R := 262.0
const RAKES := [1.00, 1.13, 1.27, 1.41, 1.55, 1.68]


func plan() -> String:
	return "briga"


func act() -> void:
	strips()
	var a := px(_home_spell.origin)
	var s1 := piece("S1")
	rake(a + Vector2(260, -330), a + Vector2(-330, 360), Vector2(70, 60), depth(_home_spell.origin), s1[0], s1[2], 86.0, 40.0)
	if once("rasga", 0.12):
		fx.sfx("card-shatter", 0.75, -4.0)
		fx.sfx("besta-k", 1.1, -9.0)
		rig.shake(0.045, 0.14)
		motes(_home_spell.origin, 14, 150.0, -rig.goal.basis.x, ABOVE)
	var s2 := piece("S2")
	var q := px(pit())
	rake(q + Vector2(-200, -170), q + Vector2(170, 190), Vector2(-40, 30), depth(pit()), s2[0], s2[2], 50.0, 26.0)
	if once("acorda", 0.34):
		fx.sfx("card-shatter", 1.0, -6.0)
		rig.shake(0.03, 0.10)
		motes(pit(), 8, 90.0, Vector3.UP, ABOVE)
	spikes(pit(), 150.0, t - 0.35, 11, 3)
	if once("monte", 0.50):
		game.settle_grave()
	meet()
	brawl()
	leave()
	finish_spell(2.06)
	drop(2.20)
	slam(2.32)


func corner(who: int, x: float, roll: float) -> Transform3D:  # -1 = a presa, à esquerda; 1 = a numeral
	return stage(MID + Vector2(who * 215.0 * x, 0), WIDE, -who * roll)


## As duas saltam para o meio, se encaram, recuam e se atiram uma na outra.
func meet() -> void:
	if t >= 0.98:
		return
	var n := piece("N")
	var a := piece("A")
	var x := piece("X")
	if t >= 0.36:
		fresh.front = ABOVE - 0.5
		fresh.param("glow", 0.5)
		var before := fresh.global_position
		leap(fresh, _grave_at, corner(1, x[0], x[5]), n[2], 260.0 * sin(PI * clampf(n[2], 0.0, 1.0)), n[5])
		follow(before, fresh, n[2], 31)
	if t >= 0.40:
		if once("sobe", 0.40):
			fx.sfx("card-flip", 0.9, -4.0)
			motes(den(), 7, 100.0, Vector3.UP, ABOVE)
		prey.front = ABOVE - 0.7
		prey.revealed = true
		var before := prey.global_position
		leap(prey, _slot_at, corner(-1, x[0], x[5]), a[2], 120.0 * sin(PI * clampf(a[2], 0.0, 1.0)), a[5])
		follow(before, prey, a[2], 32)
	if t > 0.90:
		for who: int in [-1, 1]:
			streaks(corner(who, 1.5, 0).origin, corner(who, x[0], 0).origin, 120.0, 7, 15.0, 1.0, 40 + who)


## A nuvem: um novelo de giz com as duas dentro. As cartas aparecem pelas bordas e as garradas saem dela para todos os lados.
func brawl() -> void:
	var w := piece("W")
	if once("choque", 0.97):
		fx.sfx("card-shatter", 0.7, -2.0)
		fx.sfx("besta-k", 1.0, -5.0)
		rig.shake(0.06, 0.18)
		fx.burst(stage(MID, 100).origin, wide(300.0, depth(stage(MID, 100).origin)), Kit.hot(side, 0.8), 0.16, false, 13.0, ABOVE)
	spikes(stage(MID, 100).origin, 330.0, t - 0.97, 15, 7, ABOVE)
	if t < 0.98 or t >= 1.82:
		return
	var beat := int(t * 15.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = beat * 131 + 7
	var deep := depth(stage(MID, 100).origin)
	var r := R * w[3]
	for i in 2:
		var c: Card = [prey, fresh][i]
		var ang := t * 11.0 * (1.0 if i == 0 else 1.0) + PI * i + rng.randf_range(-0.3, 0.3)
		var out := r * (0.62 + 0.22 * sin(t * 17.0 + i * 2.0))
		c.global_transform = stage(MID + Vector2.from_angle(ang) * Vector2(out, out * 0.8), WIDE * 0.92, rad_to_deg(sin(t * 13.0 + i * 1.7)) * 0.9)
		c.front = ABOVE - 2.0 - i * 0.1
		c.param("glow", 0.6)
	var hub := Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9)) + MID
	var rim := PackedVector3Array()
	for i in 24:
		var ang := TAU * (i + rng.randf_range(-0.22, 0.22)) / 24.0
		var bump := rng.randf_range(0.86, 1.14) if i % 2 == 0 else rng.randf_range(0.66, 0.84)
		rim.append(spot(hub + Vector2.from_angle(ang) * Vector2(r, r * 0.84) * bump, deep - 0.05))
	fill(rim, hollow(1.0), ABOVE - 1.0)
	for i in 7:  # o novelo
		var line := PackedVector3Array()
		var from := rng.randf_range(0, TAU)
		var turn := rng.randf_range(2.6, 5.0) * (1.0 if i % 2 == 0 else -1.0)
		var far := rng.randf_range(0.30, 0.80)
		var mid := hub + Vector2.from_angle(rng.randf_range(0, TAU)) * r * 0.14
		for j in 22:
			var u := j / 21.0
			line.append(spot(mid + Vector2.from_angle(from + turn * u) * Vector2(1.0, 0.82) * r * far * lerpf(1.0, 0.62, u), deep - 0.05))
		ribbon(line, rng.randf_range(6.0, 13.0), ink(rng.randf_range(0.0, 0.5)), ABOVE - 0.9, false, true)
	chalk(rim, 11.0, ABOVE - 0.8, true)
	for i in RAKES.size():
		var at: float = RAKES[i]
		var ang := deg_to_rad([-38.0, 215.0, 35.0, 160.0, -75.0, 110.0][i])
		var way := Vector2.from_angle(ang)
		var side_ := way.orthogonal() * (70.0 if i % 2 == 0 else -70.0)
		rake(MID - way * 330.0, MID + way * 420.0, side_, deep - 0.2, ramp(at + 0.07, at + 0.24), ramp(at, at + 0.09), 74.0, 40.0, ABOVE)
		if once("garra%d" % i, at + 0.03):
			fx.sfx("card-shatter", 0.85 + 0.12 * (i % 3), -7.0)
			rig.shake(0.022, 0.07)
			motes(spot(MID + way * r * 0.8, deep), 5, 120.0, rig.goal.basis.x * way.x - rig.goal.basis.y * way.y, ABOVE)


func leave() -> void:
	if t < 1.82:
		return
	var l := piece("L")
	var v := piece("V")
	var mid := stage(MID, WIDE * 1.28)
	if once("acaba", 1.82):
		fx.scratch(prey, Kit.hot(side, 0.5))
		fresh.tween_param("flash", 0.9, 0.0, 0.18)
		fx.sfx("card-shatter", 0.65, -2.0)
		fx.sfx("besta-k", 0.8, -6.0)
		rig.shake(0.06, 0.16)
		fx.burst(mid.origin, wide(320.0, depth(mid.origin)), Kit.hot(side, 0.8), 0.16, false, 13.0, ABOVE - 1.0)
		motes(mid.origin, 14, 220.0, rig.goal.basis.y, ABOVE)
	spikes(mid.origin, 360.0, t - 1.82, 16, 9, ABOVE - 0.8)
	if not _done.has("cai"):
		var before := prey.global_position
		prey.front = ABOVE - 0.4
		prey.param("glow", 0.0)
		leap(prey, stage(MID + Vector2(120, 0), WIDE), pile(), l[2], 210.0 * 4.0 * l[2] * (1.0 - l[2]), l[5])
		follow(before, prey, l[2], 33)
	if _done.has("bate"):
		return
	fresh.front = ABOVE - 0.6
	fresh.param("glow", 0.7 * (1.0 - clampf(v[2], 0.0, 1.0)))
	var before := fresh.global_position
	leap(fresh, mid, game.slot_xf(owner_side, slot, false, true), v[2], 110.0 * sin(PI * clampf(v[2], 0.0, 1.0)), v[5], v[3], 180.0 * ramp(1.98, 2.22))
	if v[2] > 0.05:
		streaks(before.lerp(mid.origin, 0.5), fresh.global_position, 90.0, 6, 12.0, v[2], 34, ABOVE - 3.0)
