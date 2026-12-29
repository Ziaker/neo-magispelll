class_name Tale
extends RefCounted
## As jogadas em frases, no idioma de agora, tiradas so dos acontecimentos do motor. Carta que o motor nao mostra sai como "uma carta":
## aqui nao se le a mao, o campo nem o baralho de ninguem.
## Cada linha: {turn, side (-1 = os dois), kind (filtro), text, phase}.

const KINDS := ["Cartas", "Ases", "Magias", "Combate", "Fases"]
const QUIET := ["ready_changed", "slot_selected", "reaction_opened"]  ## nao sao jogadas: so a espera entre elas
const PHASES := {"draw": "Compra", "strategy": "Estratégia", "combat": "Combate"}


static func tell(events: Array, names: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in events:
		var said := _phrase(e, names)
		if said.is_empty():
			if not e.type in QUIET:
				push_error("acontecimento sem frase no registro: %s" % e.type)
			continue
		out.append({"turn": int(e.turn), "phase": e.phase, "side": int(e.get("player", -1)) if said.size() < 3 else int(said[2]), "kind": said[0], "text": said[1]})
	return out


## A letra de giz nao tem os naipes: eles vao por extenso. O As transformado diz tambem o valor.
static func card_name(label: String) -> String:
	if label.begins_with("JOKER"):
		return Lang.say("Coringa")
	var parts := label.split("=")
	var suit := CardData.SUITS.find(parts[0].right(1))
	var said := Lang.say("%s de %s") % [parts[0].left(-1), Lang.say(["espadas", "copas", "ouros", "paus"][suit])]
	return said + Lang.say(" (vale %s)") % parts[1] if parts.size() > 1 else said


static func _count(n: int) -> String:
	return Lang.say("uma carta") if n == 1 else Lang.say("%d cartas") % n


## "7 de paus e 3 de copas", "7 de paus e mais 2 cartas" ou "3 cartas".
static func _cards(list: Array) -> String:
	var seen: Array[String] = []
	for c: Dictionary in list:
		if c.label != "":
			seen.append(card_name(c.label))
	var hidden := list.size() - seen.size()
	if seen.is_empty():
		return _count(hidden)
	if hidden > 0:
		return Lang.say("%s e mais %s") % [", ".join(seen), _count(hidden)]
	return seen[0] if seen.size() == 1 else Lang.say("%s e %s") % [", ".join(seen.slice(0, -1)), seen[-1]]


static func _phrase(e: Dictionary, names: Array) -> Array:
	var who: String = Lang.say(names[int(e.player)]) if e.has("player") else ""
	var other: String = Lang.say(names[1 - int(e.player)]) if e.has("player") else ""
	var slot := Lang.say("slot %d") % (int(e.get("slot", 0)) + 1)
	var one: bool = e.has("cards") and e.cards.size() == 1
	match e.type:
		"match_started": return [4, Lang.say("A partida começou")]
		"phase_started":
			if e.phase == "combat":
				return [4, Lang.say("Combate: %s vira primeiro") % Lang.say(names[int(e.first_player)])]
			return [4, Lang.say(PHASES[e.phase])]
		"cards_drawn": return [0, Lang.say("%s comprou %s") % [who, _cards(e.cards)]]
		"cards_discarded": return [0, Lang.say("%s descartou %s") % [who, _cards(e.cards)]]
		"cards_burned": return [0, Lang.say("%s perdeu %s pela fúria") % [who, _cards(e.cards)]]
		"card_played": return [3, Lang.say("%s pôs %s no %s, como reforço" if e.horizontal else "%s pôs %s no %s") % [who, _cards(e.cards), slot]]
		"cards_returned": return [3, Lang.say("%s: %s voltou para a mão" if one else "%s: %s voltaram para a mão") % [who, _cards(e.cards)]]
		"card_swapped": return [3, Lang.say("%s: entrou %s e saiu %s no %s") % [who, _cards(e.cards), _cards(e.get("returned", e.get("discarded", []))), slot]]
		"cards_stolen": return [2, Lang.say("%s trocou a carta do %s com a do slot %d de %s") % [who, slot, int(e.target_slot) + 1, other]]
		"ace_transformed": return [1, Lang.say("%s transformou um Ás em %s") % [who, str(int(e.value)) if e.cards[0].label != "" else Lang.say("outra carta")]]
		"ace_fetched": return [1, Lang.say("%s buscou um Ás") % who]
		"monster_placed": return [2, Lang.say("%s pôs o Coringa na Zona Monstro") % who]
		"monster_activated": return [2, Lang.say("%s usou %s (%d de 3)") % [who, Lang.say(e.name), int(e.uses)]]
		"magic_cast", "numeral_cast": return [2, Lang.say("%s usou %s") % [who, Lang.say(e.name)]]
		"magic_countered": return [2, Lang.say("%s reagiu e anulou a magia") % who]
		"value_copied": return [2, Lang.say("%s: a carta do %s copiou o valor %d") % [who, slot, int(e.value)]]
		"cards_revealed":
			if e.cards.is_empty():
				return [2, Lang.say("%s teve a mão vazia revelada") % who]
			return [2, Lang.say("%s teve revelada: %s" if one else "%s teve reveladas: %s") % [who, _cards(e.cards)]]
		"reinforcement_destroyed":
			if e.cards.is_empty():
				return [2, Lang.say("%s: a carta do %s perdeu os efeitos") % [who, slot]]
			return [2, Lang.say("%s perdeu o reforço do %s: %s" if one else "%s perdeu os reforços do %s: %s") % [who, slot, _cards(e.cards)]]
		"cards_recovered": return [2, Lang.say("%s recuperou %s") % [who, _cards(e.cards)]]
		"marker_added":
			if e.text == "×2":
				return [2, Lang.say("%s: a carta do %s dobrou de valor") % [who, slot]]
			return [2, Lang.say("%s: a carta do %s está com %s") % [who, slot, str(e.text).replace("−", "-")]]
		"horizontal_limit_raised": return [2, Lang.say("%s pode pôr até %d reforços") % [who, int(e.limit)]]
		"slot_protected": return [2, Lang.say("%s protegeu o %s") % [who, slot]]
		"limits_raised": return [2, Lang.say("%s: a mão agora vai até %d cartas") % [who, int(e.hand_limit)]]
		"redirect_armed": return [2, Lang.say("%s preparou a Recarga") % who]
		"hand_bonus_set": return [2, Lang.say("%s: limite de mão +%d no próximo turno") % [who, int(e.amount)]]
		"combat_resolved":
			var won := int(e.winner)
			var score := "%s %d x %d %s: " % [Lang.say(names[0]), int(e.values[0]), int(e.values[1]), Lang.say(names[1])]
			return [3, score + (Lang.say("empate") if won < 0 else Lang.say("%s venceu") % Lang.say(names[won])), won]
		"life_lost":
			var left := int(e.lives)
			var rest: String = Lang.say("restam %d") % left if left > 1 else Lang.say("resta 1") if left == 1 else Lang.say("nenhuma resta")
			return [3, Lang.say("%s perdeu uma vida: %s") % [who, rest]]
		"match_ended": return [3, Lang.say("%s venceu a partida") % Lang.say(names[int(e.winner)]), int(e.winner)]
		"field_cleared": return [3, Lang.say("Saiu da mesa: %s") % _cards(e.cards)]
		"deck_reshuffled": return [0, Lang.say("Do Cemitério para o baralho: %s") % _count(int(e.count))]
	return []
