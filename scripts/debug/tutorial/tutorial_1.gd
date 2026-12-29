extends "res://scripts/debug/tutorial/aula.gd"
## Tutorial 1, Mao na mao: a pessoa joga o primeiro turno e o giz aponta cada jogada.

func prepare() -> void:
	rig_hands([9, 2, 6, 5, 2, 4, 3, 4], [8, 2, 10, 4, 7, 3, 5, 6], [10, 3, 6])
	_hand()


func lesson() -> void:
	await until(func() -> bool: return game.phase == game.Phase.DRAW)
	await settled()
	await read("Estas são as suas cartas.")
	demo.mark("compra")
	await step("Jogue fora as fracas:\ntoque nos dois 2.", func() -> bool: return game.marked.size() == 2, {
		"press": func(p: Vector2) -> bool: return hand_at(p) != null and hand_at(p).value() == 2 and not hand_at(p) in game.marked,
		"hint": func() -> void:
			for c: Card in game.hand:
				if c.value() == 2 and not c in game.marked:
					ring(card_px(c), 74.0)})
	await step("Agora toque em Descartar.", func() -> bool: return game.marked.is_empty(), {
		"plates": [game.b_toss], "hint": func() -> void: frame(game.b_toss)})
	say("O baralho repõe a sua mão.")
	await demo.wait(0.5)
	await settled()
	await read("O baralho repõe a sua mão.")
	demo.mark("repos")
	say("A Besta troca as dela.")
	await foe_tosses([2])
	await demo.wait(0.8)
	game.engine.apply({"type": "ready", "player": 1, "value": true})
	await step("Gostou da mão?\nToque em Pronto.", func() -> bool: return game.phase == game.Phase.STRATEGY, {
		"plates": [game.b_ready], "hint": func() -> void: frame(game.b_ready)})
	demo.mark("estrategia")
	await _place("Arraste o 10\naté um espaço da mesa.", 10, false)
	await read("Ele fica virado:\na Besta não vê.")
	say("Ela também esconde as dela.")
	await foe_puts(8, 0)
	await demo.wait(0.9)
	await _place("Agora o 9.", 9, false)
	await foe_puts(10, 1)
	await demo.wait(0.3)
	await _place("E o 6.", 6, false)
	await foe_puts(7, 2)
	await demo.wait(0.3)
	await _place("Deite o 5 em cima do 6.\nOs dois somam 11!", 5, true)
	demo.mark("reforco")
	await read("É um reforço.\nSó vale um por turno.")
	say("A Besta também pôs o dela.")
	await foe_puts(4, 1, true)
	await demo.wait(1.0)
	game.foe_ready()
	await step("Mesa pronta.\nToque em Pronto.", func() -> bool: return game.phase != game.Phase.STRATEGY, {
		"plates": [game.b_ready], "hint": func() -> void: frame(game.b_ready)})
	game.script_ranks["picks"] = [0, 1, 2]
	await _fight("Quem luta?\nToque em uma carta sua.")
	demo.mark("luta1")
	await until(func() -> bool: return game.points[0] == 1)
	say("O maior valor ganha o ponto.")
	await _fight("Escolha outra.")
	await until(func() -> bool: return game.points[1] == 1)
	say("Desta vez ela somou mais.")
	await _fight("Só sobrou uma.\nToque em Lutar.")
	await until(func() -> bool: return game.lives[1] == 2)
	say("Dois pontos tiram 1 vida!")
	demo.mark("vida")
	await until(func() -> bool: return game.phase == game.Phase.DRAW)
	await settled()
	await read("Tire as 3 vidas dela\ne você vence.")
	demo.mark("fim")
	await demo.wait(0.6)


func _place(text: String, v: int, sideways: bool) -> void:
	var fits := func(s: int) -> bool:
		if s < 0:
			return false
		var there: Card = game.field[0][s]
		return there != null and there.value() == 6 and game.extra[0][s] == null if sideways else there == null
	var count: int = game.hand.size()
	await step(text, func() -> bool: return game.hand.size() < count, {
		"press": func(p: Vector2) -> bool:
			var c := hand_at(p)
			return c.value() == v if c != null else game.selected != null and fits.call(slot_at(p)),
		"drop": func(_c: Card, s: int) -> bool: return fits.call(s),
		"hint": func() -> void:
			var c := mine(v)
			if c == null or c == game.dragging:
				return
			for s in [1, 0, 2]:
				if fits.call(s):
					if game.selected == c:
						ring(slot_px(0, s))
					else:
						arrow(card_px(c), slot_px(0, s))
					return})
	await settled()


func _fight(text: String) -> void:
	await until(func() -> bool: return game.phase == game.Phase.PICK)
	await demo.wait(1.0)
	await step(text, func() -> bool: return game.phase != game.Phase.PICK, {
		"plates": [game.b_ready],
		"press": func(p: Vector2) -> bool: return not game._waiting() and slot_at(p) >= 0 and game.field[0][slot_at(p)] != null,
		"hint": func() -> void:
			if game._waiting():
				frame(game.b_ready)
				return
			for s in 3:
				if game.field[0][s] != null:
					ring(slot_px(0, s), 78.0)})


# ---------------------------------------------------------------- o dedo do roteiro

func _until_line(part: String) -> void:
	await until(func() -> bool: return line.contains(part) and (not plates.is_empty() or may_press.is_valid()) and idle > 0.0)
	await demo.wait(1.6)


func _hand() -> void:
	if demo.args.has("bagunca"):
		return
	await _until_line("dois 2")
	await tap(card_px(mine(9)))                      # toque errado: nada acontece, o giz volta
	if wrong != 1 or not game.marked.is_empty():
		push_error("o toque errado passou")
	await demo.wait(1.0)
	await tap(card_px(mine(2)))
	await demo.wait(0.4)
	await tap(card_px(mine(2)))
	await _until_line("Descartar")
	await push(game.b_toss)
	await _until_line("Gostou")
	await push(game.b_ready)
	await _until_line("Arraste o 10")
	await pull(card_px(mine(10)), Vector2(540, 420))   # solta fora da mesa: volta para a mao
	await demo.wait(1.0)
	if mine(10) == null:
		push_error("a carta solta fora saiu da mao")
	await bring(10, 1)
	await _until_line("Agora o 9")
	await tap(card_px(mine(9)))                      # tambem vale tocar na carta e depois no espaco
	await demo.wait(0.7)
	await tap(slot_px(0, 0))
	await _until_line("E o 6")
	await bring(6, 2)
	await _until_line("Deite")
	await bring(5, 0)                                 # em cima da carta errada: volta
	await demo.wait(0.8)
	if mine(5) == null:
		push_error("o reforco entrou na carta errada")
	await bring(5, 2)
	await _until_line("Mesa pronta")
	await push(game.b_ready)
	await _until_line("Quem luta")
	await tap(slot_px(0, 1))
	await _until_line("Escolha outra")
	await tap(slot_px(0, 0))
	await _until_line("Só sobrou")
	await push(game.b_ready)
