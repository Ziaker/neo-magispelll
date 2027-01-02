class_name Demo
extends CanvasLayer
## Roteiros de gravacao: um dedo virtual joga sozinho e cada roteiro vira um video.
##
## demo=turno                      turno inteiro, com as 3 visoes, as 3 + 3 versoes e golpes de 3, 10 e 20
## demo=giro                       o Giro nos tres slots com tres forcas, e revelado com 5, 8 e 10
## demo=partida                    um turno inteiro com a carta presa e o combate
## demo=regras                     dois turnos contra a IA, com devolver, trocar, reforco e Pronto
## demo=par launch=0 landing=2     voce e a Besta lancam uma carta com essa combinacao
## demo=golpe a=10+10 b=9          so o golpe, com os valores dados (1 = slot vazio)
## demo=besta rival=2 so=attack+hurt  todas as acoes da Besta (1) ou do Anjo (2), ou so estas
## demo=vida de=0 rival=2 perda=0 golpe=1 ultima=1  uma vida sua (0) ou do oponente (1) sai, nas 3 versoes; golpe= qual
##                                 dos golpes proprios de quem bate; ultima= fim da partida
## demo=golpes rival=2 so=raio     os golpes proprios do oponente e do Mago, ou so estes; volta=1 inverte quem apanha
## demo=pronta antes=1             a Besta fica pronta, com voce ainda jogando ou ja esperando (antes=1)
##                                 em=carta2 mostra ela lancando duas seguidas do mesmo jeito
## demo=compra json=<arquivo>      a mao cheia e a reposicao de 3 cartas; o json vai para o Motion Lens
## demo=as json=<arquivo>         o As copia um 8 da mao, um 5 oculto na mesa, com reforco, e a Besta faz o dela
## demo=jota json=<arquivo>       o J do Mago revela uma carta da Besta, arrastado, e depois a descarta, com dois toques
## demo=jota_dela foe=mago json=   o mesmo, com o J do oponente contra a sua mao
## demo=rei arrasta reage json=     o K do Mago no combate, por toque ou arrastado, com ou sem o contra-ataque
## demo=rei_dela foe=mago reage     o mesmo, com o K do oponente contra o seu reforco
## demo=ritmo                      as tres palavras do ritmo, com uma carta so no campo; minha=1 mostra tambem a roda de arrumar
## demo=numeral de=0 entrada=1     a Magia Numeral inteira, sua (0) ou do oponente (1, com foe=mago)
## demo=visao de=0                 so o efeito da Visao Arcana
## demo=efeitos                    a tela de efeitos antes da partida, tocada como um jogador faria
## demo=efeitos modo=numeral       so as duas entradas da Magia Numeral, com o Mago e com a Besta
## demo=efeitos modo=golpe         so a aba Golpe, com o Mago, a Besta e o Anjo
## demo=efeitos modo=magia         a aba Magia, com os efeitos do Monstro do Mago e do Q da Besta, e a partida que comeca com um deles
## demo=efeitos modo=som           a aba Som do Mago: os quinze sons, cortados no meio, e a partida que comeca com os escolhidos
## demo=efeitos modo=pressa        toques sem esperar nada, Jogar no meio, e a tela de novo depois da partida
## demo=titulo titulo=0 toque=1    a tela de titulo: titulo fixa o oponente (0 = sorteia, 4 = o Mago) e toque diz qual carta e tocada
## demo=palavras json=             os selos das palavras-chave entram, e segurar uma carta explica cada um
## demo=palavras modo=glossario    o Glossario abre, oculta as que nao estao a vista, dois selos saem, e ele fecha
## demo=palavras modo=golpe        o combate com selos nas duas cartas
## demo=palavras modo=pressa       toques longos em tudo e em qualquer hora, para achar travamentos
## demo=virada                     um combate curto e a Compra do turno seguinte
## demo=volta                      so uma carta do campo voltando para a mao
##
## Com foto=<arquivo.jpg> nao precisa gravar: uma folha com 24 quadros sai pronta e o jogo fecha. em=<marca>
## diz onde comeca (a primeira, se faltar) e cada=<n>, de quantos em quantos quadros. apos=<n> espera n quadros. perto=1 aproxima no rosto do oponente.
## demo=magias qual=j de=0 rival=1  protótipo das magias do Anjo (j, q, k, monstro, numeral), sua (de=0, rival=1) ou dele
##                                 (de=1, rival=2); no q, alvo=mao ou campo e presa=magia ou numeral
## demo=magias qual=ilusao efeito=0 rival=1  o Monstro do Mago no jogo: efeito=0 Marionete, 1 Espelho; de=0, ou de=1 com foe=mago; slot recebe,
##                                 vem= slot copiado, origem=sua, vale, oculta=1 (vira=1 a vira no fim), ia=1 pelo caminho das jogadas dela
## demo=tiros qual=j ideia=1 de=0 rival=1  prototipo das magias do Mosqueteiro, sua (de=0, rival=1) ou dele (de=1, rival=3)
## demo=fera cartas=2 rival=1       o J da Besta no jogo, com a IA dela jogando (de=0 rival=2: voce usa); onde=topo, fundo ou fora do monte
##                                 da tela, ou campo (morrem no campo antes); modo=reage (o outro anula)
## demo=fera qual=k rival=1         o K da Besta no jogo (de=0 rival=2: voce usa); slot, alvo, reforco=1; modo=reage (o outro anula) ou ia (ela escolhe)
## demo=fera qual=monstro rival=1   prototipo da Furia Selvagem: as opcoes estao em magias/ensaio_fera.gd
## demo=fera qual=q efeito=0 rival=1  o Q da Besta no jogo: efeito=0 Pele, 1 Emboscada, 2 Briga; de=0 rival=2: voce usa; slot, dono=eu ou outro,
##                                 oculta=1, reforco=1, vale e nova; modo=reage (o outro anula) ou ia (ela escolhe)
## demo=cobertura modo=golpe       o J do Mosqueteiro no jogo, e o que acontece com dois reforcos no slot (golpe, enxame, olho, duplo, reage)
## demo=rajada descartes=3 alvos=2  o Q do Mosqueteiro no jogo (de=0: voce usa; mao: alvos sem o reforco; modo=reage: voce anula)
## demo=recarga depois=j         o Monstro do Mosqueteiro no jogo e o J, o Q ou o fim do turno que gasta a municao (de=0: voce usa; modo=reage)
## demo=certeiro cartas=3 alvo=main  o K do Mosqueteiro no jogo (de=0: voce usa; alvo=main, reforco ou coberta; vezes=2; modo=reage) e o golpe depois
## demo=municao cartas=1,3,1     a Magia Numeral do Mosqueteiro no jogo, com o campo do outro cheio, ate a Compra seguinte (de=0: voce usa)
## demo=contador antes=0,1,2      o contador do Mosqueteiro no jogo: o Q descarta 3, o turno vira e o mais velho sai da conta (de=0: voce usa; qual=j)
## demo=anjo qual=j rival=2 modo=  as magias do Anjo no jogo, com a IA dele jogando: qual=j, k ou numeral; modo=reage (voce anula) ou duplo
## demo=bordas qual=susto rival=2  as bordas das magias do Anjo no jogo: susto, aberta, rei_aberto, pular ou amostra
## demo=maratona turns=12          joga sozinho, ao acaso, para achar travamentos (rode com --headless)
## demo=coringa usos=0|1|2 modo=     a tela do Coringa; as opcoes estao em magias/ensaio_coringa.gd
## demo=revanche vence=0 rival=2    o fim de uma partida e o comeco da outra; as opcoes estao em magias/ensaio_revanche.gd
## demo=escolha voce1=3 rival1=2 antes=  a tela de escolha, a de efeitos e a partida; as opcoes estao em magias/ensaio_escolha.gd
## demo=descarte mao=1 efeito=0 de=0 cartas=3  o descarte da Compra; as opcoes estao em magias/ensaio_descarte.gd
## demo=config titulo=2 rival=1      a tela de opcoes principal, do titulo ate a partida; veja magias/ensaio_config.gd
## demo=pausa rival=3 modo=          a pausa: Continuar, Opcoes, Reiniciar e Sair, tocados de verdade; as provas estao em magias/ensaio_pausa.gd
## demo=toque voce=1 rival=3 qual=monstro modo=toque  as magias da Besta (voce=1), do Anjo (2) e do Mosqueteiro (3) pelo toque; as opcoes estao
##                                 em magias/ensaio_toque.gd. "voce=" vale em qualquer cena e tambem no jogo aberto sem demo=
## demo=seis voce=1 rival=3 qual=bj  o toque de seis magias (bj, bq, bk, aj, ak, mq), da escolha ao turno seguinte; veja magias/ensaio_seis.gd
## demo=mesa rival=1                 o que a mesa conta: montes, valores, leitura, anuncio das fases e o olho, para jogar; os roteiros estao em magias/ensaio_mesa.gd
## demo=erros qual=coringa|certeiro|rajada|final  provas de quatro erros do duelo; as opcoes estao em magias/ensaio_erros.gd
## demo=cemiterio cartas=24          o Cemiterio aberto; as opcoes estao em magias/ensaio_consulta.gd
## demo=registro                    o registro das jogadas, 3 linhas que abrem a folha inteira; veja magias/ensaio_consulta.gd
## demo=ajuda onde=titulo|escolha|pausa   as Regras e as fichas dos personagens, abertas de cada lugar; veja magias/ensaio_ajuda.gd
## demo=inteira mao=1 onde=escolha abertura=1 rival=2 semente=5   uma partida inteira, do titulo ao fim, jogada pelo dedo; veja magias/ensaio_inteira.gd
## demo=certeza voce=0..3           o aviso do Pronto na Estrategia e os dois toques que devolvem a carta; veja magias/ensaio_certeza.gd
## demo=tutorial opcao=1..3         as aulas do Tutorial, tocadas pelo dedo: 1 = Mao na mao, 2 = Assistir, 3 = Desafios; veja magias/ensaio_tutorial.gd
## demo=mao modo=                  a sua mao com os Lacos, para jogar; modo=video, casos, prova ou maratona. Veja magias/ensaio_mao.gd
## demo=quadro modo=               as magias contadas pelas cartas, para jogar; modo=video, casos, prova ou maratona. Veja magias/ensaio_quadro.gd
## perf=1 em qualquer cena mede o desempenho de cada trecho; veja perfil.gd
## demo=fim vence=0 rival=1 toque=1  a tela de fim, do golpe final ao botao; as opcoes estao em magias/ensaio_fim.gd

const TOUCHES := preload("res://scripts/debug/magias/toques.gd")

var game: Node3D                 ## main.gd
var args := {}
var finger := Control.new()
var _sheet: Image
var _swaps := {}                 ## cada Redesenho que tocou: de quem e o Q, de que mao vem a carta, de quem e o slot
var _swarms := [0, 0]            ## e cada Enxame, seu e do oponente
var _countered := [0, 0]         ## na maratona: magias anuladas por voce e pelo oponente
var _his := {}                   ## na maratona: quantas vezes o oponente usou cada magia
var _perf: Node                  ## perf=1: mede o desempenho (perfil.gd)
var _shots := -1                 ## quantas fotos ja foram; -1 = ainda nao comecou
var _since := 0
var _six: Node
var _peeks := 0                  ## na maratona: telas de consulta abertas


func setup(main: Node3D, options: Dictionary) -> Demo:
	game = main
	args = options
	layer = 5
	seed(7)
	if args.has("semente"):
		seed(int(args["semente"]))
	if not args["demo"] in ["maratona", "inteira"]:
		game.script_ranks = {"hold": true, "hand": [2, 6, 9, 9, 4, 1, 7, 3], "picks": [0, 1, 2]}
	if args["demo"] in ["compra", "as", "jota", "jota_dela", "reacao", "rainha", "rainha_dela", "rei", "rei_dela", "ritmo", "numeral", "visao", "palavras", "magias", "tiros", "fera", "descarte", "revanche", "cobertura", "rajada", "certeiro", "recarga", "municao", "contador", "anjo", "bordas", "coringa", "pausa", "sons", "cemiterio", "registro", "ajuda", "certeza", "erros", "toque", "fim"]:
		game.script_ranks = {"hold": true}
	if args["demo"] == "magias" and args.get("de", "1") == "0" and args.get("qual", "") != "ilusao":  # so no prototipo voce e o Anjo
		Kit.NAMES[0] = "ANJO"
		Kit.PRIMARY[0] = Kit.TONES[2][0]
		Kit.ACCENT[0] = Kit.TONES[2][1]
		main.arena.tint()
		for p: Node in main.ui.get_children():
			if p is Plate and p.color == Kit.TONES[0][1]:
				p.color = Kit.ACCENT[0]
		for c: Card in main.get_tree().get_nodes_in_group("cards"):
			c.param("ink", Kit.ACCENT[c.side])
	if args["demo"] in ["tiros", "municao", "contador"]:  # so nos debugs voce e o Mosqueteiro
		if args.get("de", "1") == "0":
			Kit.NAMES[0] = "MOSQUETEIRO"
			Kit.PRIMARY[0] = Kit.TONES[3][0]
			Kit.ACCENT[0] = Kit.TONES[3][1]
			main.arena.tint()
			for p: Node in main.ui.get_children():
				if p is Plate and p.color == Kit.TONES[0][1]:
					p.color = Kit.ACCENT[0]
			for c: Card in main.get_tree().get_nodes_in_group("cards"):
				c.param("ink", Kit.ACCENT[c.side])
	if args["demo"] == "fera" and args.get("de", "1") == "0":  # so no debug voce e a Besta
		Kit.NAMES[0] = "BESTA"
		Kit.PRIMARY[0] = Kit.TONES[1][0]
		Kit.ACCENT[0] = Kit.TONES[1][1]
		main.arena.tint()
		for p: Node in main.ui.get_children():
			if p is Plate and p.color == Kit.TONES[0][1]:
				p.color = Kit.ACCENT[0]
		for c: Card in main.get_tree().get_nodes_in_group("cards"):
			c.param("ink", Kit.ACCENT[c.side])
	if args["demo"] == "regras":
		game.script_ranks = {"hand": [2, 6, 9, 5, 4, 1, 7, 3]}
	if args["demo"] == "golpe":
		game.script_ranks["fight"] = true
	if args["demo"] == "mesa":
		game.by_hand = true
		game.script_ranks = {"hold": true} if args.get("roteiro", "") in ["video", "casos", "cheia", "monte"] else {}
	if args["demo"] == "seis":
		_six = load("res://scripts/debug/magias/ensaio_seis.gd").new().setup(self)
	return self


func _ready() -> void:
	finger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finger.draw.connect(func():
		finger.draw_circle(Vector2.ZERO, 44, Color(1, 1, 1, 0.45 if game.pointer_down else 0.22))
		finger.draw_arc(Vector2.ZERO, 44, 0, TAU, 40, Color(1, 1, 1, 0.9), 4.0, true))
	if args.has("perf"):
		_perf = load("res://scripts/debug/perfil.gd").new()
		add_child(_perf)
	if args.has("sons"):
		game.fx.child_entered_tree.connect(_log_sound)
	finger.position = Vector2(760, 1540)
	finger.visible = false
	add_child(finger)
	call("as_copia" if args["demo"] == "as" else args["demo"])


func _process(_delta: float) -> void:
	finger.queue_redraw()


## Com sons=1, cada som sai no log com o quadro do video (o mesmo de MARK), o tom e o volume.
func _log_sound(n: Node) -> void:
	if n is AudioStreamPlayer:
		print("SOM %d %s %.2f %.1f" % [Engine.get_process_frames(), n.stream.resource_path.get_file().get_basename(), n.pitch_scale, n.volume_db])


## Instante do video em que algo comeca, para extrair os quadros depois.
func mark(what: String) -> void:
	if _perf != null:
		_perf.mark(what)
	if args.has("foto") and _shots < 0 and args.get("em", what) == what:
		_shots = 0
		RenderingServer.frame_post_draw.connect(_shoot)
	print("MARK %s %d" % [what, Engine.get_process_frames()])


func _shoot() -> void:
	_since += 1
	var past := _since - 1 - int(args.get("apos", 0))
	if _shots >= 24 or past < 0 or past % int(args.get("cada", 4)) != 0:
		return
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	if args.has("perto"):
		image = image.get_region(Rect2i(Vector2(image.get_size()) * Vector2(0.25, 0.10), image.get_size() / 2))
	image.resize(270, 480, Image.INTERPOLATE_LANCZOS)
	if _sheet == null:
		_sheet = Image.create(270 * 8, 480 * 3, false, Image.FORMAT_RGB8)
	_sheet.blit_rect(image, Rect2i(0, 0, 270, 480), Vector2i(_shots % 8 * 270, _shots / 8 * 480))
	_shots += 1
	if _shots == 24:
		_sheet.save_jpg(args["foto"], 0.9)
		get_tree().quit()


func wait(t: float) -> void:
	await game.fx.wait(t)


func _until_strategy() -> void:
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	if args.has("reage") or args["demo"] == "reacao":  # as regras de hoje nao tem reacao; estas cenas a ligam
		game.engine.config.reactions = 1


# --------------------------------------------------------------------- dedo

func _glide(to: Vector2, time: float) -> void:
	finger.visible = true
	var tw := create_tween()
	tw.tween_method(func(p: Vector2):
		finger.position = p
		if game.pointer_down:
			game.drag(p), finger.position, to, time).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _hand_point(rank: int) -> Vector2:
	for c: Card in game.hand:
		if c.rank == rank:
			return game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0))
	return Vector2.ZERO


func _slot_point(s: int) -> Vector2:
	return game.rig.unproject_position(Arena.slot_pos(0, s))


func _drag(rank: int, s: int) -> void:
	await _glide(_hand_point(rank), 0.35)
	game.press(finger.position)
	await _glide(_slot_point(s) - game.lift(), 0.50)
	await wait(0.10)
	_let_go()


## Solta e some da tela, para nao tapar a jogada.
func _let_go() -> void:
	game.release(finger.position)
	finger.visible = false


func _tap(at: Vector2) -> void:
	await _glide(at, 0.32)
	game.press(finger.position)
	await wait(0.08)
	_let_go()


func _push(b: Plate) -> void:
	await _glide(b.position + b.size * 0.5, 0.32)
	game.pointer_down = true
	b.press()
	await wait(0.10)
	game.pointer_down = false
	finger.visible = false


## A Besta pensa um pouco antes de jogar.
func _ponder() -> void:
	game.enemy.stay("look")
	await wait(1.0)


# ----------------------------------------------------------------- roteiros

func turno() -> void:
	await _until_strategy()
	mark("inclinada")
	await _drag(2, 0)
	mark("lanca1")
	await wait(0.9)
	await _ponder()
	mark("foe1")
	await foe_plays(1, 0)
	await wait(0.5)
	game.pick_versions((game.launch + 1) % 3, game.landing, true)
	game.pick_versions(game.launch, (game.landing + 1) % 3, true)
	await _tap(_hand_point(6))
	await wait(0.15)
	await _tap(_slot_point(1))
	mark("lanca2")
	await wait(1.0)
	await _ponder()
	mark("foe2")
	await foe_plays(9, 1)
	await wait(0.4)
	game.next_view()
	game.pick_versions((game.launch + 1) % 3, game.landing, true)
	game.pick_versions(game.launch, (game.landing + 1) % 3, true)
	await wait(0.4)
	mark("baixa")
	await _drag(9, 2)
	mark("lanca3")
	await wait(1.0)
	await _ponder()
	mark("foe3")
	await foe_plays(8, 2)
	await wait(0.4)
	game.next_view()
	game.pick_versions(game.launch, (game.landing + 1) % 3, true)
	game.pick_versions(game.launch, (game.landing + 1) % 3, true)
	await wait(0.35)
	mark("alta")
	await _drag(9, 2)
	mark("reforco")
	await wait(1.5)
	game.next_view()
	await wait(0.5)
	game.foe_ready()
	await _push(game.b_ready)
	for s in 3:
		while game.phase != game.Phase.PICK and game.field[0][s] != null:
			await get_tree().process_frame
		if game.phase == game.Phase.PICK:  # a ultima carta sai sozinha
			await _tap(_slot_point(s))
		mark("golpe%d" % (s + 1))
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	await wait(0.3)
	get_tree().quit()


## Puxa a carta na direcao do slot. "speed" em pixels por segundo; 0 = leva ate a mesa e solta parado.
func _flick(rank: int, s: int, speed: float) -> void:
	await _glide(_hand_point(rank), 0.35)
	game.press(finger.position)
	var from := finger.position
	var to := _slot_point(s)
	if speed == 0.0:
		await _glide(to, 0.45)
		await wait(0.30)
	else:
		var going := 0.0
		while going < 0.14:
			await get_tree().process_frame
			going += get_process_delta_time()
			finger.position = from + (to - from).normalized() * speed * going
			game.drag(finger.position)
	mark("solta_%d_%d_%d" % [rank, s, int(speed)])
	_let_go()


func giro() -> void:
	await _until_strategy()
	for speed in [0.0, 1900.0, 3600.0]:
		for s in 3:
			await _again([[2, 6, 9, 4, 1, 7, 5, 3], s])
			await _flick([6, 9, 4][s], s, speed)
			await wait(1.0)
	for shown in [[4, 0], [7, 1], [9, 2]]:
		await _again([[2, 6, shown[0], 3, 8, 1, 1, 5], shown[1]])
		for c: Card in game.hand:
			if c.rank == shown[0]:
				c.revealed = true
		await _flick(shown[0], shown[1], 2600.0)
		await wait(1.2)
	get_tree().quit()


func _again(info: Array) -> void:
	refill(game, info[0])
	await wait(0.6)


