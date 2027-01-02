extends Node3D
## A tela da partida, em rabisco: voce, em primeira pessoa, contra a Besta, o Anjo ou o Mosqueteiro.
##
## Quem manda e o motor de regras (scripts/core): a tela pede cada jogada a ele e mostra o que aconteceu. O oponente
## joga pela IA. Por enquanto so se usa o que ja tem visual (drawn_magic e drawn_numeral de cada personagem), nao ha
## Coringas no baralho e a Compra e automatica: o Monstro e a fase de Compra esperam o visual deles.

enum View { HIGH, TILTED, LOW }
enum Phase { BUSY, STRATEGY, PICK, DRAW }

## Inclinacao em graus, distancia ate a borda de ca, altura dela na tela, e altura e distancia do inimigo.
const VIEWS := [[54.0, 9.5, 1405.0, 368.0, 23.5], [37.0, 8.2, 1390.0, 400.0, 18.0], [21.0, 7.8, 1350.0, 520.0, 17.0]]
static var FIGHT_DEPTH := 6.0         ## distancia da camera ate o meio da mesa durante o golpe
static var HAND_DEPTH := 2.87
const HAND_SCALE := 0.36
const DEAL_PACK := 0.55          ## Compra: quanto o maco leva do baralho ate abrir
const DEAL_DROP := 1.20          ## e quando o seu leque comeca a descer para a mao
const HAND_FRONT := 1.9          ## nem caco voando perto da camera tapa a mao
const SETTLE := 0.00001          ## metros: mais perto que isto do lugar, a carta da mao fica parada: mexer nela refaz tudo o que ela carrega
const SETTLE2 := SETTLE * SETTLE
const DRAG_LIFT := Vector2(0, -70)  ## a carta anda acima do dedo
const MAGNET := 170.0            ## a esta distancia, em pixels, o slot comeca a puxar a carta
const FLICK := 450.0             ## pixels por segundo: daqui para cima soltar e arremessar
const FULL_FLICK := 3500.0       ## puxao com forca total
const FLICK_WINDOW := 0.15       ## so o fim do gesto conta
const PANEL := 492.0             ## do topo do seu painel ate o pe da tela
const PANEL_FIGHT := 250.0       ## no golpe ele e a mao descem para dar palco
const TOAST_TABLE := 0.44        ## no meio da mesa (fracao da altura), sem tapar o rosto da Besta
const TOAST_LOW := 0.68          ## abaixo dos seus slots e do valor escrito neles, quando e para tocar num deles
const SAVE := "user://opcoes.cfg"
const TWICE := 0.40              ## dois toques na mesma carta do campo, com menos que isto entre eles, a devolvem
const END_AFTER := 0.30          ## da batida que tira a ultima vida ate a mesa comecar a se erguer

var view := View.TILTED
var gear := [[1, 1, 0, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0], [1, 1, 0, 0, 3, 0, 0]]  ## na ordem de Kit.HEROES: lancamento, chegada, golpe, magia (o Monstro do Mago e o Q da Besta), descarte, contagem do Coringa e o Monstro da Besta
var tunes := [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]  ## o som de cada magia (Tune.OWN), na ordem de Kit.HEROES
var me := 0                      ## quem voce e, na ordem de Kit.HEROES (a tela de escolha, Choose)
var foe := 1                     ## quem voce enfrenta, na ordem de Kit.HEROES: 1 = Besta, 2 = Anjo, 3 = Mosqueteiro
var lots := false                ## o oponente e aleatorio: draw_lots() o sorteia na hora da partida
var has_chosen := false          ## a tela de escolha ja foi usada: ela abre com a ultima escolha
var entrance := 0                ## e os universais: entrada da Magia Numeral
var font := 0                    ## e fonte
var launch: int:
	get:
		return gear[role(0)][0]
var landing: int:
	get:
		return gear[role(0)][1]
var toss_by := 0                 ## o descarte da Compra: 0 = tocar e confirmar, 1 = arrastar ao Cemiterio
var draw_by := 0                 ## e a compra: 0 = automatica, 1 = manual, no baralho
var auto_sort := true            ## a mao se arruma sozinha; falso = a ordem e a do jogador
var by_hand := true              ## a Compra espera por voce; nos roteiros antigos ela se resolve sozinha
var _dealt := -1                  ## o quadro do ultimo som de compra
var marked: Array[Card] = []     ## as escolhidas para o descarte
var _saves := true               ## nos roteiros de teste ninguem mexe nas opcoes do jogador
var stats := MatchStats.new()    ## vitorias e derrotas no aparelho
var _chooses := true             ## e a de escolha de personagem, antes dela
var _dresses := true             ## a tela de efeitos abre antes da partida; a Revanche a pula
var _ends := true                ## e a de fim, depois de cada uma
var loss := 0                    ## versao de perder vida: 0 = o golpe proprio de quem bate
var away := [1.15, 1.8]          ## distancia escolhida: a sua e a da Besta
var rig := Rig.new()
var arena := Arena.new()
var fx := Fx.new()
var throws := Throws.new()
var combat := Combat.new()
var enemy: Enemy
var stand := Node3D.new()
var holder := Node3D.new()       ## suporte da mao, preso a camera
var hand: Array[Card] = []
var field := [[null, null, null], [null, null, null]]
var extra := [[null, null, null], [null, null, null]]
var monsters: Array[Card] = [null, null]  ## os Coringas nas Zonas Monstro
var uses := {}                   ## e quantos usos cada um ja gastou, na tela: Coringa -> Uses
var summon: Card                 ## o seu Coringa levantado da Zona Monstro, a espera das escolhas
var mirrored: Card               ## e a primeira escolha da Ilusao Arcana: a carta copiada
var _float := 0.0                ## quanto ele esta acima da zona, de 0 a 1
var lives := [3, 3]
var points := [0, 0]
## A mao da Besta, sempre a vista abaixo do rosto: um leque fechado que se abre com o toque (da mesa nova).
const FOE_CARD := 78.0           ## largura da carta na mao da Besta, em pixels
const FOE_Y := 700.0             ## e a altura dela na tela
const FOE_FAN := Vector2(207.0, 0.105)  ## leque fechado: raio, em pixels, e o giro de uma carta para a outra
const SAVED := ["view", "me", "foe", "lots", "has_chosen", "gear", "tunes", "entrance", "font", "loss", "away", "reactions", "pause", "pace", "only_seen", "toss_by", "draw_by", "auto_sort"]
const SPELL_TEXT := {"Destruição de Reforço": ["Escolha um slot do oponente que ainda não lutou.", "O reforço dele é destruído."],
		"Revelação Forçada": ["Escolha 1 carta da mão do oponente.", "Se estiver oculta, ela é revelada.", "Se já estiver revelada, ela é descartada."],
	"Bênção Divina": ["Busque um Ás no baralho.", "Ele vai para a sua mão."],
	"Reforço Angelical": ["Neste turno, você pode posicionar", "mais uma carta horizontal."],
	"Visão Celestial": ["Escolha uma carta oculta do oponente.", "Ela fica revelada. Se for J, Q, K ou Coringa, também trancada."],
	"Recuperação Selvagem": ["Pegue até 2 numerais do Cemitério."],
	"Troca Predatória": ["Troque a carta de um slot por uma numeral do Cemitério.", "A nova entra oculta.", "A antiga vai para o Cemitério."],
	"Roubo Brutal": ["Troque uma carta oculta sua", "por uma oculta do oponente."],
	"Ilusão Arcana": ["Copie o valor de uma carta revelada", "para uma numeral do seu campo."],
	"Tiro de Cobertura": ["Descarte 1 carta da mão.", "Neste turno, cabe mais um reforço."],
	"Rajada Reveladora": ["Descarte até 3 cartas da mão.", "Revele até a mesma quantidade do oponente."],
	"Recarga Rápida": ["Neste turno, o próximo J ou Q", "descarta da mão do oponente, às cegas."],
	"Tiro Certeiro": ["Uma carta do campo do oponente perde 1 por carta", "que suas magias descartaram neste turno e no anterior."],
	"Proteção Divina": ["Escolha um slot seu.", "Neste turno, as magias do oponente não podem mirá-lo."],
	"Fúria Selvagem": ["Escolha uma carta do seu campo.", "O valor dela dobra neste turno."],
	"Substituição Arcana": ["Troque a carta de um slot por uma numeral.", "A nova entra revelada.", "A antiga volta para a mão do dono do slot."]}
const LOCKED := "Trancada até a próxima Compra"
const FOE_OPEN := 4.0            ## segundos que ela fica aberta depois do toque
var foe_hand: Array[Card] = []
var foe_open := 0.0
var foe_face := 172.5            ## largura do rosto na tela, em pixels
var turn := 1
var phase := Phase.BUSY
var engine: MatchEngine
var ai: AiPlayer
var dragging: Card
var selected: Card
var fresh: Card                  ## a numeral ja escolhida para o Q levantado
var _lit := {}                   ## o que pode ser tocado agora -> como as regras o chamam
var _spots := {}                 ## e os seus slots vazios que tambem podem: slot -> o mesmo
var _lit_for: Array              ## e para que escolha
var drag_pos := Vector2.ZERO
var press_pos := Vector2.ZERO
var pointer_down := false
var _path := []                  ## por onde o dedo passou: instante e lugar
var _held := {}                  ## cartas que o Carimbo leva
var _raised := {}                ## e as que ele copia, um pouco para fora da mao
var _model: Card                 ## a que o As copia, ou o J atinge, se for solto agora
var _spell: Node                 ## a magia que esta acontecendo, sua ou do oponente, no anuncio (Voice) ou no efeito (Runes)
var reactions := 0               ## reacoes de cada um por fase, na proxima partida; 0 = desligadas
var pause := 0                   ## segundos do aviso depois de cada magia; 0 = desligado
var pace := Pace.WAIT           ## o que o combate faz quando a escolha do slot seria automatica
var pacer: Pace
var numeral := Numeral.new()
var casting := Casting.new()     ## o toque de seis magias da Besta, do Anjo e do Mosqueteiro
var keywords: Keywords = Inspect.new()
var tabletop := Tabletop.new()   ## os montes, os valores a giz, o anuncio das fases e o olho
var spells := Spells.new()      ## o que cada magia faz, quais servem agora, a ultima de cada um e os efeitos em vigor
var reach := Reach.new().setup(self)  ## os alvos da magia levantada chegam perto
var ties := Ties.new()           ## a ordem da sua mao e o que se escreve em volta dela
var rounds: Array[Rounds] = [Rounds.new(), Rounds.new()]  ## os contadores do Mosqueteiro, o seu e o do oponente
var only_seen := false          ## o glossario oculta as palavras que nao estao a vista
var _acting := false            ## o oponente esta no meio de uma jogada
var _round := 0                 ## conta as Estrategias: a IA de uma que ja acabou se cala
var _deals := {}                 ## cartas a caminho da mao na Compra: instante, ordem, quantas sao e de onde saem
var _pulse := 0.0                ## relogio do gesto: um engasgo do aparelho nao conta como dedo parado
var _tail: Array[Ribbon] = []
var picked := -1
var chosen := -1                 ## slot seu cuja carta foi tocada: os botoes dela estao abertos
var chosen_extra := false        ## a tocada foi o reforco
var chosen_card: Card            ## e qual deles, quando ha mais de um no slot
var swapping := -1               ## slot que espera a carta da mao que vai tomar o lugar
var grave: Array[Card] = []
var asks := false                ## sair da Estrategia com magia ou Monstro por usar pede um segundo toque; os roteiros nao perguntam
var sure := false                ## o Pronto espera esse segundo toque
var _opened := 0.0               ## quando os botoes da carta tocada se abriram
var script_ranks := {}           ## roteiro de gravacao: "hand" fixa a mao, "picks" os slots da Besta, "hold" a impede de jogar

var ui := CanvasLayer.new()
var panels: Array[Plate] = []
var b_glossary: Plate
var glossary: Glossary
var journal: Journal             ## o registro das jogadas
var graveyard: Graveyard         ## o Cemiterio aberto
var wound := Shots.new()
var _samples := 0                ## conta as amostras de perder vida: so a ultima continua
var _real_loss := false          ## falso quando e so amostra
var b_ready: Plate
var b_back: Plate
var b_swap: Plate
var b_toss: Plate               ## Descartar, enquanto ha cartas escolhidas na Compra
var l_phase: Pause.TurnPlate      ## a placa do turno, que abre a pausa
var halt: Pause
var _phase_name := ""            ## como esta no codigo, para reescrever quando o idioma muda
var toast: Plate
var foe_tag: Plate               ## "Pronta", ao lado do leque da Besta
var _foe_ready := false          ## ela ja bateu na mesa e espera o combate
var _toasts := 0                 ## conta os avisos: so o ultimo se esconde sozinho
var vs: Vector2
var _time := 0.0
var _flying := 0
var _coming_back := []
var _launched: Card              ## a sua carta em voo, que ainda pode estar sobre o painel
var _cut := Kit.material("plate")
var _fighting := false
## A partida esta na mesa, e pode ser pausada. So nela o Voltar do Android nao fecha o jogo.
var playing := false:
	set(on):
		playing = on
		get_tree().quit_on_go_back = not on
static var _next := ""           ## por que a cena recomecou: "again" = Reiniciar, "title" = Sair, "lesson" = uma aula do Tutorial
static var _kept := {}           ## e as escolhas que ela leva
static var _class := 0           ## a aula aberta, de 1 a 3; 0 = nenhuma
static var from_class := false   ## o titulo volta de uma aula: ele abre direto na aba Tutorial
const FOR_CLASS := {"view": View.TILTED, "me": 0, "foe": 1, "lots": false, "loss": 0, "reactions": 0, "pause": 0, "pace": 0, "toss_by": 0, "draw_by": 0, "auto_sort": true}   ## na aula valem estas
var lesson := 0                  ## a aula desta partida
var _own := {}                   ## as escolhas do jogador, guardadas enquanto a aula usa as dela
var _stand_move: Tween
var _stage_move: Tween


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_saves = not args.has("demo")
	by_hand = _saves or args.has("mao")
	toss_by = int(args.get("descarte", 0))
	draw_by = int(args.get("compra", 0))
	var came := _next
	_next = ""
	Prefs.start(_saves and not args.has("voce") and not args.has("idioma"), get_viewport(), args.get("idioma", ""))
	if _saves:
		_load()
	if came != "":
		for k: String in _kept:
			set(k, _kept[k])
		_kept = {}
	if came in ["lesson", "again"]:
		lesson = _class
	elif args.get("demo", "") == "tutorial" and came == "" and not args.has("onde"):
		_class = int(args.get("opcao", "1"))   # o roteiro entra direto na aula
		lesson = _class
	if lesson > 0:   # nada do que se faz numa aula muda as opcoes nem as estatisticas
		_saves = false
		by_hand = true
		for k: String in SAVED:
			_own[k] = get(k)
		for k: String in FOR_CLASS:
			set(k, FOR_CLASS[k])
	view = int(args.get("view", view)) as View
	var against_mage: bool = args.get("foe", "") == "mago"   # nos roteiros: voce e o "rival", contra o Mago
	foe = 0 if against_mage else int(args.get("rival", foe))
	me = clampi(int(args.get("rival" if against_mage else "voce", 1 if against_mage else me)), 0, Kit.HEROES.size() - 1)
	if me == foe:  # os dois precisam ser diferentes
		foe = 2 if me == 1 else 1
	Kit.sit(0, me)
	if args.has("voce") or against_mage:
		_saves = false  # e so debug: nao mexe nas opcoes nem nas estatisticas do jogador
	Kit.face(foe)
	reactions = int(args.get("reactions", reactions))
	pause = int(args.get("pause", pause))
	for worn: Array in gear:
		worn[0] = int(args.get("launch", worn[0]))
		worn[1] = int(args.get("landing", worn[1]))
		worn[5] = int(args.get("usos", worn[5]))
	font = int(args.get("fonte", font))
	numeral.entrance = entrance
	_dresses = args.get("onde", args.get("demo", "efeitos")) in ["efeitos", "titulo", "escolha", "config"]
	_chooses = args.get("onde", args.get("demo", "escolha")) == "escolha" and not against_mage and not args.has("voce")
	_ends = args.get("demo", "fim") == "fim"
	if font > 0:
		Kit.use_font(font)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Kit.VOID
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(rig)
	rig.add_child(holder)
	# O vazio e desenhado como a mesa e as cartas, para o preto ser o mesmo em qualquer aparelho.
	var sky := MeshInstance3D.new()
	sky.mesh = QuadMesh.new()
	sky.mesh.size = Vector2(200, 200)
	sky.material_override = Kit.flat(Kit.VOID)
	sky.position.z = -70.0
	sky.layers = 1 | Graveyard.LAYER
	rig.add_child(sky)
	Arena.arrange(args.get("mesa", "1"))
	Rig.sit(args.get("persp", "longe"))
	foe_face = float(args.get("rosto", foe_face))
	if not Rig.seat.is_empty():
		HAND_DEPTH = 2.87 * Rig.FAR  # a cena pode recomecar: sempre a partir da medida original
		FIGHT_DEPTH = 6.0 * Rig.FAR
		Combat.DEPTH = 5.3 * Rig.FAR  # senao o duelo fica atras das cartas da mesa
		Combat.RIVAL = 1.90
		Combat.CHAMP = 2.15
		Arena.AIR = 0.35
	add_child(arena)
	add_child(fx.setup(rig))
	throws.fx = fx
	throws.arena = arena
	throws.rig = rig
	add_child(throws)
	combat.fx = fx
	combat.arena = arena
	combat.rig = rig
	combat.ui = ui
	add_child(combat)
	add_child(stand)
	_seat_foe()
	add_child(numeral.setup(self))
	add_child(keywords.setup(self))
	_interface(not args.has("demo") and lesson == 0)
	add_child(casting.setup(self))
	tabletop.speaks = by_hand and lesson == 0
	asks = tabletop.speaks
	add_child(tabletop.setup(self))
	casting.dress()
	_arrange()
	get_viewport().size_changed.connect(_arrange)
	RenderingServer.frame_pre_draw.connect(_open_panel)
	if args.has("demo"):
		add_child(Demo.new().setup(self, args))
	elif came == "" and OS.has_feature("windows") and not args.has("grava"):
		get_window().size = Vector2i(540, 960)
		get_window().move_to_center()
	_new_match()
	var teach: Lesson
	if lesson > 0:
		teach = Lesson.make(lesson).setup(self)
	_status("Compra")
	_sync()
	var title: Title
	if came == "title" or came == "" and (not args.has("demo") or args.get("onde", args["demo"]) in ["titulo", "config"] or args.has("abertura")):
		title = Title.new().setup(self, int(args.get("titulo", 0)))
		add_child(title)
	await fx.warm_up()
	if title != null:
		await title.play()  # Novo Jogo e Partida Rapida levam ao mesmo lugar: a escolha de personagem
		title.queue_free()
	if not came in ["again", "lesson"]:
		await _dress()
	if teach != null:
		add_child(teach)
		teach.done.connect(start_over.bind(false))
	if range(2).any(func(p: int) -> bool: return engine.state.players[p].character != Characters.IDS[role(p)]):  # escolhidos agora
		_new_match()
		_sync()
	playing = true
	_draw_phase(0.8)


## Reiniciar ou Sair, da pausa: a cena recomeca do zero, com as mesmas escolhas. "again" = direto na partida; falso = no titulo.
## A partida largada no meio nao entra nas estatisticas. Numa aula, sair volta a aba Tutorial.
func start_over(again: bool) -> void:
	from_class = lesson > 0 and not again
	if not again:
		_class = 0
	for k: String in SAVED:
		_kept[k] = _own.get(k, get(k))
	_save()
	_begin_again("again" if again else "title")


## Do titulo para uma aula. "rival" e quem voce ia enfrentar: o do titulo e so um sorteio.
func start_lesson(which: int, rival: int) -> void:
	_class = which
	for k: String in SAVED:
		_kept[k] = rival if k == "foe" else get(k)
	_begin_again("lesson")


func _begin_again(why: String) -> void:
	RenderingServer.set_default_clear_color(Lesson.DARK)   # enquanto a cena recarrega so se ve esta cor
	_next = why
	playing = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


# --------------------------------------------------------------------- camera

## Encaixa tudo na tela atual, e de novo se ela mudar: janela, barra do navegador, celular girado.
func _arrange() -> void:
	vs = get_viewport().get_visible_rect().size
	for tw in [_stand_move, _stage_move]:
		if tw != null:
			tw.custom_step(9.0)  # o que estava a caminho chega antes
	rig.widen(vs.x)
	panels[1].place(Rect2(20, 18, 610, 80))
	b_glossary.place(Rect2(vs.x - 270, 112, 250, 150))
	glossary.place(Rect2(20, vs.y - glossary.tall() - 20, vs.x - 40, glossary.tall()))
	wound.place(Rect2(Vector2.ZERO, vs))
	panels[0].place(Rect2(20, vs.y - (PANEL_FIGHT if _fighting else PANEL), 610, 80))
	l_phase.place(Rect2(vs.x - 430, 18, 410, 80))
	b_ready.place(Rect2(vs.x - 430, vs.y - PANEL, 410, 80))
	pacer.place(Rect2(20, vs.y - PANEL - 100, vs.x - 40, Pace.TALL))
	toast.place(Rect2(vs.x * 0.5 - 380, toast.position.y, 760, 104))
	foe_tag.place(Rect2(vs.x * 0.5 + 230, FOE_Y + 42.0 + (vs.y - 1920.0) * 0.5, 170, 60))
	b_toss.place(Rect2(vs.x * 0.5 - 200, vs.y - PANEL - 118, 400, 92))
	throws.desk = _ref(vs.y - PANEL - 20.0)
	_place_camera()


