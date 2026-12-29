extends "res://scripts/debug/ajuda/tela.gd"
## Regras 1, Cartas na mesa: cada assunto e uma carta deitada numa mesa que corre. A tocada levanta, vira e traz a explicacao no
## verso. A busca tira da mesa as que nao servem e junta as outras.

const COLS := 3
const CELL := Vector2i(330, 440)
const LEAF := Vector2i(1000, 1240)
const LEAN := 0.20                ## quanto a mesa se inclina
const ROW := 350.0                ## de uma fileira a outra
const TOP := 360.0

var quads: Array[MeshInstance3D] = []
var spots: Array[Vector2] = []    ## coluna e fileira de cada uma, a caminho da nova
var there: Array[float] = []      ## 1 = na mesa, 0 = fora
var shown: Array[int] = []
var which := -1
var lift := 0.0
var leaf: Control                 ## o verso escrito
var verso: MeshInstance3D
var _held := -1                   ## a que ainda esta voltando para a mesa


func build() -> void:
	search(Rect2(40, 200, vs.x - 80, 124))
	var n: int = Textos.RULES.size()
	var sheet := SubViewport.new()
	sheet.size = Vector2i(CELL.x * 5, CELL.y * ceili(n / 5.0))
	sheet.disable_3d = true
	sheet.transparent_bg = true
	sheet.msaa_2d = Viewport.MSAA_4X
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	var ink := Control.new()
	ink.size = sheet.size
	ink.draw.connect(_faces.bind(ink))
	sheet.add_child(ink)
	var rows := ceilf(n / 5.0)
	for i in n:
		var m := Kit.flat(Color.WHITE)
		m.albedo_texture = sheet.get_texture()
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.uv1_scale = Vector3(1.0 / 5.0, 1.0 / rows, 1)
		m.uv1_offset = Vector3((i % 5) / 5.0, floorf(i / 5.0) / rows, 0)
		var q := MeshInstance3D.new()
		q.mesh = QuadMesh.new()
		q.mesh.size = Vector2(CELL) / CELL.x
		q.material_override = m
		q.visible = false
		add_child(q)
		quads.append(q)
		spots.append(Vector2(i % COLS, floorf(i / float(COLS))))
		there.append(1.0)
		shown.append(i)
	var v := SubViewport.new()
	v.size = LEAF
	v.disable_3d = true
	v.msaa_2d = Viewport.MSAA_2X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS      # senao o verso surge em branco por um quadro
	add_child(v)
	leaf = Control.new()
	leaf.size = LEAF
	leaf.draw.connect(_leaf)
	v.add_child(leaf)
	verso = MeshInstance3D.new()
	verso.mesh = QuadMesh.new()
	verso.mesh.size = Vector2(1, float(LEAF.y) / LEAF.x)
	var paper := Kit.flat(Color.WHITE)
	paper.albedo_texture = v.get_texture()
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.no_depth_test = true
	paper.render_priority = 20
	verso.material_override = paper
	verso.visible = false
	add_child(verso)


func _faces(c: Control) -> void:
	for i in Textos.RULES.size():
		var at := Vector2(CELL * Vector2i(i % 5, i / 5))
		var rng := rough(i)
		Desenho.frame(c, Rect2(at + Vector2(12, 12), Vector2(CELL) - Vector2(24, 24)), Kit.CREAM, 6.0, rng, true, 3.0)
		var name: String = Textos.RULES[i].name
		Desenho.sketch(c, name, at + Vector2(CELL.x * 0.5, 165), 285.0, Kit.CREAM, 0)
		var fs := 62
		var words := PackedStringArray([name])
		if Kit.FONT.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x > CELL.x - 50.0:     # nome comprido vai em duas linhas
			var cut := name.rfind(" ")
			words = PackedStringArray([name.left(cut), name.substr(cut + 1)])
			fs = 56
		for w in words:
			fs = mini(fs, floori(fs * (CELL.x - 50.0) / maxf(Kit.FONT.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 1.0)))
		for k in words.size():
			Desenho.word(c, at + Vector2(CELL.x * 0.5, 350.0 + (k - (words.size() - 1) * 0.5) * 60.0), words[k], fs, Kit.CREAM)


