class_name MatchEngine
extends RefCounted
## The only authority over the rules: UI, AI and tests all go through check() and apply().
##
## An action is a plain Dictionary (JSON-friendly, so config + actions is a full replay):
##   draw {count} · discard {cards} · play {card, slot, horizontal} · undo {slot} · undo_horizontal {slot, card}
##   swap {card, slot} · ace {card, target} · place_monster {card} · monster {…} · magic {card, …}
##   numeral {} · select {slot} · ready {value} · react {card} · pass {}
## While a spell waits for a reaction, only the reacting opponent may act: react cancels it, pass resolves it.
## Every action also carries "type" and "player" (0 or 1). The fields of monster/magic are in scripts/characters/.
##
## Rules happen at once; presentation follows the emitted events at its own pace and never holds the rules back.

signal event_emitted(event: Dictionary)

const Phase := MatchState.Phase
const COMBATS_PER_PHASE := 3
const WINS_PER_DISPUTE := 2
const MAX_MONSTER_USES := 3
const AUTO_SHUFFLE_AT := 20
const NUMERAL_CARDS := 3
## Fúria Sanguinária burns plain numerals above this value.
const RAGE_LIMIT := 6

var config: MatchConfig
var state := MatchState.new()
var rng := RandomNumberGenerator.new()
var events: Array[Dictionary] = []
var actions: Array[Dictionary] = []


func _init(match_config: MatchConfig) -> void:
	config = match_config
	if config.rng_seed == 0:
		config.rng_seed = randi_range(1, 0x7fffffff)
	rng.seed = config.rng_seed
	state.deck = MatchState.build_deck(config)
	shuffle(state.deck)
	for p in 2:
		state.players[p].character = config.characters[p]
		state.players[p].hand = take_top(PlayerState.BASE_HAND_LIMIT)
	emit("match_started", {})
	emit("phase_started", {"first_player": state.first_player})


# ---------------------------------------------------------------- queries

func opponent(p: int) -> int:
	return 1 - p


func rules_of(p: int) -> CharacterRules:
	return Characters.get_rules(state.players[p].character)


func is_protected(p: int, slot: int) -> bool:
	return state.players[p].protected_slots.has(slot)


## INF-like number when the match has no draw limit.
func draws_left(p: int) -> int:
	if config.draw_limit == 0:
		return 0x7fffffff
	return maxi(0, config.draw_limit + state.players[p].permanent_bonus - state.players[p].draws)


func max_horizontals(p: int) -> int:
	return 1 + state.players[p].horizontal_bonus


## The hand cards that would pay for the player's Magia Numeral (up to 3).
func numeral_cards(p: int) -> Array[CardData]:
	var out: Array[CardData] = []
	for card in state.players[p].hand:
		if out.size() < NUMERAL_CARDS and card.is_numeral() and card.value() == rules_of(p).numeral_value:
			out.append(card)
	return out


## True when `p` may react to `spell`: variant on, a reaction left and an unlocked same-rank card in hand.
func _can_react(p: int, spell: CardData) -> bool:
	if config.reactions <= 0 or state.players[p].reactions >= config.reactions:
		return false
	for card in state.players[p].hand:
		if card.rank == spell.rank and not card.locked:
			return true
	return false


## Cards `p` could react with right now; empty when no spell is pending against `p`.
func reaction_cards(p: int) -> Array[CardData]:
	var out: Array[CardData] = []
	if state.pending.is_empty() or int(state.pending.player) == p:
		return out
	var spell: CardData = state.pending.card
	if not _can_react(p, spell):
		return out
	for card in state.players[p].hand:
		if card.rank == spell.rank and not card.locked:
			out.append(card)
	return out


func can_select(p: int) -> bool:
	if state.phase != Phase.COMBAT or state.winner != -1 or state.selection[p] != -1:
		return false
	return p == state.first_player or state.selection[opponent(p)] != -1


## Slot the game should pick by itself (0 or 1 card left on the field), or -1 when the choice is the player's.
func automatic_slot(p: int) -> int:
	if not can_select(p):
		return -1
	var filled := state.players[p].filled_slots()
	if filled.size() > 1:
		return -1
	return filled[0] if filled.size() == 1 else 0


# ---------------------------------------------------------------- actions

