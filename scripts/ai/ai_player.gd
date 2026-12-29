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
	"mosqueteiro_numeral_min": 3,   # Magic Numeral: minimum counted discards in the last 3 turns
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
		"anjo": action = _step("Bênção Divina", _cast_if_legal(CardData.JACK, {}))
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
	# A raw ace needs a numeral to become something, and a joker needs the monster zone free: a full hand without them is stuck.
	var rules := engine.rules_of(player)
	var joker_ok := rules.effects_ready and _me.monster == null and (not engine.config.numerals_only or rules.drawn_monster)
	var playable := _me.hand.any(func(c: CardData) -> bool: return c.is_numeral() or (joker_ok and c.is_joker()))
	var worst: CardData = _lowest(hidden, func(c: CardData) -> float: return _priority(c, _me))
	if playable and _priority(worst, _me) >= int(profile.discard_below):
		return {}
	var action := {"type": "discard", "cards": [worst.id]}
	return action if _legal(action) else {}


# ---------------------------------------------------------------- strategy phase

func _decide_strategy() -> Dictionary:
	# The horizontal unlocked by Tiro de Cobertura goes down before anything else can spend its card.
	if _me.character == "mosqueteiro" and _me.horizontal_bonus > 0 and _me.horizontal_count() < engine.max_horizontals(player):
		var extra := _place_horizontal()
		if not extra.is_empty():
			return _step("place horizontal", extra)
	var action := _step("transform ace", _transform_ace())
	if action.is_empty():
		action = _step("Magia Numeral", _cast_numeral())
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


func _cast_numeral() -> Dictionary:
	if _me.character == "mosqueteiro" and _spell_discard_sum() < int(profile.mosqueteiro_numeral_min):
		return {}
	var action := {"type": "numeral"}
	return action if _legal(action) else {}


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
	if not engine.rules_of(player).effects_ready:
		return {}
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
		"mosqueteiro": action = _monster_mosqueteiro(saving)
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


func _monster_mosqueteiro(saving: bool) -> Dictionary:
	if engine.state.phase != MatchState.Phase.STRATEGY:
		return {}  # J and Q are strategy spells and the effect ends with the turn
	var holds_spell := false
	for card in _me.hand:
		if card.rank == CardData.JACK or card.rank == CardData.QUEEN:
			holds_spell = true
			break
	if not holds_spell or _foe.hand.is_empty():
		return {}
	if saving and _foe.hand.size() < 2:
		return {}
	return {"type": "monster"}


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
		"mosqueteiro":
			var action := _covering_fire()
			return action if not action.is_empty() else _revealing_burst()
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
	var missing := int(profile.min_main_cards) - _me.filled_slots().size()
	if missing > 0 and _me.hand.filter(func(c: CardData) -> bool: return c.is_numeral()).size() <= missing:
		return {}
	return _cast_if_legal(CardData.KING, {})


## Tiro de Cobertura: discards one card and raises the horizontal limit, only when the extra horizontal is usable.
func _covering_fire() -> Dictionary:
	if _me.horizontal_count() < engine.max_horizontals(player) or _me.filled_slots().is_empty():
		return {}
	var spell := _first_card(CardData.JACK)
	if spell == null:
		return {}
	if _me.redirect_discard:
		if _foe.hand.is_empty():
			return {}
		var remaining: Array[CardData] = []
		for card in _me.hand:
			if card.id != spell.id:
				remaining.append(card)
		if not _can_place_extra(remaining):
			return {}
		var ids: Array[int] = []
		for card in _foe.hand:
			ids.append(card.id)
		var target := int(_pick(ids))
		return _cast_if_legal(CardData.JACK, {"cards": [target]})
	var candidates := _mosqueteiro_candidates(spell)
	while not candidates.is_empty():
		var worst: CardData = _lowest(candidates, func(c: CardData) -> float: return _priority(c, _me))
		candidates.erase(worst)
		var left: Array[CardData] = []
		for card in _me.hand:
			if card.id != spell.id and card.id != worst.id:
				left.append(card)
		if _can_place_extra(left):
			return _cast_if_legal(CardData.JACK, {"cards": [worst.id]})
	return {}


## True when the hand left after the spell still plays a horizontal by the usual rule.
func _can_place_extra(hand: Array[CardData]) -> bool:
	if hand.is_empty() or hand.size() - 1 < int(profile.min_hand_after_extra):
		return false
	# Casting the spell counts one discard towards the Magia Numeral.
	return not _extra_candidates(hand, 1).is_empty()


## Rajada Reveladora: discards 1 to 3 cards and reveals that many hidden opposing cards.
func _revealing_burst() -> Dictionary:
	var spell := _first_card(CardData.QUEEN)
	if spell == null:
		return {}
	var discard_ids: Array[int] = []
	if _me.redirect_discard:
		if _foe.hand.is_empty():
			return {}
		var ids: Array[int] = []
		for card in _foe.hand:
			ids.append(card.id)
		discard_ids = _pick_many(ids, 3)
	else:
		var candidates := _mosqueteiro_candidates(spell)
		var limit := mini(3, mini(candidates.size(),
			_me.hand.size() - 1 - int(profile.min_hand_after_extra)))
		if limit <= 0:
			return {}
		for i in limit:
			var worst: CardData = _lowest(candidates, func(c: CardData) -> float: return _priority(c, _me))
			candidates.erase(worst)
			discard_ids.append(worst.id)
	var pool: Array[int] = []
	for id in _hidden_foe_ids():
		if not discard_ids.has(id):
			pool.append(id)
	var reveal_ids := _pick_many(pool, discard_ids.size())
	return _cast_if_legal(CardData.QUEEN, {"cards": discard_ids, "reveals": reveal_ids})


