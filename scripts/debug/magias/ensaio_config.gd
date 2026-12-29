extends Node
## demo=config titulo=1..3 rival=1..3   a tela de opcoes principal, com o dedo: titulo -> cada assunto -> Estilos de efeito -> titulo ->
## partida. "titulo" e o sorteado e "rival" quem se enfrenta. curto=1 so abre, troca de idioma e para;
## sorteio=1 parte de um oponente aleatorio ja escolhido.

var demo: Demo
var game: Node3D
var title: Title
var it: Settings


func run(d: Demo) -> void:
	demo = d
	game = d.game
	demo.finger.visible = false
	while title == null or title.t < Title.READY + 0.6:
		await get_tree().process_frame
		for s: Title in game.find_children("*", "Title", false, false):
			title = s
	it = title.settings
	var drawn: int = game.foe
	game.lots = demo.args.has("sorteio")
	demo.mark("titulo")
	await touch(it.gear.position + it.gear.size * 0.5)
	check(it.open, "a engrenagem nao abriu as opcoes")
	await demo.wait(1.2)
	demo.mark("aberta")
	await pick("language", 1, 1.3)
	demo.mark("ingles")
	if demo.args.has("curto"):
		await demo.wait(0.5)
		return done()
	await go(1, "som")
	await drag_volume()
	await pick("vibration")
	await go(2, "efeitos")
	await pick("shake")
	await pick("shake", 0, 0.9)
	await pick("particles")
	await go(3, "desempenho")
	await pick("quality", 0)
	await pick("quality", 2)
	await go(4, "partida")
	await pick("reactions", 1)
	await pick("font", 2, 1.1)
	demo.mark("fonte")
	await pick("font", 0)
	await touch(it.line("gear").spot())
	check(it.dressing != null, "os estilos nao abriram")
	await demo.wait(2.2)
	demo.mark("estilos")
	check(game.foe == title.rival(), "os estilos nao mostram o oponente de verdade")
	check(it.dressing.foes.is_empty() == game.lots and (Kit.NAMES[1] == "?") == game.lots, "o oponente aleatorio apareceu nos estilos")
	check(it.dressing.go.text == "Voltar", "o botao dos estilos nao volta")
	it.dressing.wear(2)
	await demo.wait(1.8)
	await touch(it.dressing.go.get_global_transform() * (it.dressing.go.size * 0.5))
	while it.dressing != null:
		await get_tree().process_frame
	await demo.wait(0.8)
	demo.mark("volta_estilos")
	check(it.open and it.visible and game.foe == drawn and game.gear[game.me][0] == 2, "a volta dos estilos perdeu algo")
	await go(5, "tutorial")
	await touch(it.line("aula1").spot())
	check(it.flashes.get("aula1", 0.0) > 0.0, "a aula nao respondeu")
	await demo.wait(0.6)
	await touch(it.back.get_global_transform() * (it.back.size * 0.5))
	while it.seen > 0.0:
		await get_tree().process_frame
	await demo.wait(0.6)
	demo.mark("volta")
	check(title.cards[0]._mats[0].get_shader_parameter("cell") == Vector2((Title.FACES + 2) % Kit.ATLAS_COLS, (Title.FACES + 2) / Kit.ATLAS_COLS), "o titulo nao ficou em ingles")
	check(game.rig.here.is_equal_approx(game.rig.goal), "a camera nao voltou")
	await touch(title.card_px(1))
	while game.find_children("*", "Gear", false, false).is_empty():
		await get_tree().process_frame
	await demo.wait(1.2)
	demo.mark("roda")
	var wheel: Gear = game.find_children("*", "Gear", false, false)[0]
	check(wheel.go.text == "Jogar", "a Roda do comeco mudou de botao")
	await touch(wheel.go.get_global_transform() * (wheel.go.size * 0.5))
	demo.finger.visible = false
	await demo._until_strategy()
	await demo.wait(0.6)
	demo.mark("partida_en")
	check(game.engine.config.reactions == 1, "as reacoes nao valeram na primeira partida")
	check(Kit.NAMES[1] != "?", "o sorteio nao aconteceu")
	check(game.lots or game.foe == int(demo.args.get("rival", 1)), "o oponente da partida mudou")
	await demo.wait(0.8)
	done()


func done() -> void:
	print("CONFERE")
	get_tree().quit()


func check(good: bool, what: String) -> void:
	if not good:
		push_error(what)


func touch(at: Vector2) -> void:
	await demo._glide(at, 0.42)
	demo._mouse(at, true)
	await demo.wait(0.09)
	demo._mouse(at, false)
	await demo.wait(0.12)


func pick(key: String, i := 0, rest := 0.7) -> void:
	var before: Variant = it.value(key)
	await touch(it.line(key).spot(i))
	check(it.value(key) != before, "o toque em %s nao mudou nada" % key)
	await demo.wait(rest)


func go(s: int, name: String) -> void:
	await touch(it.tab_px(s))
	check(it.section == s, "o assunto %d nao abriu" % s)
	await demo.wait(0.55)
	demo.mark(name)
	await demo.wait(0.5)


func drag_volume() -> void:
	var g: Gauge = it.line("volume").gauge
	var from := g.get_global_transform() * g._knob()
	await demo._glide(from, 0.35)
	demo._mouse(from, true)
	var to := from - Vector2(g.size.x * 0.42, 0)
	for i in 30:
		demo.finger.position = from.lerp(to, smoothstep(0.0, 1.0, i / 29.0))
		var e := InputEventMouseMotion.new()
		e.position = get_viewport().get_final_transform() * demo.finger.position
		e.global_position = e.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		await get_tree().process_frame
	demo._mouse(to, false)
	check(it.value("volume") < 0.75, "a regua do volume nao andou")
	await demo.wait(0.4)