## Mesa limpa e mao nova, tambem no motor de regras. Valores como em Card.rank.
static func refill(main: Node3D, ranks: Array) -> void:
	var me: PlayerState = main.engine.state.players[0]
	for c: Card in main.hand:
		c.queue_free()
	main.hand.clear()
	for s in 3:
		main.engine.state.deck.append_array(me.field[s].clear())
		for row in [main.field, main.extra]:
			if row[0][s] != null:
				row[0][s].queue_free()
				row[0][s] = null
	rig(main.engine, 0, ranks)
	main._fill(me.hand)


## Troca a mao de um jogador pelas cartas com estes valores, tiradas do baralho.
static func rig(engine: MatchEngine, p: int, ranks: Array) -> void:
	var state := engine.state
	var ps := state.players[p]
	state.deck.append_array(ps.hand)
	ps.hand.clear()
	for r: int in ranks:
		var found := state.deck.filter(func(c: CardData) -> bool: return Card.face_of(c.rank, c.suit)[0] == r)
		if found.is_empty():
			push_error("nao ha mais carta %d no baralho" % r)
			continue
		state.deck.erase(found[0])
		ps.hand.append(found[0])


## A Besta joga a carta que o roteiro pede. Se ela nao a tem, troca uma da mao pela do baralho.
func foe_plays(rank: int, slot: int) -> void:
	var state: MatchState = game.engine.state
	var ps := state.players[1]
	var same := func(c: CardData) -> bool: return c.rank == rank + 1
	if not ps.hand.any(same):
		var card: CardData = state.deck.filter(same)[0]
		state.deck.erase(card)
		state.deck.append(ps.hand.pop_back())
		ps.hand.append(card)
	await game.foe_throws({"type": "play", "player": 1, "card": ps.hand.filter(same)[0].id, "slot": slot, "horizontal": false})


func partida() -> void:
	await _until_strategy()
	await wait(0.5)
	for step in [[2, 0, 0.0, 1], [6, 1, 1900.0, 9], [9, 2, 3600.0, 8]]:
		await _flick(step[0], step[1], step[2])
		await wait(0.9)
		await _ponder()
		mark("besta")
		await foe_plays(step[3], step[1])
		await wait(0.5)
	await _flick(4, 1, 2600.0)
	mark("reforco")
	await wait(1.4)
	game.foe_ready()
	await _push(game.b_ready)
	for s in 3:
		while game.phase != game.Phase.PICK and game.field[0][s] != null:
			await get_tree().process_frame
		if game.phase == game.Phase.PICK:  # a ultima carta sai sozinha
			await _tap(_slot_point(s))
		mark("golpe%d" % (s + 1))
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	await wait(0.6)
	get_tree().quit()


func regras() -> void:
	await _until_strategy()
	await _flick(2, 0, 1900.0)
	await wait(0.8)
	await _tap(_slot_point(0))
	mark("botoes")
	await wait(0.7)
	await _push(game.b_back)
	mark("devolve")
	await wait(0.9)
	await _flick(6, 1, 1900.0)
	await wait(0.8)
	await _tap(_slot_point(1))
	await wait(0.5)
	await _push(game.b_swap)
	mark("troca")
	await wait(0.5)
	await _tap(_hand_point(9))
	await wait(1.2)
	await _flick(4, 1, 2600.0)
	mark("reforco")
	await wait(0.9)
	await _flick(6, 2, 3000.0)
	await wait(0.9)
	await _push(game.b_ready)
	mark("pronto")
	await _fights()
	mark("turno2")
	await wait(0.4)
	for s in 3:
		var best: Card = game.hand.reduce(func(a, b): return a if a.value() > b.value() else b)
		await _flick(best.rank, s, 2400.0)
		await wait(0.8)
	await _push(game.b_ready)
	mark("pronto2")
	await _fights()
	await wait(0.8)
	get_tree().quit()


## Escolhe os slots com carta, da esquerda para a direita, ate o turno acabar.
func _fights() -> void:
	var turn: int = game.turn
	while game.turn == turn:
		if game.phase == game.Phase.PICK:
			var s: int = [0, 1, 2].filter(func(i): return game.field[0][i] != null)[0]
			await _tap(_slot_point(s))
			mark("escolhe%d" % s)
		await get_tree().process_frame
	await _until_strategy()


func par() -> void:
	_lay(5, 1, 0, false)
	_lay(4, 0, 2, false)
	await _until_strategy()
	await _drag(6, 1)
	mark("voce")
	await wait(1.25)
	await game.enemy.calm()
	mark("besta")
	await foe_plays(9, 1)
	await wait(0.9)
	get_tree().quit()


## antes=1: voce ja estava pronto quando ela bate, e o combate vem logo depois.
func pronta() -> void:
	await _until_strategy()
	refill(game, [2, 6, 9, 5, 4, 1, 7, 3])
	for s in 2:
		game._try_place(game.hand[3], s)
		mark("carta%d" % (s + 1))
		await foe_plays(4 + s, s)
	await wait(0.8)
	if args.has("antes"):
		game.b_ready.press()
		await wait(0.4)
	mark("pronta")
	game.foe_ready()
	await wait(3.0)
	get_tree().quit()


func compra() -> void:
	while game._deals.is_empty():
		await get_tree().process_frame
	mark("mao_cheia")
	var rows := {}
	await _watch(rows, "cheia")
	await _until_strategy()
	await wait(0.5)
	# Turno seguinte: cada um gastou 3 cartas, e as regras voltam para a Compra.
	var state: MatchState = game.engine.state
	for p in 2:
		for i in 3:
			state.discard.append(state.players[p].hand.pop_at(1))
		state.players[p].ready = false
	for i in 3:
		game.hand.pop_at(1).queue_free()
		game.foe_hand.pop_back().queue_free()
	game._sync()
	await wait(0.6)
	state.phase = MatchState.Phase.DRAW
	game.phase = game.Phase.BUSY
	game._update_ready()
	mark("repor")
	game._draw_phase(0.4)
	await _watch(rows, "repor")
	await _until_strategy()
	print("MAOS ", game.hand.size(), " ", game.foe_hand.size(), " PAINEL ", game.panels[0].hand, " ", game.panels[1].hand)
	await wait(0.6)
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


func as_copia() -> void:
	await _until_strategy()
	refill(game, [2, 0, 6, 7, 4, 1, 0, 3])
	game._try_place(game.hand[4], 1)
	await wait(1.2)
	game._try_place(game.hand[4], 1)
	await wait(1.6)
	var rows := {}
	_follow(rows)
	for go: Array in [["mao", 1, game.hand[3]], ["mesa", 4, game.field[0][1]]]:
		await _glide(game.rig.unproject_position(game.hand[go[1]].global_transform * Vector3(-0.22, 0.25, 0)), 0.35)
		game.press(finger.position)
		mark(go[0])
		var to: Card = go[2]
		await _glide(game.rig.unproject_position(to.global_position) + Vector2(0, 90), 0.45)
		await wait(0.10)
		_let_go()
		await _stamped(to)
	var foe: MatchState = game.engine.state
	rig(game.engine, 1, [5, 0, 2, 9, 3, 1, 4, 6])
	mark("besta")
	game.foe_copies({"type": "ace", "player": 1, "card": foe.players[1].hand[1].id, "target": foe.players[1].hand[3].id})
	await wait(0.3)
	await _stamped(null)
	game.foe_open = game.FOE_OPEN
	await wait(0.9)
	mark("lanca")
	await game.foe_throws({"type": "play", "player": 1, "card": foe.players[1].hand[1].id, "slot": 0, "horizontal": false})
	await wait(0.6)
	print("AS ", game.hand.map(func(c): return c.value()), " ", game.foe_hand.map(func(c): return c.label))
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


func _stamped(ref: Card) -> void:
	if ref != null and game._held.is_empty():
		push_error("o As nao copiou")
	while not game._held.is_empty():
		await get_tree().process_frame
	await wait(0.6)


## Anota o caminho de cada As carimbado, trecho a trecho, para o Motion Lens.
func _follow(rows: Dictionary) -> void:
	while true:
		for c: Card in game._held:
			var stamp: Stamp = game._held[c]
			if c != stamp._ace or stamp._t >= Stamp.END:
				continue
			var track: Array = rows.get_or_add("%d_%s" % [c.id, stamp.part], [])
			track.append(_row(track.size() / 60.0, game.rig.goal * stamp.pose, c.bend()))
		await get_tree().process_frame


func _row(t: float, xf: Transform3D, bend: float) -> Dictionary:
	var b := xf.basis
	var p := xf.origin
	var px: Vector2 = game.rig.px_from(game.rig.goal, p)
	return {"t": t, "px": [px.x, px.y], "pos": [p.x, p.y, p.z], "base": [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z], "corpo": [1.0, 1.0], "bend": bend}


func jota() -> void:
	await _until_strategy()
	refill(game, [2, 10, 6, 7, 4, 10, 0, 3])
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	var target: Card = game.foe_hand[5]
	mark("revela")
	await _glide(_hand_point(10), 0.35)
	game.press(finger.position)
	await _glide(_over(target) + Vector2(0, 230), 0.60)
	await wait(0.10)
	_let_go()
	await _spelled(target, true)
	mark("descarta")
	await _tap(_hand_point(10))
	await wait(0.5)
	await _tap(_over(target))
	await _spelled(target, false)
	print("JOTA ", game.hand.size(), " ", game.foe_hand.size(), " CEMITERIO ", game.grave.map(func(c): return c.rank))
	await wait(0.6)
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


func jota_dela() -> void:
	await _until_strategy()
	refill(game, [2, 5, 6, 7, 4, 1, 0, 3])
	rig(game.engine, 1, [5, 10, 2, 9, 3, 10, 4, 6])
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	var target: Card = game.hand[5]
	for go in ["revela", "descarta"]:
		mark(go)
		await wait(0.3)
		var magic: CardData = game.engine.state.players[1].hand.filter(func(c): return c.rank == CardData.JACK)[0]
		game.foe_casts({"type": "magic", "player": 1, "card": magic.id, "target": target.id})
		while game._spell != null:
			await get_tree().process_frame
		if game.hand.has(target) != (go == "revela"):
			push_error("o J fez o contrario")
		check()
		await wait(0.8)
	print("JOTA ", game.hand.size(), " ", game.foe_hand.size(), " CEMITERIO ", game.grave.map(func(c): return c.rank))
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


## Um J anulado: o seu ou, com foe=mago, o do oponente. Com "passa", ninguem reage e o efeito acontece.
func reacao() -> void:
	await _until_strategy()
	refill(game, [2, 10, 6, 7, 4, 1, 0, 3])
	rig(game.engine, 1, [5, 10, 2, 9, 3, 1, 4, 6])
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	var passes := args.has("passa")
	var target: Card
	mark("magia")
	if game.foe == 0:
		target = game.hand[2]
		var magic: CardData = game.engine.state.players[1].hand.filter(func(c): return c.rank == CardData.JACK)[0]
		game.foe_casts({"type": "magic", "player": 1, "card": magic.id, "target": target.id})
		while not (game._spell is Voice and not game._spell.options.is_empty()):
			await get_tree().process_frame
		if not passes:
			await wait(0.7)
			await _tap(_hand_point(10))
	else:
		game.script_ranks["pass" if passes else "react"] = true
		target = game.foe_hand[5]
		await _glide(_hand_point(10), 0.35)
		game.press(finger.position)
		await _glide(_over(target) + Vector2(0, 230), 0.60)
		await wait(0.10)
		_let_go()
	await _spelled(target, true)
	if target.revealed != passes or game.grave.size() != (1 if passes else 2):
		push_error("a reacao fez o contrario")
	mark("fim")
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


## Onde a carta da Besta vai estar com o leque aberto.
func _over(c: Card) -> Vector2:
	var was: float = game.foe_open
	game.foe_open = 1.0
	var at: Vector2 = game.rig.unproject_position(game._foe_xf(game.foe_hand.find(c), game.foe_hand.size()).origin)
	game.foe_open = was
	return at


func _spelled(target: Card, stays: bool) -> void:
	if game._spell == null:
		push_error("o J nao saiu")
	while game._spell != null:
		await get_tree().process_frame
	if (game.hand + game.foe_hand).has(target) != stays:
		push_error("o J fez o contrario")
	check()
	await wait(0.8)


## Anota o caminho do J, das runas e da carta atingida, trecho a trecho, para o Motion Lens.
func _orbiting(rows: Dictionary) -> void:
	var cast := 0
	var last: Node
	while true:
		if game._spell != null:
			if game._spell != last:
				cast += 1
				last = game._spell
			for part: String in last.tracks:
				var track: Array = rows.get_or_add("%d_%s" % [cast, part], [])
				track.append(_row(track.size() / 60.0, game.rig.goal * last.tracks[part], 0.0))
		await get_tree().process_frame


## Uma carta do baralho ja no slot, para as regras e para a tela.
func _seat(rank: int, side: int, s: int, shown: bool, sideways := false) -> Card:
	var state: MatchState = game.engine.state
	var card: CardData = state.deck.filter(func(c: CardData) -> bool: return Card.face_of(c.rank, c.suit)[0] == rank)[0]
	state.deck.erase(card)
	card.revealed = shown
	if sideways:
		state.players[side].field[s].horizontals.append(card)
	else:
		state.players[side].field[s].main = card
	_lay(rank, side, s, sideways)
	var c: Card = (game.extra if sideways else game.field)[side][s]
	c.id = card.id
	c.become(card.label())
	c.revealed = shown
	c.conceal(not shown)
	c.global_transform = game.slot_xf(side, s, sideways, shown)
	return c


## Mostra uma carta da mao dela, como se um J ja a tivesse revelado.
func _expose(i: int) -> Card:
	var card: CardData = game.engine.state.players[1].hand[i]
	card.revealed = true
	var c: Card = game.foe_hand[i]
	c.id = card.id
	c.become(card.label())
	c.revealed = true
	c.conceal(false)
	return c


func _redrawn(own: int, s: int, came: Card, left: Card) -> void:
	if game._spell == null:
		push_error("o Q nao saiu")
	while game._spell != null:
		await get_tree().process_frame
	if game.field[own][s] != came or not (game.hand if own == 0 else game.foe_hand).has(left) or not came.revealed:
		push_error("o Q trocou errado")
	check()
	await wait(0.8)


## O Q por toque: a sua numeral no slot dela e, depois, uma revelada da mao dela no seu slot oculto.
func rainha() -> void:
	await _until_strategy()
	refill(game, [2, 11, 6, 7, 1, 11, 4, 3])
	rig(game.engine, 1, [5, 11, 2, 9, 3, 1, 4, 6])
	var theirs := _seat(9, 1, 1, true)
	var mine := _seat(8, 0, 2, false)
	var shown := _expose(5)
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	mark("escolha")
	await _tap(_hand_point(11))
	await wait(0.4)
	print("ACESAS ", game._lit.size())
	var pick: Card = game.hand.filter(func(c): return c.rank == 1)[0]
	await _tap(_hand_point(1))
	await wait(0.4)
	print("SLOTS ", game._lit.size())
	mark("slot")
	await _tap(game.rig.unproject_position(theirs.global_position))
	if args.has("reage"):
		game.script_ranks["react"] = true
		while game.grave.size() < 2:
			await get_tree().process_frame
		await wait(0.8)
		if game.field[1][1] != theirs or not game.hand.has(pick):
			push_error("o Q anulado trocou")
		check()
		get_tree().quit()
		return
	while not game._spell is Redraw:
		await get_tree().process_frame
	mark("troca")
	await _redrawn(1, 1, pick, theirs)
	mark("segunda")
	await _tap(_hand_point(11))
	await wait(0.4)
	await _tap(_over(shown))
	await wait(0.4)
	await _tap(game.rig.unproject_position(mine.global_position))
	while not game._spell is Redraw:
		await get_tree().process_frame
	mark("troca2")
	await _redrawn(0, 2, shown, mine)
	_store(rows)


## O Q do oponente: uma oculta da mao dele no seu slot revelado e, depois, outra no proprio slot oculto.
func rainha_dela() -> void:
	await _until_strategy()
	refill(game, [2, 11, 6, 7, 4, 1, 0, 3])
	rig(game.engine, 1, [5, 11, 2, 9, 3, 11, 4, 6])
	var mine := _seat(8, 0, 1, true)
	var theirs := _seat(1, 1, 2, false)
	await wait(0.6)
	var rows := {}
	_orbiting(rows)
	for go in [[0, 1, mine, "dela"], [1, 2, theirs, "dela2"]]:
		mark(go[3])
		var cards: Array = game.engine.state.players[1].hand
		var magic: CardData = cards.filter(func(c): return c.rank == CardData.QUEEN)[0]
		var numeral: CardData = cards.filter(func(c): return c.is_numeral())[0]
		game.foe_redraws({"type": "magic", "player": 1, "card": magic.id, "target_player": go[0], "slot": go[1], "numeral": numeral.id})
		if args.has("reage"):
			while not (game._spell is Voice and not game._spell.options.is_empty()):
				await get_tree().process_frame
			mark("reacao")
			await wait(0.7)
			await _tap(_hand_point(11))
			await wait(2.5)
			if game.field[0][1] != mine or game.grave.size() != 2:
				push_error("o Q anulado trocou")
			check()
			get_tree().quit()
			return
		while not (game._spell is Redraw and game._spell._fresh != null):  # o gesto do Mago vem antes
			await get_tree().process_frame
		mark("troca" if go[0] == 0 else "troca2")
		await _redrawn(go[0], go[1], game._spell._fresh, go[2])
	_store(rows)


## Os dois prontos: o combate de verdade comeca, e "first" escolhe primeiro.
func _to_combat(first: int) -> void:
	game.engine.state.first_player = first
	game.foe_ready()
	await wait(0.2)
	game.b_ready.press()


func _until_pick() -> void:
	for i in 2:  # o toque numa carta do campo so vale quando o dedo sai
		await get_tree().process_frame
	while game.phase != game.Phase.PICK or game._spell != null:
		await get_tree().process_frame


## O 9 contra o 7 com reforco 4: sem o K, voce perde.
func rei() -> void:
	await _until_strategy()
	refill(game, [2, 12, 6, 7, 1, 10, 4, 3])
	rig(game.engine, 1, [5, 12, 2, 9, 3, 10, 4, 6])
	_seat(8, 0, 1, false)
	_seat(6, 1, 1, false)
	_seat(4, 1, 0, false)
	var extra := _seat(3, 1, 1, false, true)
	var rows := {}
	_orbiting(rows)
	if args.has("reage"):
		game.script_ranks["react"] = true
	game.script_ranks["picks"] = [1, 0, 2]
	await _to_combat(0)
	await _until_pick()
	mark("pausa")
	await wait(0.9)
	var at: Vector2 = game.rig.unproject_position(extra.global_position)
	if args.has("arrasta"):
		await _glide(_hand_point(12), 0.35)
		game.press(finger.position)
		await _glide(at, 0.55)
		await wait(0.15)
		_let_go()
	else:
		await _tap(_hand_point(12))
		await wait(0.5)
		await _tap(at)
	mark("anuncio")
	while not game._spell is Swarm and game.grave.size() < 2:
		await get_tree().process_frame
	mark("enxame")
	await _until_pick()
	if game.grave.size() != 2 or (game.extra[1][1] == null) == args.has("reage"):
		push_error("o K deu errado")
	check()
	await wait(0.6)
	mark("lutar")
	await _push(game.b_ready)
	await wait(4.0)
	_store(rows)


## O Tiro de Cobertura do oponente, com rival=3, e o reforco a mais que ele libera.
func cobertura() -> void:
	finger.visible = false
	await _until_strategy()
	var mode: String = args.get("modo", "")
	refill(game, [2, 12, 6, 10, 1, 8, 4, 3])
	rig(game.engine, 1, [5, 10, 12, 2, 3, 10, 4, 1])
	_seat(9, 0, 1, false)
	_seat(6, 1, 1, false)
	if args.has("vizinhos"):
		_seat(4, 1, 0, false)
	await wait(0.6)
	mark("magia")
	var ps: PlayerState = game.engine.state.players[1]
	var spots := 1
	for go in 2 if mode == "duplo" else 1:
		if mode == "reage":
			game.engine.config.reactions = 1
			_counter_soon()
		var jack: CardData = ps.hand.filter(func(c): return c.rank == CardData.JACK)[0]
		var prey: CardData = ps.hand.filter(func(c): return c.is_numeral())[0]
		await game.foe_covers({"type": "magic", "player": 1, "card": jack.id, "cards": [prey.id]})
		spots += 0 if mode == "reage" else 1
	mark("fim")
	check()
	if _vagas() != spots - 1 or game.engine.max_horizontals(1) != spots or not game._held.is_empty() or game._spell != null \
			or game.grave.size() != game.engine.state.discard.size():
		push_error("a tela nao bate com as regras depois do Tiro de Cobertura")
	await wait(0.8)
	if mode in ["", "reage"]:
		print("CONFERE")
		get_tree().quit()
		return
	for i in spots:
		await game.foe_throws({"type": "play", "player": 1, "card": ps.hand.filter(func(c): return c.is_numeral())[0].id, "slot": 1, "horizontal": true})
	await wait(0.5)
	mark("reforcos")
	check()
	if _vagas() != 0:
		push_error("a vaga ficou na mesa depois de usada")
	await wait(0.5)
	if mode == "olho":
		_nines(0)
		await wait(0.3)
		mark("olho")
		game.numeral_by_hand()
		await wait(1.0)
		await _until_strategy()
	else:
		game.script_ranks["picks"] = [1, 0, 2]
		await _to_combat(0)
		await _until_pick()
		if mode == "enxame":
			mark("enxame")
			await game._break_by_hand(game.hand.filter(func(c): return c.rank == 12)[0], 1)
			await wait(0.4)
			if not game.pile(1, 1).is_empty():
				push_error("sobrou reforco")
			check()
		else:
			mark("golpe")
			game._update_ready()
			game.b_ready.press()
			while game.phase == game.Phase.PICK:
				await get_tree().process_frame
			await wait(1.0)
			await _until_strategy()
	await wait(0.4)
	check()
	print("CONFERE")
	get_tree().quit()