func _place_camera() -> void:
	rig.move(_fight_xf() if _fighting else _view_xf(), 0.0)
	stand.global_transform = _stand_xf()
	_give_room(not _fighting)


## Altura na tela de verdade -> altura na tela de 1080 x 1920 em que a camera foi montada.
func _ref(y: float) -> float:
	return y - (vs.y - 1920.0) * 0.5


## O icone dela vive entre o painel e a borda de la da mesa. No golpe e na troca de visao, sem limite.
func _give_room(on: bool) -> void:
	enemy.room = Vector2(_ref(208.0), FOE_Y - 75.0) if on else Enemy.ANYWHERE


func _view_xf() -> Transform3D:
	if not Rig.seat.is_empty():
		return Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(Rig.seat[2])), Vector3(0, Rig.seat[0], Rig.seat[1]))
	var v: Array = VIEWS[view]
	var b := Basis(Vector3.RIGHT, -deg_to_rad(v[0]))
	return Transform3D(b, Vector3(0, 0, Arena.HALF.y) - b * rig.at(Vector2(540, v[2] + _tall() * 0.35), v[1] * away[0] * Arena.ZOOM))


## Quanto a tela passa de 1080 x 1920. A mesa desce para perto do seu painel.
func _tall() -> float:
	return maxf(0.0, vs.y - 1920.0)


## A mesma inclinacao da visao escolhida, mais perto e centrada no meio da mesa.
func _fight_xf() -> Transform3D:
	var b := Basis(Vector3.RIGHT, -deg_to_rad(VIEWS[view][0]))
	return Transform3D(b, b * -rig.at(Vector2(540, 1130), FIGHT_DEPTH))


## A Besta fica no vazio, bem alem da mesa, virada para a camera.
func _stand_xf() -> Transform3D:
	if not Rig.seat.is_empty():
		# Logo atras da borda de la, com o rosto na altura dos olhos de quem senta.
		var tip := Basis(Vector3.RIGHT, -deg_to_rad(Rig.seat[2] * 0.80))
		return Transform3D(tip, _view_xf() * rig.at(enemy.seat(Vector2(540, FOE_Y - 85.0 - foe_face * 0.62)), 11.4 * 310.0 / foe_face) - tip * enemy.anchor())
	var v: Array = VIEWS[view]
	var tilt := Basis(Vector3.RIGHT, -deg_to_rad(v[0] * 0.80))
	# A distancia dela e contada a partir do campo: afastar voce nao a traz para perto da mesa.
	var far: float = v[1] * away[0] * Arena.ZOOM + (v[4] - v[1]) * away[1]
	return Transform3D(tilt, _view_xf() * rig.at(Vector2(540, v[3] + _tall() * 0.05), far) - tilt * enemy.anchor())


func next_view() -> void:
	set_view((view + 1) % 3)