func _leaf() -> void:
	leaf.draw_rect(Rect2(Vector2.ZERO, LEAF), Kit.VOID)
	var i := which if which >= 0 else _held      # a que volta para a mesa continua escrita
	if i < 0:
		return
	var r: Dictionary = Textos.RULES[i]
	Desenho.frame(leaf, Rect2(12, 12, LEAF.x - 24, LEAF.y - 24), Kit.CREAM, 7.0, rough(i), false, 3.0)
	Desenho.word(leaf, Vector2(LEAF.x * 0.5, 115), r.name, 108, Kit.TONES[2][1])
	Desenho.sketch(leaf, r.name, Vector2(LEAF.x * 0.5, 305), 330.0, Kit.CREAM, tick)
	var fs := 58
	var wide := LEAF.x - 130.0
	while fs > 44 and Desenho.phrases(leaf, r.say, Vector2.ZERO, wide, fs, Color(0, 0, 0, 0)) > LEAF.y - 480.0 - 50.0:
		fs -= 2
	var h := Desenho.phrases(leaf, r.say, Vector2.ZERO, wide, fs, Color(0, 0, 0, 0))
	Desenho.phrases(leaf, r.say, Vector2(65, 470.0 + maxf(0.0, (LEAF.y - 520.0 - h) * 0.4)), wide, fs, Kit.CREAM)


func looked(what: String) -> void:
	shown = Textos.find(what)
	if which >= 0:
		which = -1
		back.text = "Voltar"


func last() -> float:
	return 0.0 if which >= 0 else maxf(0.0, (ceilf(shown.size() / float(COLS)) - 3.0) * ROW)


## Um ponto do tampo (coluna e fileira) no espaco da camera.
func _lying(spot: Vector2) -> Transform3D:
	var depth := 3.3
	var unit := Rig.HALF * depth / 540.0
	var flat := Basis(Vector3.RIGHT, -LEAN)
	var from := rig.at(Vector2(540, 530.0 + (1920.0 - vs.y) * 0.5), depth)
	var p := Vector3((spot.x - 1.0) * 277.0, -(spot.y * ROW - scroll), 0) * unit
	return Transform3D(flat.scaled(Vector3.ONE * 258.0 * unit), from + flat * p)


func live(delta: float) -> void:
	lift = move_toward(lift, 1.0 if which >= 0 and open else 0.0, delta / 0.50)
	var e := smoothstep(0.0, 1.0, lift)
	for i in quads.size():
		var k := shown.find(i)
		there[i] = move_toward(there[i], 1.0 if k >= 0 else 0.0, delta / 0.25)
		if k >= 0:
			var goal := Vector2(k % COLS, floorf(k / float(COLS)))
			spots[i] = goal if there[i] < 0.1 else spots[i].lerp(goal, 1.0 - exp(-11.0 * delta))
		var t := _lying(spots[i])
		var enter := smoothstep(0.0, 1.0, clampf(seen * 1.7 - spots[i].y * 0.12, 0.0, 1.0))
		t.origin.y -= (1.0 - enter) * 1.6
		var s := rig.px_from(Transform3D(), t.origin).y - (1920.0 - vs.y) * 0.5
		var a := there[i] * smoothstep(TOP + 20.0, TOP + 130.0, s) * lerpf(1.0, 0.25, smoothstep(vs.y - 430.0, vs.y - 190.0, s))
		var mine := i == which or i == _held
		if mine:
			_held = i if lift > 0.0 or which >= 0 else -1
			var front := _reading()
			t = t.interpolate_with(front, e)
			a = maxf(a, e)
			quads[i].visible = e < 0.5 and a > 0.01
			verso.visible = e >= 0.5
			verso.global_transform = rig.here * Transform3D(t.basis * Basis(Vector3.UP, PI), t.origin)
			(quads[i].material_override as StandardMaterial3D).no_depth_test = lift > 0.0
			(quads[i].material_override as StandardMaterial3D).render_priority = 15 if lift > 0.0 else 0
		else:
			quads[i].visible = a > 0.01 and seen > 0.0
			a *= 1.0 - 0.85 * e
		quads[i].global_transform = rig.here * t
		(quads[i].material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, a)
	if lift <= 0.0:
		_held = -1
		verso.visible = false
	leaf.queue_redraw()


