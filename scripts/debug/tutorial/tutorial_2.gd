extends "res://scripts/debug/tutorial/aula.gd"
## Tutorial 2, Assistir: um turno inteiro se joga sozinho, com os dois lados a mostra em giz. Cada toque segue para a proxima cena.

var chapter := ""                 ## o nome da parte do turno, grande, no meio da mesa
var since := 0.0                  ## quando ele apareceu
var waits := false                ## parada, a espera de um toque
var known := [["", "", ""], ["", "", ""]]   ## o valor escrito em cima de cada espaco
var round_text := ""
var circles: Array = []           ## [lugar, raio] do que a frase explica


func prepare() -> void:
	rig_hands([9, 2, 6, 5, 2, 4, 3, 4], [8, 2, 10, 4, 7, 3, 5, 6], [10, 3, 6])


func lesson() -> void:
	_hand()
	await until(func() -> bool: return game.phase == game.Phase.DRAW)
	await settled()
	game.b_ready.visible = false     # aqui ninguem joga
	await _chapter("Compra")
	circles = [[Vector2(vs.x * 0.5, vs.y - 192), Vector2(522, 176)], [Vector2(vs.x * 0.5, 700), Vector2(190, 95)]]
	await _scene("Cada um tem 8 cartas na mão.")
	say("As fracas vão para o Cemitério…")
	for c: Card in game.hand.duplicate():
		if c.value() == 2:
			game._mark(c)
	await demo.wait(0.8)
	game._toss_marked()
	circles = [[rig.unproject_position(Arena.GRAVE), Vector2(105, 85)]]
	await demo.wait(1.5)
	circles = [[rig.unproject_position(Arena.DECK), Vector2(105, 85)]]
	say("…e o baralho repõe.")
	await settled()
	await _scene("…e o baralho repõe.")
	say("A Besta faz o mesmo.")
	await foe_tosses([2])
	await _scene("A Besta faz o mesmo.")
	game.engine.apply({"type": "ready", "player": 1, "value": true})
	game.b_ready.press()
	await until(func() -> bool: return game.phase == game.Phase.STRATEGY)
	await _chapter("Estratégia")
	say("Cada um esconde\n3 cartas na mesa.")
	for s in 3:
		await _put([9, 10, 6][s], s)
		await foe_puts([8, 10, 7][s], s)
		known[1][s] = str([8, 10, 7][s])
		await demo.wait(0.2)
	await _scene("No jogo você não vê as da Besta.\nAqui o giz conta.")
	say("Uma carta deitada é um reforço:\nela soma.")
	await _put(5, 2, true)
	known[0][2] = "6+5"
	await foe_puts(4, 1, true)
	known[1][1] = "10+4"
	await _scene("Uma carta deitada é um reforço:\nela soma.")
	game.foe_ready()
	await demo.wait(0.3)
	game.b_ready.press()
	await _fight(1, 0, "Cada um escolhe uma carta.", "10 × 8", "A maior ganha 1 ponto.")
	await _fight(0, 1, "Os dois escolhem de novo.", "9 × 14", "Agora o ponto é da Besta.")
	await _fight(2, 2, "Um a um. A última decide.", "11 × 7", "Dois pontos tiram 1 vida.")
	await until(func() -> bool: return game.phase == game.Phase.DRAW)
	await settled()
	await _scene("Quem perder as 3 vidas\nperde o jogo.")
	demo.mark("fim")


func _put(v: int, s: int, sideways := false) -> void:
	game._try_place(mine(v), s)
	await demo.wait(0.2)
	await settled()
	if not sideways:
		known[0][s] = str(v)


func _fight(mine_at: int, foe_at: int, before: String, sum: String, after: String) -> void:
	await until(func() -> bool: return game.phase == game.Phase.PICK)
	await demo.wait(1.0)
	circles = [[slot_px(0, mine_at), Vector2(98, 92)], [slot_px(1, foe_at), Vector2(82, 66)]]
	await _scene(before)
	known[0][mine_at] = ""
	known[1][foe_at] = ""
	round_text = sum
	game.script_ranks["picks"] = [foe_at, foe_at, foe_at]
	var had: int = game.points[0] + game.points[1]
	game.picked = mine_at
	say("")
	await until(func() -> bool: return game.points[0] + game.points[1] > had)
	say(after)
	await until(func() -> bool: return game.phase == game.Phase.PICK or game.phase == game.Phase.DRAW)
	round_text = ""


## Fica parada na frase ate alguem tocar.
func _scene(text: String) -> void:
	say(text)
	demo.mark("cena")
	await demo.wait(0.5)
	waits = true
	await touched
	waits = false
	circles = []
	game.fx.sfx("card-flip", 1.1, -10.0)


## O titulo de cada parte, como num filme.
func _chapter(name: String) -> void:
	say("")
	chapter = name
	since = now
	game.fx.sfx("phase-change", 1.0, -10.0)
	await demo.wait(1.5)
	chapter = ""


func paint() -> void:
	if waits:
		word(Vector2(vs.x * 0.5, 356), "Toque para seguir", 52, Color(Kit.CREAM, 0.6 + 0.4 * _beat()))
	if calm > 0.45:
		for side in 2:
			for s in 3:
				if known[side][s] != "":
					tag(slot_px(side, s), known[side][s], side)
	for c: Array in circles:
		_oval(c[0], c[1])
	if round_text != "" and not game._fighting and line != "":
		word(Vector2(vs.x * 0.5, 268), round_text, 110)
	if chapter != "":
		var a := smoothstep(0.0, 0.2, now - since) * (1.0 - smoothstep(1.3, 1.5, now - since))
		var w := Kit.FONT.get_string_size(chapter, HORIZONTAL_ALIGNMENT_LEFT, -1, 170).x
		var box := Rect2(vs.x * 0.5 - w * 0.5 - 60, 900, w + 120, 260)
		chalk.draw_rect(box, Color(Kit.VOID, a))
		Desenho.frame(chalk, box, Color(Kit.CREAM, a), 7.0, rough(2), false)
		word(box.get_center(), chapter, 170, Color(Kit.CREAM, a))


func _oval(at: Vector2, r: Vector2) -> void:
	var rng := rough(int(at.y))
	for again in 2:
		var pts := PackedVector2Array()
		for i in 35:
			pts.append(at + Vector2.from_angle(TAU * i / 33.0 - 1.9) * (r + Vector2.ONE * (6.0 * _beat() + rng.randf_range(-3.0, 3.0))))
		chalk.draw_polyline(pts, Kit.CREAM, 6.0, true)


func _hand() -> void:
	if demo.args.has("bagunca"):
		return
	while true:
		await until(func() -> bool: return waits)
		await demo.wait(maxf(1.6, 0.6 + line.length() * 0.05))
		await tap(Vector2(800, 1180))