func set_view(v: int) -> void:
	view = v as View
	_give_room(false)
	rig.move(_view_xf(), 0.6, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	var from := stand.global_transform
	var to := _stand_xf()
	if _stand_move != null:
		_stand_move.kill()
	_stand_move = create_tween()
	_stand_move.tween_method(func(t: float): stand.global_transform = from.interpolate_with(to, t), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_stand_move.tween_callback(func(): _give_room(not _fighting))


# ------------------------------------------------------------------ interface

func _plate(t := "", fs := 36, button := false) -> Plate:
	var p := Plate.new().setup(Rect2(), t, fs, button)
	ui.add_child(p)
	return p


## Cria as placas; quem poe cada uma no lugar e _arrange().
func _interface(playable: bool) -> void:
	add_child(ui)
	ui.add_child(ties.join(self))  # por baixo das placas
	ui.add_child(spells.join(self))
	b_glossary = _plate("Glossário", 36, true)
	b_glossary.pressed.connect(func(): open_glossary(not glossary.visible))
	for side in 2:
		var p := _plate()
		p.player = side
		p.color = Kit.ACCENT[side]
		panels.append(p)
	l_phase = Pause.TurnPlate.new().setup(Rect2(), "", 36, true)
	l_phase.game = self
	ui.add_child(l_phase)
	b_ready = _plate("Pronto", 44, true)
	b_ready.pressed.connect(_on_ready)
	b_ready.enabled = false
	pacer = Pace.new()
	pacer.start(pace)
	pacer.changed.connect(_on_pace)
	ui.add_child(pacer)
	b_back = _plate("Devolver", 38, true)
	b_back.pressed.connect(_take_back)
	b_swap = _plate("Trocar", 38, true)
	b_swap.pressed.connect(_start_swap)
	b_toss = _plate("Descartar", 44, true)
	b_toss.visible = false
	b_toss.pressed.connect(_toss_marked)
	_close_choice()
	panels[0].material = _cut
	b_ready.material = _cut
	toast = _plate("", 50)
	toast.visible = false
	foe_tag = _plate("Pronta", 30)
	foe_tag.color = Kit.ACCENT[1]
	foe_tag.visible = false
	glossary = Glossary.new().build(keywords)
	glossary.visible = false
	glossary.only_seen = only_seen
	glossary.filtered.connect(func(on: bool) -> void:
		only_seen = on
		_save())
	ui.add_child(glossary)
	journal = Journal.new().setup(self)
	add_child(journal)
	graveyard = Graveyard.new().setup(self)
	add_child(graveyard)
	var over := CanvasLayer.new()
	over.layer = 3
	add_child(over)
	wound.setup(Rect2())
	wound.visible = false
	wound.rig = rig
	wound.fx = fx
	wound.arena = arena
	wound.hit.connect(_on_wound)
	over.add_child(wound)
	ui.add_child(ties.top)
	ties.plain = not playable and lesson == 0
	spells.dress()
	spells.plain = not playable
	halt = Pause.new().setup(self)
	add_child(halt)
	l_phase.pressed.connect(halt.touch)
	set_process_input(playable)
	set_process_unhandled_input(playable)
	_status("Estratégia")


## A carta arrastada, recem-lancada ou que volta para a mao passa por cima do seu painel: ele se abre no contorno dela.
func _open_panel() -> void:
	if not is_inside_tree():
		return   # a cena esta recomecando
	_coming_back = _coming_back.filter(func(c): return is_instance_valid(c) and c in hand and c != dragging and c.position.distance_to(_hand_xf(hand.find(c)).origin) > 0.05)
	var over := _coming_back.slice(-2)
	over.append_array(_deals.keys().filter(func(c): return is_instance_valid(c) and c.side == 0))
	over.append_array(_held.keys().filter(func(c): return is_instance_valid(c) and c.side == 0 and c.visible))
	over = over.slice(-11)
	if dragging != null or _launched != null:
		over.append(dragging if dragging != null else _launched)
	var corners := PackedVector2Array()
	for c: Card in over:
		for p: Vector3 in Card.CORNERS:
			corners.append(rig.unproject_position(c.body.global_transform * p))
	if _spell is Voice or _spell is Redraw:
		corners.append_array(_spell.cuts().slice(0, 48 - corners.size()))
	elif _spell != null and _spell.is_inside_tree():
		for mark: MeshInstance3D in _spell.flying().slice(0, 12 - over.size()):
			for p: Vector3 in Card.CORNERS:
				corners.append(rig.unproject_position(mark.global_transform * Vector3(p.x, signf(p.y) * 0.5, 0)))
	_cut.set_shader_parameter("open", corners.size() / 4)
	corners.resize(48)
	_cut.set_shader_parameter("corner", corners)


## O glossario so abre quando o jogo espera por voce. Ele fica no lugar da mao.
func open_glossary(on: bool) -> void:
	if on == glossary.visible or on and (phase == Phase.BUSY or _spell is Voice or _spell is Beam):
		return
	if on:
		selected = null
		unmark()
		_close_choice()
		if phase == Phase.STRATEGY:
			arena.clear_marks()
		glossary.open()
		fx.sfx("inspect-open", 1.04, -4.0)
	else:
		glossary.visible = false
		fx.sfx("ui-tap", 0.92, -5.0)
	b_glossary.text = "Fechar" if on else "Glossário"
	for node in [holder, panels[0], b_ready]:
		node.visible = not on


## Uma das telas de consulta esta aberta: o combate espera, e uma magia do oponente a fecha.
func reading() -> bool:
	return glossary.visible or journal.open or graveyard.open or spells.open


## Elas so abrem quando o jogo espera por voce.
func may_read() -> bool:
	return phase != Phase.BUSY and not _fighting and not numeral.busy and dragging == null and not _spell is Voice and not _spell is Beam


func _close_menus() -> void:
	journal.dismiss()
	graveyard.dismiss()
	spells.show_board(false)
	open_glossary(false)


## Corta a amostra que estiver no ar. Ela pode ter deixado so os cacos do rosto.
func hush() -> void:
	_samples += 1
	wound.stop()
	_face(true)


## Mostra como cada um destes lados perde uma vida, sem que nenhuma saia.
func rehearse(version: int, sides: Array) -> void:
	hush()
	var mine := _samples
	_real_loss = false
	for side: int in sides:
		await _windup(side, version)
		if mine != _samples:
			return
		await wound.play(version, side, false, _strike(side))
		if mine != _samples:
			return
		if side == 1 and version == 1:
			enemy.mended()
		_face(true)
		await fx.wait(0.25)
		if mine != _samples:
			return


## No titulo o oponente na mesa e so um sorteio: "rival" diz quem e o de verdade.
func _save(rival := foe) -> void:
	if not _saves:
		return
	var file := ConfigFile.new()
	for k in SAVED:
		file.set_value("opcoes", k, rival if k == "foe" else get(k))
	file.save(SAVE)


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE) == OK:
		var before := [file.get_value("opcoes", "launch", 1), file.get_value("opcoes", "landing", 1)]
		gear = [before.duplicate(), before]  # guardados quando valiam para os dois
		for k in SAVED:
			set(k, file.get_value("opcoes", k, get(k)))
		while gear.size() < Kit.HEROES.size():
			gear.append([1, 1])  # guardados antes de este personagem chegar
		for worn: Array in gear:
			while worn.size() < 7:
				worn.append(3 if worn.size() == 4 else 0)  # e antes de cada um ter o seu golpe e o efeito da sua magia
		while tunes.size() < Kit.HEROES.size():
			tunes.append([0, 0, 0, 0, 0])


func pick_versions(new_launch: int, new_landing: int, both := false) -> void:
	for side in 2 if both else 1:
		gear[role(side)][0] = new_launch
		gear[role(side)][1] = new_landing


func _status(name: String) -> void:
	_phase_name = name
	l_phase.text = Lang.say("Turno %d · %s") % [turn, Lang.say(name)]


func _sync() -> void:
	for side in 2:
		panels[side].lives = lives[side]
		panels[side].points = points[side]
	# As que ainda estao no ar nao contam.
	panels[0].hand = hand.filter(func(c: Card): return not _deals.has(c)).size()
	panels[1].hand = foe_hand.filter(func(c: Card): return not _deals.has(c)).size()


func _say(t: String, side := -1, time := 1.1, y := TOAST_TABLE) -> void:
	_toasts += 1
	var mine := _toasts
	toast.text = t
	toast.position.y = vs.y * y
	toast.color = Kit.ACCENT[side] if side >= 0 else Kit.CREAM
	toast.visible = true
	toast.pop(0.6)
	await fx.wait(time)
	if mine == _toasts:
		toast.visible = false


## O aviso esta no pe da mesa, onde ficam o olho e os botoes.
func warns_low() -> bool:
	return toast.visible and toast.position.y > vs.y * (TOAST_LOW - 0.01)


# ----------------------------------------------------------------------- mao

## Altura de uma carta que cai num monte de "i".
func _stack(i: int) -> float:
	return 0.03 + i * Tabletop.THICK


## De onde a carta sai do baralho: "k" acima do topo dele.
func deal_from(k: int) -> Transform3D:
	return rig.goal.affine_inverse() * Transform3D(Basis(Card.lying(false)).scaled(Vector3.ONE * Arena.PILE), Arena.DECK + Vector3.UP * (tabletop.deck_top() + 0.02 * k))


func _new_match() -> void:
	var config := MatchConfig.new()
	config.characters.assign([Characters.IDS[me], Characters.IDS[foe]])
	config.numerals_only = true  # so as magias e Magias Numerais que ja tem visual
	config.reactions = reactions
	engine = MatchEngine.new(config)
	graveyard.follow(engine)
	if _saves:  # os roteiros nao contam
		stats.follow(engine)
	# Quem ainda nao tem a sua Magia Numeral desenhada nao guarda cartas para ela.
	ai = AiPlayer.new(engine, 1, {} if engine.rules_of(1).drawn_numeral else {"numeral_reserve_at": 99})
	if script_ranks.has("hand"):
		Demo.rig(engine, 0, script_ranks["hand"])
	if script_ranks.has("foe_hand"):
		Demo.rig(engine, 1, script_ranks["foe_hand"])
	turn = engine.state.turn
	for side in 2:
		if not rounds[side].is_inside_tree():
			rounds[side].setup(self, side)
	lives = [engine.state.players[0].lives, engine.state.players[1].lives]
	points = [0, 0]


## Antes da partida: quem joga contra quem, e depois os efeitos.
func _dress() -> void:
	if _chooses:
		var choice := Choose.new().setup(self)
		add_child(choice)
		await choice.done
		choice.queue_free()
	if _dresses:
		var screen := Gear.new().setup(self)
		add_child(screen)
		await screen.done
		screen.queue_free()


## Quem joga daquele lado, na ordem de Kit.HEROES.
func role(side: int) -> int:
	return me if side == 0 else foe


## O que a tela de escolha decidiu. "them" negativo = aleatorio: ate o sorteio o outro lado fica sem nome e na cor do giz.
func sit_down(who: int, them: int) -> void:
	has_chosen = true
	lots = them < 0
	be(who)  # mesmo que seja o de antes: a tela de escolha usa a sua cor para lancar a carta do oponente
	if lots:
		if foe == me:
			meet(_rivals()[0])
		Kit.NAMES[1] = "?"
		Kit.PRIMARY[1] = Kit.CREAM.darkened(0.35)
		Kit.ACCENT[1] = Kit.CREAM
	else:
		foe = -1  # mesmo que seja o de antes: as cores podem ser as do sorteio
		meet(them)
	arena.tint()
	_save()


func _rivals() -> Array:
	return range(Kit.HEROES.size()).filter(func(i: int) -> bool: return i != me)


## O aleatorio, na hora de a partida comecar.
func draw_lots() -> void:
	if lots:
		foe = -1
		meet(_rivals().pick_random())


## Troca de personagem do seu lado: o nome e tudo o que tem a sua cor.
func be(who: int) -> void:
	var old: Color = Kit.TONES[me][1]
	me = who
	Kit.sit(0, who)
	for p: Plate in ui.find_children("*", "Plate", true, false) + wound.find_children("*", "Plate", true, false):
		if p.color == old:
			p.color = Kit.ACCENT[0]
			p.redo()
	arena.tint()
	for c: Card in get_tree().get_nodes_in_group("cards"):
		if c.side == 0:
			c.param("ink", Kit.ACCENT[0])


## Poe do outro lado da mesa quem voce vai enfrentar.
func _seat_foe() -> void:
	enemy = [Wizard, Beast, Angel, Musketeer][foe].new()
	stand.add_child(enemy)
	enemy.setup(rig)
	wound.enemy = enemy


## Troca de oponente entre as partidas: o rosto, o nome e tudo o que tem a cor dele.
func meet(who: int) -> void:
	if who == foe:
		return
	foe = who
	Kit.face(who)
	enemy.queue_free()
	_seat_foe()
	stand.global_transform = _stand_xf()
	_give_room(true)
	for p: Plate in panels:
		p.redo()  # os coracoes riscados tem a cor de quem os tirou
	panels[1].color = Kit.ACCENT[1]
	foe_tag.color = Kit.ACCENT[1]
	arena.tint()
	for c: Card in get_tree().get_nodes_in_group("cards"):
		if c.side == 1:
			c.param("ink", Kit.ACCENT[1])


func wear_font(i: int) -> void:
	font = i
	Kit.use_font(i)
	for c in get_tree().get_nodes_in_group("cards"):
		(c as Card).param("atlas", Kit.ATLAS)
	numeral.text.font = Kit.FONT
	glossary.wear_font()
	tabletop.wear_font()


## Compra automatica: os dois enchem a mao, o oponente usa a magia de Compra que tiver e a Estrategia comeca.
func _draw_phase(time: float) -> void:
	if by_hand:
		await _draw_by_hand(time)
		return
	await _draw_up(time)
	if not script_ranks.has("hold"):
		await _foe_blesses()
		while await _draw_up(0.0):  # magia anulada: as duas maos perderam uma carta, e ainda e a Compra
			await _foe_blesses()
	for p in 2:
		engine.apply({"type": "ready", "player": p, "value": true})
	if not script_ranks.has("fight"):
		_strategy()


## Enche as duas maos. Falso quando ninguem comprou nada.
## "who" diz de quem e a vez de comprar e "count", ate quantas.
func _draw_up(time: float, who := [0, 1], count := 99, quick := false) -> bool:
	var since := engine.events.size()
	for p: int in who:
		engine.apply({"type": "draw", "player": p, "count": mini(count, engine.state.players[p].hand_limit())})
	_status("Compra")
	if not tabletop.settled():
		_flying += 1  # ate elas voltarem ao baralho ninguem usa magia: as cartas novas ja estao nas regras e ainda nao na tela
		_update_ready()
		await tabletop.restored()
		_flying -= 1
		_update_ready()
	var had := [hand.size(), foe_hand.size()]
	var torn := _burned(since)
	# As que a Furia Sanguinaria ja descartou tambem chegam, e so depois sao rasgadas.
	var row: Array[CardData] = _as_drawn(1, since, torn[1])
	_foe_draws(row.size() - foe_hand.size())
	for i in range(had[1], foe_hand.size()):  # sob a Visao Arcana elas ja chegam reveladas
		var card := row[i]
		if torn[1].has(card):
			_unmask(foe_hand[i], card)
		elif card.revealed:
			_unmask(foe_hand[i], card)
			foe_hand[i].revealed = true
			foe_hand[i].conceal(false)
	_fill(_as_drawn(0, since, torn[0]).filter(func(card: CardData): return hand.all(func(c: Card): return c.id != card.id)))
	var drew: bool = hand.size() > had[0] or foe_hand.size() > had[1]
	time = maxf(time, deal(hand.size() - had[0], foe_hand.size() - had[1], quick))
	_sync()
	await fx.wait(time)
	if not (torn[0] + torn[1]).is_empty():
		await _tear(torn)
		await _draw_up(0.0, who)  # quem as perdeu compra de novo ate encher a mao
	return drew


# --------------------------------------------------------- a Compra, por voce

## A Compra jogada: cada um descarta ate 4 ocultas, compra ate encher a mao e marca Pronto, na ordem que quiser.
func _draw_by_hand(time: float) -> void:
	_status("Compra")
	await _draw_up(time, [1] if draw_by == 1 else [0, 1])
	phase = Phase.DRAW
	_round += 1
	marked.clear()
	_update_ready()
	if draw_by == 1 and not tabletop.speaks and engine.check({"type": "draw", "player": 0, "count": 1}) == "":  # o anuncio da Compra ja diz
		_say("Toque no baralho para comprar", -1, 1.6)
	if not script_ranks.has("hold"):
		_foe_draw()


## O que ela faz na Compra: a magia de Compra que tiver, os descartes, as compras e o Pronto. Uma coisa por vez, e nunca por cima da sua.
func _foe_draw() -> void:
	var mine := _round
	await fx.wait(0.7)
	while mine == _round and phase == Phase.DRAW and not engine.state.players[1].ready:
		while _flying > 0 or _spell != null or not _deals.is_empty() or dragging != null:
			await get_tree().process_frame
		if mine != _round or phase != Phase.DRAW:
			return
		var action: Dictionary = script_ranks["decide_draw"].call() if script_ranks.has("decide_draw") else ai.decide()
		_acting = true
		match action.get("type"):
			"magic":
				if engine.state.players[1].character == "besta":
					await foe_recovers(action)
				else:
					await foe_grants(action)
				await _refill(0.0, true)  # anulada, ela tira uma carta de cada mao
				await fx.wait(0.4)
			"discard":
				await foe_discards(action)
				await fx.wait(0.2)
			"draw":
				await _draw_up(0.0, [1])
			_:
				engine.apply({"type": "ready", "player": 1, "value": true})
				foe_tag.pop(0.5)
				fx.sfx("ui-ready", 0.88, -5.0)
				_acting = false
				_update_ready()
				_leave_draw()
				return
		_acting = false


## Com os dois prontos comeca a Estrategia.
func _leave_draw() -> void:
	if phase != Phase.DRAW or engine.state.phase == MatchState.Phase.DRAW:
		return
	_close_menus()
	_let_go()
	unmark()
	phase = Phase.BUSY
	_update_ready()
	while _flying > 0 or _spell != null or not _deals.is_empty():
		await get_tree().process_frame
	_strategy()


func _press_draw(p: Vector2) -> void:
	if _spell != null:
		return
	var c := _hand_at(p)
	if c == null:
		var at := rig.unproject_position(Arena.DECK)
		if draw_by == 1 and absf(p.x - at.x) < 120.0 and absf(p.y - at.y) < 130.0:
			_draw_one()
		return
	if _deals.has(c) or _held.has(c):
		return
	var why := _why_not(c)
	if why != "":
		keywords.after(c, _say.bind(why, -1, 1.3))
	elif toss_by == 1:
		dragging = c
	else:
		keywords.after(c, _mark.bind(c))


## Por que esta carta nao pode ser descartada agora; vazio = pode.
func _why_not(c: Card) -> String:
	if c in marked:
		return ""
	if engine.state.players[0].ready:
		return "Você já está pronto"
	match engine.check({"type": "discard", "player": 0, "cards": (marked + [c]).map(func(m: Card) -> int: return m.id)}):
		"": return ""
		"discard_limit": return Lang.say("Só %d descartes por turno") % engine.config.discard_limit
		"revealed_card": return "Carta revelada não se descarta"
	return "Agora não"


func _mark(c: Card) -> void:
	if ties.waits(c):
		return
	if phase != Phase.DRAW or not c in hand:
		return
	if c in marked:
		marked.erase(c)
		c.tween_param("glow", 0.55, 0.0, 0.12)
	else:
		marked.append(c)
		c.tween_param("glow", 0.0, 0.55, 0.12)
	_update_ready()


func unmark() -> void:
	for c in marked:
		if is_instance_valid(c):
			c.tween_param("glow", 0.55, 0.0, 0.12)
	marked.clear()
	_update_ready()


func _over_grave(p: Vector2) -> bool:
	return (p + DRAG_LIFT).distance_to(rig.unproject_position(Arena.GRAVE)) < 210.0


func _toss_marked() -> void:
	if phase == Phase.DRAW and _spell == null and not marked.is_empty():
		var cards: Array[Card] = []
		cards.assign(hand.filter(func(c: Card) -> bool: return c in marked))
		marked.clear()
		_toss(cards)


## O seu descarte: as regras primeiro, depois a animacao que voce equipou. Na compra automatica a mao enche assim que elas saem.
func _toss(cards: Array[Card], dropped := false) -> void:
	if engine.apply({"type": "discard", "player": 0, "cards": cards.map(func(c: Card) -> int: return c.id)}) != "":
		return
	for c in cards:
		hand.erase(c)
		c.param("glow", 0.0)
	_sync()
	await _throw_away(0, cards, dropped)


func _throw_away(side: int, cards: Array[Card], dropped := false) -> void:
	var it := Toss.of(gear[role(side)][4])
	_flying += 1
	_update_ready()
	if side == 0:
		it.old = cards
		_refill(it.leaves())
	await it.throw(self, side, cards, dropped)
	_flying -= 1
	_sync()
	_update_ready()


## A compra automatica depois de um descarte. "both" = a dela tambem.
func _refill(delay: float, both := false) -> void:
	_flying += 1
	_update_ready()
	if delay > 0.0:
		await fx.wait(delay)
	while _spell != null:
		await get_tree().process_frame
	var who: Array = ([0] if draw_by == 0 else []) + ([1] if both else [])
	if phase == Phase.DRAW and engine.state.phase == MatchState.Phase.DRAW and not who.is_empty():
		await _draw_up(0.0, who)
	_flying -= 1
	_update_ready()


## Um toque no baralho, uma carta.
func _draw_one() -> void:
	if engine.state.players[0].ready:
		_say("Você já está pronto", -1, 1.3)
		return
	match engine.check({"type": "draw", "player": 0, "count": 1}):
		"": pass
		"hand_full":
			_say("Mão cheia", -1, 0.9)
			return
		_:
			_say("Não dá para comprar agora", -1, 1.3)
			return
	_flying += 1
	_update_ready()
	await _draw_up(0.0, [0], 1, true)
	_flying -= 1
	_update_ready()


## O descarte do oponente: as cartas saem do leque dela e se abrem, porque vao abertas para o Cemiterio.
func foe_discards(action: Dictionary) -> void:
	await enemy.calm()
	var data: Array = action.cards.map(func(id: int) -> CardData: return engine.state.players[1].find_in_hand(id))
	var error := engine.apply(action)
	if error != "":
		push_error("descarte recusado (%s): %s" % [error, action])
		return
	var cards: Array[Card] = []
	for card: CardData in data:
		var c := _foe_card(card.id)
		foe_hand.erase(c)
		_unmask(c, card)
		cards.append(c)
	_sync()
	enemy.react()
	await _throw_away(1, cards)


## As cartas que a Furia Sanguinaria descartou desde "since", de cada jogador.
func _burned(since: int) -> Array:
	var out: Array = [[], []]
	for e: Dictionary in engine.events.slice(since):
		if e.type == "cards_burned":
			for shown: Dictionary in e.cards:
				var found := (engine.state.discard + engine.state.deck).filter(func(card: CardData) -> bool: return card.id == int(shown.id))
				if not found.is_empty():
					out[int(e.player)].append(found[0])
	return out


## A mao como ela ficou logo depois da compra, na ordem em que as cartas sairam do baralho, com as que ja foram descartadas.
func _as_drawn(p: int, since: int, torn: Array) -> Array[CardData]:
	var out: Array[CardData] = engine.state.players[p].hand.duplicate()
	if torn.is_empty():
		return out
	var ids: Array = []
	for e: Dictionary in engine.events.slice(since):
		if e.type == "cards_drawn" and int(e.player) == p:
			ids.append_array(e.cards.map(func(shown: Dictionary) -> int: return int(shown.id)))
	var fresh_ones := out.filter(func(card: CardData) -> bool: return card.id in ids) + torn
	out.assign(out.filter(func(card: CardData) -> bool: return not card.id in ids))
	fresh_ones.sort_custom(func(a: CardData, b: CardData) -> bool: return ids.find(a.id) < ids.find(b.id))
	out.append_array(fresh_ones)
	return out


## A Besta rasga as numerais acima de 6 que chegaram a mao de quem sofreu a Furia Sanguinaria.
func _tear(torn: Array) -> void:
	for p in 2:
		var prey: Array[Card] = []
		for card: CardData in torn[p]:
			var c: Card = null
			for v: Card in hand if p == 0 else foe_hand:
				if v.id == card.id:
					c = v
			if c == null and p == 1:  # voltou oculta do campo: a tela ainda nao sabia que carta era
				var blank := foe_hand.filter(func(v: Card) -> bool: return v.id < 0 and not v in prey)
				if not blank.is_empty():
					c = blank[-1]
					_unmask(c, card)
			if c != null:
				_coming_back.erase(c)
				_deals.erase(c)
				prey.append(c)
		if prey.is_empty():
			continue
		if dragging in prey:
			_let_go()
		if selected in prey:
			selected = null
		_flying += 1
		_update_ready()
		var claws := Shred.new()
		_spell = claws
		await claws.rip(self, 1 - p, prey)
		_spell = null
		_flying -= 1
		_sync()
		_update_ready()


## O J do Anjo e o da Besta sao da Compra. Com dois na mao, o Anjo usa os dois; a Besta, so se ainda couber carta.
func _foe_blesses() -> void:
	var action := ai.decide()
	while action.get("type") == "magic":
		if engine.state.players[1].character == "besta":
			await foe_recovers(action)
		else:
			await foe_grants(action)
		await fx.wait(0.4)
		action = ai.decide()


## As ultimas "mine" da sua mao e as ultimas "foes" da dela saem do baralho em um maco so. O seu abre em leque diante
## de voce, vira uma carta apos a outra e desce para a mao; o dela abre ja no lugar. Devolve quanto isso dura.
## "quick" = a que voce puxou com um toque: vem direto para a mao.
func deal(mine: int, foes: int, quick := false) -> float:
	var last := 0.0
	for side in 2:
		var row: Array[Card] = hand if side == 0 else foe_hand
		var n: int = mine if side == 0 else foes
		for o in n:
			var i := row.size() - n + o
			var c := row[i]
			var end: float = 0.50 if quick else DEAL_DROP + 0.03 * o + 0.42 if side == 0 else DEAL_PACK + 0.34
			_deals[c] = {"t0": _time, "o": o, "n": n, "from": deal_from(n - o), "end": end, "heard": false, "quick": quick}
			c.front = HAND_FRONT if side == 0 else Card.FLYING
			last = maxf(last, end + 0.15)
			_deal_step(c, i)
	ties.order_deal()
	if last > 0.0:
		_deal_sound()
	return last


## Os dois compram juntos: um som so.
func _deal_sound() -> void:
	if _dealt != Engine.get_process_frames():
		_dealt = Engine.get_process_frames()
		fx.sfx("card-deal", 1.0, 0.0)


func _deal_step(c: Card, i: int) -> void:
	var d: Dictionary = _deals[c]
	var t: float = _time - d.t0
	var landed: bool = t >= d.end
	c.param("bend", 0.0)
	if c.side == 0:
		var goal := _hand_xf(i).scaled_local(Vector3.ONE * HAND_SCALE)
		c.transform = goal if landed else _deal_mine(c, d, t, goal)
	else:
		var goal := rig.goal.affine_inverse() * _foe_xf(i, foe_hand.size())
		c.global_transform = rig.goal * (goal if landed else _deal_foe(d, t, goal))
	if landed:
		_deals.erase(c)
		c.front = HAND_FRONT if c.side == 0 else 0.0
		_sync()


func _deal_mine(c: Card, d: Dictionary, t: float, goal: Transform3D) -> Transform3D:
	if d.quick:
		var q := smoothstep(0.0, 0.50, t)
		if t > 0.16 and not d.heard:
			d.heard = true
			fx.sfx("card-flip", 1.0, 0.0)
		c.param("bend", 0.14 * sin(PI * q))
		return _bow(_seen(d.from), _seen(goal), Vector2(60, -300), Vector2(-60, -330), q, smoothstep(0.08, 0.40, t))
	var k: float = d.o - (d.n - 1) * 0.5
	var depth: float = HAND_DEPTH - 0.02 * Rig.FAR * (d.o + 1)
	var wide := HAND_SCALE / HAND_DEPTH * 0.95
	# De costas, e vira com a borda esquerda para a frente: assim ela nao fura a vizinha.
	var pack := [Vector2(540 + 2.0 * k, 1200 - 3.0 * k), depth, wide, Quaternion(Vector3.UP, PI - 0.0005)]
	var step := minf(112.0, 700.0 / maxf(d.n - 1, 1))
	var open := [Vector2(540 + k * step, 1200 + k * k * 5.0), depth, wide, Quaternion(Vector3.BACK, -k * 0.055)]
	if t < DEAL_PACK:
		var u := smoothstep(0.0, DEAL_PACK, t)
		c.param("bend", 0.12 * sin(PI * u))
		return _bow(_seen(d.from), pack, Vector2(20, -420), Vector2(-160, -300), u, u)
	var drop: float = DEAL_DROP + 0.03 * d.o
	if t < drop:
		var flip := smoothstep(0.0, 0.26, t - DEAL_PACK - 0.07 - 0.04 * d.o)
		if flip > 0.0 and not d.heard:
			d.heard = true
			if d.o == 0:  # o leque vira num gesto so: um som, e nao um por carta
				fx.sfx("card-flip", 1.0, 0.0)
		c.param("bend", 0.10 * sin(PI * flip))
		return _bow(pack, open, Vector2(k * step * 0.33, 0), Vector2(-k * step * 0.33, 0), smoothstep(0.0, 0.30, t - DEAL_PACK), flip)
	var u := smoothstep(0.0, 0.42, t - drop)
	return _bow(open, _seen(goal), Vector2(0, -50), Vector2(0, -170), u, u)


func _deal_foe(d: Dictionary, t: float, goal: Transform3D) -> Transform3D:
	var place := _seen(goal)
	var pack := [Vector2(540, FOE_Y), place[1], place[2], Quaternion.IDENTITY]
	if t < DEAL_PACK:
		var u := smoothstep(0.0, DEAL_PACK, t)
		return _bow(_seen(d.from), pack, Vector2(-60, -300), Vector2(-260, -160), u, u)
	var u := smoothstep(0.0, 0.34, t - DEAL_PACK)
	return _bow(pack, place, Vector2.ZERO, Vector2.ZERO, u, u)


## Uma pose como a tela a ve: lugar em pixels, profundidade, largura a um metro e giro.
func _seen(xf: Transform3D) -> Array:
	return [rig.px_from(Transform3D.IDENTITY, xf.origin), -xf.origin.z, xf.basis.x.length() / -xf.origin.z, xf.basis.get_rotation_quaternion()]


## Entre as poses "a" e "b", pela curva com os desvios "ha" e "hb". "u" leva o lugar e "turn", o giro.
func _bow(a: Array, b: Array, ha: Vector2, hb: Vector2, u: float, turn: float) -> Transform3D:
	var px: Vector2 = (a[0] as Vector2).bezier_interpolate(a[0] + ha, b[0] + hb, b[0], u)
	var depth: float = 1.0 / lerpf(1.0 / a[1], 1.0 / b[1], u)
	var from: Quaternion = a[3]
	var to: Quaternion = b[3]
	var q := from.slerp(to, turn)
	if to.angle_to(Quaternion.IDENTITY) < 0.6:
		# Todas viram pelo mesmo caminho e so depois se inclinam: o maco nao se desfaz.
		q = from.slerp(Quaternion.IDENTITY, turn) * Quaternion.IDENTITY.slerp(to, turn)
	return Transform3D(Basis(q).scaled(Vector3.ONE * lerpf(a[2], b[2], u) * depth), rig.at(px, depth))


func _fill(cards: Array, quiet := false) -> void:
	if cards.is_empty():
		return
	for old: Variant in uses.keys():
		if not is_instance_valid(old):
			uses.erase(old)
	for card: CardData in cards:
		var face := Card.face_of(card.rank, card.suit)
		var c := Card.new().setup(face[0], face[1], 0)
		c.id = card.id
		c.revealed = card.revealed
		c.front = HAND_FRONT
		c.param("rim", 0.3)
		holder.add_child(c)
		c.position = Vector3(-1.6, -2.4, -HAND_DEPTH)
		c.scale = Vector3.ONE * HAND_SCALE
		if _places(c) and gear[role(0)][5] == Uses.NUMBER:  # o numero ja aparece na mao
			uses[c] = Uses.new().setup(c, fx, Uses.NUMBER, card.monster_uses)
		hand.append(c)
	if not quiet:
		_deal_sound()


## A tela nao sabe que cartas a Besta tem.
func _foe_draws(count: int) -> void:
	for i in count:
		var c := Card.new().setup(1, 0, 1)
		c.conceal(true)
		c.param("rim", 0.3)
		add_child(c)
		foe_hand.append(c)
		c.global_transform = _foe_xf(foe_hand.size() - 1, foe_hand.size())


## Lugar da carta "i" de "n" na mao dela, logo atras da borda de la da mesa.
func _foe_xf(i: int, n: int) -> Transform3D:
	var view_xf := _view_xf()
	return _foe_xf_in(view_xf, view_xf.affine_inverse(), i, n)


func _foe_xf_in(view_xf: Transform3D, inv: Transform3D, i: int, n: int) -> Transform3D:
	var k := i - (n - 1) * 0.5
	var px := Vector2(540.0 + sin(k * FOE_FAN.y) * FOE_FAN.x, FOE_Y + (1.0 - cos(k * FOE_FAN.y)) * FOE_FAN.x)
	var roll := k * FOE_FAN.y
	if foe_open > 0.0:
		px = Vector2(540.0 + k * minf(FOE_CARD * 1.2 * (1.0 + Reach.FOE_GROW * reach.fan), 900.0 / maxf(n - 1, 1)), FOE_Y + k * k * 1.4)
		roll = k * 0.028
	var depth := -(inv * Vector3(0, 0, -Arena.HALF.y)).z - 0.2 - 0.03 * i
	var near := reach.near(foe_hand[i]) if i < foe_hand.size() else 0.0
	px.y += Reach.FOE_DOWN * near
	var size := FOE_CARD * (1.0 + Reach.FOE_GROW * near) * Rig.HALF * depth / 540.0
	return Transform3D((view_xf.basis * Basis(Vector3.BACK, -roll)).scaled(Vector3.ONE * size), view_xf * rig.at(px, depth))


## Lugar da carta "i" da sua mao.
func _hand_xf(i: int) -> Transform3D:
	return ties.spot(i)


## Comparam com a carta de verdade: se outro codigo mexer nela, ela volta a andar.
func _same_q(a: Quaternion, b: Quaternion) -> bool:
	if a.dot(b) < 0.0:
		b = -b
	return absf(a.x - b.x) < SETTLE and absf(a.y - b.y) < SETTLE and absf(a.z - b.z) < SETTLE and absf(a.w - b.w) < SETTLE


func _same_basis(a: Basis, b: Basis) -> bool:
	return (a.x - b.x).length_squared() + (a.y - b.y).length_squared() + (a.z - b.z).length_squared() <= SETTLE2


func _process(delta: float) -> void:
	_time += delta
	ties.step(delta)
	panels[0].limit = engine.state.players[0].hand_limit()
	_pulse += minf(delta, 1.0 / 30.0)
	if pacer.mode != pace:
		pacer.start(pace)  # trocado na tela de opcoes
	pacer.show_when(_paced())
	b_glossary.enabled = phase != Phase.BUSY
	var w := 1.0 - exp(-delta * 13.0)
	for i in hand.size():
		var c := hand[i]
		if _held.has(c):
			continue
		if _deals.has(c):
			_deal_step(c, i)
		elif c == dragging and phase == Phase.DRAW:
			if drag_pos.distance_to(press_pos) > 24.0:
				_carry(c, delta)
		elif c == dragging and not (_seeks(c) and drag_pos.distance_to(press_pos) <= 24.0):  # um toque nao a tira da mao
			if _seeks(c):
				_seek(c, delta)
			elif launch == 1:
				_hold(c, i, delta)
			else:
				_carry(c, delta)
		else:
			var xf := _hand_xf(i)
			if c == _model or c == fresh or _raised.has(c) or casting.lifted(c):
				xf.origin.y += 0.05
			var near := reach.near(c)
			xf.origin.y += 0.06 * near
			var to_q := xf.basis.get_rotation_quaternion()
			var to_s := Vector3.ONE * HAND_SCALE * (1.0 + 0.07 * near)
			if c.position.distance_squared_to(xf.origin) > SETTLE2 or c.scale.distance_squared_to(to_s) > SETTLE2 or not _same_q(c.quaternion, to_q):
				c.position = c.position.lerp(xf.origin, w)
				c.quaternion = c.quaternion.slerp(to_q, w)
				c.scale = c.scale.lerp(to_s, w)
			if c.body.scale.distance_squared_to(Vector3.ONE) > SETTLE2:
				c.body.scale = c.body.scale.lerp(Vector3.ONE, w)
			var bend := c.bend()
			if bend != 0.0:
				c.param("bend", move_toward(bend, 0.0, delta * 2.0))
			c.forget()
	foe_open = maxf(0.0, foe_open - delta)
	_light()
	_hover(delta)
	reach.step(delta)
	if _casts(dragging) and drag_pos.distance_to(press_pos) > 24.0:  # a magia que estava na mesa pode acabar com o dedo parado
		_set_model(_prey_at(_seek_px(drag_pos) + Vector2(0, -140)))
	if _points(dragging) and drag_pos.distance_to(press_pos) > 24.0:
		_set_model(_prop_at(drag_pos))
	if casting.opens_hand() or _casts(selected) or ((_redraws(selected) or _points(selected)) and _lit.keys().any(func(c: Card): return c in foe_hand)) or (_spell is Voice and _spell.side == 0):
		foe_open = maxf(foe_open, 0.5)  # com o J levantado, da para escolher a carta dela
	foe_tag.visible = (_foe_ready or phase == Phase.DRAW and engine.state.players[1].ready) and foe_open == 0.0 and not casting.covers() and _spell == null  # o leque aberto usa o mesmo lugar
	var view_xf := _view_xf()
	var inv := view_xf.affine_inverse()
	for i in foe_hand.size():
		var c := foe_hand[i]
		if _held.has(c):
			continue
		if _deals.has(c):
			_deal_step(c, i)
			continue
		var at := c.global_transform
		var to := _foe_xf_in(view_xf, inv, i, foe_hand.size())
		if at.origin.distance_squared_to(to.origin) > SETTLE2 or not _same_basis(at.basis, to.basis):
			c.global_transform = at.interpolate_with(to, w)
	# A Besta acompanha com o olhar a carta que voce arrasta.
	if phase == Phase.STRATEGY:
		enemy.look(Vector2(drag_pos.x / vs.x * 2.0 - 1.0, 0.6) if dragging != null else Vector2(sin(_time * 0.7) * 0.25, 0.2))
	ties.after(delta)


## A carta vai colada no dedo: gira para o lado do puxao, estica e enverga com a velocidade. Sobre a mesa ela
## se deita e fica do tamanho do slot, que a puxa quando esta perto.
func _carry(c: Card, delta: float) -> void:
	var v := _velocity(drag_pos)
	var at := drag_pos + DRAG_LIFT
	var drop := rig.unproject_position(Arena.GRAVE)
	if phase == Phase.DRAW and at.distance_to(drop) < MAGNET * 1.3:
		at = at.lerp(drop, 0.6 * (1.0 - at.distance_to(drop) / (MAGNET * 1.3)))
	for s in [] if phase == Phase.DRAW else [3] if _places(c) else [0, 1, 2]:
		var slot := rig.unproject_position(Arena.monster_pos(0) if s == 3 else Arena.slot_pos(0, s))
		if (s == 3 or _can(s)) and at.distance_to(slot) < MAGNET:
			at = at.lerp(slot, 0.6 * (1.0 - at.distance_to(slot) / MAGNET))
			break
	var over := smoothstep(vs.y - 520.0, vs.y - 820.0, at.y)
	var depth := HAND_DEPTH - 0.32 * Rig.FAR
	var slot_depth := -(rig.goal.affine_inverse() * Arena.slot_pos(0, 1)).z
	var quick := clampf(v.length() / FULL_FLICK, 0.0, 1.0)
	var lean := Quaternion(Vector3.RIGHT, -deg_to_rad(90.0 - VIEWS[view][0]) * 0.55 * over)
	var roll := clampf(-v.x * 0.00030, -1.3, 1.3)
	c.position = c.position.lerp(_screen_to_hand(at, depth), 1.0 - exp(-delta * 60.0))
	c.quaternion = c.quaternion.slerp(Quaternion(Vector3.BACK, roll) * lean, 1.0 - exp(-delta * 22.0))
	c.scale = c.scale.lerp(Vector3.ONE * lerpf(HAND_SCALE, 1.15 * depth / slot_depth, over), 1.0 - exp(-delta * 18.0))
	c.follow(rig.px_from(rig.global_transform, c.global_position), c.rotation.z, delta)  # sem o tremor da mesa
	c.stretch(1.0 - 0.10 * quick, 1.0 + 0.22 * quick)
	c.param("bend", clampf(-v.y / FULL_FLICK, -1.0, 1.0) * 0.22)
	# Puxao rapido deixa rastro, como no original.
	if quick > 0.30:
		if _tail.is_empty():
			_tail = [fx.ribbon(Kit.hot(0, 0.1), 0.08, 0.16), fx.ribbon(Kit.hot(0, 0.6), 0.05, 0.13)]
		for k in 2:
			_tail[k].add(c.global_transform * Vector3(k - 0.5, -0.5, 0))
	else:
		_drop_tail()


## O As e o J acompanham o dedo por toda a tela, a procura de uma carta. O leque da Besta se abre para o J.
func _seek(c: Card, delta: float) -> void:
	var now := _seen(c.transform)
	var w := 1.0 - exp(-delta * 30.0)
	var to := _seek_px(drag_pos)
	var px: Vector2 = now[0].lerp(to, w)
	var roll := clampf((now[0].x - to.x) * 0.0022, -0.30, 0.30)
	var q: Quaternion = now[3].slerp(Quaternion(Vector3.BACK, roll), 1.0 - exp(-delta * 16.0))
	var depth: float = lerpf(now[1], HAND_DEPTH - 0.20 * Rig.FAR, w)
	c.transform = Transform3D(Basis(q).scaled(Vector3.ONE * lerpf(now[2], HAND_SCALE / HAND_DEPTH * (0.95 if _casts(c) else 1.12), w) * depth), rig.at(px, depth))
	if (_casts(c) or _points(c) and _lit.keys().any(func(one: Card): return one in foe_hand)) and px.y < 1300.0:
		foe_open = maxf(foe_open, 0.5)


func _seek_px(p: Vector2) -> Vector2:
	return Vector2(p.x - vs.x * 0.5 + 540.0, _ref(p.y)) + Vector2(0, -90)


## A carta sua, da mao ou da mesa, que esta debaixo do As.
func _model_at(px: Vector2, ace: Card) -> Card:
	var best: Card = null
	var gap := 190.0
	for c: Card in hand + field[0]:
		if c == null or c == ace or not c.playable() or _held.has(c) or _raised.has(c) or not (c in hand or c.is_in_group("field")):
			continue
		var off := px.distance_to(rig.px_from(Transform3D.IDENTITY, c.position) if c in hand else rig.to_px(c.global_position))
		if off < gap:
			gap = off
			best = c
	return best


## Trancada pela Visao Celestial do oponente.
func _locked(c: Card) -> bool:
	var data := engine.state.players[0].find_in_hand(c.id)
	return data != null and data.locked


## O J do Mago: qualquer carta da mao do oponente serve.
func _casts(c: Card) -> bool:
	return c != null and c.side == 0 and c.rank == 10 and engine.state.players[0].character == "mago"


## O K do Mago e o do Mosqueteiro sao do Combate: entram enquanto o jogo espera por voce.
func _breaks(c: Card) -> bool:
	return c != null and c.side == 0 and c.rank == 12 and engine.state.players[0].character in ["mago", "mosqueteiro"]


## As magias de Estrategia com um alvo so, que se acende: o Q do Anjo e o J do Mosqueteiro.
func _points(c: Card) -> bool:
	return c != null and c.side == 0 and [engine.state.players[0].character, c.rank] in [["anjo", 11], ["mosqueteiro", 10]]


## O J do Mosqueteiro escolhe uma carta da sua propria mao: ele sobe sem passar na frente, senao taparia a vizinha.
func _digs(c: Card) -> bool:
	return _points(c) and c.rank == 10 and not engine.state.players[0].redirect_discard or casting.digs(c)


## O Q pede duas escolhas, e as duas sao por toque.
func _redraws(c: Card) -> bool:
	return c != null and c.side == 0 and c.rank == 11 and engine.state.players[0].character == "mago"


## Com o Q levantado, acende so o que se pode tocar: primeiro as numerais, depois as cartas dos slots. Com as magias de um
## alvo so e com o Coringa, os alvos. Quem diz o que vale sao sempre as regras.
func _light() -> void:
	var on := _redraws(selected) and _spell == null and phase == Phase.STRATEGY
	if fresh != null and not (on and (fresh in hand or fresh in foe_hand)):
		fresh = null
	var king := dragging if _breaks(dragging) or _points(dragging) else selected
	var breaking := _spell == null and (_breaks(king) and phase == Phase.PICK or _points(king) and phase == Phase.STRATEGY)
	if summon != null and (_spell != null or not phase in [Phase.STRATEGY, Phase.PICK] or selected != null or dragging != null):
		_lower()
	var calling := summon != null and engine.state.players[0].character == "mago"  # so a Ilusao Arcana pede duas escolhas
	var key := [king if on or breaking else null, fresh, engine.events.size(), _held.size(), _raised.size(), _flying, summon, mirrored]
	if key == _lit_for:
		return
	_lit_for = key
	var next := {}
	var spots := {}
	if on:
		for option in engine.rules_of(0).magic_options(engine, 0, engine.state.players[0].find_in_hand(selected.id)):
			if engine.check(option.merged({"type": "magic", "player": 0, "card": selected.id})) != "":
				continue
			if fresh == null:
				for c: Card in hand + foe_hand:
					if c.id == int(option.numeral) and not _held.has(c) and not _raised.has(c):
						next[c] = c.id
			elif fresh.id == int(option.numeral):
				var c: Card = field[option.target_player][option.slot]
				if c != null and c.is_in_group("field"):
					next[c] = option
	if breaking:
		next = _targets(engine.rules_of(0).magic_options(engine, 0, engine.state.players[0].find_in_hand(king.id)), {"type": "magic", "player": 0, "card": king.id}, spots)
	if summon != null and not calling:
		next = _targets(engine.rules_of(0).monster_options(engine, 0), {"type": "monster", "player": 0}, spots)
	if calling:
		for option in engine.rules_of(0).monster_options(engine, 0):
			var from: Card = field[option.source_player][option.source_slot]
			var to: Card = field[0][option.slot]
			if from == to or engine.check(option.merged({"type": "monster", "player": 0})) != "":
				continue  # copiar a si mesma nao muda nada
			var c := from if mirrored == null else to if from == mirrored else null
			if c != null and from.is_in_group("field") and to.is_in_group("field"):
				next[c] = option
	for c in _lit:
		if is_instance_valid(c) and not next.has(c) and c != mirrored:
			c.tween_param("glow", 0.5, 0.0, 0.12)
	for c: Card in next:
		if not _lit.has(c) and c != mirrored:
			c.tween_param("glow", 0.0, 0.5, 0.2)
	_lit = next
	for s: int in _spots:
		if not spots.has(s):
			arena.mark(0, s, 0.0)
	for s: int in spots:
		arena.mark(0, s, 1.0)
	_spots = spots


## As opcoes que as regras aceitam agora, cada uma na carta que ela mira. Slot seu vazio vai para "spots".
func _targets(options: Array[Dictionary], action: Dictionary, spots: Dictionary) -> Dictionary:
	var out := {}
	var blind: Array[Dictionary] = []
	for option in options:
		if engine.check(option.merged(action)) != "":
			continue
		var c: Card = null
		if option.has("target") or option.has("cards"):
			var id := int(option.cards[0] if option.has("cards") else option.target)
			for one: Card in hand + foe_hand:
				if one.id == id:
					c = one
			if c == null:
				c = _lying(0 if action.type == "monster" else 1, id)
			if c == null:
				blind.append(option)
		elif action.type == "monster":
			c = field[0][option.slot]
			if c == null:
				spots[int(option.slot)] = option
		else:
			c = _prop(1, option.slot) if engine.state.players[0].character == "mago" else field[1][option.slot]
		if c != null and _still(c):
			out[c] = option
	# As ocultas da mao dele a tela nao sabe quais sao: qualquer uma serve para qualquer das que faltam.
	for c in foe_hand:
		if c.id < 0 and _still(c) and not blind.is_empty():
			out[c] = blind.pop_at(randi() % blind.size())
	return out


## Parada na mao ou no slot, e em nenhuma magia.
func _still(c: Card) -> bool:
	return not _held.has(c) and not _raised.has(c) and not _deals.has(c) and (c in hand or c in foe_hand or c.is_in_group("field"))


## Um toque com o Q levantado: a numeral, depois o slot. Falso quando o toque nao era para ele.
func _touch_redraw(p: Vector2, c: Card) -> bool:
	if fresh != null:
		for side in 2:
			var s := Arena.nearest_slot(_table_at(p), side)
			if c == null and s >= 0 and _lit.has(field[side][s]):
				_redraw_by_hand(selected, fresh, side, s)
				return true
		if c == fresh:
			fresh = null
			return true
	var pick := c if c != null else _prey_at(_seek_px(p) + Vector2(0, 90))
	if fresh == null and _lit.has(pick):
		fresh = pick
		_say("Escolha o slot", -1, 1.3, TOAST_LOW)
		return true
	if fresh != null and pick != null and (pick in hand or pick.revealed) and pick.playable():
		fresh = pick
		return true
	return false


func _redraw_by_hand(magic: Card, numeral: Card, own: int, slot: int) -> void:
	selected = null
	fresh = null
	_light()
	toast.visible = false
	await _redraw({"type": "magic", "player": 0, "card": magic.id, "target_player": own, "slot": slot, "numeral": numeral.id}, magic, numeral)


## O que o K acerta neste slot: o reforco ou, se ele so tem marcador, a principal.
func _prop(side: int, slot: int) -> Card:
	return extra[side][slot] if extra[side][slot] != null else field[side][slot]


## A carta acesa sob o dedo ou, no arraste, sob a carta. A apagada que estiver mais perto que ela nao deixa a vizinha levar.
func _prop_at(p: Vector2) -> Card:
	var row: Array = _lit.keys()
	if engine.state.players[0].character != "mago":  # no Mago o alvo e o reforco, e tocar na principal dele tambem vale
		if dragging == null:
			var there := _under(p)
			if there != null:
				return there if _lit.has(there) else null
		row.append_array((foe_hand + field[1]).filter(func(c: Card) -> bool: return c != null and not _lit.has(c)))
	var best: Card = null
	var gap := 170.0
	for c: Card in row:
		for at: Vector2 in [_seek_px(p) + Vector2(0, 90)] if dragging == null else [_seek_px(p)] if c in hand else [_seek_px(p) + Vector2(0, 90), _seek_px(p) + Vector2(0, -140)]:
			var off := at.distance_to(rig.to_px(c.global_position))
			if off < gap:
				gap = off
				best = c
	return best if _lit.has(best) else null


## A carta da mesa exatamente debaixo do dedo, a de cima primeiro. Se ela nao vale e outra do mesmo slot vale, e a outra.
func _under(p: Vector2) -> Card:
	for side in 2:
		for s in 3:
			var stack := pile(side, s)
			stack.reverse()
			stack.append(field[side][s])
			var on := stack.filter(func(c: Card) -> bool:
				if c == null or not c.is_in_group("field"):
					return false
				var at := c.global_transform.affine_inverse() * _table_at(p)
				return absf(at.x) < Card.W * 0.5 and absf(at.y) < Card.H * 0.5)
			if not on.is_empty():
				var good := (on + stack).filter(func(c: Card) -> bool: return _lit.has(c))
				return good[0] if not good.is_empty() else on[0]
	return null


## A magia de um alvo so, com o alvo escolhido.
func _aim_by_hand(magic: Card, prey: Card) -> void:
	if not _lit.has(prey):
		return
	var action: Dictionary = _lit[prey].merged({"type": "magic", "player": 0, "card": magic.id})
	selected = null
	_set_model(null)
	_light()
	toast.visible = false
	match engine.state.players[0].character:
		"mago": await _break(action, magic)
		"anjo": await _see(action, magic, prey)
		"mosqueteiro":
			if magic.rank == 10:
				await _cover(action, magic, prey)
			else:
				await _snipe(action, magic)


## A magia de um alvo so foi levantada: diz o que falta escolher.
func _hint(c: Card) -> void:
	while selected == c and _spell != null:  # outra magia ainda esta na mesa: a escolha se acende quando ela acabar
		await get_tree().process_frame
	if selected != c:
		return
	_light()
	var said: Array = {"mago": ["Escolha o reforço", "Nenhum reforço para destruir"], "anjo": ["Escolha a carta a revelar", "Nada para revelar agora"],
			"mosqueteiro": ["Escolha a carta a descartar", "Nada para descartar agora"] if c.rank == 10 else ["Escolha a carta do oponente", "Nenhuma carta para acertar"]}[engine.state.players[0].character]
	_say(said[0 if not _lit.is_empty() else 1], -1, 1.3, TOAST_LOW)


func _break_by_hand(magic: Card, slot: int) -> void:
	selected = null
	_set_model(null)
	_light()
	toast.visible = false
	await _break({"type": "magic", "player": 0, "card": magic.id, "slot": slot}, magic)


## O K do oponente.
func foe_breaks(action: Dictionary) -> void:
	await enemy.calm()
	await _break(action, _foe_card(int(action.card)))


## O K nos dois sentidos: anuncio com o reforco como alvo e, se ninguem o anular, o Enxame.
func _break(action: Dictionary, magic: Card) -> void:
	var own := 1 - magic.side
	var slot := int(action.slot)
	var prey := _prop(own, slot)
	var since := engine.events.size()
	var error := engine.apply(action) if _spell == null else "busy"
	if error != "":
		if magic.side == 1:
			push_error("jogada recusada (%s): %s" % [error, action])
		return
	if magic.side == 1:
		magic.become(engine.events[since].cards[0].label)
		if reading():
			_close_menus()  # voce pode precisar reagir
	var tune := _tune(magic.side, Tune.K)
	if not await _announce(magic, prey, engine.events[since].name):
		_untune(tune)
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "reinforcement_destroyed")[0]
	var burst: Card = extra[own][slot]
	if burst != null:
		burst.become(event.cards[0].label)
		for i in burst.mates.size():
			burst.mates[i].become(event.cards[i + 1].label)
		extra[own][slot] = null
	_flying += 1
	_update_ready()
	_spell = Swarm.new()
	await _foe_gesture(magic.side, "magic_k", 0.32)   # a primeira estrela sai do canhao junto com o primeiro missil
	_sing(tune, [] if burst != null else ["pedacos"])
	await _spell.play(self, magic, burst, field[own][slot])
	fx.only = ""
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## O J ou o K do Anjo, quando ele e o oponente.
func foe_grants(action: Dictionary) -> void:
	await enemy.calm()
	await _grant(action, _foe_card(int(action.card)))


