extends Node
## Arnês sem imagem: monta a mesa, aplica uma magia do Anjo pelas regras e confere o resultado.

const PASTA := "res://scripts/debug/magias/"

var demo: Demo
var game: Node3D
var qual := ""
var de := 1
var alvo := "mao"
var presa := "magia"
var A := 1
var O := 0
var _falhou := false
var _spell: Card
var _prey: Card
var _alvo: CardData
var _ace_id := -1
var _foe_antes: Array[Card] = []
var _tres: Array[Card] = []
var _antes: Array = []
var _mao_antes: Array = [0, 0]
var _devolvidas := 0
var _carta_monstro: Card
var _origem_carta: Card
var origem := "outro"
var slot := 1
var fonte := 0
var oculta := false
var vale := 9


func setup(d: Demo) -> Node:
	demo = d
	game = d.game
	qual = str(d.args.get("qual", "j"))
	de = int(d.args.get("de", "1"))
	alvo = str(d.args.get("alvo", "mao"))
	presa = str(d.args.get("presa", "magia"))
	A = de
	O = 1 - de
	origem = str(d.args.get("origem", "outro"))
	slot = int(d.args.get("slot", "1"))
	fonte = int(d.args.get("vem", "0"))
	oculta = d.args.has("oculta")
	vale = int(d.args.get("vale", "9"))
	return self


func run() -> void:
	if not is_inside_tree():
		demo.add_child(self)
	game.phase = game.Phase.BUSY
	game.engine.config.numerals_only = false
	if qual == "ilusao":
		game.engine.state.players[A].character = "mago"
		game.engine.state.players[O].character = "besta"
	else:
		game.engine.state.players[0].character = "anjo" if de == 0 else "mago"
		game.engine.state.players[1].character = "besta" if de == 0 else "anjo"
	if not _mesa():
		get_tree().quit(1)
		return
	await demo.wait(0.6)
	demo.mark("magia")
	var ok := false
	match qual:
		"j": ok = await _faz_j()
		"q": ok = await _faz_q()
		"k": ok = await _faz_k()
		"monstro": ok = await _faz_monstro()
		"ilusao": ok = await _faz_ilusao()
		"numeral": ok = await _faz_numeral()
	if not ok:
		get_tree().quit(1)
		return
	demo.mark("fim")
	await demo.wait(0.5)
	_conferir()
	get_tree().quit()


# --------------------------------------------------------------------- mesa