## O Q do Mosqueteiro no jogo: descartes=1..3, alvos=1..3, de=0 e voce quem usa, modo=reage anula com uma Dama sua.
func rajada() -> void:
	finger.visible = false
	await _until_strategy()
	var from := int(args.get("de", "1"))
	var spends := int(args.get("descartes", "3"))
	var aims := int(args.get("alvos", "3"))
	refill(game, [2, 11, 6, 10, 1, 8] if from == 1 else [11, 3, 6, 1, 8, 4])
	rig(game.engine, 1, [11, 5, 12, 2, 3, 10, 4, 1] if from == 1 else [5, 2, 7, 9, 1, 3, 4, 8])
	_seat(9, 1 - from, 1, false)
	_seat(6, 1 - from, 1, false, true)
	_seat(7, 1 - from, 2, false)
	var state: MatchState = game.engine.state
	state.players[0].character = "mosqueteiro" if from == 0 else "mago"
	await wait(0.6)
	mark("magia")
	var me: PlayerState = state.players[from]
	var foe: PlayerState = state.players[1 - from]
	var queen: CardData = me.hand.filter(func(c): return c.rank == CardData.QUEEN)[0]
	var numerals := me.hand.filter(func(c): return c.is_numeral())
	var seen := [foe.field[1].horizontals[0], foe.hand[-1], foe.hand[0]].slice(0, aims)
	if args.has("mao"):
		seen = [foe.hand[-1], foe.hand[0], foe.field[2].main].slice(0, aims)
	var ids := func(c: CardData) -> int: return c.id
	var action := {"type": "magic", "player": from, "card": queen.id, "cards": numerals.slice(0, spends).map(ids), "reveals": seen.map(ids)}
	var stopped: bool = args.get("modo", "") == "reage"
	if stopped:
		game.engine.config.reactions = 1
		_counter_soon()
	if from == 1:
		await game.foe_bursts(action)
	else:
		var mine := func(id: int) -> Card: return game.hand.filter(func(c): return c.id == id)[0]
		var spent: Array[Card] = []
		for id: int in action.cards:
			spent.append(mine.call(id))
		var marks: Array[Card] = []
		for c: CardData in seen:
			marks.append(game.extra[1][1] if c == foe.field[1].horizontals[0] else game.field[1][2] if c == foe.field[2].main else game.foe_hand[foe.hand.find(c)])
		await game._burst(action, mine.call(queen.id), spent, marks)
	mark("fim")
	check()
	if seen.any(func(c: CardData) -> bool: return c.revealed == stopped):
		push_error("as cartas reveladas nao sao as escolhidas")
	var shown: Array = (game.hand + game.field[0] + game.pile(0, 1) if from == 1 else game.foe_hand + game.field[1] + game.pile(1, 1)).filter(func(c): return c != null and c.revealed)
	if not game._held.is_empty() or not game._raised.is_empty() or game._spell != null or game.grave.size() != state.discard.size() or (not stopped and shown.size() != aims):
		push_error("a tela nao bate com as regras depois da Rajada: %s" % [[game._held.size(), game._raised.size(), game.grave.size(), state.discard.size(), shown.size()]])
	await wait(0.9)
	print("CONFERE")
	get_tree().quit()


## O K do Mosqueteiro no combate, uma ou mais vezes na mesma carta, e o golpe com o valor ja menor.
func certeiro() -> void:
	finger.visible = false
	await _until_strategy()
	var from := int(args.get("de", "1"))
	var foe := 1 - from
	var counted := int(args.get("cartas", "3"))
	var times := int(args.get("vezes", "1"))
	var goal: String = args.get("alvo", "main")
	var state: MatchState = game.engine.state
	state.players[0].character = "mosqueteiro" if from == 0 else "mago"
	refill(game, [2, 12, 6, 7, 1, 10, 4, 3])
	rig(game.engine, 1, [12, 12, 2, 9, 3, 10, 4, 6])
	_seat(9, foe, 1, false)
	if goal != "main":
		_seat(4, foe, 1, false, true)
	_seat(5, from, 1, false)
	state.players[from].spell_discards[0] = counted
	game.script_ranks["picks"] = [1, 0, 2]
	await _to_combat(0)
	await _until_pick()
	var slot: FieldSlot = state.players[foe].field[1]
	var prey: CardData = slot.horizontals[0] if goal == "reforco" else slot.main
	var stopped: bool = args.get("modo", "") == "reage"
	if stopped:
		game.engine.config.reactions = 1
		_counter_soon()
	for i in times:
		mark("magia%d" % i)
		var magic: CardData = state.players[from].hand.filter(func(c): return c.rank == CardData.KING)[0]
		var action := {"type": "magic", "player": from, "card": magic.id, "target": prey.id}
		if from == 1:
			await game.foe_snipes(action)
		else:
			await game._snipe(action, game.hand.filter(func(c): return c.id == magic.id)[0])
	mark("fim")
	check()
	var scars := game.get_children().filter(func(n: Node) -> bool: return n is Scar)
	var lost := 0 if stopped else counted * times
	if prey.combat_value() != prey.value() - lost or scars.size() != (0 if stopped else 1) or (not stopped and scars[0].amount != lost):
		push_error("o marcador nao bate: vale %d, marcas %d" % [prey.combat_value(), scars.size()])
	if not game._held.is_empty() or game._spell != null or game.grave.size() != state.discard.size():
		push_error("a tela nao bate com as regras depois do Tiro Certeiro")
	await wait(0.8)
	mark("lutar")
	await _push(game.b_ready)
	await wait(4.5)
	if game.get_children().any(func(n: Node) -> bool: return n is Scar):
		push_error("a marca ficou depois do golpe")
	print("VALORES ", game.engine.events.filter(func(e): return e.type == "combat_resolved").back().get("values"))
	print("CONFERE")
	get_tree().quit()


## O Monstro do Mosqueteiro: a mao do outro vira municao, e a marca sai com o J, com o Q ou com o turno (depois=j, q ou nada).
func recarga() -> void:
	finger.visible = false
	await _until_strategy()
	var from := int(args.get("de", "1"))
	var foe := 1 - from
	var then: String = args.get("depois", "j")
	var state: MatchState = game.engine.state
	state.players[0].character = "mosqueteiro" if from == 0 else "mago"
	refill(game, [10, 11, 6, 7, 1, 10, 4, 3])
	rig(game.engine, 1, [10, 11, 2, 9, 3, 10, 4, 6])
	_seat(9, foe, 1, false)
	_seat(5, from, 1, false)
	var ps: PlayerState = state.players[from]
	ps.monster = CardData.new(900, CardData.JOKER)
	var joker := Card.new().setup(54, 0, from)
	game.add_child(joker)
	joker.spot = Arena.monster_pos(from)
	joker.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.MONSTER_SIZE), joker.spot)
	joker.lie_down(joker.global_position.y)
	game.monsters[from] = joker
	await wait(0.6)
	mark("magia")
	if from == 1:
		await game.foe_reloads({"type": "monster", "player": 1})
	else:
		await game._reload({"type": "monster", "player": 0}, joker)
	mark("carregada")
	await wait(0.8)
	var loads := func() -> Array: return game.get_children().filter(func(n: Node) -> bool: return n is Reload)
	if not ps.redirect_discard or loads.call().size() != 1 or loads.call()[0]._size.size() != 8 or not game._held.is_empty() or game._spell != null:
		push_error("a mao do outro nao virou municao")
	if args.has("joga"):  # quem sai da mao perde o cartucho
		game._try_place(game.hand[2], 0)
		await wait(1.2)
		if loads.call()[0]._size.size() != 7:
			push_error("a carta que foi para a mesa ficou com o cartucho")
		mark("jogou")
	var stopped: bool = args.get("modo", "") == "reage"
	if stopped:
		game.engine.config.reactions = 1
		_counter_soon()
	var had := state.players[foe].hand.size()
	var own := ps.hand.size()
	var lost := 0
	if then in ["j", "q"]:
		mark("usa")
		var magic: CardData = ps.hand.filter(func(c): return c.rank == (CardData.JACK if then == "j" else CardData.QUEEN))[0]
		var there: Array = state.players[foe].hand
		var prey: Array = [there[4]] if then == "j" else [there[-1], there[2], there[3]]
		var ids := func(c: CardData) -> int: return c.id
		var action := {"type": "magic", "player": from, "card": magic.id, "cards": prey.map(ids)}
		if then == "q":
			action.reveals = [there[-2].id, state.players[foe].field[1].main.id]
		lost = 0 if stopped else prey.size()
		if from == 1 and then == "j":
			await game.foe_covers(action)
		elif from == 1:
			await game.foe_bursts(action)
		else:
			var spell: Card = game.hand.filter(func(c): return c.id == magic.id)[0]
			var spent: Array[Card] = []
			for c: CardData in prey:
				spent.append(game.foe_hand[there.find(c)])
			if then == "j":
				await game._cover(action, spell, spent[0])
			else:
				await game._burst(action, spell, spent, [game.foe_hand[-2], game.field[1][1]] as Array[Card])
		mark("fim")
		await wait(0.6)
		if ps.hand.size() != own - 1 or state.players[foe].hand.size() != had - lost - (1 if stopped else 0):
			push_error("a carta nao saiu da mao do outro")
		if loads.call().size() != (1 if stopped else 0) or ps.redirect_discard != stopped:
			push_error("a marca nao acompanhou a municao")
	else:
		mark("fim")
		await _to_combat(0)
		game.script_ranks["picks"] = [1, 0, 2]
		await _until_pick()
		await _push(game.b_ready)
		await _until_strategy()
		if not loads.call().is_empty():
			push_error("a marca passou do turno")
	check()
	if not game._held.is_empty() or not game._raised.is_empty() or game._spell != null or game.grave.size() != state.discard.size():
		push_error("a tela nao bate com as regras: %s" % [[game._held.size(), game._raised.size(), game.grave.size(), state.discard.size()]])
	await wait(0.6)
	print("CONFERE")
	get_tree().quit()


## A Munição Extra com a partida andando: do lado dele quem decide usar é a IA; do seu, o toque no botão.
func municao() -> void:
	await _until_strategy()
	var from := int(args.get("de", "1"))
	var state: MatchState = game.engine.state
	var ps := state.players[from]
	if from == 0:
		ps.character = "mosqueteiro"
	_table_for(from, [2, 6, 8, 4, 11, 8, 3, 8], [5, 11, 6, 4])
	var turns: PackedStringArray = args.get("cartas", "1,3,1").split(",")
	var total := 0
	for i in 3:
		ps.spell_discards[2 - i] = int(turns[i])
		total += int(turns[i])
	for i in total:  # as cartas contadas estao no Cemiterio
		var spent: CardData = state.deck.filter(func(c: CardData) -> bool: return c.is_plain_numeral())[0]
		state.deck.erase(spent)
		state.discard.append(spent)
		var c := Card.new().setup(0, 0, from)
		game.add_child(c)
		c.become(spent.label())
		c.revealed = true
		c.conceal(false)
		c.spot = Arena.GRAVE
		c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(game.grave.size()))
		game.grave.append(c)
		c.lie_down(c.global_position.y)
	game._sync()
	await wait(0.6)
	mark("magia")
	if from == 0:
		if not game.numeral.on:
			push_error("o botao nao apareceu")
		await _tap(game.numeral.hot())
		finger.visible = false
	else:
		game._opponent()
	var drums := func() -> Array: return game.get_children().filter(func(n: Node) -> bool: return n is Drum)
	while drums.call().is_empty():
		await get_tree().process_frame
	mark("efeito")
	while game.numeral.busy:
		await get_tree().process_frame
	mark("fim")
	game.script_ranks = {"hold": true}
	if not drums.call().is_empty() or game._spell != null or not game.numeral.theirs().is_empty():
		push_error("sobrou algo da Magia Numeral")
	if game.grave.size() != state.discard.size() or game.grave.size() != 3 + total:
		push_error("o Cemiterio nao bate: %d e %d" % [game.grave.size(), state.discard.size()])
	while game._deals.is_empty():
		await get_tree().process_frame
	await _until_strategy()
	mark("turno")
	check()
	var limit := PlayerState.BASE_HAND_LIMIT + total
	var row: Array = game.hand if from == 0 else game.foe_hand
	if ps.hand_limit() != limit or ps.hand.size() != limit or row.size() != limit or not game._held.is_empty():
		push_error("a mao nao encheu ate %d: %s" % [limit, [ps.hand_limit(), ps.hand.size(), row.size()]])
	await wait(0.6)
	print("CONFERE")
	get_tree().quit()


## O contador do Mosqueteiro: sobe com as cartas que caem no Cemiterio e, na virada do turno, perde as do turno mais velho.
func contador() -> void:
	finger.visible = false
	await _until_strategy()
	var from := int(args.get("de", "1"))
	var kind: String = args.get("qual", "q")
	var state: MatchState = game.engine.state
	state.players[0].character = "mosqueteiro" if from == 0 else "mago"
	refill(game, [2, 11, 6, 10, 1, 8] if from == 1 else [11, 3, 6, 1, 8, 10])
	rig(game.engine, 1, [11, 5, 10, 2, 3, 12, 4, 1] if from == 1 else [5, 2, 7, 9, 1, 3, 4, 8])
	_seat(9, 1 - from, 1, false)
	_seat(7, 1 - from, 2, false)
	var me: PlayerState = state.players[from]
	var foe: PlayerState = state.players[1 - from]
	var before: PackedStringArray = args.get("antes", "0,1,2").split(",")  # neste turno, no anterior e ha dois
	for i in 3:
		me.spell_discards[i] = int(before[i])
	var sum := func() -> int: return me.spell_discards[0] + me.spell_discards[1] + me.spell_discards[2]
	var drum: Rounds = game.rounds[from]
	while drum.said != sum.call() or drum.t <= drum._drawn:
		await get_tree().process_frame
	if not drum.visible or game.rounds[1 - from].visible:
		push_error("o contador nao e so do Mosqueteiro")
	await wait(0.4)
	mark("magia")
	var was: int = sum.call()
	var magic: CardData = me.hand.filter(func(c): return c.rank == (CardData.QUEEN if kind == "q" else CardData.JACK))[0]
	var spends := me.hand.filter(func(c): return c.is_numeral()).slice(0, 3 if kind == "q" else 1)
	var ids := func(c: CardData) -> int: return c.id
	var action := {"type": "magic", "player": from, "card": magic.id, "cards": spends.map(ids)}
	if kind == "q":
		action.reveals = [foe.hand[-1].id, foe.hand[0].id]
	var stopped: bool = args.get("modo", "") == "reage"
	if stopped:
		game.engine.config.reactions = 1
		_counter_soon()
	var highest := [0]
	var spy := func() -> void:
		highest[0] = maxi(highest[0], drum.said)
		if game._spell is Voice and drum.said != was:
			push_error("o contador subiu antes do efeito")
	get_tree().process_frame.connect(spy)
	if from == 1 and kind == "q":
		await game.foe_bursts(action)
	elif from == 1:
		await game.foe_covers(action)
	else:
		var mine := func(id: int) -> Card: return game.hand.filter(func(c): return c.id == id)[0]
		var spent: Array[Card] = []
		for id: int in action.cards:
			spent.append(mine.call(id))
		if kind == "q":
			await game._burst(action, mine.call(magic.id), spent, [game.foe_hand[-1], game.foe_hand[0]] as Array[Card])
		else:
			await game._cover(action, mine.call(magic.id), spent[0])
	await wait(0.5)
	mark("subiu")
	var now := was + (0 if stopped else spends.size())
	if drum.said != now or sum.call() != now or highest[0] != now:
		push_error("o contador nao bate depois da magia: %s" % [[drum.said, sum.call(), now, highest[0]]])
	if args.has("combate"):
		game.script_ranks["picks"] = [1, 0, 2]
		_seat(5, from, 1, false)
		await _to_combat(0)
		mark("combate")
		var round_: int = game.turn
		while game.turn == round_:
			if game.phase == game.Phase.PICK:
				await _tap(_slot_point(1))
				finger.visible = false
				await wait(0.2)
				if game.phase == game.Phase.PICK and game.b_ready.enabled:
					game.b_ready.press()
			await get_tree().process_frame
	else:
		await wait(0.3)
		for ps in state.players:  # vira o turno sem jogar o combate
			for slot in ps.field:
				slot.clear()
		game.engine._start_next_turn()
		mark("vira")
		if drum.said != now:
			push_error("o contador caiu antes da tela virar o turno")
		await game._end_turn()
	await _until_strategy()
	await wait(0.4)
	mark("caiu")
	if drum.said != sum.call() or sum.call() != now - int(before[2]):
		push_error("o contador nao bate depois do turno: %s" % [[drum.said, sum.call(), now]])
	print("CONFERE")
	get_tree().quit()


func _vagas() -> int:
	return game.get_children().filter(func(n: Node) -> bool: return (n is Ricochet or n is Winged) and n._gone == 0.0).size()


## Responde a magia dele com o J, assim que a janela abre.
func _counter_soon() -> void:
	while not (game._spell is Voice and not game._spell.options.is_empty()):
		await get_tree().process_frame
	await wait(0.6)
	var c: Card = game._spell.options[0]
	game.press(game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0)))
	game.release(game.press_pos)


## O J, o K e a Magia Numeral do Anjo com a partida andando: quem decide usar e a IA dele.
func anjo() -> void:
	finger.visible = false
	await _until_strategy()
	var which: String = args.get("qual", "j")
	var mode: String = args.get("modo", "")
	var state: MatchState = game.engine.state
	var ps := state.players[1]
	var twice := mode == "duplo"
	var bad := func(what: String) -> void: push_error("%s: %s" % [which, what])
	refill(game, [2, 12, 6, 10, 1, 8, 4, 3])
	if mode == "reage":
		game.engine.config.reactions = 1
		_counter_soon()
	var since: int = game.engine.events.size()
	var got := func(type: String) -> int: return game.engine.events.slice(since).filter(func(e: Dictionary) -> bool: return e.type == type and int(e.player) == 1).size()
	if which == "numeral":
		_table_for(1, [2, 6, 2, 9, 2, 8, 11, 4], [5, 11, 6, 4])
		await wait(0.5)
		mark("magia")
		game._opponent()
		while got.call("numeral_cast") == 0:
			await get_tree().process_frame
		while game._deals.is_empty():
			await get_tree().process_frame
		game.script_ranks = {"hold": true}
		mark("compra")
		await _until_strategy()
		check()
		if ps.hand_limit() != 9 or ps.hand.size() != 9 or game.panels[1].hand != 9:
			bad.call("a mao dele nao encheu ate 9")
		if game.foe_hand.any(func(c: Card) -> bool: return not c.visible) or game.grave.size() != 3 or game.numeral.busy or not game._held.is_empty():
			bad.call("sobrou algo da Magia Numeral")
		await wait(0.6)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	if which == "j":
		# Turno seguinte: faltam cartas nas duas maos, e as regras voltam para a Compra.
		rig(game.engine, 1, [10, 3, 6, 10 if twice else 7, 1, 8, 4, 2])
		for p in 2:
			for i in 2:
				state.discard.append(state.players[p].hand.pop_back())
			state.players[p].ready = false
		for i in 2:
			game.hand.pop_back().queue_free()
			game.foe_hand.pop_back().queue_free()
		game._sync()
		await wait(0.6)
		state.phase = MatchState.Phase.DRAW
		game.phase = game.Phase.BUSY
		game._update_ready()
		game.script_ranks = {"decide": func() -> Dictionary: return {"type": "ready"}}  # so interessa a Compra
		mark("magia")
		game._draw_phase(0.4)
		await _until_strategy()
		game.script_ranks = {"hold": true}
		game._round += 1
		mark("fim")
		check()
		if got.call("ace_fetched") != (0 if mode == "reage" else 2 if twice else 1) or ps.hand.any(func(c: CardData) -> bool: return c.rank == CardData.JACK) and mode != "reage":
			bad.call("o As nao veio")
		if game.foe_hand.any(func(c: Card) -> bool: return not c.visible or c.id < 0 and not c.concealed):
			bad.call("a carta nova dele aparece")
		if state.players.any(func(p: PlayerState) -> bool: return p.hand.size() != p.hand_limit()):
			bad.call("alguem comecou a Estrategia sem a mao cheia")
		await wait(0.8)
	elif which == "q":
		var onde: String = args.get("alvo", "mao")
		var presa: String = args.get("presa", "magia")
		var campo := onde == "campo"
		var magia := presa == "magia"
		refill(game, [10 if magia else 8, 11, 12, 1, 2, 3, 4, 5])
		rig(game.engine, 1, [11, 11, 1, 2, 3, 4, 5, 6] if twice else [11, 1, 2, 3, 4, 5, 6, 7])
		var reforco: Card = null
		if campo:
			_seat(7, 0, 1, false)
			reforco = _seat(6, 0, 1, false, true)
		var alvos: Array[Card] = []
		if campo:
			alvos.append(game.field[0][1])
			if twice:
				alvos.append(game.hand[0])
		else:
			alvos.append(game.hand[0])
			if twice:
				alvos.append(game.hand[1])
		var canto := {}
		for c: Card in alvos:
			if c in game.hand:
				canto[c] = game.hand.find(c)
		await wait(0.6)
		mark("magia")
		game._opponent()
		if not await _bordas_until(which, func() -> bool: return ps.ready, 40000, "a IA dele nao ficou pronta"):
			get_tree().quit()
			return
		mark("fim")
		if not await _bordas_until(which, func() -> bool: return game._spell == null and game._held.is_empty(), 12000, "a magia do Q nao terminou"):
			get_tree().quit()
			return
		for i in 3:
			await get_tree().process_frame
		var revs: Array = game.engine.events.slice(since).filter(func(e: Dictionary) -> bool: return e.type == "cards_revealed" and int(e.player) == 0)
		var esperadas := 0 if mode == "reage" else alvos.size()
		if revs.size() != esperadas:
			bad.call("o Q revelou %d cartas, e nao %d" % [revs.size(), esperadas])
		for i in mini(revs.size(), alvos.size()):
			var rec: Dictionary = revs[i]
			var id := int(rec.cards[0].id)
			var alvo: Card = alvos[i]
			if id != alvo.id:
				bad.call("o Q numero %d miro a carta errada" % (i + 1))
			var dado: CardData = state.players[0].find_in_hand(id)
			if dado == null:
				for slot: FieldSlot in state.players[0].field:
					if slot.main != null and slot.main.id == id:
						dado = slot.main
			var trancada: bool = dado != null and (dado.is_magic() or dado.is_joker())
			if bool(rec.get("locked", false)) != trancada:
				bad.call("o trancamento do alvo %d esta errado" % (i + 1))
		for c: Card in alvos:
			if not c.visible:
				bad.call("o alvo do Q sumiu da tela")
			if canto.has(c):
				if game.hand.find(c) != int(canto[c]):
					bad.call("o alvo do Q saiu do lugar na mao")
			elif game.field[0][1] != c or not c.is_in_group("field") or c.global_position.distance_to(game.slot_xf(0, 1, false, true).origin) > 0.05:
				bad.call("o alvo do Q saiu do slot 1")
			if mode == "reage":
				if c.revealed or (campo and not c.concealed):
					bad.call("o alvo anulado apareceu")
			elif not c.revealed or c.concealed:
				bad.call("o alvo do Q nao ficou revelado")
		for row: Array in [game.hand, game.field[0], game.extra[0]]:
			for c: Card in row:
				if c != null and not alvos.has(c) and c.revealed:
					bad.call("outra carta sua ficou revelada")
		if campo and (reforco == null or game.extra[0][1] != reforco or not reforco.is_in_group("field")):
			bad.call("o reforco saiu do slot 1")
		if mode != "reage":
			for i in mini(revs.size(), alvos.size()):
				var alvo_selo: Card = alvos[i]
				var selos: Array[int] = game.keywords._worn.get(alvo_selo, {}).get("words", [] as Array[int])
				var trancado_ev: bool = bool(revs[i].get("locked", false))
				if not selos.has(Keywords.REVEALED) or selos.has(Keywords.LOCKED) != trancado_ev:
					bad.call("o selo do alvo %d esta errado: %s" % [i + 1, selos])
		if magia and onde == "mao" and mode != "reage":
			await _tap(_hand_point(10))
			if game.selected != null or game.dragging != null or game.toast.text != "Trancada até a próxima Compra":
				bad.call("o J trancado nao foi recusado: %s" % game.toast.text)
		check()
		await wait(0.8)
	else:
		rig(game.engine, 1, [5, 12, 3, 12 if twice else 7, 1, 8, 4, 2])
		_seat(9, 1, 1, false)
		_seat(6, 1, 1, false, true)
		_seat(7, 0, 1, false)
		await wait(0.6)
		mark("magia")
		var most := 0
		game._opponent()
		while not ps.ready:
			most = maxi(most, _vagas())
			await get_tree().process_frame
		mark("fim")
		if _vagas() != 0:
			bad.call("a vaga ficou na mesa")
		if most != (0 if mode == "reage" else 1) or got.call("horizontal_limit_raised") != (0 if mode == "reage" else 2 if twice else 1):
			bad.call("a vaga nao apareceu, ou apareceu demais: %d" % most)
		if ps.horizontal_count() != game.engine.max_horizontals(1):
			bad.call("ele nao usou a vaga")
		check()
		await wait(0.8)
	if not game._held.is_empty() or game._spell != null or game.grave.size() != got.call("magic_cast") + got.call("magic_countered") + (1 if mode == "reage" else 0):
		bad.call("a tela nao bate com as regras: %s" % [[game._held, game._spell, game.grave.size()]])
	print("CONFERE")
	get_tree().quit()