## As magias do Anjo que nao miram nada, nos dois sentidos: anuncio e, se ninguem anular, os Portais (J) ou a Vaga Alada (K).
func _grant(action: Dictionary, magic: Card) -> void:
	var since := engine.events.size()
	if not _begin(action, magic):
		return
	var tune := _tune(magic.side, Tune.J if magic.rank == 10 else Tune.K)
	if not await _announce(magic, null, engine.events[since].name):
		_untune(tune)
		return
	_flying += 1
	_update_ready()
	if tune != null and magic.rank == 10 and magic.side == 0:
		tune.at = tune.at.merged(Portals.MINE, true)
		_sing(tune, ["ampara"])
	else:
		_sing(tune)
	if magic.rank == 10:
		var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "ace_fetched")[0]
		_spell = Portals.new()
		await _spell.play(self, magic, engine.state.players[magic.side].find_in_hand(int(event.cards[0].id)))
	else:
		_spell = Winged.new()
		await _spell.play(self, magic)
	fx.only = ""
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## A Recuperação Selvagem do oponente.
func foe_recovers(action: Dictionary) -> void:
	await enemy.calm()
	await _recover(action, _foe_card(int(action.card)))


## O J da Besta nos dois sentidos: anuncio sem alvo e, se ninguem o anular, o Rasgo traz as numerais do Cemiterio para a mao.
func _recover(action: Dictionary, magic: Card) -> void:
	var since := engine.events.size()
	if not _begin(action, magic) or not await _announce(magic, null, engine.events[since].name):
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "cards_recovered")[0]
	var prizes: Array[Card] = []
	for shown: Dictionary in event.cards:
		prizes.append(_unearth(engine.state.players[magic.side].find_in_hand(int(shown.id))))
	_flying += 1
	_update_ready()
	_spell = Rend.new()
	await _spell.play(self, magic, prizes)
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## A carta deste slot ainda esta a caminho dele. Le a mesa a cada vez: durante a espera ela pode ter sido trocada.
func _arriving(side: int, slot: int) -> bool:
	return field[side][slot] != null and not field[side][slot].is_in_group("field")


## O Q da Besta, quando ela e o oponente. Se a carta do slot mudou enquanto ela esperava, ela pensa de novo.
func foe_trades(action: Dictionary) -> void:
	await enemy.calm()
	while _spell != null or _arriving(int(action.target_player), int(action.slot)):
		await get_tree().process_frame  # a carta do slot ainda esta chegando nele, ou uma magia sua comecou antes
	if engine.check(action) != "":
		return
	await _trade(action, _foe_card(int(action.card)))


## O Q da Besta nos dois sentidos: anuncio com a carta do slot como alvo e, se ninguem o anular, o efeito equipado.
func _trade(action: Dictionary, magic: Card) -> void:
	var own := int(action.get("target_player", action.player))
	var slot := int(action.slot)
	var old: Card = field[own][slot]
	var since := engine.events.size()
	if not _begin(action, magic) or not await _announce(magic, old, engine.events[since].name):
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "card_swapped")[0]
	old.id = int(event.discarded[0].id)
	old.become(event.discarded[0].label)
	var numeral := _unearth(engine.state.players[own].field[slot].main)
	_flying += 1
	_update_ready()
	var trade := Swap.make(gear[role(magic.side)][3])
	_spell = trade
	await trade.swap(self, magic, old, numeral, own, slot)
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## Tira do monte da tela a carta que as regras tiraram do descarte. O monte so guarda as ultimas: as outras saem do fundo dele.
func _unearth(card: CardData) -> Card:
	var c: Card = null
	for i in range(grave.size() - 1, -1, -1):
		if grave[i].id == card.id or grave[i].label == card.label():
			c = grave[i]
			break
	if c == null:
		c = Card.new().setup(1, 0, 0)
		add_child(c)
		c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE)
		c.param("rim", 0.3)
	grave.erase(c)
	keywords.forget(c)
	c.id = card.id
	c.become(card.label())
	c.revealed = true
	c.conceal(false)
	return c


## A magia entra nas regras. A do oponente mostra que carta e, e voce larga o que tiver na mao. Falso se foi recusada.
func _begin(action: Dictionary, magic: Card) -> bool:
	var since := engine.events.size()
	var error := engine.apply(action) if _spell == null else "busy"
	if error != "":
		if magic.side == 1:
			push_error("jogada recusada (%s): %s" % [error, action])
		return false
	if magic.side == 1:
		if not magic in monsters:
			magic.id = int(engine.events[since].cards[0].id)
			magic.become(engine.events[since].cards[0].label)
		if reading():
			_close_menus()  # voce pode precisar reagir
		_let_go()
		selected = null
		_close_choice()
		arena.clear_marks()
	return true


