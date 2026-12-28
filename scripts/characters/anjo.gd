extends CharacterRules
## Anjo - docs/GDD.md §8.3.
## J {}                                    no target
## Q {target} or {slot}                    card id in the opponent's hand / opponent slot
## K {}                                    no target
## monster {slot}                          own slot


func _init() -> void:
	id = "anjo"
	drawn_magic = [CardData.JACK, CardData.QUEEN, CardData.KING]
	drawn_numeral = true
	drawn_monster = true
	display_name = "ANJO"
	color = Color("e2b84a")
	magic_phase = {CardData.JACK: Phase.DRAW, CardData.QUEEN: Phase.STRATEGY, CardData.KING: Phase.STRATEGY}
	magic_name = {CardData.JACK: "Benção Divina", CardData.QUEEN: "Visão Celestial",
		CardData.KING: "Reforço Angelical"}
	monster_name = "Proteção Divina"
	monster_repeats = true
	numeral_name = "Benção Eterna"
	numeral_value = 3


func check_magic(e: MatchEngine, p: int, card: CardData, action: Dictionary) -> String:
	match card.rank:
		CardData.JACK:
			if not has_room_after_cast(e, p):
				return "hand_full"
			return "" if _find_ace(e.state.deck) != null or _find_ace(e.state.discard) != null else "no_ace"
		CardData.QUEEN:
			var target := _vision_target(e, p, action)
			if target == null or target.revealed:
				return "bad_target"
			return "protected" if action.has("slot") and e.is_protected(e.opponent(p), int(action.slot)) else ""
		CardData.KING:
			return ""
	return "bad_card"


func do_magic(e: MatchEngine, p: int, card: CardData, action: Dictionary) -> Array[CardData]:
	var ps := e.state.players[p]
	match card.rank:
		CardData.JACK:
			if _find_ace(e.state.deck) == null:
				e.recycle_discard()
			var ace := _find_ace(e.state.deck)
			e.state.deck.erase(ace)
			ps.hand.append(ace)
			e.emit("ace_fetched", {"player": p, "cards": e.public([ace])})
		CardData.QUEEN:
			var target := _vision_target(e, p, action)
			target.revealed = true
			target.locked = target.is_magic() or target.is_joker()
			e.emit("cards_revealed", {"player": e.opponent(p), "cards": e.public([target]), "locked": target.locked})
		CardData.KING:
			ps.horizontal_bonus += 1
			e.emit("horizontal_limit_raised", {"player": p, "limit": e.max_horizontals(p)})
	return []


func magic_options(e: MatchEngine, p: int, card: CardData) -> Array[Dictionary]:
	if card.rank != CardData.QUEEN:
		return [{}]
	var out: Array[Dictionary] = []
	for target in e.state.players[e.opponent(p)].hand:
		out.append({"target": target.id})
	for slot in 3:
		out.append({"slot": slot})
	return out


func check_monster(e: MatchEngine, p: int, action: Dictionary) -> String:
	if not e.valid_slot(action.get("slot", -1)):
		return "bad_target"
	return "already_protected" if e.is_protected(p, int(action.slot)) else ""


func do_monster(e: MatchEngine, p: int, action: Dictionary) -> void:
	e.state.players[p].protected_slots.append(int(action.slot))
	e.emit("slot_protected", {"player": p, "slot": int(action.slot)})


func monster_options(_e: MatchEngine, _p: int) -> Array[Dictionary]:
	return [{"slot": 0}, {"slot": 1}, {"slot": 2}]


func do_numeral(e: MatchEngine, p: int) -> void:
	e.state.players[p].permanent_bonus += 1
	e.emit("limits_raised", {"player": p, "hand_limit": e.state.players[p].hand_limit()})


func _vision_target(e: MatchEngine, p: int, action: Dictionary) -> CardData:
	if action.has("slot"):
		var slot := filled_slot(e, e.opponent(p), action.slot)
		return slot.main if slot != null else null
	return e.state.players[e.opponent(p)].find_in_hand(int(action.get("target", -1)))


func _find_ace(cards: Array[CardData]) -> CardData:
	for card in cards:
		if card.rank == CardData.ACE:
			return card
	return null