## Empty string when `action` is legal now; otherwise a short reason. Never changes the state.
func check(action: Dictionary) -> String:
	if state.winner != -1:
		return "match_over"
	var p := int(action.get("player", -1))
	if p != 0 and p != 1:
		return "bad_player"
	if not state.pending.is_empty():
		if p != opponent(int(state.pending.player)):
			return "reaction_pending"
		var pending_type := str(action.get("type", ""))
		if pending_type == "react":
			return _check_react(p, action)
		if pending_type == "pass":
			return ""
		return "reaction_pending"
	match str(action.get("type", "")):
		"draw": return _check_draw(p, action)
		"discard": return _check_discard(p, action)
		"play": return _check_play(p, action)
		"undo": return _check_undo(p, action)
		"undo_horizontal": return _check_undo_horizontal(p, action)
		"swap": return _check_swap(p, action)
		"ace": return _check_ace(p, action)
		"place_monster": return _check_place_monster(p, action)
		"monster": return _check_monster(p, action)
		"magic": return _check_magic(p, action)
		"numeral": return _check_numeral(p)
		"select": return _check_select(p, action)
		"ready": return "" if state.players[p].ready != bool(action.get("value", true)) else "no_change"
		"react", "pass": return "no_reaction"
	return "unknown_action"


## Runs `action` when it is legal. Returns the same reason as check().
func apply(action: Dictionary) -> String:
	var error := check(action)
	if error != "":
		return error
	actions.append(action.duplicate(true))
	var p := int(action.player)
	match str(action.type):
		"draw": _do_draw(p, action)
		"discard": _do_discard(p, action)
		"play": _do_play(p, action)
		"undo": _do_undo(p, action)
		"undo_horizontal": _do_undo_horizontal(p, action)
		"swap": _do_swap(p, action)
		"ace": _do_ace(p, action)
		"place_monster": _do_place_monster(p, action)
		"monster": _do_monster(p, action)
		"magic": _do_magic(p, action)
		"numeral": _do_numeral(p)
		"select": _do_select(p, action)
		"ready": _do_ready(p, action)
		"react": _do_react(p, action)
		"pass": _do_pass(p, action)
	_burn_raging_hands()
	return ""


## Legal actions of `p` now, one per distinct choice. "discard" lists single cards only (more fit in one action).
func legal_actions(p: int) -> Array[Dictionary]:
	if not state.pending.is_empty():
		var only: Array[Dictionary] = []
		if p == opponent(int(state.pending.player)):
			for card in reaction_cards(p):
				only.append({"type": "react", "player": p, "card": card.id})
			only.append({"type": "pass", "player": p})
		return only
	var ps := state.players[p]
	var candidates: Array[Dictionary] = [{"type": "ready", "value": not ps.ready}, {"type": "numeral"},
		{"type": "draw", "count": 1}]
	for slot in 3:
		candidates.append({"type": "select", "slot": slot})
		candidates.append({"type": "undo", "slot": slot})
		for h in ps.field[slot].horizontals:
			candidates.append({"type": "undo_horizontal", "slot": slot, "card": h.id})
	for card in ps.hand:
		candidates.append({"type": "discard", "cards": [card.id]})
		candidates.append({"type": "place_monster", "card": card.id})
		for slot in 3:
			candidates.append({"type": "play", "card": card.id, "slot": slot, "horizontal": false})
			candidates.append({"type": "play", "card": card.id, "slot": slot, "horizontal": true})
			candidates.append({"type": "swap", "card": card.id, "slot": slot})
		if card.is_raw_ace():
			for target in ps.hand:
				candidates.append({"type": "ace", "card": card.id, "target": target.id})
			for slot in ps.filled_slots():
				candidates.append({"type": "ace", "card": card.id, "target": ps.field[slot].main.id})
		if card.is_magic():
			for option in rules_of(p).magic_options(self, p, card):
				candidates.append(option.merged({"type": "magic", "card": card.id}))
	if ps.monster != null:
		for option in rules_of(p).monster_options(self, p):
			candidates.append(option.merged({"type": "monster"}))
	var out: Array[Dictionary] = []
	for c in candidates:
		c.player = p
		if check(c) == "":
			out.append(c)
	return out


# ---------------------------------------------------------------- draw phase

func _check_draw(p: int, action: Dictionary) -> String:
	var ps := state.players[p]
	if state.phase != Phase.DRAW:
		return "wrong_phase"
	if int(action.get("count", 1)) < 1:
		return "bad_count"
	if ps.hand.size() >= ps.hand_limit():
		return "hand_full"
	if draws_left(p) == 0:
		return "draw_limit"
	if state.deck.is_empty() and state.discard.is_empty():
		return "no_cards"
	return ""


