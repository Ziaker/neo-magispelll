extends Node
## Protótipo da tela de opções de regra. demo=regras opcao=1 (Mesa), 2 (Frase) ou 3 (Tambores)
## modo=foto                  só abre e para, com as regras de regra=compras,descartes,monstro,embaralhar (ex.: regra=3,8,0,0)
## modo=limites               toques por toda parte e em qualquer hora: nenhum valor pode sair do que o motor aceita
## Sem demo=regras opcao=, demo=regras continua sendo o roteiro antigo dos dois turnos.

const SCREENS := [preload("res://scripts/debug/regras/mesa.gd"), preload("res://scripts/debug/regras/frase.gd"), preload("res://scripts/debug/regras/tambores.gd")]
## Regra e valor, na ordem em que o dedo mexe: o menor e o maior de cada uma, e de volta ao padrao.
const STEPS := [[0, 3], [0, 8], [0, 1], [1, 6], [1, 8], [2, 0], [3, 0], [2, 1], [3, 1], [1, 4], [0, 0]]

var demo: Demo
var tela: Node3D


func run(d: Demo) -> void:
	demo = d
	tela = SCREENS[int(d.args["opcao"]) - 1].new().setup(d.game)
	d.game.add_child(tela)
	demo.mark("abre")
	while not tela.ready_to_touch:
		await get_tree().process_frame
	demo.finger.position = Vector2(880, 2050)
	match d.args.get("modo", ""):
		"foto":
			var want: PackedStringArray = d.args.get("regra", "0,4,1,1").split(",")
			for r in 4:
				tela.put(r, int(want[r]))
			await demo.wait(1.2)
		"limites": await limits()
		_: await tour()
	print("CONFERE ", tela.config.to_dict())
	await demo.wait(0.3)
	get_tree().quit()


func tour() -> void:
	await demo.wait(0.7)
	for s: Array in STEPS:
		await go(s[0], s[1])
		demo.mark("r%d_%d" % [s[0], s[1]])
		await demo.wait(0.75)
	if not tela.all_usual():
		push_error("nao voltou ao padrao")
	# E tudo de uma vez, pelo botao.
	for s: Array in [[0, 5], [2, 0]]:
		await go(s[0], s[1])
		await demo.wait(0.4)
	await demo._click(tela._page.position + tela.reset.position + tela.reset.size * 0.5)
	demo.mark("padrao")
	await demo.wait(1.0)
	if not tela.all_usual():
		push_error("o botao nao voltou ao padrao")


## O dedo faz o que a tela pede para chegar ao valor, por toques de verdade.
func go(r: int, v: int) -> void:
	var tries := 0
	while tela.value(r) != v and tries < 4:
		tries += 1
		var way: Array = tela.way(r, v)
		if way[0] == "drag":
			await drag(way[1] + tela._page.position, way[2] + tela._page.position)
		else:
			await demo._click(way[1] + tela._page.position)
		await demo.wait(0.30 if way.has("again") else 0.10)
	if tela.value(r) != v:
		push_error("regra %d nao chegou a %d" % [r, v])


func drag(a: Vector2, b: Vector2) -> void:
	await demo._glide(a, 0.25)
	demo.game.pointer_down = true
	demo._mouse(a, true)
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		t = minf(1.0, t + get_process_delta_time() / 0.7)
		var e := InputEventMouseMotion.new()
		var at := a.lerp(b, smoothstep(0.0, 1.0, t))
		demo.finger.position = at
		e.position = demo.game.get_viewport().get_final_transform() * at
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
	demo._mouse(b, false)
	demo.game.pointer_down = false


func limits() -> void:
	for i in 400:
		var a := Vector2(randf_range(0, 1080), randf_range(0, 1920))
		demo._mouse(a, true)
		await get_tree().process_frame
		for k in 3:
			var e := InputEventMouseMotion.new()
			e.position = demo.game.get_viewport().get_final_transform() * (a + Vector2(randf_range(-400, 400), randf_range(-600, 600)))
			e.button_mask = MOUSE_BUTTON_MASK_LEFT
			Input.parse_input_event(e)
			await get_tree().process_frame
		demo._mouse(a, false)
		await get_tree().process_frame
		if tela.config.validate() != "":
			push_error("valor invalido")
	await demo.wait(0.6)
