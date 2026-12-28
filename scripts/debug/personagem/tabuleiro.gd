extends "escolha.gd"
## Opcao 3, Tabuleiro: os quatro de pe sobre a mesa, cada um no seu canto, todos a vista ao mesmo tempo. As placas Voce e Oponente
## dizem quem esta sendo escolhido; no meio da mesa fica a roda do sorteio.

const SPOTS := [Vector3(-1.85, 0, -2.75), Vector3(1.85, 0, -2.75), Vector3(-1.56, 0, 2.65), Vector3(1.50, 0, 2.65), Vector3(0, 0, 0.35)]
const TALL := [235.0, 235.0, 262.0, 262.0, 150.0]

var figures: Array = []

## Nome com um vazio em volta, para se ler por cima do riscado.
class Nome extends Gear.Word:
	func _draw() -> void:
		var w := Title.HAND.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(Title.HAND, Vector2(-w * 0.5, fs * 0.33), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 26, Kit.VOID)
		draw_string(Title.HAND, Vector2(-w * 0.5, fs * 0.33), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


var names: Array = []
var _mat: ShaderMaterial
var _lit := [0.4, 0.4, 0.4, 0.4, 0.4]
var active := 0
var tabs: Array[Plate] = []
var worn: Array = []
var tags: Array[Plate] = []
var b_go: Plate
var _gone := false


func build() -> void:
	see(0.86, -90.0)
	arena.visible = false
	var mi := MeshInstance3D.new()
	mi.mesh = Shapes.table_top(Arena.HALF, 2, 2, Arena.THICK)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("mesa4.gdshader")
	_mat.set_shader_parameter("tons", PackedColorArray(range(4).map(func(i: int) -> Color: return Kit.TONES[i][0])))
	_mat.set_shader_parameter("giz", Kit.CREAM)
	_mat.set_shader_parameter("paper", Kit.VOID)
	_mat.set_shader_parameter("half_size", Arena.HALF)
	mi.material_override = _mat
	add_child(mi)
	for i in 5:
		var foot := rig.to_px(SPOTS[i])
		figures.append(figure(i, foot - Vector2(0, TALL[i] * 0.5 + 20.0), TALL[i]))
		var n := Nome.new()
		n.text = NOMES[i]
		n.fs = [58, 58, 68, 68, 52][i]
		n.position = foot + Vector2(0, [30, 30, 36, 36, 62][i])
		page.add_child(n)
		names.append(n)
	for i in 2:
		tabs.append(plate("", Rect2(20 + 530 * i, 1490, 510, 190), 40, Kit.CREAM))
		word(["Você", "Oponente"][i], Vector2(275 + 530 * i, 1532), 54, Kit.CREAM)
		worn.append(word("", Vector2(275 + 530 * i, 1618), 84, Kit.CREAM, 460.0))
		tags.append(plate(["Você", "Oponente"][i], Rect2(0, 0, [190, 270][i], 76), 52, Kit.CREAM))
		tags[i].visible = false
	b_go = plate("Jogar", Rect2(20, 1710, 1040, 170), 92, Kit.CREAM)
	_show()


func open() -> void:
	_show()
	for i in 5:
		figures[i].appear(true, 0.45)
		await wait(0.07)
	await wait(0.7)


func _show() -> void:
	for i in 2:
		var who: int = [you, foe][i]
		tabs[i].chosen = i == active
		tabs[i].color = ink_of(who)
		worn[i].text = NOMES[who] if who >= 0 else "Escolha"
		worn[i].ink = ink_of(who).lerp(Kit.VOID, 0.0 if who >= 0 or i == active else 0.5)
		if who >= 0 and not _gone:
			var top: Rect2 = figures[who].span()
			tags[i].color = ink_of(who)
			tags[i].position = Vector2(rig.to_px(SPOTS[who]).x - tags[i].size.x * 0.5, rig.to_px(SPOTS[who]).y + (90.0 if who >= 2 else -TALL[who] - 170.0))
			tags[i].visible = true
		else:
			tags[i].visible = false
	b_go.enabled = you >= 0 and foe >= 0
	for i in 5:
		var mine := i == you or i == foe
		var can := i != SORTEIO if active == 0 else i != you
		var full := you >= 0 and foe >= 0
		var to := 1.0 if mine else 0.15 if full else 0.45 if can else 0.1
		create_tween().tween_method(func(v: float) -> void:
			_lit[i] = v
			_mat.set_shader_parameter("lit", PackedFloat32Array(_lit)), _lit[i], to, 0.25)
		var gloom := 0.0 if mine else 0.72 if full else 0.0 if can else 0.72
		figures[i].shade(gloom)
		names[i].ink = ink_of(i).lerp(Kit.VOID, gloom * 0.55)


func pick(who: int) -> void:
	if (active == 0 and who == SORTEIO) or (active == 1 and who == you):
		return
	if active == 0:
		you = who
		if foe == who:
			foe = -1
		active = 1
	else:
		foe = who
	fx.sfx("card-play", 1.1, -7.0)
	figures[who].act("laugh")
	_show()
	var side := 0 if who == you else 1
	tags[side].pop(0.7)


func touched(at: Vector2) -> void:
	if _gone:
		return
	for i in 2:
		if hit(tabs[i], at):
			active = i
			tabs[i].pop(0.95)
			fx.sfx("card-flip", 1.2, -10.0)
			_show()
			return
	if hit(b_go, at):
		start()
		return
	if at.distance_to(figures[SORTEIO].px) < 120.0:
		pick(SORTEIO)
		return
	for i: int in [2, 3, 0, 1]:
		var area: Rect2 = figures[i].span().grow(34.0)
		area.size.y += 60.0
		if area.has_point(at):
			pick(i)
			return


func start() -> void:
	_gone = true
	b_go.pop()
	fade(b_go, 0.0, 0.25)
	fx.sfx("card-play", 0.9, -5.0)
	for i in 5:
		if i != you and i != foe:
			figures[i].appear(false, 0.3)
			fade(names[i], 0.0, 0.3)
	figures[you].act("laugh")
	figures[foe].act("laugh")


func _body(who: int) -> Vector2:
	return figures[who].px + Vector2(0, 30)


func _through() -> void:
	for i in 4:
		if i > 0:
			await tap(tabs[0].position + tabs[0].size * 0.5)
			await wait(0.35)
		await tap(_body(i))
		await wait(0.9)
		mark("voce_%d" % i)
		await wait(0.7)


func fixo() -> void:
	await _through()
	await tap(_body(1))
	await wait(1.3)
	mark("oponente_1")
	await tap(_body(2))
	await wait(1.3)
	mark("oponente_2")
	await wait(0.4)
	await tap(b_go.position + b_go.size * 0.5)
	await wait(0.6)
	mark("jogar")
	await wait(1.4)


func sorteio() -> void:
	await _through()
	await tap(figures[SORTEIO].px)
	await wait(1.2)
	mark("aleatorio")
	await wait(0.6)
	await tap(b_go.position + b_go.size * 0.5)
	await wait(0.6)
	mark("jogar")
	await wait(1.4)