func _mesa() -> bool:
	match qual:
		"j":
			_set_hand(A, [10, 3, 6, 1, 8, 4])
			_set_hand(O, [5, 2, 7, 11, 8, 1])
			if not _garante_as():
				return false
		"q":
			_set_hand(A, [11, 3, 6, 1, 8, 4, 2])
			_set_hand(O, [5, 2, 12, 9, 7, 1] if presa == "magia" else [5, 2, 9, 3, 7, 1])
			if alvo == "campo":
				_seat(9, O, 0, false)
				_seat(4, O, 1, false)
			else:
				_seat(6, O, 0, false)
			_seat(7, A, 1, false)
		"k":
			_set_hand(A, [12, 3, 6, 1, 8])
			_set_hand(O, [5, 2, 7, 9, 1])
			_seat(6, A, 0, false)
			_seat(8, A, 1, false)
			_seat(4, A, 2, false)
			_seat(2, A, 0, false, true)
			_seat(7, O, 1, false)
		"monstro":
			_set_hand(A, [3, 6, 1, 8])
			_set_hand(O, [5, 2, 7, 9, 1])
			_seat(6, A, 0, false)
			_seat(8, A, 1, false)
			_seat(4, A, 2, false)
			_seat(7, O, 1, false)
			_repor_coringas()
			var joker := _tomar_joker()
			if joker == null:
				return false
			if demo.args.has("entra"):  # ele comeca na mao e e lancado na Zona Monstro
				game.engine.state.players[A].hand.append(joker)
				if A == 0:
					game._fill([joker])
				else:
					_foe_visual(game.engine.state.players[1].hand.size())
				game._sync()
				return true
			_poe_coringa(joker)
		"ilusao":
			if origem == "sua" and fonte == slot:
				push_error("a Ilusão Arcana nao copia a propria carta")
				_falhou = true
				return false
			_set_hand(A, [3, 6, 1, 8])
			_set_hand(O, [5, 2, 7, 9, 1])
			var dono := A if origem == "sua" else O
			_seat(vale - 1, dono, fonte, true)
			_seat(3, A, slot, not oculta)
			var outros := [2, 3, 5, 6, 7, 8, 9, 10].filter(func(v: int) -> bool: return v != vale)
			var pos := 0
			for lado in 2:
				for s in 3:
					if (lado == dono and s == fonte) or (lado == A and s == slot):
						continue
					_seat(int(outros[pos]) - 1, lado, s, false)
					pos += 1
			if demo.args.has("reforco"):
				_seat(1, A, slot, false, true)
			_repor_coringas()
			var coringa := _tomar_joker()
			if coringa == null:
				return false
			_poe_coringa(coringa)
		"numeral":
			var maos := {A: [2, 6, 2, 9, 2, 8], O: [5, 7, 1]}
			for lado in 2:  # a sua antes: ela devolve ao baralho os 3 que tinha
				_set_hand(lado, maos[lado])
			_seat(9, O, 0, false)
			_seat(1, O, 0, false, true)
			_seat(5, O, 1, true)
			_seat(4, O, 2, false)
		_:
			push_error("magia desconhecida: " + qual)
			return false
	if _falhou:
		return false
	game._sync()
	return true


func _set_hand(side: int, ranks: Array) -> void:
	if side == 0:
		Demo.refill(game, ranks)
	else:
		Demo.rig(game.engine, 1, ranks)
	_foe_visual(game.engine.state.players[1].hand.size())


func _foe_visual(n: int) -> void:
	while game.foe_hand.size() > n:
		game.foe_hand.pop_back().free()
	if game.foe_hand.size() < n:
		game._foe_draws(n - game.foe_hand.size())


func _seat(rank: int, side: int, slot: int, aberta: bool, horizontal := false) -> Card:
	for c in game.engine.state.deck:
		if Card.face_of(c.rank, c.suit)[0] == rank:
			return demo._seat(rank, side, slot, aberta, horizontal)
	push_error("nao ha carta %d no baralho" % rank)
	_falhou = true
	return null


func _garante_as() -> bool:
	for c in game.engine.state.deck:
		if c.rank == CardData.ACE:
			return true
	push_error("nao ha As no baralho")
	return false


## A partida ainda se joga sem Coringas (monster_cards): o ensaio poe os que o baralho teria.
func _repor_coringas() -> void:
	var state: MatchState = game.engine.state
	for c: CardData in state.all_cards():
		if c.rank == CardData.JOKER:
			return
	game.engine.config.monster_cards = true
	var quantos: int = 4 if game.engine.config.deck == "thematic" else 2
	var novo := 0
	for c: CardData in state.all_cards():
		novo = maxi(novo, c.id + 1)
	for i in quantos:
		state.deck.append(CardData.new(novo + i, CardData.JOKER))


func _tomar_joker() -> CardData:
	for c in game.engine.state.deck:
		if c.rank == CardData.JOKER:
			game.engine.state.deck.erase(c)
			return c
	push_error("nao ha Coringa no baralho")
	return null


## Poe o Coringa na Zona Monstro do lado que usa o Monstro, virado para cima.
func _poe_coringa(joker: CardData) -> void:
	game.engine.state.players[A].monster = joker
	_carta_monstro = Card.new().setup(54, 0, A)
	game.add_child(_carta_monstro)
	_carta_monstro.spot = Arena.monster_pos(A)
	_carta_monstro.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.MONSTER_SIZE), _carta_monstro.spot)
	_carta_monstro.lie_down(_carta_monstro.global_position.y)
	game.monsters[A] = _carta_monstro


