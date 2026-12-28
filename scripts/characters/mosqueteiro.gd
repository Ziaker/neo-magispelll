extends CharacterRules
## Mosqueteiro - docs/GDD.md §9.1.
## J {cards}                               one card id in own hand (opponent's hand with Recarga Rápida)
## Q {cards, reveals}                      up to 3 card ids in the same hand / hidden opposing card ids
## K {target}                              card id in the opponent's field
## monster {}                              no target


func _init() -> void:
	id = "mosqueteiro"
	drawn_magic = [CardData.JACK, CardData.QUEEN, CardData.KING]
	drawn_monster = true
	drawn_numeral = true
	display_name = "MOSQUETEIRO"
	color = Color("c3c9d1")
	magic_phase = {CardData.JACK: Phase.STRATEGY, CardData.QUEEN: Phase.STRATEGY, CardData.KING: Phase.COMBAT}
	magic_name = {CardData.JACK: "Tiro de Cobertura", CardData.QUEEN: "Rajada Reveladora",
		CardData.KING: "Tiro Certeiro"}
	monster_name = "Recarga Rápida"
	numeral_name = "Munição Infinita"
	numeral_value = 9


func check_magic(e: MatchEngine, p: int, card: CardData, action: Dictionary) -> String:
	match card.rank:
		CardData.JACK:
			return "" if _valid_discard(e, p, card, e.card_ids(action), 1, 1) else "bad_target"
		CardData.QUEEN:
			var ids := e.card_ids(action)
			if not _valid_discard(e, p, card, ids, 1, 3) or _hidden_cards(e, p).is_empty():
				return "bad_target"
			var reveals := _reveal_ids(action)
			if reveals.size() > ids.size() or not _distinct(reveals):
				return "bad_target"
			for card_id in reveals:
				if ids.has(card_id) or _find_card(_hidden_cards(e, p), card_id) == null:
					return "bad_target"
			return ""
		CardData.KING:
			var foe := e.opponent(p)
			var target_id := int(action.get("target", -1))
			if _field_card(e, foe, target_id) == null:
				return "bad_target"
			return "protected" if e.is_protected(foe, _field_slot(e, foe, target_id)) else ""
	return "bad_card"


func do_magic(e: MatchEngine, p: int, card: CardData, action: Dictionary) -> Array[CardData]:
	var ps := e.state.players[p]
	var foe := e.opponent(p)
	var spent: Array[CardData] = []
	var owner := _discard_owner(e, p)
	match card.rank:
		CardData.JACK:
			ps.redirect_discard = false
			var discarded := e.take_from_hand(owner, e.card_ids(action)[0])
			ps.spell_discards[0] += 1
			spent.append(discarded)
			e.emit("cards_discarded", {"player": owner, "cards": e.public(spent, true)})
			ps.horizontal_bonus += 1
			e.emit("horizontal_limit_raised", {"player": p, "limit": e.max_horizontals(p)})
		CardData.QUEEN:
			ps.redirect_discard = false
			for card_id in e.card_ids(action):
				spent.append(e.take_from_hand(owner, card_id))
			ps.spell_discards[0] += spent.size()
			e.emit("cards_discarded", {"player": owner, "cards": e.public(spent, true)})
			var revealed: Array[CardData] = []
			for card_id in _reveal_ids(action):
				var hidden := _foe_card(e, p, card_id)
				hidden.revealed = true
				revealed.append(hidden)
			if not revealed.is_empty():
				e.emit("cards_revealed", {"player": foe, "cards": e.public(revealed)})
		CardData.KING:
			var target_id := int(action.get("target", -1))
			var count := ps.spell_discards[0] + ps.spell_discards[1]
			if count > 0:
				_add_marker(e, foe, _field_slot(e, foe, target_id), _field_card(e, foe, target_id), count)
	return spent