## O Q do Anjo, quando ele e o oponente. Se a carta mudou de lugar enquanto ele esperava, ele pensa de novo.
func foe_sees(action: Dictionary) -> void:
	await enemy.calm()
	var there := int(action.get("slot", -1))
	while there >= 0 and field[0][there] != null and not field[0][there].is_in_group("field"):
		await get_tree().process_frame  # a carta do slot ainda esta chegando nele
	if engine.check(action) != "":
		return
	await _see(action, _foe_card(int(action.card)), field[0][there] if there >= 0 else hand.filter(func(c: Card): return c.id == int(action.target))[0])


## O Q do Anjo nos dois sentidos: anuncio com a carta escolhida como alvo e, se ninguem o anular, o Facho.
func _see(action: Dictionary, magic: Card, prey: Card) -> void:
	var since := engine.events.size()
	if not _begin(action, magic):
		return
	var tune := _tune(magic.side, Tune.Q)
	if not await _announce(magic, prey, engine.events[since].name):
		_untune(tune)
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "cards_revealed")[0]
	prey.id = int(event.cards[0].id)
	prey.become(event.cards[0].label)
	_raised[prey] = true  # ninguem a pega ate o fim
	_flying += 1
	_update_ready()
	_spell = Beam.new()
	_sing(tune, [] if event.locked else ["aperta", "fecha", "selo"])  # sem tranca, nao ha aureolas
	await _spell.play(self, magic, prey, event.locked)
	fx.only = ""
	_raised.erase(prey)
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


# ------------------------------------------------------------------- o Coringa

func _places(c: Card) -> bool:
	return c != null and c.side == 0 and c.rank == 54


## Por que ele nao pode ir para a Zona Monstro agora; "" = pode.
func _refused(c: Card) -> String:
	return engine.check({"type": "place_monster", "player": 0, "card": c.id})


func _near_zone(at: Vector3) -> bool:
	return Vector2(at.x - Arena.monster_pos(0).x, at.z - Arena.monster_pos(0).z).length() < 1.1


## Solto perto da Zona Monstro ou arremessado para a mesa: ela e o unico lugar aonde ele vai.
func _aims_zone(p: Vector2, v: Vector2) -> bool:
	return _near_zone(_table_at(p + lift())) or (v.length() >= FLICK and v.y < -0.35 * v.length())


## O primeiro toque o levanta na mao e acende a zona; o segundo o lanca.
func _tap_joker(c: Card) -> void:
	var why := _refused(c)
	if why != "":
		selected = null
		_say("A Zona Monstro já está ocupada" if why == "zone_taken" else "Não dá agora", -1, 1.3)
	elif selected == c:
		_place_joker(c)
	else:
		arena.clear_marks()
		selected = c
		arena.mark_monster(true)


func _place_joker(c: Card, flick := Vector2.ZERO) -> void:
	if engine.apply({"type": "place_monster", "player": 0, "card": c.id}) != "":
		_tap_joker(c)
		return
	hand.erase(c)
	if selected == c:
		selected = null
	arena.clear_marks()
	_sync()
	await _to_zone(c, [launch, landing], flick)


## Da mao para a Zona Monstro, com o lancamento e a chegada equipados.
func _to_zone(c: Card, style: Array, flick := Vector2.ZERO) -> void:
	var side := c.side
	monsters[side] = c
	c.revealed = true  # ele vai aberto
	c.reparent(self)
	c.tween_param("rim", 0.3, 1.0, 0.12)
	c.spot = Arena.monster_pos(side)
	_flying += 1
	_update_ready()
	if side == 0:
		_launched = c
	if not uses.has(c):
		uses[c] = Uses.new().setup(c, fx, gear[role(side)][5], engine.state.players[side].monster.monster_uses)
	await throws.play(c, monster_home(side), style[0], style[1], flick, Callable())
	c.revealed = false
	uses[c].arrive()
	_flying -= 1
	if _launched == c:
		_launched = null
	if side == 0 and phase == Phase.STRATEGY:
		enemy.react()
	_update_ready()


func foe_places(action: Dictionary) -> void:
	await enemy.calm()
	var error := engine.apply(action)
	if error != "":
		push_error("jogada recusada (%s): %s" % [error, action])
		return
	var style: Array = gear[role(1)]
	var given := _foe_card(int(action.card))
	foe_hand.erase(given)
	var c := Card.new().setup(54, 0, 1)
	c.id = int(action.card)
	c.become("JOKER")
	c.revealed = true
	add_child(c)
	given.tween_param("reveal", 1.0, 0.0, 0.14).tween_callback(given.queue_free)
	_sync()
	await enemy.wind_up(c, style[0])
	await _to_zone(c, style)


## O seu Coringa na mesa, debaixo do dedo.
func _joker_at(p: Vector2) -> bool:
	var c := monsters[0]
	if c == null or _held.has(c) or c == _launched:
		return false
	var at := monster_home(0).affine_inverse() * _table_at(p)
	return absf(at.x) < Card.W * 0.5 + 0.08 and absf(at.y) < Card.H * 0.5 + 0.12


## Toque no Coringa da zona ou, com ele levantado, numa das cartas acesas. Falso quando o toque nao era para ele.
func _touch_joker(p: Vector2) -> bool:
	if _joker_at(p):
		if summon != null:
			_lower()
			return true
		if _spell != null:
			return true
		_close_choice()
		selected = null
		arena.clear_marks()
		var who: String = engine.state.players[0].character
		if engine.state.players[0].monster.monster_used:
			_say(Lang.say("%s só uma vez por turno") % Lang.say(engine.rules_of(0).monster_name), -1, 1.3)
			return true
		if engine.state.players[0].monster.monster_uses >= MatchEngine.MAX_MONSTER_USES:  # o Anjo pode gastar os tres no mesmo turno
			_say("Este Coringa já gastou os 3 usos", -1, 1.3)
			return true
		if who == "mosqueteiro":  # a Recarga Rapida nao escolhe nada: o toque ja a usa
			_use_joker({})
			return true
		summon = monsters[0]
		summon.pick_up()
		_light()
		var said: Array = {"mago": ["Escolha a carta copiada", "Nada para copiar agora"], "besta": ["Escolha a sua carta", "Nada para dobrar agora"],
				"anjo": ["Escolha o slot", "Nada para proteger agora"]}[who]
		_say(said[0 if not (_lit.is_empty() and _spots.is_empty()) else 1], -1, 1.3, TOAST_LOW)
		return true
	if summon == null:
		return false
	if engine.state.players[0].character != "mago":
		var on := _under(p)
		var near := Arena.nearest_slot(_table_at(p), 0)
		if on == null and near >= 0:
			on = field[0][near]
		if _lit.has(on):
			_use_joker(_lit[on])
		elif _spots.has(near):
			_use_joker(_spots[near])
		else:
			_lower()
		return true
	for side in 2:
		var s := Arena.nearest_slot(_table_at(p), side)
		var c: Card = field[side][s] if s >= 0 else null
		if c == null:
			continue
		if c == mirrored:  # tocar de novo desfaz a escolha
			_mirror(null)
			return true
		if _lit.has(c):
			if mirrored == null:
				_mirror(c)
				_say("Escolha a sua numeral", -1, 1.3, TOAST_LOW)
			else:
				_use_joker(_lit[c])
			return true
	_lower()
	return true


## A carta copiada fica acesa e um pouco para fora do slot, com o reforco dela.
func _mirror(c: Card) -> void:
	for was: Array in [[mirrored, 0.0], [c, 0.22]]:
		if was[0] != null:
			var side: int = was[0].side
			for one: Card in [was[0]] + pile(side, field[side].find(was[0])):
				one.create_tween().tween_property(one, "global_position:y", one.rest + was[1], 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if mirrored != null:
		mirrored.tween_param("glow", 0.8, 0.0, 0.12)
	mirrored = c
	if c != null:
		c.tween_param("glow", 0.5, 0.8, 0.12)
	_light()


## Ele desiste e volta a zona.
func _lower() -> void:
	summon = null
	_mirror(null)


## O efeito de Monstro do seu personagem, com as escolhas feitas.
func _use_joker(option: Dictionary) -> void:
	var joker := monsters[0]
	var action := option.merged({"type": "monster", "player": 0})
	_lower()
	_float = 0.0  # daqui em diante quem o leva e o anuncio
	toast.visible = false
	match engine.state.players[0].character:
		"mago": await _mimic(action, joker)
		"besta": await _rage(action, joker)
		"anjo": await _shield(action, joker)
		"mosqueteiro": await _reload(action, joker)
	if not _held.has(joker) and not joker.is_in_group("field"):
		at_home(joker, true)  # recusada: ele volta para a zona


## Levantado, o Coringa flutua acima da zona e se inclina para quem joga.
func _hover(delta: float) -> void:
	var joker := monsters[0]
	if joker == null or _held.has(joker) or (_float == 0.0 and summon == null):
		return
	_float = move_toward(_float, 1.0 if summon != null else 0.0, delta / 0.16)
	var u := _float * _float * (3.0 - 2.0 * _float)
	var home := monster_home(0)
	joker.global_transform = Transform3D(Basis(Vector3.RIGHT, 0.45 * u) * home.basis.scaled(Vector3.ONE * (1.0 + 0.10 * u)), home.origin + Vector3(-0.10, 0.50, 0.0) * u)
	joker.param("glow", 0.35 * u)
	if _float == 0.0:
		joker.lie_down(home.origin.y)


## A contagem deste Coringa. Quem chega a mesa sem passar pela mao ganha a sua aqui.
func _count(joker: Card) -> Uses:
	if not uses.has(joker):
		uses[joker] = Uses.new().setup(joker, fx, gear[role(joker.side)][5], engine.state.players[joker.side].monster.monster_uses)
		uses[joker].settle(true)
	return uses[joker]


## O efeito de Monstro do oponente, seja quem for.
func foe_monster(action: Dictionary) -> void:
	match engine.state.players[1].character:
		"mago": await foe_mimics(action)
		"besta": await foe_rages(action)
		"anjo": await foe_shields(action)
		"mosqueteiro": await foe_reloads(action)


## A Furia Selvagem do oponente. Se as cartas mudaram enquanto ele esperava, ele pensa de novo.
func foe_rages(action: Dictionary) -> void:
	await enemy.calm()
	while _spell != null or _arriving(1, int(action.slot)):
		await get_tree().process_frame
	if engine.check(action) != "":
		return
	await _rage(action, monsters[1])


## O Monstro da Besta nos dois sentidos: anuncio com a carta marcada, sem reacao e sem timer, e o efeito equipado.
func _rage(action: Dictionary, joker: Card) -> void:
	var pet := _lying(int(action.player), int(action.target))
	if not _begin(action, joker):
		return
	joker.pick_up()
	_count(joker).settle(false)
	_raised[pet] = true  # o selo da Furia so aparece quando o efeito acabar
	await _announce(joker, null, "Fúria Selvagem", [], [pet])
	_flying += 1
	_update_ready()
	var it := Rage.of(gear[role(joker.side)][6])
	_spell = it
	await it.roar(self, joker, pet)
	_raised.erase(pet)
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## A Protecao Divina do oponente.
func foe_shields(action: Dictionary) -> void:
	await enemy.calm()
	while _spell != null or _arriving(1, int(action.slot)):
		await get_tree().process_frame
	if engine.check(action) != "":
		return
	await _shield(action, monsters[1])


## O Monstro do Anjo nos dois sentidos: anuncio com a carta do slot marcada, sem reacao e sem timer, e o brasao, que sai do Coringa.
func _shield(action: Dictionary, joker: Card) -> void:
	var who := int(action.player)
	var kept: Card = field[who][int(action.slot)]
	if not _begin(action, joker):
		return
	joker.pick_up()
	_count(joker).settle(false)
	var chain: Array[Card] = []
	if kept != null:
		chain.append(kept)
		_raised[kept] = true  # o selo so aparece quando o efeito acabar
	var tune := _tune(who, Tune.MONSTER)
	await _announce(joker, null, "Proteção Divina", [], chain)
	_flying += 1
	_update_ready()
	var crest := Crest.new()
	_spell = crest  # o anuncio se apaga sozinho enquanto o Coringa volta
	await _go_home(joker)
	_sing(tune)
	await crest.play(self, who, int(action.slot), joker)
	fx.only = ""
	_raised.erase(kept)
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## A Recarga Rapida do oponente.
func foe_reloads(action: Dictionary) -> void:
	await enemy.calm()
	await _reload(action, monsters[1])


## O Monstro do Mosqueteiro nos dois sentidos: anuncio sem alvo, sem reacao e sem timer, e as capsulas.
func _reload(action: Dictionary, joker: Card) -> void:
	if not _begin(action, joker):
		return
	joker.pick_up()
	_count(joker).settle(false)
	fx.only = "mosqueteiro-recarga"  # do anuncio ao fim, so os sons da propria magia
	get_tree().create_timer(0.8, false).timeout.connect(fx.sfx.bind("mosqueteiro-recarga-abre", 1.0, 0.0))
	await _announce(joker, null, "Recarga Rápida")
	_flying += 1
	_update_ready()
	var shells := Reload.new()
	_spell = shells  # o anuncio se apaga sozinho enquanto o Coringa volta
	await _go_home(joker)
	fx.sfx("mosqueteiro-recarga-vai0", 1.0, 0.0)
	await shells.reload(self, joker)
	fx.only = ""
	_spell = null
	_flying -= 1
	_update_ready()


## Depois do anuncio, o Coringa bate de volta na Zona Monstro.
func _go_home(joker: Card) -> void:
	var a := _seen(rig.goal.affine_inverse() * joker.global_transform)
	var tw := joker.create_tween()
	tw.tween_method(func(u: float) -> void: fly_home(joker, a, u), 0.0, 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	at_home(joker)


func monster_home(side: int) -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.MONSTER_SIZE), Arena.monster_pos(side))


## O Coringa a caminho da Zona Monstro: "a" e onde ele estava, visto da camera, e "u" vai de 0 a 1.
func fly_home(joker: Card, a: Array, u: float) -> void:
	joker.global_transform = rig.goal * _bow(a, _seen(rig.goal.affine_inverse() * monster_home(joker.side)), Vector2(0, -90), Vector2(0, -170), u, clampf(u, 0.0, 1.0))


func at_home(joker: Card, fade := false, quiet := false) -> void:
	joker.global_transform = monster_home(joker.side)
	joker.spot = joker.global_position
	joker.lie_down(joker.spot.y)
	_held.erase(joker)
	if uses.has(joker) and engine.state.players[joker.side].monster != null:
		uses[joker].settle(true)
		uses[joker].spend(engine.state.players[joker.side].monster.monster_uses)
	if fade:
		joker.tween_param("glow", 0.35, 0.0, 0.3)
	if not quiet:
		fx.sfx("card-land-light", 1.0, 0.0)


## A Ilusao Arcana do oponente. Se as cartas mudaram enquanto ele esperava, ele pensa de novo.
func foe_mimics(action: Dictionary) -> void:
	await enemy.calm()
	while _spell != null or _arriving(int(action.source_player), int(action.source_slot)) or _arriving(1, int(action.slot)):
		await get_tree().process_frame  # a carta do slot ainda esta chegando nele, ou uma magia sua comecou antes
	if engine.check(action) != "":
		return
	await _mimic(action, monsters[1])


## O Monstro do Mago nos dois sentidos: anuncio com a carta copiada e a que recebe, sem reacao e sem timer, e o efeito equipado.
func _mimic(action: Dictionary, joker: Card) -> void:
	var who := int(action.player)
	var source: Card = field[int(action.source_player)][int(action.source_slot)]
	var target: Card = field[who][int(action.slot)]
	var since := engine.events.size()
	if not _begin(action, joker):
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "value_copied")[0]
	joker.pick_up()
	_count(joker).settle(false)
	var trick := Illusion.of(gear[role(who)][3])
	var tune := _tune(who, Tune.MONSTER) if trick is Puppet else null  # os sons sao dos momentos da Marionete
	await _announce(joker, null, "Ilusão Arcana", [], [source, target])
	_flying += 1
	_update_ready()
	_spell = trick
	await _foe_gesture(who, "monster")
	_sing(tune)
	await trick.mimic(self, who, joker, source, target, int(event.value))
	fx.only = ""
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## O Tiro de Cobertura do oponente. Com a Recarga Rapida, a carta sai da sua mao.
func foe_covers(action: Dictionary) -> void:
	await enemy.calm()
	if engine.check(action) != "":
		return
	var magic := _foe_card(int(action.card))
	var mine := _my_card(int(action.cards[0]))
	await _cover(action, magic, mine if mine != null else _foe_card(int(action.cards[0]), magic))


## O J do Mosqueteiro nos dois sentidos: anuncio com a carta descartada como alvo e, se ninguem o anular, o Ricochete.
func _cover(action: Dictionary, magic: Card, prey: Card) -> void:
	var since := engine.events.size()
	var error := engine.apply(action) if _spell == null else "busy"
	if error != "":
		if magic.side == 1:
			push_error("jogada recusada (%s): %s" % [error, action])
		return
	if magic.side == 1:
		magic.become(engine.events[since].cards[0].label)
		if reading():
			_close_menus()  # voce pode precisar reagir
		_let_go()
		selected = null
		_close_choice()
		arena.clear_marks()
	if prey.side == 0:
		_raised[prey] = true  # ninguem a pega ate o fim
	fx.no_cards = true  # do anuncio ao fim, so os sons da propria magia
	var goes := await _announce(magic, prey, engine.events[since].name)
	_raised.erase(prey)
	if not goes:
		fx.no_cards = false
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "cards_discarded")[0]
	prey.id = int(event.cards[0].id)
	prey.become(event.cards[0].label)
	_spell = Ricochet.new()
	_flying += 1
	_update_ready()
	await _spell.play(self, magic, prey)
	fx.no_cards = false
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## A Rajada Reveladora do oponente. Se as cartas mudaram enquanto ele esperava, ele pensa de novo.
func foe_bursts(action: Dictionary) -> void:
	await enemy.calm()
	var aims: Array = action.get("reveals", [])  # pode vir sem alvo nenhum
	for id: int in aims:
		var c := _my_card(id)
		while is_instance_valid(c) and not hand.has(c) and not c.is_in_group("field"):
			await get_tree().process_frame  # a carta do slot ainda esta chegando nele
	if engine.check(action) != "":
		return
	var magic := _foe_card(int(action.card))
	var spent: Array[Card] = []
	for id: int in action.cards:
		var mine := _my_card(id)
		if mine == null:
			var known := foe_hand.filter(func(c: Card) -> bool: return c.id == id)
			mine = known[0] if not known.is_empty() else foe_hand.filter(func(c: Card) -> bool: return c.id < 0 and c != magic and not spent.has(c)).pick_random()
		spent.append(mine)
	var marks: Array[Card] = []
	for id: int in aims:
		marks.append(_my_card(id))
	await _burst(action, magic, spent, marks)


## Uma carta sua, na mao ou nos slots.
func _my_card(id: int) -> Card:
	var all: Array = hand + field[0] + pile(0, 0) + pile(0, 1) + pile(0, 2)
	for c: Card in all:
		if c != null and c.id == id:
			return c
	return null


## O Q do Mosqueteiro nos dois sentidos: anuncio com todos os alvos marcados e, se ninguem o anular, a Rajada.
func _burst(action: Dictionary, magic: Card, spent: Array[Card], marks: Array[Card]) -> void:
	var since := engine.events.size()
	if not _begin(action, magic):
		return
	for c in marks:
		_raised[c] = true  # ninguem a pega ate o fim
		c.param("prey", Color(Kit.hot(magic.side, 0.15), 1.0))
	for c in spent:
		if c.side == 0:
			_raised[c] = true
	var lying := marks.filter(func(c: Card) -> bool: return c.is_in_group("field"))
	var first: Card = lying[0] if not lying.is_empty() else null if marks.is_empty() else marks[0]
	fx.no_cards = true
	var goes := await _announce(magic, first, engine.events[since].name, marks.duplicate())
	for c in marks:
		c.param("prey", Color(0, 0, 0, 0))
		if goes:
			_raised[c] = true
		else:
			_raised.erase(c)
	for c in spent:
		_raised.erase(c)
	if not goes:
		fx.no_cards = false
		return
	for event: Dictionary in engine.events.slice(since):
		if event.type in ["cards_discarded", "cards_revealed"]:
			var cards := spent if event.type == "cards_discarded" else marks
			for i in event.cards.size():
				cards[i].id = int(event.cards[i].id)
				cards[i].become(event.cards[i].label)
	marks.sort_custom(func(a: Card, b: Card) -> bool: return rig.unproject_position(a.global_position).x < rig.unproject_position(b.global_position).x)
	_flying += 1
	_update_ready()
	var volley := Volley.new()
	_spell = volley
	await volley.fire(self, magic, spent, marks)
	fx.no_cards = false
	for c in marks:
		_raised.erase(c)
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## O Roubo Brutal do oponente.
func foe_robs(action: Dictionary) -> void:
	await enemy.calm()
	await _rob(action, _foe_card(int(action.card)))