# --------------------------------------------------------------------- jogadas

func _magia_na_mao(p: int, rank: int) -> CardData:
	for c in game.engine.state.players[p].hand:
		if c.rank == rank:
			return c
	push_error("o Anjo nao tem a magia %d na mao" % rank)
	return null


func _carta_da_magia(p: int, id: int, cast_ev: Dictionary) -> Card:
	if p == 0:
		for c: Card in game.hand:
			if c.id == id:
				return c
		push_error("a magia nao esta na sua mao visual")
		return null
	var c: Card = game._foe_card(id)
	if c == null:
		push_error("a magia nao esta na mao visual do oponente")
		return null
	c.become(str(cast_ev.cards[0].label))
	return c


func _evento(eventos: Array, tipo: String) -> Dictionary:
	for e: Dictionary in eventos:
		if e.get("type", "") == tipo:
			return e
	return {}


func _faz_j() -> bool:
	var state: MatchState = game.engine.state
	var magia := _magia_na_mao(A, CardData.JACK)
	if magia == null:
		return false
	if A == 1:
		_foe_antes.assign(game.foe_hand)
	var acao := {"type": "magic", "player": A, "card": magia.id}
	var since: int = game.engine.events.size()
	var fase := state.phase
	state.phase = MatchState.Phase.DRAW
	var erro: String = game.engine.apply(acao)
	state.phase = fase
	if erro != "":
		push_error("jogada recusada (%s): %s" % [erro, acao])
		return false
	var novos: Array = game.engine.events.slice(since)
	var cast_ev := _evento(novos, "magic_cast")
	var ace_ev := _evento(novos, "ace_fetched")
	if cast_ev.is_empty() or ace_ev.is_empty():
		push_error("o J do Anjo nao trouxe os eventos esperados")
		return false
	_ace_id = int(ace_ev.cards[0].id)
	var ace: CardData = state.players[A].find_in_hand(_ace_id)
	if ace == null:
		push_error("o As do J nao entrou na mao do Anjo")
		return false
	_spell = _carta_da_magia(A, magia.id, cast_ev)
	if _spell == null:
		return false
	var anuncio = load(PASTA + "anuncio.gd").new()
	await anuncio.diz(game, _spell, str(cast_ev.name), null)
	demo.mark("efeito")
	var portais := Portals.new()
	await _toca(portais, portais.play.bind(game, _spell, ace))
	return true


func _faz_q() -> bool:
	var state: MatchState = game.engine.state
	var magia := _magia_na_mao(A, CardData.QUEEN)
	if magia == null:
		return false
	var acao := {"type": "magic", "player": A, "card": magia.id}
	if alvo == "campo":
		acao["slot"] = 0
		_alvo = state.players[O].field[0].main
		_prey = game.field[O][0]
	else:
		var mao := _visual_hand(O)
		if state.players[O].hand.size() < 3 or mao.size() < 3:
			push_error("a mao do oponente nao tem a carta do indice 2")
			return false
		_alvo = state.players[O].hand[2]
		acao["target"] = _alvo.id
		_prey = mao[2]
	if _alvo == null or _prey == null:
		push_error("o alvo do Q nao esta na mesa")
		return false
	var since: int = game.engine.events.size()
	var erro: String = game.engine.apply(acao)
	if erro != "":
		push_error("jogada recusada (%s): %s" % [erro, acao])
		return false
	var novos: Array = game.engine.events.slice(since)
	var cast_ev := _evento(novos, "magic_cast")
	var rev_ev := _evento(novos, "cards_revealed")
	if cast_ev.is_empty() or rev_ev.is_empty():
		push_error("o Q do Anjo nao trouxe os eventos esperados")
		return false
	_spell = _carta_da_magia(A, magia.id, cast_ev)
	if _spell == null:
		return false
	_prey.id = _alvo.id
	_prey.become(str(rev_ev.cards[0].label))
	var trancada := bool(rev_ev.get("locked", false))
	var anuncio = load(PASTA + "anuncio.gd").new()
	await anuncio.diz(game, _spell, str(cast_ev.name), _prey)
	demo.mark("efeito")
	var facho := Beam.new()
	await _toca(facho, facho.play.bind(game, _spell, _prey, trancada))
	return true


