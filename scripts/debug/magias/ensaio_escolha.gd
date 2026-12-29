extends Node
## A tela de escolha, tocada como um jogador faria, ate a partida, e no fim confere se as escolhas chegaram a ela.
## demo=escolha voce1=3 rival1=2   quem e voce (0 a 3) e o oponente (1 a 3, ou 4 = o "?"), na ordem de Kit.HEROES
## antes=2,1                       abre com esta ultima escolha (o segundo 4 = "?"), e Voltar a desfaz; antes=2,1 fica=1 so toca em Jogar
## abertura=1                      comeca no titulo
## de_novo=1                       a partida acaba, e a tela abre outra vez, com a ultima escolha, para Besta contra Mosqueteiro
## ponta=1                         no aleatorio, usa o "?" do fim da mao

var demo: Demo
var game: Node3D


func run(d: Demo) -> void:
	demo = d
	game = d.game
	game.script_ranks = {"hold": true}
	var a := d.args
	var me := int(a.get("voce1", "3"))
	var foe := int(a.get("rival1", "2"))
	if a.has("antes"):
		var was: PackedStringArray = a["antes"].split(",")
		game.sit_down(int(was[0]), int(was[1]) if int(was[1]) < 4 else -1)
	if a.has("abertura"):
		var t: Title
		while t == null or t.t < Title.READY:
			await get_tree().process_frame
			for one in game.find_children("*", "Title", false, false):
				t = one
		await demo._click(t.card_px(0))
		demo.finger.visible = false
	await whole(me, foe, a)
	if a.has("de_novo"):
		game.engine.state.winner = 0
		game._end_turn()
		await whole(1, 3, {})
	print("CONFERE")
	get_tree().quit()


func whole(me: int, foe: int, a: Dictionary) -> void:
	var c: Choose
	while c == null:
		await get_tree().process_frame
		for one in game.find_children("*", "Choose", false, false):
			c = one
	await idle(c)
	demo.mark("escolha")
	await demo.wait(0.7)
	if not a.has("fica"):
		while c.you >= 0:
			await demo._click(middle(c, c.b_back))
			await idle(c)
			await demo.wait(0.3)
		await pick(c, me)
		demo.mark("voce")
		await demo.wait(0.6)
		if foe < 4:
			await pick(c, foe)
		else:
			await pick(c, c.draw + (0 if a.has("ponta") else 1))
		demo.mark("oponente")
		await demo.wait(0.8)
	else:
		me = int(a["antes"].split(",")[0])
		foe = int(a["antes"].split(",")[1])
	await demo._click(middle(c, c.b_go))
	demo.finger.visible = false
	while game.find_children("*", "Gear", false, false).is_empty():
		await get_tree().process_frame
	var g: Gear = game.find_children("*", "Gear", false, false)[0]
	demo.mark("efeitos")
	if game.lots != (foe == 4) or g.faces[1].visible == game.lots or g.foes.is_empty() != game.lots:
		push_error("a tela de efeitos nao esconde o sorteio")
	await demo.wait(1.2)
	await demo._click(demo._mid(g._top, g.go))
	demo.finger.visible = false
	await get_tree().process_frame
	while game.phase != game.Phase.STRATEGY or not game.ui.visible or not game.find_children("*", "Gear", false, false).is_empty():
		await get_tree().process_frame
	demo.mark("partida")
	await demo.wait(1.2)
	var got := range(2).map(func(p: int) -> String: return game.engine.state.players[p].character)
	print("PARTIDA ", got)
	if got[0] != Characters.IDS[me] or got[1] == got[0] or got[1] == "mago" or (foe < 4 and got[1] != Characters.IDS[foe]):
		push_error("a partida nao recebeu a escolha: %s" % [got])
	if Kit.NAMES != [Kit.HEROES[me].to_upper(), Kit.HEROES[game.foe].to_upper()] or not game.ui.visible or not game.stand.visible or not game.arena._piles.size() == 4:
		push_error("a mesa nao voltou: %s" % [Kit.NAMES])
	var lost: Array = game.find_children("*", "Card", true, false) + game.arena.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and n.material_override in game.arena._piles)
	lost = lost.filter(func(n: Node3D) -> bool: return not n.is_visible_in_tree() and not n in game.tabletop._layers)  # as do baralho somem conforme ele acaba
	if not lost.is_empty():
		push_error("ficou escondido: %s" % [lost.map(func(n: Node3D) -> Array: return [n, n.get_parent(), n.get("rank"), n.global_position])])
	var plain: Array = game.ui.find_children("*", "Plate", true, false).filter(func(p: Plate) -> bool: return p.color in [Kit.TONES[0][1], Kit.TONES[1][1], Kit.TONES[2][1], Kit.TONES[3][1]] and not p.color in Kit.ACCENT)
	if not plain.is_empty():
		push_error("placa com a cor de outro: %s" % [plain.map(func(p: Plate) -> String: return p.text)])


func idle(c: Choose) -> void:
	await get_tree().process_frame
	while c._busy:
		await get_tree().process_frame


func middle(c: Choose, b: Plate) -> Vector2:
	return c._page.position + b.position + b.size * 0.5


## Arrasta a mao ate a carta aparecer inteira, e a toca.
func pick(c: Choose, slot: int) -> void:
	for tries in 12:
		var x := c.card_px(slot).x
		if x > 140.0 and x < 940.0:
			break
		var way := -1.0 if x > 540.0 else 1.0
		await demo._swipe(c._page.position + Vector2(540 - way * 330, 1700), c._page.position + Vector2(540 + way * 330, 1700))
		demo.finger.visible = false
		await demo.wait(0.6)
	await demo._click(c._page.position + c.card_px(slot))
	demo.finger.visible = false
	await idle(c)