func magic_options(e: MatchEngine, p: int, card: CardData) -> Array[Dictionary]:
	var foe := e.opponent(p)
	var out: Array[Dictionary] = []
	match card.rank:
		CardData.JACK:
			for target in _discard_cards(e, p, card):
				out.append({"cards": [target.id]})
		CardData.QUEEN:
			# Single-card pairs only: one option per discardable card and hidden opposing card.
			var hidden := _hidden_cards(e, p)
			for target in _discard_cards(e, p, card):
				for other in hidden:
					if other.id != target.id:
						out.append({"cards": [target.id], "reveals": [other.id]})
		CardData.KING:
			for slot in 3:
				for target in e.state.players[foe].field[slot].cards():
					out.append({"target": target.id})
	return out


func check_monster(_e: MatchEngine, _p: int, _action: Dictionary) -> String:
	return ""


func do_monster(e: MatchEngine, p: int, _action: Dictionary) -> void:
	e.state.players[p].redirect_discard = true
	e.emit("redirect_armed", {"player": p})


func monster_options(_e: MatchEngine, _p: int) -> Array[Dictionary]:
	return [{}]


func do_numeral(e: MatchEngine, p: int) -> void:
	var ps := e.state.players[p]
	var amount := ps.spell_discards[0] + ps.spell_discards[1] + ps.spell_discards[2]
	ps.next_hand_bonus = amount
	e.emit("hand_bonus_set", {"player": p, "amount": amount})


func _valid_discard(e: MatchEngine, p: int, spell: CardData, ids: Array[int], min_cards: int, max_cards: int) -> bool:
	if ids.size() < min_cards or ids.size() > max_cards or not _distinct(ids) or ids.has(spell.id):
		return false
	var owner := _discard_owner(e, p)
	for card_id in ids:
		if e.state.players[owner].find_in_hand(card_id) == null:
			return false
	return true


func _discard_owner(e: MatchEngine, p: int) -> int:
	return e.opponent(p) if e.state.players[p].redirect_discard else p


func _distinct(ids: Array[int]) -> bool:
	for i in ids.size():
		if ids.find(ids[i]) != i:
			return false
	return true


func _discard_cards(e: MatchEngine, p: int, spell: CardData) -> Array[CardData]:
	var out: Array[CardData] = []
	for card in e.state.players[_discard_owner(e, p)].hand:
		if card.id != spell.id:
			out.append(card)
	return out


func _reveal_ids(action: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for card_id in action.get("reveals", []):
		out.append(int(card_id))
	return out


func _hidden_cards(e: MatchEngine, p: int) -> Array[CardData]:
	var foe := e.state.players[e.opponent(p)]
	var out: Array[CardData] = []
	for card in foe.hand:
		if not card.revealed:
			out.append(card)
	for slot in foe.field:
		for card in slot.cards():
			if not card.revealed:
				out.append(card)
	return out


func _find_card(cards: Array[CardData], card_id: int) -> CardData:
	for card in cards:
		if card.id == card_id:
			return card
	return null


func _foe_card(e: MatchEngine, p: int, card_id: int) -> CardData:
	var foe := e.state.players[e.opponent(p)]
	var found := foe.find_in_hand(card_id)
	if found != null:
		return found
	for slot in foe.field:
		for card in slot.cards():
			if card.id == card_id:
				return card
	return null


func _field_card(e: MatchEngine, owner: int, card_id: int) -> CardData:
	for slot in 3:
		for card in e.state.players[owner].field[slot].cards():
			if card.id == card_id:
				return card
	return null


func _field_slot(e: MatchEngine, owner: int, card_id: int) -> int:
	for slot in 3:
		for card in e.state.players[owner].field[slot].cards():
			if card.id == card_id:
				return slot
	return -1


func _add_marker(e: MatchEngine, foe: int, slot: int, target: CardData, count: int) -> void:
	var amount := -count
	var merged := false
	for i in target.modifiers.size():
		var marker: Dictionary = target.modifiers[i]
		if str(marker.get("source", "")) == id and str(marker.get("mode", "")) == "add":
			marker["amount"] = int(marker.get("amount", 0)) - count
			amount = int(marker["amount"])
			merged = true
			break
	if not merged:
		target.modifiers.append({"source": id, "mode": "add", "amount": amount})
	e.emit("marker_added", {"player": foe, "slot": slot, "card": target.id, "text": "−%d" % absi(amount)})