func _faz_k() -> bool:
	var magia := _magia_na_mao(A, CardData.KING)
	if magia == null:
		return false
	_antes = _campo_ids(A)
	var acao := {"type": "magic", "player": A, "card": magia.id}
	var since: int = game.engine.events.size()
	var erro: String = game.engine.apply(acao)
	if erro != "":
		push_error("jogada recusada (%s): %s" % [erro, acao])
		return false
	var novos: Array = game.engine.events.slice(since)
	var cast_ev := _evento(novos, "magic_cast")
	if cast_ev.is_empty():
		push_error("o K do Anjo nao anunciou")
		return false
	_spell = _carta_da_magia(A, magia.id, cast_ev)
	if _spell == null:
		return false
	var anuncio = load(PASTA + "anuncio.gd").new()
	await anuncio.diz(game, _spell, str(cast_ev.name), null)
	demo.mark("efeito")
	var vaga := Winged.new()
	await _toca(vaga, vaga.play.bind(game, _spell))
	return true


## O Coringa vai da mao para a Zona Monstro com o lancamento equipado, como as outras cartas, e fica virado para cima.
func _entra_coringa() -> bool:
	var joker := _magia_na_mao(A, CardData.JOKER)
	var acao := {"type": "place_monster", "player": A, "card": joker.id}
	var erro: String = game.engine.apply(acao)
	if erro != "":
		push_error("jogada recusada (%s): %s" % [erro, acao])
		return false
	var estilo: Array = game.gear[game.role(A)].duplicate()
	if demo.args.has("lanca"):
		estilo[0] = int(demo.args["lanca"])
		estilo[1] = int(demo.args.get("pousa", estilo[1]))
	var c: Card
	if A == 0:
		c = game.hand.filter(func(v: Card) -> bool: return v.id == joker.id)[0]
		game.hand.erase(c)
		c.reparent(game)
		c.tween_param("rim", 0.3, 1.0, 0.12)
	else:
		var dada: Card = game._foe_card(joker.id)
		game.foe_hand.erase(dada)
		dada.tween_param("reveal", 1.0, 0.0, 0.14).tween_callback(dada.queue_free)
		c = Card.new().setup(54, 0, 1)
		game.add_child(c)
	game._sync()
	if A == 1:
		await game.enemy.wind_up(c, estilo[0])
	if A == 0:
		game._launched = c  # o painel se abre para ela passar
	c.revealed = true
	c.spot = Arena.monster_pos(A)
	await game.throws.play(c, Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.MONSTER_SIZE), c.spot), estilo[0], estilo[1])
	game._launched = null
	_carta_monstro = c
	return true


func _faz_monstro() -> bool:
	if demo.args.has("entra"):
		if not await _entra_coringa():
			return false
		await demo.wait(0.7)
	_antes = _campo_ids(A)
	var acao := {"type": "monster", "player": A, "slot": 1}
	var since: int = game.engine.events.size()
	var erro: String = game.engine.apply(acao)
	if erro != "":
		push_error("jogada recusada (%s): %s" % [erro, acao])
		return false
	var novos: Array = game.engine.events.slice(since)
	if _evento(novos, "slot_protected").is_empty():
		push_error("o Monstro do Anjo nao protegeu o slot")
		return false
	var anuncio = load(PASTA + "anuncio.gd").new()
	var alvos: Array[Card] = [game.field[A][1]]
	await anuncio.monstro(game, _carta_monstro, "Proteção Divina", alvos)
	await anuncio.volta(game, _carta_monstro, alvos[0])
	demo.mark("efeito")
	var brasao := Crest.new()
	await _toca(brasao, brasao.play.bind(game, A, 1, _carta_monstro))
	game._raised.erase(alvos[0])
	return true


