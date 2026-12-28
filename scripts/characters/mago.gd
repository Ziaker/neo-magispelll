extends CharacterRules
## Mago - docs/GDD.md §8.1.
## J {target}                              card id in the opponent's hand
## Q {target_player, slot, numeral}        numeral = card id in own hand, or revealed in the opponent's
## K {slot}                                opponent slot
## monster {slot, source_player, source_slot}   own slot that receives the value / revealed slot copied


func _init() -> void:
	id = "mago"
	drawn_magic = [CardData.JACK, CardData.QUEEN, CardData.KING]
	drawn_monster = true
	drawn_numeral = true
	display_name = "MAGO"
	color = Color("4a90e2")
	magic_phase = {CardData.JACK: Phase.STRATEGY, CardData.QUEEN: Phase.STRATEGY, CardData.KING: Phase.COMBAT}
	magic_name = {CardData.JACK: "Revelação Forçada", CardData.QUEEN: "Substituição Arcana",
		CardData.KING: "Destruição de Reforço"}
	monster_name = "Ilusão Arcana"
	numeral_name = "Visão Arcana"
	numeral_value = 9


func check_magic(e: MatchEngine, p: int, card: CardData, action: Dictionary) -> String:
	var foe := e.opponent(p)
	match card.rank:
		CardData.JACK:
			return "" if e.state.players[foe].find_in_hand(int(action.get("target", -1))) != null else "bad_target"
		CardData.QUEEN:
			var error := check_exchange_slot(e, p, action)
			if error != "":
				return error
			return "" if _numeral_owner(e, p, action) != -1 else "bad_card"
		CardData.KING:
			var slot := filled_slot(e, foe, action.get("slot", -1))
			if slot == null or not slot.is_reinforced():
				return "bad_target"
			return "protected" if e.is_protected(foe, int(action.slot)) else ""
	return "bad_card"


func do_magic(e: MatchEngine, p: int, card: CardData, action: Dictionary) -> Array[CardData]:
	var foe := e.opponent(p)
	var spent: Array[CardData] = []
	match card.rank:
		CardData.JACK:
			var target := e.state.players[foe].find_in_hand(int(action.target))
			if target.revealed:
				spent.append(e.take_from_hand(foe, target.id))
				e.emit("cards_discarded", {"player": foe, "cards": e.public(spent, true)})
			else:
				target.revealed = true
				e.emit("cards_revealed", {"player": foe, "cards": e.public([target])})
		CardData.QUEEN:
			var owner := int(action.get("target_player", p))
			var slot := e.state.players[owner].field[int(action.slot)]
			var numeral := e.take_from_hand(_numeral_owner(e, p, action), int(action.numeral))
			var old := slot.main
			numeral.revealed = true
			slot.main = numeral
			e.state.players[owner].hand.append(old)
			e.emit("card_swapped", {"player": owner, "slot": int(action.slot), "cards": e.public([numeral]),
				"returned": e.public([old])})
		CardData.KING:
			var slot := e.state.players[foe].field[int(action.slot)]
			spent.append_array(slot.horizontals)
			slot.horizontals.clear()
			slot.main.modifiers.clear()
			e.emit("reinforcement_destroyed", {"player": foe, "slot": int(action.slot),
				"cards": e.public(spent, true)})
	return spent


func magic_options(e: MatchEngine, p: int, card: CardData) -> Array[Dictionary]:
	var foe := e.opponent(p)
	var out: Array[Dictionary] = []
	match card.rank:
		CardData.JACK:
			for target in e.state.players[foe].hand:
				out.append({"target": target.id})
		CardData.QUEEN:
			for owner in 2:
				for slot in 3:
					for hand_owner in 2:
						for numeral in e.state.players[hand_owner].hand:
							out.append({"target_player": owner, "slot": slot, "numeral": numeral.id})
		CardData.KING:
			for slot in 3:
				out.append({"slot": slot})
	return out


func check_monster(e: MatchEngine, p: int, action: Dictionary) -> String:
	var slot := filled_slot(e, p, action.get("slot", -1))
	var source := filled_slot(e, int(action.get("source_player", -1)), action.get("source_slot", -1))
	if slot == null or not slot.main.is_plain_numeral():
		return "bad_target"
	return "" if source != null and source.is_revealed() else "bad_source"


func do_monster(e: MatchEngine, p: int, action: Dictionary) -> void:
	var card := e.state.players[p].field[int(action.slot)].main
	card.transformed = e.state.players[int(action.source_player)].field[int(action.source_slot)].main.value()
	e.emit("value_copied", {"player": p, "slot": int(action.slot), "value": card.transformed})


func monster_options(_e: MatchEngine, _p: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot in 3:
		for source_player in 2:
			for source_slot in 3:
				out.append({"slot": slot, "source_player": source_player, "source_slot": source_slot})
	return out


func do_numeral(e: MatchEngine, p: int) -> void:
	var foe := e.opponent(p)
	e.state.players[p].vision_until = e.state.turn + 1
	for card in e.state.players[foe].hand:
		card.revealed = true
	e.emit("cards_revealed", {"player": foe, "cards": e.public(e.state.players[foe].hand)})


## Who holds the numeral used by Substituição Arcana, or -1 when it cannot be used.
func _numeral_owner(e: MatchEngine, p: int, action: Dictionary) -> int:
	var numeral_id := int(action.get("numeral", -1))
	for owner in [p, e.opponent(p)]:
		var card := e.state.players[owner].find_in_hand(numeral_id)
		if card != null and card.is_numeral() and (owner == p or card.revealed):
			return owner
	return -1
