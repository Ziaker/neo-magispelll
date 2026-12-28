extends "escolha.gd"
## Opcao 1, Frente a frente: voce na ponta de ca e o oponente na de la, os dois grandes. Arrastar ou tocar nas setas troca quem
## esta em cada ponta; ao lado do oponente fica sempre o "?" do sorteio.

const FAR := Vector2(305, 340)
const DRAW := Vector2(905, 350)
const NEAR := Vector2(540, 1520)
const FAR_HIGH := 310.0
const NEAR_HIGH := 345.0

var mine: Array = []             ## os quatro na sua ponta
var his: Array = []              ## os quatro na de la, e o "?"
var last := 1                    ## o ultimo especifico, que espera apagado ao lado do "?"
var n_mine: Gear.Word
var n_his: Gear.Word
var n_draw: Gear.Word
var arrows := {}
var go: Label3D
var go_box: MeshInstance3D
var _gone := false


class Seta extends Control:
	var ink := Kit.CREAM
	var way := 1.0
	var _t := 0.0
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		var b := floorf(_t * 7.0)
		for k in 2:
			var line := PackedVector2Array()
			for p: Vector2 in [Vector2(-22, -46), Vector2(24, 0), Vector2(-22, 46)]:
				line.append(Vector2(p.x * way, p.y) + Vector2(sin(b * 3.1 + p.y + k * 2.0), cos(b * 2.3 + p.y + k * 5.0)) * 2.5)
			draw_polyline(line, ink, 8.0 - 3.0 * k, true)


func build() -> void:
	see(0.94, -95.0)
	arena._mat.set_shader_parameter("slot_half", Vector2(-9, -9))     # a mesa ainda sem cartas
	for i in 4:
		mine.append(figure(i, NEAR, NEAR_HIGH))
		his.append(figure(i, FAR, FAR_HIGH))
	his.append(figure(SORTEIO, DRAW, 250.0))
	n_his = word("", Vector2(315, 600), 84, Kit.CREAM, 400.0)
	n_draw = word("Aleatório", Vector2(905, 600), 64, Kit.CREAM, 330.0)
	n_mine = word("", Vector2(540, 1845), 100, Kit.CREAM, 660.0)
	laid("Oponente", Vector3(0, 0.04, -2.05), 1.0, Kit.CREAM)
	laid("Você", Vector3(0, 0.04, 2.1), 1.35, Kit.CREAM)
	for a: Array in [["his-", Vector2(56, 340), -1], ["his+", Vector2(668, 340), 1], ["mine-", Vector2(90, 1560), -1], ["mine+", Vector2(990, 1560), 1]]:
		var s := Seta.new()
		s.way = a[2]
		s.position = a[1]
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(s)
		arrows[a[0]] = s
	go_box = tray(Vector3(0, 0.02, 0), Vector2(1.6, 0.72), Kit.CREAM, 1.0)
	go = laid("Jogar", Vector3(0, 0.04, 0), 1.2, Kit.CREAM)


func open() -> void:
	you = 0
	foe = 1
	_show()
	mine[0].appear(true, 0.5)
	his[1].appear(true, 0.5)
	his[SORTEIO].appear(true, 0.5)
	his[SORTEIO].dark = 0.6
	await wait(0.9)


func _show() -> void:
	n_mine.text = NOMES[you]
	n_mine.ink = ink_of(you)
	arrows["mine-"].ink = ink_of(you)
	arrows["mine+"].ink = ink_of(you)
	n_his.text = NOMES[last]
	var drawn := foe == SORTEIO
	n_his.ink = ink_of(last).lerp(Kit.VOID, 0.6 if drawn else 0.0)
	n_draw.ink = Kit.CREAM.lerp(Kit.VOID, 0.0 if drawn else 0.45)
	for k in ["his-", "his+"]:
		arrows[k].ink = ink_of(last).lerp(Kit.VOID, 0.6 if drawn else 0.0)
	tint(0, you)
	tint(1, foe)


func turn_mine(way: int) -> void:
	var was := you
	you = posmod(you + way, 4)
	_swap(mine, was, you, NEAR, NEAR_HIGH, way)
	if you == last:      # os dois sao sempre diferentes
		var before := last
		last = posmod(last + way, 4)
		_swap(his, before, last, _seat(), _tall(), way)
		if foe != SORTEIO:
			foe = last
	_show()