func _do_draw(p: int, action: Dictionary) -> void:
	var ps := state.players[p]
	if state.deck.is_empty():
		recycle_discard()
	var count := mini(int(action.get("count", 1)), mini(ps.hand_limit() - ps.hand.size(), draws_left(p)))
	var drawn := take_top(count)
	if state.players[opponent(p)].vision_until >= state.turn:
		for card in drawn:
			card.revealed = true
	ps.hand.append_array(drawn)
	ps.draws += drawn.size()
	emit("cards_drawn", {"player": p, "cards": public(drawn)})


func _check_discard(p: int, action: Dictionary) -> String:
	var ps := state.players[p]
	var ids := card_ids(action)
	if state.phase != Phase.DRAW:
		return "wrong_phase"
	if ids.is_empty():
		return "no_cards"
	if ps.discards + ids.size() > config.discard_limit:
		return "discard_limit"
	for i in ids.size():
		var card := ps.find_in_hand(ids[i])
		if card == null or ids.find(ids[i]) != i:
			return "bad_card"
		if card.revealed:
			return "revealed_card"
	return ""


func _do_discard(p: int, action: Dictionary) -> void:
	var ps := state.players[p]
	var cards: Array[CardData] = []
	for id in card_ids(action):
		cards.append(take_from_hand(p, id))
	ps.discards += cards.size()
	emit("cards_discarded", {"player": p, "cards": public(cards, true)})
	to_discard(cards)


# ---------------------------------------------------------------- strategy phase

func _check_play(p: int, action: Dictionary) -> String:
	var ps := state.players[p]
	var card := ps.find_in_hand(int(action.get("card", -1)))
	if state.phase != Phase.STRATEGY:
		return "wrong_phase"
	if card == null or not valid_slot(action.get("slot", -1)):
		return "bad_target"
	if card.is_raw_ace():
		return "raw_ace"
	if not card.is_numeral():
		return "not_numeral"
	var slot := ps.field[int(action.slot)]
	if not bool(action.get("horizontal", false)):
		return "" if slot.is_empty() else "slot_taken"
	if slot.is_empty():
		return "no_main_card"
	return "" if ps.horizontal_count() < max_horizontals(p) else "horizontal_limit"


func _do_play(p: int, action: Dictionary) -> void:
	var card := take_from_hand(p, int(action.card))
	var slot := state.players[p].field[int(action.slot)]
	var horizontal := bool(action.get("horizontal", false))
	_face_up_if_known(card)
	if horizontal:
		slot.horizontals.append(card)
	else:
		slot.main = card
	emit("card_played", {"player": p, "slot": int(action.slot), "horizontal": horizontal, "cards": public([card])})


func _check_undo(p: int, action: Dictionary) -> String:
	if state.phase != Phase.STRATEGY:
		return "wrong_phase"
	if not valid_slot(action.get("slot", -1)) or state.players[p].field[int(action.slot)].is_empty():
		return "bad_target"
	for card in state.players[p].field[int(action.slot)].cards():
		if card.is_touched():
			return "card_touched"
	return ""


func _do_undo(p: int, action: Dictionary) -> void:
	var cards := state.players[p].field[int(action.slot)].clear()
	state.players[p].hand.append_array(cards)
	emit("cards_returned", {"player": p, "slot": int(action.slot), "cards": public(cards)})


func _check_undo_horizontal(p: int, action: Dictionary) -> String:
	if state.phase != Phase.STRATEGY:
		return "wrong_phase"
	if not valid_slot(action.get("slot", -1)):
		return "bad_target"
	for card in state.players[p].field[int(action.slot)].horizontals:
		if card.id == int(action.get("card", -1)):
			return "card_touched" if card.is_touched() else ""
	return "bad_card"


func _do_undo_horizontal(p: int, action: Dictionary) -> void:
	var slot := state.players[p].field[int(action.slot)]
	for card in slot.horizontals.duplicate():
		if card.id == int(action.card):
			slot.horizontals.erase(card)
			state.players[p].hand.append(card)
			emit("cards_returned", {"player": p, "slot": int(action.slot), "cards": public([card])})


func _check_swap(p: int, action: Dictionary) -> String:
	var card := state.players[p].find_in_hand(int(action.get("card", -1)))
	if state.phase != Phase.STRATEGY:
		return "wrong_phase"
	if card == null or not valid_slot(action.get("slot", -1)) or state.players[p].field[int(action.slot)].is_empty():
		return "bad_target"
	if card.is_raw_ace():
		return "raw_ace"
	return "" if card.is_numeral() else "not_numeral"