## O K da Besta nos dois sentidos: anuncio com as duas cartas marcadas e, se ninguem o anular, o Naco.
func _rob(action: Dictionary, magic: Card) -> void:
	var who := magic.side
	var slots := [int(action.slot), int(action.target_slot)]
	var given: Card = field[who][slots[0]]
	var taken: Card = field[1 - who][slots[1]]
	var since := engine.events.size()
	if not _begin(action, magic):
		return
	if not await _announce(magic, null, engine.events[since].name, [], [given, taken]):
		return
	# A que passa a ser sua continua oculta, mas a tela precisa saber qual e quando ela lutar.
	var mine: CardData = engine.state.players[0].field[slots[who]].main
	var comes: Card = taken if who == 0 else given
	comes.id = mine.id
	comes.become(mine.label())
	_flying += 1
	_update_ready()
	var heist := Heist.new()
	_spell = heist
	await heist.steal(self, magic, given, taken, slots[0], slots[1])
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## O Tiro Certeiro do oponente.
func foe_snipes(action: Dictionary) -> void:
	await enemy.calm()
	await _snipe(action, _foe_card(int(action.card)))


## O K do Mosqueteiro nos dois sentidos: anuncio com o alvo marcado e, se ninguem o anular, a bala que volta.
func _snipe(action: Dictionary, magic: Card) -> void:
	var prey := _lying(1 - magic.side, int(action.target))
	var since := engine.events.size()
	if not _begin(action, magic):
		return
	fx.no_cards = true
	if not await _announce(magic, prey, engine.events[since].name):
		fx.no_cards = false
		return
	var spent: Array = engine.state.players[magic.side].spell_discards
	_flying += 1
	_update_ready()
	var shot := Sniper.new()
	_spell = shot
	await shot.snipe(self, magic, prey, spent[0] + spent[1])
	fx.no_cards = false
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()


## A carta da mesa que as regras chamam por este numero: a dele, oculta, nao sabe o proprio.
func _lying(side: int, id: int) -> Card:
	for s in 3:
		var slot: FieldSlot = engine.state.players[side].field[s]
		if slot.main != null and slot.main.id == id:
			return field[side][s]
		for i in slot.horizontals.size():
			if slot.horizontals[i].id == id:
				return pile(side, s)[i]
	return null


## O Q do oponente.
func foe_redraws(action: Dictionary) -> void:
	await enemy.calm()
	while _spell != null or _arriving(int(action.target_player), int(action.slot)):
		await get_tree().process_frame  # a carta do slot ainda esta chegando nele, ou uma magia sua comecou antes
	if engine.check(action) != "":
		return
	var id := int(action.numeral)
	var mine := hand.filter(func(c: Card): return c.id == id)
	var magic := _foe_card(int(action.card))
	await _redraw(action, magic, mine[0] if not mine.is_empty() else _foe_card(id, magic))


## O Q nos dois sentidos: anuncio com a carta do slot como alvo e, se ninguem o anular, o Redesenho.
func _redraw(action: Dictionary, magic: Card, numeral: Card) -> void:
	var own := int(action.get("target_player", action.player))
	var slot := int(action.slot)
	var old: Card = field[own][slot]
	var since := engine.events.size()
	var error := engine.apply(action) if _spell == null else "busy"
	if error != "":
		if magic.side == 1:
			push_error("jogada recusada (%s): %s" % [error, action])
		return
	if magic.side == 1:
		magic.become(engine.events[since].cards[0].label)
		if reading():
			_close_menus()  # voce pode precisar reagir
		_let_go()
		selected = null
		_close_choice()
		arena.clear_marks()
	_raised[numeral] = true  # ninguem a pega ate o fim
	numeral.param("prey", Color(Kit.hot(magic.side, 0.15), 1.0))
	var tune := _tune(magic.side, Tune.Q)
	var goes := await _announce(magic, old, engine.events[since].name)
	numeral.param("prey", Color(0, 0, 0, 0))
	_raised.erase(numeral)
	if not goes:
		_untune(tune)
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == "card_swapped")[0]
	numeral.id = int(event.cards[0].id)
	numeral.become(event.cards[0].label)
	if own == 1:
		old.id = int(event.returned[0].id) if old.revealed else -1
		if old.revealed:
			old.become(event.returned[0].label)
	_flying += 1
	_update_ready()
	_spell = Redraw.new()
	await _foe_gesture(magic.side, "magic_q", 0.70)   # a carta mergulha no caldeirao quando os desenhos se apagam
	_sing(tune)
	await _spell.play(self, magic, numeral, old, own, slot)
	fx.only = ""
	_spell = null
	_flying -= 1
	_update_ready()
	_sync()
	await _tear(_burned(since))


## O As e o J nao vao a mesa: procuram outra carta.
func _seeks(c: Card) -> bool:
	return c.raw_ace() or _casts(c) or _points(c) or (_breaks(c) and phase == Phase.PICK) or casting.owns(c)


## A carta da mao da Besta mais perto deste ponto da tela.
func _prey_at(px: Vector2) -> Card:
	var best: Card = null
	if _spell != null:  # outra magia ainda esta na mesa: nenhuma carta se acende como alvo
		return best
	var gap := 170.0
	var view_xf := _view_xf()
	var inv := view_xf.affine_inverse()
	for i in foe_hand.size():
		var c := foe_hand[i]
		if _held.has(c) or _deals.has(c):
			continue
		var off := px.distance_to(rig.to_px(_foe_xf_in(view_xf, inv, i, foe_hand.size()).origin))
		if off < gap:
			gap = off
			best = c
	return best


## O J revela a carta escolhida ou, se ela ja esta revelada, a descarta.
func _cast(magic: Card, prey: Card) -> void:
	_model = null
	selected = null
	prey.param("glow", 0.0)
	var id := prey.id
	if id < 0:  # oculta, para a tela, pode ser qualquer uma das que ela ainda nao conhece
		var known := foe_hand.map(func(c: Card): return c.id)
		id = engine.state.players[1].hand.filter(func(c: CardData): return not known.has(c.id)).pick_random().id
	var since := engine.events.size()
	if _spell != null or engine.apply({"type": "magic", "player": 0, "card": magic.id, "target": id}) != "":
		return
	var burns := prey.revealed
	var tune := _tune(0, Tune.J)
	if not await _announce(magic, prey, engine.events[since].name):
		_untune(tune)
		return
	var event: Dictionary = engine.events.slice(since).filter(func(e): return e.type == ("cards_discarded" if burns else "cards_revealed"))[0]
	prey.id = id
	prey.become(event.cards[0].label)
	await _runes(magic, prey, burns, tune)


## O J do oponente contra a sua mao.
func foe_casts(action: Dictionary) -> void:
	await enemy.calm()
	var since := engine.events.size()
	var error := engine.apply(action)
	if error != "":
		push_error("jogada recusada (%s): %s" % [error, action])
		return
	var prey: Card = hand.filter(func(c: Card): return c.id == int(action.target))[0]
	var magic := _foe_card(int(action.card))
	magic.become(engine.events[since].cards[0].label)
	if reading():
		_close_menus()  # elas ficam no lugar da mao, e voce pode precisar reagir
	_let_go()
	selected = null
	_close_choice()
	arena.clear_marks()
	var tune := _tune(1, Tune.J)
	if not await _announce(magic, prey, engine.events[since].name):
		_untune(tune)
		return
	_raised[prey] = true  # ninguem a pega ate as runas acabarem
	await _runes(magic, prey, prey.revealed, tune)
	_raised.erase(prey)


## O gesto do Mago do outro lado da mesa; "lead" e quanto ele comeca antes do efeito.
func _foe_gesture(side: int, clip: String, lead := 0.0) -> void:
	if side == 0:
		return
	enemy.cast(clip)
	if lead > 0.0:
		await fx.wait(lead)


## O som proprio da magia, no estilo que o dono dela equipou. Do anuncio ao fim, as cartas nao fazem som.
func _tune(side: int, kind: int) -> Tune:
	var it := Tune.of(fx, role(side), kind, tunes[role(side)][kind])
	fx.no_cards = it != null
	return it


## Ela foi anulada.
func _untune(tune: Tune) -> void:
	fx.no_cards = false
	if tune != null:
		tune.queue_free()


## O efeito comeca: so se ouvem os sons dele. Quem espera o efeito devolve os outros.
func _sing(tune: Tune, skip: Array = []) -> void:
	fx.no_cards = false
	if tune != null:
		fx.only = "magia"
		tune.start(skip)


## Anuncio, alvo (se houver), aviso com timer e reacao. Falso quando a magia foi anulada: as duas cartas ja estao no Cemiterio.
## "chain" sao os alvos na mesa marcados um depois do outro.
func _announce(magic: Card, prey: Card, title: String, also: Array[Card] = [], chain: Array[Card] = []) -> bool:
	var voice := Voice.new()
	voice.also = also
	voice.game = self
	voice.aside = magic in monsters
	_spell = voice
	_flying += 1
	toast.visible = false  # o aviso de antes taparia a carta anunciada
	_update_ready()
	add_child(voice)
	await voice.announce(magic.side, magic, title, SPELL_TEXT[title])
	if prey != null:
		voice.aside = prey.is_in_group("field")
		if magic.side == 0 or voice.aside:
			await voice.open_target()
		await voice.pick(prey)
	if not chain.is_empty():
		voice.aside = voice.aside or prey == null  # so alvos da mesa
		await voice.open_target()
		await voice.pick_each(chain)
	if pause > 0 and not magic in monsters:
		await voice.pause(pause)
	var reply: Card = null
	if not engine.state.pending.is_empty():
		reply = await _reaction(voice, 1 - magic.side)
	if reply != null:
		await voice.react(reply)
		voice.leave()
		_spell = null
	else:
		voice.release()
	_flying -= 1
	_update_ready()
	return reply == null


## Os tres segundos de quem pode reagir. A Besta decide sozinha; voce toca na carta acesa.
func _reaction(voice: Voice, who: int) -> Card:
	var action := {"type": "pass", "player": who}
	var reply: Card = null
	if who == 1:
		if script_ranks.has("react"):
			action = {"type": "react", "player": 1, "card": engine.reaction_cards(1)[0].id}
		elif not script_ranks.has("pass"):
			action = ai.decide()
		if action.type == "react":
			reply = _foe_card(int(action.card))
			get_tree().create_timer(randf_range(0.6, 1.6), false).timeout.connect(func(): voice.answered.emit(reply))
		await voice.ask([])
	else:
		var able := engine.reaction_cards(0).map(func(c: CardData): return c.id)
		reply = await voice.ask(hand.filter(func(c: Card): return able.has(c.id)))
		if reply != null:
			action = {"type": "react", "player": 0, "card": reply.id}
	var since := engine.events.size()
	var error := engine.apply(action)
	if error != "":
		push_error("reacao recusada (%s): %s" % [error, action])
		return null
	if reply != null:
		reply.become(engine.events[since].cards[0].label)
	return reply


func _runes(magic: Card, prey: Card, burns: bool, tune: Tune) -> void:
	prey.revealed = true
	_spell = Runes.new()
	_held[magic] = _spell
	_sync()
	_flying += 1
	_update_ready()
	await _foe_gesture(magic.side, "magic_j")
	_sing(tune, ["revela", "volta", "pousa"] if burns else [])  # a que queima nao se mostra nem volta
	await _spell.play(self, magic, prey, burns)
	fx.only = ""
	_held.erase(prey)
	_spell = null
	_flying -= 1
	_update_ready()


func _set_model(c: Card) -> void:
	if c == _model:
		return
	if _model != null:
		_model.tween_param("glow", 0.7, 0.0, 0.10)
	_model = c
	if c != null:
		c.tween_param("glow", 0.0, 0.7, 0.10)


## O As copia o valor de "ref". Pelas regras os dois ficam revelados.
func _copy(ace: Card, ref: Card) -> void:
	_model = null
	selected = null
	arena.clear_marks()
	if engine.apply({"type": "ace", "player": 0, "card": ace.id, "target": ref.id}) != "":
		ref.param("glow", 0.0)
		return
	await _stamp(ace, ref, field[0].find(ref), ref.value())


func _stamp(ace: Card, ref: Card, slot: int, value: int) -> void:
	var hidden := not ref.revealed and (slot >= 0 or ref.side == 1)
	ace.copied = value
	ace.revealed = true
	ref.revealed = true
	var stamp := Stamp.new()
	_held[ace] = stamp
	if ref.side == 1:
		_held[ref] = stamp
	else:
		_raised[ref] = true
	_flying += 1
	_update_ready()
	await stamp.play(self, ace, ref, slot, hidden)
	_held.erase(ace)
	_held.erase(ref)
	_flying -= 1
	_update_ready()


## No Giro a carta fica presa perto da mao: cede ao puxao, cada vez menos, e so voa quando voce solta.
func _hold(c: Card, i: int, delta: float) -> void:
	var fast := 1.0 - exp(-delta * 36.0)
	var home := _hand_xf(i)
	c.pull = c.pull.lerp(Giro.give(drag_pos - press_pos), fast)
	c.tilt = lerpf(c.tilt, -1.0 if not _places(c) and _aim(drag_pos, _velocity(drag_pos)) == 0 else 1.0, 1.0 - exp(-delta * 12.0))
	var k := c.pull.length() / Giro.LEASH.y
	var depth := lerpf(-c.position.z, HAND_DEPTH - 0.27 * Rig.FAR, 1.0 - exp(-delta * 22.0))
	var lean := Quaternion(Vector3.RIGHT, -deg_to_rad(13.0) * k) * Quaternion(Vector3.BACK, -deg_to_rad(6.0) * k * c.tilt)
	var to := Transform3D(Basis(lean) * home.basis, rig.at(rig.px_from(Transform3D.IDENTITY, home.origin) + c.pull, depth))
	c.track(rig, to, delta)
	c.position = to.origin
	c.quaternion = to.basis.get_rotation_quaternion()
	c.scale = Vector3.ONE * HAND_SCALE
	c.stretch(1.0 - 0.04 * k, 1.0 + 0.08 * k)
	c.param("bend", 0.12 * k)


func _drop_tail() -> void:
	for r in _tail:
		r.finish()
	_tail.clear()


## Velocidade do dedo, em pixels por segundo, nos ultimos instantes. Dedo parado e zero.
func _velocity(p: Vector2) -> Vector2:
	var start := _pulse - FLICK_WINDOW
	var from := p
	var since := _pulse
	for i in range(_path.size() - 1, -1, -1):
		from = _path[i][1]
		since = maxf(_path[i][0], start)
		if _path[i][0] <= start:
			break
	return (p - from) / maxf(_pulse - since, 1.0 / 60.0)


## A carta anda acima do dedo; no Giro ela nao sai da mao, e quem aponta e o dedo.
func lift() -> Vector2:
	return Vector2.ZERO if launch == 1 else DRAG_LIFT


## Slot em que a carta cai se for solta agora: o que esta debaixo dela ou, num puxao rapido para a mesa, o
## que esta na linha do puxao, sem precisar chegar la.
func _aim(p: Vector2, v: Vector2) -> int:
	var best := Arena.nearest_slot(_table_at(p + lift()), 0, 1.3)
	if v.length() < FLICK or v.y > -0.35 * v.length():
		return best
	var gap := INF
	for s in 3:
		var at := rig.unproject_position(Arena.slot_pos(0, s))
		var off := absf(p.x + v.x / v.y * minf(at.y - p.y, 0.0) - at.x)
		if _can(s) and off < gap:
			gap = off
			best = s
	return maxi(best, 0)


func _screen_to_hand(p: Vector2, depth: float) -> Vector3:
	return rig.at(Vector2(p.x - vs.x * 0.5 + 540.0, _ref(p.y)), depth)


## A carta de cima ganha o toque: a levantada primeiro, depois da direita para a esquerda.
func _hand_at(p: Vector2) -> Card:
	var order := hand.duplicate()
	order.reverse()
	if selected != null and not _digs(selected):
		order.erase(selected)
		order.push_front(selected)
	for c: Card in order:
		var local := c.transform.affine_inverse() * _screen_to_hand(p, -c.position.z)
		if absf(local.x) < Card.W * 0.5 and absf(local.y) < Card.H * 0.5 + 0.08:
			return c
	return null


func _table_at(p: Vector2) -> Vector3:
	var o := rig.project_ray_origin(p)
	var d := rig.project_ray_normal(p)
	return o + d * (-o.y / d.y) if d.y < -0.01 else Vector3(0, 0, 99)


# ------------------------------------------------------------------- entrada

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			press(e.position)
		elif e.canceled:
			if dragging != null:
				selected = null
			_let_go()
		else:
			release(e.position)


## O arraste e lido antes da interface: os botoes no caminho engoliriam o movimento.
func _input(e: InputEvent) -> void:
	if sure and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and not b_ready.get_global_rect().has_point(e.position):
		_ask(false)  # tocar em outro lugar desiste
	if ties.takes(e):
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and pointer_down:
		drag(e.position)


func press(p: Vector2) -> void:
	if not ties.touch(p) and not tabletop.holds(p):
		_press(p)
	ties.pressed_all()


func _press(p: Vector2) -> void:
	pointer_down = true
	keywords.later = Callable()
	press_pos = p
	drag_pos = p
	_path = [[_pulse, p]]
	if reading():
		_close_menus()  # tocar na mesa fecha a consulta
		pointer_down = false
		return
	if numeral.busy:
		pointer_down = false
		return
	if _spell is Voice:  # so a reacao e aceita enquanto a magia e anunciada
		pointer_down = false
		var reply := _hand_at(p)
		if reply in _spell.options:
			_spell.answered.emit(reply)
		return
	if absf(p.x - vs.x * 0.5) < (430.0 if foe_open > 0.0 else 190.0) and absf(_ref(p.y) - FOE_Y) < 90.0:
		foe_open = FOE_OPEN
	if casting.press(p):
		return
	if selected == null and marked.is_empty() and graveyard.touches(p) and _hand_at(p) == null and may_read():
		pointer_down = false
		graveyard.unfold()
		return
	if phase == Phase.PICK:
		_press_pick(p)
		return
	if phase == Phase.DRAW:
		_press_draw(p)
		return
	if phase != Phase.STRATEGY:
		return
	if numeral.touches(p):
		pointer_down = false
		numeral_by_hand()
		return
	var c := _hand_at(p)
	if _redraws(selected) and _touch_redraw(p, c):
		return
	if c == null and _touch_joker(p):
		return
	if c != null:
		_hide_choice()
		if _held.has(c) or _raised.has(c):
			pass  # o Carimbo ainda esta com ela
		elif _points(selected) and _lit.has(c):
			_aim_by_hand(selected, c)
		elif selected != null and selected.raw_ace() and c != selected and c.playable():
			_copy(selected, c)
		elif _locked(c):
			keywords.after(c, _say.bind(LOCKED, -1, 1.3))
		elif _redraws(c):  # so por toque: ele nao sai da mao
			keywords.after(c, _raise_queen.bind(c))
		elif _seeks(c):
			_close_choice()
			dragging = c
		elif c.playable() or _places(c):
			dragging = c
			# Pega ela de onde estiver, mesmo a caminho da mao.
			c.pull = rig.px_from(Transform3D.IDENTITY, c.position) - rig.px_from(Transform3D.IDENTITY, _hand_xf(hand.find(c)).origin)
		else:
			keywords.after(c, _say.bind("Só no Combate" if _breaks(c) else "Agora não", -1, 1.3))
	elif _redraws(selected):
		selected = null
	elif _casts(selected):
		var prey := _prey_at(_seek_px(p) + Vector2(0, 90))
		if prey != null:
			_cast(selected, prey)
		selected = null
	elif _points(selected):
		var prey := _prop_at(p)
		if prey != null:
			_aim_by_hand(selected, prey)
		selected = null
	elif _places(selected):
		if _near_zone(_table_at(p)):
			_place_joker(selected)
		selected = null
		arena.clear_marks()
	elif selected != null:
		var s := Arena.nearest_slot(_table_at(p), 0)
		if selected.raw_ace():
			if s >= 0 and field[0][s] != null and field[0][s].is_in_group("field") and not _raised.has(field[0][s]):
				_copy(selected, field[0][s])
		elif s >= 0:
			_try_place(selected, s)
		selected = null
		arena.clear_marks()
	else:
		_touch_field(p)


func _raise_queen(c: Card) -> void:
	if phase != Phase.STRATEGY or _held.has(c) or not c in hand or _spell is Voice:
		return
	_close_choice()
	arena.clear_marks()
	selected = null if selected == c else c
	while selected == c and _spell != null:  # outra magia ainda esta na mesa: a escolha se acende quando ela acabar
		await get_tree().process_frame
	_light()
	if selected == c:
		_say("Escolha a carta que entra" if not _lit.is_empty() else "Nada para trocar agora", -1, 1.3, TOAST_LOW)


## No Combate, enquanto o jogo espera: o K, da mao ou ja levantado, ou o slot que vai lutar.
func _press_pick(p: Vector2) -> void:
	if _spell != null:
		return
	var c := _hand_at(p)
	if c == null and not _breaks(selected) and _touch_joker(p):
		pass
	elif c != null and _locked(c):
		keywords.after(c, _say.bind(LOCKED, -1, 1.3))
	elif _breaks(c):
		dragging = c
	elif _breaks(selected):
		var prey := _prop_at(p)
		if prey != null:
			_aim_by_hand(selected, prey)
		selected = null
	elif not _waiting():
		picked = Arena.nearest_slot(_table_at(p), 0)