## As bordas das magias do Anjo, com a IA dele jogando: o que nao pode vazar no meio de cada uma.
func bordas() -> void:
	finger.visible = false
	var which: String = args.get("qual", "susto")
	var bad := func(what: String) -> void: push_error("%s: %s" % [which, what])
	if not await _bordas_until(which, func() -> bool: return game.phase == game.Phase.STRATEGY):
		return
	if which == "susto":
		# A mao do anjo() traz o K (face 12); a Rainha (face 11) e quem acende a troca aqui.
		refill(game, [2, 11, 6, 10, 1, 8, 4, 3])
		rig(game.engine, 1, [5, 12, 3, 7, 1, 8, 4, 2])
		_seat(9, 1, 1, false)
		_seat(6, 1, 1, false, true)
		_seat(7, 0, 1, false)
		await wait(0.6)
		mark("magia")
		game._opponent()
		if not await _bordas_until(which, func() -> bool: return game._spell is Winged):
			return
		var prey: Card = game._prey_at(game.rig.unproject_position(game.foe_hand[0].global_position))
		if prey != null:
			bad.call("a primeira carta do leque ainda e alvo: %s" % [prey])
		var queen: Card = game.hand.filter(func(c: Card) -> bool: return c != null and c.rank == 11)[0]
		var numeral: Card = game.hand.filter(func(c: Card) -> bool: return c != null and c != queen and c.playable())[0]
		var slot := 0
		while slot < 3 and game.field[0][slot] != null:
			slot += 1
		var during: int = game._flying
		game._raise_queen(queen)
		game._try_place(numeral, slot)
		var kept: bool = game.selected == queen
		var flown: bool = game._flying > during
		var landed := false
		var cast_seen := false
		var flagged := false
		var raised := false
		var until: int = int(game._time * 1000.0) + 12000
		while game._spell is Winged:
			if int(game._time * 1000.0) >= until:
				push_error("%s: tempo esgotado" % which)
				get_tree().quit()
				return
			var clip: String = str(game.enemy._anim.current_animation)
			if clip == "magic_k":
				cast_seen = true
			elif cast_seen and clip == "react" and not flagged:
				flagged = true
				bad.call("o Susto cortou o gesto do K")
			if game._flying > during:
				flown = true
			elif flown and not landed:
				landed = true
				if not kept and not raised:
					raised = true
					game._raise_queen(queen)  # o arremesso a desmarcou: ela sobe depois que a carta pousa
			await get_tree().process_frame
		if not landed:
			bad.call("a carta nao pousou durante o primeiro K")
		if not await _bordas_until(which, func() -> bool: return game._spell == null):
			return
		for i in 3:
			await get_tree().process_frame
		if game.selected == queen and game._lit.is_empty():
			bad.call("a Rainha ficou escolhida sem carta para trocar")
		if game.toast.text == "Nada para trocar agora":
			bad.call("o aviso disse que nao ha troca")
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "aberta":
		_table_for(1, [2, 6, 2, 9, 2, 8, 11, 4], [5, 11, 6, 4])
		var three: Array = game.engine.numeral_cards(1)
		var shown: Array = []
		for i in [0, 2]:
			var card: CardData = three[i]
			card.revealed = true
			var c: Card = game._foe_card(card.id)
			game._unmask(c, card)
			c.revealed = true
			c.conceal(false)
			shown.append(c)
		await wait(0.5)
		mark("magia")
		game._opponent()
		var trio: Array = []
		var pre := {}
		var faces: Array = []
		var t0 := 0
		var started := false
		var limit: int = int(game._time * 1000.0) + 12000
		while true:
			await get_tree().process_frame
			var now := int(game._time * 1000.0)
			if not started:
				if not game.numeral.busy:
					if now >= limit:
						push_error("%s: tempo esgotado" % which)
						get_tree().quit()
						return
					pre.clear()
					for c: Card in game.foe_hand:
						pre[c] = [int(signf(c.global_transform.basis.z.dot(game.rig.goal.basis.z))), c.global_position]
					continue
				started = true
				t0 = now
				trio = game.numeral.nines.duplicate()
				if trio.size() != 3:
					bad.call("a Magia Numeral nao tem tres cartas na tela: %d" % trio.size())
					mark("fim")
					print("CONFERE")
					get_tree().quit()
					return
			var signs: Array = []
			var pos: Array = []
			for c: Card in trio:
				signs.append(int(signf(c.global_transform.basis.z.dot(game.rig.goal.basis.z))))
				pos.append(c.global_position)
			faces.append({"ms": now - t0, "sign": signs, "pos": pos})
			if now - t0 >= 400:
				break
		var hidden := 0
		for i in trio.size():
			if not shown.has(trio[i]):
				hidden = i
		var revealed: Array = []
		for i in trio.size():
			if i != hidden:
				revealed.append(i)
		var first: Array = faces[0]["sign"]
		var last: Array = faces[faces.size() - 1]["sign"]
		for i: int in revealed:
			var base: int = first[i]
			for s: Dictionary in faces:
				if s["ms"] <= 360 and s["sign"][i] != base:
					bad.call("a carta %d revelada mudou de sinal: em %d ms %s, posicao %s (era %s)" % [i, s["ms"], s["sign"][i], s["pos"][i], base])
					break
		var pre_hidden: int = pre[trio[hidden]][0] if pre.has(trio[hidden]) else 0
		var start_sign := 0
		var start_ms := 0
		var start_pos := Vector3.ZERO
		var turned := false
		for s: Dictionary in faces:
			if s["sign"][hidden] != pre_hidden:
				start_sign = s["sign"][hidden]
				start_ms = s["ms"]
				start_pos = s["pos"][hidden]
				turned = true
				break
		if not turned:
			start_sign = first[hidden]
			start_ms = faces[0]["ms"]
			start_pos = faces[0]["pos"][hidden]
		var shown_sign := 0
		for i: int in revealed:
			if first[i] != 0:
				shown_sign = first[i]
		if start_sign * shown_sign >= 0:
			bad.call("a carta oculta nao comecou com o sinal oposto: em %d ms %s, posicao %s (as reveladas %s)" % [start_ms, start_sign, start_pos, shown_sign])
		var end_ms: int = faces[faces.size() - 1]["ms"]
		var end_pos: Vector3 = faces[faces.size() - 1]["pos"][hidden]
		if last[hidden] * shown_sign <= 0:
			bad.call("a carta oculta nao terminou com o sinal das reveladas: em %d ms %s, posicao %s (as reveladas %s)" % [end_ms, last[hidden], end_pos, shown_sign])
		var printed: Array = first.duplicate()
		printed[hidden] = start_sign
		print("FACES %s %s" % [printed, last])
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "rei_aberto":
		refill(game, [2, 12, 6, 10, 1, 8, 4, 3])
		rig(game.engine, 1, [5, 12, 3, 7, 1, 8, 4, 2])
		_seat(9, 1, 1, false)
		_seat(6, 1, 1, false, true)
		_seat(7, 0, 1, false)
		var kdata: CardData = game.engine.state.players[1].hand.filter(func(c: CardData) -> bool: return c.rank == CardData.KING)[0]
		kdata.revealed = true
		var kcard: Card = game._foe_card(kdata.id)
		game._unmask(kcard, kdata)
		kcard.revealed = true
		kcard.conceal(false)
		await wait(0.6)
		mark("magia")
		game._opponent()
		var faces: Array = []
		var before := {}
		var t0 := 0
		var started := false
		var limit: int = int(game._time * 1000.0) + 12000
		while true:
			await get_tree().process_frame
			var now := int(game._time * 1000.0)
			var sign_now := int(signf(kcard.global_transform.basis.z.dot(game.rig.goal.basis.z)))
			if not started:
				if not (game._spell is Voice):
					if now >= limit:
						push_error("%s: tempo esgotado" % which)
						get_tree().quit()
						return
					before = {"ms": 0, "sign": sign_now, "pos": kcard.global_position}
					continue
				started = true
				t0 = now
				if not before.is_empty():
					faces.append(before)
				faces.append({"ms": 0, "sign": sign_now, "pos": kcard.global_position})
			else:
				faces.append({"ms": now - t0, "sign": sign_now, "pos": kcard.global_position})
				if now - t0 >= 400:
					break
		var first_sign: int = faces[0]["sign"]
		var last_sign: int = faces[faces.size() - 1]["sign"]
		var changed := false
		for s: Dictionary in faces:
			if s["sign"] != first_sign and not changed:
				changed = true
				bad.call("o K revelado mudou de sinal: em %d ms %s, posicao %s (era %s)" % [s["ms"], s["sign"], s["pos"], first_sign])
		print("FACES %s %s" % [[first_sign], [last_sign]])
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "pular":
		refill(game, [2, 12, 6, 7, 1, 10, 4, 3])
		_seat(6, 0, 1, false)
		for s in 3:
			_seat(3 + s, 1, s, false)
		game.script_ranks["picks"] = [0, 1, 2]
		game.pace = Pace.WAIT
		await wait(0.4)
		mark("magia")
		await _to_combat(0)
		if not await _bordas_until(which, func() -> bool: return game.phase == game.Phase.PICK and game._spell == null):
			return
		game.open_glossary(true)
		game.pace = Pace.SKIP
		await wait(1.0)
		if game.phase != game.Phase.PICK or not game.glossary.visible:
			bad.call("o glossario nao segurou o Pular: fase %d, aberto %s" % [game.phase, game.glossary.visible])
		game.open_glossary(false)
		await _bordas_until(which, func() -> bool: return game.phase != game.Phase.PICK, 2000, "o combate nao saiu da escolha em 2 s")
		if not game.holder.visible or not game.panels[0].visible or not game.b_ready.visible:
			bad.call("a interface ficou escondida: %s" % [[game.holder.visible, game.panels[0].visible, game.b_ready.visible]])
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "amostra":
		refill(game, [2, 12, 6, 10, 1, 8, 4, 3])
		rig(game.engine, 1, [5, 6, 7, 8, 9, 1, 2, 3])
		await wait(0.6)
		mark("magia")
		game._opponent()
		if not await _bordas_until(which, func() -> bool: return game.enemy.throwing()):
			return
		game._windup(0, 0)
		var held_flagged := false
		var clip_over := false
		var over_ms := 0
		var limit: int = int(game._time * 1000.0) + 12000
		var attacked := false
		while not attacked:
			if int(game._time * 1000.0) >= limit:
				push_error("%s: tempo esgotado" % which)
				get_tree().quit()
				return
			var clip: String = str(game.enemy._anim.current_animation)
			if clip == "attack":
				attacked = true
				if game.enemy._held != null and not held_flagged:
					held_flagged = true
					bad.call("o ataque comecou com a carta ainda na mao")
				break
			if not game.enemy.throwing():
				if not clip_over:
					clip_over = true
					over_ms = int(game._time * 1000.0)
				elif int(game._time * 1000.0) - over_ms >= 2000:
					bad.call("o ataque nao comecou em 2 s depois do lancamento")
					break
			await get_tree().process_frame
		await wait(0.3)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "facho":
		refill(game, [10, 11, 12, 1, 2, 3, 4, 5])
		rig(game.engine, 1, [11, 1, 2, 3, 4, 5, 6, 7])
		var alvo: Card = _seat(7, 0, 1, false)
		await wait(0.6)
		mark("magia")
		game._opponent()
		if not await _bordas_until(which, func() -> bool: return game._spell is Beam):
			return
		var nums: Array = game.hand.filter(func(c: Card) -> bool: return c.playable())
		var one: Card = nums[0]
		var two: Card = nums[1]
		var voando: int = game._flying
		game._try_place(one, 0)
		if game.engine.state.players[0].field[0].main == null or game.engine.state.players[0].field[0].main.id != one.id:
			bad.call("a numeral do slot 0 nao foi aceita")
		if not await _bordas_until(which, func() -> bool: return one.is_in_group("field") and game.field[0][0] == one and game._flying <= voando, 12000, "a numeral nao pousou no slot 0"):
			get_tree().quit()
			return
		if not await _bordas_until(which, func() -> bool: return game._held.has(alvo), 12000, "o alvo nao foi levantado no facho"):
			get_tree().quit()
			return
		game._try_place(two, 1)
		if not game.hand.has(two) or not game.engine.state.players[0].field[1].horizontals.is_empty() or game.extra[0][1] != null:
			bad.call("o reforco entrou no slot 1 com a carta levantada")
		if not await _bordas_until(which, func() -> bool: return game._spell == null, 12000, "o facho nao terminou"):
			get_tree().quit()
			return
		if not alvo.revealed or alvo.concealed or game.field[0][1] != alvo or not alvo.is_in_group("field") or alvo.global_position.distance_to(game.slot_xf(0, 1, false, true).origin) > 0.05:
			bad.call("o alvo do facho nao ficou revelado no slot 1")
		if alvo.front != Card.ON_TABLE:
			bad.call("o alvo do facho nao ficou deitado no slot 1: %s" % alvo.front)
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "tranca":
		refill(game, [12, 10, 1, 2, 3, 4, 5, 6])
		rig(game.engine, 1, [11, 11, 1, 2, 3, 4, 5, 6])
		var state: MatchState = game.engine.state
		var ps := state.players[1]
		var kcard: Card = game.hand[0]
		var jcard: Card = game.hand[1]
		await wait(0.6)
		mark("magia")
		var since: int = game.engine.events.size()
		game._opponent()
		if not await _bordas_until(which, func() -> bool: return game.engine.events.slice(since).filter(func(e: Dictionary) -> bool: return e.type == "cards_revealed" and int(e.player) == 0).size() >= 2 and game._spell == null, 30000, "os dois Qs dele nao terminaram"):
			get_tree().quit()
			return
		_seat(8, 0, 1, false)
		if not await _bordas_until(which, func() -> bool: return ps.ready and not game._acting, 40000, "a IA dele nao terminou a Estrategia"):
			get_tree().quit()
			return
		var tem_reforco := false
		for s in 3:
			if game.field[1][s] != null and game.extra[1][s] != null:
				tem_reforco = true
		if not tem_reforco:
			for s in 3:
				if game.field[1][s] != null and game.extra[1][s] == null:
					_seat(8, 1, s, false, true)
					tem_reforco = true
					break
		if not tem_reforco:
			bad.call("nao ha reforco dele na mesa para o K")
		game.toast.text = ""
		await _tap(_hand_point(12))
		if game.toast.text != "Trancada até a próxima Compra" or game.selected != null or game.dragging != null:
			bad.call("o K trancado nao foi recusado na Estrategia")
		game.toast.text = ""
		await _tap(_hand_point(10))
		if game.toast.text != "Trancada até a próxima Compra" or game.selected != null or game.dragging != null:
			bad.call("o J trancado nao foi recusado na Estrategia")
		game.script_ranks = {"hold": true}
		await _to_combat(0)
		await _until_pick()
		mark("combate")
		game.toast.text = ""
		await _tap(_hand_point(12))
		if game.toast.text != "Trancada até a próxima Compra" or game.selected != null or not game._lit.is_empty():
			bad.call("o K trancado nao foi recusado no Combate")
		game.pace = Pace.SKIP
		if not await _bordas_until(which, func() -> bool: return game.phase == game.Phase.STRATEGY, 40000, "o turno nao voltou para a Estrategia"):
			get_tree().quit()
			return
		for i in 3:
			await get_tree().process_frame
		var agora_k: CardData = state.players[0].find_in_hand(kcard.id)
		var agora_j: CardData = state.players[0].find_in_hand(jcard.id)
		if agora_k == null or agora_j == null or agora_k.locked or agora_j.locked:
			bad.call("o K ou o J continuou trancado no motor")
		for c: Card in [kcard, jcard]:
			var selos: Array[int] = game.keywords._worn.get(c, {}).get("words", [] as Array[int])
			if not selos.has(Keywords.REVEALED) or selos.has(Keywords.LOCKED):
				bad.call("o selo do K ou do J nao voltou ao normal")
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "facho_menu":
		refill(game, [10, 11, 12, 1, 2, 3, 4, 5])
		rig(game.engine, 1, [11, 1, 2, 3, 4, 5, 6, 7])
		await wait(0.6)
		mark("magia")
		game._opponent()
		if not await _bordas_until(which, func() -> bool: return game._spell is Beam, 40000, "o Q dele nao virou facho"):
			get_tree().quit()
			return
		game.open_glossary(true)
		if game.glossary.visible or not game.holder.visible:
			bad.call("o glossario abriu no meio do facho: %s" % [[game.glossary.visible, game.holder.visible]])
		if not await _bordas_until(which, func() -> bool: return game.phase == game.Phase.STRATEGY and game.engine.state.players[1].ready and game._spell == null and game._held.is_empty() and not game._acting and game._flying == 0, 40000, "a Estrategia nao ficou esperando por voce"):
			get_tree().quit()
			return
		game.open_glossary(true)
		if not game.glossary.visible:
			bad.call("o glossario nao abriu quando a Estrategia espera por voce")
		game.open_glossary(false)
		if game.glossary.visible:
			bad.call("o glossario nao fechou")
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "facho_reage":
		game.engine.config.reactions = 1
		refill(game, [11, 10, 12, 1, 2, 3, 4, 5])
		rig(game.engine, 1, [11, 1, 2, 3, 4, 5, 6, 7])
		var q: Card = game.hand[0]
		await wait(0.6)
		mark("magia")
		var since: int = game.engine.events.size()
		game._opponent()
		if not await _bordas_until(which, func() -> bool: return game._spell is Voice and not game._spell.options.is_empty(), 40000, "a janela de reacao do Q nao abriu"):
			get_tree().quit()
			return
		var voice: Voice = game._spell as Voice
		await _glide(_hand_point(11), 0.32)
		game.press(finger.position)
		_let_go()
		if not await _bordas_until(which, func() -> bool: return voice.answer == q, 12000, "o toque no Q nao abriu a resposta"):
			get_tree().quit()
			return
		await get_tree().process_frame
		var frente := [true]
		var manteve := func() -> bool:
			if voice.answer == q and q.front != 99.0:
				frente[0] = false
				return true
			return voice.answer == null
		if not await _bordas_until(which, manteve, 12000, "o corte do Q nao terminou"):
			get_tree().quit()
			return
		if not frente[0]:
			bad.call("o Q mudou de frente durante o corte: %s" % q.front)
		if not await _bordas_until(which, func() -> bool: return game._spell == null and game._held.is_empty(), 12000, "a reacao do Q nao terminou"):
			get_tree().quit()
			return
		var evs: Array = game.engine.events.slice(since)
		if not evs.filter(func(e: Dictionary) -> bool: return e.type == "cards_revealed").is_empty():
			bad.call("o Q anulado ainda revelou uma carta")
		if evs.filter(func(e: Dictionary) -> bool: return e.type == "magic_countered" and int(e.player) == 0).size() != 1:
			bad.call("o Q nao foi anulado por voce")
		if game.hand.has(q) or game.engine.state.players[0].find_in_hand(q.id) != null:
			bad.call("o Q continuou na mao")
		if not game._held.is_empty() or game._spell != null:
			bad.call("sobrou algo da reacao do Q")
		for c: Card in game.hand:
			var contorno: Variant = c._mats[0].get_shader_parameter("prey")
			if contorno != null and contorno is Color and (contorno as Color).a != 0.0:
				bad.call("sobrou o contorno de alvo na carta da mao: %s" % [contorno])
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "dama_solta":
		game.engine.config.reactions = 1
		refill(game, [11, 10, 1, 2, 3, 4, 5, 6])
		rig(game.engine, 1, [11, 1, 2, 3, 4, 5, 6, 7])
		var q: Card = game.hand[0]
		var qdata: CardData = game.engine.state.players[0].find_in_hand(q.id)
		qdata.revealed = true
		q.revealed = true
		if not await _bordas_until(which, func() -> bool: return game.keywords.has(q), 12000, "o selo da Q nao apareceu"):
			get_tree().quit()
			return
		await wait(0.6)
		mark("magia")
		var point: Vector2 = _hand_point(11)
		game.press(point)
		game.drag(point + Vector2(30, 0))  # o dedo anda um pouco: parado, abriria a explicacao dos selos
		game._opponent()
		if not await _bordas_until(which, func() -> bool: return game._spell is Voice, 40000, "a Visao Celestial dele nao comecou"):
			get_tree().quit()
			return
		game.release(point)
		if game.selected != null:
			bad.call("a Q ficou escolhida depois de soltar o toque: %s" % game.selected)
		if not await _bordas_until(which, func() -> bool: return game._spell is Voice and not game._spell.options.is_empty(), 12000, "a janela de reacao do Q nao abriu depois do toque"):
			get_tree().quit()
			return
		await _tap(_hand_point(11))
		if not await _bordas_until(which, func() -> bool: return game.phase == game.Phase.STRATEGY and game.engine.state.players[1].ready and game._spell == null and game._held.is_empty() and not game._acting and game._flying == 0, 40000, "a Estrategia nao ficou esperando por voce depois da reacao"):
			get_tree().quit()
			return
		if game.selected != null:
			bad.call("a Q ficou escolhida depois da reacao: %s" % game.selected)
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "selo_cemiterio":
		refill(game, [2, 11, 6, 7, 1, 11, 4, 3])
		rig(game.engine, 1, [5, 11, 2, 9, 3, 1, 4, 6])
		var theirs := _seat(9, 1, 1, true)
		var q: Card = game.hand.filter(func(c: Card) -> bool: return c.rank == 11)[0]
		var qdata: CardData = game.engine.state.players[0].find_in_hand(q.id)
		qdata.revealed = true
		q.revealed = true
		if not await _bordas_until(which, func() -> bool: return game.keywords.has(q), 12000, "o selo da Q nao apareceu"):
			get_tree().quit()
			return
		await wait(0.6)
		mark("magia")
		await _tap(_hand_point(11))
		await wait(0.4)
		await _tap(_hand_point(1))
		await wait(0.4)
		await _tap(game.rig.unproject_position(theirs.global_position))
		if not await _bordas_until(which, func() -> bool: return game.grave.has(q), 12000, "o Q nao foi para o Cemiterio"):
			get_tree().quit()
			return
		for i in 5:
			await get_tree().process_frame
		if not q._seals.is_empty():
			bad.call("o selo do Q ficou no Cemiterio: %s" % [q._seals])
		if not await _bordas_until(which, func() -> bool: return game._spell == null and game._held.is_empty(), 12000, "a Substituicao Arcana nao terminou"):
			get_tree().quit()
			return
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	elif which == "selo_cemiterio_rei":
		refill(game, [2, 12, 6, 7, 1, 10, 4, 3])
		rig(game.engine, 1, [5, 12, 2, 9, 3, 10, 4, 6])
		_seat(8, 0, 1, false)
		_seat(6, 1, 1, false)
		_seat(4, 1, 0, false)
		var extra := _seat(3, 1, 1, false, true)
		var k: Card = game.hand.filter(func(c: Card) -> bool: return c.rank == 12)[0]
		var kdata: CardData = game.engine.state.players[0].find_in_hand(k.id)
		kdata.revealed = true
		k.revealed = true
		if not await _bordas_until(which, func() -> bool: return game.keywords.has(k), 12000, "o selo do K nao apareceu"):
			get_tree().quit()
			return
		game.script_ranks["picks"] = [1, 0, 2]
		await wait(0.6)
		await _to_combat(0)
		await _until_pick()
		await wait(0.9)
		mark("magia")
		var at: Vector2 = game.rig.unproject_position(extra.global_position)
		await _tap(_hand_point(12))
		await wait(0.5)
		await _tap(at)
		if not await _bordas_until(which, func() -> bool: return game.grave.has(k), 15000, "o K nao foi para o Cemiterio"):
			get_tree().quit()
			return
		for i in 5:
			await get_tree().process_frame
		if not k._seals.is_empty():
			bad.call("o selo do K ficou no Cemiterio: %s" % [k._seals])
		if not await _bordas_until(which, func() -> bool: return game._spell == null and game._held.is_empty(), 12000, "o Enxame nao terminou"):
			get_tree().quit()
			return
		await wait(0.4)
		mark("fim")
		print("CONFERE")
		get_tree().quit()
		return
	else:
		bad.call("qual desconhecido")
		get_tree().quit()