func _do_swap(p: int, action: Dictionary) -> void:
	var card := take_from_hand(p, int(action.card))
	var slot := state.players[p].field[int(action.slot)]
	var old := slot.main
	_face_up_if_known(card)
	slot.main = card
	state.players[p].hand.append(old)
	emit("card_swapped", {"player": p, "slot": int(action.slot), "cards": public([card]), "returned": public([old])})


func _check_ace(p: int, action: Dictionary) -> String:
	if state.phase != Phase.STRATEGY:
		return "wrong_phase"
	var ace := state.players[p].find_in_hand(int(action.get("card", -1)))
	if ace == null or not ace.is_raw_ace():
		return "bad_card"
	var target := _ace_target(p, int(action.get("target", -1)))
	return "" if target != null and target != ace and target.is_numeral() else "bad_target"


func _do_ace(p: int, action: Dictionary) -> void:
	var ace := state.players[p].find_in_hand(int(action.card))
	var target := _ace_target(p, int(action.target))
	ace.transformed = target.value()
	ace.revealed = true
	target.revealed = true
	emit("ace_transformed", {"player": p, "value": ace.transformed, "cards": public([ace, target])})


func _ace_target(p: int, id: int) -> CardData:
	for slot in state.players[p].field:
		if slot.main != null and slot.main.id == id:
			return slot.main
	return state.players[p].find_in_hand(id)


# ---------------------------------------------------------------- monster, spells and Magia Numeral

func _check_place_monster(p: int, action: Dictionary) -> String:
	if config.numerals_only and not rules_of(p).drawn_monster:
		return "disabled"
	var ps := state.players[p]
	var card := ps.find_in_hand(int(action.get("card", -1)))
	if state.phase != Phase.STRATEGY:
		return "wrong_phase"
	if card == null or not card.is_joker():
		return "bad_card"
	if ps.monster != null:
		return "zone_taken"
	if card.locked:
		return "locked"
	return "" if card.monster_uses < MAX_MONSTER_USES else "monster_spent"


func _do_place_monster(p: int, action: Dictionary) -> void:
	state.players[p].monster = take_from_hand(p, int(action.card))
	emit("monster_placed", {"player": p})


func _check_monster(p: int, action: Dictionary) -> String:
	if config.numerals_only and not rules_of(p).drawn_monster:
		return "disabled"
	var monster := state.players[p].monster
	if state.phase == Phase.DRAW:
		return "wrong_phase"
	if monster == null:
		return "no_monster"
	if monster.monster_used:
		return "monster_used"
	if monster.monster_uses >= MAX_MONSTER_USES:
		return "monster_spent"
	return rules_of(p).check_monster(self, p, action)


func _do_monster(p: int, action: Dictionary) -> void:
	var rules := rules_of(p)
	var monster := state.players[p].monster
	monster.monster_uses += 1
	monster.monster_used = not rules.monster_repeats
	emit("monster_activated", {"player": p, "name": rules.monster_name, "uses": monster.monster_uses})
	rules.do_monster(self, p, action)


func _check_magic(p: int, action: Dictionary) -> String:
	var card := state.players[p].find_in_hand(int(action.get("card", -1)))
	if config.numerals_only and (card == null or not rules_of(p).drawn_magic.has(card.rank)):
		return "disabled"
	if card == null or not card.is_magic():
		return "bad_card"
	if card.locked:
		return "locked"
	if rules_of(p).magic_phase[card.rank] != state.phase:
		return "wrong_phase"
	return rules_of(p).check_magic(self, p, card, action)


func _do_magic(p: int, action: Dictionary) -> void:
	var rules := rules_of(p)
	var card := take_from_hand(p, int(action.card))
	emit("magic_cast", {"player": p, "name": rules.magic_name[card.rank], "cards": public([card], true)})
	if _can_react(opponent(p), card):
		state.pending = {"player": p, "card": card, "action": action.duplicate(true)}
		emit("reaction_opened", {"player": opponent(p)})
		return
	_resolve_magic(p, card, action)


func _resolve_magic(p: int, card: CardData, action: Dictionary) -> void:
	var spent: Array[CardData] = [card]
	spent.append_array(rules_of(p).do_magic(self, p, card, action))
	to_discard(spent)


func _check_react(p: int, action: Dictionary) -> String:
	var card := state.players[p].find_in_hand(int(action.get("card", -1)))
	return "" if card != null and reaction_cards(p).has(card) else "bad_card"