func drag(p: Vector2) -> void:
	if tabletop.moves(p):
		return
	drag_pos = p
	_path.append([_pulse, p])
	if _path.size() > 24:
		_path.pop_front()
	if casting.owns(dragging):
		casting.drag(p)
		return
	if phase == Phase.DRAW:
		if dragging != null:
			arena.mark_grave(0.0 if p.distance_to(press_pos) <= 24.0 else 1.0 if _over_grave(p) else 0.5)
		return
	if dragging != null and p.distance_to(press_pos) > 24.0:
		if selected == dragging:
			# O lugar dela desce ao deixar de estar escolhida, mas a carta nao pula.
			var i := hand.find(dragging)
			var up := rig.px_from(Transform3D.IDENTITY, _hand_xf(i).origin)
			selected = null
			dragging.pull += up - rig.px_from(Transform3D.IDENTITY, _hand_xf(i).origin)
		selected = null
		if _breaks(dragging) or _points(dragging):
			_light()
			_set_model(_prop_at(p))
		elif _casts(dragging):
			_set_model(_prey_at(_seek_px(p) + Vector2(0, -140)))  # a que aponta acima dele, para ele nao a tapar
		elif dragging.raw_ace():
			_set_model(_model_at(_seek_px(p), dragging))
		elif _places(dragging):
			arena.mark_monster(_aims_zone(p, _velocity(p)) and _refused(dragging) == "")
		else:
			_marks(_aim(p, _velocity(p)))


## A carta arrastada volta para a mao.
func _let_go() -> void:
	pointer_down = false
	if dragging != null:
		dragging = null
		_set_model(null)
		_drop_tail()
		arena.clear_marks()
		arena.mark_grave(0.0)


func release(p: Vector2) -> void:
	if tabletop.lets_go(p):
		return
	var c := dragging
	var model := _model
	_let_go()
	if casting.owns(c):
		casting.release(c, p)
		return
	if c != null and phase == Phase.DRAW:
		if p.distance_to(press_pos) > 24.0:
			_coming_back.append(c)
			if _over_grave(p) and _why_not(c) == "":
				var one: Array[Card] = [c]
				_toss(one, true)
		return
	if c == null:
		keywords.tap()
		return
	if p.distance_to(press_pos) <= 24.0:
		if _places(c):
			_tap_joker(c)
			return
		if swapping >= 0:
			_swap(c)
			return
		selected = null if selected == c else c
		if _breaks(selected) or _points(selected):
			_hint(selected)
		elif selected != null:
			_marks(-1)
		return
	if _breaks(c) or _points(c):
		if model != null and phase == (Phase.PICK if _breaks(c) else Phase.STRATEGY):
			_aim_by_hand(c, model)
		return
	if _seeks(c):
		if model != null and phase == Phase.STRATEGY:
			if _casts(c):
				_cast(c, model)
			else:
				_copy(c, model)
		return
	var v := _velocity(p)
	if _places(c):
		if _aims_zone(p, v) and phase == Phase.STRATEGY:
			_place_joker(c, v.limit_length(FULL_FLICK) / FULL_FLICK)
		return
	var s := _aim(p, v)
	if s >= 0 and phase == Phase.STRATEGY and swapping >= 0:
		_swap(c, v.limit_length(FULL_FLICK) / FULL_FLICK)
	elif s >= 0 and phase == Phase.STRATEGY:
		_try_place(c, s, v.limit_length(FULL_FLICK) / FULL_FLICK)


func _can(s: int) -> bool:
	return field[0][s] == null or engine.state.players[0].horizontal_count() < engine.max_horizontals(0)


func _marks(only: int) -> void:
	if _casts(selected):
		arena.clear_marks()
		return
	if selected != null and selected.raw_ace():
		for i in 3:
			arena.mark(0, i, 1.0 if field[0][i] != null else 0.0)
		return
	for i in 3:
		arena.mark(0, i, 1.0 if (i == swapping if swapping >= 0 else _can(i) and (only < 0 or only == i)) else 0.0)


func _try_place(c: Card, s: int, flick := Vector2.ZERO) -> void:
	var sideways: bool = field[0][s] != null
	if sideways and _held.has(field[0][s]):
		return  # uma magia levantou a carta deste slot
	match engine.apply({"type": "play", "player": 0, "card": c.id, "slot": s, "horizontal": sideways}):
		"": pass
		"horizontal_limit":
			var most := engine.max_horizontals(0)  # o Tiro de Cobertura e o Reforco Angelical dao mais um
			_say(Lang.say("Só %d reforço%s por turno") % [most, "" if most == 1 else "s"], -1, 0.9)
			return
		_: return
	hand.erase(c)
	to_field(c, 0, s, sideways, [launch, landing], flick, sideways and _covered(0))
	_sync()


# ----------------------------------------------------- devolver e trocar

## Tocar numa carta sua da mesa abre os botoes dela. Revelada ou modificada, ela ja nao sai dali.
func _touch_field(p: Vector2) -> void:
	var was := chosen_card
	if was != null and _time - _opened < TWICE and _over(was, p):
		_take_back()
		return
	_close_choice()
	if engine.state.phase != MatchState.Phase.STRATEGY:
		return
	for sideways in [true, false]:  # o reforco esta por cima
		for s in 3:
			var stack: Array = pile(0, s) if sideways else [field[0][s]]
			stack.reverse()  # o ultimo reforco esta por cima dos outros
			for c: Card in stack:
				if c == null or not c.is_in_group("field") or was == c:
					continue
				if not _over(c, p):
					continue
				if engine.check(_undo(s, sideways, c)) != "":
					keywords.after(c, _say.bind("Essa carta não sai mais daí", -1, 0.9))
					return
				_open_choice(s, sideways, c)
				return


func _over(c: Card, p: Vector2) -> bool:
	var at := c.global_transform.affine_inverse() * _table_at(p)
	return absf(at.x) <= Card.W * 0.5 and absf(at.y) <= Card.H * 0.5


func _undo(s: int, sideways: bool, c: Card = null) -> Dictionary:
	if sideways:
		return {"type": "undo_horizontal", "player": 0, "slot": s, "card": (c if c != null else extra[0][s]).id}
	return {"type": "undo", "player": 0, "slot": s}


func _open_choice(s: int, sideways: bool, c: Card = null) -> void:
	_opened = _time
	chosen = s
	chosen_extra = sideways
	chosen_card = c if c != null else (extra if sideways else field)[0][s]
	var both := not sideways and not hand.is_empty()
	var at := rig.unproject_position(slot_xf(0, s, sideways).origin)
	var wide := 500.0 if both else 240.0
	var left := clampf(at.x - wide * 0.5, 20.0, vs.x - 20.0 - wide)
	b_back.place(Rect2(left, at.y + 90.0, 240, 80))
	b_swap.place(Rect2(left + 260.0, at.y + 90.0, 240, 80))
	b_back.visible = true
	b_swap.visible = both
	arena.mark(0, s, 1.0)


## Fecha os botoes; a troca que ja comecou continua a espera da carta.
func _hide_choice() -> void:
	chosen = -1
	chosen_card = null
	b_back.visible = false
	b_swap.visible = false


func _close_choice() -> void:
	if chosen >= 0 or swapping >= 0:
		arena.clear_marks()
	swapping = -1
	_hide_choice()


func _take_back() -> void:
	var s := chosen
	var sideways := chosen_extra
	var one := chosen_card
	_close_choice()
	var since := engine.events.size()
	if phase != Phase.STRATEGY or s < 0 or engine.apply(_undo(s, sideways, one)) != "":
		return
	var over := pile(0, s)
	if not over.is_empty():
		over[0].mates.clear()
	extra[0][s] = null
	if sideways:
		over.erase(one)
		_to_hand(one)
		_restack(s, over)
	else:
		_to_hand(field[0][s])
		field[0][s] = null
		for c in over:
			_to_hand(c)
	_sync()
	_update_ready()
	_tear(_burned(since))