## De frente para voce, de costas (a face virada para la) e grande.
func _reading() -> Transform3D:
	var depth := 2.6
	var unit := Rig.HALF * depth / 540.0
	return Transform3D(Basis(Vector3.UP, PI - 0.001).scaled(Vector3.ONE * 1000.0 * unit), rig.at(Vector2(540, 1010.0 + (1920.0 - vs.y) * 0.5), depth))


func tapped(at: Vector2) -> void:
	if which >= 0:
		_close()
		return
	if at.y < TOP or at.y > vs.y - 220.0:
		return
	var best := -1
	var near := INF
	for i in shown:
		var box := _on_screen(i)
		var far := box.get_center().distance_to(at)
		if box.has_point(at) and there[i] > 0.5 and far < near:
			near = far
			best = i
	if best >= 0:
		which = best
		speed = 0.0
		back.text = "Outras regras"
		game.fx.sfx("card-flip", 0.95)


func _close() -> void:
	which = -1
	back.text = "Voltar"
	game.fx.sfx("card-flip", 1.05)


## Com uma carta aberta, o botao de baixo devolve so ela.
func leave() -> void:
	if which >= 0:
		_close()
	else:
		super()


func _on_screen(i: int) -> Rect2:
	var t := _lying(spots[i])
	var out := Rect2(rig.px_from(Transform3D(), t.origin), Vector2.ZERO)
	for x: float in [-0.5, 0.5]:
		for y: float in [-0.667, 0.667]:
			out = out.expand(rig.px_from(Transform3D(), t * Vector3(x, y, 0)))
	out.position.y -= (1920.0 - vs.y) * 0.5
	return out


func paint() -> void:
	var ink := Color(Kit.CREAM, smoothstep(0.3, 1.0, seen))
	Desenho.word(page, Vector2(vs.x * 0.5, 110), "Regras", 110, ink)
	paint_search(ink)
	if shown.is_empty():
		Desenho.word(page, Vector2(vs.x * 0.5, 700), "Nada com essa palavra", 60, Color(ink, ink.a * 0.8))


func _pick(name: String) -> void:
	for i in shown:
		if Textos.RULES[i].name == name:
			await touch(_on_screen(i).get_center())
			if which != i:
				push_error("a carta tocada nao levantou: " + name)
			await demo.wait(1.9)
			return
	push_error("sem a carta " + name)


func story() -> void:
	await _pick("Turno")
	demo.mark("lendo")
	await touch(back.position + back.size * 0.5)
	await demo.wait(0.8)
	if not open or which >= 0:
		push_error("o botao de baixo devia devolver so a carta")
	for i in 2:
		await swipe(Vector2(540, 1450), Vector2(540, 850))
		await demo.wait(0.7)
	demo.mark("correu")
	await write("as")
	await demo.wait(0.9)
	demo.mark("busca")
	await _pick("Ás")
	demo.mark("achou")
	await touch(back.position + back.size * 0.5)
	await demo.wait(0.7)
	await touch(clear.position + clear.size * 0.5)
	await demo.wait(0.4)
	await write("xyz")
	await demo.wait(0.7)
	demo.mark("nada")
	await touch(clear.position + clear.size * 0.5)
	await demo.wait(0.9)
	if shown.size() != Textos.RULES.size():
		push_error("limpar a busca nao trouxe tudo de volta")
