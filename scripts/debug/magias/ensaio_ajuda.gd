extends "res://scripts/debug/magias/ensaio_pausa.gd"
## As telas de Regras e das fichas, abertas de onde o jogador abre e tocadas de verdade.
##   demo=ajuda onde=titulo    a terceira carta: ler uma regra, correr, buscar e voltar ao titulo
##   demo=ajuda onde=escolha   o livrinho de cada carta; depois escolhe os dois, e a partida comeca
##   demo=ajuda onde=pausa     Regras e Personagens na pausa; a partida nao anda e continua de onde parou. longo=1 passa por todas as fichas
##   idioma=en                 tudo em ingles;  todas=1  (com titulo) abre cada regra e confere que o texto cabe
##   mede=1                    so confere, sem abrir nada, se todo texto cabe; junte fonte=0..3 e idioma=en
##   fotos=1                   cada etapa vira uma imagem em debug/out/ajuda_*.png

var page: Help


func run(d: Demo) -> void:
	demo = d
	game = d.game
	halt = game.halt
	process_mode = Node.PROCESS_MODE_ALWAYS
	demo.layer = 7   # o dedo por cima das telas
	demo.finger.visible = false
	if demo.args.has("mede"):
		measure()
		print("CONFERE")
		get_tree().quit()
		return
	match demo.args.get("onde", "titulo"):
		"titulo": await from_title()
		"escolha": await from_choice()
		"pausa": await from_pause()
	await step("fim")
	print("CONFERE")
	get_tree().quit()


