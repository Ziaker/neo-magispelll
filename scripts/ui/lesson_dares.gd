class_name LessonDares
extends Lesson
## Desafios: tres problemas curtos, um por parte do turno. Quase nada e explicado: a pessoa tenta, erra e tenta de novo.

const GOALS := ["Junte três cartas\nde 8 ou mais.", "Monte um espaço\nque vença o 10.", "Vença dois combates.\nA Besta escolhe antes."]
const HEADS := ["Compra", "Estratégia", "Combate"]

var which := 0
var curtain := 1.0                ## 1 = so a folha do desafio
var closed := true
var stamp := ""
var stamp_at := 0.0
var tip := ""
var got := 0                      ## quanto do pedido ja foi feito


func prepare() -> void:
	curtain = 1.0
	rig_hands([9, 2, 2, 3, 3, 4, 5, 6], [8, 2, 10, 4, 7, 3, 5, 6], [10, 8, 4, 7])


func lesson() -> void:
	await until(func() -> bool: return game.phase == game.Phase.DRAW)
	await settled()
	for i in 3:
		which = i
		tip = ""
		while true:
			if i > 0 or stamp != "":
				_set_up(i)
			stamp = ""
			got = 0
			game.b_ready.visible = i > 0      # na Compra o desafio acaba sozinho
			closed = true
			await until(func() -> bool: return curtain >= 1.0)
			stage.emit("folha%d" % (i + 1))
			await game.fx.wait(0.4)
			await touched
			closed = false
			game.fx.sfx("card-flip", 0.95)
			await game.fx.wait(0.5)
			var won: bool = await [_buy, _build, _battle][i].call()
			rest()
			stamp = "Conseguiu!" if won else "Quase!"
			stamp_at = now
			stage.emit("certo%d" % (i + 1) if won else "errado%d" % (i + 1))
			game.fx.sfx("card-play" if won else "card-flip", 1.0 if won else 0.6)
			await game.fx.wait(1.5)
			closed = true
			if won:          # a folha que cai ja e a do proximo
				which = i + 1
				tip = ""
			await until(func() -> bool: return curtain >= 1.0)
			await settled()
			if won:
				break
	which = 3
	stage.emit("fim")
	await game.fx.wait(2.4)


func strong() -> int:
	return game.engine.state.players[0].hand.filter(func(c: CardData) -> bool: return c.value() >= 8 and c.is_numeral()).size()


func _buy() -> bool:
	var me: PlayerState = game.engine.state.players[0]
	line = ""
	plates = [game.b_toss]
	may_press = func(p: Vector2) -> bool: return hand_at(p) != null
	hint = func() -> void: pass
	while true:
		await get_tree().process_frame
		if game._flying > 0 or not game._deals.is_empty():
			continue
		if strong() >= 3:
			await game.fx.wait(0.6)
			return true
		if me.discards >= game.engine.config.discard_limit:
			tip = "Dica: guarde as fortes."
			return false
	return false


func _build() -> bool:
	await _foe_opens()               # ela joga antes: o 10 tem de estar na mesa
	plates = [game.b_back, game.b_swap, game.b_ready]
	may_press = func(_p: Vector2) -> bool: return true
	while true:
		await get_tree().process_frame
		if game._flying > 0:
			continue
		var me: PlayerState = game.engine.state.players[0]
		if me.field.any(func(f: FieldSlot) -> bool: return f.combat_value() > 10):
			await game.fx.wait(0.6)
			return true
		if me.ready:
			tip = "Dica: deite uma carta sobre outra. Elas somam."
			return false
	return false


## Ela mostra o 10 no meio da mesa.
func _foe_opens() -> void:
	await foe_puts(10, 1)


func _battle() -> bool:
	game.script_ranks["picks"] = [0, 1, 2]
	var had: Array = game.lives.duplicate()
	game.foe_ready()
	await game.fx.wait(0.2)
	game.b_ready.press()
	plates = [game.b_ready]
	may_press = func(p: Vector2) -> bool: return game.phase == game.Phase.PICK and slot_at(p) >= 0 and game.field[0][slot_at(p)] != null
	await until(func() -> bool: return game.lives != had or game.phase == game.Phase.DRAW)
	var won: bool = game.lives[1] < had[1]
	await until(func() -> bool: return game.phase == game.Phase.DRAW)
	if not won:
		tip = "Dica: use só a força que precisa."
	return won


## Limpa tudo e monta a situacao do desafio, nas regras e na tela.
func _set_up(i: int) -> void:
	var state: MatchState = game.engine.state
	for c: Card in game.hand + game.foe_hand + game.grave:
		c.queue_free()
	game.hand.clear()
	game.foe_hand.clear()
	game.grave.clear()
	game.marked.clear()
	game._close_choice()
	game.selected = null
	for side in 2:
		for s in 3:
			for row: Array in [game.field, game.extra]:
				if row[side][s] != null:
					row[side][s].queue_free()
					row[side][s] = null
		var ps := state.players[side]
		for f in ps.field:
			state.deck.append_array(f.clear())
		ps.ready = false
		ps.discards = 0
		ps.draws = 0
		ps.wins = 0
		ps.lives = 3
	state.deck.append_array(state.discard)
	state.discard.clear()
	for c in state.deck:
		c.reset()
	game.lives = [3, 3]
	game.points = [0, 0]
	state.first_player = 1 if i == 2 else 0
	match i:
		0: rig_hands([9, 2, 2, 3, 3, 4, 5, 6], [8, 2, 10, 4, 7, 3, 5, 6], [10, 8, 4, 7])
		1: rig_hands([3, 8, 4, 7, 5, 6], [2, 10, 4, 7, 3, 5])
		2: rig_hands([2, 3, 5], [2, 3, 4, 5, 6])
	game._fill(state.players[0].hand)
	game._foe_draws(state.players[1].hand.size())
	if i == 1:
		expose(1)
	if i == 2:
		for spec: Array in [[9, 0, 0], [7, 0, 1], [6, 0, 2], [8, 1, 0], [10, 1, 1], [7, 1, 2]]:
			seat(spec[0], spec[1], spec[2])
		seat(4, 0, 1, true)
	state.phase = MatchState.Phase.DRAW if i == 0 else MatchState.Phase.STRATEGY
	game._drop_ready()
	game._sync()
	if i == 0:
		game.phase = game.Phase.DRAW
		game._status("Compra")
		game._update_ready()
	else:
		game._strategy()