## Os reforcos que ficam no slot depois que um deles saiu: o de baixo volta a ser o primeiro, e os outros descem um lugar.
func _restack(s: int, left: Array[Card]) -> void:
	if left.is_empty():
		return
	extra[0][s] = left[0]
	left[0].mates = left.slice(1)
	for i in left.size():
		var to := slot_xf(0, s, true).origin + Vector3(0, 0.03, 0.26 * Arena.toward(0)) * i
		left[i].rest = to.y
		left[i].create_tween().tween_property(left[i], "global_position", to, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _start_swap() -> void:
	var s := chosen
	_hide_choice()
	swapping = s
	_marks(-1)
	_say("Escolha a carta da mão", -1, 1.3)


func _swap(c: Card, flick := Vector2.ZERO) -> void:
	var s := swapping
	_close_choice()
	var since := engine.events.size()
	if engine.apply({"type": "swap", "player": 0, "card": c.id, "slot": s}) != "":
		return
	var old: Card = field[0][s]
	hand.erase(c)
	to_field(c, 0, s, false, [launch, landing], flick)
	_to_hand(old)
	_sync()
	var torn := _burned(since)
	while _launched == c and torn != [[], []]:  # a que entra pousa antes de a Besta rasgar a que voltou
		await get_tree().process_frame
	_tear(torn)


## Da mesa para a ponta da mao, de onde ela estiver: quem a leva e o mesmo movimento que arruma a mao.
func _to_hand(c: Card) -> void:
	c.pick_up()
	c.conceal(false)
	c.reparent(holder)
	c.front = HAND_FRONT
	c.param("rim", 0.3)
	c.forget()
	hand.append(c)
	# Ja na frente das outras, no mesmo lugar e do mesmo tamanho na tela.
	var near := _hand_xf(hand.size() - 1).origin.z / c.position.z
	c.position *= near
	c.scale *= near
	_coming_back.append(c)
	fx.sfx("card-return", 1.0, 0.0)


## Lanca a carta de onde ela esta ate o slot. "style" = versao de lancar e versao de chegar; "shot" = ela leva um tiro
## do Mosqueteiro no ar e chega quicando.
func to_field(c: Card, side: int, s: int, sideways: bool, style: Array, flick := Vector2.ZERO, shot := false) -> void:
	var goal := slot_xf(side, s, sideways, c.revealed)
	if sideways and extra[side][s] != null:  # mais um no mesmo slot: um pouco para o lado do dono, por cima
		extra[side][s].mates.append(c)
		goal.origin += Vector3(0, 0.03, 0.26 * Arena.toward(side)) * extra[side][s].mates.size()
	else:
		(extra if sideways else field)[side][s] = c
	c.reparent(self)
	if side == 0:
		c.tween_param("rim", 0.3, 1.0, 0.12)
	c.spot = Arena.slot_pos(side, s)
	_flying += 1
	_update_ready()
	if side == 0:
		_launched = c
	var way := func(enter: Transform3D) -> void: await CoverThrow.new().fly(self, c, c.global_transform, enter, s)
	await throws.play(c, goal, style[0], style[1], flick, way if shot else Callable())
	c.conceal(not c.revealed)
	_flying -= 1
	if _launched == c:
		_launched = null
	if side == 0 and phase == Phase.STRATEGY:
		enemy.react()
	_update_ready()


## Onde a carta fica deitada. O reforco vai atravessado, na ponta da principal que esta virada para o dono.
func slot_xf(side: int, s: int, sideways: bool, face_up := false) -> Transform3D:
	var pos := Arena.slot_pos(side, s)
	if sideways:
		pos += Vector3(0, 0.05, 0.42 * Arena.toward(side))
	return Transform3D(Basis(Card.lying(face_up, sideways)).scaled(Vector3.ONE * (0.82 if sideways else 1.0)), pos)


func _update_ready() -> void:
	var fight := _waiting()
	var buying := phase == Phase.DRAW and engine.state.phase == MatchState.Phase.DRAW
	b_ready.enabled = not numeral.busy and (_flying == 0 and _spell == null and (fight or buying) or phase == Phase.STRATEGY and _flying == 0 and engine.state.phase == MatchState.Phase.STRATEGY)
	if sure and (phase != Phase.STRATEGY or engine.state.phase != MatchState.Phase.STRATEGY or engine.state.players[0].ready):
		_ask(false)
	b_ready.text = Pause.SURE if sure else "Lutar" if fight else "Esperando" if (phase == Phase.STRATEGY or buying) and engine.state.players[0].ready else "Pronto"
	b_toss.visible = buying and not marked.is_empty() and not glossary.visible
	b_toss.enabled = _spell == null


## Pausado antes de um combate em que a sua carta iria sozinha.
func _waiting() -> bool:
	return phase == Phase.PICK and pace == Pace.WAIT and engine.automatic_slot(0) >= 0


## So nesta hora o ritmo decide alguma coisa, e so nela as palavras dele aparecem.
func _paced() -> bool:
	return phase == Phase.PICK and not _fighting and _spell == null and summon == null and dragging == null and holder.visible and not reading() and engine.automatic_slot(0) >= 0


func _on_pace(mode: int) -> void:
	pace = mode
	fx.sfx("ui-toggle", 1.05, -5.0)
	_save()


# --------------------------------------------------------------------- turno

func _strategy() -> void:
	phase = Phase.STRATEGY
	_round += 1
	_status("Estratégia")
	_update_ready()
	if not script_ranks.has("hold"):
		_opponent()


## A Besta decide uma jogada por vez, com um tempo para pensar, ate ficar pronta.
func _opponent() -> void:
	var mine := _round
	await fx.wait(1.2)
	while mine == _round and phase == Phase.STRATEGY and not engine.state.players[1].ready:
		enemy.stay("look")
		await fx.wait(randf_range(0.5, 1.1))
		while _spell != null or not _held.is_empty() or enemy.startled() or numeral.busy:  # o J pode levar embora justo a carta que ela ia jogar
			await get_tree().process_frame
		if mine != _round or phase != Phase.STRATEGY:
			return  # a Magia Numeral acabou com o turno
		var action: Dictionary = script_ranks["decide"].call() if script_ranks.has("decide") else ai.decide()
		_acting = true
		if action.get("type") == "numeral":
			_acting = false
			if await foe_numeral():
				return
			continue
		if action.get("type") == "play":
			await foe_throws(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "ace":
			await foe_copies(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "mago" and _foe_rank(int(action.card)) == CardData.JACK:
			await foe_casts(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "mago" and _foe_rank(int(action.card)) == CardData.QUEEN:
			await foe_redraws(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "anjo" and _foe_rank(int(action.card)) == CardData.KING:
			await foe_grants(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "anjo" and _foe_rank(int(action.card)) == CardData.QUEEN:
			await foe_sees(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "besta" and _foe_rank(int(action.card)) == CardData.QUEEN:
			await foe_trades(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "place_monster":
			await foe_places(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "monster":
			await foe_monster(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "mosqueteiro" and _foe_rank(int(action.card)) == CardData.JACK:
			await foe_covers(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") == "magic" and engine.state.players[1].character == "mosqueteiro" and _foe_rank(int(action.card)) == CardData.QUEEN:
			await foe_bursts(action)
			_acting = false
			await fx.wait(0.4)
			continue
		if action.get("type") != "ready":
			push_error("a tela ainda nao mostra esta jogada da Besta: %s" % action)
		foe_ready()
		return  # com os dois prontos, as regras ja desmarcaram o "Pronto" dela


func _foe_rank(id: int) -> int:
	return engine.state.players[1].find_in_hand(id).rank


func foe_ready() -> void:
	engine.apply({"type": "ready", "player": 1, "value": true})
	_update_ready()
	_acting = true
	await _slam_table()
	_acting = false
	_advance()


## Pronta, a Besta bate a testa na borda da mesa: a onda corre por ela, e as cartas dela saltam e ficam acesas
## ate o combate.
func _slam_table() -> void:
	await enemy.calm()
	enemy.room = Enemy.ANYWHERE
	var rest := [Vector2.ZERO, Vector2.ONE]
	var up := [Vector2(0, -75), Vector2(0.92, 1.14)]
	var down := [Vector2(0, 285), Vector2(1.55, 0.95)]
	var flat := [Vector2(0, 310), Vector2(1.85, 0.62)]
	var tw := create_tween()
	_face_move(tw, rest, up, 0.24, Tween.TRANS_SINE, Tween.EASE_OUT)
	_face_move(tw, up, down, 0.10, Tween.TRANS_QUAD, Tween.EASE_IN)
	tw.tween_callback(func():
		_face_pose(flat[0], flat[1])
		_table_hit())
	tw.tween_interval(0.14)
	_face_move(tw, flat, rest, 0.42, Tween.TRANS_BACK, Tween.EASE_OUT)
	await tw.finished
	_give_room(not _fighting)


func _table_hit() -> void:
	var at := Vector3(0, 0.05, -Arena.HALF.y + 0.1)
	enemy.flash()
	rig.shake(0.22, 0.30)
	fx.sfx("card-shatter", 0.6, -6.0)
	fx.sparks(60, Kit.hot(1, 0.3), {"from": at, "radius": 1.0, "aim": Vector3.UP, "spread": 0.8, "speed": 5.0, "gravity": 8.0, "life": 0.5, "size": Vector2(0.03, 0.09)})
	arena.wave(at, 0.30, 0.8)
	for c in foe_hand:
		c.global_position += rig.goal.basis.y * randf_range(0.15, 0.55)
	for s in 3:
		for c: Card in [field[1][s]] + pile(1, s):
			if c != null:
				c.hop(0.55, 0.40, 0.10 + 0.03 * s, 0.25, true)
				c.tween_param("glow", 0.0, 0.8, 0.30, 0.15)
	_foe_ready = true
	foe_tag.pop(0.5)


func _drop_ready() -> void:
	_foe_ready = false
	for s in 3:
		for c: Card in [field[1][s]] + pile(1, s):
			if c != null:
				c.tween_param("glow", 0.8, 0.0, 0.20)


## O rosto da Besta deslocado, em pixels, e esticado em torno do proprio centro.
func _face_pose(offset: Vector2, size: Vector2) -> void:
	var home := _stand_xf()
	var eye := rig.goal.basis
	var at := home * enemy.anchor()
	var px := Enemy._depth(rig.goal, at) * Rig.HALF / 540.0
	var b := home.basis.scaled_local(Vector3(size.x, size.y, 1.0))
	at += (eye.x * offset.x - eye.y * offset.y) * px
	stand.global_transform = Transform3D(b, at - b * enemy.anchor())


## De uma pose a outra: deslocamento e tamanho.
func _face_move(tw: Tween, a: Array, b: Array, time: float, trans: Tween.TransitionType, eased: Tween.EaseType) -> void:
	tw.tween_method(func(t: float): _face_pose(a[0].lerp(b[0], t), a[1].lerp(b[1], t)), 0.0, 1.0, time).set_trans(trans).set_ease(eased)


## A carta da mao dela com este numero nas regras; se ainda nao foi revelada, uma qualquer das ocultas.
func _foe_card(id: int, but: Card = null) -> Card:
	for c in foe_hand:
		if c.id == id:
			return c
	return foe_hand.filter(func(c: Card): return c.id < 0 and c != but).pick_random()


## O As dela carimba uma carta da propria mao, e as duas ficam a mostra no leque.
func foe_copies(action: Dictionary) -> void:
	await enemy.calm()
	var error := engine.apply(action)
	if error != "":
		push_error("jogada recusada (%s): %s" % [error, action])
		return
	var shown: Array = engine.events.back().cards
	var ref := _foe_card(int(action.target))
	var ace := _foe_card(int(action.card), ref)
	for pair: Array in [[ace, shown[0]], [ref, shown[1]]]:
		pair[0].id = int(pair[1].id)
		pair[0].become(pair[1].label)
	ace.hide_copy()
	await _stamp(ace, ref, -1, engine.events.back().value)


func foe_throws(action: Dictionary) -> void:
	await enemy.calm()
	var error := engine.apply(action)
	if error != "":
		push_error("jogada recusada (%s): %s" % [error, action])
		return
	var style: Array = gear[role(1)]
	var c := Card.new().setup(1, 0, 1)
	c.conceal(true)
	add_child(c)
	var given := _foe_card(int(action.card))
	foe_hand.erase(given)
	if given.revealed:
		c.become(given.label)
		c.revealed = true
		c.conceal(false)
	given.tween_param("reveal", 1.0, 0.0, 0.14).tween_callback(given.queue_free)
	_sync()
	if bool(action.horizontal) and _covered(1):
		c.global_transform = given.global_transform
		await to_field(c, 1, int(action.slot), true, style, Vector2.ZERO, true)
		return
	await enemy.wind_up(c, style[0])
	await to_field(c, 1, int(action.slot), bool(action.horizontal), style)


## Este reforco so entrou por causa de um Tiro de Cobertura.
func _covered(side: int) -> bool:
	return engine.state.players[side].horizontal_count() > 1 and get_children().any(func(n: Node) -> bool: return n is Ricochet and n.side == side)


## O toque no botao. Uma jogada dela que ja comecou termina antes, e pode ate levar uma das tres cartas.
func numeral_by_hand() -> void:
	numeral.press()
	_calm_down()
	while _acting or _flying > 0 or _spell != null or not _held.is_empty():
		await get_tree().process_frame
	if phase != Phase.STRATEGY or engine.check({"type": "numeral", "player": 0}) != "":
		numeral.give_up()
		return
	await _numeral(0)


## A do oponente. Falso se ela deixou de valer enquanto as suas cartas pousavam.
func foe_numeral() -> bool:
	phase = Phase.BUSY
	_calm_down()
	await fx.wait(0.2)
	await enemy.calm()
	while _flying > 0 or _spell != null or not _held.is_empty():
		await get_tree().process_frame
	if engine.check({"type": "numeral", "player": 1}) != "":
		phase = Phase.STRATEGY
		_update_ready()
		return false
	await _numeral(1)
	return true


## Ninguem fica com uma carta no dedo, um botao aberto ou uma escolha pela metade.
func _calm_down() -> void:
	if reading():
		_close_menus()
	_let_go()
	selected = null
	_close_choice()
	arena.clear_marks()
	_update_ready()


## Magia Numeral: as regras resolvem tudo de uma vez, a tela mostra, e o turno acaba sem Combate.
func _numeral(who: int) -> void:
	phase = Phase.BUSY
	var cards: Array[Card] = []
	for card in engine.numeral_cards(who):
		var c: Card = _foe_card(card.id) if who == 1 else hand.filter(func(c: Card) -> bool: return c.id == card.id)[0]
		if who == 1:
			_unmask(c, card)
		cards.append(c)
	if who == 0:
		_unmask_all()
	var since := engine.events.size()
	engine.apply({"type": "numeral", "player": who})
	await numeral.play(who, cards, engine.events[since].name, engine.events.slice(since))
	_drop_ready()
	_status("Fim")
	await _end_turn()


## A tela passa a saber que carta e esta. Mostrar ainda e com o efeito.
func _unmask(c: Card, card: CardData) -> void:
	c.id = card.id
	c.become(card.label())


## Os reforcos de um slot, do primeiro ao ultimo.
func pile(side: int, s: int) -> Array[Card]:
	var out: Array[Card] = []
	if extra[side][s] != null:
		out.append(extra[side][s])
		out.append_array(extra[side][s].mates)
	return out


## Tudo o que ela tem vai ser revelado: campo e mao.
func _unmask_all() -> void:
	var foe := engine.state.players[1]
	for s in 3:
		if field[1][s] != null:
			_unmask(field[1][s], foe.field[s].main)
		var over := pile(1, s)
		for i in over.size():
			_unmask(over[i], foe.field[s].horizontals[i])
	var known := foe_hand.map(func(c: Card) -> int: return c.id)
	var rest := foe.hand.filter(func(card: CardData) -> bool: return not known.has(card.id))
	for c in foe_hand:
		if c.id < 0:
			_unmask(c, rest.pop_front())


## Da para voltar atras enquanto a Besta nao terminou.
func _on_ready() -> void:
	if _waiting() and b_ready.enabled:
		picked = engine.automatic_slot(0)
		return
	if phase == Phase.DRAW and b_ready.enabled:
		unmark()
		engine.apply({"type": "ready", "player": 0, "value": not engine.state.players[0].ready})
		fx.sfx("ui-ready" if engine.state.players[0].ready else "ui-tap", 1.0, -3.0)
		_update_ready()
		_leave_draw()
		return
	if phase != Phase.STRATEGY or not b_ready.enabled or engine.state.phase != MatchState.Phase.STRATEGY:
		return
	selected = null
	_close_choice()
	arena.clear_marks()
	if asks and not sure and not engine.state.players[0].ready:
		var left := spells.facts.unused()
		if not left.is_empty():
			_ask(true)
			_say(Lang.say("Ainda dá para usar: %s") % Lang.say(left[0]) if left.size() == 1 else Lang.say("Ainda dá para usar %d magias") % left.size(), 0, 2.4)
			return
	engine.apply({"type": "ready", "player": 0, "value": not engine.state.players[0].ready})
	fx.sfx("ui-ready" if engine.state.players[0].ready else "ui-tap", 1.0, -3.0)
	_update_ready()
	_advance()


## O Pronto vira pergunta: tocar de novo confirma, tocar em outro lugar desiste. Avisa, nao bloqueia.
func _ask(on: bool) -> void:
	sure = on
	b_ready.color = Kit.hot(0, 0.65) if on else Kit.ACCENT[0]
	if on:
		fx.sfx("ui-tap", 1.0, -3.0)
	elif phase == Phase.STRATEGY:
		toast.visible = false
	_update_ready()


## Com os dois prontos, as regras ja sairam da Estrategia, e a tela vai atras.
func _advance() -> void:
	if phase != Phase.STRATEGY or (engine.state.phase == MatchState.Phase.STRATEGY and engine.state.turn == turn):
		return
	if reading():
		_close_menus()
	_let_go()
	selected = null
	_close_choice()
	arena.clear_marks()
	phase = Phase.BUSY
	_update_ready()
	while _flying > 0:
		await get_tree().process_frame
	while not _foe_ready:  # voce ficou pronto enquanto ela ainda erguia a cabeca
		await get_tree().process_frame
	await fx.wait(0.45)
	_drop_ready()
	_combat()


func _fighting_on() -> bool:
	return engine.state.phase == MatchState.Phase.COMBAT and engine.state.turn == turn and engine.state.winner == -1


func _combat() -> void:
	points = [0, 0]
	_sync()
	if _fighting_on():  # com os dois campos vazios nao ha combate
		_status("Combate")
		fx.sfx("phase-change", 1.0, -3.0)
		await _say("Combate", -1, 0.7)
	var round_i := 0
	while _fighting_on():
		# Quem escolhe primeiro alterna a cada turno.
		var first := engine.state.first_player
		for p in [first, 1 - first]:
			var s := await _player_pick() if p == 0 else await _opp_pick(round_i)
			if p == 1 and p == first and field[1][s] != null:
				field[1][s].hop(0.5, 0.35)
				await fx.wait(0.35)
			var error := engine.apply({"type": "select", "player": p, "slot": s})
			if error != "":
				push_error("escolha recusada: %s" % error)
				return
		round_i += 1
		var fight: Dictionary = engine.events.filter(func(e): return e.type == "combat_resolved").back()
		await _show_fight(fight)
	_status("Fim")
	await _end_turn()


func _show_fight(fight: Dictionary) -> void:
	var slots := [-1, -1]
	for side in 2:
		var s: int = fight.slots[side]
		if field[side][s] != null:
			slots[side] = s
	var foe := ([field[1][fight.slots[1]]] + pile(1, fight.slots[1])).filter(func(c): return c != null)
	for i in foe.size():
		foe[i].become(fight.cards[1][i].label)
	await _clash(slots[0], slots[1], fight.values)
	if points.has(MatchEngine.WINS_PER_DISPUTE):
		_status("Fim")
		await _lose_life(1 - points.find(MatchEngine.WINS_PER_DISPUTE))


func _opp_pick(round_i: int) -> int:
	if script_ranks.has("picks"):
		return script_ranks["picks"][round_i]
	while true:
		var action: Dictionary = script_ranks["decide"].call() if script_ranks.has("decide") else ai.decide()
		if action.get("type") == "monster":
			await foe_monster(action)
			await fx.wait(0.3)
			continue
		if action.get("type") != "magic":
			return int(action.get("slot", 0))
		if action.has("target"):
			await foe_snipes(action)
		elif action.has("target_slot"):
			await foe_robs(action)
		else:
			await foe_breaks(action)
		await fx.wait(0.3)
	return 0


## Com 2 cartas ou mais voce escolhe, e pode ser um slot vazio, que vale 1. Com menos, depende do Pace, que pode mudar
## enquanto o jogo espera. E a hora de usar o K.
func _player_pick() -> int:
	picked = -1
	phase = Phase.PICK
	var shown := ""
	while picked < 0:
		var only := engine.automatic_slot(0)
		if only >= 0 and pace == Pace.SKIP and _spell == null and _held.is_empty() and not reading():  # com uma tela aberta a luta espera
			await fx.wait(0.35)
			if pace == Pace.SKIP and _held.is_empty() and not reading():
				picked = only
			continue
		var now := "" if _spell != null or summon != null or _waiting() or only >= 0 and pace == Pace.SKIP else "marcas"
		if now != shown:
			shown = now
			for i in 3:
				arena.mark(0, i, 0.0 if now == "" else 1.0 if field[0][i] != null else 0.6)
			_lit_for = []  # o slot vazio que o Coringa espera se acende de novo
		_update_ready()
		await get_tree().process_frame
	phase = Phase.BUSY
	_let_go()
	selected = null
	_light()
	_update_ready()
	arena.clear_marks()
	return picked


func _clash(mine: int, opp: int, totals: Array) -> void:
	var slots := [mine, opp]
	var cards := [null, null]
	var extras := [null, null]
	var mates := [[], []]
	toast.visible = false
	for side in 2:
		var s: int = slots[side]
		if s < 0:
			continue
		cards[side] = field[side][s]
		extras[side] = extra[side][s]
		mates[side] = pile(side, s).slice(1)
		field[side][s] = null
		extra[side][s] = null
		for c: Card in [cards[side], extras[side]] + mates[side]:
			if c != null:
				c.pick_up()
	_stage(true)
	var decisive: bool = totals[0] != totals[1] and points[0 if totals[0] > totals[1] else 1] == 1
	var win := await combat.clash(cards, extras, totals, decisive)
	if win >= 0:
		points[win] += 1
		_sync()
		panels[win].pop(1.12)
	_stage(false)
	# Quem perdeu sai primeiro, e o reforco antes da principal: a vencedora fica no topo do monte.
	var top := maxi(win, 0)
	var leaving: Array = (mates[1 - top] + [extras[1 - top], cards[1 - top]] + mates[top] + [extras[top], cards[top]]).filter(func(c): return c != null)
	for i in leaving.size():
		leaving[i].mates.clear()
		_bury(leaving[i], i, 0.30 if decisive else 0.0)
	if decisive:
		return  # a vida sai agora, sem esperar as cartas
	await fx.wait(0.12)  # o numero grande acaba de sair
	_say("Empate" if win < 0 else Lang.say("%s vence: %d a %d") % [Lang.say(Kit.NAMES[win]).capitalize(), totals[win], totals[1 - win]], win, 0.9)
	await fx.wait(0.43 + 0.07 * leaving.size())


## No golpe a camera se aproxima, a Besta se apaga, a mao e o seu painel descem e os botoes saem, para nada tapar a mesa.
func _stage(on: bool) -> void:
	_fighting = on
	enemy.appear(not on)
	pacer.show_when(false, true)
	foe_open = 0.0
	for c in foe_hand:
		c.tween_param("reveal", 1.0 if on else 0.0, 0.0 if on else 1.0, 0.16 if on else 0.30)
	if on:
		_give_room(false)
		rig.move(_fight_xf(), 0.36)
	else:
		rig.move(_view_xf(), 0.40, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
		_give_room(true)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_stage_move = tw
	for b: Plate in [b_glossary, b_ready]:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
		tw.tween_property(b, "modulate:a", 0.0 if on else 1.0, 0.14)
	tw.tween_property(holder, "position:y", (PANEL_FIGHT - PANEL) * Rig.HALF * HAND_DEPTH / 540.0 if on else 0.0, 0.25)
	tw.tween_property(panels[0], "position:y", vs.y - (PANEL_FIGHT if on else PANEL), 0.25)


## Voa para o descarte girando para um lado qualquer. "order" separa as que saem juntas: cada uma parte
## um pouco depois, sobe mais e passa por cima da anterior.
func _bury(c: Card, order: int, delay := 0.0) -> void:
	var height := _stack(grave.size())
	grave.append(c)
	c.spot = Arena.GRAVE
	if delay > 0.0:
		await fx.wait(delay)  # ela ainda esta caindo do golpe
	c.clean(0.40)
	c.param("rim", 1.0)
	c.front = Card.FLYING + 0.5 * order
	var p0 := c.global_position
	var q0 := c.global_transform.basis.get_rotation_quaternion()
	var s0 := c.global_transform.basis.get_scale().x
	var p1 := Arena.GRAVE + Vector3.UP * height
	var q1 := Quaternion(Vector3.UP, randf_range(-0.22, 0.22)) * Card.lying(true)
	var way := 1.0 if randf() < 0.5 else -1.0
	var tw := create_tween()
	tw.tween_interval(0.10 + 0.07 * order)
	tw.tween_method(func(t: float):
		var e := t * t * (3.0 - 2.0 * t)
		c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, TAU * way * (1.0 - e)) * q0.slerp(q1, e)).scaled(Vector3.ONE * lerpf(s0, 0.76, e)), p0.lerp(p1, e) + Vector3.UP * sin(PI * t) * (0.6 + 0.4 * order) * Arena.AIR), 0.0, 1.0, 0.40)
	await tw.finished
	c.lie_down(height)


## O monte fica com as 12 ultimas e desce para a mesa.
func _trim_grave() -> void:
	while grave.size() > 12:
		grave.pop_front().queue_free()


func _lose_life(side: int) -> void:
	if side == 1 or enemy.blow(side)[1] > 0.0:
		_face(true)
		await fx.wait(0.14)  # o rosto dela volta antes de apanhar ou de bater
	_real_loss = true
	var last: bool = lives[side] == 1
	await _windup(side, loss)
	if last and _ends and engine.state.winner >= 0:  # a mesa ja se ergue enquanto o golpe acaba de se desfazer
		wound.play(loss, side, last, _strike(side))
		await wound.hit
		var after := END_AFTER + (0.25 if loss == 1 and side == 1 else 0.0)  # no Estilhaco o rosto dele so volta depois que os cacos caem
		var fade := wound.create_tween()  # o golpe some antes da palavra, com os sons que faltavam
		fade.tween_property(wound, "modulate:a", 0.0, 0.35).set_delay(after + 0.12)
		fade.tween_callback(func() -> void:
			wound.stop()
			wound.modulate.a = 1.0)
		await fx.wait(after)
		_face(true)
		return
	await wound.play(loss, side, last, _strike(side))
	if side == 1 and loss == 1 and not last:
		enemy.mended()
	_face(true)
	if not (last and await enemy.finale(side)):
		await fx.wait(1.5 if last else 0.25)


## O golpe equipado por quem tira a vida deste lado.
func _strike(side: int) -> String:
	var who := role(1 - side)
	return Strikes.OWN[who][gear[who][2]]


## Quem tem um gesto de bater comeca antes, para o golpe cair em voce no instante certo dele.
func _windup(side: int, version: int) -> void:
	var blow: Array = enemy.blow(side)
	var early: float = blow[1] - Strikes.delay(version, _strike(side))
	if side == 0 and early > 0.0:
		var mine := _samples
		while enemy.throwing():  # a amostra do menu Opcoes espera a carta sair da mao dele
			await get_tree().process_frame
			if mine != _samples:
				return
		enemy.act(blow[0])
		await fx.wait(early)


## O instante do golpe: a vida sai do painel junto com ele.
func _on_wound(side: int, last: bool) -> void:
	var blow: Array = enemy.blow(side)
	if not enemy.throwing() and (side == 1 or blow[1] == 0.0):  # o outro ja esta no meio do dele
		enemy.act(blow[0], blow[1])
	if side == 1:
		enemy.flash()
		if wound.kind == 1:
			enemy.appear(false, 0.01)  # quem aparece agora sao os cacos
	else:
		for c in hand:
			c.position += Vector3(randf_range(-0.16, 0.16), randf_range(-0.22, -0.05), 0)
			c.rotate_z(randf_range(-0.35, 0.35))
	rig.shake(0.30 if last else 0.22, 0.45)
	fx.sfx("life-hit", 0.94 if last else 1.02, -1.0)
	if foe == 1:  # e o rugido dela
		fx.sfx("besta-k", 0.8 if side == 1 else 1.1, -3.0)
	panels[side].pop(1.25)
	if not _real_loss:
		return
	fx.invert(Kit.hot(1 - side, 0.15), 0.05)
	lives[side] -= 1
	_sync()
	if last:
		if not _ends:  # a tela de fim ja diz, e toca o som quando a mesa trava
			fx.sfx("victory" if side == 1 else "defeat", 1.0, -2.0)
			_say(Lang.say("%s vence o duelo!") % Lang.say(Kit.NAMES[1 - side]).capitalize(), 1 - side, 2.2)
	else:
		_say(Lang.say("%s perde 1 vida") % Lang.say(Kit.NAMES[side]).capitalize(), 1 - side, 1.1)


## O rosto da Besta, que durante um golpe continua apagado. Os cacos ja o entregam inteiro.
func _face(on: bool) -> void:
	enemy.appear(on and not _fighting, 0.01 if wound.kind == 1 else 0.12)


## Na ultima vida ninguem espera a mesa ser limpa: as cartas se apagam onde estao, mesmo as que ainda voam.
func _drop_table() -> void:
	var gone: Array = hand + foe_hand + monsters + grave
	for side in 2:
		for s in 3:
			gone.append_array([field[side][s]] + pile(side, s))
			if field[side][s] != null:
				field[side][s].mates.clear()
			field[side][s] = null
			if extra[side][s] != null:
				extra[side][s].mates.clear()
			extra[side][s] = null
	gone = gone.filter(func(c: Card) -> bool: return c != null)
	for one: Variant in uses.keys():
		if is_instance_valid(one) and one in monsters:
			_count(one).leave(0.0)
	for c: Card in gone:
		c.tween_param("reveal", 1.0, 0.0, 0.14).tween_callback(c.hide)
	points = [0, 0]
	hand.clear()
	foe_hand.clear()
	grave.clear()
	await fx.wait(1.2)
	for c: Variant in gone:
		if is_instance_valid(c):
			c.queue_free()


func _end_turn() -> void:
	if engine.state.winner >= 0 and _ends:
		_drop_table()
	else:
		await clear_table()
	if engine.state.winner >= 0:
		playing = false
		_face(true)
		for c: Card in hand + foe_hand + monsters + grave:
			if c != null:
				c.tween_param("reveal", 1.0, 0.0, 0.14).tween_callback(c.queue_free)
		hand.clear()
		foe_hand.clear()
		grave.clear()  # antes da tela de efeitos, que demonstra o descarte neste mesmo monte
		for n in get_children():
			if n is Crest:
				n.leave()  # as regras param na ultima vida, com a protecao ainda valendo
		monsters.fill(null)
		uses.clear()
		if _ends:
			await _finish()
		else:
			await _dress()
			_new_match()
		playing = true
	turn = engine.state.turn
	_draw_phase(0.4)


## A tela de fim: a Revanche comeca direto, contra o mesmo oponente e com os mesmos efeitos; a escolha de personagem
## abre com a ultima escolha, e o titulo recomeca do inicio.
func _finish() -> void:
	var ending := Ending.new()
	var next: int = await ending.open(self, engine.state.winner, Ending.summary(engine))
	if next == Ending.REMATCH:
		_new_match()
		_status("Compra")
		_sync()
		await ending.close()
		return
	await ending.close()
	if next == Ending.TITLE:
		var title := Title.new().setup(self)
		add_child(title)
		await title.play()
		title.queue_free()
	else:  # a mesa volta do escuro, ja deitada
		arena.visible = true
		arena._mat.set_shader_parameter("focus", 0.0)
		arena.dim(1.0, 0.45)
	await _dress()
	_new_match()
	_status("Compra")
	_sync()


## As que sobraram ocultas no campo dela vao abertas para o Cemiterio: as regras dizem agora quais eram.
func _name_leftovers() -> void:
	if engine.state.winner >= 0:  # na ultima vida as regras param sem limpar os campos: elas ainda estao la
		for s in 3:
			var slot: FieldSlot = engine.state.players[1].field[s]
			var over := pile(1, s)
			if field[1][s] != null:
				_unmask(field[1][s], slot.main)
			for i in over.size():
				_unmask(over[i], slot.horizontals[i])
		return
	var blank: Array[Card] = []
	var known := []
	for side in 2:
		if monsters[side] != null:
			known.append(monsters[side].id)  # o Coringa gasto sai na mesma lista
		for s in 3:
			for c: Card in [field[side][s]] + pile(side, s):
				if c != null:
					known.append_array([c.id, c.label])
					if side == 1 and c.id < 0 and c.label == "":
						blank.append(c)
	var gone := engine.events.filter(func(e: Dictionary) -> bool: return e.type == "field_cleared")
	if blank.is_empty() or gone.is_empty():
		return
	var rest: Array = gone[-1].cards.filter(func(shown: Dictionary) -> bool: return not int(shown.id) in known and not shown.label in known)
	for i in mini(blank.size(), rest.size()):
		blank[i].id = int(rest[i].id)
		blank[i].become(rest[i].label)


## O que sobrou nos campos vai para o Cemiterio.
func clear_table() -> void:
	_name_leftovers()
	var order := 0
	for side in 2:
		for s in 3:
			for row in [field, extra]:
				if row[side][s] != null:
					for c: Card in [row[side][s]] + row[side][s].mates:
						c.pick_up()
						_bury(c, order)
						order += 1
					row[side][s].mates.clear()
					row[side][s] = null
	for side in 2:  # o Coringa que gastou os 3 usos sai agora
		if monsters[side] != null and engine.state.players[side].monster == null:
			monsters[side].pick_up()
			_count(monsters[side]).leave(0.18 + 0.07 * order)
			uses.erase(monsters[side])
			_bury(monsters[side], order)
			monsters[side] = null
			order += 1
	points = [0, 0]
	_sync()
	await fx.wait(0.55 + 0.07 * order)
	_trim_grave()
