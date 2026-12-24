class_name AiPlayer
extends RefCounted
## Decides one action at a time, ported from the original game's AI (docs/GDD.md §13.1).
##
## It only looks at what a human in its seat could see: its own cards, the discard pile, revealed cards and how
## many hidden cards exist. tests/run_tests.gd swaps the hidden cards and checks that the decision stays the same.

const Phase := MatchState.Phase

## Every number the decisions depend on. The debug lab can override any of them per player.
const DEFAULT_PROFILE := {
	"numeral_reserve_at": 2,        # matching cards needed before they are saved for the Magia Numeral
	"min_main_cards": 2,            # main cards it insists on placing, even giving up the Magia Numeral
	"min_hand_after_extra": 2,      # cards kept in hand when adding horizontals
	"discard_below": 5,             # discards cards with a priority under this value
	"threat_value": 9,              # revealed opposing slot that may make it save cards
	"hold_back_chance": 0.4,        # chance of saving cards against that threat
	"hold_back_chance_ahead": 0.65, # same, when ahead by 2 or more lives
	"mago_monster_min_value": 8,    # lowest revealed value worth copying
	"mago_last_use_min_gain": 5,    # gain that justifies the last monster use while not losing
	"last_use_min_value": 7,        # card value that justifies the last monster use (Besta and Anjo)
	"mago_discard_priority": 80,    # revealed card priority worth discarding with Revelação Forçada
	"steal_below": 6,               # Roubo Brutal: only gives away a card weaker than this
	"steal_below_losing": 9,        # same, when behind in lives
	"counter_chance": 0.75,         # chance of answering a known slot with the cheapest winning one
	"variety_chance": 0.2,          # chance of picking the second best slot
	"variety_max_gap": 0.25,        # largest win-chance gap in which that variety is acceptable
	"reaction_chance": 0.5,         # chance of reacting to an announced spell
}

var engine: MatchEngine
var player: int
var profile := DEFAULT_PROFILE.duplicate()
var rng := RandomNumberGenerator.new()
## Named checks of the last decision: {name, matched, detail}. Read by the debug lab.
var trace: Array[Dictionary] = []

var _me: PlayerState
var _foe: PlayerState


func _init(match_engine: MatchEngine, player_index: int, overrides := {}) -> void:
	engine = match_engine
	player = player_index
	_me = engine.state.players[player]
	_foe = engine.state.players[engine.opponent(player)]
	rng.seed = hash([engine.config.rng_seed, player])
	for key in overrides:
		if not profile.has(key):
			push_error("unknown AI profile key: %s" % key)
		profile[key] = overrides[key]


## Next action for this player, or {} when there is nothing to do until the opponent acts.
func decide() -> Dictionary:
	trace.clear()
	if not engine.state.pending.is_empty():
		return _decide_reaction()
	var action := {}
	match engine.state.phase:
		Phase.DRAW: action = _decide_draw()
		Phase.STRATEGY: action = _decide_strategy()
		Phase.COMBAT: action = _decide_combat()
	if action.is_empty() and engine.state.phase != Phase.COMBAT and not _me.ready:
		action = {"type": "ready", "value": true}
	if not action.is_empty():
		action.player = player
	return action


## Answer to a spell waiting for this player: react with one of the matching cards or pass.
func _decide_reaction() -> Dictionary:
	var pending: Dictionary = engine.state.pending
	if int(pending.player) == player:
		return {}
	var cards := engine.reaction_cards(player)
	if cards.is_empty() or rng.randf() >= float(profile.reaction_chance):
		return {"type": "pass", "player": player}
	var card: CardData = cards[rng.randi_range(0, cards.size() - 1)]
	return {"type": "react", "player": player, "card": card.id}


# ---------------------------------------------------------------- draw phase

func _decide_draw() -> Dictionary:
	var action := {}
	match _me.character:
		"anjo": action = _step("Benção Divina", _cast_if_legal(CardData.JACK, {}))
		"besta": action = _step("Recuperação Selvagem", _recover())
	if action.is_empty():
		action = _step("discard weak card", _discard_weak())
	if action.is_empty():
		var draw := {"type": "draw", "count": _me.hand_limit() - _me.hand.size()}
		action = _step("draw", draw if _legal(draw) else {})
	return action