func _do_react(p: int, action: Dictionary) -> void:
	var pending := state.pending
	var card := take_from_hand(p, int(action.card))
	var spell: CardData = pending.card
	state.players[p].reactions += 1
	emit("magic_countered", {"player": p, "cards": public([card], true)})
	state.pending = {}
	var spent: Array[CardData] = [spell, card]
	to_discard(spent)


func _do_pass(_p: int, _action: Dictionary) -> void:
	var pending := state.pending
	state.pending = {}
	var spell: CardData = pending.card
	var cast: Dictionary = pending.action
	_resolve_magic(int(pending.player), spell, cast)


func _check_numeral(p: int) -> String:
	if config.numerals_only and not rules_of(p).drawn_numeral:
		return "disabled"
	if not rules_of(p).effects_ready:
		return "not_implemented"
	if state.phase != Phase.STRATEGY:
		return "wrong_phase"
	if not state.players[p].filled_slots().is_empty():
		return "field_not_empty"
	if state.players[p].vision_until >= state.turn:
		return "numeral_active"
	return "" if numeral_cards(p).size() == NUMERAL_CARDS else "missing_cards"


func _do_numeral(p: int) -> void:
	var rules := rules_of(p)
	var foe := state.players[opponent(p)]
	var cards := numeral_cards(p)
	for card in cards:
		state.players[p].hand.erase(card)
		card.revealed = true
	emit("numeral_cast", {"player": p, "name": rules.numeral_name, "cards": public(cards)})
	var returned: Array[CardData] = []
	for slot in foe.field:
		returned.append_array(slot.clear())
	var spent := _release_monster(opponent(p))
	if foe.monster != null:
		foe.monster.monster_uses = 0  # back in the hand it is a fresh joker (creator, 2027-01-01)
		returned.append(foe.monster)
		foe.monster = null
	foe.hand.append_array(returned)
	if not returned.is_empty():
		emit("cards_returned", {"player": opponent(p), "slot": -1, "cards": public(returned)})
	to_discard(spent)
	to_discard(cards)
	rules.do_numeral(self, p)
	_start_next_turn()


# ---------------------------------------------------------------- combat phase

func _check_select(p: int, action: Dictionary) -> String:
	if state.phase != Phase.COMBAT:
		return "wrong_phase"
	if not valid_slot(action.get("slot", -1)):
		return "bad_target"
	return "" if can_select(p) else "not_your_pick"


func _do_select(p: int, action: Dictionary) -> void:
	state.selection[p] = int(action.slot)
	emit("slot_selected", {"player": p, "slot": state.selection[p]})
	if state.selection[opponent(p)] != -1:
		_resolve_combat()


func _resolve_combat() -> void:
	var slots: Array[FieldSlot] = []
	var values: Array[int] = []
	for p in 2:
		slots.append(state.players[p].field[state.selection[p]])
		for card in slots[p].cards():
			card.revealed = true
		values.append(slots[p].combat_value())
	var won := -1
	if values[0] != values[1]:
		won = 0 if values[0] > values[1] else 1
		state.players[won].wins += 1
	state.combats += 1
	emit("combat_resolved", {"slots": state.selection.duplicate(), "values": values, "winner": won,
		"cards": [public(slots[0].cards()), public(slots[1].cards())]})
	state.selection = [-1, -1]
	var fought: Array[CardData] = slots[0].clear()
	fought.append_array(slots[1].clear())
	to_discard(fought)
	if won != -1 and state.players[won].wins >= WINS_PER_DISPUTE:
		_lose_life(opponent(won))
		if state.winner == -1:
			_start_next_turn()
	elif state.combats >= COMBATS_PER_PHASE or _fields_empty():
		_start_next_turn()


func _lose_life(p: int) -> void:
	state.players[p].lives -= 1
	emit("life_lost", {"player": p, "lives": state.players[p].lives})
	if state.players[p].lives <= 0:
		state.winner = opponent(p)
		emit("match_ended", {"winner": state.winner})


func _fields_empty() -> bool:
	return state.players[0].filled_slots().is_empty() and state.players[1].filled_slots().is_empty()


# ---------------------------------------------------------------- phases and turns

func _do_ready(p: int, action: Dictionary) -> void:
	state.players[p].ready = bool(action.get("value", true))
	emit("ready_changed", {"player": p, "ready": state.players[p].ready})
	if not (state.players[0].ready and state.players[1].ready):
		return
	if state.phase == Phase.COMBAT:
		_start_next_turn()
		return
	_enter_phase(Phase.STRATEGY if state.phase == Phase.DRAW else Phase.COMBAT)
	if state.phase == Phase.COMBAT and _fields_empty():
		_start_next_turn()


