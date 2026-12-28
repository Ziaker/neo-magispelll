extends Node
## PROTOTIPO da tela de fim de partida. Nao esta ligada ao jogo: monta o ultimo golpe, mostra a opcao e toca num botao.
##   demo=fim opcao=1 venceu=1 rival=1 turnos=8 vidas=2 toque=1
## opcao: 1 Mesa Erguida, 2 Cara a Cara, 3 Sete Cartas. venceu: 1 = voce, 0 = o oponente. vidas: as que sobraram a quem venceu.
## toque: 1 Revanche, 2 Escolher Personagens, 3 Voltar ao titulo. direto=1 pula o golpe. still=<arquivo.png> salva a tela pronta e sai.

const OPTIONS := ["mesa_erguida", "cara_a_cara", "sete_cartas"]


func run(demo: Demo) -> void:
	var game := demo.game
	var a: Dictionary = demo.args
	var won: bool = a.get("venceu", "1") == "1"
	var left := int(a.get("vidas", 2))
	var loser := 1 if won else 0
	var which := int(a.get("opcao", 1))
	demo.finger.visible = false
	await demo._until_strategy()
	game.phase = game.Phase.BUSY
	game.turn = int(a.get("turnos", 8))
	game.lives[loser] = 1
	game.lives[1 - loser] = left
	game.points = [1, 1]
	game._status("Combate")
	game._sync()
	for step: Array in [[8 if won else 5, 0, 1], [5 if won else 9, 1, 1], [3, 0, 2], [6, 1, 0]]:
		demo._seat(step[0], step[1], step[2], false)
	var direct: bool = a.has("direto") or a.has("still")
	if not direct:
		await demo.wait(0.5)
		demo.mark("golpe")
		await game._clash(1, 1, [9, 6] if won else [6, 10])
	# A ultima vida sai como no jogo, menos o som de vitoria quando voce perde e a faixa com o nome de quem venceu.
	game._real_loss = true
	game.wound.hit.connect(func(_s: int, _l: bool) -> void:
		game.toast.modulate.a = 0.0
		if not won:
			for p: Node in game.fx.get_children():
				if p is AudioStreamPlayer and p.stream == Fx.SOUNDS["victory"]:
					p.stop(), CONNECT_ONE_SHOT)
	game.enemy.appear(true, 0.12)
	await demo.wait(0.14)
	await game._windup(loser, game._loss(loser, 0))
	await game.wound.play(game._loss(loser, 0), loser, true, game._strike(loser))
	game._face(true)
	game.clear_table()
	await demo.wait(0.55)
	demo.mark("tela")
	var screen: Node3D = load("res://scripts/debug/fim/%s.gd" % OPTIONS[which - 1]).new().setup(game, won, game.turn, left)
	game.add_child(screen)
	screen.start()
	game.enemy.finale(loser)               # o Venceu ou o Perdeu que ele ja tem
	while screen.t < screen.ready_at + 0.2:
		await get_tree().process_frame
	demo.mark("pronta")
	if a.has("still"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a["still"])
		get_tree().quit()
		return
	await demo.wait(1.7)
	var got := []
	screen.chosen.connect(func(i: int) -> void: got.append(i))
	demo.finger.position = screen.button_px(int(a.get("toque", 1)) - 1) + Vector2(60, 330)
	demo.finger.visible = true
	demo.mark("toque")
	demo._click(screen.button_px(int(a.get("toque", 1)) - 1))
	await screen.gone
	if got != [int(a.get("toque", 1)) - 1]:
		push_error("o botao tocado nao foi o escolhido: %s" % [got])
	demo.finger.visible = false
	print("CONFERE")
	await demo.wait(0.35)
	get_tree().quit()