func _recover() -> Dictionary:
	var pile := engine.state.discard.filter(func(c: CardData) -> bool: return c.is_plain_numeral())
	pile.sort_custom(func(a: CardData, b: CardData) -> bool: return _priority(a, _me) > _priority(b, _me))
	return _cast_if_legal(CardData.JACK, {"cards": pile.slice(0, 2).map(func(c: CardData) -> int: return c.id)})


func _discard_weak() -> Dictionary:
	if _me.hand.size() < _me.hand_limit():
		return {}
	var hidden := _me.hand.filter(func(c: CardData) -> bool: return not c.revealed)
	if hidden.is_empty():
		return {}
	var playable := _me.hand.any(func(c: CardData) -> bool: return c.is_raw_ace() or c.is_numeral() or c.is_joker())
	var worst: CardData = _lowest(hidden, func(c: CardData) -> float: return _priority(c, _me))
	if playable and _priority(worst, _me) >= int(profile.discard_below):
		return {}
	var action := {"type": "discard", "cards": [worst.id]}
	return action if _legal(action) else {}


# ---------------------------------------------------------------- strategy phase

func _decide_strategy() -> Dictionary:
	var action := _step("transform ace", _transform_ace())
	if action.is_empty():
		action = _step("Magia Numeral", {"type": "numeral"} if _legal({"type": "numeral"}) else {})
	if action.is_empty():
		action = _step("monster effect", _use_monster())
	if action.is_empty():
		action = _step("place monster", _place_monster())
	if action.is_empty():
		action = _step("strategy spell", _strategy_magic())
	if action.is_empty():
		action = _step("place horizontal", _place_horizontal())
	if action.is_empty():
		action = _step("place main card", _place_main())
	return action


func _transform_ace() -> Dictionary:
	var ace: CardData = null
	for card in _me.hand:
		if card.is_raw_ace():
			ace = card
			break
	var numerals := _me.hand.filter(func(c: CardData) -> bool: return c.is_numeral())
	if ace == null or numerals.is_empty():
		return {}
	var target: CardData = _highest(numerals, func(c: CardData) -> float: return c.value())
	var matching := engine.numeral_cards(player)
	if not matching.is_empty() and matching.size() < MatchEngine.NUMERAL_CARDS and _me.vision_until < engine.state.turn:
		target = matching[0]
	return {"type": "ace", "card": ace.id, "target": target.id}


func _place_monster() -> Dictionary:
	for card in _me.hand:
		var action := {"type": "place_monster", "card": card.id}
		if _legal(action):
			return action
	return {}


## The last use is saved unless it is losing or the gain is high.
func _use_monster() -> Dictionary:
	if _me.monster == null or _me.monster.monster_used:
		return {}
	var saving := _me.monster.monster_uses >= MatchEngine.MAX_MONSTER_USES - 1 and _life_delta() >= 0
	var action := {}
	match _me.character:
		"mago": action = _monster_mago(saving)
		"besta": action = _monster_besta(saving)
		"anjo": action = _monster_anjo(saving)
	return action if not action.is_empty() and _legal(action) else {}


func _monster_mago(saving: bool) -> Dictionary:
	var own := _me.filled_slots().filter(func(i: int) -> bool: return _me.field[i].main.is_plain_numeral())
	var source := {}
	var best := 0
	for owner in 2:
		for i in 3:
			var slot := engine.state.players[owner].field[i]
			if slot.is_revealed() and slot.main.value() > best:
				best = slot.main.value()
				source = {"source_player": owner, "source_slot": i}
	if own.is_empty() or best < int(profile.mago_monster_min_value):
		return {}
	var worst: int = _lowest(own, func(i: int) -> float: return _me.field[i].main.value())
	var gain := best - _me.field[worst].main.value()
	if gain <= 0 or (saving and gain < int(profile.mago_last_use_min_gain)):
		return {}
	return source.merged({"type": "monster", "slot": worst})


func _monster_besta(saving: bool) -> Dictionary:
	var action := {}
	var best := 0
	for i in 3:
		for card in _me.field[i].cards():
			if card.value() > best:
				best = card.value()
				action = {"type": "monster", "slot": i, "target": card.id}
	return {} if saving and best < int(profile.last_use_min_value) else action


