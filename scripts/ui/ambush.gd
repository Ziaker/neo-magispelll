class_name Ambush
extends Swap
## Troca Predatória, Emboscada: o Q mergulha no Cemitério com a numeral, e quatro garras correm por baixo da mesa até a
## presa. A mesa se abre, as garras se fecham sobre ela e a puxam para o buraco; a numeral salta dele, de costas, e o tapa ao cair.


func plan() -> String:
	return "emboscada"


func act() -> void:
	dive()
	var p := piece("P")
	gash(pit(), Vector3(1, 0, -0.10).normalized(), 1.50, 0.50, p[3], 9, 6.0, p[4], clampf(maxf(1.0 - ramp(0.46, 0.75), 1.0 - absf(t - 2.08) / 0.2), 0.0, 1.0), ramp(0.34, 0.42))
	hunt()
	var h := piece("H")
	var hot := maxf(1.0 - absf(t - 1.44) / 0.22, 1.0 - absf(t - 2.02) / 0.24)
	gash(den(), Vector3.RIGHT, 1.95, 0.92, h[3], 4, 5.0 if t < 2.46 else 0.9, h[4], clampf(hot, 0.0, 1.0), ramp(1.10, 1.22))
	grab()
	erupt()
	spit()
	finish_spell(2.34)
	drop(2.44)
	slam(2.46)


## O Q salta sobre o Cemitério e entra de ponta. A numeral vai junto.
func dive() -> void:
	var q := piece("Q")
	var over := Transform3D(rig.goal.basis.orthonormalized().scaled_local(Vector3.ONE * 1.05), pit() + Vector3.UP * 1.25)
	if t < 0.46:
		spell.param("glow", 0.6)
		if t < 0.30:
			leap(spell, _home_spell, over, q[2], 150.0 * sin(PI * clampf(q[2], 0.0, 1.0)), q[5])
		else:
			spell.param("sunk", 1.0)
			spell.global_transform = over.translated(Vector3.DOWN * 2.3 * q[1])
			streaks(over.origin + Vector3.UP * 0.7, spell.global_position + Vector3.UP * 0.5, 60.0, 5, 11.0, ramp(0.34, 0.40), 3)
	elif not _done.has("deita"):
		spell.visible = false
		spell.param("sunk", 0.0)
	if once("mergulha", 0.38):
		fx.sfx("card-shatter", 0.8, -5.0)
		fx.sfx("besta-k", 0.9, -9.0)
		rig.shake(0.04, 0.12)
		motes(pit(), 10, 110.0, Vector3.UP, ABOVE)
	spikes(pit(), 150.0, t - 0.38, 11, 3)
	var d := piece("D")
	if t < 0.66:
		fresh.visible = d[1] < 0.98
		fresh.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(d[5])) * _grave_at.basis * Basis.from_scale(Vector3(1.0 - 0.75 * d[1], 1.0 - 0.92 * d[1], 1.0)), _grave_at.origin.lerp(pit(), d[1]))
		fresh.param("glow", 0.8 * d[1])
	if once("monte", 0.70):
		game.settle_grave()


func road(u: float) -> Vector3:
	var a := Vector3(pit().x, 0.03, pit().z)
	var b := Vector3(den().x, 0.03, den().z)
	var way := (b - a).normalized()
	return a.lerp(b, u) + Vector3.UP.cross(way) * 0.34 * sin(TAU * u) * (1.0 - 0.4 * u)