## A Ilusão Arcana no jogo: a partida anuncia, toca o efeito equipado (efeito=0 Marionete, 1 Espelho) e a carta é virada, se pedido.
func _faz_ilusao() -> bool:
	var dono := A if origem == "sua" else O
	_prey = game.field[A][slot]
	_origem_carta = game.field[dono][fonte]
	if _prey == null or _origem_carta == null:
		push_error("as cartas da Ilusão Arcana nao estao na mesa")
		return false
	_antes = _campo_ids(A)
	game.gear[game.role(A)][3] = int(demo.args.get("efeito", "0"))
	var acao := {"type": "monster", "player": A, "slot": slot, "source_player": dono, "source_slot": fonte}
	_marca_efeito()
	if A == 1 and demo.args.has("ia"):  # pelo mesmo caminho das jogadas dela
		var uma := [acao]
		game.script_ranks["decide"] = func() -> Dictionary: return uma.pop_back() if not uma.is_empty() else {"type": "ready"}
		game.script_ranks.erase("hold")
		game.phase = game.Phase.STRATEGY
		game._opponent()
		while game._spell == null:
			await get_tree().process_frame
		while game._spell != null or game._flying > 0:
			await get_tree().process_frame
	elif A == 1:
		await game.foe_mimics(acao)
	else:
		await game._mimic(acao, _carta_monstro)
	if not game._held.is_empty() or game._spell != null or game._flying != 0:
		push_error("sobrou carta presa ou magia ativa")
	if demo.args.has("vira") and oculta:
		await demo.wait(0.6)
		_prey.revealed = true
		_prey.conceal(false)
		var tw := _prey.create_tween()
		tw.tween_property(_prey.body, "rotation:y", PI, 0.3)
		await tw.finished
		await demo.wait(1.0)
	return true


func _faz_numeral() -> bool:
	var cartas: Array = game.engine.numeral_cards(A)
	if cartas.size() != MatchEngine.NUMERAL_CARDS:
		push_error("nao ha tres cartas para a Magia Numeral")
		return false
	_tres.clear()
	for card: CardData in cartas:
		var c: Card = null
		if A == 0:
			for v: Card in game.hand:
				if v.id == card.id:
					c = v
					break
		else:
			c = game._foe_card(card.id)
		if c == null:
			push_error("carta da Magia Numeral sem visual")
			return false
		if A == 1:
			game._unmask(c, card)
		_tres.append(c)
	if A == 0:
		game._unmask_all()
	_mao_antes = [_visual_hand(A).size(), _visual_hand(O).size()]
	var acao := {"type": "numeral", "player": A}
	var since: int = game.engine.events.size()
	var erro: String = game.engine.apply(acao)
	if erro != "":
		push_error("jogada recusada (%s): %s" % [erro, acao])
		return false
	var novos: Array = game.engine.events.slice(since)
	var volta := _evento(novos, "cards_returned")
	_devolvidas = int(volta.cards.size()) if not volta.is_empty() else 0
	demo.mark("efeito")
	await game.numeral.play(A, _tres, "Bênção Eterna")
	return true


func _marca_efeito() -> void:
	while not (game._spell is Illusion or game._spell is Mirror):
		await get_tree().process_frame
	demo.mark("efeito")


## Os efeitos que ja estao no jogo: quem os chama cuida da vez.
func _toca(efeito: SpellFx, tocar: Callable) -> void:
	game._spell = efeito
	game._flying += 1
	await tocar.call()
	game._spell = null
	game._flying -= 1
	game._sync()


