extends "res://scripts/debug/tiros/tiro.gd"
## Tiro de Cobertura, ideia 3, Tiro ao prato: a carta escolhida é lançada girando para o alto e o J a acerta no ar. O tiro
## arranca o contorno dela, que cai deitado e vira a vaga; a carta furada cai no Cemitério. O segundo tiro crava o "+1".

var _up: Transform3D
var _from: Vector3
var _from2: Vector3
var _ghost: Transform3D


func play(main: Node3D, magic: Card, chosen: Card) -> void:
	await start(main, magic, chosen, "prato")


## O alto do voo, no meio da mesa, de frente para quem vê.
func _apex() -> Transform3D:
	var q := rig.goal.basis.get_rotation_quaternion()
	return Transform3D(Basis(q).scaled_local(Vector3.ONE * wide(185.0, 4.6)), spot(Vector2(265, 850) if side == 0 else Vector2(730, 930), 4.6))


func step() -> void:
	_up = _apex()
	var c := piece("C")
	var hit := _up.origin
	if side == 0:
		gun("J", hit if t < 1.15 else park().origin)
		fade(1.62)
	else:
		melt(spell, home_spell, 1.0 - 0.5 * smoothstep(0.1, 0.4, t))
		if once("deita", 0.60):
			lay(spell)
	if once("sobe", 0.08):
		fx.sfx("card-flip", 1.2, -5.0)
	if t < 0.70:
		var u := c[2]
		var xf := Transform3D(Basis(home_prey.basis.get_rotation_quaternion().slerp(_up.basis.get_rotation_quaternion(), clampf(u, 0.0, 1.0)))
				* Basis(Vector3.BACK, deg_to_rad(c[5])) * Basis.from_scale(Vector3.ONE * lerpf(home_prey.basis.get_scale().x, _up.basis.get_scale().x, u)),
				home_prey.origin.lerp(_up.origin, u))
		prey.global_transform = xf
		_ghost = xf
		if u > 0.45:
			prey.conceal(false)
	else:
		toss(_up, clampf(c[2] - 1.0, 0.0, 1.0), c[1] * 1.6, c[5], c[3])
	drop(1.30)
	if t < 0.67:
		_from = muzzle(hit)
	if t < 1.39:
		_from2 = muzzle(park().origin)
	if once("um", 0.66 if side == 0 else 0.68):
		bang(_from, hit)
	if once("fura", 0.70):
		_holed = true
		prey.tween_param("flash", 0.9, 0.0, 0.16)
		fx.sfx("card-shatter", 1.4, -8.0)
	if _holed:
		hole(prey.global_transform)
	ping("p1", 0.70, hit, 1.8)
	if once("dois", 1.38):
		bang(_from2, park().origin)
	ping("p2", 1.46, park().origin, 1.4)
	var way := (hit - _from).normalized()
	shot("B1", [_from, hit, hit + way * 1.0])
	shot("B2", [_from2, park().origin])
	if once("pousa", 1.22):
		fx.sfx("card-play", 1.1, -6.0)
	stamp(1.46)
	_draw_ghost()


## O contorno arrancado: sai do lugar da carta, vira de lado no ar e pousa.
func _draw_ghost() -> void:
	var v := piece("V")
	if v[4] <= 0.0:
		return
	if t > 1.23:
		ticket(parked(), 1.0, piece("N")[3])
		return
	var end := park()
	var u := clampf(v[2], -0.05, 1.0)
	var q := _ghost.basis.get_rotation_quaternion().slerp(end.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, u))
	var size := lerpf(_ghost.basis.get_scale().x, end.basis.get_scale().x, u) * v[3]
	ticket(Transform3D(Basis(q).scaled_local(Vector3.ONE * size), _ghost.origin.lerp(end.origin, u) + Vector3.UP * 0.5 * sin(PI * clampf(u, 0.0, 1.0))), 1.0, 0.0, 6.0)
