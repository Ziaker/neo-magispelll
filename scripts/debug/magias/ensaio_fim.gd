extends "res://scripts/debug/magias/ensaio_revanche.gd"
## A tela de fim no jogo: o golpe final cai no combate, a mesa se ergue e um botao e tocado. demo=fim vence=0 (voce) ou 1 (o oponente):
##   rival=1|2|3   o oponente
##   turnos, vidas, combates=9,5 e golpe   o que o resumo mostra; a partida de verdade teria chegado a eles sozinha
##   toque=1       1 Revanche, 2 Escolher Personagens (Besta contra Mosqueteiro), 3 Voltar ao titulo
##   nu=1          so a tela, sem mostrar o toque nem o que vem depois
##   cheia=1       a mesa com os Coringas, as marcas dos efeitos e o Cemiterio cheio, como em demo=revanche
##   mudo=1        sem o som do fim, para as opcoes entrarem por cima
##   perda=0|1|2   como a vida sai: golpe proprio, Estilhaco ou Coracao; arma=0|1|2 o golpe proprio de quem vence; eu=0..3 voce
##   corte=1       para logo depois da palavra, para ver so a passagem
##   still=x.png   salva a tela pronta e sai


func run(d: Demo) -> void:
	demo = d
	game = d.game
	var win := int(d.args.get("vence", "0"))
	var tap := int(d.args.get("toque", "1")) - 1
	game.loss = int(d.args.get("perda", game.loss))
	if d.args.has("eu"):
		game.me = int(d.args["eu"])
	if d.args.has("arma"):
		game.gear[game.role(win)][2] = int(d.args["arma"])
	var before := _state()
	var fixed := _cards().size()
	if d.args.has("cheia"):
		await _table(win)
	else:
		for side in 2:
			d._seat(8 if side == win else 5, side, 1, false)
		d._seat(3, 0, 2, false)
		d._seat(6, 1, 0, false)
	_history(win)
	game.script_ranks["picks"] = [1, 0, 2]
	if d.args.has("mudo"):
		game.fx.child_entered_tree.connect(func(n: Node) -> void:
			if n is AudioStreamPlayer and n.stream in [Fx.SOUNDS["victory"], Fx.SOUNDS["defeat"]]:
				n.volume_db = -80.0)
	game.wound.hit.connect(func(_s: int, _l: bool) -> void: d.mark("batida"))
	d.mark("golpe")
	await d._to_combat(0)
	while game.phase != game.Phase.PICK:
		await get_tree().process_frame
	game.engine.state.players[win].wins = 1  # falta um ponto para fechar a disputa
	game.points[win] = 1
	game._sync()
	var screen: Ending
	while screen == null:
		if game.phase == game.Phase.PICK and game.picked < 0:
			game.picked = 1
		for n in game.get_children():
			if n is Ending:
				screen = n
		await get_tree().process_frame
	d.mark("tela")
	screen.landed.connect(func() -> void: d.mark("trava"))
	if d.args.has("corte"):
		await screen.landed
		await d.wait(0.7)
		get_tree().quit()
		return
	game.fx.child_entered_tree.connect(func(n: Node) -> void:
		need(not n is AudioStreamPlayer or game.wound.running or n.stream == Fx.SOUNDS["victory" if win == 0 else "defeat"] or not _ended(), "tocou um som na tela de fim"))
	need(screen.won == (win == 0) and screen.facts.turnos == game.turn, "o resumo nao e o desta partida: %s" % screen.facts)
	need(screen.facts.vidas == game.lives[win], "as vidas do resumo nao batem")
	for i in 6:  # toques antes da hora nao valem
		d._mouse(Vector2(540, 1100 + i * 130), true)
		d._mouse(Vector2.ZERO, false)
		await d.wait(0.1)
	while screen.t < Ending.READY + 0.15:
		await get_tree().process_frame
	need(screen.pressed < 0, "um botao respondeu antes da hora")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	need(not game.playing and not game.halt.open and get_tree().quit_on_go_back, "a pausa abriu na tela de fim")
	d.mark("pronta")
	if d.args.has("still"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(d.args["still"])
		get_tree().quit()
		return
	await d.wait(1.6)
	if d.args.has("nu"):
		await d.wait(1.5)
		_end()
		return
	var old := game.engine as MatchEngine
	d.finger.position = _mid(screen, tap) + Vector2(60, 330)
	d.finger.visible = true
	d.mark("toque")
	await d._click(_mid(screen, tap))
	await d.wait(0.2)
	need(screen.pressed == tap, "o botao tocado nao foi o escolhido")
	d.finger.visible = false
	if tap == Ending.CHARACTERS:
		game._chooses = true
		game._dresses = true
		var pick: Node = load("res://scripts/debug/magias/ensaio_escolha.gd").new()
		add_child(pick)
		pick.demo = d
		pick.game = game
		await pick.whole(1, 3, {})
		need(game.find_children("*", "Ending", false, false).is_empty(), "sobrou a tela de fim")
		await _end()
		return
	if tap == Ending.TITLE:
		var title: Title
		while title == null or title.t < Title.READY + 0.3:
			for n in game.get_children():
				if n is Title:
					title = n
			await get_tree().process_frame
		d.mark("titulo")
		need(game.arena._piles[3].get_shader_parameter("ink") == Kit.PRIMARY[1], "a Zona Monstro dele tem a cor de outro no titulo")
		need(game.find_children("*", "Ending", false, false).is_empty(), "sobrou a tela de fim no titulo")
		await d.wait(0.4)
		await d._click(title.card_px(1))
		while game.find_children("*", "Title", false, false).size() > 0:
			await get_tree().process_frame
	while game.engine == old or game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	d.finger.visible = false
	await d.wait(0.8)
	d.mark("segunda")
	need(game.find_children("*", "Gear", false, false).is_empty(), "a tela de efeitos abriu")
	need(_cards().size() == fixed, "a mesa tem %d cartas, e na primeira partida tinha %d" % [_cards().size(), fixed])
	need(_marks().is_empty(), "marcas da partida anterior na mesa: %s" % [_marks()])
	need(game.arena.global_transform.is_equal_approx(Transform3D.IDENTITY) and game.arena._whole.material_override == game.arena._mat, "a mesa nao voltou ao lugar")
	need(game.arena.visible and game.ui.visible and game.panels.all(func(p: Plate) -> bool: return p.modulate.a == 1.0), "a interface nao voltou")
	need(game.stand.global_transform.is_equal_approx(game._stand_xf()) and game.stand.visible, "o oponente nao voltou ao lugar")
	var now := _state()
	for k: String in now:
		need(str(now[k]) == str(before[k]), "%s ficou diferente: era %s e agora e %s" % [k, before[k], now[k]])
	need(game.playing and not get_tree().quit_on_go_back, "a partida nova nao pode ser pausada")
	d.check()
	_end()


## A tela de fim esta aberta; quando a mesa deita, os sons ja sao da partida nova.
func _ended() -> bool:
	return game.get_children().any(func(n: Node) -> bool: return n is Ending and n._closing < 0.0)


func _end() -> void:
	await demo.wait(0.5)
	demo.mark("fim")
	print("CONFERE" if _bad == 0 else "FALHOU %d" % _bad)
	get_tree().quit()


func _mid(screen: Ending, i: int) -> Vector2:
	var c := screen.corners(i)
	return (c[0] + c[1] + c[2] + c[3]) * 0.25


## Uma partida que ja vai longe: turno, vidas e os combates de antes, menos o que vai cair agora.
func _history(win: int) -> void:
	var state: MatchState = game.engine.state
	state.turn = int(demo.args.get("turnos", "8"))
	game.turn = state.turn
	state.players[1 - win].lives = 1
	state.players[win].lives = int(demo.args.get("vidas", "2"))
	for side in 2:
		game.lives[side] = state.players[side].lives
	var won: PackedStringArray = demo.args.get("combates", "9,5" if win == 0 else "5,9").split(",")
	for side in 2:
		for i in int(won[side]) - (1 if side == win else 0):
			game.engine.events.append({"type": "combat_resolved", "turn": 1, "phase": "combat", "slots": [0, 0], "cards": [[], []], "winner": side, "values": [int(demo.args.get("golpe", "17")), 6] if side == 0 else [6, 11]})
	game._sync()
	game._status("Estratégia")
