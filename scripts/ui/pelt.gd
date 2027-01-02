class_name Pelt
extends Swap
## Troca Predatória, Pele: as garras do Q abrem um corte na presa, e a numeral do Cemitério entra por ele. Ela rasga a
## carta por dentro, três vezes, até a presa se abrir em tiras; por baixo está a nova, de costas. As tiras se juntam no Cemitério.

const MID := Vector2(540, 850)
const WIDE := 330.0
const POPS := [1.02, 1.20, 1.36]       ## as garradas de dentro
const OUT := 1.54
const SCORE := [["garrada", 0.12], ["corta", 0.46], ["engole", 0.84], ["dentro0", 1.02], ["dentro1", 1.20], ["dentro2", 1.36], ["solta", OUT], ["bate", 2.18]]


func plan() -> String:
	return "pele"


func score() -> Array:
	return SCORE


func act() -> void:
	strips()
	var a := px(_home_spell.origin)
	var s1 := piece("S1")
	rake(a + Vector2(260, -330), a + Vector2(-330, 360), Vector2(70, 60), depth(_home_spell.origin), s1[0], s1[2], 86.0, 40.0)
	if once("rasga", 0.12):
		rig.shake(0.045, 0.14)
		motes(_home_spell.origin, 14, 150.0, -rig.goal.basis.x, ABOVE)
	hold()
	enter()
	tear()
	molt()
	finish_spell(2.00)
	drop(2.14)
	slam(2.18)


func body() -> Transform3D:
	var b := piece("B")
	var throb := 0.0
	for at: float in [0.84] + POPS:
		throb = maxf(throb, 1.0 - absf(t - at - 0.06) / 0.10)
	var shake_ := Vector2(sin(t * 83.0), cos(t * 71.0)) * 7.0 * throb
	return stage(MID + shake_, WIDE * b[3], b[5])


## A presa é erguida do slot. As garras do Q a alcançam no meio da tela.
func hold() -> void:
	var a := piece("A")
	var k := piece("K")
	var from := px(_home_spell.origin)
	var deep := depth(stage(MID, 100).origin)
	var over := (MID - from).normalized().orthogonal()
	for i in 4:
		var m := i - 1.5
		var path := func(u: float) -> Vector3:
			return spot(from.lerp(MID + Vector2(-150, 170), u) + over * (m * 62.0 + 230.0 * sin(PI * u)), deep - 0.3)
		cut(path, clampf(k[0] - 0.05 * absf(m), 0.0, 1.0), clampf(k[2] - 0.05 * absf(m), 0.0, 1.0), 34.0 - 4.0 * absf(m))
	if t < 0.22 or t >= OUT:
		return
	if once("sobe", 0.22):
		motes(den(), 7, 100.0, Vector3.UP, ABOVE)
		prey.revealed = true
	prey.front = ABOVE - 1.5
	prey.param("glow", 0.35 + 0.4 * ramp(0.9, 1.5))
	prey.param("bend", 0.16 * (piece("B")[3] - 1.0) / 0.2)
	leap(prey, _slot_at, body(), a[2], 100.0 * sin(PI * clampf(a[2], 0.0, 1.0)), a[5])
	if once("abre", 0.46):
		rig.shake(0.045, 0.12)
		motes(prey.global_position, 8, 170.0, rig.goal.basis.y, ABOVE)
	spikes(prey.global_position, 230.0, t - 0.46, 11, 3)


## A numeral salta do Cemitério e entra pelo corte, de perfil.
func enter() -> void:
	if t < 0.44:
		return
	var n := piece("N")
	if t < 0.84:
		if once("salta", 0.44):
			motes(pit(), 7, 90.0, Vector3.UP, ABOVE)
		fresh.front = ABOVE - 0.5
		fresh.param("glow", 0.6)
		var before := fresh.global_position
		leap(fresh, _grave_at, stage(MID, WIDE), n[2], 270.0 * sin(PI * clampf(n[2], 0.0, 1.0)), n[5], n[3], 80.0 * ramp(0.73, 0.82))
		if n[2] < 0.75:
			follow(before, fresh, n[2], 31)
	elif t < OUT:
		fresh.visible = false
		if once("entra", 0.84):
			rig.shake(0.03, 0.10)
			motes(prey.global_position, 6, 140.0, rig.goal.basis.y, ABOVE)
	if t < OUT:
		var gape := ramp(0.44, 0.52) * lerpf(1.0, 1.0 + 0.9 * (1.0 - absf(t - 0.82) / 0.16), 1.0 if absf(t - 0.82) < 0.16 else 0.0)
		slit(prey.global_transform, Vector2(-0.30, -0.42), Vector2(0.26, 0.40), 0.05, 44.0 * gape, ramp(0.44, 0.52), 1.0 - ramp(0.46, 0.60))