func paint() -> void:
	curtain = move_toward(curtain, 1.0 if closed else 0.0, get_process_delta_time() / 0.35)
	if which == 2 and calm > 0.45 and not closed:   # a escolhida por ela fica marcada
		for s in 3:
			var f: FieldSlot = game.engine.state.players[1].field[s]
			if not f.is_empty():
				tag(slot_px(1, s), "+".join(f.cards().map(func(c: CardData) -> String: return str(c.value()))), 1)
		if game.phase == game.Phase.PICK and game.engine.state.selection[1] >= 0:
			ring(slot_px(1, game.engine.state.selection[1]), 76.0)
	if curtain < 1.0 and not game._fighting:     # durante o desafio o pedido fica no alto
		_goal()
	if stamp != "" and curtain < 1.0:
		var k := minf((now - stamp_at) / 0.18, 1.0)
		var fs := int(lerpf(230.0, 150.0, k))
		var w := Kit.FONT.get_string_size(Lang.say(stamp), HORIZONTAL_ALIGNMENT_LEFT, -1, 150).x + 90.0
		var box := Rect2(vs.x * 0.5 - w * 0.5, 800, w, 230)
		HelpArt.frame(chalk, box, Color(Kit.CREAM, k), 8.0, rough(3))
		word(box.get_center(), Lang.say(stamp), fs, Color(Kit.CREAM, k))
	if curtain <= 0.0:
		return
	var a := smoothstep(0.0, 0.7, curtain)
	chalk.draw_rect(Rect2(0, 108, vs.x, vs.y - 108), Color(DARK, a))   # as placas do alto ficam a vista: por elas se pausa
	var ink := Color(Kit.CREAM, smoothstep(0.5, 1.0, curtain))
	if which == 3:
		write(Vector2(50, 730), Lang.say("Você já sabe jogar!"), vs.x - 100.0, 104, ink)
		write(Vector2(50, 890), Lang.say("Tire as 3 vidas dela e vença."), vs.x - 100.0, 64, ink)
		return
	HelpArt.frame(chalk, Rect2(90, 430, vs.x - 180, 880), ink, 7.0, rough(1), false, 3.0)
	word(Vector2(vs.x * 0.5, 540), Lang.say("Desafio %d de 3") % (which + 1), 66, Color(ink, ink.a * 0.75))
	word(Vector2(vs.x * 0.5, 670), Lang.say(HEADS[which]), 130, ink)
	write(Vector2(130, 870 - Kit.FONT.get_ascent(80)), Lang.say(GOALS[which]), vs.x - 260.0, 80, ink)
	if tip != "":
		chalk.draw_multiline_string(Kit.FONT, Vector2(150, 1120), Lang.say(tip), HORIZONTAL_ALIGNMENT_CENTER, vs.x - 300.0, 58, -1, Color(Kit.TONES[2][1], ink.a))
	word(Vector2(vs.x * 0.5, 1430), Lang.say("Toque para começar" if tip == "" else "Toque para tentar de novo"), 58, Color(ink, ink.a * (0.5 + 0.5 * _beat())))


## O pedido e quanto dele ja foi feito: um quadradinho por parte.
func _goal() -> void:
	if which > 2:
		return
	var text: String = Lang.say(GOALS[which]).split("\n")[0] if which == 2 else Lang.say(GOALS[which]).replace("\n", " ")
	write(Vector2(50, TOP), text, vs.x - 100.0, 62, Kit.CREAM)
	var total: int = [3, 1, 2][which]
	var done: int = strong() if which == 0 else game.points[0] if which == 2 else int(game.engine.state.players[0].field.any(func(f: FieldSlot) -> bool: return f.combat_value() > 10))
	got = maxi(got, done) if which == 2 else done
	if stamp == "Conseguiu!":
		got = total
	for i in total:
		var c := Vector2(vs.x * 0.5 + (i - (total - 1) * 0.5) * 100.0, 340)
		HelpArt.frame(chalk, Rect2(c - Vector2(30, 30), Vector2(60, 60)), Kit.CREAM, 5.0, rough(i + 5), true, 1.5)
		if i < got:
			HelpArt.line(chalk, c + Vector2(-20, 0), c + Vector2(-4, 18), Kit.CREAM, 9.0, rough(1), 1.0)
			HelpArt.line(chalk, c + Vector2(-4, 18), c + Vector2(30, -30), Kit.CREAM, 9.0, rough(1), 1.0)
