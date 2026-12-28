extends "res://scripts/debug/tiros/tiro.gd"
## Tiro de Cobertura, ideia 2, Cartucho: a carta escolhida se enrola como o cartucho de papel de um mosquete e o J vira a bala
## dentro dela. O tiro sai do tubo, quica uma vez na mesa e abre a vaga; o papel se desenrola e cai no Cemitério.

var _tube := MeshInstance3D.new()
var _line: Array
var _fired_from: Transform3D


func play(main: Node3D, magic: Card, chosen: Card) -> void:
	_tube.mesh = Swarm._sheet()
	_tube.top_level = true
	_tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tube)
	_tube.visible = false
	await start(main, magic, chosen, "cartucho")


## Onde o cartucho espera o tiro: no meio, do lado de quem usa.
func _stand() -> Transform3D:
	var at := Vector2(540, 1180) if side == 0 else Vector2(540, 960)
	var q := rig.goal.basis.get_rotation_quaternion()
	return Transform3D(Basis(q).scaled_local(Vector3.ONE * wide(250.0 if side == 0 else 190.0, 3.0)), spot(at, 3.0))


func _aim() -> float:
	var way := px(_line[1]) - px(_stand().origin)
	return -atan2(way.x, -way.y)


func step() -> void:
	var bounce := table(-0.35, -0.15) if side == 0 else table(2.3, 0.75)
	if t < 1.31:
		_line = [_stand().origin, bounce, park().origin]
		var tip := px(_stand().origin) + (px(bounce) - px(_stand().origin)).normalized() * (190.0 if side == 0 else 145.0)
		_line[0] = spot(tip, 3.0)  # a ponta do tubo
	var c := piece("C")
	var stand := _stand()
	# O J encolhe até virar bala, por cima do tubo, e cai dentro dele.
	var j := piece("J")
	if t < 0.94:
		var over := stand.origin + rig.goal.basis.y * wide(230.0, 3.0)
		var at := home_spell.origin.lerp(over, smoothstep(0.0, 0.56, t)).lerp(stand.origin, j[2]) + rig.goal.basis.y * j[1] * 0.2
		spell.global_transform = Transform3D(home_spell.basis * Basis.from_scale(Vector3.ONE * maxf(j[3], 0.05)), at)
		spell.param("glow", smoothstep(0.0, 0.4, t))
		spell.param("burn", smoothstep(0.36, 0.56, t))
		spell.visible = t < 0.56
		if t > 0.40:
			disc(at, 13.0 * smoothstep(0.40, 0.52, t), 98.0)
	if once("carrega", 0.92):
		fx.sfx("card-flip", 1.7, -4.0)
	if once("deita", 1.02):
		lay(spell)
	if once("sobe", 0.04):
		fx.sfx("card-flip", 1.0, -8.0)
	if once("enrola", 0.42):
		fx.sfx("card-flip", 0.7, -5.0)
	if t < 1.35:
		_carry(c, stand)
	elif not _done.has("cai"):
		if once("solta", 1.35):
			_fired_from = _tube.global_transform
		toss(_fired_from, clampf(c[2] - 1.0, 0.0, 1.0), c[1] * 0.9, c[5])
		_tube.global_transform = prey.global_transform
	_paint_tube()
	drop(2.10)
	if _done.has("cai"):
		_tube.visible = false
	if once("um", 1.30):
		bang(_line[0], _line[1])
	ping("p1", 1.42, _line[1], 1.2)
	ping("p2", 1.54, _line[2], 1.2)
	shot("B1", _line)
	stamp(1.98)
	if side == 1 and once("dois", 1.98):
		fx.burst(muzzle(Vector3.ZERO), wide(110.0, depth(muzzle(Vector3.ZERO))), Kit.hot(side, 0.8), 0.13, false, 9.0, ABOVE)
	ticket(parked(), piece("V")[4], piece("N")[3])



func _carry(c: PackedFloat32Array, stand: Transform3D) -> void:
	var u := clampf(c[2], -0.1, 1.0)
	var xf := home_prey.interpolate_with(stand, u)
	var point := _aim() * smoothstep(0.98, 1.20, t)
	var way := Vector2(sin(-_aim()), cos(_aim()))
	xf.basis = Basis(rig.goal.basis.z.normalized(), deg_to_rad(c[5]) + point) * xf.basis
	xf.origin += (rig.goal.basis.x * way.x + rig.goal.basis.y * way.y) * c[1] * 0.35
	prey.global_transform = xf
	_tube.global_transform = xf


## Enquanto enrola ou desenrola, quem se vê é a folha que dobra.
func _paint_tube() -> void:
	var roll: float = piece("R")[3]
	if t >= 0.30 and once("vira", 0.30):
		prey.conceal(false)
		_tube.material_override = ShaderMaterial.new()
		_tube.material_override.shader = preload("res://shaders/cartucho.gdshader")
		for p: Array in [["atlas", Kit.ATLAS], ["cell", prey._face], ["ink", Kit.ACCENT[side]], ["paper", Kit.VOID], ["front", 98.5]]:
			_tube.material_override.set_shader_parameter(p[0], p[1])
	var on := roll > 0.004 and not _done.has("cai")
	_tube.visible = on
	if not _done.has("cai"):
		prey.visible = not on
	if on:
		_tube.material_override.set_shader_parameter("roll", roll)
		_tube.material_override.set_shader_parameter("glow", smoothstep(0.90, 0.95, t) * (1.0 - smoothstep(0.98, 1.15, t)) * 0.8 + smoothstep(1.28, 1.31, t) * (1.0 - smoothstep(1.33, 1.5, t)))