## Espera a condicao; sem ela em 12 s (ou no limite dado), avisa e fecha o jogo se for o prazo padrao.
func _bordas_until(which: String, cond: Callable, limit := 12000, what := "tempo esgotado") -> bool:
	var until: int = int(game._time * 1000.0) + limit
	while not cond.call():
		if int(game._time * 1000.0) >= until:
			push_error("%s: %s" % [which, what])
			if what == "tempo esgotado":
				get_tree().quit()
			return false
		await get_tree().process_frame
	return true


func rei_dela() -> void:
	await _until_strategy()
	refill(game, [2, 12, 6, 7, 1, 10, 4, 3])
	rig(game.engine, 1, [5, 12, 2, 9, 3, 10, 4, 6])
	_seat(6, 0, 1, false)
	_seat(3, 0, 1, false, true)
	_seat(8, 1, 1, false)
	var rows := {}
	_orbiting(rows)
	await _to_combat(1)
	while game._spell == null:
		await get_tree().process_frame
	mark("anuncio")
	if args.has("reage"):
		while not (game._spell is Voice and not game._spell.options.is_empty()):
			await get_tree().process_frame
		await wait(0.7)
		await _tap(_hand_point(12))
	while not game._spell is Swarm and game.grave.size() < 2:
		await get_tree().process_frame
	mark("enxame")
	await _until_pick()
	if game.grave.size() != 2 or (game.extra[0][1] == null) == args.has("reage"):
		push_error("o K dela deu errado")
	check()
	await wait(0.8)
	mark("lutar")
	await _push(game.b_ready)
	await wait(4.0)
	_store(rows)


## Tres combates com uma carta so: pausado, escolhendo o slot e pulando. As trocas sao feitas com o jogo parado.
func ritmo() -> void:
	await _until_strategy()
	refill(game, [2, 12, 6, 7, 1, 10, 4, 3])
	_seat(6, 0, 1, false)
	for s in 3:
		_seat(3 + s, 1, s, false)
	if args.has("minha"):  # a ordem da mao e do jogador, e a roda de arrumar divide o canto com as palavras
		game.ties.plain = false
		game.ties.set_auto(false)
	game.script_ranks["picks"] = [0, 1, 2]
	await _to_combat(0)
	await _until_pick()
	mark("pausa")
	await wait(1.0)
	for to in [Pace.CHOOSE, Pace.WAIT, Pace.CHOOSE]:
		mark("troca%d" % to)
		await _push_pace(to)
		await wait(0.9)
		print("MODO ", game.pace, " BOTAO ", game.b_ready.text, " ", game.b_ready.enabled)
	await _tap(_slot_point(1))
	await _until_pick()
	mark("vazio")
	await wait(0.8)
	await _push_pace(Pace.SKIP)
	while game.phase != game.Phase.STRATEGY:
		await get_tree().process_frame
	check()
	print("FIM MODO ", game.pace)
	get_tree().quit()


## Toca numa das palavras do ritmo, pelo caminho do toque de verdade.
func _push_pace(i: int) -> void:
	var word: Plate = game.pacer.words[i]
	await _glide(word.get_global_rect().get_center(), 0.32)
	_mouse(finger.position, true)
	await wait(0.10)
	_mouse(finger.position, false)
	if game.pace != i:
		push_error("a palavra %d do ritmo nao aceitou o toque" % i)
	finger.visible = false


func _store(rows: Dictionary) -> void:
	mark("fim")
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
		f.close()
	get_tree().quit()


## MAGIA: a Magia Numeral pelas regras, do botao ao turno seguinte. de=0: voce toca no botao; de=1 (com foe=mago): o
## oponente. entrada=1: por baixo da mesa. "espera": ate as cartas do turno seguinte chegarem reveladas.
func numeral() -> void:
	await _until_strategy()
	var who := int(args.get("de", "0"))
	game.numeral.entrance = int(args.get("entrada", "0"))
	game.numeral.recording = args.has("json")
	_table_for(who, [2, 6, 8, 4, 11, 8, 3, 8], [5, 11, 6, 4])
	await wait(0.9 if who == 0 else 0.4)
	mark("magia")
	if who == 0:
		if not game.numeral.on:
			push_error("o botao nao apareceu")
		await _tap(game.numeral.hot())
	else:
		game.foe_numeral()
	while not game.numeral.busy:
		await get_tree().process_frame
	while game.numeral.busy:
		await get_tree().process_frame
	_store_numeral()
	mark("fim")
	if game.hand.size() + game.foe_hand.size() != 5 + 8 or game.grave.size() != 3:
		push_error("cartas de menos: %s" % [[game.hand.size(), game.foe_hand.size(), game.grave.size()]])
	if args.has("espera"):
		await _until_strategy()
		check()
		var row: Array = game.foe_hand if who == 0 else game.hand
		if not row.all(func(c: Card) -> bool: return c.revealed):
			push_error("a mao do turno seguinte nao chegou revelada")
		mark("turno")
		await wait(0.6)
	get_tree().quit()


## EFEITO: so o Olho, com as tres ja no campo. de=0 ou 1.
func visao() -> void:
	await _until_strategy()
	var who := int(args.get("de", "0"))
	_table_for(who, [2, 6, 4, 11, 3], [5, 11, 6, 4])
	var cards: Array[Card] = []
	for i in 3:
		_lay(8, who, i, false)
		var c: Card = game.field[who][i]
		c.become(["9♦", "9♠", "9♣"][i])
		c.revealed = true
		c.conceal(false)
		c.global_transform = game.slot_xf(who, i, false, true)
		cards.append(c)
	game.numeral.recording = args.has("json")
	if who == 0:
		game._unmask_all()
	await wait(0.4)
	mark("efeito")
	await game.numeral.only_effect(who, cards, "Visão Arcana")
	_store_numeral()
	mark("fim")
	await wait(0.2)
	get_tree().quit()


## Quem ativa tem "active" na mao; o outro, "other" na mao e quatro cartas no campo, uma delas a mostra.
func _table_for(who: int, active: Array, other: Array) -> void:
	refill(game, active if who == 0 else other)
	rig(game.engine, 1, other if who == 0 else active)
	while game.foe_hand.size() > game.engine.state.players[1].hand.size():
		game.foe_hand.pop_back().free()
	_seat(5, 1 - who, 0, false)
	_seat(2, 1 - who, 0, false, true)
	_seat(9, 1 - who, 1, true)
	_seat(4, 1 - who, 2, false)
	game._sync()


func _store_numeral() -> void:
	if args.has("json"):
		var f := FileAccess.open(args["json"], FileAccess.WRITE)
		f.store_string(JSON.stringify(game.numeral.rows))
		f.close()


func virada() -> void:
	await _until_strategy()
	game.pace = Pace.CHOOSE  # o toque no slot so escolhe neste ritmo
	refill(game, [2, 6, 9, 5, 4, 1, 7, 3])
	game._try_place(game.hand[3], 1)
	await foe_plays(4, 1)
	await wait(0.6)
	game.b_ready.press()
	game.foe_ready()
	while game._deals.is_empty():
		if game.phase == game.Phase.PICK:
			await _tap(_slot_point(1))
		await get_tree().process_frame
	mark("compra")
	await _until_strategy()
	await wait(0.6)
	get_tree().quit()


## Grava cada trecho do voo de cada carta da Compra, sem as paradas de proposito entre um e outro.
func _watch(rows: Dictionary, what: String) -> void:
	var deals: Dictionary = game._deals.duplicate()
	var gone := {}
	while gone.size() < deals.size():
		for c: Card in deals:
			if gone.has(c):
				continue
			var d: Dictionary = deals[c]
			var t: float = game._time - d.t0
			var part := "maco" if t <= game.DEAL_PACK else "leque" if c.side == 1 or t <= game.DEAL_PACK + 0.35 + 0.04 * d.o else ""
			if c.side == 0 and t >= game.DEAL_DROP + 0.03 * d.o:
				part = "mao"
			if not game._deals.has(c):
				gone[c] = true
			if part == "":
				continue
			var name := "%s_%s_%d_%s" % [what, "voce" if c.side == 0 else "besta", d.o, part]
			var track: Array = rows.get_or_add(name, [])
			track.append(_row(track.size() / 60.0, c.global_transform, c.bend()))
		await get_tree().process_frame


## Cada acao com a carta uma vez, para ouvir os sons: comprar e virar, pousar leve, voltar, pousar forte, menus, combate, descarte e compra.
func cartas() -> void:
	while game._deals.is_empty():
		await get_tree().process_frame
	mark("compra")
	await _until_strategy()
	refill(game, [2, 6, 9, 5, 4, 1, 7, 3])
	await wait(0.6)
	mark("lanca_leve")
	await _drag(2, 0)
	await wait(1.2)
	mark("lanca_outra")
	await _drag(1, 1)
	await wait(1.2)
	game._open_choice(1, false)
	await wait(0.4)
	mark("volta")
	game.b_back.press()
	await wait(1.2)
	mark("lanca_forte")
	await _drag(9, 1)
	await wait(1.4)
	mark("dela")
	await foe_plays(6, 1)
	await wait(0.8)
	mark("lanca_7")
	await _drag(7, 2)
	await wait(1.2)
	mark("torre")
	game._try_place(game.hand.filter(func(c: Card) -> bool: return c.rank == 6)[0], 0)
	await wait(1.4)
	mark("menu")
	game.journal._open()
	await wait(1.0)
	game.journal._shut()
	await wait(0.8)
	game.by_hand = true  # a proxima Compra espera por voce
	mark("combate")
	_to_combat(0)
	for s in 3:
		while game.phase not in [game.Phase.PICK, game.Phase.DRAW]:
			await get_tree().process_frame
		if game.phase == game.Phase.DRAW:
			break
		for c in 2:
			await get_tree().process_frame
		if game.field[0][s] != null:
			await _tap(_slot_point(s))
			await wait(0.3)
			while game.phase == game.Phase.BUSY:
				await get_tree().process_frame
	while game.phase != game.Phase.DRAW:
		await get_tree().process_frame
	await wait(0.8)
	mark("marca")
	for c: Card in game.hand.slice(0, 2):
		await _tap(game.rig.unproject_position(c.global_transform * Vector3(-0.28, 0.35, 0)))
		await wait(0.1)
	await wait(0.3)
	mark("descarte")
	await _push(game.b_toss)
	await wait(4.0)
	mark("fim")
	get_tree().quit()


func volta() -> void:
	await _until_strategy()
	refill(game, [2, 6, 9, 5, 4, 1, 7, 3])
	await wait(0.4)
	game._try_place(game.hand[3], 0)
	while game._flying > 0:
		await get_tree().process_frame
	game._open_choice(0, false)
	mark("volta")
	game.b_back.press()


func golpe() -> void:
	game.enemy.visible = false
	for side in 2:
		var values: PackedStringArray = args[["a", "b"][side]].split("+")
		for i in values.size():
			if int(values[i]) > 1:
				_lay(int(values[i]) - 1, side, 1, i > 0)
	for s in [0, 2]:  # os vizinhos de slot: o duelo tem de passar na frente deles
		_lay(4, 0, s, false)
		_lay(5, 1, s, false)
	game._status("Combate")
	await wait(1.0)
	mark("golpe")
	var totals := [0, 1].map(func(side): return maxi(1, [game.field, game.extra].reduce(func(sum, row): return sum + (row[side][1].value() if row[side][1] != null else 0), 0)))
	await game._clash(1 if game.field[0][1] != null else -1, 1 if game.field[1][1] != null else -1, totals)
	await wait(0.35)
	get_tree().quit()


## Todas as acoes da Besta, uma por vez, com o nome na faixa. Com rival=2, as do Anjo; com rival=3, as do Mosqueteiro; com voce=1 rival=0, as do Mago.
func besta() -> void:
	var who: String = Kit.HEROES[game.foe] + ": "
	finger.visible = false
	await _until_strategy()
	var only: PackedStringArray = args.get("so", "").split("+", false)  # so estes gestos
	for step in [["idle", "à espreita", 4.0], ["look", "pensando", 4.0], ["react", "susto", 3.0 if game.foe == 0 else 1.9]]:
		if not only.is_empty() and not step[0] in only:
			continue
		mark(step[0])
		game.l_phase.text = who + step[1]
		if step[0] == "react":
			game.enemy.act(step[0])
		else:
			game.enemy.stay(step[0])
		await wait(step[2])
	for v in 3:
		if not only.is_empty() and not Enemy.THROWS[v] in only:
			continue
		game.pick_versions(v, v, true)
		mark(Enemy.THROWS[v])
		game.l_phase.text = who + "lança %d" % (v + 1)
		await foe_plays(5, v)
		await wait(0.7)
	var acts := [["attack", "ataca", 1.9], ["damage", "recebe dano", 2.2], ["laugh", "venceu", 3.9], ["hurt", "perdeu", 3.9], ["magic_j", "Recuperação Selvagem", 2.7],
			["magic_q", "Troca Predatória", 3.8], ["magic_k", "Roubo Brutal", 3.6], ["monster", "Fúria Selvagem", 3.4], ["numeral", "Fúria Sanguinária", 4.8]]
	if game.foe == 0:
		acts = [["attack", "ataca", 2.9], ["damage", "recebe dano", 2.9], ["laugh", "venceu", 3.2], ["hurt", "perdeu", 3.9], ["magic_j", "Revelação Forçada", 4.1],
				["magic_q", "Substituição Arcana", 4.1], ["magic_k", "Destruição de Reforço", 4.1], ["monster", "Ilusão Arcana", 3.6], ["numeral", "Visão Arcana", 3.4]]
	if game.foe == 2:
		acts = [["attack", "ataca", 1.9], ["damage", "recebe dano", 1.8], ["laugh", "venceu", 3.4], ["hurt", "perdeu", 3.4], ["magic_j", "Bênção Divina", 2.8],
				["magic_q", "Visão Celestial", 2.9], ["magic_k", "Reforço Angelical", 3.2], ["monster", "Proteção Divina", 2.8], ["numeral", "Bênção Eterna", 4.0]]
	if game.foe == 3:
		acts = [["attack", "ataca", 1.9], ["damage", "recebe dano", 1.8], ["laugh", "venceu", 3.3], ["hurt", "perdeu", 3.5], ["magic_j", "Tiro de Cobertura", 2.1],
				["magic_q", "Rajada Reveladora", 2.4], ["magic_k", "Tiro Certeiro", 2.8], ["monster", "Recarga Rápida", 2.5], ["numeral", "Munição Extra", 2.9]]
	for step in acts:
		if not only.is_empty() and not step[0] in only:
			continue
		mark(step[0])
		game.l_phase.text = who + step[1]
		game.enemy.act(step[0])
		await wait(step[2])
	mark("fim")
	get_tree().quit()


## So o golpe que tira uma vida, com o gesto do oponente.
func vida() -> void:
	finger.visible = false
	await _until_strategy()
	game.phase = game.Phase.BUSY
	game.loss = int(args.get("perda", 0))
	var side := int(args.get("de", 1))
	game.gear[game.role(1 - side)][2] = int(args.get("golpe", 0))
	if args.has("ultima"):
		game.lives[side] = 1
		game._sync()
	await wait(0.6)
	mark("vida")
	await game._lose_life(side)
	mark("fim")
	await wait(0.6)
	get_tree().quit()