func step(what: String) -> void:
	demo.mark(what)
	if demo.args.has("fotos"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://debug/out/ajuda_%s.png" % what)


func bad(what: String) -> void:
	push_error("ajuda: " + what)


## Estas telas respondem quando o dedo solta.
func tap(where: Vector2, time := 0.42) -> void:
	await super(where, time)
	await get_tree().process_frame


## Espera a tela abrir e parar de se mexer.
func opened_page(type: Variant) -> void:
	for i in 60:
		await get_tree().process_frame
		for n in game.get_children():
			if is_instance_of(n, type) and n.open and n.seen >= 1.0:
				page = n
				return
	bad("a tela nao abriu")
	get_tree().quit()


func go_back() -> void:
	await tap(mid(page.back))
	for i in 90:
		await get_tree().process_frame
		if not is_instance_valid(page):
			break
	if is_instance_valid(page):
		bad("Voltar nao fechou a tela")
	if get_viewport().get_camera_3d() != game.rig:
		bad("a camera do jogo nao voltou")


## Um ponto da tela de 1080 da pagina, na tela de verdade.
func at(p: Vector2) -> Vector2:
	return page.frame.position + p


func swipe(a: Vector2, b: Vector2) -> void:
	await glide(a, 0.25)
	demo._mouse(a, true)
	var was := a
	var view := get_viewport().get_final_transform()
	for i in 14:
		var p := a.lerp(b, (i + 1) / 14.0)
		var e := InputEventMouseMotion.new()
		e.position = view * p
		e.global_position = e.position
		e.relative = (p - was) * view.get_scale()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		demo.finger.position = p
		was = p
		await get_tree().process_frame
	demo._mouse(b, false)
	demo.finger.visible = false


func write(text: String) -> void:
	await tap(at(page.field.position + page.field.size * Vector2(0.3, 0.5)))
	if not page.field.has_focus():
		bad("a busca nao aceitou o toque")
	for ch in text:
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.keycode = OS.find_keycode_from_string(ch.to_upper())
		e.pressed = true
		Input.parse_input_event(e)
		await sleep(0.12)
	if page.field.text != text:
		bad("a busca ficou com '%s'" % page.field.text)


func rule(name: String) -> void:
	for i in page.shown:
		if HelpText.RULES[i].name == name:
			await tap(at(page._on_screen(i).get_center()))
			if page.which != i:
				bad("a carta tocada nao levantou: " + name)
			await sleep(0.6)
			return
	bad("sem a carta " + name)


func rules() -> void:
	await opened_page(Rulebook)
	await step("regras")
	await sleep(0.9)
	await rule("Turno")
	await step("lendo")
	await sleep(1.5)
	await tap(mid(page.back))
	await sleep(0.7)
	if not page.open or page.which >= 0:
		bad("com uma carta aberta, o botao de baixo devolve so ela")
	await swipe(Vector2(540, 1450), Vector2(540, 850))
	await sleep(0.9)
	await step("correu")
	await write("coringa" if Lang.now() == 0 else "joker")
	await sleep(0.7)
	await step("busca")
	if page.shown.is_empty() or HelpText.RULES[page.shown[0]].name != "Coringa":
		bad("a busca nao trouxe a regra primeiro")
	await rule("Coringa")
	await sleep(1.3)
	await tap(mid(page.back))
	await sleep(0.5)
	await tap(mid(page.clear))
	await sleep(0.5)
	if page.shown.size() != HelpText.RULES.size():
		bad("limpar a busca nao trouxe tudo de volta")


# ------------------------------------------------------------------ de onde se abre

func from_title() -> void:
	var title: Title
	while title == null or not title.waiting():
		await get_tree().process_frame
		for t: Title in game.find_children("*", "Title", false, false):
			title = t
	await sleep(0.8)
	await step("titulo")
	demo.finger.position = Vector2(700, 1300)
	await tap(title.card_px(Title.RULES))
	if title.waiting():
		bad("o titulo ainda responde por baixo das Regras")
	if demo.args.has("todas"):
		await every_rule()
	else:
		await rules()
	await go_back()
	await step("volta")
	await sleep(1.0)
	if not title.waiting() or not title.visible or title.settings.open or not get_tree().quit_on_go_back:
		bad("o titulo nao voltou como estava")
	await tap(title.settings.gear.get_global_rect().get_center())
	await sleep(0.8)
	if not title.settings.open:
		bad("a engrenagem parou de responder")
	title.settings.open = false
	await sleep(0.8)
	await tap(title.card_px(0))
	while game.find_children("*", "Choose", false, false).is_empty() and game.find_children("*", "Gear", false, false).is_empty():
		await get_tree().process_frame


## Os textos, no menor corpo que as telas aceitam.
func measure() -> void:
	var ruler := Control.new()
	var none := Color(0, 0, 0, 0)
	for r: Dictionary in HelpText.RULES:
		if HelpArt.phrases(ruler, r.say.map(Lang.say), Vector2.ZERO, Rulebook.LEAF.x - 130.0, 44, none) > Rulebook.LEAF.y - 530.0:
			bad("nao cabe: " + r.name)
	for id: String in Characters.IDS:
		for e in HelpText.effects(id):
			var top := Kit.FONT.get_multiline_string_size(e.name, HORIZONTAL_ALIGNMENT_LEFT, 645.0, 68).y
			var low := 908.0 + top + HelpArt.phrases(ruler, [e.does], Vector2.ZERO, 645.0, 44, none, 0.0, false)
			if low > 1400.0:
				bad("nao cabe: %s, %d" % [e.name, low])
	ruler.free()


## Abre cada regra.
func every_rule() -> void:
	await opened_page(Rulebook)
	for i in HelpText.RULES.size():
		page.which = i
		await sleep(0.62)
		await step("regra%d" % i)
		page.which = -1
		await sleep(0.55)


func from_choice() -> void:
	var c: Choose
	while c == null or c._busy:
		await get_tree().process_frame
		for one: Choose in game.find_children("*", "Choose", false, false):
			c = one
	await sleep(0.8)
	await step("escolha")
	demo.finger.position = Vector2(540, 1250)
	await tap(c._page.position + c.book(1).get_center())
	await profile(1)
	await go_back()
	await step("volta")
	await sleep(0.7)
	if c.you >= 0 or c._busy or c.hand.size() != c.total:
		bad("o livrinho escolheu a carta")
	await tap(c._page.position + c.card_px(1))
	while c._busy:
		await get_tree().process_frame
	if c.you != 1:
		bad("a carta parou de responder")
	await sleep(0.5)
	await step("oponente")
	await tap(c._page.position + c.book(2).get_center())
	await profile(2)
	await go_back()
	await sleep(0.4)
	await tap(c._page.position + c.card_px(2))
	while c._busy:
		await get_tree().process_frame
	await sleep(0.5)
	await step("prontos")
	await sleep(0.4)
	await tap(c._page.position + c.b_go.position + c.b_go.size * 0.5)
	while game.find_children("*", "Gear", false, false).is_empty():
		await get_tree().process_frame


## A ficha que abriu e a certa: toca em duas cartas dela.
func profile(who: int, all := false) -> void:
	await opened_page(Profiles)
	await step("ficha%d" % who)
	if page.at != who:
		bad("abriu a ficha de outro")
	await sleep(1.0)
	for k: int in range(5) if all else [1, 4]:
		await tap(at(page._home(k)), 0.3)
		if page.card != k:
			bad("a carta tocada nao subiu")
		await sleep(1.3)
		await step("ficha%d_%d" % [who, k])


func from_pause() -> void:
	await demo._until_strategy()
	_table()
	await sleep(0.5)
	demo.foe_plays(4, 2)                 # a pausa pega esta carta no ar
	await sleep(1.0)
	halt.touch()
	await opened()
	await step("pausa")
	var before := _picture()
	await sleep(0.8)
	demo.finger.position = Vector2(540, 1250)
	await tap(halt.center(Pause.RULES))
	await rules()
	await step("volta")
	await go_back()
	await sleep(0.6)
	if not halt.open or Engine.time_scale > 0.001 or not get_tree().paused:
		bad("a pausa nao estava la na volta")
	await tap(halt.center(Pause.WHO))
	await profile(game.me)
	await swipe(at(Vector2(850, 640)), at(Vector2(250, 640)))
	await sleep(0.9)
	if page.at != posmod(game.me + 1, 4):
		bad("o arraste nao trocou de personagem")
	if demo.args.has("longo"):
		for i in 4:
			await profile(page.at, true)
			page.swiped(1)
	tell(NOTIFICATION_WM_GO_BACK_REQUEST)   # o Voltar do Android fecha a ficha, e nao a pausa
	for i in 60:
		await get_tree().process_frame
	if is_instance_valid(page) or not halt.open:
		bad("o Voltar do Android nao fechou so a ficha")
	await step("pausa2")
	var after := _picture()
	for i in before.size():
		var same: bool = before[i].is_equal_approx(after[i]) if before[i] is Transform3D or before[i] is Vector2 or before[i] is Vector3 else before[i] is float and absf(before[i] - after[i]) < 0.02 or before[i] == after[i]
		if not same:
			bad("a partida andou durante a leitura: item %d, %s -> %s" % [i, before[i], after[i]])
	await sleep(0.4)
	await tap(halt.center(Pause.GO))
	await closed()
	await step("jogo")
	await sleep(1.6)
	if game.field[1][2] == null or not game.field[1][2].is_in_group("field"):
		bad("a carta do oponente nao chegou depois da volta")