func _monster_anjo(saving: bool) -> Dictionary:
	var open := _me.filled_slots().filter(func(i: int) -> bool: return not engine.is_protected(player, i))
	if open.is_empty():
		return {}
	var best: int = _highest(open, func(i: int) -> float: return _me.field[i].main.value())
	# The original spends the last use freely against Mago and Besta, whose spells target the field.
	var worth_it := _foe.character in ["mago", "besta"] or _me.field[best].main.value() >= int(profile.last_use_min_value)
	return {} if saving and not worth_it else {"type": "monster", "slot": best}


func _strategy_magic() -> Dictionary:
	match _me.character:
		"mago":
			var action := _force_reveal()
			return action if not action.is_empty() else _arcane_exchange()
		"besta":
			return _predatory_exchange()
		"anjo":
			var action := _celestial_vision()
			return action if not action.is_empty() else _angelic_boost()
	return {}


func _force_reveal() -> Dictionary:
	var shown := _foe.hand.filter(func(c: CardData) -> bool: return c.revealed)
	var hidden := _foe.hand.filter(func(c: CardData) -> bool: return not c.revealed)
	var target: CardData = null
	if not shown.is_empty():
		target = _highest(shown, func(c: CardData) -> float: return _priority(c, _foe))
	if target == null or _priority(target, _foe) < int(profile.mago_discard_priority):
		if not hidden.is_empty():
			target = _pick(hidden)
	return _cast_if_legal(CardData.JACK, {"target": target.id}) if target != null else {}


func _arcane_exchange() -> Dictionary:
	var own := _me.filled_slots()
	var numerals := _free_numerals()
	if own.is_empty() or numerals.is_empty():
		return {}
	var best: CardData = _highest(numerals, func(c: CardData) -> float: return c.value())
	var worst: int = _lowest(own, func(i: int) -> float: return _me.field[i].main.value())
	if best.value() <= _me.field[worst].main.value():
		return {}
	return _cast_if_legal(CardData.QUEEN, {"target_player": player, "slot": worst, "numeral": best.id})


## Upgrades its own weakest slot, or ruins the opponent's best revealed one.
func _predatory_exchange() -> Dictionary:
	var pile := engine.state.discard.filter(func(c: CardData) -> bool: return c.is_plain_numeral())
	if pile.is_empty():
		return {}
	var own := _me.filled_slots()
	if not own.is_empty():
		var best: CardData = _highest(pile, func(c: CardData) -> float: return c.value())
		var worst: int = _lowest(own, func(i: int) -> float: return _me.field[i].main.value())
		if best.value() > _me.field[worst].main.value():
			return _cast_if_legal(CardData.QUEEN, {"target_player": player, "slot": worst, "numeral": best.id})
	var foe := engine.opponent(player)
	var targets := _foe.filled_slots().filter(func(i: int) -> bool:
		return _foe.field[i].is_revealed() and not engine.is_protected(foe, i))
	if targets.is_empty():
		return {}
	var target: int = _highest(targets, func(i: int) -> float: return _foe.field[i].main.value())
	var junk: CardData = _lowest(pile, func(c: CardData) -> float: return c.value())
	if _foe.field[target].main.value() <= junk.value():
		return {}
	return _cast_if_legal(CardData.QUEEN, {"target_player": foe, "slot": target, "numeral": junk.id})


func _celestial_vision() -> Dictionary:
	for i in 3:
		var action := _cast_if_legal(CardData.QUEEN, {"slot": i})
		if not action.is_empty():
			return action
	for card in _foe.hand:
		if not card.revealed:
			return _cast_if_legal(CardData.QUEEN, {"target": card.id})
	return {}


## Only when the horizontals already allowed were used and there is another one to place.
func _angelic_boost() -> Dictionary:
	if _me.horizontal_count() < engine.max_horizontals(player) or _me.filled_slots().is_empty():
		return {}
	if _extra_candidates().is_empty() or _me.hand.size() - 2 < int(profile.min_hand_after_extra):
		return {}
	return _cast_if_legal(CardData.KING, {})