## Os golpes proprios, um atras do outro: os do oponente caem em voce e os do Mago caem nele. Na volta, cada um cai do
## outro lado, na cor do dono.
func golpes() -> void:
	finger.visible = false
	await _until_strategy()
	game.phase = game.Phase.BUSY
	game._real_loss = true
	var only: PackedStringArray = args.get("so", "").split("+", false)
	await wait(0.4)
	for who: int in [game.foe, 0] if game.foe != 0 else [0]:
		for which: String in Strikes.OWN[who]:
			if not only.is_empty() and not which in only:
				continue
			var side := 0 if (who == game.foe) != args.has("volta") else 1
			Kit.ACCENT[1 - side] = Kit.TONES[who][1]
			game.lives = [3, 3]
			game._sync()
			game.l_phase.text = "%s: %s" % [Kit.HEROES[who], Strikes.TITLE[which]]
			mark(which)
			game.gear[game.role(1 - side)][2] = maxi(Strikes.OWN[game.role(1 - side)].find(which), 0)
			await game._windup(side, 0)
			await game.wound.play(0, side, args.has("ultima"), which)
			game._face(true)
			await wait(0.9)
	mark("fim")
	get_tree().quit()


## Prototipo: uma magia do Anjo por vez. Quem monta a partida e confere o resultado e o ensaio.
func magias() -> void:
	finger.visible = false
	await _until_strategy()
	await load("res://scripts/debug/magias/ensaio.gd").new().setup(self).run()


## Prototipo: uma magia do Mosqueteiro por vez (qual=j ideia=1 a 3).
func tiros() -> void:
	finger.visible = false
	await _until_strategy()
	await load("res://scripts/debug/tiros/ensaio.gd").new().run(self)


## A tela de escolha, a de efeitos e a partida que comeca com o que foi escolhido.
func escolha() -> void:
	var rehearsal: Node = load("res://scripts/debug/magias/ensaio_escolha.gd").new()
	add_child(rehearsal)
	await rehearsal.run(self)


## A Recuperacao Selvagem com a partida andando. Na dela quem escolhe as cartas e a IA, e depois ela joga uma das duas.
func coringa() -> void:
	finger.visible = false
	await _until_strategy()
	var rehearsal: Node = load("res://scripts/debug/magias/ensaio_coringa.gd").new()
	add_child(rehearsal)
	await rehearsal.run(self)


func fera() -> void:
	finger.visible = false
	await _until_strategy()
	if args.get("qual", "") == "q":  # a Troca Predatoria
		var rehearsal: Node = load("res://scripts/debug/magias/ensaio_besta.gd").new()
		add_child(rehearsal)
		await rehearsal.run(self)
		return
	if args.get("qual", "") == "numeral":  # prototipos da Furia Sanguinaria
		var fury: Node = load("res://scripts/debug/magias/ensaio_furor.gd").new()
		add_child(fury)
		await fury.run(self)
		return
	if args.get("qual", "") in ["k", "monstro"]:  # o Roubo Brutal e o prototipo da Furia Selvagem
		var draft: Node = load("res://scripts/debug/magias/ensaio_fera.gd").new()
		add_child(draft)
		await draft.run(self)
		return
	var from := int(args.get("de", "1"))
	var count := int(args.get("cartas", "2"))
	var where: String = args.get("onde", "topo")
	var mode: String = args.get("modo", "")
	var stopped := mode == "reage"
	var state: MatchState = game.engine.state
	var ps := state.players[from]
	if from == 0:
		ps.character = "besta"
	refill(game, [10, 3, 5, 1, 8, 4, 2] if from == 0 else [2, 12, 6, 10, 1, 8, 4, 3])
	if from == 1:
		rig(game.engine, 1, [10, 3, 5, 1, 12, 4, 2])
	var best := [9, 8].slice(0, count)  # as que a IA prefere: 10 e 9
	var weak := [0, 11, 1, 1, 2, 2] if count == 2 else [0, 11, 12, 0]
	var pile: Array = weak + best
	if where != "topo":
		pile = best + weak + ([3, 3, 4, 6, 6, 7] if where == "fora" else [])
	if where == "campo":
		pile = weak
	for i in pile.size():
		_to_grave(pile[i], i % 2)
	if where == "campo":  # as duas morrem no campo: a sua com o selo de revelada e a dela, que sobrou oculta, sem a tela saber qual e
		_seat(8, 0, 0, true)
		var left := _seat(9, 1, 2, false)
		left.id = -1
		left.label = ""
		left.rank = 1
		left._face = Vector2(1, 0)
		await wait(0.7)
		game.engine._start_next_turn()
		await game.clear_table()
	if where == "fora":  # o monte da tela so guarda as 12 ultimas
		game._trim_grave()
	for p in 2:
		for i in 1 if from == 1 else 0:  # falta uma carta em cada mao: a Compra anda como numa partida
			state.deck.append(state.players[p].hand.pop_back())
			(game.hand if p == 0 else game.foe_hand).pop_back().queue_free()
		state.players[p].ready = false
	while game.foe_hand.size() > state.players[1].hand.size():
		game.foe_hand.pop_back().free()
	game._sync()
	if stopped:
		game.engine.config.reactions = 1
		if from == 1:
			_counter_soon()
		else:
			rig(game.engine, 1, [10, 3, 5, 1, 12, 4, 2, 6])
			game.script_ranks["react"] = true
	await wait(0.6)
	state.phase = MatchState.Phase.DRAW
	game.phase = game.Phase.BUSY
	game._update_ready()
	var since: int = game.engine.events.size()
	var got := func(type: String) -> Array: return game.engine.events.slice(since).filter(func(e: Dictionary) -> bool: return e.type == type)
	var before := [game.grave.size(), state.discard.size()]
	mark("magia")
	if from == 1:
		game.script_ranks = {"decide": func() -> Dictionary: return {"type": "ready"}}  # so interessa a Compra
		game._draw_phase(0.4)
		await _until_strategy()
		game.script_ranks = {"hold": true}
		game._round += 1
	else:
		var jack: Card = game.hand.filter(func(c: Card) -> bool: return c.rank == 10)[0]
		var ids := state.discard.filter(func(c: CardData) -> bool: return c.rank in [10, 9]).map(func(c: CardData) -> int: return c.id)
		await game._recover({"type": "magic", "player": 0, "card": jack.id, "cards": ids.slice(0, 2)}, jack)
	mark("fim")
	check()
	var taken: Array = []
	for e: Dictionary in got.call("cards_recovered"):
		taken.append_array(e.cards)
	if taken.size() != (0 if stopped else best.size()) or taken.any(func(c: Dictionary) -> bool: return not c.label.left(-1) in ["10", "9"]):
		push_error("as cartas recuperadas nao sao as esperadas: %s" % [taken])
	var row: Array[Card] = game.hand if from == 0 else game.foe_hand
	for shown: Dictionary in taken:
		var mine := row.filter(func(c: Card) -> bool: return c.id == int(shown.id))
		if mine.size() != 1 or not mine[0].revealed or mine[0].concealed or not mine[0].visible or mine[0].side != from or mine[0].label != shown.label:
			push_error("a carta %s nao chegou revelada a mao" % shown.label)
	var spent := 2 if stopped else 1
	var in_view := 0 if where == "fora" else taken.size()
	if where != "fora" and state.discard.size() != game.grave.size():
		push_error("o Cemiterio da tela nao bate com as regras: %d e %d" % [game.grave.size(), state.discard.size()])
	if game.grave.size() != before[0] - in_view + spent or state.discard.size() != before[1] - taken.size() + spent:
		push_error("sobrou ou faltou carta no Cemiterio: %s" % [[before, game.grave.size(), state.discard.size()]])
	for i in game.grave.size():
		if absf(game.grave[i].global_position.y - game.tabletop.grave_y(i)) > 0.002:
			push_error("a carta %d do monte esta fora de altura" % i)
	if not game._held.is_empty() or game._spell != null:
		push_error("sobrou carta presa ou magia ativa")
	await wait(0.8)
	for shown: Dictionary in taken:
		for c: Card in row:
			if c.id == int(shown.id) and c._seals.size() != 1:
				push_error("a carta %s esta sem o selo de revelada" % shown.label)
	if from == 1 and not taken.is_empty():
		mark("joga")
		await game.foe_throws({"type": "play", "player": 1, "card": int(taken[0].id), "slot": 1, "horizontal": false})
		await wait(1.2)
		check()
		if game.field[1][1] == null or game.field[1][1].label != taken[0].label or not game.field[1][1].revealed:
			push_error("a carta recuperada nao foi jogada revelada")
	print("CONFERE")
	get_tree().quit()


## Uma carta com este valor no topo do Cemiterio, nas regras e na tela. As suas a tela conhece pelo numero, e as do oponente, pelo nome.
func descarte() -> void:
	finger.visible = false
	var draft: Node = load("res://scripts/debug/magias/ensaio_descarte.gd").new()
	add_child(draft)
	await draft.run(self)


func fim() -> void:
	finger.visible = false
	await _until_strategy()
	var draft: Node = load("res://scripts/debug/magias/ensaio_fim.gd").new()
	add_child(draft)
	await draft.run(self)


func revanche() -> void:
	finger.visible = false
	await _until_strategy()
	var rehearsal: Node = load("res://scripts/debug/magias/ensaio_revanche.gd").new()
	add_child(rehearsal)
	await rehearsal.run(self)


func pausa() -> void:
	finger.visible = false
	var rehearsal: Node = load("res://scripts/debug/magias/ensaio_pausa.gd").new()
	add_child(rehearsal)
	if rehearsal.leaving:
		await rehearsal.watch(self)
		return
	await _until_strategy()
	await rehearsal.run(self)


func toque() -> void:
	finger.visible = false
	await _until_strategy()
	var rehearsal: Node = load("res://scripts/debug/magias/ensaio_toque.gd").new()
	add_child(rehearsal)
	await rehearsal.run(self)


func seis() -> void:
	add_child(_six)


func mesa() -> void:
	var rehearsal: Node = load("res://scripts/debug/magias/ensaio_mesa.gd").new()
	add_child(rehearsal)
	await rehearsal.run(self)


func erros() -> void:
	finger.visible = false
	await _until_strategy()
	var rehearsal: Node = load("res://scripts/debug/magias/ensaio_erros.gd").new()
	add_child(rehearsal)
	await rehearsal.run(self)


## As telas de consulta: o Cemiterio aberto e o registro das jogadas.
func cemiterio() -> void:
	finger.visible = false
	await _until_strategy()
	var draft: Node = load("res://scripts/debug/magias/ensaio_consulta.gd").new()
	add_child(draft)
	await draft.run(self)


func registro() -> void:
	await cemiterio()


## A tela de opcoes principal, aberta do titulo.
func config() -> void:
	var it: Node = load("res://scripts/debug/magias/ensaio_config.gd").new()
	add_child(it)
	await it.run(self)


## A Lista de sons, na pausa (ou modo=titulo).
func sons() -> void:
	finger.visible = false
	var it: Node = load("res://scripts/debug/magias/ensaio_sons.gd").new()
	add_child(it)
	if args.get("modo", "") != "titulo":
		await _until_strategy()
	await it.run(self)


## As telas de Regras e das fichas dos personagens.
func ajuda() -> void:
	var it: Node = load("res://scripts/debug/magias/ensaio_ajuda.gd").new()
	add_child(it)
	await it.run(self)


## Como os alvos de uma magia levantada se destacam.
func alvos() -> void:
	finger.visible = false
	await _until_strategy()
	var it: Node = load("res://scripts/debug/magias/ensaio_alvos.gd").new()
	add_child(it)
	await it.run(self)


## Uma partida inteira, jogada pelo dedo.
func inteira() -> void:
	var it: Node = load("res://scripts/debug/magias/ensaio_inteira.gd").new()
	add_child(it)
	await it.run(self)


## O aviso antes de sair da Estrategia, e os dois toques no campo.
func certeza() -> void:
	finger.visible = false
	await _until_strategy()
	var it: Node = load("res://scripts/debug/magias/ensaio_certeza.gd").new()
	add_child(it)
	await it.run(self)


## As aulas do Tutorial.
func tutorial() -> void:
	var it: Node = load("res://scripts/debug/magias/ensaio_tutorial.gd").new()
	add_child(it)
	await it.run(self)


func _to_grave(rank: int, side: int) -> void:
	var state: MatchState = game.engine.state
	var card: CardData = state.deck.filter(func(c: CardData) -> bool: return Card.face_of(c.rank, c.suit)[0] == rank)[0]
	state.deck.erase(card)
	state.discard.append(card)
	var face := Card.face_of(card.rank, card.suit)
	var c := Card.new().setup(face[0], face[1], side)
	game.add_child(c)
	if side == 0:
		c.id = card.id
	else:
		c.become(card.label())
	c.revealed = true
	c.conceal(false)
	c.spot = Arena.GRAVE
	c.param("rim", 0.3)
	var i: int = game.grave.size()
	c.global_transform = Transform3D((Basis(Vector3.UP, 0.10 * sin(i * 2.1)) * Basis(Card.lying(true))).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(i))
	game.grave.append(c)
	c.lie_down(c.global_position.y)


## A mesa vazia, depois cheia com os Monstros, e as cartas dos slots indo para o Cemiterio.
func campo() -> void:
	finger.visible = false
	await _until_strategy()
	await wait(0.6)
	mark("vazia")
	await wait(1.0)
	game.foe_open = 1.6
	await wait(1.0)
	mark("aberta")
	await wait(1.4)
	for s in 3:
		for side in 2:
			await _fall([[6, 1, 9], [4, 8, 2]][side][s], side, s, false)
	await _fall(3, 0, 1, true)
	await wait(0.3)
	for side in 2:
		await _fall(54, side, -1, false)
		await wait(0.35)
	await wait(0.5)
	mark("cheia")
	await wait(1.2)
	game.clear_table()
	await wait(1.8)
	mark("cemiterio")
	await wait(1.2)
	if Rig.seat.is_empty():
		game.set_view(0)
	await wait(1.4)
	mark("alta")
	await wait(0.6)
	get_tree().quit()


func _fall(rank: int, side: int, slot: int, sideways: bool) -> void:
	var c := Card.new().setup(rank, 0 if rank == 54 else randi() % 4, side)
	game.add_child(c)
	var from := Transform3D()
	if side == 1:
		var given: Card = game.foe_hand.pop_at(randi() % game.foe_hand.size())
		from = given.global_transform
		given.queue_free()
		game._sync()
	var to: Transform3D
	if slot < 0:
		c.spot = Arena.monster_pos(side)
		to = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.MONSTER_SIZE), c.spot)
	else:
		(game.extra if sideways else game.field)[side][slot] = c
		c.conceal(true)
		c.spot = Arena.slot_pos(side, slot)
		to = game.slot_xf(side, slot, sideways)
	c.front = Card.FLYING
	var tw := create_tween()
	if side == 1:
		tw.tween_method(func(t: float): c.global_transform = from.interpolate_with(to, t * t * (3.0 - 2.0 * t)).translated(Vector3.UP * sin(PI * t) * 0.5), 0.0, 1.0, 0.28)
	else:
		tw.tween_method(func(t: float): c.global_transform = to.translated(Vector3.UP * 1.6 * maxf(Arena.AIR, 0.5) * (1.0 - t * t)), 0.0, 1.0, 0.13)
	await tw.finished
	c.lie_down(to.origin.y)
	game.fx.sfx("card-play", randf_range(0.9, 1.1), -9.0)
	await wait(0.06)


## Teste de resistencia: voce joga pela IA, com os toques e botoes da tela, e as vezes devolve ou troca uma carta.
## Na maratona: abre o Cemiterio ou o registro por um instante, e confere de quem e cada carta e as frases.
func _peek() -> bool:
	var grave: Graveyard = game.graveyard
	for d: CardData in game.engine.state.discard:
		if not grave.whose.has(d.id):
			push_error("ninguem usou %s" % d.label())
	if game.tabletop.settled():  # o monte da mesa mostra as mais novas das que as regras tem, na cor de quem usou
		var top := grave.inside().slice(-mini(12, game.grave.size()))
		for i in top.size():
			var c: Card = game.grave[game.grave.size() - top.size() + i]
			if grave.inside().filter(func(d: CardData) -> bool: return d.id == c.id or d.label() == c.label or c.rank == Card.face_of(d.rank, d.suit)[0]).is_empty():
				push_error("o monte mostra uma carta que nao esta no Cemiterio: %s %s" % [c.id, c.label])
			elif c.id == top[i].id and c.side != grave.whose[c.id]:
				push_error("%s esta com outra cor no monte" % top[i].label())
		if game.grave.is_empty() != game.engine.state.discard.is_empty():
			push_error("o monte e o Cemiterio discordam: %d e %d" % [game.grave.size(), game.engine.state.discard.size()])
	if randf() > 0.5:
		return false
	if randf() < 0.5:
		grave.unfold()
	else:
		game.journal._open()
	if not game.reading():
		print("NAO ABRIU")
		return false
	await wait(randf_range(0.05, 1.2))
	if not grave.cards.is_empty() and grave.cards.size() != game.engine.state.discard.size() and grave.open:
		print("MUDOU ABERTO")
	if randf() < 0.5:
		game._close_menus()
	else:
		grave._shut()
		game.journal._shut()
	while grave.u > 0.0 or game.journal.u > 0.0:
		await get_tree().process_frame
	if game.reading() or not game.ui.visible or game.rig.cull_mask & 1 == 0:
		push_error("a tela de consulta nao saiu")
	while game._acting or game._flying > 0 or game._spell != null:  # a jogada dele chega a mesa antes da proxima conferencia
		await get_tree().process_frame
	_peeks += 1
	print("CONSULTAS %d" % _peeks)
	return true


