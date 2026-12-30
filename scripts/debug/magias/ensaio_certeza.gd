extends Node
## O aviso ao sair da Estrategia com magia ou Monstro por usar, e os dois toques que devolvem uma carta do campo. Toques de verdade.
##   demo=certeza voce=0..3 rival=1..3    todos os casos, com o dedo

var demo: Demo
var game: Node3D
var state: MatchState
var bad := 0


func run(d: Demo) -> void:
	demo = d
	game = d.game
	state = game.engine.state
	game.asks = true
	game.ties.plain = false
	game.spells.plain = false
	game.set_process_input(true)
	game.set_process_unhandled_input(true)
	Demo.rig(game.engine, 1, [1, 1, 0, 0, 11, 11, 12, 12])   # e ele nao segura os 3, 6 e 9
	await undo_twice()
	await warning()
	print("CONFERE" if bad == 0 else "FALHOU %d" % bad)
	get_tree().quit()


func need(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		push_error("certeza: " + what)


func tap(p: Vector2, time := 0.30) -> void:
	await demo._glide(p, time)
	demo._mouse(p, true)
	await demo.wait(0.06)
	demo._mouse(p, false)
	await get_tree().process_frame
	await get_tree().process_frame


## Dois toques curtos no mesmo lugar.
func twice(p: Vector2) -> void:
	await tap(p)
	await tap(p, 0.05)


func ready_px() -> Vector2:
	return game.b_ready.get_global_rect().get_center()


func at(s: int, sideways := false) -> Vector2:
	var t: Transform3D = game.slot_xf(0, s, sideways)
	return game.rig.unproject_position(t.origin + (Vector3(0.42, 0, 0) if sideways else Vector3(0, 0, -0.5 if game.extra[0][s] != null else 0.0)))


func settle() -> void:
	while game._flying > 0 or game._spell != null:
		await get_tree().process_frame
	await demo.wait(0.5)


# ------------------------------------------------------------------ dois toques

func undo_twice() -> void:
	Demo.refill(game, [9, 6, 4, 1, 3])      # sem 3, 6 nem 9: a Magia Numeral precisa deles
	var a := demo._seat(7, 0, 0, false)      # um 8
	var under := demo._seat(9, 0, 1, false)  # um 10, com um 4 deitado
	var over := demo._seat(3, 0, 1, false, true)
	var shown := demo._seat(4, 0, 2, true)
	game._sync()
	await demo.wait(0.8)
	demo.mark("campo")
	var had: int = game.hand.size()
	await tap(at(0))
	need(game.b_back.visible and game.field[0][0] == a, "um toque so devia abrir os botoes")
	await demo.wait(0.7)
	await tap(at(0))
	await demo.wait(0.3)
	need(game.field[0][0] == a and game.hand.size() == had, "dois toques lentos devolveram a carta")
	await demo.wait(0.6)
	demo.mark("dois")
	await twice(at(0))
	await settle()
	need(game.field[0][0] == null and a in game.hand and state.players[0].field[0].is_empty(), "dois toques nao devolveram a carta")
	await twice(at(1, true))
	await settle()
	need(over in game.hand and game.field[0][1] == under and game.extra[0][1] == null, "dois toques no reforco deviam devolver so ele")
	demo.mark("reforco")
	await twice(at(2))
	await settle()
	need(game.field[0][2] == shown and not shown in game.hand, "a carta revelada saiu do campo")
	demo.finger.visible = false
	await demo.wait(1.0)


# ------------------------------------------------------------------ o aviso

## Uma situacao em que o que o personagem tem na Estrategia serve.
func warning() -> void:
	var rules: CharacterRules = game.engine.rules_of(0)
	var theirs := demo._seat(4, 1, 0, true)   # um 5 revelado e um 8 oculto dele
	demo._seat(7, 1, 1, false)
	need(theirs != null, "sem a carta dele")
	for i in 3:
		demo._to_grave([3, 6, 9][i], 0)
	Demo.refill(game, [7, 6, 4, 1, 3])
	demo._seat(9, 0, 1, false)
	game._sync()
	await demo.wait(0.6)
	need(game.spells.facts.unused().is_empty(), "sem magia nem Coringa nada devia faltar: %s" % [game.spells.facts.unused()])
	await tap(ready_px())
	need(state.players[0].ready and not game.sure, "sem nada por usar, o Pronto perguntou")
	await tap(ready_px())
	need(not state.players[0].ready, "o Pronto nao se desfez")
	for r: int in [CardData.JACK, CardData.QUEEN, CardData.KING]:
		if rules.magic_phase[r] != MatchState.Phase.STRATEGY:
			continue
		await _hand([7, 6, r - 1, 1, 3])
		var name: String = rules.magic_name[r]
		need(str(game.spells.facts.unused()) == str([name]), "%s devia servir: %s" % [name, game.spells.facts.unused()])
		await _asked(name)
	await _hand([7, 10, 11, 1, 3])
	demo.mark("varias")
	var many: int = game.spells.facts.unused().size()
	await _asked("%d" % many if many > 1 else game.spells.facts.unused()[0])
	# O Coringa na zona, com o efeito por usar.
	await _hand([7, 6, 54, 1, 3])
	need(game.spells.facts.unused().is_empty(), "o Coringa na mao ainda nao e um efeito pronto")
	for c: Card in game.hand:
		if c.rank == 54:
			game._place_joker(c)
			break
	await settle()
	await demo.wait(0.5)
	demo.mark("monstro")
	if rules.monster_name in game.spells.facts.unused():
		await _asked(rules.monster_name)
	else:
		print("  o Monstro nao tem alvo nesta mesa: ", rules.monster_name)
	# A Magia Numeral: as tres na mao e o campo vazio.
	Demo.refill(game, [rules.numeral_value - 1, rules.numeral_value - 1, rules.numeral_value - 1, 1])
	await demo.wait(0.6)
	need(rules.numeral_name in game.spells.facts.unused(), "a Magia Numeral devia contar")
	await _hand([7, 6, 4, 1, 3])
	# Ele joga enquanto a pergunta esta na tela, e o segundo toque confirma.
	await _hand([7, 6, _magic(rules) - 1, 1, 3])
	await tap(ready_px())
	need(game.sure, "nao perguntou")
	demo.foe_plays(4, 2)
	await demo.wait(1.6)
	need(game.sure and game.b_ready.text == Pause.SURE, "a jogada dele apagou a pergunta")
	demo.mark("confirma")
	await tap(ready_px())
	need(state.players[0].ready and not game.sure and game.b_ready.text == "Esperando", "o segundo toque nao confirmou")
	await demo.wait(0.6)
	await tap(ready_px())
	need(not state.players[0].ready, "deixar de estar pronto nao pede confirmacao")
	await tap(ready_px())
	need(game.sure, "ficar pronto de novo pergunta de novo")
	await tap(ready_px())
	demo.finger.visible = false
	game.foe_ready()
	for i in 240:
		await get_tree().process_frame
		if game.phase == game.Phase.PICK:
			break
	need(game.phase == game.Phase.PICK, "o Combate nao comecou")
	need(game.b_ready.color == Kit.ACCENT[0] and game.b_ready.text != Pause.SURE, "o botao ficou com a cor da pergunta")
	demo.mark("combate")
	await demo.wait(1.0)


func _magic(rules: CharacterRules) -> int:
	for r: int in [CardData.QUEEN, CardData.JACK, CardData.KING]:
		if rules.magic_phase[r] == MatchState.Phase.STRATEGY:
			return r
	return 0


## Troca so a mao: o campo continua.
func _hand(faces: Array) -> void:
	Demo.rig(game.engine, 0, faces)
	for c: Card in game.hand:
		c.queue_free()
	game.hand.clear()
	game._fill(state.players[0].hand)
	game._sync()
	game._update_ready()
	game.spells.read_rules(true)   # a mao mudou por fora das regras
	await demo.wait(0.7)


## O primeiro toque pergunta, tocar fora desiste, e nada foi feito.
func _asked(name: String) -> void:
	await tap(ready_px())
	need(game.sure and not state.players[0].ready and game.b_ready.text == Pause.SURE, "o Pronto nao perguntou: " + name)
	need(game.toast.visible and Lang.say(game.toast.text).contains(name), "o aviso nao diz o que falta: %s / %s" % [game.toast.text, name])
	demo.mark("pergunta_%s" % name.replace(" ", "_"))
	await demo.wait(1.1)
	await tap(Vector2(540, 420))
	need(not game.sure and game.b_ready.text == "Pronto" and not game.toast.visible, "tocar fora nao desistiu: " + name)
	await demo.wait(0.3)
