extends "res://scripts/debug/pausa/pausa.gd"
## PROTOTIPO: a pausa abre pela placa do turno (escolhido em 29/12/2026). As Opcoes da partida ja moram dentro dela, entao o
## botao Opcoes sai da mesa.
##   demo=pausa botao=2 rival=1..3
## No golpe ela para de responder, junto com os outros botoes.

var lines: Journal                       ## as 3 linhas do Registro, ja aprovadas


## "Turno 3 · Estratégia" e, na ponta, o sinal de pausa.
class TurnPlate extends Plate:
	var sign_a := 1.0
	var mesh: ArrayMesh             ## guardada: o desenho so vale enquanto ela existe

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.VOID, paper))
		mesh = _sketch()
		draw_mesh(mesh, null)
		var room := size.x - 92.0
		var fs := int(font_size * minf(1.0, (room - 30.0) / maxf(_width(text, font_size), 1.0)))
		_text(text, Vector2(18.0 + (room - 18.0 - _width(text, fs)) * 0.5, size.y * 0.5), fs, Kit.CREAM)
		var rng := _rng(5)
		for i in 2:
			var at := Vector2(size.x - 66.0 + i * 27.0, size.y * 0.5)
			var bar := PackedVector2Array()
			for p: Vector2 in [Vector2(-8, -22), Vector2(8, -22), Vector2(8, 22), Vector2(-8, 22)]:
				bar.append(at + p + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5)))
			draw_colored_polygon(bar, Color(Kit.CREAM, sign_a))


func _story() -> void:
	lines = game.journal
	_tell()
	game.b_options.visible = false
	var old := b_pause
	b_pause = TurnPlate.new().setup(Rect2(game.vs.x - 430, 18, 410, 80), game.l_phase.text, 36, true)
	b_pause.pressed.connect(func() -> void: _open())
	game.ui.add_child(b_pause)
	old.queue_free()
	game.l_phase.visible = false
	game.b_glossary.place(Rect2(game.vs.x - 270, 112, 250, 150))
	await _play()


## As cartas ja postas na mesa entram no registro.
func _tell() -> void:
	for p: Array in [[1, 0, false], [0, 0, false], [0, 1, false], [0, 1, true]]:
		var slot: FieldSlot = game.engine.state.players[p[0]].field[p[1]]
		var card: CardData = slot.horizontals[0] if p[2] else slot.main
		game.engine.events.append({"type": "card_played", "turn": 3, "phase": "strategy", "player": p[0], "cards": [{"id": card.id, "label": card.label() if p[0] == 0 or card.revealed else ""}], "slot": p[1], "horizontal": p[2]})


func _where() -> Vector2:
	return _mid(b_pause)


func _open() -> void:
	if open or u > 0.0 or game._fighting or game.phase == game.Phase.BUSY or get_tree().paused:
		return
	super()
	_was[lines.strip] = true
	lines.strip.visible = false
	_was[game.l_phase] = false
	game.l_phase.visible = true


func _process(delta: float) -> void:
	super(delta)
	if lines == null:
		return
	var a: float = game.b_options.modulate.a          # no golpe
	b_pause.text = game.l_phase.text
	b_pause.sign_a = a if game.b_options.enabled else a * 0.45
	b_pause.button = a > 0.5


# ------------------------------------------------------------------ o roteiro

func _play() -> void:
	await sleep(0.9)
	demo.mark("jogo")
	demo.finger.position = Vector2(540, 1250)
	await glide(_where(), 0.55)
	demo.foe_plays(4, 2)                 # a pausa pega esta carta no ar
	await sleep(1.05)
	demo.mark("pausa")
	await _tap_here()
	if not open:
		push_error("o toque nao abriu a pausa")
	await until_open()
	demo.mark("aberta")
	await sleep(1.1)
	await glide(_center(0), 0.45)
	await _tap_here()
	while u > 0.0:
		await get_tree().process_frame
	demo.mark("volta")
	await sleep(1.6)
	if game.field[1][2] == null:
		push_error("a carta do oponente nao chegou depois da volta")
	demo.finger.position = Vector2(760, 1540)
	await demo._drag(6, 2)
	await sleep(1.0)
	if game.field[0][2] == null or lines.latest.size() < 6:
		push_error("a sua jogada nao entrou")
	game.foe_ready()
	await sleep(0.3)
	await demo._push(game.b_ready)
	demo.finger.visible = false
	while game.phase != game.Phase.PICK:
		await get_tree().process_frame
	await sleep(0.4)
	game.script_ranks["picks"] = [0, 0, 0]
	game.picked = 0
	while not game._fighting:
		await get_tree().process_frame
	await sleep(0.6)
	demo.mark("golpe")
	if not game._fighting:
		push_error("o golpe acabou antes da prova")
	demo._mouse(_where(), true)          # no golpe ele nao responde
	await sleep(0.05)
	demo._mouse(_where(), false)
	if open:
		push_error("a pausa abriu no meio do golpe")
	while game._fighting:
		await get_tree().process_frame
	await sleep(0.9)
	demo.mark("depois")
	await sleep(0.7)
	print("CONFERE")
	get_tree().quit()