func maratona() -> void:
	finger.visible = false
	_answering()
	_stuck()
	game.script_ranks["decide"] = func() -> Dictionary:
		var queen := _any_queen(1)
		var action: Dictionary = game.ai.decide() if queen.is_empty() else queen
		if action.get("type") == "magic" and game.engine.state.players[1].character == "mosqueteiro":
			print("COBERTURA")
		return action
	var me: AiPlayer
	var matches := 0
	var turns := 0
	var spells := 0
	var queens := 0
	var kings := 0
	var numerals := [0, 0]
	while turns < int(args.get("turns", 12)):
		await get_tree().process_frame
		if game.phase == game.Phase.DRAW:
			await _buy()
			continue
		if game.phase == game.Phase.PICK:
			if game._spell != null or game._flying > 0:
				continue
			if game.glossary.visible or not game.holder.visible:
				push_error("o glossario ficou aberto no combate")
			check()  # aqui nada mais esta no ar: as duas mesas tem de bater
			if await _peek():  # o oponente pode ter agido enquanto isso
				continue
			if randf() < 0.3:
				game.pacer.touch(randi() % 3)
			var pick := me.decide()
			if pick.type in ["magic", "monster"] and game.engine.state.players[0].character != "mago":
				await TOUCHES.use(self, pick)
			elif pick.type == "monster":
				await _illude(pick)
			elif pick.type == "magic":
				var king: Card = game.hand.filter(func(c): return c.id == int(pick.card))[0]
				kings += 1
				await game._break_by_hand(king, int(pick.slot))
			elif game._waiting():
				game._update_ready()
				game.b_ready.press()
			else:
				game.picked = int(pick.slot)
			await get_tree().process_frame
			continue
		# Com os dois prontos as regras ja estao no combate, e a tela ainda mostra a Besta batendo na mesa.
		if game.phase != game.Phase.STRATEGY or game.engine.state.phase != MatchState.Phase.STRATEGY or game.engine.state.players[0].ready:
			continue
		if me == null or me.engine != game.engine:
			me = AiPlayer.new(game.engine, 0)
			matches += 1
			me.engine.event_emitted.connect(func(e): if e.type == "numeral_cast": numerals[e.player] += 1)
			me.engine.event_emitted.connect(func(e): if e.type == "magic_countered": _countered[e.player] += 1)
			var his := func(e: Dictionary) -> void: if e.type in ["magic_cast", "numeral_cast", "monster_activated"] and int(e.player) == 1: _his[e.name] = _his.get(e.name, 0) + 1
			me.engine.events.map(his)  # o que ele ja usou na primeira Compra
			me.engine.event_emitted.connect(his)
		game.pick_versions(randi() % 3, randi() % 3, true)
		game.loss = randi() % 3
		for who in 3:
			game.gear[who][2] = randi() % maxi(Strikes.OWN[who].size(), 1)
		game.gear[1][3] = randi() % 3
		game.gear[1][6] = randi() % 2
		game.gear[0][3] = randi() % 2
		for worn: Array in game.gear:
			worn[5] = randi() % 3
		var state: MatchState = game.engine.state
		if args.has("noves"):
			_nines(1 if args["noves"] == "dele" or game.foe == 0 and args["noves"] != "eu" else 0)
		await _no_spell()
		if not game._acting:  # no meio de uma jogada dele as regras ja andaram, e a carta ainda vai sair da mao
			check()
		if await _peek():
			continue
		for step in 8:
			await _no_spell()
			if game.phase != game.Phase.STRATEGY or game.engine.state.phase != MatchState.Phase.STRATEGY:
				break
			var action := me.decide()
			var queen := _any_queen()
			if not queen.is_empty():
				action = queen
			if action.type == "ace" and game.phase == game.Phase.STRATEGY:
				var find := func(id: int) -> Card: return (game.hand + game.field[0]).filter(func(c): return c != null and c.id == id)[0]
				game._copy(find.call(int(action.card)), find.call(int(action.target)))
				while not game._raised.is_empty() or game._flying > 0:
					await get_tree().process_frame
				check(1)  # a Besta pode estar no meio de um lancamento
				continue
			if action.type == "place_monster" and game.phase == game.Phase.STRATEGY:
				game._place_joker(game.hand.filter(func(c: Card) -> bool: return c.id == int(action.card))[0], Vector2.from_angle(randf_range(-PI, 0.0)) * randf())
				while game._flying > 0:
					await get_tree().process_frame
				check(1)
				continue
			if action.type in ["magic", "monster"] and game.engine.state.players[0].character != "mago" and game.phase == game.Phase.STRATEGY:
				await TOUCHES.use(self, action)
				check(1)
				continue
			if action.type == "monster" and game.phase == game.Phase.STRATEGY:
				await _illude(action)
				check(1)
				continue
			if action.type == "magic" and game._redraws(game.hand.filter(func(c): return c.id == int(action.card))[0]) and game.phase == game.Phase.STRATEGY:
				var numeral: Card = (game.hand + game.foe_hand).filter(func(c): return c.id == int(action.numeral))[0]
				var goal: Card = game.field[int(action.target_player)][int(action.slot)]
				if game._spell != null or goal == null or not goal.is_in_group("field"):
					await get_tree().process_frame
					continue
				game._redraw_by_hand(game.hand.filter(func(c): return c.id == int(action.card))[0], numeral, int(action.target_player), int(action.slot))
				queens += 1
				while game._spell != null or not game._held.is_empty():
					await get_tree().process_frame
				check(1)
				continue
			if action.type == "magic" and game._casts(game.hand.filter(func(c): return c.id == int(action.card))[0]) and game.phase == game.Phase.STRATEGY:
				var had: int = game.engine.events.size()
				game._cast(game.hand.filter(func(c): return c.id == int(action.card))[0], game._foe_card(int(action.target)))
				spells += int(game.engine.events.size() > had)
				while game._spell != null:
					await get_tree().process_frame
				continue
			if action.type == "numeral" and game.phase == game.Phase.STRATEGY:
				if not game.numeral.on:
					await get_tree().process_frame
					continue
				await game.numeral_by_hand()
				continue
			if action.type != "play" or game.phase != game.Phase.STRATEGY:
				break
			for c: Card in game.hand:
				if c.id == int(action.card):
					game._try_place(c, int(action.slot), Vector2.from_angle(randf_range(-PI, 0.0)) * randf())
					break
			await wait(randf_range(0.0, 0.9))
			await _no_spell()
			var s := randi() % 3
			if randf() < 0.3 and game.phase == game.Phase.STRATEGY and game.field[0][s] != null and game.field[0][s].is_in_group("field") and game.field[0][s].air() == 0.0:
				game.press(game.rig.unproject_position(game.slot_xf(0, s, false) * Vector3(0, 0.5, 0)))
				game.release(game.press_pos)
				var stuck: bool = game.engine.check(game._undo(s, false)) != ""  # revelada, ela nao sai mais dali
				if game.chosen_extra:
					game.b_back.press()  # o toque pegou o reforco dela, que tem botoes proprios
				elif game.extra[0][s] == null and stuck != (game.chosen != s):  # com reforco, o toque pode cair nele
					push_error("os botoes da carta %d nao abriram" % s)
				elif stuck:
					pass
				elif randf() < 0.5 and game.b_swap.visible:
					game.b_swap.press()
					game._swap(game.hand.pick_random())
				else:
					game.b_back.press()
				check(1)
		if game.phase == game.Phase.STRATEGY:
			while not game.b_ready.enabled and game.phase == game.Phase.STRATEGY:
				await get_tree().process_frame
			if game.phase == game.Phase.STRATEGY:
				if randf() < 0.5:
					game.open_glossary(true)  # ele tem de se fechar sozinho quando o combate comeca
				game.b_ready.press()
		turns += 1
		print("TURNO %d (partida %d, turno %d) vidas=%s magias=%d damas=%d reis=%d numerais=%s enxames=%s trocas=%s anuladas=%s ilusoes=%d dele=%s nos=%d" % [turns, matches, state.turn, game.lives, spells, queens, kings, numerals, _swarms, _swaps, _countered, _illusions, _his, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()


## A Ilusao Arcana na maratona, com os mesmos toques de quem joga.
func _illude(action: Dictionary) -> void:
	var at := func(side: int, s: int) -> Vector2: return game.rig.unproject_position(Arena.slot_pos(side, s))
	for c: Card in [game.field[int(action.source_player)][int(action.source_slot)], game.field[0][int(action.slot)]]:
		if game._spell != null or c == null or not c.is_in_group("field"):
			await get_tree().process_frame
			return
	var before: int = game.engine.state.players[0].monster.monster_uses
	for p: Vector2 in [game.rig.unproject_position(Arena.monster_pos(0)), at.call(int(action.source_player), int(action.source_slot)), at.call(0, int(action.slot))]:
		game.press(p)
		game.release(p)
		await wait(randf_range(0.02, 0.3))
	while game._spell != null or not game._held.is_empty():
		await get_tree().process_frame
	_illusions += int(game.engine.state.players[0].monster != null and game.engine.state.players[0].monster.monster_uses > before)


## A Compra na maratona (com mao=1): marca, arrasta, compra e fica pronto ao acaso, com as opcoes mudando no meio.
var _tossed := 0
var _illusions := 0
var _hers := -1

func _buy() -> void:
	if game._flying == 0 and game._spell == null and game._deals.is_empty() and not game._acting:
		check()
	for worn: Array in game.gear:
		worn[4] = randi() % 4
	if randf() < 0.04 and game._spell == null:
		game.halt.stop()
		game.halt.setup_open = true
		game.halt._on_setup(6 + randi() % 2, randi() % 2)
		game.halt.resume()
		while get_tree().paused:
			await get_tree().process_frame
	await wait(randf_range(0.0, 0.5))
	if game.phase != game.Phase.DRAW:
		return
	if game.engine.state.players[0].character != "mago" and randf() < 0.5 and game._spell == null and game._flying == 0 and game._deals.is_empty() and not game.engine.state.players[0].ready:
		var able: Array = game.engine.legal_actions(0).filter(func(a: Dictionary) -> bool: return a.type == "magic")
		if not able.is_empty():
			game.unmark()
			await TOUCHES.use(self, able.pick_random())
			return
	var had: int = game.engine.state.players[0].discards
	var what := randf()
	if what < 0.55 and not game.hand.is_empty():
		var c: Card = game.hand.pick_random()
		game.press(game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0)))
		if game.toss_by == 1:
			game.drag(game.rig.unproject_position(Arena.GRAVE) - game.DRAG_LIFT)
			await wait(randf_range(0.0, 0.2))
		game.release(game.drag_pos)
	elif what < 0.70 and game.b_toss.visible and game.b_toss.enabled:
		game.b_toss.press()
	elif what < 0.90:
		game.press(game.rig.unproject_position(Arena.DECK))
		game.release(game.press_pos)
	elif game.b_ready.enabled:
		game.b_ready.press()
	var now: int = game.engine.state.players[0].discards
	if now > had:
		_tossed += now - had
		print("DESCARTES %d" % _tossed)
	if game.engine.state.players[1].discards > 0 and _hers != game._round:
		_hers = game._round
		print("DELA %d" % game.engine.state.players[1].discards)
	if now > 4:
		push_error("mais de 4 descartes")


## "noves" na maratona: sempre que o baralho deixa, o Mago comeca a Estrategia com tres 9 (com noves=dele, o oponente
## comeca com as tres cartas da Magia Numeral dele; com foe=mago e noves=eu, a Besta comeca com tres 6).
func _nines(p: int) -> void:
	var state: MatchState = game.engine.state
	var k: int = game.engine.rules_of(p).numeral_value - 1
	if state.players[p].rage_until >= state.turn and k + 1 > MatchEngine.RAGE_LIMIT:
		return  # sob a Furia Sanguinaria elas nunca parariam na mao
	if state.deck.filter(func(c: CardData) -> bool: return c.rank == k + 1).size() < 3 or state.players[p].hand.size() < 6:
		return
	var rest := state.players[p].hand.slice(3).map(func(c: CardData) -> int: return Card.face_of(c.rank, c.suit)[0])
	if rest.has(k) or (p == 1 and game.foe_hand.any(func(c: Card) -> bool: return c.id >= 0)):
		return
	if p == 0:
		refill(game, [k, k, k] + rest)
	else:
		rig(game.engine, 1, [k, k, k] + rest)


## Um minuto de jogo sem nada mudar nas regras e um travamento: conta onde parou.
func _stuck() -> void:
	var had := -1
	get_tree().process_frame.connect(func():
		var q: Node = game._spell
		if q is Swarm and not q.has_meta("contada"):
			q.set_meta("contada", true)
			_swarms[q._side] += 1
		if q is Redraw and not q.has_meta("contada"):
			q.set_meta("contada", true)
			var kind := "%d%d%d" % [q._side, q._giver, q._own]
			_swaps[kind] = _swaps.get(kind, 0) + 1)
	while true:
		await wait(60.0)
		var now: int = game.engine.events.size()
		if now == had:
			push_error("TRAVOU: %s" % [[game.phase, game.engine.state.phase, game._spell, game._held, game._raised, game._flying, game.engine.state.pending, game.engine.state.players.map(func(p): return p.ready), game.b_ready.enabled, game.enemy.startled()]])
			get_tree().quit()
		had = now


## Durante uma magia dela as regras ja andaram e a tela ainda nao: o jogador nao pode agir, nem as mesas batem.
func _no_spell() -> void:
	while game._spell != null:
		await get_tree().process_frame


## Na maratona, todo Q seu sai numa troca legal qualquer, para passar por todos os casos: a IA so usa um deles.
func _any_queen(p := 0) -> Dictionary:
	var out: Array[Dictionary] = []
	if not game.engine.state.players[p].character in ["mago", "besta"]:
		return {}
	for card: CardData in game.engine.state.players[p].hand.filter(func(c): return c.rank == CardData.QUEEN):
		for option: Dictionary in game.engine.rules_of(p).magic_options(game.engine, p, card):
			var action := option.merged({"type": "magic", "player": p, "card": card.id})
			if game.engine.check(action) == "":
				out.append(action)
	return {} if out.is_empty() else out.pick_random()


## Na maratona, quem joga reage em metade das vezes; no resto deixa o tempo acabar.
func _answering() -> void:
	var seen: Node
	while true:
		await get_tree().process_frame
		var voice: Node = game._spell
		if voice == null or voice == seen or not voice is Voice or voice.options.is_empty():
			continue
		seen = voice
		if randf() < 0.5:
			await wait(randf_range(0.1, 2.5))
			if not is_instance_valid(voice) or voice.options.is_empty():
				continue  # com mao=1, um toque ao acaso da Compra ja respondeu
			var c: Card = voice.options.pick_random()
			game.press(game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0)))
			game.release(game.press_pos)
			if not voice.options.is_empty():
				push_error("o toque nao valeu como reacao")


## A tela mostra o que o motor de regras diz?
func check(sides := 2) -> void:
	if sides == 1 and game.phase == game.Phase.BUSY:
		return  # a Magia Numeral do oponente ja vale nas regras, e a tela ainda a mostra
	var state: MatchState = game.engine.state
	for side in sides:
		if game.lives[side] != state.players[side].lives:
			push_error("vidas diferentes: %s" % side)
		for s in 3:
			var slot := state.players[side].field[s]
			if (game.field[side][s] == null) != slot.is_empty() or game.pile(side, s).size() != slot.horizontals.size():
				push_error("slot %d do lado %d diferente das regras" % [s, side])
			elif side == 0 and not slot.is_empty() and game.field[0][s].value() != slot.main.value():
				push_error("carta do slot %d diferente das regras" % s)
		var joker: Card = game.monsters[side]
		var data := state.players[side].monster
		if (joker == null) != (data == null) or joker != null and (joker.id != data.id or not joker.visible):
			push_error("Zona Monstro do lado %d diferente das regras" % side)
		elif joker != null and game._spell == null and not game._held.has(joker) and game.uses[joker].shown != data.monster_uses:
			push_error("usos do Coringa do lado %d: %d na tela e %d nas regras" % [side, game.uses[joker].shown, data.monster_uses])
	if game.foe_hand.size() != state.players[1].hand.size():
		push_error("mao da Besta diferente: %d e %d" % [game.foe_hand.size(), state.players[1].hand.size()])
	var mine: Array = game.hand.map(func(c): return c.id)
	var real: Array = state.players[0].hand.map(func(c): return c.id)
	mine.sort()
	real.sort()
	if mine != real:
		push_error("a sua mao nao bate com as regras: %s e %s" % [mine, real])
	for c: Card in game.hand:
		if c.playable() and c.value() != state.players[0].find_in_hand(c.id).value():
			push_error("valor na mao diferente das regras")
	for c: Card in game.foe_hand:
		var card := state.players[1].find_in_hand(c.id) if c.id >= 0 else null
		if c.id >= 0 and (card == null or card.label() != c.label):
			push_error("carta revelada da Besta diferente das regras: " + c.label)


## Carta ja deitada no slot, sem animacao.
func _lay(rank: int, side: int, slot: int, sideways: bool) -> void:
	var c := Card.new().setup(rank, randi() % 4, side)
	game.add_child(c)
	(game.extra if sideways else game.field)[side][slot] = c
	c.conceal(true)
	c.spot = Arena.slot_pos(side, slot)
	c.global_transform = game.slot_xf(side, slot, sideways)
	c.lie_down(c.global_position.y)


## Confere o leque da Besta em jogo: toque, lancamento de uma carta da mao e entrada e saida do combate.
func leque() -> void:
	await _until_strategy()
	await wait(0.4)
	await _tap(Vector2(game.vs.x * 0.5, game.FOE_Y))
	print("ABERTO ", game.foe_open > 0.0, " MAO ", game.foe_hand.size())
	await wait(0.6)
	mark("toque")
	await wait(4.2)
	print("FECHADO ", game.foe_open == 0.0)
	for s in 3:
		mark("lanca")
		await foe_plays(3 + s, s)
		print("MAO ", game.foe_hand.size(), " CAMPO ", game.field[1][s] != null)
	await wait(0.5)
	game._stage(true)
	await wait(0.8)
	mark("golpe")
	game._stage(false)
	await wait(0.9)
	mark("volta")
	await wait(0.2)


## A tela de efeitos, por toque de verdade: toque e arraste na roda, abas, personagem e Jogar. No fim confere se
## as escolhas chegaram a partida.
func titulo() -> void:
	var screen: Title
	while screen == null or screen.t < 0.0:
		await get_tree().process_frame
		for s: Title in game.find_children("*", "Title", false, false):
			screen = s
	var was: int = screen._foe
	mark("titulo")
	print("SORTEADO ", Kit.HEROES[game.foe])
	if args.has("pressa"):  # toques durante a entrada e em todo lugar nao valem
		for i in 12:
			_mouse(Vector2(randf_range(0, 1080), randf_range(0, 1920)), true)
			_mouse(Vector2.ZERO, false)
			await wait(0.2)
		if screen._left < INF and screen._left < Title.READY:
			push_error("uma carta respondeu antes da hora")
	while screen.t < Title.READY + 1.2:
		await get_tree().process_frame
	finger.position = screen.card_px(1) + Vector2(0, 340)
	finger.visible = true
	var got := []
	screen.chosen.connect(func(which: int) -> void: got.append(which))
	if screen._left == INF:
		await _click(screen.card_px(int(args.get("toque", 1)) - 1))
		create_tween().tween_property(finger, "modulate:a", 0.0, 0.2)
	while got.is_empty():
		await get_tree().process_frame
	if not args.has("pressa") and got != [int(args.get("toque", 1)) - 1]:
		push_error("a carta tocada nao foi a escolhida: %s" % [got])
	await wait(0.4)
	if game.foe != was or game.find_children("*", "Gear", false, false).is_empty() or not game.arena.visible:
		push_error("o titulo nao devolveu a mesa")
	mark("fim")
	await wait(0.2)
	if args.has("joga"):  # joga=3: escolhe o oponente, comeca a partida e olha se o contador e so do Mosqueteiro
		var g: Gear = game.find_children("*", "Gear", false, false)[0]
		game.meet(int(args["joga"]))
		game.script_ranks = {"hold": true}
		g.go.press()
		await _until_strategy()
		await wait(0.5)
		var his: Rounds = game.rounds[1]
		if his.visible != (game.foe == 3) or game.rounds[0].visible or his.said != 0 or his._idx.is_empty() != (game.foe != 3):
			push_error("o contador nao segue o oponente escolhido: %s" % [[game.foe, his.visible, his.said]])
		print("CONFERE")
	if not args.has("foto"):
		get_tree().quit()


func efeitos() -> void:
	while game.find_children("*", "Gear", false, false).is_empty():
		await get_tree().process_frame
	var g: Gear = game.find_children("*", "Gear", false, false)[0]
	game.gear = [[1, 1, 0, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0]]
	game.entrance = 0
	game.wear_font(int(args.get("fonte", "0")))
	g.open(0, false)
	await wait(0.3)
	mark("tela")
	if args.get("modo", "") == "numeral":
		await _gear_numeral(g)
		return
	if args.get("modo", "") == "pressa":
		await _gear_rush(g)
		return
	if args.get("modo", "") == "golpe":
		await _gear_strike(g)
		return
	if args.get("modo", "") == "mosqueteiro":
		await _gear_musketeer(g)
		return
	if args.get("modo", "") == "magia":
		await _gear_spell(g)
		return
	if args.get("modo", "") == "descarte":
		await _gear_toss(g)
		return
	if args.get("modo", "") == "som":
		await _gear_sound(g)
		return
	if args.get("modo", "") == "coringa":
		await _gear_uses(g)
		return
	await _click(g.tile_px(2))
	await _shown(g)
	await _click(_mid(g._low, g.tabs[1]))
	await wait(0.3)
	await _swipe(g._low.position + Vector2(620, 1720), g._low.position + Vector2(360, 1740))
	await _shown(g)
	await _click(_mid(g._low, g.tabs[3]))
	await wait(0.3)
	await _click(g.tile_px(2))
	await wait(0.35)
	await _click(_mid(g._top, g.faces[1]))
	await wait(0.35)
	await _click(g.tile_px(0))
	await _shown(g)
	mark("oponente")
	await _click(_mid(g._top, g.foes[2]))
	await wait(0.5)
	await _click(g.tile_px(2))
	await _shown(g)
	await _click(_mid(g._top, g.faces[0]))
	await wait(0.6)
	var want := [[[2, 2, 0, 0, 3, 0, 0], [0, 1, 0, 0, 3, 0, 0], [2, 1, 0, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0]], 0, 2]
	if [game.gear, game.entrance, game.font] != want or game.foe != 2:
		push_error("a tela nao equipou o que foi tocado: %s" % [[game.gear, game.entrance, game.font]])
	await _click(_mid(g._top, g.go))
	mark("jogar")
	await _until_strategy()
	check()
	if [game.launch, game.landing] != [2, 2] or not game.ui.visible or game.numeral.busy or game.engine.state.players[1].character != "anjo" or not game.enemy is Angel:
		push_error("a partida nao recebeu os efeitos")
	mark("fim")
	await wait(0.4)
	get_tree().quit()


func _gear_numeral(g: Gear) -> void:
	await _click(_mid(g._low, g.tabs[2]))
	await wait(0.3)
	await _click(g.tile_px(1))
	await _shown(g)
	await _click(_mid(g._top, g.faces[1]))
	await wait(0.3)
	await _click(_mid(g._low, g.tabs[2]))
	await wait(0.3)
	await _click(g.tile_px(0))
	await _shown(g)
	mark("fim")
	await wait(0.3)
	get_tree().quit()


## A aba Golpe: os extras do Mago no rosto do oponente, a Garra da Besta e os do Anjo na sua tela.
func _gear_strike(g: Gear) -> void:
	await _click(_mid(g._low, g.tabs[Gear.STRIKE]))
	await wait(0.4)
	for i: int in [1, 2, 0]:
		await _click(g.tile_px(i))
		await _shown(g)
	await _click(_mid(g._top, g.faces[1]))
	await wait(0.4)
	await _click(_mid(g._low, g.tabs[Gear.STRIKE]))
	await wait(0.4)
	mark("besta")
	if g.tiles.size() != 1:
		push_error("a Besta so tem a Garra")
	await _click(g.tile_px(0))
	await _shown(g)
	mark("anjo")
	await _click(_mid(g._top, g.foes[2]))
	await wait(0.4)
	for i: int in [1, 2, 0]:
		await _click(g.tile_px(i))
		await _shown(g)
	await _click(g.tile_px(2))
	await _shown(g)
	if game.gear != [[1, 1, 0, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0], [1, 1, 2, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0]] or not game.stand.visible:
		push_error("a aba Golpe nao equipou o que foi tocado: %s" % [game.gear])
	await _click(_mid(g._low, g.tabs[Gear.THROW]))
	await wait(0.4)
	if game.stand.visible:
		push_error("o rosto do oponente ficou na mesa")
	mark("fim")
	await wait(0.3)
	get_tree().quit()