func turn_his(way: int) -> void:
	var was := last
	last = posmod(last + way, 4)
	if last == you:
		last = posmod(last + way, 4)
	foe = last
	_rest(false)
	_swap(his, was, last, FAR, FAR_HIGH, way)
	_show()


func draw_lots() -> void:
	if foe == SORTEIO:
		return
	foe = SORTEIO
	fx.sfx("card-flip", 1.1, -8.0)
	_rest(true)
	_show()


func _seat() -> Vector2:
	return FAR + (Vector2(0, 25) if foe == SORTEIO else Vector2.ZERO)


func _tall() -> float:
	return 230.0 if foe == SORTEIO else FAR_HIGH


## Quem foi escolhido fica grande e aceso; o outro espera menor e apagado.
func _rest(drawn: bool) -> void:
	his[SORTEIO].slide(DRAW + (Vector2(0, -50) if drawn else Vector2.ZERO), FAR_HIGH if drawn else 250.0, 0.35)
	his[SORTEIO].shade(0.0 if drawn else 0.6)
	his[last].slide(_seat(), _tall(), 0.35)
	for i in 4:
		his[i].shade(0.75 if drawn else 0.0)


## Um sai de lado, apagado; o outro entra pelo lado oposto.
func _swap(row: Array, was: int, now: int, at: Vector2, tall: float, way: int) -> void:
	fx.sfx("card-flip", 1.2, -8.0)
	row[was].slide(at - Vector2(170.0 * way, 0), tall * 0.8, 0.22)
	row[was].appear(false, 0.20)
	row[now].place(at + Vector2(170.0 * way, 0), tall * 0.8)
	row[now].slide(at, tall, 0.32)
	row[now].appear(true, 0.40)
	row[now].act("laugh")


func touched(at: Vector2) -> void:
	if _gone:
		return
	var play := rig.to_px(Vector3.ZERO)
	if absf(at.x - play.x) < 330.0 and absf(at.y - play.y) < 95.0:
		start()
	elif at.y < play.y - 95.0:
		if at.x > 720.0:
			draw_lots()
		elif foe == SORTEIO and at.x > 140.0 and at.x < 560.0:
			foe = last
			_rest(false)
			_show()
		else:
			turn_his(1 if at.x > 330.0 else -1)
	else:
		turn_mine(1 if at.x > 540.0 else -1)


func swiped(at: Vector2, way: int) -> void:
	if _gone:
		return
	if at.y > rig.to_px(Vector3.ZERO).y:
		turn_mine(-way)
	else:
		turn_his(-way)


func start() -> void:
	_gone = true
	fx.sfx("card-play", 0.9, -5.0)
	go_box.material_override.set_shader_parameter("mark", 0.0)
	go.visible = false
	for a: Control in arrows.values():
		fade(a, 0.0)
	if foe == SORTEIO:
		his[last].appear(false, 0.25)
		fade(n_his, 0.0)
		his[SORTEIO].slide(Vector2(540, 325), 350.0, 0.4)
		create_tween().tween_property(n_draw, "position:x", 540.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		his[SORTEIO].appear(false, 0.25)
		fade(n_draw, 0.0)
		his[foe].slide(Vector2(540, 325), 350.0, 0.4)
		create_tween().tween_property(n_his, "position:x", 540.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		his[foe].act("laugh")
	await wait(0.25)
	go_box.visible = false


func _through() -> void:
	mark("voce_0")
	await wait(1.2)
	for i in 3:
		if i == 1:
			await swipe(Vector2(760, 1600), Vector2(330, 1610))
		else:
			await tap(Vector2(990, 1560))
		await wait(1.0)
		mark("voce_%d" % you)
		await wait(1.0)


func fixo() -> void:
	await _through()
	await tap(Vector2(668, 340))
	await wait(1.5)
	mark("oponente_%d" % foe)
	await tap(Vector2(668, 340))
	await wait(1.7)
	mark("oponente_%d" % foe)
	await tap(rig.to_px(Vector3.ZERO))
	await wait(0.9)
	mark("jogar")
	await wait(1.4)


func sorteio() -> void:
	await _through()
	await tap(Vector2(990, 1560))
	await wait(1.4)
	await tap(DRAW)
	await wait(1.0)
	mark("aleatorio")
	await wait(1.0)
	await tap(rig.to_px(Vector3.ZERO))
	await wait(0.9)
	mark("jogar")
	await wait(1.4)
