class_name Uses
extends Node3D
## Quantos dos 3 usos o Coringa ainda tem, em cima da carta: um numero que desce, uma pilha de fichas ou uma vela que
## queima. No seu lado a contagem fica no lugar da figura; no do oponente, ao lado da carta. Uma por Coringa.

enum {NUMBER, CHIPS, CANDLE}
const CHIP := Vector2(0.36, 0.18)  ## raio e altura de uma ficha
const WAX := [0.76, 0.53, 0.30, 0.06]  ## altura da vela com 0, 1, 2 e 3 usos gastos

var card: Card
var kind := NUMBER
var shown := 0                     ## usos ja marcados na tela
var _fx: Fx
var _parts: Array[MeshInstance3D] = []  ## o numero, as fichas ou a vela
var _grown := 0.0                  ## 1 = a contagem no lugar da figura


func setup(joker: Card, effects: Fx, which: int, already := 0) -> Uses:
	card = joker
	kind = which
	shown = already
	_fx = effects
	_build()
	return self


## Uma peca de giz presa a carta: recebe tudo o que a carta recebe.
func _part(shape: Mesh, what: int, more := {}) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = Kit.material("peca", {"kind": what, "ink": card._mats[0].get_shader_parameter("ink"), "paper": Kit.VOID}.merged(more))
	add_child(m)
	card._mats.append(m.material_override)
	return m