# --------------------------------------------------------------------- conferencia

func _conferir() -> void:
	match qual:
		"j": _confere_j()
		"q": _confere_q()
		"k": _confere_k()
		"monstro": _confere_monstro()
		"ilusao": _confere_ilusao()
		"numeral": _confere_numeral()
	if not game._held.is_empty():
		push_error("sobrou carta no _held")
	if game._spell != null:
		push_error("sobrou uma magia no _spell")


func _confere_j() -> void:
	var state: MatchState = game.engine.state
	var mao := _visual_hand(A)
	if mao.size() != state.players[A].hand.size():
		push_error("a mao visual do Anjo nao tem o tamanho da mao do motor")
	if A == 0:
		var tem := false
		for c: Card in mao:
			if c.id == _ace_id:
				tem = true
				break
		if not tem:
			push_error("o As nao esta na mao visual do Anjo")
	else:
		var nova: Card = null
		for c: Card in mao:
			if not _foe_antes.has(c):
				nova = c
				break
		if nova == null:
			push_error("a carta nova do As nao entrou na mao do oponente")
		elif not nova.concealed:
			push_error("a carta nova do As nao continua oculta")
	if not game.grave.has(_spell):
		push_error("o J nao esta no cemiterio")


func _confere_q() -> void:
	if not _prey.revealed or _prey.concealed:
		push_error("o alvo do Q nao ficou revelado na tela")
	if alvo == "campo":
		if game.field[O][0] != _prey:
			push_error("o alvo do Q saiu do slot 0")
	else:
		if _visual_hand(O).find(_prey) != 2:
			push_error("o alvo do Q saiu do indice 2 da mao")
	var deve := _alvo.is_magic() or _alvo.is_joker()
	if _alvo.locked != deve:
		push_error("o trancamento do alvo do Q esta errado")
	if not game.grave.has(_spell):
		push_error("o Q nao esta no cemiterio")


func _confere_k() -> void:
	if game.engine.max_horizontals(A) != 2:
		push_error("o limite de reforcos do Anjo nao subiu para 2")
	if not game.grave.has(_spell):
		push_error("o K nao esta no cemiterio")
	if _campo_ids(A) != _antes:
		push_error("o campo de A mudou no motor")
	if not _campo(A):
		push_error("o campo de A nao bate com o motor na tela")


func _confere_monstro() -> void:
	if not game.engine.is_protected(A, 1):
		push_error("o slot 1 do Anjo nao ficou protegido")
	var monstro: CardData = game.engine.state.players[A].monster
	if monstro == null or monstro.monster_uses != 1:
		push_error("o Monstro do Anjo nao ficou com um uso gasto")
	if _campo_ids(A) != _antes:
		push_error("o campo de A mudou no motor")
	if not _campo(A):
		push_error("o campo de A nao bate com o motor na tela")
	_confere_coringa()
	_confere_mesa()


func _confere_ilusao() -> void:
	var state: MatchState = game.engine.state
	var dono := A if origem == "sua" else O
	var alvo: CardData = state.players[A].field[slot].main
	if alvo == null or alvo.value() != vale:
		push_error("a carta do Mago no slot %d nao copiou o valor" % slot)
	elif alvo.revealed == oculta:
		push_error("a carta do Mago no slot %d mudou de revelada" % slot)
	var escondida: bool = oculta and not demo.args.has("vira")
	if _prey == null or _prey.value() != vale:
		push_error("a carta do Mago na tela nao mostra o valor copiado")
	if _prey != null and _prey.concealed != escondida:
		push_error("o verso da carta do Mago ficou errado")
	if _prey == null or game.field[A][slot] != _prey:
		push_error("a carta do Mago saiu do slot %d" % slot)
	var fonte_engine: CardData = state.players[dono].field[fonte].main
	if _origem_carta == null or fonte_engine == null or fonte_engine.id != _origem_carta.id or fonte_engine.value() != vale or _origem_carta.value() != vale:
		push_error("a carta copiada mudou de valor ou de lugar")
	if game.field[dono][fonte] != _origem_carta:
		push_error("a carta copiada saiu do slot %d do dono" % fonte)
	var coringa: CardData = state.players[A].monster
	if coringa == null or not coringa.is_joker() or coringa.monster_uses != 1:
		push_error("o Coringa do Mago nao ficou com um uso gasto")
	_confere_coringa()
	if _campo_ids(A) != _antes:
		push_error("o campo de A mudou no motor")
	if not _campo(A):
		push_error("o campo de A nao bate com o motor na tela")
	_confere_mesa()