## A aba Magia: so a Besta a tem. Cada efeito se demonstra, outra escolha interrompe o que esta na mesa, e a partida o recebe.
func _gear_spell(g: Gear) -> void:
	await _click(_mid(g._top, g.foes[2]))
	await _click(_mid(g._top, g.faces[1]))
	await wait(0.4)
	await _click(_mid(g._low, g.tabs[Gear.SPELL]))  # o Anjo nao tem efeito alternativo: a aba nao abre
	await wait(0.3)
	if g.cat == Gear.SPELL or g.tabs[Gear.SPELL].enabled:
		push_error("a aba Magia abriu para quem so tem um efeito")
	await _click(_mid(g._top, g.faces[0]))
	await _click(_mid(g._top, g.foes[1]))
	await wait(0.4)
	await _click(_mid(g._low, g.tabs[Gear.SPELL]))
	await wait(0.5)
	mark("mago")
	if g.cat != Gear.SPELL or g.tiles.size() != 2 or g._worn[Gear.SPELL].text != "Marionete":
		push_error("a aba Magia do Mago nao abriu com a Marionete")
	for i: int in [1, 0]:
		mark("mago%d" % i)
		await _click(g.tile_px(i))
		await _shown(g)
		if game.gear[0][3] != i or not game._held.is_empty() or g._stage[2].value() != 9 or not g._stage[0].is_in_group("field"):
			push_error("a demonstracao da Ilusao Arcana deixou restos: %s" % [[game.gear, game._held.size(), g._stage[2].value()]])
		await wait(0.4)
	mark("corta_mago")
	await _click(g.tile_px(1))
	await wait(1.6)
	await _click(g.tile_px(0))  # no meio do Espelho
	await wait(1.8)
	if g._trade == null or not g._trade is Puppet:
		push_error("a segunda escolha do Mago nao interrompeu a primeira")
	await _click(_mid(g._top, g.faces[1]))  # e no meio da Marionete
	await wait(0.4)
	await _click(_mid(g._low, g.tabs[Gear.SPELL]))
	await wait(0.5)
	mark("aba")
	if g.cat != Gear.SPELL or g.tiles.size() != 5 or g._worn[Gear.SPELL].text != "Pele":
		push_error("a aba Magia da Besta nao abriu com a Pele")
	for i: int in [4, 3, 4]:  # o Monstro dela, sem mexer no Q
		mark("furia%d" % i)
		if g.turn < 1.0:
			await _swipe(g._low.position + Vector2(1060, 1740), g._low.position + Vector2(36, 1740))
		else:
			await _click(g.tile_px(i))
		await _shown(g)
		if game.gear[1][6] != i - 3 or game.gear[1][3] != 0 or not game._held.is_empty() or g.tiles[0].on != 1.0 or g.tiles[i].on != 1.0 or g.tiles[7 - i].on != 0.0:
			push_error("a demonstracao da Furia Selvagem deixou restos, ou desequipou o Q: %s" % [[game.gear, game._held.size()]])
		await wait(0.4)
	await _swipe(g._low.position + Vector2(100, 1740), g._low.position + Vector2(612, 1740))
	for i: int in [1, 2, 0]:
		mark("efeito%d" % i)
		await _click(g.tile_px(i))
		await _shown(g)
		if game.gear[1][3] != i or not game._held.is_empty() or not game.grave.is_empty() or game.field[1].any(func(c: Card) -> bool: return c != null):
			push_error("a demonstracao deixou restos: %s" % [[game.gear, game._held.size(), game.grave.size(), game.field[1]]])
		await wait(0.4)
	mark("corta")
	await _click(g.tile_px(1))
	await wait(1.3)
	await _click(g.tile_px(2))  # no meio da primeira
	await wait(0.9)
	if g._trade == null or not g._trade is Brawl:
		push_error("a segunda escolha nao interrompeu a primeira")
	await _click(_mid(g._top, g.go))
	mark("jogar")
	await _until_strategy()
	check()
	if game.gear[1] != [1, 1, 0, 2, 3, 0, 1] or game.gear[0] != [1, 1, 0, 0, 3, 0, 0] or not game._held.is_empty() or not game.grave.is_empty() or Kit.swapped or g != null and is_instance_valid(g) and g._stage.size() > 0:
		push_error("a partida nao recebeu a Briga, ou sobrou algo da tela: %s" % [game.gear])
	mark("fim")
	await wait(0.4)
	print("CONFERE")
	get_tree().quit()


## A aba Coringa: as tres contagens para o seu e para o do oponente, uma cortada por outra, e a partida recebe as escolhidas.
func _gear_uses(g: Gear) -> void:
	await _click(_mid(g._low, g.tabs[Gear.USES]))
	await wait(0.5)
	mark("aba")
	if g.cat != Gear.USES or g.tiles.size() != 3 or g._worn[Gear.USES].text != "Número":
		push_error("a aba Coringa nao abriu com o Numero")
	for i: int in [1, 2, 0]:
		mark("conta%d" % i)
		await _click(g.tile_px(i))
		await _shown(g)
		if game.gear[0][5] != i or not game._held.is_empty() or g._stage.size() != 1:
			push_error("a demonstracao da contagem deixou restos: %s" % [[game.gear, game._held.size(), g._stage.size()]])
		await wait(0.3)
	mark("corta")
	for cut: Array in [[1, 0.6], [2, 1.2], [0, 0.3], [2, 0.0]]:
		await _click(g.tile_px(cut[0]))
		if cut[1] > 0.0:
			await wait(cut[1])
	await _shown(g)
	mark("dela")
	await _click(_mid(g._top, g.faces[1]))
	await wait(0.4)
	await _click(_mid(g._low, g.tabs[Gear.USES]))
	await wait(0.4)
	await _click(g.tile_px(1))
	await _shown(g)
	await _click(_mid(g._top, g.go))
	mark("jogar")
	await _until_strategy()
	check()
	if game.gear[0][5] != 2 or game.gear[1][5] != 1 or not game._held.is_empty() or Kit.swapped:
		push_error("a partida nao recebeu as contagens, ou sobrou algo da tela: %s" % [game.gear])
	mark("fim")
	await wait(0.4)
	print("CONFERE")
	get_tree().quit()


## A aba Descarte: as quatro para o seu e para o do oponente, a troca no meio de uma, e a partida recebe as escolhidas.
func _gear_sound(g: Gear) -> void:
	await _click(_mid(g._low, g.tabs[Gear.SOUND]))
	await wait(0.5)
	mark("aba")
	if g.cat != Gear.SOUND or g.tiles.size() != 15 or g._worn[Gear.SOUND].text != "Vidro":
		push_error("a aba Som nao abriu com o Vidro")
	for i in 15:  # cada um, na sua magia
		g._wheel(i)
		await _click(g.tile_px(i))
		if i % 2 == 0:  # os outros sao cortados no meio pelo seguinte
			await _shown(g)
		else:
			await wait(0.5)
		if game.tunes[0][i / 3] != i % 3 or g.tiles.size() != 15 or not g.on(Gear.SOUND, i):
			push_error("o som nao ficou equipado: %s" % [game.tunes])
	mark("passeia")
	await _swipe(g._low.position + Vector2(360, 1740), g._low.position + Vector2(900, 1740))
	await wait(0.4)
	if game.tunes[0] != [2, 2, 2, 2, 2]:
		push_error("o arraste equipou um som: %s" % [game.tunes])
	await _click(_mid(g._top, g.faces[1]))
	await wait(0.4)
	if g.tabs[Gear.SOUND].enabled:
		push_error("a aba Som abriu para quem nao tem extras")
	await _click(_mid(g._top, g.foes[2]))  # o Anjo so tem extra no Q
	await wait(0.4)
	await _click(_mid(g._low, g.tabs[Gear.SOUND]))
	await wait(0.4)
	if g.tiles.size() != 2 or g._worn[Gear.SOUND].text != "Ópera":
		push_error("a aba Som do Anjo nao abriu com a Ópera")
	await _click(g.tile_px(1))
	await _shown(g)
	mark("anjo")
	if game.tunes[2] != [0, 1, 0, 0, 0] or g._worn[Gear.SOUND].text != "Asas e coro":
		push_error("o som do Anjo nao ficou equipado: %s" % [game.tunes])
	await _click(_mid(g._top, g.go))
	mark("jogar")
	await _until_strategy()
	check()
	if game.tunes[0] != [2, 2, 2, 2, 2] or game.fx.get_children().any(func(n: Node) -> bool: return n is Tune):
		push_error("a partida nao recebeu os sons, ou sobrou um tocando")
	mark("fim")
	print("CONFERE")
	get_tree().quit()


func _gear_toss(g: Gear) -> void:
	await _click(_mid(g._low, g.tabs[Gear.TOSS]))
	await wait(0.5)
	mark("aba")
	if g.cat != Gear.TOSS or g.tiles.size() != 4 or g._worn[Gear.TOSS].text != "Arremesso":
		push_error("a aba Descarte nao abriu com o Arremesso")
	for i: int in [2, 1, 0, 2, 3]:
		mark("efeito%d" % i)
		await _click(g.tile_px(i))
		await _shown(g)
		if game.gear[0][4] != i or not game._held.is_empty() or not game.grave.is_empty():
			push_error("a demonstracao do descarte deixou restos: %s" % [[game.gear, game._held.size(), game.grave.size()]])
		await wait(0.3)
	mark("corta")
	for cut: Array in [[1, 0.7], [3, 0.2], [2, 0.4], [0, 0.5], [1, 0.0]]:  # cada uma cortada no meio pela seguinte
		await _click(g.tile_px(cut[0]))
		if cut[1] > 0.0:
			await wait(cut[1])
	await _shown(g)
	mark("dela")
	await _click(_mid(g._top, g.faces[1]))
	await wait(0.4)
	await _click(_mid(g._low, g.tabs[Gear.TOSS]))
	await wait(0.4)
	await _click(g.tile_px(2))
	await _shown(g)
	await _click(_mid(g._top, g.go))
	mark("jogar")
	await _until_strategy()
	check()
	if game.gear[0] != [1, 1, 0, 0, 1, 0, 0] or game.gear[1] != [1, 1, 0, 0, 2, 0, 0] or not game._held.is_empty() or not game.grave.is_empty() or get_tree().get_nodes_in_group("cards").any(func(c: Card) -> bool: return c._mats.size() > 3):
		push_error("a partida nao recebeu os descartes, ou sobrou algo da tela: %s" % [game.gear])
	mark("fim")
	await wait(0.4)
	print("CONFERE")
	get_tree().quit()


## Escolher o Mosqueteiro e comecar: ele senta do outro lado e joga as cartas dele.
func _gear_musketeer(g: Gear) -> void:
	await _click(_mid(g._top, g.faces[0]))
	await _click(_mid(g._low, g.tabs[Gear.STRIKE]))
	await wait(0.3)
	mark("escolhe")
	await _click(_mid(g._top, g.foes[3]))
	await wait(0.6)
	await _click(_mid(g._top, g.faces[1]))
	await wait(0.4)
	await _click(_mid(g._low, g.tabs[Gear.STRIKE]))
	await wait(0.4)
	for i: int in [1, 2, 0, 1]:
		await _click(g.tile_px(i))
		await _shown(g)
	if g.cat != Gear.STRIKE or g.tiles.size() != 3 or game.gear[3][2] != 1:
		push_error("a aba Golpe nao equipou o do Mosqueteiro: %s" % [game.gear])
	await _click(_mid(g._top, g.go))
	mark("jogar")
	await _until_strategy()
	check()
	if game.engine.state.players[1].character != "mosqueteiro" or not game.enemy is Musketeer or not game.stand.visible:
		push_error("o Mosqueteiro nao sentou a mesa")
	await wait(float(args.get("ate", 5.0)))
	mark("fim")
	get_tree().quit()


func _gear_rush(g: Gear) -> void:
	var fixed: int = get_tree().get_nodes_in_group("cards").size() - game.hand.size() - game.foe_hand.size()  # as que o jogo guarda de reserva
	for round in 3:
		for i in 25:
			match randi() % 5:
				0: await _click(_mid(g._low, g.tabs[randi() % g.tabs.size()]))
				1: await _click(_mid(g._top, (g.faces if randf() < 0.5 else g.foes).pick_random()))
				2: await _swipe(g._low.position + Vector2(620, 1720), g._low.position + Vector2(620 + randf_range(-500, 400), 1740))
				_: await _click(g.tile_px(randi() % g.tiles.size()))
			await wait(randf_range(0.0, 0.5))
		await _click(_mid(g._top, g.go))
		await _until_strategy()
		check()
		await wait(0.5)
		if game.engine.state.players[1].character != Characters.IDS[game.foe] or game.enemy is Angel != (game.foe == 2) or game.panels[1].color != Kit.TONES[game.foe][1]:
			push_error("o oponente escolhido nao e o da partida")
		if not game.grave.is_empty():
			push_error("o Cemiterio comecou a partida com %d cartas" % game.grave.size())
		if not game.find_children("*", "Gear", false, false).is_empty() or Kit.swapped or not game.ui.visible or game.numeral.busy:
			push_error("sobrou algo da tela de efeitos")
		var spare: int = get_tree().get_nodes_in_group("cards").size() - game.hand.size() - game.foe_hand.size() - fixed
		if spare != 0:
			push_error("sobraram %d cartas da demonstracao" % spare)
		for side in 2:
			if game.arena._mat.get_shader_parameter(["ink_near", "ink_far"][side]) != Kit.PRIMARY[side]:
				push_error("a mesa ficou com a cor trocada")
		mark("partida %d" % round)
		game.phase = game.Phase.BUSY
		game.engine.state.winner = round % 2
		game._end_turn()
		while game.find_children("*", "Gear", false, false).is_empty():
			await get_tree().process_frame
		g = game.find_children("*", "Gear", false, false)[0]
		await wait(0.3)
	mark("fim")
	get_tree().quit()


func _mid(on: Control, b: Control) -> Vector2:
	return on.position + b.position + b.size * 0.5


func _shown(g: Gear) -> void:
	await wait(0.1)
	while g.showing:
		await get_tree().process_frame


## Toque que passa pela interface, como o do jogador.
func _click(at: Vector2) -> void:
	await _glide(at, 0.22)
	_mouse(at, true)
	await wait(0.06)
	_mouse(at, false)


func _swipe(a: Vector2, b: Vector2) -> void:
	await _glide(a, 0.22)
	_mouse(a, true)
	for i in 12:
		await get_tree().process_frame
		var move := InputEventMouseMotion.new()
		move.position = game.get_viewport().get_final_transform() * a.lerp(b, (i + 1) / 12.0)
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		finger.position = a.lerp(b, (i + 1) / 12.0)
		Input.parse_input_event(move)
	_mouse(b, false)


func _mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = game.get_viewport().get_final_transform() * at
	e.global_position = e.position
	e.pressed = down
	Input.parse_input_event(e)


## PALAVRAS-CHAVE: estados de verdade nas regras, nas suas cartas e nas do oponente, e o toque longo em duas.
func palavras() -> void:
	await _until_strategy()
	refill(game, [5, 8, 11, 0, 3, 2])
	rig(game.engine, 1, [5, 11, 6, 4])
	while game.foe_hand.size() > 4:
		game.foe_hand.pop_back().free()
	for seat: Array in [[7, 0, 0, false], [9, 0, 1, true], [4, 0, 2, false], [3, 1, 0, false], [9, 1, 1, true], [6, 1, 2, false]]:
		_seat(seat[0], seat[1], seat[2], false)
	game._sync()
	await wait(0.5)
	mark("selos")
	var players: Array = game.engine.state.players
	await wait(0.10)
	var queen: Card = game.hand[2]
	players[0].hand[2].locked = true
	var ace: Card = game.hand[3]
	players[0].hand[3].transformed = 8
	ace.copied = 8
	ace.imprint()
	for i in [0, 2, 3]:
		players[0].hand[i].revealed = true
		game.hand[i].revealed = true
	_expose(1)
	await wait(0.40)
	for side in 2:
		players[side].protected_slots.append(0)
		var c: Card = game.field[side][1]
		players[side].field[1].main.modifiers.append({"source": "besta", "mode": "mul", "amount": 2})
		players[side].field[1].main.revealed = true
		c.revealed = true
		c.conceal(false)
		c.global_transform = game.slot_xf(side, 1, false, true)
	if args.get("modo", "") == "pressa":
		await _any_hold()
		return
	await wait(0.7)
	if args.get("modo", "") == "golpe":
		finger.visible = false
		game.script_ranks["picks"] = [1, 0, 2]
		await _to_combat(0)
		await _until_pick()
		mark("golpe")
		await _tap(_slot_point(1))
		await _until_pick()
		await _tap(_slot_point(0))
		await _until_pick()
		await wait(0.6)
		get_tree().quit()
		return
	if args.get("modo", "") == "glossario":
		await _look_up(players)
		return
	game.keywords.recording = args.has("json")
	for c: Card in [queen, game.field[0][1], game.field[1][0]]:
		await _glide(game.rig.unproject_position(c.global_transform * Vector3(-0.15 if c == queen else 0.0, 0.1, 0)), 0.30)
		if c.side == 1:
			mark("dela")
		game.press(finger.position)
		await wait(1.45)
		game.release(finger.position)
		await wait(0.40)
	finger.visible = false
	if args.has("json"):
		var rows := {}
		for leg: String in game.keywords.rows:
			rows[leg] = []
			for x: Transform3D in game.keywords.rows[leg]:
				rows[leg].append(_row(rows[leg].size() / 60.0, x, 0.0))
		_store(rows)
		return
	mark("fim")
	get_tree().quit()


func _look_up(players: Array) -> void:
	await _push(game.b_glossary)
	await wait(0.6)
	mark("glossario")
	if game.glossary._shown != range(Keywords.WORDS.size()).filter(func(i: int) -> bool: return not i in Keywords.WAITING):
		push_error("o glossario mostra palavras que ainda nao tem regra, ou esconde as que tem: %s" % [game.glossary._shown])
	await wait(1.2)
	await _filter()
	await wait(1.3)
	for side in 2:  # o x2 sai da mesa, e a Rainha da mao e destrancada
		players[side].field[1].main.modifiers.clear()
	players[0].hand[2].locked = false
	await wait(1.3)
	await _filter()
	await wait(1.0)
	mark("volta")
	await _push(game.b_glossary)  # fecha, e abre de novo ja sem elas
	await wait(0.4)
	await _push(game.b_glossary)
	await _filter()
	for row: Array in [game.hand, game.foe_hand, game.field[0], game.field[1]]:  # nada mais a vista
		for c: Card in row:
			c.revealed = false
			c.copied = 0
	for side in 2:
		players[side].protected_slots.clear()
	await wait(0.8)
	if not game.glossary._shown.is_empty() or not game.glossary._none.visible:
		push_error("sobrou palavra no glossario: %s" % [game.glossary._shown])
	await _tap(Vector2(540, 1050))
	await wait(0.3)
	if game.glossary.visible or not game.holder.visible or not game.b_ready.visible:
		push_error("o glossario nao fechou")
	mark("fim")
	get_tree().quit()


func _filter() -> void:
	var b: Plate = game.glossary.b_filter
	await _glide(b.global_position + b.size * 0.5, 0.32)
	game.pointer_down = true
	b.press()
	await wait(0.10)
	game.pointer_down = false
	finger.visible = false


## Toques de qualquer duracao em qualquer lugar, com a Besta jogando, ate dois turnos passarem.
func _any_hold() -> void:
	finger.visible = false
	game.script_ranks.erase("hold")
	game._opponent()
	var opened := 0
	var turns := 0
	var last: int = game.engine.state.turn
	for n in 260:
		var row: Array = (game.hand + game.foe_hand + game.field[0] + game.field[1]).filter(func(c: Card) -> bool: return c != null)
		var at: Vector2 = game.rig.unproject_position(row.pick_random().global_position) if randf() < 0.8 and not row.is_empty() else Vector2(randf() * 1080.0, 500.0 + randf() * 1400.0)
		game.press(at)
		await wait([0.05, 0.31, 0.45, 0.8].pick_random())
		opened += int(game.keywords._open != null)
		if randf() < 0.2:
			game.drag(at + Vector2(0, -300))
			await wait(0.05)
		game.release(game.drag_pos)
		await wait([0.02, 0.1, 0.4].pick_random())
		if n % 9 == 8 and game.b_ready.enabled:
			game.b_ready.press()
		if game.engine.state.turn != last:
			last = game.engine.state.turn
			turns += 1
	await wait(1.0)
	if game.keywords._open != null or game.keywords._shade.visible or not game.keywords._notes.is_empty():
		push_error("a explicacao ficou aberta")
	print("PALAVRAS abertas=%d turnos=%d fase=%d presas=%d" % [opened, turns, game.phase, game._held.size()])
	get_tree().quit()


## O reforco extra do Tiro de Cobertura: lado=0|1 slot=0|1|2 mesmo (os dois no mesmo slot).
func quica() -> void:
	finger.visible = false
	await _until_strategy()
	var who := int(args.get("lado", "1"))
	var slot := int(args.get("slot", "1"))
	refill(game, [2, 10, 6, 9, 1, 8, 4, 3] if who == 0 else [2, 12, 6, 10, 1, 8, 4, 3])
	rig(game.engine, 1, [5, 10, 6, 2, 3, 9, 4, 1])
	for s in 3:
		_seat([9, 6, 7][s], who, s, false)
	_seat(4, 1 - who, 1, false)
	await wait(0.5)
	var ps: PlayerState = game.engine.state.players[who]
	if who == 0:
		ps.character = "mosqueteiro"
	var jack: CardData = ps.hand.filter(func(c): return c.rank == CardData.JACK)[0]
	var prey: CardData = ps.hand.filter(func(c): return c.is_numeral())[0]
	var action := {"type": "magic", "player": who, "card": jack.id, "cards": [prey.id]}
	if who == 1:
		await game.foe_covers(action)
	else:
		await game._cover(action, game.hand.filter(func(c): return c.id == jack.id)[0], game.hand.filter(func(c): return c.id == prey.id)[0])
	await wait(0.3)
	for i in 2:
		var card: CardData = ps.hand.filter(func(c): return c.is_numeral())[0]
		var at := slot if i == 1 or args.has("mesmo") else (slot + 1) % 3
		if i == 1:
			mark("extra")
		if who == 1:
			await game.foe_throws({"type": "play", "player": 1, "card": card.id, "slot": at, "horizontal": true})
		else:
			game._try_place(game.hand.filter(func(c): return c.id == card.id)[0], at)
			while game._flying > 0:
				await get_tree().process_frame
		await wait(0.6)
	check()
	await wait(0.8)
	print("CONFERE")
	get_tree().quit()


## A sua mao: a ordem, os lacos e os gestos dela.
func mao() -> void:
	load("res://scripts/debug/magias/ensaio_mao.gd").new().open(self)


## O que cada magia faz, quais servem agora, a ultima de cada um e os efeitos em vigor.
func quadro() -> void:
	load("res://scripts/debug/magias/ensaio_quadro.gd").new().open(self)