func _place_horizontal() -> Dictionary:
	var filled := _me.filled_slots()
	var cards := _extra_candidates()
	if filled.is_empty() or cards.is_empty() or _me.hand.size() - 1 < int(profile.min_hand_after_extra):
		return {}
	var slot: int = _lowest(filled, func(i: int) -> float: return _me.field[i].horizontals.size())
	# Against Mago the horizontal is likely to be destroyed, so it spends the weakest one.
	var value := func(c: CardData) -> float: return c.value()
	var card: CardData = _lowest(cards, value) if _foe.character == "mago" else _highest(cards, value)
	var action := {"type": "play", "card": card.id, "slot": slot, "horizontal": true}
	return action if _legal(action) else {}


func _place_main() -> Dictionary:
	var placed := _me.filled_slots().size()
	if placed == 3:
		return {}
	var below_minimum := placed < int(profile.min_main_cards)
	if not below_minimum and _holds_back():
		return {}
	var cards := _free_numerals()
	if cards.is_empty() and (below_minimum or (_me.character in ["besta", "mago"] and _life_delta() < 0)):
		cards = _me.hand.filter(func(c: CardData) -> bool: return c.is_numeral())
	if cards.is_empty():
		return {}
	var card: CardData = _highest(cards, func(c: CardData) -> float: return c.value())
	for i in 3:
		if _me.field[i].is_empty():
			return {"type": "play", "card": card.id, "slot": i, "horizontal": false}
	return {}


## Saves cards for the next turn when a strong opposing slot is already visible.
func _holds_back() -> bool:
	var threatened := false
	for slot in _foe.field:
		threatened = threatened or (slot.is_revealed() and _visible_value(slot) >= int(profile.threat_value))
	if not threatened or _life_delta() < 0:
		return false
	return rng.randf() < float(profile.hold_back_chance_ahead if _life_delta() >= 2 else profile.hold_back_chance)


# ---------------------------------------------------------------- combat phase

func _decide_combat() -> Dictionary:
	var action := {}
	match _me.character:
		"mago": action = _step("Destruição de Reforço", _destroy_reinforcement())
		"besta": action = _step("Roubo Brutal", _brutal_steal())
	if action.is_empty():
		action = _step("monster effect", _use_monster())
	if action.is_empty() and engine.can_select(player):
		action = _step("select slot", {"type": "select", "slot": _pick_slot()})
	return action


func _destroy_reinforcement() -> Dictionary:
	var foe := engine.opponent(player)
	var targets := _foe.filled_slots().filter(func(i: int) -> bool:
		return _foe.field[i].is_reinforced() and not engine.is_protected(foe, i))
	if targets.is_empty():
		return {}
	var known := func(i: int) -> float:
		return _foe.field[i].horizontals.reduce(func(sum: int, c: CardData) -> int:
			return sum + (c.value() if c.revealed else 0), 0)
	var best: int = _highest(targets, known)
	if known.call(best) == 0:
		best = _pick(targets)
	return _cast_if_legal(CardData.KING, {"slot": best})


## Blind trade: gives away its weakest hidden card for a random hidden one.
func _brutal_steal() -> Dictionary:
	var foe := engine.opponent(player)
	var own := _me.filled_slots().filter(func(i: int) -> bool: return not _me.field[i].is_revealed())
	var targets := _foe.filled_slots().filter(func(i: int) -> bool:
		return not _foe.field[i].is_revealed() and not engine.is_protected(foe, i))
	if own.is_empty() or targets.is_empty():
		return {}
	var worst: int = _lowest(own, func(i: int) -> float: return _me.field[i].main.value())
	if _me.field[worst].main.value() >= int(profile.steal_below_losing if _life_delta() < 0 else profile.steal_below):
		return {}
	return _cast_if_legal(CardData.KING, {"slot": worst, "target_slot": _pick(targets)})


