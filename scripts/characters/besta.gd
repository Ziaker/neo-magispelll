extends CharacterRules
## Besta - docs/GDD.md §8.2.
## J {cards}                               1 or 2 numeral ids in the discard pile
## Q {target_player, slot, numeral}        numeral = card id in the discard pile
## K {slot, target_slot}                   own hidden slot / opponent's hidden slot
## monster {slot, target}                  own slot / card id inside it (main or horizontal)

const RAGE_MIN_DRAW := 7


func _init() -> void:
	id = "besta"
	display_name = "BESTA"
	color = Color("e24a4a")
	magic_phase = {CardData.JACK: Phase.DRAW, CardData.QUEEN: Phase.STRATEGY, CardData.KING: Phase.COMBAT}
	magic_name = {CardData.JACK: "Recuperação Selvagem", CardData.QUEEN: "Troca Predatória",
		CardData.KING: "Roubo Brutal"}
	monster_name = "Fúria Selvagem"
	numeral_name = "Fúria Sanguinária"
	numeral_value = 6
	drawn_magic = [CardData.JACK, CardData.QUEEN, CardData.KING]
	drawn_numeral = true
	drawn_monster = true


func check_magic(e: MatchEngine, p: int, card: CardData, action: Dictionary) -> String:
	var foe := e.opponent(p)
	match card.rank:
		CardData.JACK:
			var ids := e.card_ids(action)
			if not has_room_after_cast(e, p):
				return "hand_full"
			if ids.is_empty() or ids.size() > 2 or (ids.size() == 2 and ids[0] == ids[1]):
				return "bad_target"
			for card_id in ids:
				if _in_discard(e, card_id) == null:
					return "bad_target"
			return ""
		CardData.QUEEN:
			var error := check_exchange_slot(e, p, action)
			if error != "":
				return error
			return "" if _in_discard(e, int(action.get("numeral", -1))) != null else "bad_card"
		CardData.KING:
			var own := filled_slot(e, p, action.get("slot", -1))
			var target := filled_slot(e, foe, action.get("target_slot", -1))
			if own == null or target == null or own.is_revealed() or target.is_revealed():
				return "bad_target"
			return "protected" if e.is_protected(foe, int(action.target_slot)) else ""
	return "bad_card"


func do_magic(e: MatchEngine, p: int, card: CardData, action: Dictionary) -> Array[CardData]:
	var foe := e.opponent(p)
	var spent: Array[CardData] = []
	match card.rank:
		CardData.JACK:
			var taken: Array[CardData] = []
			for card_id in e.card_ids(action):
				taken.append(_take_from_discard(e, card_id))
				taken.back().revealed = true
			# The hand may go over its limit here: the effect always delivers its cards.
			e.state.players[p].hand.append_array(taken)
			e.emit("cards_recovered", {"player": p, "cards": e.public(taken)})
		CardData.QUEEN:
			var owner := int(action.get("target_player", p))
			var slot := e.state.players[owner].field[int(action.slot)]
			spent.append(slot.main)
			slot.main = _take_from_discard(e, int(action.numeral))
			e.emit("card_swapped", {"player": owner, "slot": int(action.slot), "cards": e.public([slot.main]),
				"discarded": e.public(spent, true)})
		CardData.KING:
			var own := e.state.players[p].field[int(action.slot)]
			var target := e.state.players[foe].field[int(action.target_slot)]
			var stolen := target.main
			target.main = own.main
			own.main = stolen
			e.emit("cards_stolen", {"player": p, "slot": int(action.slot), "target_slot": int(action.target_slot)})
	return spent


func magic_options(e: MatchEngine, _p: int, card: CardData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pile: Array[int] = []
	for c in e.state.discard:
		if c.is_plain_numeral():
			pile.append(c.id)
	match card.rank:
		CardData.JACK:
			for i in pile.size():
				out.append({"cards": [pile[i]]})
				for j in range(i + 1, pile.size()):
					out.append({"cards": [pile[i], pile[j]]})
		CardData.QUEEN:
			for owner in 2:
				for slot in 3:
					for numeral in pile:
						out.append({"target_player": owner, "slot": slot, "numeral": numeral})
		CardData.KING:
			for slot in 3:
				for target_slot in 3:
					out.append({"slot": slot, "target_slot": target_slot})
	return out


func check_monster(e: MatchEngine, p: int, action: Dictionary) -> String:
	return "" if _own_card(e, p, action) != null else "bad_target"


func do_monster(e: MatchEngine, p: int, action: Dictionary) -> void:
	_own_card(e, p, action).modifiers.append({"source": id, "mode": "mul", "amount": 2})
	e.emit("marker_added", {"player": p, "slot": int(action.slot), "card": int(action.target), "text": "×2"})


func monster_options(e: MatchEngine, p: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot in 3:
		for card in e.state.players[p].field[slot].cards():
			out.append({"slot": slot, "target": card.id})
	return out


func do_numeral(e: MatchEngine, p: int) -> void:
	var foe := e.state.players[e.opponent(p)]
	var hand := foe.hand
	foe.hand = []
	e.emit("cards_discarded", {"player": e.opponent(p), "cards": e.public(hand, true)})
	e.to_discard(hand)
	var count := maxi(foe.hand_limit(), RAGE_MIN_DRAW)
	if e.state.deck.size() < count:
		e.recycle_discard()
	foe.hand = e.take_top(count)
	foe.rage_until = e.state.turn + 1
	e.emit("cards_drawn", {"player": e.opponent(p), "cards": e.public(foe.hand)})


func _in_discard(e: MatchEngine, card_id: int) -> CardData:
	for card in e.state.discard:
		if card.id == card_id and card.is_plain_numeral():
			return card
	return null


func _take_from_discard(e: MatchEngine, card_id: int) -> CardData:
	var card := _in_discard(e, card_id)
	e.state.discard.erase(card)
	return card


func _own_card(e: MatchEngine, p: int, action: Dictionary) -> CardData:
	var slot := filled_slot(e, p, action.get("slot", -1))
	if slot != null:
		for card in slot.cards():
			if card.id == int(action.get("target", -1)):
				return card
	return null