func _enter_phase(phase: MatchState.Phase) -> void:
	state.phase = phase
	state.selection = [-1, -1]
	state.combats = 0
	for ps in state.players:
		ps.ready = false
		ps.wins = 0
		ps.horizontal_bonus = 0
		ps.reactions = 0
	emit("phase_started", {"first_player": state.first_player})


## Ends the turn from any phase: a dispute, the last combat, both "Pronto" or a Magia Numeral.
func _start_next_turn() -> void:
	var leftovers: Array[CardData] = []
	for p in 2:
		for slot in state.players[p].field:
			leftovers.append_array(slot.clear())
		leftovers.append_array(_release_monster(p))
	if not leftovers.is_empty():
		emit("field_cleared", {"cards": public(leftovers, true)})
		to_discard(leftovers)
	state.turn += 1
	state.first_player = opponent(state.first_player)
	for ps in state.players:
		ps.draws = 0
		ps.discards = 0
		ps.protected_slots.clear()
		ps.spell_discards = [0, ps.spell_discards[0], ps.spell_discards[1]]
		ps.redirect_discard = false
		ps.hand_bonus = ps.next_hand_bonus
		ps.next_hand_bonus = 0
		for card in ps.hand:
			card.locked = false
			card.modifiers.clear()
	_enter_phase(Phase.DRAW)


## End-of-turn upkeep of the monster zone: a joker with all uses spent leaves it, any other is ready again.
func _release_monster(p: int) -> Array[CardData]:
	var out: Array[CardData] = []
	var monster := state.players[p].monster
	if monster == null:
		return out
	monster.monster_used = false
	if monster.monster_uses >= MAX_MONSTER_USES:
		state.players[p].monster = null
		out.append(monster)
	return out


func _burn_raging_hands() -> void:
	for p in 2:
		var ps := state.players[p]
		if ps.rage_until < state.turn:
			continue
		var burned: Array[CardData] = []
		for card in ps.hand:
			if card.is_plain_numeral() and card.value() > RAGE_LIMIT:
				burned.append(card)
		if burned.is_empty():
			continue
		for card in burned:
			ps.hand.erase(card)
		emit("cards_burned", {"player": p, "cards": public(burned, true)})
		to_discard(burned)


# ---------------------------------------------------------------- shared with scripts/characters

func emit(type: String, data: Dictionary) -> void:
	var event := {"type": type, "turn": state.turn, "phase": MatchState.PHASE_NAMES[state.phase]}
	event.merge(data)
	events.append(event)
	event_emitted.emit(event)


## Card list for an event. A hidden card carries only its id, so no event leaks hidden information.
func public(cards: Array, face_up := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for card: CardData in cards:
		out.append({"id": card.id, "label": card.label() if face_up or card.revealed else ""})
	return out


func valid_slot(slot: Variant) -> bool:
	return int(slot) >= 0 and int(slot) < 3


## Ids in action.cards as ints (numbers read from a JSON replay arrive as floats).
func card_ids(action: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id in action.get("cards", []):
		out.append(int(id))
	return out


func take_from_hand(p: int, id: int) -> CardData:
	var card := state.players[p].find_in_hand(id)
	state.players[p].hand.erase(card)
	return card


func take_top(count: int) -> Array[CardData]:
	var out: Array[CardData] = []
	for i in mini(count, state.deck.size()):
		out.append(state.deck.pop_back())
	return out


func to_discard(cards: Array[CardData]) -> void:
	if cards.is_empty():
		return
	for card in cards:
		card.reset()
	state.discard.append_array(cards)
	if config.auto_shuffle and state.discard.size() >= AUTO_SHUFFLE_AT:
		_return_to_deck(floori(state.discard.size() / 2.0))


func recycle_discard() -> void:
	_return_to_deck(state.discard.size())


func _return_to_deck(count: int) -> void:
	if count == 0:
		return
	shuffle(state.discard)
	for i in count:
		state.deck.append(state.discard.pop_back())
	shuffle(state.deck)
	emit("deck_reshuffled", {"count": count})


## Array.shuffle() ignores our seed, so replays need their own Fisher-Yates.
func shuffle(cards: Array[CardData]) -> void:
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := cards[i]
		cards[i] = cards[j]
		cards[j] = swap


## A card whose value the table already knows enters the field face up.
func _face_up_if_known(card: CardData) -> void:
	if card.transformed > 0:
		card.revealed = true