func _solid(r: float, h: float, what: int, turn := 0.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.rings = 0
	c.radial_segments = 40
	var m := _part(c, what, {"radius": r, "height": h, "seed": turn})
	m.rotation.x = PI * 0.5  # em pe sobre a carta
	return m


func _digit(n: int) -> MeshInstance3D:
	var t := TextMesh.new()
	t.text = str(n)
	t.font = Kit.FONT
	t.font_size = 96
	t.pixel_size = 0.0125
	t.depth = 0.0
	var m := _part(t, 2, {"seed": n * 3.0})
	var box := t.get_aabb()  # do mesmo tamanho e no meio, seja qual for a fonte
	var fit := 0.98 / box.size.y
	m.scale = Vector3(minf(fit, 0.66 / box.size.x), fit, 1.0)
	m.position = -box.get_center() * m.scale
	m.position.z = 0.0
	m.material_override.set_shader_parameter("edge", 0.60 / fit)
	return m


func _build() -> void:
	if get_parent() == null:
		card.body.add_child(self)
	position.z = 0.026
	match kind:
		NUMBER:
			_parts = [_digit(3 - shown)]
		CHIPS:
			for i in 3 - shown:
				var chip := _solid(CHIP.x, CHIP.y, 0, i * 0.7)
				chip.position = Vector3([0.0, 0.025, -0.015][i], [0.0, -0.015, 0.02][i], CHIP.y * (i + 0.5))
				_parts.append(chip)
		CANDLE:
			var flat := QuadMesh.new()
			flat.size = Vector2(0.6, 0.6)
			var tall := QuadMesh.new()  # com folga: a chama cresce
			tall.size = Vector2(0.6, 0.96)
			_parts = [_solid(0.17, 1.0, 1), _solid(0.33, 0.06, 5), _part(tall, 3), _part(flat, 4, {"life": 1.0})]
			_parts[1].position.z = 0.03
			_wax(WAX[shown])
	_grow(0.0)
	card.param("front", card.front)


func _wax(h: float) -> void:
	_parts[0].mesh.height = h
	_parts[0].material_override.set_shader_parameter("height", h)
	_parts[0].position.z = 0.06 + h * 0.5
	for i in [2, 3]:
		_parts[i].position.z = 0.06 + h + (0.16 if i == 2 else 0.30)
	if shown < 3:
		_parts[2].material_override.set_shader_parameter("life", 1.0)


## 0 = fora da zona, 1 = na zona. No seu lado a peca fica no meio da carta, sem a figura; no do oponente, ao lado da carta.
func _grow(v: float) -> void:
	_grown = v
	var mid := Vector3(0.0, [0.0, -0.16, -0.22][kind], 0.026)
	if card.side != 0:
		mid.x = 0.96
	if kind == NUMBER and card.side == 0:  # na mao ele vai pequeno, no pe da carta
		scale = Vector3.ONE * lerpf(0.25, 1.0, v)
		position = Vector3(0.0, -0.53, 0.026).lerp(mid, v)
	else:
		scale = Vector3.ONE * maxf(v, 0.001)
		position = mid
		visible = v > 0.01
	if card.side == 0:
		card._mats[0].set_shader_parameter("blank", v)


## Um uso a menos: o numero desce, a ficha de cima salta, a vela queima.
func _pay(total: int) -> void:
	var tw := create_tween().set_parallel()
	match kind:
		NUMBER:
			var old := _parts[0]
			var next := _digit(3 - total)
			next.material_override.set_shader_parameter("front", card.front)
			_parts = [next]
			_slide(tw, old, 0.0, -1.25, Tween.TRANS_QUAD, Tween.EASE_IN, 0.20)
			_slide(tw, next, 1.25, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT, 0.34).set_delay(0.12)
			tw.tween_callback(func() -> void: _drop(old)).set_delay(0.24)
			_fx.sfx("card-flip", 1.5, -9.0)
		CHIPS:
			var chip: MeshInstance3D = _parts.pop_back()
			var from := chip.position
			tw.tween_method(func(u: float) -> void:
				chip.position = from + Vector3(0.55 * u, -0.10 * u, 0.95 * u * (1.35 - u))
				chip.rotation = Vector3(PI * 0.5 + TAU * u, 0.0, 0.0)
				chip.material_override.set_shader_parameter("gone", smoothstep(0.55, 1.0, u)), 0.0, 1.0, 0.55)
			tw.tween_callback(func() -> void: _drop(chip)).set_delay(0.56)
			_fx.sfx("card-play", 2.0, -8.0)
		CANDLE:
			tw.tween_method(_wax, WAX[total - 1], WAX[total], 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			var fire := _parts[2].material_override
			var smoke := _parts[3].material_override
			if total == 3:
				tw.tween_method(func(v: float) -> void: fire.set_shader_parameter("life", v), 1.0, 0.0, 0.25).set_delay(0.35)
				tw.tween_method(func(v: float) -> void: smoke.set_shader_parameter("life", v), 0.0, 1.0, 0.9).set_delay(0.55)
			else:  # a chama cresce enquanto a cera vai embora
				tw.tween_method(func(v: float) -> void: fire.set_shader_parameter("life", 1.0 + 0.45 * sin(PI * v)), 0.0, 1.0, 0.55)
			_fx.sfx("card-shatter", 1.6, -14.0)


func _slide(tw: Tween, m: MeshInstance3D, from: float, to: float, trans: int, how: int, time: float) -> MethodTweener:
	m.material_override.set_shader_parameter("slide", from)
	return tw.tween_method(func(v: float) -> void: m.material_override.set_shader_parameter("slide", v), from, to, time).set_trans(trans).set_ease(how)


func _drop(m: MeshInstance3D) -> void:
	card._mats.erase(m.material_override)
	m.queue_free()


## O Coringa chegou a Zona Monstro.
func arrive() -> void:
	if kind == CHIPS:  # uma ficha cai em cima da outra
		for i in _parts.size():
			var home := _parts[i].position
			_parts[i].position.z = 40.0
			var tw := create_tween()
			tw.tween_interval(0.12 + 0.11 * i)
			tw.tween_property(_parts[i], "position:z", home.z, 0.16).from(home.z + 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(_fx.sfx.bind("card-play", 2.0 + 0.15 * i, -12.0))
	settle(true)


## Na zona a contagem cresce; fora dela a figura volta.
func settle(on: bool, time := 0.26) -> void:
	create_tween().tween_method(_grow, _grown, 1.0 if on else 0.0, time if on else 0.14).set_trans(Tween.TRANS_BACK if on else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Marca na tela os usos que as regras ja contaram.
func spend(total: int) -> void:
	if total <= shown:
		return
	shown = total
	await get_tree().create_timer(0.30, false).timeout  # primeiro a peca volta para a carta
	_pay(total)


## O Coringa saiu da Zona Monstro para sempre: a figura so volta quando ele ja esta longe dela.
func leave(after := 0.0) -> void:
	await get_tree().create_timer(after, false).timeout
	settle(false)


## De volta a mao ele recomeca com os usos cheios. Espera a contagem velha sumir da zona.
func refill(total: int, after: float) -> void:
	shown = total
	await get_tree().create_timer(after, false).timeout
	for m in _parts:
		_drop(m)
	_parts.clear()
	_build()