func _pick_slot() -> int:
	var automatic := engine.automatic_slot(player)
	if automatic != -1:
		return automatic
	var filled := _me.filled_slots()
	var value := func(i: int) -> float: return _me.field[i].combat_value()
	var picked := engine.state.selection[engine.opponent(player)]
	if picked != -1 and rng.randf() < float(profile.counter_chance):
		var slot := _foe.field[picked]
		if slot.is_empty() or slot.is_revealed():
			var known := _visible_value(slot)
			var winning := filled.filter(func(i: int) -> bool: return value.call(i) > known)
			if not winning.is_empty():
				return _lowest(winning, value)
	var chances := {}
	var unseen := unseen_values()
	for i in filled:
		chances[i] = _win_chance(_me.field[i].combat_value(), unseen)
	# Equivalent chances: spends the weaker slot first.
	filled.sort_custom(func(a: int, b: int) -> bool:
		if absf(chances[a] - chances[b]) >= 0.03:
			return chances[a] > chances[b]
		return value.call(a) < value.call(b))
	if chances[filled[0]] - chances[filled[1]] < float(profile.variety_max_gap) and rng.randf() < float(profile.variety_chance):
		return filled[1]
	return filled[0]


## Values the opponent's hidden cards may have: the 36 numerals minus the ones this player can see.
func unseen_values() -> Array[int]:
	var seen: Array[CardData] = _me.hand.duplicate()
	seen.append_array(engine.state.discard)
	for slot in _me.field:
		seen.append_array(slot.cards())
	seen.append_array(_foe.hand.filter(func(c: CardData) -> bool: return c.revealed))
	for slot in _foe.field:
		seen.append_array(slot.cards().filter(func(c: CardData) -> bool: return c.revealed))
	var out: Array[int] = []
	for rank in range(2, 11):
		var left := 4 - seen.filter(func(c: CardData) -> bool: return c.rank == rank).size()
		for i in left:
			out.append(rank)
	return out


func _win_chance(value: int, against: Array[int]) -> float:
	if against.is_empty():
		return 0.5
	var points := 0.0
	for other in against:
		points += 1.0 if value > other else (0.5 if value == other else 0.0)
	return points / against.size()


# ---------------------------------------------------------------- helpers

## How much `owner` wants to keep a card.
func _priority(card: CardData, owner: PlayerState) -> int:
	if card.is_joker():
		return 100
	if card.rank == CardData.ACE:
		return 90
	if card.value() == Characters.get_rules(owner.character).numeral_value:
		return 88
	return 80 if card.is_magic() else card.value()


func _life_delta() -> int:
	return _me.lives - _foe.lives


## Combat value of an opposing slot counting only what is revealed.
func _visible_value(slot: FieldSlot) -> int:
	if slot.is_empty():
		return FieldSlot.EMPTY_VALUE
	return slot.cards().reduce(func(sum: int, c: CardData) -> int:
		return sum + (c.combat_value() if c.revealed else 0), 0)


## Numerals of the hand that are not being saved for the Magia Numeral.
func _free_numerals() -> Array:
	var saved := engine.numeral_cards(player)
	if saved.size() < int(profile.numeral_reserve_at):
		saved.clear()
	return _me.hand.filter(func(c: CardData) -> bool: return c.is_numeral() and not saved.has(c))


## Hidden free numerals: showing a card first would tell the opponent what the horizontal is worth.
func _extra_candidates() -> Array:
	return _free_numerals().filter(func(c: CardData) -> bool: return not c.revealed)


func _cast_if_legal(rank: int, targets: Dictionary) -> Dictionary:
	for card in _me.hand:
		if card.rank == rank:
			var action := targets.merged({"type": "magic", "card": card.id})
			if _legal(action):
				return action
	return {}


func _legal(action: Dictionary) -> bool:
	return engine.check(action.merged({"player": player})) == ""


func _step(name: String, action: Dictionary) -> Dictionary:
	trace.append({"name": name, "matched": not action.is_empty()})
	return action


func _pick(items: Array) -> Variant:
	return items[rng.randi_range(0, items.size() - 1)]


func _highest(items: Array, score: Callable) -> Variant:
	return items.reduce(func(best: Variant, item: Variant) -> Variant:
		return item if score.call(item) > score.call(best) else best)


func _lowest(items: Array, score: Callable) -> Variant:
	return items.reduce(func(best: Variant, item: Variant) -> Variant:
		return item if score.call(item) < score.call(best) else best)