## Três garradas de dentro para fora: a cada uma, um corte novo e as pontas das garras aparecem.
func tear() -> void:
	if t < POPS[0] or t >= OUT:
		return
	var marks := [[Vector2(-0.44, 0.10), Vector2(0.02, 0.62), -0.05], [Vector2(-0.06, -0.62), Vector2(0.44, -0.12), 0.05], [Vector2(-0.46, -0.16), Vector2(0.42, 0.62), 0.09]]
	var xf := prey.global_transform
	var deep := depth(xf.origin) - 0.2
	for i in 3:
		var at: float = POPS[i]
		if t < at:
			continue
		var a: Vector2 = marks[i][0]
		var b: Vector2 = marks[i][1]
		slit(xf, a, b, marks[i][2], 40.0, ramp(at, at + 0.07), 1.0 - ramp(at + 0.02, at + 0.12))
		if once("dentro%d" % i, at):
			rig.shake(0.03 + 0.008 * i, 0.10)
			motes(xf * Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0), 6, 150.0, rig.goal.basis.y, ABOVE)
		var poke := ramp(at, at + 0.06) * (1.0 - ramp(at + 0.12, at + 0.19)) if i < 2 else ramp(at, at + 0.07)
		var out := Vector2(b.y - a.y, -(b.x - a.x)).normalized() * (-1.0 if i == 0 else 1.0)
		for j in 3:
			var p := a.lerp(b, 0.28 + 0.22 * j)
			var root := px(xf * Vector3(p.x, p.y, 0))
			talon(root, root + Vector2(out.x, -out.y) * 150.0 * poke * (1.0 - 0.14 * absf(j - 1)), 26.0 * poke, 40.0, deep, ABOVE - 0.5, 0.4)


## A presa se abre em cinco tiras, com o desenho dela, que voam e se juntam no Cemitério. Atrás está a nova.
func molt() -> void:
	if t < OUT:
		if t > 0.24 and _bits.size() < 5:  # uma por quadro, escondida, para as cinco não pesarem juntas na hora
			_bit()
		return
	var e := piece("E")
	var v := piece("V")
	var mid := stage(MID, WIDE)
	var n := Vector2(0.80, 0.60)
	if once("solta", OUT):
		hide_fresh()
		fresh.visible = true
		fresh.tween_param("flash", 0.9, 0.0, 0.20)
		prey.visible = false
		while _bits.size() < 5:
			_bit()
		for i in 5:
			var c := _bits[i]
			c.rank = prey.rank
			c._face = prey._face
			c.copied = prey.copied
			c._printed = prey._printed
			c.conceal(false)
			var lo := (i - 2.5) * 0.27
			c.param("cuts", [Vector4(n.x, n.y, lo, 1.0), Vector4(-n.x, -n.y, -lo - 0.27, 1.0), Vector4.ZERO, Vector4.ZERO])
			c.tween_param("flash", 0.8, 0.0, 0.18)
		rig.shake(0.06, 0.18)
		fx.burst(mid.origin, wide(330.0, depth(mid.origin)), Kit.hot(side, 0.8), 0.16, false, 13.0, ABOVE - 2.5)
		motes(mid.origin, 14, 230.0, rig.goal.basis.y, ABOVE)
	spikes(mid.origin, 380.0, t - OUT, 17, 9, ABOVE - 2.0)
	for way: float in [-1.0, 1.0]:  # as garras saem abrindo, para os dois lados
		rake(MID + Vector2(way * 40.0, 210.0), MID + Vector2(way * 430.0, -330.0), Vector2(way * 90.0, 40.0), depth(mid.origin) - 0.2, ramp(OUT + 0.06, OUT + 0.26), ramp(OUT - 0.02, OUT + 0.10), 78.0, 40.0)
	for i in _bits.size():
		var c := _bits[i]
		c.visible = not _done.has("cai")
		if not c.visible:
			continue
		var k := i - 2.0
		leap(c, mid, pile(), clampf(e[2], 0.0, 1.0), 170.0 * sin(PI * e[2]), 0.0)
		var off := Vector3(n.x, -n.y, 0.0) * k * 0.27
		var push := (Vector3(n.x, -n.y, 0.0) * k * (0.34 if absf(k) < 2.0 else 0.23) + Vector3(n.y, n.x, 0.0) * (0.22 if i % 2 == 0 else -0.22)) * e[3]
		c.global_transform = c.global_transform * Transform3D(Basis(Vector3.BACK, -k * 0.34 * e[3]), off + push) * Transform3D(Basis.IDENTITY, -off)
		c.front = ABOVE - 0.4 - 0.05 * i
	if _done.has("bate"):
		return
	fresh.front = ABOVE - 1.5
	fresh.param("glow", 0.7 * (1.0 - clampf(v[2], 0.0, 1.0)))
	var before := fresh.global_position
	leap(fresh, mid, game.slot_xf(owner_side, slot, false, true), v[2], 90.0 * sin(PI * clampf(v[2], 0.0, 1.0)), v[5], v[3], 180.0)
	if v[2] > 0.05:
		streaks(before.lerp(mid.origin, 0.5), fresh.global_position, 100.0, 6, 13.0, v[2], 34, ABOVE - 3.0)


## Mais uma tira, ainda sem o desenho da presa.
func _bit() -> void:
	var c := Card.new().setup(prey.rank, 0, prey.side)
	c.param("ink", Kit.hot(prey.side, 0.0))
	c.visible = false
	game.add_child(c)
	_bits.append(c)