## Quatro pontas de garra cortam a mesa por baixo; as cartas por onde elas passam saltam.
func hunt() -> void:
	var f := piece("F")
	if t < 0.62 or t > 1.75:
		return
	if once("corre", 0.62):
		fx.sfx("card-shatter", 0.6, -8.0)
	if once("rosna", 0.84):
		fx.sfx("besta-k", 0.6, -12.0)
	var head := clampf(f[2], 0.0, 1.0)
	for i in 4:
		var k := i - 1.5
		var mine := clampf(head - 0.05 * absf(k), 0.0, 1.0)
		var line := func(u: float) -> Vector3:
			var n := (road(minf(u + 0.02, 1.0)) - road(maxf(u - 0.02, 0.0))).normalized()
			return road(u) + Vector3.UP.cross(n) * k * 0.23
		cut(line, clampf(ramp(0.86, 1.32), 0.0, 0.98), mine, 24.0 - 3.0 * absf(k), 6.2, 1.0 - ramp(1.20, 1.65), 1.0 - ramp(0.95, 1.20))
		if f[4] > 0.05:
			var foot: Vector3 = line.call(mine)
			var ahead := px(line.call(minf(mine + 0.04, 1.0))) - px(line.call(maxf(mine - 0.04, 0.0)))
			var high := lerpf(150.0, card_px(foot, 1.0), 0.4) * f[4] * (1.0 - 0.12 * absf(k))
			var lean := ahead.normalized() * high * 0.45
			talon(px(foot) - ahead.normalized() * high * 0.12, px(foot) + Vector2(0, -high) + lean, high * 0.22 * signf(lean.x), high * 0.42, depth(foot) - 0.05, 6.4, 0.3)
	for lane: Array in game.field:
		for c: Card in lane:
			if c != null and c != fresh and c.is_in_group("field") and f[4] > 0.5 and Vector2(c.global_position.x - road(head).x, c.global_position.z - road(head).z).length() < 0.85 and not _done.has(c):
				_done[c] = true
				c.hop(0.20, 0.26, 0.0, 0.30)


## As garras saem do buraco em volta da presa, se fecham sobre ela e descem com ela.
func grab() -> void:
	if t < 1.76:
		var fear := ramp(1.08, 1.34) * (1.0 - ramp(1.62, 1.66))
		var g := piece("G")
		var rng := dice(11)
		var sway := Vector3(sin(t * 71.0), 0, cos(t * 59.0)) * 0.022 * fear
		prey.param("sunk", 1.0 if g[1] > 0.0 else 0.0)
		prey.param("bend", 0.22 * g[3] + 0.25 * g[1])
		prey.param("glow", 0.5 * fear)
		var tip_over := Basis(Vector3.RIGHT, deg_to_rad(24.0) * g[1])
		prey.global_transform = Transform3D(tip_over * _slot_at.basis * Basis(Vector3.BACK, 0.05 * fear * sin(t * 63.0)) * Basis.from_scale(Vector3(1.0 - 0.42 * g[1], 1.0 - 0.42 * g[1], 1.0)), _slot_at.origin + sway + Vector3.UP * (0.10 * fear - 1.1 * g[1]))
		if g[4] > 0.03:
			var c := px(den())
			var w := card_px(den(), 1.0)
			w = lerpf(255.0, w, 0.35)      # as garras vêm para perto de quem vê: maiores que a carta
			for i in 8:
				var near := i < 4
				var k := (i % 4) - 1.5
				var y := 0.52 if near else -0.50
				var root := c + Vector2(k * w * 0.32, card_px(den(), y * 0.98))
				var up := root + Vector2(k * w * 0.20, -w * (1.75 if near else 1.25) * (1.0 - 0.10 * absf(k)))
				var shut := c + Vector2(k * w * 0.24, w * (-0.34 + 0.10 * absf(k) if near else -0.12))
				var tip := root.lerp(up, g[4]).lerp(shut, g[3])
				if not near:
					tip = tip.lerp(root, 0.85 * g[3])
				var down := Vector2(0, w * 0.10 * g[1])
				root = root.lerp(c, 0.55 * g[1]) + down
				tip = tip.lerp(c, 0.8 * g[1]) + down * 2.0
				var bow := w * (1.0 - 0.6 * g[1]) * (0.20 if absf(k) > 1.0 else 0.11) * (1.0 if near else 0.55) * signf(k)
				talon(root, tip, -bow, w * 0.34 * (1.0 - 0.45 * g[1]), depth(den()) - (0.3 if near else 0.05), 8.0 if near else 6.0, 0.4)
	elif t < 2.03:
		prey.visible = false
	if once("abre", 1.36):
		fx.sfx("card-shatter", 0.7, -3.0)
		fx.sfx("besta-k", 1.0, -6.0)
		rig.shake(0.05, 0.16)
		fx.ring(den() + Vector3.UP * 0.03, 1.5, Kit.hot(side, 0.25), 0.36, true, 0.35, 0.95, {"width": 0.06})
		motes(den(), 12, 150.0, Vector3.UP, 9.0)
	if once("fecha", 1.62):
		fx.sfx("card-shatter", 1.2, -5.0)
		rig.shake(0.035, 0.10)
	spikes(den(), 220.0, t - 1.37, 13, 6, 6.0)