func _mosqueteiro_candidates(spell: CardData) -> Array[CardData]:
	var out: Array[CardData] = []
	var saved := _reserved_numerals()
	var empty := 3 - _me.filled_slots().size()
	var field_cards := _me.hand.filter(func(c: CardData) -> bool: return c.is_numeral() or c.is_raw_ace())
	var keep_field_cards := field_cards.size() <= empty
	for card in _me.hand:
		if card.id == spell.id or saved.has(card):
			continue
		if keep_field_cards and (card.is_numeral() or card.is_raw_ace()):
			continue
		out.append(card)
	return out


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
	var forced := below_minimum or (_me.character in ["besta", "mago"] and _life_delta() < 0)
	if _me.character == "mosqueteiro" and not _mosqueteiro_numeral_worth():
		forced = true
	if cards.is_empty() and forced:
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
		"mosqueteiro": action = _step("Tiro Certeiro", _steady_shot())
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


## Tiro Certeiro: weakens a random card of an unprotected opposing slot.
func _steady_shot() -> Dictionary:
	if _me.spell_discards[0] + _me.spell_discards[1] <= 0:
		return {}
	var foe := engine.opponent(player)
	var ids: Array[int] = []
	for i in 3:
		if engine.is_protected(foe, i):
			continue
		for card in _foe.field[i].cards():
			ids.append(card.id)
	if ids.is_empty():
		return {}
	return _cast_if_legal(CardData.KING, {"target": int(_pick(ids))})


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
	if not Characters.get_rules(owner.character).effects_ready and (card.is_joker() or card.is_magic()):
		return 0
	if card.is_joker():
		if engine.config.numerals_only and not Characters.get_rules(owner.character).drawn_monster:
			return 0
		return 100
	if card.rank == CardData.ACE:
		return 90
	if card.value() == Characters.get_rules(owner.character).numeral_value \
			and (not engine.config.numerals_only or Characters.get_rules(owner.character).drawn_numeral):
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
	var saved := _reserved_numerals()
	return _me.hand.filter(func(c: CardData) -> bool: return c.is_numeral() and not saved.has(c))


func _reserved_numerals(cards: Array[CardData] = [], extra_discards: int = 0) -> Array[CardData]:
	var saved: Array[CardData] = engine.numeral_cards(player) if cards.is_empty() else _numeral_cards_in(cards)
	if saved.size() < int(profile.numeral_reserve_at) or not engine.rules_of(player).effects_ready:
		saved.clear()
	elif _me.character == "mosqueteiro" and _spell_discard_sum() + extra_discards < int(profile.mosqueteiro_numeral_min):
		saved.clear()
	return saved


func _numeral_cards_in(cards: Array[CardData]) -> Array[CardData]:
	var out: Array[CardData] = []
	var value := engine.rules_of(player).numeral_value
	for card in cards:
		if out.size() < MatchEngine.NUMERAL_CARDS and card.is_numeral() and card.value() == value:
			out.append(card)
	return out


func _mosqueteiro_numeral_worth() -> bool:
	return _spell_discard_sum() >= int(profile.mosqueteiro_numeral_min)


func _spell_discard_sum() -> int:
	return _me.spell_discards[0] + _me.spell_discards[1] + _me.spell_discards[2]


## Hidden free numerals: showing a card first would tell the opponent what the horizontal is worth.
func _extra_candidates(cards: Array[CardData] = [], extra_discards: int = 0) -> Array:
	if cards.is_empty():
		return _free_numerals().filter(func(c: CardData) -> bool: return not c.revealed)
	var saved := _reserved_numerals(cards, extra_discards)
	var out: Array[CardData] = []
	for card in cards:
		if card.is_numeral() and not saved.has(card) and not card.revealed:
			out.append(card)
	return out


func _first_card(rank: int) -> CardData:
	for card in _me.hand:
		if card.rank == rank:
			return card
	return null


func _hidden_foe_ids() -> Array[int]:
	var out: Array[int] = []
	for card in _foe.hand:
		if not card.revealed:
			out.append(card.id)
	for slot in _foe.field:
		for card in slot.cards():
			if not card.revealed:
				out.append(card.id)
	return out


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


func _pick_many(items: Array[int], count: int) -> Array[int]:
	var pool: Array[int] = []
	pool.append_array(items)
	var out: Array[int] = []
	for i in mini(count, pool.size()):
		var chosen := int(_pick(pool))
		out.append(chosen)
		pool.erase(chosen)
	return out


func _highest(items: Array, score: Callable) -> Variant:
	return items.reduce(func(best: Variant, item: Variant) -> Variant:
		return item if score.call(item) > score.call(best) else best)


func _lowest(items: Array, score: Callable) -> Variant:
	return items.reduce(func(best: Variant, item: Variant) -> Variant:
		return item if score.call(item) < score.call(best) else best)