## O Coringa de volta na Zona Monstro: no lugar certo, visivel, no campo e fora do Cemiterio.
func _confere_coringa() -> void:
	if _carta_monstro == null:
		push_error("o Coringa nao esta na tela")
		return
	if _carta_monstro.global_position.distance_to(Arena.monster_pos(A)) > 0.01:
		push_error("o Coringa saiu da Zona Monstro")
	if not _carta_monstro.visible:
		push_error("o Coringa sumiu da tela")
	if not _carta_monstro.is_in_group("field"):
		push_error("o Coringa saiu do campo")
	if game.grave.has(_carta_monstro):
		push_error("o Coringa foi para o cemiterio")


## Nenhuma carta na mesa fica com o contorno de alvo ou esticada depois do efeito.
func _confere_mesa() -> void:
	for lado in 2:
		for linha: Array in [game.field[lado], game.extra[lado]]:
			for c: Card in linha:
				if c == null:
					continue
				var contorno: Variant = c._mats[0].get_shader_parameter("prey")
				if contorno != null and contorno is Color and (contorno as Color).a > 0.0:
					push_error("sobrou o contorno de alvo na carta da mesa: %s" % [contorno])
				if c.body.scale.distance_to(Vector3.ONE) > 0.02:
					push_error("a carta da mesa ficou fora do tamanho: %s" % [c.body.scale])


func _confere_numeral() -> void:
	var state: MatchState = game.engine.state
	if state.players[A].permanent_bonus != 1:
		push_error("o bonus permanente da Magia Numeral nao subiu para 1")
	for c: Card in _tres:
		if not game.grave.has(c):
			push_error("uma carta da Magia Numeral nao foi para o cemiterio")
			break
	var vazio := true
	for s in 3:
		if game.field[O][s] != null or game.extra[O][s] != null:
			vazio = false
	if not vazio:
		push_error("o campo do oponente nao ficou vazio na tela")
	if _visual_hand(O).size() != int(_mao_antes[1]) + _devolvidas:
		push_error("a mao visual do oponente nao recebeu as cartas devolvidas")
	if _visual_hand(A).size() != int(_mao_antes[0]) - 3:
		push_error("a mao visual do Anjo nao perdeu as tres cartas")


# --------------------------------------------------------------------- auxiliares

func _visual_hand(side: int) -> Array[Card]:
	if side == 0:
		return game.hand
	return game.foe_hand


func _campo_ids(side: int) -> Array:
	var out := []
	for s in 3:
		var slot: FieldSlot = game.engine.state.players[side].field[s]
		out.append(-1 if slot.main == null else slot.main.id)
		for h: CardData in slot.horizontals:
			out.append(h.id)
	return out


func _campo(side: int) -> bool:
	var state: MatchState = game.engine.state
	for s in 3:
		var slot: FieldSlot = state.players[side].field[s]
		var main: Card = game.field[side][s]
		if (main == null) != slot.is_empty():
			return false
		if main != null and main.value() != slot.main.value():
			return false
		var horiz: Card = game.extra[side][s]
		if (horiz == null) != slot.horizontals.is_empty():
			return false
		if horiz != null and horiz.value() != slot.horizontals[0].value():
			return false
	return true