## A numeral salta do buraco, de costas, e cai tapando ele.
func erupt() -> void:
	if t < 1.97 or _done.has("bate"):
		return
	var c := piece("C")
	if once("salta", 1.97):
		hide_fresh()
		fresh.visible = true
		fresh.front = 8.5
		fresh.tween_param("flash", 0.9, 0.0, 0.18)
		fx.sfx("card-flip", 0.75, -2.0)
		fx.sfx("card-shatter", 0.9, -5.0)
		rig.shake(0.05, 0.14)
		motes(den(), 14, 170.0, Vector3.UP, ABOVE)
	var w := card_px(den(), 1.0)
	var top := stage(px(den()).lerp(Vector2(540, 800), 0.45) + Vector2(0, -w * 1.1), lerpf(330.0, w * 1.9, 0.3))
	var low := Transform3D(rig.goal.basis.orthonormalized().scaled_local(Vector3.ONE * 0.95), den() + Vector3.DOWN * 0.75)
	var before := fresh.global_position
	fresh.param("sunk", 1.0 if t < 2.08 else 0.0)
	fresh.param("glow", 0.6 * (1.0 - c[2]))
	if c[2] <= 0.0:
		leap(fresh, low, top, c[1], 0.0, c[5], 1.0, 180.0)
		fresh.front = 8.5 if t < 2.08 else ABOVE - 1.5
		if t > 1.99:
			streaks(low.origin, fresh.global_position, w * 0.45, 7, 14.0, 1.0 - ramp(2.08, 2.22), 21, ABOVE - 3.0)
	else:
		leap(fresh, top, game.slot_xf(owner_side, slot, false, true), c[2], 0.0, 0.0, 1.0, 180.0)
		streaks(before.lerp(top.origin, 0.6), fresh.global_position, w * 0.45, 6, 12.0, c[2], 22, ABOVE - 3.0)
	spikes(den(), 190.0, t - 1.98, 13, 8)


## E o Cemitério cospe a presa.
func spit() -> void:
	if t < 2.03 or _done.has("cai"):
		return
	var o := piece("O")
	if once("cospe", 2.03):
		prey.visible = true
		prey.param("bend", 0.0)
		prey.param("glow", 0.0)
		prey.revealed = true
		fx.sfx("card-shatter", 1.1, -8.0)
	prey.front = 8.0
	prey.param("sunk", 1.0 if o[2] < 0.06 else 0.0)
	var low := Transform3D(pile().basis * Basis.from_scale(Vector3.ONE * 0.6), pit())
	var top := stage(px(pit()) + Vector2(-30, -330), 215.0)
	if o[2] < 0.5:
		leap(prey, low, top, 1.0 - pow(1.0 - 2.0 * o[2], 2), 0.0, o[5])
	else:
		leap(prey, top, pile(), pow(2.0 * o[2] - 1.0, 2), 0.0, o[5] - 360.0 if o[5] > 180.0 else o[5])
