extends SceneTree
## Headless rule tests, one function per GDD section: every func starting with "test_" runs.

const Phase := MatchState.Phase
const PAIRS := [["mago", "besta"], ["besta", "mago"], ["mago", "anjo"], ["anjo", "mago"], ["besta", "anjo"],
	["anjo", "besta"], ["mago", "mosqueteiro"], ["mosqueteiro", "mago"], ["besta", "mosqueteiro"],
	["mosqueteiro", "besta"], ["anjo", "mosqueteiro"], ["mosqueteiro", "anjo"]]
const AI_GAMES := 40
const RANDOM_GAMES := 25

var passed := 0
var failed := 0
var current := ""


## A script error aborts only the running test, so without this a broken test would look green.
class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if not (_code + _rationale).contains("ConfigFile parse error at %s" % STATS_FILE):  # broken on purpose
			count += 1


func _init() -> void:
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	for method in get_method_list():
		if method.name.begins_with("test_"):
			current = method.name
			call(method.name)
	print("\n%d passed, %d failed, %d script error(s)" % [passed, failed, errors.count])
	quit(1 if failed > 0 or errors.count > 0 or passed == 0 else 0)


func ok(condition: bool, what: String, info: Variant = "") -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("FAIL %s: %s %s" % [current, what, info])


func setup(a: String, b: String, scenario := {}, options := {}) -> MatchEngine:
	var data := {"characters": [a, b], "seed": 7}
	data.merge(options)
	var e := MatchEngine.new(MatchConfig.from_dict(data))
	if not scenario.is_empty():
		var error := Scenario.apply(e, scenario)
		ok(error == "", "scenario is valid", error)
	return e


func act(e: MatchEngine, p: int, type: String, fields := {}) -> String:
	return e.apply(fields.merged({"type": type, "player": p}))


## Id of the n-th card of a hand.
func hand(e: MatchEngine, p: int, n := 0) -> int:
	return e.state.players[p].hand[n].id


## Id of the first card of `rank` in a hand, or -1.
func hand_rank(e: MatchEngine, p: int, rank: int) -> int:
	for card in e.state.players[p].hand:
		if card.rank == rank:
			return card.id
	return -1


func labels(cards: Array) -> Array:
	return cards.map(func(c: CardData) -> String: return CardData.LETTERS.get(c.rank, str(c.rank)))


func fight(e: MatchEngine, a: int, b: int) -> void:
	var picks := [a, b]
	var first := e.state.first_player
	ok(act(e, first, "select", {"slot": picks[first]}) == "", "first pick")
	ok(act(e, 1 - first, "select", {"slot": picks[1 - first]}) == "", "second pick")


func last_event(e: MatchEngine, type: String) -> Dictionary:
	for i in range(e.events.size() - 1, -1, -1):
		if e.events[i].type == type:
			return e.events[i]
	return {}


# ---------------------------------------------------------------- §2 and §3

func test_decks_and_setup() -> void:
	for data in [["common", true, 54, 2], ["common", false, 52, 0], ["thematic", true, 62, 4], ["thematic", false, 62, 0]]:
		var e := setup("mago", "besta", {}, {"deck": data[0], "monster_cards": data[1]})
		var cards := e.state.all_cards()
		ok(cards.size() == data[2], "deck size", data)
		ok(cards.filter(func(c: CardData) -> bool: return c.is_joker()).size() == data[3], "jokers", data)
	var e := setup("mago", "besta")
	ok(e.state.players[0].hand.size() == 8 and e.state.players[1].hand.size() == 8, "8 cards each")
	ok(e.state.players[0].lives == 3 and e.state.phase == Phase.DRAW and e.state.first_player == 0, "initial state")


func test_besta_jack_drawn() -> void:
	var e := setup("besta", "mago",
		{"phase": "draw", "discard": ["9", "8"], "players": [{"hand": ["J"]}, {}]},
		{"numerals_only": true})
	var targets := e.state.discard.map(func(c: CardData) -> int: return c.id)
	ok(act(e, 0, "magic", {"card": hand(e, 0), "cards": targets}) == "", "Besta's drawn Jack recovers two numerals")
	var delivered := e.state.players[0].hand
	ok(delivered.size() == 2 and delivered.all(func(c: CardData) -> bool: return c.revealed),
		"both recovered numerals arrive revealed")
	var delivered_labels := labels(delivered)
	delivered_labels.sort()
	ok(delivered_labels == ["8", "9"], "the two recovered cards are the discarded numerals", delivered_labels)
	ok(labels(e.state.discard) == ["J"], "the discard holds only the played Jack", labels(e.state.discard))
	var events := e.events.filter(func(ev: Dictionary) -> bool: return ev.get("type", "") == "cards_recovered")
	ok(events.size() == 1 and events[0]["cards"].size() == 2, "cards_recovered reports two cards")

	e = setup("besta", "mago",
		{"phase": "draw", "discard": ["7"], "players": [{"hand": ["J"]}, {}]},
		{"numerals_only": true})
	var numeral := e.state.discard[0].id
	ok(act(e, 0, "magic", {"card": hand(e, 0), "cards": [numeral]}) == "", "Besta's drawn Jack recovers one numeral")
	ok(labels(e.state.players[0].hand) == ["7"] and e.state.players[0].hand[0].revealed,
		"the single recovered numeral arrives revealed")
	ok(labels(e.state.discard) == ["J"], "the discard holds only the played Jack", labels(e.state.discard))
	events = e.events.filter(func(ev: Dictionary) -> bool: return ev.get("type", "") == "cards_recovered")
	ok(events.size() == 1 and events[0]["cards"].size() == 1, "cards_recovered reports one card")

	e = setup("besta", "mago",
		{"phase": "draw", "discard": ["A", "K"], "players": [{"hand": ["J"]}, {}]},
		{"numerals_only": true})
	targets = e.state.discard.map(func(c: CardData) -> int: return c.id)
	ok(act(e, 0, "magic", {"card": hand(e, 0), "cards": targets}) == "bad_target",
		"Besta's drawn Jack refuses a discard with only A and K")

	e = setup("besta", "mago",
		{"phase": "draw", "discard": ["8"], "players": [{"hand": ["J"]}, {"hand": ["J"]}]},
		{"numerals_only": true, "reactions": 1})
	var spell := hand(e, 0)
	var counter := hand(e, 1)
	numeral = e.state.discard[0].id
	ok(act(e, 0, "magic", {"card": spell, "cards": [numeral]}) == "", "Besta's drawn Jack opens a reaction window")
	ok(act(e, 1, "react", {"card": counter}) == "", "the opponent's Jack counters the recovery")
	events = e.events.filter(func(ev: Dictionary) -> bool: return ev.get("type", "") == "cards_recovered")
	ok(events.is_empty(), "a countered Jack emits no cards_recovered event")
	ok(e.state.discard.any(func(c: CardData) -> bool: return c.id == numeral), "the numeral stays in the discard")

	e = setup("besta", "mago",
		{"phase": "strategy", "discard": ["8"], "players": [{"hand": ["Q", "Q"]}, {"field": [{"main": "9!"}, {"main": "4"}]}]},
		{"numerals_only": true})
	numeral = e.state.discard[0].id
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 1, "numeral": numeral}) != "", "Besta's drawn Queen refuses a hidden enemy slot")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 0, "numeral": numeral}) == "", "Besta's drawn Queen swaps a revealed enemy card")
	ok(e.state.players[1].field[0].main.id == numeral and not e.state.players[1].field[0].main.revealed, "the numeral enters hidden")
	ok(labels(e.state.discard) == ["Q", "9"], "the discard gets the Queen and then the old card", labels(e.state.discard))

	e = setup("besta", "mago",
		{"phase": "combat", "players": [{"hand": ["K", "K"], "field": [{"main": "2", "horizontals": ["3"]}, {"main": "4!"}]}, {"field": [{"main": "9"}, {"main": "8!"}]}]},
		{"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 1, "target_slot": 0}) == "bad_target", "Besta's drawn King refuses its own revealed card")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "target_slot": 1}) == "bad_target", "Besta's drawn King refuses a revealed enemy card")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "target_slot": 0}) == "", "Besta's drawn King trades two hidden cards")
	ok(labels([e.state.players[0].field[0].main, e.state.players[1].field[0].main]) == ["9", "2"], "the two main cards changed sides")
	ok(not e.state.players[0].field[0].main.revealed and not e.state.players[1].field[0].main.revealed, "both stay hidden")
	ok(e.state.players[0].field[0].horizontals.size() == 1, "the reinforcement stays in its slot")

	e = setup("besta", "mago",
		{"phase": "draw", "discard": ["3", "10", "9"], "players": [{"hand": ["J"]}, {}]},
		{"numerals_only": true})
	var decision := AiPlayer.new(e, 0).decide()
	ok(decision.get("type", "") == "magic", "the AI casts Besta's drawn Jack in the draw phase")
	var chosen: Array = decision.get("cards", [])
	ok(chosen.size() == 2, "the AI chooses two cards")
	var picked: Array = e.state.discard.filter(func(c: CardData) -> bool: return c.id in chosen)
	picked.sort_custom(func(a: CardData, b: CardData) -> bool: return a.rank > b.rank)
	ok(labels(picked) == ["10", "9"], "the AI takes exactly the 10 and the 9", labels(picked))


func test_besta_jack_skips_dead_six() -> void:
	var scenario := {"phase": "draw", "discard": ["6", "9", "6", "10"], "players": [{"hand": ["J"]}, {}]}
	var engine := setup("besta", "mago", scenario, {"numerals_only": true})
	var decision := AiPlayer.new(engine, 0).decide()
	var by_id := {}
	for card: CardData in engine.state.discard:
		by_id[card.id] = card
	ok(decision.get("type") == "magic", "Besta casts magic with numerals_only", decision)
	ok(labels(decision.get("cards", []).map(func(c: Variant) -> CardData: return by_id.get(c, c))) == ["6", "6"], "Besta recovers the two sixes with numerals_only too", decision)
	engine = setup("besta", "mago", scenario)
	decision = AiPlayer.new(engine, 0).decide()
	by_id = {}
	for card: CardData in engine.state.discard:
		by_id[card.id] = card
	ok(decision.get("type") == "magic", "Besta casts magic with numeral magic live", decision)
	ok(labels(decision.get("cards", []).map(func(c: Variant) -> CardData: return by_id.get(c, c))) == ["6", "6"], "Besta recovers the two sixes", decision)


func test_numerals_only() -> void:
	var e := setup("mago", "besta", {}, {"numerals_only": true})
	ok(e.state.all_cards().size() == 54, "the deck is unchanged: 52 cards plus 2 jokers")
	ok(e.state.all_cards().filter(func(c: CardData) -> bool: return c.is_joker()).size() == 2, "the 2 jokers are in")
	ok(e.state.all_cards().filter(func(c: CardData) -> bool: return c.rank == CardData.KING).size() == 4, "the 4 kings are in")
	ok(e.state.all_cards().filter(func(c: CardData) -> bool: return c.rank == CardData.ACE).size() == 4, "the 4 aces are in")
	ok(e.state.all_cards().filter(func(c: CardData) -> bool: return c.rank == CardData.QUEEN).size() == 4, "the 4 queens are in")
	ok(e.state.all_cards().filter(func(c: CardData) -> bool: return c.rank == CardData.JACK).size() == 4, "the 4 jacks are in")
	ok(MatchConfig.from_dict(e.config.to_dict()).numerals_only, "the option survives a replay")
	e = setup("mago", "besta", {}, {"numerals_only": true, "monster_cards": false})
	ok(e.state.all_cards().size() == 52 and e.state.all_cards().all(func(c: CardData) -> bool: return not c.is_joker()),
		"numerals_only with monster cards off: 52 cards, no joker")
	e = setup("besta", "mago", {"phase": "strategy", "discard": ["2"], "players": [{"hand": ["Q"]}, {"field": [{"main": "10!"}]}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 0, "numeral": e.state.discard[0].id}) == "", "Besta's Q works with the option on")
	e = setup("besta", "mago", {"phase": "strategy", "discard": ["2"], "players": [{"hand": ["Q"]}, {"field": [{"main": "10!"}]}]})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 0, "numeral": e.state.discard[0].id}) == "", "Besta's Q works with the option off")
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["Q", "3"], "field": [{"main": "2"}]}, {}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "numeral": hand(e, 0, 1)}) == "", "Mago's Queen works with the option on")
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["JOKER"], "field": [{"main": "2"}]}, {"field": [{"main": "9!"}]}]}, {"numerals_only": true})
	ok(act(e, 0, "place_monster", {"card": hand(e, 0)}) == "", "Mago places a Joker with the option on")
	e = setup("besta", "mago", {"phase": "strategy", "players": [{"hand": ["6", "6", "6"]}, {"hand": ["9", "K"]}]}, {"numerals_only": true})
	ok(act(e, 0, "numeral") == "" and e.state.players[1].rage_until == e.state.turn, "Besta casts Fúria Sanguinária with the option on", e.state.players[1].rage_until)
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"monster": 0, "field": [{"main": "2"}]}, {"field": [{"main": "9!"}]}]}, {"numerals_only": true})
	ok(act(e, 0, "monster", {"slot": 0, "source_player": 1, "source_slot": 0}) == "" and e.state.players[0].field[0].combat_value() == 9, "Ilusão Arcana works with the option on")
	e = setup("besta", "anjo", {"phase": "strategy", "players": [{"hand": ["JOKER"]}, {"hand": []}]}, {"numerals_only": true})
	ok(act(e, 0, "place_monster", {"card": hand(e, 0)}) == "", "Besta places a Joker with the option on")
	e = setup("besta", "anjo", {"phase": "strategy", "players": [{"monster": 0, "field": [{"main": "8"}]}, {"hand": []}]}, {"numerals_only": true})
	ok(act(e, 0, "monster", {"slot": 0, "target": e.state.players[0].field[0].main.id}) == "" and e.state.players[0].field[0].combat_value() == 16, "Fúria Selvagem works with the option on")
	for reactions in [0, 1]:
		for pair in PAIRS:
			for i in 5:
				var config := MatchConfig.from_dict({"characters": pair, "numerals_only": true, "reactions": reactions, "seed": 1 + i})
				var runner := MatchRunner.new(config)
				runner.run()
				ok(runner.problem == "", "%s x %s reactions %d seed %d" % [pair[0], pair[1], reactions, 1 + i], runner.problem)
				ok(runner.engine.events.all(func(v: Dictionary) -> bool:
					return (v.type != "numeral_cast"
						or runner.engine.state.players[v.player].character in ["mago", "anjo", "mosqueteiro", "besta"])),
					"only who has it drawn casts Magia Numeral")
				ok(runner.engine.events.all(func(v: Dictionary) -> bool:
					return ((v.type != "monster_placed" and v.type != "monster_activated")
						or runner.engine.state.players[v.player].character in ["mago", "anjo", "mosqueteiro", "besta"])),
					"only who has it drawn places or activate a monster")


func test_config_validation() -> void:
	ok(MatchConfig.from_dict({"characters": ["mago", "mago"]}).validate() != "", "same character is refused")
	ok(MatchConfig.from_dict({"characters": ["mago", "druida"]}).validate() != "", "unknown character is refused")
	ok(MatchConfig.from_dict({"discard_limit": 3}).validate() != "", "discard limit under 4 is refused")
	ok(MatchConfig.from_dict({"reactions": -1}).validate() != "", "negative reactions are refused")
	ok(MatchConfig.from_dict({"reactions": 4}).validate() != "", "reactions above 3 are refused")
	ok(MatchConfig.from_dict({"reactions": 3}).validate() == "", "3 reactions are valid")
	ok(MatchConfig.new().validate() == "", "defaults are valid")


func test_ace() -> void:
	var e := setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["A", "A", "5", "K", "JOKER"]}, {}]})
	var ps := e.state.players[0]
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0}) == "raw_ace", "raw ace never enters the field")
	ok(act(e, 0, "ace", {"card": hand(e, 0), "target": hand(e, 0, 1)}) != "", "cannot copy a raw ace")
	ok(act(e, 0, "ace", {"card": hand(e, 0), "target": hand(e, 0, 3)}) != "", "cannot copy a spell")
	ok(act(e, 0, "ace", {"card": hand(e, 0), "target": hand(e, 0, 4)}) != "", "cannot copy a joker")
	ok(act(e, 0, "ace", {"card": hand(e, 0), "target": hand(e, 0, 2)}) == "", "copies a numeral")
	ok(ps.hand[0].value() == 5 and ps.hand[0].revealed and ps.hand[2].revealed, "both are revealed")
	ok(act(e, 0, "ace", {"card": hand(e, 0), "target": hand(e, 0, 2)}) != "", "transforms only once")
	ok(act(e, 0, "ace", {"card": hand(e, 0, 1), "target": hand(e, 0)}) == "", "copies a transformed ace")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0}) == "" and ps.field[0].is_revealed(), "enters face up")


func test_auto_shuffle() -> void:
	var pile := []
	for rank in ["2", "3", "4", "5", "6"]:
		for i in 4:
			pile.append(rank)
	var scenario := {"discard": pile.slice(0, 19), "players": [{"hand": ["7", "8"]}, {"hand": []}]}
	var e := setup("mago", "besta", scenario)
	act(e, 0, "discard", {"cards": [hand(e, 0)]})
	ok(e.state.discard.size() == 10, "20 cards: half goes back", e.state.discard.size())
	e = setup("mago", "besta", scenario, {"auto_shuffle": false})
	act(e, 0, "discard", {"cards": [hand(e, 0)]})
	ok(e.state.discard.size() == 20, "option off: nothing goes back")


func test_empty_deck_recycles_discard() -> void:
	var e := setup("mago", "besta", {"players": [{"hand": []}, {}]}, {"auto_shuffle": false})
	e.state.discard.append_array(e.state.deck)
	e.state.deck.clear()
	ok(act(e, 0, "draw", {"count": 3}) == "" and e.state.players[0].hand.size() == 3, "draws from the recycled pile")
	ok(e.state.discard.is_empty(), "the whole pile goes back")


# ---------------------------------------------------------------- §4

func test_draw_phase() -> void:
	var e := setup("mago", "besta", {"players": [{"hand": ["2", "3", "4", "5", "6", "7!"]}, {}]})
	var ids := e.state.players[0].hand.map(func(c: CardData) -> int: return c.id)
	ok(act(e, 0, "discard", {"cards": ids.slice(0, 5)}) == "discard_limit", "5 discards are refused")
	ok(act(e, 0, "discard", {"cards": [ids[5]]}) == "revealed_card", "revealed cards stay")
	ok(act(e, 0, "discard", {"cards": [ids[0], ids[0]]}) == "bad_card", "repeated card is refused")
	ok(act(e, 0, "discard", {"cards": ids.slice(0, 4)}) == "", "4 discards")
	ok(act(e, 0, "discard", {"cards": [ids[4]]}) == "discard_limit", "limit is per turn")
	ok(act(e, 0, "draw", {"count": 99}) == "" and e.state.players[0].hand.size() == 8, "draws until the hand is full")
	ok(act(e, 0, "draw") == "hand_full", "full hand cannot draw")
	ok(act(e, 0, "play", {"card": ids[4], "slot": 0}) == "wrong_phase", "no placement in the draw phase")


func test_draw_limit() -> void:
	var e := setup("anjo", "besta", {"players": [{"hand": [], "permanent_bonus": 2}, {"hand": []}]}, {"draw_limit": 4})
	act(e, 0, "draw", {"count": 99})
	act(e, 1, "draw", {"count": 99})
	ok(e.state.players[1].hand.size() == 4, "draw limit")
	ok(e.state.players[0].hand.size() == 6, "Bênção Eterna raises the draw limit per activation")
	ok(act(e, 1, "draw") == "draw_limit", "limit is per turn")


func test_placement() -> void:
	var e := setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["5", "6", "2", "3", "J", "JOKER"]}, {}]})
	var ps := e.state.players[0]
	ok(act(e, 0, "play", {"card": hand(e, 0, 4), "slot": 0}) == "not_numeral", "spells stay out of the field")
	ok(act(e, 0, "play", {"card": hand(e, 0, 5), "slot": 0}) == "not_numeral", "jokers stay out of the field")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "no_main_card", "horizontal needs a main")
	act(e, 0, "play", {"card": hand(e, 0), "slot": 0})
	act(e, 0, "play", {"card": hand(e, 0), "slot": 1})
	ok(not ps.field[0].is_revealed(), "placed face down")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0}) == "slot_taken", "one main per slot")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "", "one horizontal")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 1, "horizontal": true}) == "horizontal_limit", "limit is for the field")
	ok(act(e, 0, "undo_horizontal", {"slot": 0, "card": ps.field[0].horizontals[0].id}) == "", "undo horizontal")
	ok(act(e, 0, "undo", {"slot": 0}) == "" and ps.field[0].is_empty(), "undo main")
	ps.field[1].main.revealed = true
	ok(act(e, 0, "undo", {"slot": 1}) == "card_touched", "revealed card cannot be undone")
	var three := ps.hand[0].id
	ok(act(e, 0, "swap", {"card": three, "slot": 1}) == "" and ps.field[1].main.id == three, "swap works on revealed slot")
	ok(labels(ps.hand).has("6"), "swapped card returns to the hand")


func test_combat_flow() -> void:
	var e := setup("mago", "besta", {"phase": "combat", "players": [
		{"hand": ["5"], "field": [{"main": "9"}, {"main": "10"}, {"main": "2"}]},
		{"hand": ["6"], "field": [{"main": "3"}, {"main": "4"}, {"main": "8"}]}]})
	ok(act(e, 1, "select", {"slot": 0}) == "not_your_pick", "second player waits")
	fight(e, 0, 0)
	ok(e.state.players[0].wins == 1 and e.state.players[0].field[0].is_empty(), "winner scores, slots are cleared")
	fight(e, 1, 1)
	ok(e.state.players[1].lives == 2, "2 points cost a life")
	ok(e.state.turn == 2 and e.state.phase == Phase.DRAW and e.state.first_player == 1, "next turn, other player first")
	ok(e.state.players[1].field[2].is_empty() and e.state.players[0].hand.size() == 1, "field cleared, hand kept")
	ok(e.state.players[0].wins == 0, "points reset")


func test_three_combats_end_the_phase() -> void:
	var e := setup("mago", "besta", {"phase": "combat", "players": [
		{"field": [{"main": "9"}, {"main": "5"}, {"main": "2"}]},
		{"field": [{"main": "3"}, {"main": "5"}, {"main": "8"}]}]})
	for i in 3:
		fight(e, i, i)
	ok(e.state.turn == 2 and e.state.players[0].lives == 3 and e.state.players[1].lives == 3, "1-1 with a tie: no life lost")


func test_empty_slots() -> void:
	var e := setup("mago", "besta", {"phase": "combat", "players": [{"field": [{"main": "2"}]}, {"field": []}]})
	ok(e.automatic_slot(0) == 0, "single card is picked automatically")
	fight(e, 0, 2)
	ok(last_event(e, "combat_resolved").values == [2, 1], "empty slot is worth 1")
	ok(e.state.turn == 2, "no cards left ends the phase")
	e = setup("mago", "besta", {"phase": "strategy"})
	act(e, 0, "ready")
	act(e, 1, "ready")
	ok(e.state.turn == 2 and e.state.phase == Phase.DRAW, "combat with two empty fields is skipped")


func test_ready() -> void:
	var e := setup("mago", "besta")
	act(e, 0, "ready")
	ok(e.state.phase == Phase.DRAW, "one ready is not enough")
	act(e, 0, "ready", {"value": false})
	act(e, 1, "ready")
	ok(e.state.phase == Phase.DRAW, "ready can be taken back")
	act(e, 0, "ready")
	ok(e.state.phase == Phase.STRATEGY and not e.state.players[0].ready, "both ready advance and reset")


func test_match_end() -> void:
	var e := setup("mago", "besta", {"phase": "combat", "players": [
		{"field": [{"main": "9"}, {"main": "10"}]}, {"lives": 1, "field": [{"main": "3"}, {"main": "4"}]}]})
	fight(e, 0, 0)
	fight(e, 1, 1)
	ok(e.state.winner == 0 and e.state.players[1].lives == 0, "0 lives ends the match")
	ok(act(e, 0, "ready") == "match_over", "nothing happens after the end")


# ---------------------------------------------------------------- §6 and §7

func test_numeral_common_rules() -> void:
	var e := setup("anjo", "mago", {"phase": "strategy", "players": [{"hand": ["3", "3", "3", "5"]},
		{"hand": [], "monster": 1, "field": [{"main": "7", "horizontals": ["2"]}]}]})
	act(e, 0, "play", {"card": hand(e, 0, 3), "slot": 0})
	ok(act(e, 0, "numeral") == "field_not_empty", "own field must be empty")
	act(e, 0, "undo", {"slot": 0})
	ok(act(e, 0, "numeral") == "", "casts")
	ok(e.state.turn == 2 and e.state.phase == Phase.DRAW, "combat is skipped")
	ok(e.state.players[1].hand.size() == 3 and e.state.players[1].monster == null, "opponent's field and monster return")
	ok(e.state.players[0].hand_limit() == 9, "Bênção Eterna: +1 hand limit")
	e = setup("anjo", "mago", {"phase": "strategy", "players": [{"hand": ["3", "3", "A=3"]}, {"hand": [], "monster": 3}]})
	ok(act(e, 0, "numeral") == "" and e.state.players[1].hand.is_empty(), "ace counts; spent monster is discarded")


## The sound list shows every clip of the game exactly once, each with a name in both languages, and a clip turned off stays silent.
func test_sound_list() -> void:
	var count := {}
	for tab in SoundNames.TABS.size():
		ok(Lang.EN.has(SoundNames.TABS[tab]), "the tab is translated", SoundNames.TABS[tab])
		for section: Array in SoundNames.of(tab):
			for part: String in section[0].split(" · "):
				ok(Lang.EN.has(part), "the section is translated", part)
			for row: Array in section[1]:
				count[row[0]] = count.get(row[0], 0) + 1
				ok(Fx.sample(row[0])[0] is AudioStream, "the clip plays", row[0])
				ok(Lang.EN.has(row[1]) or Lang.EN.has(row[1].left(row[1].rfind(" "))), "the clip has a translated name", row)
	var all: Array = Fx.SOUNDS.keys() + Fx.TAKES.keys()
	for name: String in Fx.TAKES:
		for i in Fx.TAKES[name].size():
			all.append(name + str(i))
	for spell: String in Tune.TIMES.data:
		for style: String in Tune.TIMES.data[spell]:
			for part: String in Tune.TIMES.data[spell][style]:
				all.append("%s-%s-%s" % [spell, style, part])
	ok(all.all(func(c: String) -> bool: return count.get(c, 0) == 1) and count.size() == all.size(), "every clip is listed once", [all.size(), count.size()])
	for name: String in Fx.TAKES:
		var last: Variant = null
		var heard := {}
		for i in 60:
			var now: AudioStream = Fx.voice_of(name, 1.0, 0.0)[0]
			ok(now != last, "the same recording never plays twice in a row", name)
			last = now
			heard[now] = true
		ok(heard.size() == Fx.TAKES[name].size(), "every recording plays", name)
	Prefs.hushed = ["card-flip0", "card-flip2", "card-flip3"]
	for i in 12:
		ok(Fx.voice_of("card-flip", 1.0, 0.0)[0] == Fx.TAKES["card-flip"][1], "only the recording left on plays")
	Prefs.hushed = ["card-flip0", "card-flip1", "card-flip2", "card-flip3"]
	ok(Fx.voice_of("card-flip", 1.0, 0.0).is_empty(), "no recording left: silence")
	ok(not Fx.voice_of("card-deal", 1.0, 0.0).is_empty(), "the other actions still play")
	Prefs.hushed = []


## Every sound asked for by name exists: a wrong one would only break when played.
func test_sound_names_exist() -> void:
	var call := RegEx.create_from_string("(?:sfx|_sound|sound|sfx\\.bind)\\(([^\\n]*)")
	var text := RegEx.create_from_string("\"((?:card|combat|ui|besta|mosqueteiro)-[a-z0-9-]*[a-z0-9])\"")
	for file in DirAccess.get_files_at("res://scripts/ui"):
		if file.ends_with(".gd"):
			for line in call.search_all(FileAccess.get_file_as_string("res://scripts/ui/" + file)):
				for name in text.search_all(line.get_string(1)):
					ok(name.get_string(1) in Fx.SOUNDS or name.get_string(1) in Fx.TAKES, "the sound exists", [file, name.get_string(1)])


## A joker that a Magia Numeral sends back to the hand is fresh again, for either player, and the AI plays it again.
func test_joker_returns_fresh() -> void:
	for side in 2:
		for used in [1, 2]:
			var caster := {"hand": ["9", "9", "9"]}
			var owner := {"hand": [], "monster": used, "field": [{"main": "6"}]}
			var who := ["mago", "anjo"] if side == 0 else ["anjo", "mago"]
			var e := setup(who[0], who[1], {"phase": "strategy", "players": [caster, owner] if side == 0 else [owner, caster]}, {"numerals_only": true})
			var foe := 1 - side
			var ps := e.state.players[foe]
			var joker := ps.monster
			joker.monster_used = true
			ok(act(e, side, "numeral") == "", "the Magia Numeral casts", [side, used])
			ok(joker in ps.hand and joker.monster_uses == 0 and not joker.monster_used, "the joker is back with every use", [side, used])
			var ai := AiPlayer.new(e, foe)
			for turn in 8:  # the AI places it and spends its uses again
				if joker.monster_uses > 0:
					break
				for i in 60:
					if e.state.phase == Phase.STRATEGY:
						break
					for p in 2:
						act(e, p, "ready")
				if ps.monster == null and not joker in ps.hand:
					break
				var numeral := CardData.new()
				numeral.id = 900 + turn
				numeral.rank = 8
				numeral.suit = 0
				ps.hand.append(numeral)
				for i in 30:
					var go := ai.decide()
					if go.is_empty() or go.type == "ready":
						break
					e.apply(go)
				for p in 2:
					act(e, p, "ready")
				for i in 20:
					if e.state.phase != Phase.COMBAT:
						break
					for p in 2:
						act(e, p, "ready")
			ok(joker.monster_uses > 0, "the AI places the returned joker and uses it", [side, used])


func test_monster_uses() -> void:
	var e := setup("besta", "mago", {"phase": "strategy", "players": [
		{"hand": ["JOKER"], "monster": 2, "field": [{"main": "6", "horizontals": ["5"]}]}, {"field": [{"main": "10"}]}]})
	var ps := e.state.players[0]
	ok(act(e, 0, "place_monster", {"card": hand(e, 0)}) == "zone_taken", "one monster at a time")
	ok(act(e, 0, "monster", {"slot": 0, "target": ps.field[0].main.id}) == "", "third use")
	ok(act(e, 0, "monster", {"slot": 0, "target": ps.field[0].main.id}) == "monster_used", "once per turn")
	act(e, 0, "ready")
	act(e, 1, "ready")
	fight(e, 0, 0)
	ok(last_event(e, "combat_resolved").values == [17, 10], "GDD example: 6×2 + 5 = 17")
	ok(e.state.turn == 2 and ps.monster == null, "leaves the zone after the third use")
	e = setup("besta", "mago", {"phase": "strategy", "players": [{"hand": ["JOKER"]}, {}]})
	var spent := e.state.players[0].hand[0]
	spent.monster_uses = 3
	e.state.players[0].hand.clear()
	e.to_discard([spent])
	e.state.discard.erase(spent)
	e.state.players[0].hand.append(spent)
	ok(spent.monster_uses == 0 and act(e, 0, "place_monster", {"card": spent.id}) == "", "a joker that comes back from the discard pile has every use")


# ---------------------------------------------------------------- §8.1

func test_mago_magic() -> void:
	var e := setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["J", "J"]}, {"hand": ["5", "6"]}]})
	var target := hand(e, 1)
	act(e, 0, "magic", {"card": hand(e, 0), "target": target})
	ok(e.state.players[1].hand[0].revealed, "J reveals a hidden card")
	act(e, 0, "magic", {"card": hand(e, 0), "target": target})
	ok(labels(e.state.players[1].hand) == ["6"], "J discards a revealed card")

	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["Q", "Q", "8"], "field": [{"main": "2"}]},
		{"hand": ["4!", "3"], "field": [{"main": "10!", "horizontals": ["2"]}, {"main": "9"}]}]})
	var eight := hand(e, 0, 2)
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 1, "numeral": eight}) == "hidden_target", "Q needs a revealed target")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "numeral": hand(e, 1, 1)}) == "bad_card", "Q cannot use a hidden card")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 0, "numeral": hand(e, 1)}) == "", "Q uses the opponent's revealed card")
	var foe := e.state.players[1]
	ok(foe.field[0].main.rank == 4 and foe.field[0].horizontals.size() == 1 and labels(foe.hand) == ["3", "10"], "old card returns to its owner")
	act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "numeral": eight})
	ok(e.state.players[0].field[0].main.id == eight and e.state.players[0].field[0].is_revealed(), "Q upgrades own slot, revealed")

	e = setup("mago", "besta", {"phase": "combat", "players": [{"hand": ["K", "K"]},
		{"field": [{"main": "5", "horizontals": ["2", "3"]}, {"main": "4"}]}]})
	foe = e.state.players[1]
	foe.field[0].main.modifiers.append({"source": "besta", "mode": "mul", "amount": 2})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 1}) == "bad_target", "K needs a reinforced slot")
	act(e, 0, "magic", {"card": hand(e, 0), "slot": 0})
	ok(foe.field[0].combat_value() == 5 and foe.field[0].horizontals.is_empty(), "K destroys horizontals and markers")


func test_mago_king_numerals_only() -> void:
	var e := setup("mago", "besta", {"phase": "combat", "players": [{"hand": ["K", "K"]},
		{"field": [{"main": "5", "horizontals": ["2", "3"]}, {"main": "4"}]}]}, {"numerals_only": true})
	var foe := e.state.players[1]
	var king := hand(e, 0)
	ok(act(e, 0, "magic", {"card": king, "slot": 1}) == "bad_target", "a slot without horizontals or markers")
	ok(act(e, 0, "magic", {"card": king, "slot": 0}) == "", "Mago K destroys the reinforcement")
	ok(foe.field[0].main.rank == 5 and foe.field[0].horizontals.is_empty(), "main stays, horizontals gone")
	ok(labels(e.state.discard) == ["K", "2", "3"], "King and horizontals go to the discard", labels(e.state.discard))
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["K"]},
		{"field": [{"main": "5", "horizontals": ["2"]}]}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0}) == "wrong_phase", "K only in the combat phase")
	e = setup("mago", "besta", {"phase": "combat", "players": [
		{"hand": ["K"], "field": [{"main": "5"}]}, {"field": [{"main": "4", "horizontals": ["3"]}]}]},
		{"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0}) == "", "K before the first pick")
	fight(e, 0, 0)
	ok(last_event(e, "combat_resolved").values == [5, 4], "combat ignores the destroyed horizontals")
	e = setup("mago", "besta", {"phase": "combat", "first_player": 1, "players": [
		{"hand": ["K"], "field": [{"main": "5"}]}, {"field": [{"main": "4", "horizontals": ["3"]}]}]},
		{"numerals_only": true})
	ok(act(e, 1, "select", {"slot": 0}) == "", "opponent picks the reinforced slot")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0}) == "", "K after the opponent's pick")
	ok(act(e, 0, "select", {"slot": 0}) == "", "Mago picks after casting")
	ok(last_event(e, "combat_resolved").values == [5, 4], "combat ignores the destroyed horizontals")
	e = setup("besta", "mago", {"phase": "combat", "players": [{"hand": ["K"], "field": [{"main": "2"}]},
		{"field": [{"main": "5", "horizontals": ["2"]}]}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "target_slot": 0}) == "",
		"Besta's K has its visual")
	e = setup("mago", "besta", {"phase": "combat", "players": [{"hand": ["K"]},
		{"hand": ["K"], "field": [{"main": "5", "horizontals": ["2"]}]}]},
		{"numerals_only": true, "reactions": 1})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0}) == "", "Mago K announced")
	ok(act(e, 1, "react", {"card": hand(e, 1)}) == "", "Besta reacts with a King")
	ok(e.state.pending.is_empty() and e.state.players[1].field[0].horizontals.size() == 1,
		"reinforcement stays")


func test_mago_monster_and_numeral() -> void:
	var e := setup("mago", "besta", {"phase": "strategy", "players": [
		{"hand": ["9", "9", "9"], "monster": 0, "field": [{"main": "2"}, {"main": "A=4"}]}, {"field": [{"main": "10!"}, {"main": "8"}]}]})
	var source := {"source_player": 1, "source_slot": 0}
	ok(act(e, 0, "monster", source.merged({"slot": 1})) == "bad_target", "cannot change an ace")
	ok(act(e, 0, "monster", {"slot": 0, "source_player": 1, "source_slot": 1}) == "bad_source", "source must be revealed")
	act(e, 0, "monster", source.merged({"slot": 0}))
	ok(e.state.players[0].field[0].combat_value() == 10, "copies the value")
	ok(act(e, 0, "undo", {"slot": 0}) == "card_touched", "a changed card cannot be undone")

	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["9", "9", "9"]}, {"hand": ["4", "5"]}]})
	act(e, 0, "numeral")
	act(e, 1, "draw", {"count": 2})
	ok(e.state.players[1].hand.all(func(c: CardData) -> bool: return c.revealed), "hand and next turn's draws are revealed")
	act(e, 0, "draw")
	ok(not e.state.players[0].hand.back().revealed, "own draws stay hidden")
	e.state.players[0].hand.clear()
	Scenario.apply(e, {"phase": "strategy", "turn": 2, "players": [{"hand": ["A=9", "A=9", "A=9"]}]})
	ok(act(e, 0, "numeral") == "numeral_active", "cannot recast while active")
	e.state.turn = 3
	ok(act(e, 0, "numeral") == "", "available again when it ends")


func test_mago_numeral_numerals_only() -> void:
	var e := setup("mago", "besta", {"phase": "strategy", "players": [
		{"hand": ["9", "9", "9"]},
		{"hand": [], "field": [{"main": "10"}, {"main": "8!", "horizontals": ["3"]}]}]}, {"numerals_only": true})
	var foe := e.state.players[1]
	ok(act(e, 0, "numeral") == "", "Mago's Magia Numeral casts with the option on")
	ok(foe.field[0].is_empty() and foe.field[1].is_empty(), "opponent's field is emptied")
	ok(labels(foe.hand) == ["10", "8", "3"], "opponent's field returns to the hand", labels(foe.hand))
	ok(foe.hand.all(func(c: CardData) -> bool: return c.revealed), "opponent's hand is revealed")
	ok(labels(e.state.discard) == ["9", "9", "9"], "the three 9s go to the discard", labels(e.state.discard))
	ok(e.state.turn == 2 and e.state.phase == Phase.DRAW, "turn advances without combat")
	var before := foe.hand.size()
	act(e, 1, "draw", {"count": 2})
	ok(foe.hand.slice(before).all(func(c: CardData) -> bool: return c.revealed), "opponent's draws arrive revealed")

	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["9", "9", "A=9"]}, {}]}, {"numerals_only": true})
	ok(act(e, 0, "numeral") == "", "an Ace transformed into 9 counts")

	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["9", "9", "9"], "field": [{"main": "2"}]}, {}]},
		{"numerals_only": true})
	ok(act(e, 0, "numeral") == "field_not_empty", "own field must be empty")

	e = setup("besta", "mago", {"phase": "strategy", "players": [{"hand": ["6", "6", "6"]}, {}]}, {"numerals_only": true})
	ok(act(e, 0, "numeral") == "", "Besta's Magia Numeral has its visual")
	e = setup("besta", "mago", {"phase": "strategy", "players": [{"hand": ["6", "6", "6"]}, {}]})
	ok(act(e, 0, "numeral") == "", "Besta's Magia Numeral works with the option off")
	e = setup("mago", "anjo", {"phase": "strategy", "players": [
		{"hand": ["9", "9", "9"]}, {"hand": [], "monster": 1}]}, {"numerals_only": true})
	ok(act(e, 0, "numeral") == "", "Mago's Magia Numeral casts against a Joker in the Anjo's zone")
	ok(labels(e.state.players[1].hand) == ["JOKER"] and e.state.players[1].monster == null,
		"a Joker with uses left returns to the Anjo's hand")
	ok(not e.state.discard.any(func(c: CardData) -> bool: return c.is_joker()), "the Joker is not discarded")
	e = setup("mago", "anjo", {"phase": "strategy", "players": [
		{"hand": ["9", "9", "9"]}, {"hand": [], "monster": 3}]}, {"numerals_only": true})
	ok(act(e, 0, "numeral") == "", "Mago's Magia Numeral casts against a spent Joker")
	ok(labels(e.state.players[1].hand) == [] and e.state.players[1].monster == null
		and e.state.discard.any(func(c: CardData) -> bool: return c.is_joker()),
		"a Joker with 3 uses spent goes to the discard pile")


# ---------------------------------------------------------------- §8.2

func test_besta_magic() -> void:
	var e := setup("besta", "mago", {"discard": ["9", "A", "K"], "players": [{"hand": ["J", "3", "3", "4", "4", "5", "5", "2"]}, {}]})
	var find := func(rank: int) -> int:
		return e.state.discard.filter(func(c: CardData) -> bool: return c.rank == rank)[0].id
	ok(act(e, 0, "magic", {"card": hand(e, 0), "cards": [find.call(CardData.ACE)]}) == "bad_target", "J refuses aces")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "cards": [find.call(9)]}) == "", "J works with a single numeral (creator, 2026-12-22)")
	ok(e.state.players[0].hand.back().rank == 9 and e.state.players[0].hand.back().revealed, "arrives revealed")
	e = setup("besta", "mago", {"discard": ["9", "8"], "players": [{"hand": ["J", "3", "3", "4", "4", "5", "5", "2"]}, {}]})
	act(e, 0, "magic", {"card": hand(e, 0), "cards": e.state.discard.map(func(c: CardData) -> int: return c.id)})
	ok(e.state.players[0].hand.size() == 9, "J may go over the hand limit")

	e = setup("besta", "mago", {"phase": "strategy", "discard": ["2"], "players": [{"hand": ["Q"]}, {"field": [{"main": "10!"}]}]})
	act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 0, "numeral": e.state.discard[0].id})
	var slot := e.state.players[1].field[0]
	ok(slot.main.rank == 2 and not slot.is_revealed(), "Q: the new card enters hidden")
	ok(labels(e.state.discard).has("10"), "Q: the old card is discarded")

	e = setup("besta", "mago", {"phase": "combat", "players": [{"hand": ["K", "K"], "field": [{"main": "2"}, {"main": "3!"}]},
		{"field": [{"main": "10"}]}]})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 1, "target_slot": 0}) == "bad_target", "K needs hidden cards")
	act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "target_slot": 0})
	ok(e.state.players[0].field[0].main.rank == 10 and not e.state.players[0].field[0].is_revealed(), "K trades, still hidden")


func test_besta_numeral() -> void:
	var e := setup("besta", "mago", {"phase": "strategy", "deck_top": ["2", "3", "7", "8", "10", "A", "K", "9", "10", "4"],
		"players": [{"hand": ["6", "6", "6"]}, {"hand": ["4", "5"]}]})
	act(e, 0, "numeral")
	ok(labels(e.state.players[1].hand) == ["2", "3", "A", "K"], "draws 8 and burns everything above 6", labels(e.state.players[1].hand))
	act(e, 1, "draw", {"count": 2})
	ok(labels(e.state.players[1].hand) == ["2", "3", "A", "K", "4"], "keeps burning during the next turn")
	for i in 2:
		for p in 2:
			act(e, p, "ready")
	act(e, 1, "draw", {"count": 99})
	ok(e.state.turn == 3 and e.state.players[1].hand.size() == 8, "ends with that turn")


# ---------------------------------------------------------------- §8.3

func test_anjo_magic() -> void:
	var e := setup("anjo", "mago", {"players": [{"hand": ["J"]}, {}]})
	act(e, 0, "magic", {"card": hand(e, 0)})
	ok(labels(e.state.players[0].hand) == ["A"], "J fetches an ace")
	e = setup("anjo", "mago", {"discard": ["A", "A", "A", "A"], "players": [{"hand": ["J"]}, {"hand": ["2"]}]})
	act(e, 0, "magic", {"card": hand(e, 0)})
	ok(labels(e.state.players[0].hand) == ["A"] and labels(e.state.discard) == ["J"], "J recycles the discard pile for it")

	e = setup("anjo", "mago", {"phase": "strategy", "players": [{"hand": ["Q", "Q", "Q", "Q"]},
		{"hand": ["J", "JOKER", "5"], "field": [{"main": "7"}]}]})
	for n in 3:
		act(e, 0, "magic", {"card": hand(e, 0), "target": hand(e, 1, n)})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0}) == "" and e.state.players[1].field[0].is_revealed(), "Q reveals the field too")
	ok(act(e, 1, "magic", {"card": hand(e, 1), "target": -1}) == "locked", "locked spell")
	ok(act(e, 1, "place_monster", {"card": hand(e, 1, 1)}) == "locked", "locked joker")
	ok(not e.state.players[1].hand[2].locked, "numerals are not locked")
	for i in 2:
		for p in 2:
			act(e, p, "ready")
	ok(e.state.turn == 2 and not e.state.players[1].hand[0].locked, "unlocked on the next draw phase")

	e = setup("anjo", "mago", {"phase": "strategy", "players": [{"hand": ["K", "K", "2", "3", "4", "5"], "field": [{"main": "9"}]}, {}]})
	for i in 2:
		act(e, 0, "magic", {"card": hand(e, 0)})
	for i in 3:
		ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "", "2 kings allow 3 horizontals")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "horizontal_limit", "but not 4")


func test_divine_protection() -> void:
	var e := setup("anjo", "besta", {"phase": "strategy", "players": [{"monster": 0}, {}]})
	for slot in 3:
		ok(act(e, 0, "monster", {"slot": slot}) == "", "repeats in the same turn")
	ok(act(e, 0, "monster", {"slot": 0}) == "monster_spent", "3 uses in total")
	var field := [{"main": "10!", "horizontals": ["2"]}, {"main": "9"}]
	e = setup("anjo", "mago", {"phase": "strategy", "players": [{"protected": [0, 1], "field": field}, {"hand": ["Q", "3", "K"]}]})
	ok(act(e, 1, "magic", {"card": hand(e, 1), "target_player": 0, "slot": 0, "numeral": hand(e, 1, 1)}) == "protected", "blocks Substituição Arcana")
	e.state.phase = Phase.COMBAT
	ok(act(e, 1, "magic", {"card": hand(e, 1, 2), "slot": 0}) == "protected", "blocks Destruição de Reforço")
	e = setup("anjo", "besta", {"phase": "strategy", "discard": ["2"], "players": [{"protected": [0, 1], "field": field},
		{"hand": ["Q", "K"], "field": [{"main": "3"}]}]})
	ok(act(e, 1, "magic", {"card": hand(e, 1), "target_player": 0, "slot": 0, "numeral": e.state.discard[0].id}) == "protected", "blocks Troca Predatória")
	e.state.phase = Phase.COMBAT
	ok(act(e, 1, "magic", {"card": hand(e, 1, 1), "slot": 0, "target_slot": 1}) == "protected", "blocks Roubo Brutal")
	ok(e.state.players[1].hand.size() == 2, "a blocked spell is not spent")


func test_anjo_numerals_only() -> void:
	var e := setup("anjo", "mago", {"players": [{"hand": ["J"]}, {}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0)}) == "" and labels(e.state.players[0].hand) == ["A"],
		"J casts in the draw phase and fetches an ace")
	e = setup("anjo", "mago", {"discard": ["A", "A", "A", "A"], "players": [{"hand": ["J"]}, {"hand": ["2"]}]},
		{"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0)}) == "" and labels(e.state.players[0].hand) == ["A"]
		and labels(e.state.discard) == ["J"], "J recycles the discard pile for an ace")
	e = setup("anjo", "mago", {"phase": "strategy", "players": [{"hand": ["J"]}, {}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0)}) == "wrong_phase", "J is refused in the strategy phase")

	e = setup("anjo", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q", "Q", "Q"]}, {"hand": ["J", "Q", "K"]}]}, {"numerals_only": true})
	for n in 3:
		ok(act(e, 0, "magic", {"card": hand(e, 0), "target": hand(e, 1, n)}) == "",
			"Q reveals a hidden hand card under numerals_only")
		ok(e.state.players[1].hand[n].revealed and e.state.players[1].hand[n].locked,
			"J, Q and K revealed by Q are locked")
	for n in 3:
		ok(act(e, 1, "magic", {"card": hand(e, 1, n)}) == "locked", "a locked spell cannot be cast")

	e = setup("anjo", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q", "Q", "Q"]}, {"hand": ["5"], "field": [{"main": "7"}, {"main": "8"}], "protected": [1]}]},
		{"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 1}) == "protected", "a protected slot is refused")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0}) == "" and e.state.players[1].field[0].main.revealed
		and not e.state.players[1].field[0].main.locked, "Q reveals a hidden field main; a numeral is not locked")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0}) == "bad_target", "an already revealed card is refused")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": hand(e, 1)}) == ""
		and e.state.players[1].hand[0].revealed and not e.state.players[1].hand[0].locked,
		"Q reveals a hidden hand numeral without locking it")

	e = setup("anjo", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q"]}, {"hand": ["J"]}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": hand(e, 1)}) == "", "Q reveals a hidden hand card")
	ok(e.state.players[1].hand[0].revealed and e.state.players[1].hand[0].locked, "the J is revealed and locked")
	for p in 2:
		act(e, p, "ready")
	ok(e.state.turn == 2 and e.state.phase == Phase.DRAW, "the next draw phase starts")
	ok(e.state.players[1].hand[0].revealed and not e.state.players[1].hand[0].locked,
		"the revealed card is unlocked on the next draw phase")

	e = setup("anjo", "anjo", {"phase": "strategy", "players": [
		{"hand": ["Q"]}, {"hand": ["JOKER"]}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": hand(e, 1)}) == "", "Q reveals a hidden Joker")
	ok(e.state.players[1].hand[0].revealed and e.state.players[1].hand[0].locked, "the Joker is revealed and locked")
	ok(act(e, 1, "place_monster", {"card": hand(e, 1)}) == "locked", "a locked Joker cannot be placed")

	e = setup("anjo", "mago", {"phase": "strategy", "players": [
		{"hand": ["JOKER"]}, {"hand": []}]}, {"numerals_only": true})
	var joker := hand(e, 0)
	ok(act(e, 0, "place_monster", {"card": joker}) == "", "the Anjo places a Joker under numerals_only")
	ok(act(e, 0, "monster", {"slot": 0}) == "" and act(e, 0, "monster", {"slot": 1}) == "",
		"Proteção Divina repeats on two different slots in the same turn")
	ok(e.state.players[0].monster.monster_uses == 2, "two uses spent")
	act(e, 0, "ready")
	act(e, 1, "ready")
	ok(e.state.turn == 2 and e.state.phase == Phase.DRAW, "the turn ends and protection ends")
	ok(e.state.players[0].protected_slots.is_empty(), "protected slots are cleared with the turn")
	act(e, 0, "ready")
	act(e, 1, "ready")
	ok(act(e, 0, "monster", {"slot": 0}) == "", "the third use in the next turn")
	ok(e.state.players[0].monster != null, "the Joker stays in the zone until the turn ends")
	act(e, 0, "ready")
	act(e, 1, "ready")
	ok(e.state.players[0].monster == null and e.state.discard.any(func(c: CardData) -> bool: return c.id == joker),
		"the Joker leaves for the discard pile after the third use")
	act(e, 0, "ready")
	act(e, 1, "ready")
	e.state.players[0].hand.append(e.state.discard.pop_back())
	ok(act(e, 0, "place_monster", {"card": joker}) == "" and act(e, 0, "monster", {"slot": 0}) == "",
		"the Joker drawn again after its third use is placed and used again")

	e = setup("anjo", "mago", {"phase": "strategy", "players": [
		{"hand": ["K", "2", "3", "4"], "field": [{"main": "9"}]}, {}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0)}) == "", "K casts in the strategy phase")
	ok(e.max_horizontals(0) == 2, "K raises the horizontal limit to 2")
	for i in 2:
		ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "", "2 horizontals are allowed")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "horizontal_limit", "but not 3")

	e = setup("anjo", "mago", {"phase": "strategy", "players": [
		{"hand": ["3", "3", "3"]},
		{"hand": [], "field": [{"main": "10"}, {"main": "8!", "horizontals": ["3"]}]}]}, {"numerals_only": true})
	var foe := e.state.players[1]
	ok(act(e, 0, "numeral") == "", "the Anjo's Magia Numeral casts with the option on")
	ok(e.state.players[0].hand_limit() == 9, "the hand limit becomes 9")
	ok(foe.field[0].is_empty() and foe.field[1].is_empty(), "opponent's field is emptied")
	ok(labels(foe.hand) == ["10", "8", "3"], "opponent's field returns to the hand", labels(foe.hand))
	ok(e.state.turn == 2 and e.state.phase == Phase.DRAW, "turn advances to the next draw phase")
	ok(act(e, 0, "draw", {"count": 9}) == "" and e.state.players[0].hand.size() == 9,
		"the Anjo draws up to 9 cards in the next draw phase")
	e = setup("anjo", "mago", {"phase": "strategy", "turn": 2, "players": [
		{"hand": ["3", "3", "3"], "permanent_bonus": 1}, {}]}, {"numerals_only": true})
	ok(act(e, 0, "numeral") == "" and e.state.players[0].hand_limit() == 10,
		"a second Magia Numeral in a later turn raises the limit to 10")

	e = setup("anjo", "mago", {"phase": "draw", "players": [{"hand": ["J"]}, {"hand": ["J"]}]},
		{"numerals_only": true, "reactions": 1})
	var spell := hand(e, 0)
	var counter := hand(e, 1)
	ok(act(e, 0, "magic", {"card": spell}) == "", "J opens a reaction window")
	ok(not e.state.pending.is_empty() and last_event(e, "reaction_opened").player == 1, "window for the opponent")
	ok(act(e, 1, "react", {"card": counter}) == "", "a Jack of the opponent cancels the Anjo's J")
	ok(e.state.pending.is_empty() and e.state.players[0].hand.is_empty(), "no ace is fetched")
	ok(last_event(e, "ace_fetched").is_empty(), "no ace_fetched event")
	ok(e.state.discard.size() == 2 and e.state.discard[0].id == spell and e.state.discard[1].id == counter,
		"both cards are in the discard, the spell first")

	var cast := {}
	for i in 20:
		var match_runner := MatchRunner.new(MatchConfig.from_dict({"characters": ["anjo", "mago"], "seed": 1 + i,
			"numerals_only": true, "reactions": 0}))
		match_runner.run()
		ok(match_runner.problem == "", "Anjo AI match seed %d is healthy" % (1 + i), match_runner.problem)
		for event in match_runner.engine.events:
			if event.type in ["magic_cast", "numeral_cast", "monster_activated"] and int(event.player) == 0:
				cast[str(event.name)] = true
	ok(cast.has("Bênção Divina") and cast.has("Reforço Angelical") and cast.has("Bênção Eterna"),
		"the AI casts the Anjo's J, K and Magia Numeral over several seeds", cast.keys())
	ok(cast.has("Visão Celestial") and cast.has("Proteção Divina"),
		"the AI casts Visão Celestial and activates Proteção Divina over several seeds", cast.keys())


func test_anjo_ai_keeps_main_cards() -> void:
	var cases := [
		{"hand": ["9", "6", "4", "K", "K", "Q", "Q", "Q"], "slots": 2, "at_least": false, "casts": 0,
			"magic": 3, "horizontals": -1},
		{"hand": ["10", "9", "5", "4", "K", "K", "Q", "Q"], "slots": 2, "at_least": false, "casts": 1,
			"magic": 3, "horizontals": 2},
		{"hand": ["10", "9", "8", "5", "4", "K", "2", "7"], "slots": 2, "at_least": true, "casts": 1,
			"magic": 1, "horizontals": -1},
	]
	for c in cases:
		var e := setup("anjo", "mago", {"phase": "strategy", "players": [{"hand": c["hand"]}, {}]},
			{"numerals_only": true})
		var ai := AiPlayer.new(e, 0)
		var ready := false
		for i in 50:
			var action := ai.decide()
			if action.is_empty():
				break
			if action.type == "ready":
				ready = true
				break
			ok(e.apply(action) == "", "Anjo AI action applies", action)
		ok(ready, "hand reaches ready", c["hand"])
		var ps := e.state.players[0]
		var slots := ps.filled_slots().size()
		if c["at_least"]:
			ok(slots >= c["slots"], "hand fills the main cards", [c["hand"], slots])
		else:
			ok(slots == c["slots"], "hand fills the main cards", [c["hand"], slots])
		var magic := e.events.filter(func(v: Dictionary) -> bool:
			return v.type == "magic_cast" and int(v.player) == 0)
		ok(magic.size() == c["magic"], "hand magic casts", [c["hand"], magic.size()])
		var king := magic.filter(func(v: Dictionary) -> bool: return str(v.name) == "Reforço Angelical")
		ok(king.size() == c["casts"], "hand Reforço Angelical casts", [c["hand"], king.size()])
		if c["horizontals"] >= 0:
			ok(ps.horizontal_count() == c["horizontals"], "hand horizontals", [c["hand"], ps.horizontal_count()])


# ---------------------------------------------------------------- §9.1

func test_mosqueteiro_j() -> void:
	var e := setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "5", "2", "3", "6"], "field": [{"main": "4"}]}, {"hand": ["7", "8"]}]})
	var jack := hand_rank(e, 0, CardData.JACK)
	var five := hand_rank(e, 0, 5)
	ok(act(e, 0, "magic", {"card": jack, "cards": [jack]}) == "bad_target", "J cannot discard itself")
	ok(act(e, 0, "magic", {"card": jack, "cards": []}) == "bad_target", "J needs exactly one card")
	ok(act(e, 0, "magic", {"card": jack, "cards": [five, hand_rank(e, 0, 2)]}) == "bad_target", "J takes only one card")
	ok(act(e, 0, "magic", {"card": jack, "cards": [hand(e, 1)]}) == "bad_target", "J cannot take from the opponent without redirect")
	ok(act(e, 0, "magic", {"card": jack, "cards": [five]}) == "", "J discards from his own hand")
	ok(labels(e.state.players[0].hand) == ["2", "3", "6"], "J leaves the hand with the discarded card")
	ok(labels(e.state.discard) == ["J", "5"], "spell and card go to the discard", labels(e.state.discard))
	ok(e.state.players[0].spell_discards[0] == 1, "J counts the discarded card only")
	ok(e.state.players[0].horizontal_bonus == 1 and e.max_horizontals(0) == 2, "J raises the horizontal limit")
	ok(last_event(e, "cards_discarded").player == 0, "cards_discarded names the owner")
	ok(last_event(e, "horizontal_limit_raised").limit == 2, "horizontal_limit_raised event")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "", "first horizontal")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "", "second horizontal with J")
	ok(act(e, 0, "play", {"card": hand(e, 0), "slot": 0, "horizontal": true}) == "horizontal_limit", "third is refused")


func test_mosqueteiro_redirect() -> void:
	var e := setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "5"], "monster": 0, "field": [{"main": "4"}]}, {"hand": ["3", "7"]}]})
	ok(act(e, 0, "monster", {}) == "", "Recarga Rápida is armed")
	ok(e.state.players[0].redirect_discard and last_event(e, "redirect_armed").player == 0, "redirect armed event")
	var foe_card := hand(e, 1)
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.JACK), "cards": [foe_card]}) == "", "J discards from the opponent's hand")
	ok(labels(e.state.players[0].hand) == ["5"], "own hand keeps its cards")
	ok(labels(e.state.players[1].hand) == ["7"], "opponent loses the card")
	ok(last_event(e, "cards_discarded").player == 1, "cards_discarded names the opponent")
	ok(e.state.players[0].spell_discards[0] == 1 and not e.state.players[0].redirect_discard, "redirect counts and is consumed")
	ok(e.state.players[0].horizontal_bonus == 1, "J still raises the limit")

	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q", "2", "3"], "monster": 0}, {"hand": ["6", "7"], "field": [{"main": "8"}]}]})
	act(e, 0, "monster", {})
	var six := hand_rank(e, 1, 6)
	var seven := hand_rank(e, 1, 7)
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN), "cards": [six], "reveals": [six]}) == "bad_target",
		"Q cannot reveal a card being discarded")
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN), "cards": [six], "reveals": [seven]}) == "",
		"Q discards and reveals from the opponent's hand")
	ok(not e.state.players[0].redirect_discard and e.state.players[0].spell_discards[0] == 1, "Q consumes redirect and counts")
	ok(labels(e.state.players[1].hand) == ["7"] and e.state.players[1].hand[0].revealed, "the discarded card is gone and the other is revealed")
	ok(labels(e.state.players[0].hand) == ["2", "3"], "own hand keeps its cards")

	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "Q", "2"], "monster": 0, "field": [{"main": "4"}]}, {"hand": [], "field": [{"main": "8"}]}]})
	act(e, 0, "monster", {})
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.JACK), "cards": [hand_rank(e, 0, 2)]}) == "bad_target",
		"redirect with an empty opponent hand refuses J")
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN), "cards": [hand_rank(e, 0, 2)]}) == "bad_target",
		"redirect with an empty opponent hand refuses Q")

	# Countered spell keeps the redirect armed and counts nothing.
	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q", "J", "2"], "monster": 0, "field": [{"main": "4"}]}, {"hand": ["Q", "3"]}]}, {"reactions": 1})
	act(e, 0, "monster", {})
	var three := hand_rank(e, 1, 3)
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN), "cards": [three]}) == "", "Q announced with redirect")
	ok(act(e, 1, "react", {"card": hand_rank(e, 1, CardData.QUEEN)}) == "", "opponent counters")
	ok(e.state.players[0].redirect_discard and e.state.players[0].spell_discards[0] == 0, "countered Q keeps redirect and counts nothing")
	ok(hand_rank(e, 1, 3) == three, "the target card stays in the opponent's hand")
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.JACK), "cards": [three]}) == "", "J uses the still-armed redirect")
	ok(not e.state.players[0].redirect_discard and e.state.players[0].spell_discards[0] == 1, "J consumes redirect and counts")

	# The redirect expires with the turn.
	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [{"hand": ["J"], "monster": 0}, {"hand": []}]})
	act(e, 0, "monster", {})
	act(e, 0, "ready")
	act(e, 1, "ready")
	ok(e.state.turn == 2 and not e.state.players[0].redirect_discard, "redirect expires with the turn")


func test_mosqueteiro_q() -> void:
	for count in [1, 2, 3]:
		var loop_e := setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
			{"hand": ["Q", "2", "3", "4", "5"]}, {"hand": ["6", "7!", "8"], "field": [{"main": "9!"}]}]})
		var loop_q := hand_rank(loop_e, 0, CardData.QUEEN)
		var ids: Array[int] = []
		for card in loop_e.state.players[0].hand:
			if card.rank != CardData.QUEEN and ids.size() < count:
				ids.append(card.id)
		ok(act(loop_e, 0, "magic", {"card": loop_q, "cards": ids, "reveals": []}) == "", "Q discards %d card(s)" % count)
		ok(loop_e.state.players[0].spell_discards[0] == count and loop_e.state.players[0].hand.size() == 5 - 1 - count,
			"Q counts the discarded cards")
		ok(loop_e.state.discard.size() == count + 1, "spell and discarded cards go to the discard")

	var e := setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q", "2", "3", "4", "5"]}, {"hand": ["6", "7!", "8"], "field": [
			{"main": "9", "horizontals": ["10"]}, {"main": "2!"}]}]})
	var q := hand_rank(e, 0, CardData.QUEEN)
	var two := hand_rank(e, 0, 2)
	ok(act(e, 0, "magic", {"card": q, "cards": [two, hand_rank(e, 0, 3), hand_rank(e, 0, 4),
		hand_rank(e, 0, 5)], "reveals": []}) == "bad_target", "Q refuses four cards")
	ok(act(e, 0, "magic", {"card": q, "cards": [two, two], "reveals": []}) == "bad_target", "Q refuses repeated ids")
	ok(act(e, 0, "magic", {"card": q, "cards": [two], "reveals": [hand_rank(e, 1, 6), hand_rank(e, 1, 8)]}) == "bad_target",
		"Q refuses more reveals than discards")
	ok(act(e, 0, "magic", {"card": q, "cards": [two], "reveals": [hand_rank(e, 1, 7)]}) == "bad_target",
		"Q refuses revealing an already revealed card")
	ok(act(e, 0, "magic", {"card": q, "cards": [two], "reveals": [two]}) == "bad_target", "Q cannot reveal its own discarded card")
	ok(act(e, 0, "magic", {"card": q, "cards": [two], "reveals": []}) == "", "Q accepts a cast without reveals")

	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q", "2"]}, {"hand": ["6!"], "field": [{"main": "7!"}]}]})
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN), "cards": [hand_rank(e, 0, 2)], "reveals": []}) == "bad_target",
		"Q needs a hidden opposing card at cast time")

	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q", "2"]}, {"hand": ["6!"], "field": [{"main": "8"}], "protected": [0]}]})
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN), "cards": [hand_rank(e, 0, 2)],
		"reveals": [e.state.players[1].field[0].main.id]}) == "", "Proteção Divina does not block Q")
	ok(e.state.players[1].field[0].is_revealed(), "the protected card is revealed")

	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["Q", "2", "3", "4"]}, {"hand": ["6", "7"], "field": [
			{"main": "8", "horizontals": ["9"]}, {"main": "10!"}]}]})
	var hand_id := hand_rank(e, 1, 6)
	var main_id := e.state.players[1].field[0].main.id
	var horizontal_id := e.state.players[1].field[0].horizontals[0].id
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN),
		"cards": [hand_rank(e, 0, 2), hand_rank(e, 0, 3), hand_rank(e, 0, 4)],
		"reveals": [hand_id, main_id, horizontal_id]}) == "", "Q discards three and reveals three")
	ok(e.state.players[1].find_in_hand(hand_id).revealed and e.state.players[1].field[0].main.revealed
		and e.state.players[1].field[0].horizontals[0].revealed, "reveals in hand, main and horizontal")
	ok(last_event(e, "cards_revealed").player == 1 and last_event(e, "cards_revealed").cards.size() == 3,
		"cards_revealed event")
	ok(e.events[-2].type == "cards_discarded" and e.events[-1].type == "cards_revealed",
		"cards_discarded comes before cards_revealed")


func test_mosqueteiro_k() -> void:
	var e := setup("mosqueteiro", "mago", {"phase": "combat", "players": [
		{"hand": ["K", "K", "K"]}, {"hand": [], "field": [{"main": "9", "horizontals": ["7"]}, {"main": "2!"}]}]})
	e.state.players[0].spell_discards = [2, 1, 5]
	var main_id := e.state.players[1].field[0].main.id
	var horizontal_id := e.state.players[1].field[0].horizontals[0].id
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.KING), "target": main_id}) == "", "K weakens a field card")
	ok(e.state.players[1].field[0].main.combat_value() == 6, "K counts this turn and the previous one only")
	ok(last_event(e, "marker_added").text == "−3" and last_event(e, "marker_added").player == 1
		and int(last_event(e, "marker_added").slot) == 0 and int(last_event(e, "marker_added").card) == main_id,
		"marker_added event with the accumulated amount")
	var marker: Dictionary = e.state.players[1].field[0].main.modifiers[0]
	ok(marker["source"] == "mosqueteiro" and marker["mode"] == "add" and int(marker["amount"]) == -3, "marker shape")
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.KING), "target": main_id}) == "", "K again on the same card")
	ok(e.state.players[1].field[0].main.modifiers.size() == 1 and e.state.players[1].field[0].main.combat_value() == 3,
		"K accumulates on the same card")
	ok(last_event(e, "marker_added").text == "−6", "accumulated text")
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.KING), "target": horizontal_id}) == "", "K hits a horizontal")
	ok(e.state.players[1].field[0].horizontals[0].combat_value() == 4 and e.state.players[1].field[0].main.combat_value() == 3,
		"a separate marker on another card")
	ok(e.state.players[1].field[0].horizontals[0].modifiers.size() == 1 and last_event(e, "marker_added").text == "−3",
		"the horizontal gets its own marker")

	e = setup("mosqueteiro", "mago", {"phase": "combat", "players": [
		{"hand": ["K"]}, {"hand": [], "field": [{"main": "9", "horizontals": ["7"]}], "protected": [0]}]})
	e.state.players[0].spell_discards = [2, 1, 0]
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": e.state.players[1].field[0].main.id}) == "protected",
		"Proteção Divina blocks Tiro Certeiro")
	ok(labels(e.state.players[0].hand) == ["K"] and e.state.players[1].field[0].main.modifiers.is_empty(),
		"blocked K stays in hand and adds no marker")

	e = setup("mosqueteiro", "mago", {"phase": "combat", "players": [
		{"hand": ["K"]}, {"hand": [], "field": [{"main": "9"}]}]})
	e.state.players[0].spell_discards = [0, 0, 3]
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": 999}) == "bad_target", "K needs a card in the opponent's field")
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": e.state.players[1].field[0].main.id}) == "", "K with N = 0 is legal")
	ok(e.state.players[1].field[0].main.modifiers.is_empty() and labels(e.state.discard) == ["K"],
		"K with zero creates no marker")
	ok(last_event(e, "marker_added").is_empty(), "no marker_added event for zero")

	e = setup("mosqueteiro", "mago", {"phase": "combat", "players": [
		{"hand": ["K"]}, {"hand": [], "field": [{"main": "2!"}]}]})
	e.state.players[0].spell_discards = [3, 1, 0]
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": e.state.players[1].field[0].main.id}) == "", "K hits a revealed card")
	ok(e.state.players[1].field[0].main.combat_value() == -2, "the value may go below zero")
	ok(last_event(e, "marker_added").text == "−4", "the text shows the full amount")


func test_mosqueteiro_numeral() -> void:
	var e := setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["9", "9", "9"]}, {"hand": ["2", "3"]}]})
	e.state.players[0].spell_discards = [1, 2, 3]
	ok(act(e, 0, "numeral") == "", "Munição Extra is cast")
	ok(last_event(e, "hand_bonus_set").amount == 6, "the bonus is the sum of the 3 turns")
	ok(e.state.turn == 2 and e.state.players[0].hand_limit() == 14, "the bonus applies on the next turn")
	ok(e.state.players[0].hand_bonus == 6 and e.state.players[0].next_hand_bonus == 0, "next bonus moved to this turn")
	ok(e.state.players[0].spell_discards == [0, 1, 2], "the spell discard window rotates", e.state.players[0].spell_discards)
	ok(act(e, 0, "ready") == "" and act(e, 1, "ready") == "", "strategy ready")
	ok(act(e, 0, "ready") == "" and act(e, 1, "ready") == "", "combat ready")
	ok(e.state.turn == 3 and e.state.players[0].hand_limit() == 8, "the bonus lasts exactly one turn")
	ok(e.state.players[0].spell_discards == [0, 0, 1], "the window rotates again", e.state.players[0].spell_discards)


func test_mosqueteiro_numerals_only() -> void:
	var e := setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "Q", "9", "9", "9"]}, {"hand": ["2"]}]}, {"numerals_only": true})
	var nine := hand_rank(e, 0, 9)
	ok(e.check({"type": "magic", "player": 0, "card": hand_rank(e, 0, CardData.JACK), "cards": [nine]}) == "", "J already has its visual")
	ok(e.check({"type": "magic", "player": 0, "card": hand_rank(e, 0, CardData.QUEEN), "cards": [nine], "reveals": [hand_rank(e, 1, 2)]}) == "",
		"Q already has its visual")
	ok(act(e, 0, "numeral") == "", "Magia Numeral already has its visual")
	ok(labels(e.state.players[0].hand) == ["J", "Q"], "the three 9s leave the hand")

	e = setup("mosqueteiro", "mago", {"phase": "combat", "players": [
		{"hand": ["K"]}, {"hand": [], "field": [{"main": "4"}]}]}, {"numerals_only": true})
	e.state.players[0].spell_discards = [2, 1, 0]
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": e.state.players[1].field[0].main.id}) == "", "K already has its visual")
	ok(e.state.players[0].hand.is_empty() and e.state.players[1].field[0].main.combat_value() == 1,
		"K leaves the hand and weakens the card")


func test_mosqueteiro_ai_covering_fire() -> void:
	# No Jack while the normal horizontal is unused.
	var e := setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "5", "2", "3", "6"], "field": [{"main": "4"}]}, {"hand": ["7", "8"]}]})
	var ai := AiPlayer.new(e, 0)
	var action := ai.decide()
	ok(action.type != "magic", "AI keeps the normal horizontal before casting J", action)

	# Jack, then the extra horizontal as the very next own action.
	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "5", "2", "3", "6"], "field": [{"main": "4", "horizontals": ["7"]}]}, {"hand": ["8", "10"]}]})
	ai = AiPlayer.new(e, 0)
	var jack := hand_rank(e, 0, CardData.JACK)
	action = ai.decide()
	ok(action.type == "magic" and int(action.card) == jack, "AI casts J after the normal horizontal", action)
	ok(e.apply(action) == "", "J action applies", action)
	ok(e.state.players[0].horizontal_bonus == 1 and e.state.players[0].horizontal_count() == 1,
		"J leaves the extra horizontal open")
	action = ai.decide()
	ok(action.type == "play" and bool(action.get("horizontal", false)),
		"the extra horizontal is the next AI action", action)
	ok(e.apply(action) == "", "horizontal action applies", action)
	ok(e.state.players[0].horizontal_count() == 2, "the extra horizontal is placed")

	# Too few cards after paying the spell.
	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "5", "2", "3"], "field": [{"main": "4", "horizontals": ["7"]}]}, {"hand": ["6", "8"]}]})
	action = AiPlayer.new(e, 0).decide()
	ok(action.type != "magic", "AI does not cast J when the hand would be too small", action)

	# No numeral left for the extra horizontal.
	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "K", "K", "K", "K"], "field": [{"main": "4", "horizontals": ["7"]}]}, {"hand": ["6", "8"]}]})
	action = AiPlayer.new(e, 0).decide()
	ok(action.type != "magic", "AI does not cast J without a numeral for the extra", action)
	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "5!", "K", "K", "K"], "field": [{"main": "4", "horizontals": ["7"]}]}, {"hand": ["6", "8"]}]})
	action = AiPlayer.new(e, 0).decide()
	ok(action.type != "magic", "AI does not cast J when the only numeral is revealed", action)

	# Holding Jack and Queen, the horizontal comes before the Queen.
	e = setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "Q", "5", "2", "3"], "field": [{"main": "4", "horizontals": ["7"]}]}, {"hand": ["6", "8"]}]})
	ai = AiPlayer.new(e, 0)
	action = ai.decide()
	ok(action.type == "magic" and int(action.card) == hand_rank(e, 0, CardData.JACK), "AI casts J while holding Q", action)
	ok(e.apply(action) == "", "J action applies", action)
	action = ai.decide()
	ok(action.type == "play" and bool(action.get("horizontal", false)),
		"the horizontal comes before the Queen", action)
	ok(e.apply(action) == "", "horizontal action applies", action)
	ok(e.state.players[0].horizontal_count() == 2, "the horizontal was placed before the Queen")


func test_mosqueteiro_ai_covering_fire_redirect() -> void:
	# With redirect the opponent pays the discard, so the small own hand still leaves the extra horizontal.
	var e := setup("mosqueteiro", "mago", {"phase": "strategy", "players": [
		{"hand": ["J", "5", "2", "3"], "monster": 0, "field": [{"main": "4", "horizontals": ["7"]}]},
		{"hand": ["6", "8"]}]})
	ok(act(e, 0, "monster", {}) == "", "Recarga Rápida is armed")
	var ai := AiPlayer.new(e, 0)
	var action := ai.decide()
	ok(action.type == "magic" and int(action.card) == hand_rank(e, 0, CardData.JACK),
		"redirect lets J skip discarding from the small own hand", action)
	ok(e.apply(action) == "", "J action applies", action)
	ok(labels(e.state.players[0].hand) == ["5", "2", "3"] and e.state.players[1].hand.size() == 1,
		"the own hand only pays the Jack", [labels(e.state.players[0].hand), e.state.players[1].hand.size()])
	action = ai.decide()
	ok(action.type == "play" and bool(action.get("horizontal", false)),
		"redirect J is followed by the extra horizontal", action)
	ok(e.apply(action) == "", "horizontal action applies", action)
	ok(e.state.players[0].horizontal_count() == 2, "the extra horizontal is placed")


func test_ai_leaves_a_stuck_hand() -> void:
	# A full hand with only spells and a raw ace has nothing to place: the AI discards a spell to draw again.
	var e := setup("mosqueteiro", "mago", {"players": [
		{"hand": ["K", "J", "J", "K", "J", "K", "K", "A"]}, {"hand": ["5"]}]})
	var action := AiPlayer.new(e, 0).decide()
	ok(action.type == "discard" and e.state.players[0].hand[0].is_magic(), "AI discards when nothing can be placed", action)


func test_mosqueteiro_ai() -> void:
	var cast := {}
	for i in 20:
		var match_runner := MatchRunner.new(MatchConfig.from_dict({"characters": ["mosqueteiro", "mago"], "seed": 1 + i}))
		match_runner.run()
		ok(match_runner.problem == "", "Mosqueteiro AI match seed %d is healthy" % (1 + i), match_runner.problem)
		for event in match_runner.engine.events:
			if event.type == "magic_cast" and int(event.player) == 0:
				cast[str(event.cards[0].label).left(1)] = true
	ok(cast.has("J") and cast.has("Q") and cast.has("K"), "the AI casts J, Q and K over several seeds", cast.keys())

	var runner := MatchRunner.new(MatchConfig.from_dict({"characters": ["mosqueteiro", "mago"], "seed": 21, "reactions": 1}))
	runner.run()
	ok(runner.problem == "", "Mosqueteiro replay match is healthy", runner.problem)
	var saved: Dictionary = JSON.parse_string(JSON.stringify({"config": runner.engine.config.to_dict(), "actions": runner.engine.actions}))
	var e := MatchEngine.new(MatchConfig.from_dict(saved.config))
	for action in saved.actions:
		if e.apply(action) != "":
			ok(false, "replay accepts every Mosqueteiro action", action)
			return
	ok(e.events == runner.engine.events and e.state.winner == runner.engine.state.winner, "same events after replay")
	for p in 2:
		ok(e.state.players[p].spell_discards == runner.engine.state.players[p].spell_discards
			and e.state.players[p].redirect_discard == runner.engine.state.players[p].redirect_discard
			and e.state.players[p].hand_bonus == runner.engine.state.players[p].hand_bonus
			and e.state.players[p].next_hand_bonus == runner.engine.state.players[p].next_hand_bonus,
			"new state survives the replay")


# ---------------------------------------------------------------- §11.4

func test_reactions() -> void:
	# Variant off: the spell resolves at once, as before.
	var e := setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["J"]}, {"hand": ["J", "5"]}]})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": hand(e, 1, 1)}) == "", "spell without reactions")
	ok(e.state.pending.is_empty() and e.state.players[1].hand[1].revealed, "resolves at once")
	ok(last_event(e, "reaction_opened").is_empty(), "no reaction window")
	ok(act(e, 1, "pass") == "no_reaction", "pass with nothing pending")
	ok(act(e, 1, "react", {"card": hand(e, 1)}) == "no_reaction", "react with nothing pending")

	# Reacting cancels the spell; both cards go to the discard pile and the target stays untouched.
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["J"]}, {"hand": ["J", "5"]}]}, {"reactions": 2})
	var spell := hand(e, 0)
	var counter := hand(e, 1)
	var target := hand(e, 1, 1)
	var ids := e.state.all_cards().map(func(c: CardData) -> int: return c.id)
	ids.sort()
	ok(act(e, 0, "magic", {"card": spell, "target": target}) == "", "spell cast")
	ok(e.state.pending.player == 0 and e.state.pending.card.id == spell, "spell waits")
	ok(last_event(e, "reaction_opened").player == 1, "window for the opponent")
	var waiting := e.state.all_cards().map(func(c: CardData) -> int: return c.id)
	waiting.sort()
	ok(waiting == ids, "card conservation while pending")
	ok(act(e, 0, "draw") == "reaction_pending" and act(e, 1, "draw") == "reaction_pending", "other actions refused")
	ok(act(e, 0, "pass") == "reaction_pending", "caster cannot pass")
	ok(act(e, 1, "react", {"card": target}) == "bad_card", "wrong rank refused")
	ok(e.legal_actions(0).is_empty(), "caster has no legal action")
	var options := e.legal_actions(1)
	ok(options.size() == 2 and options.all(func(a: Dictionary) -> bool: return a.type in ["react", "pass"]),
		"reactor sees only react and pass")
	ok(act(e, 1, "react", {"card": counter}) == "", "reacts")
	ok(e.state.pending.is_empty() and e.state.players[1].reactions == 1, "pending cleared, counter up")
	ok(last_event(e, "magic_countered").player == 1 and last_event(e, "magic_countered").cards[0].label.begins_with("J"),
		"magic_countered event")
	ok(e.state.discard.size() == 2 and e.state.discard[0].id == spell and e.state.discard[1].id == counter,
		"both discarded, spell first")
	ok(e.state.players[1].hand.size() == 1 and not e.state.players[1].hand[0].revealed, "target untouched")
	var after := e.state.all_cards().map(func(c: CardData) -> int: return c.id)
	after.sort()
	ok(after == ids, "cards are kept after the reaction")

	# Passing lets the spell resolve, without a second magic_cast.
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["J"]}, {"hand": ["J", "5"]}]}, {"reactions": 1})
	target = hand(e, 1, 1)
	act(e, 0, "magic", {"card": hand(e, 0), "target": target})
	var casts := e.events.filter(func(v: Dictionary) -> bool: return v.type == "magic_cast").size()
	ok(act(e, 1, "pass") == "", "passes")
	ok(e.state.pending.is_empty() and e.state.players[1].hand[1].revealed, "effect happens")
	ok(e.events.filter(func(v: Dictionary) -> bool: return v.type == "magic_cast").size() == casts, "magic_cast emitted once")
	ok(e.state.players[1].reactions == 0, "passing spends no reaction")

	# A locked card cannot react; a wrong-rank card neither, and a locked-only hand opens no window.
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["J"]}, {"hand": ["J", "J", "5"]}]}, {"reactions": 1})
	e.state.players[1].hand[0].locked = true
	var locked_id := e.state.players[1].hand[0].id
	var free_id := e.state.players[1].hand[1].id
	target = hand(e, 1, 2)
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": target}) == "" and not e.state.pending.is_empty(), "window opens")
	ok(act(e, 1, "react", {"card": locked_id}) == "bad_card" and not e.state.pending.is_empty(), "locked card refused")
	ok(act(e, 1, "react", {"card": free_id}) == "", "unlocked same-rank card reacts")
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["J"]}, {"hand": ["J", "5"]}]}, {"reactions": 1})
	e.state.players[1].hand[0].locked = true
	target = hand(e, 1, 1)
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target": target}) == "", "spell with only a locked match resolves")
	ok(e.state.pending.is_empty() and e.state.players[1].hand[1].revealed, "no window opened")
	ok(last_event(e, "reaction_opened").is_empty(), "no reaction_opened event")

	# Both directions: player 1 casts Besta's J in the draw phase and player 0 reacts.
	e = setup("mago", "besta", {"phase": "draw", "discard": ["2"], "players": [{"hand": ["J"]}, {"hand": ["J"]}]}, {"reactions": 1})
	var recovery := e.state.discard[0].id
	ok(act(e, 1, "magic", {"card": hand(e, 1), "cards": [recovery]}) == "", "player 1 casts")
	ok(e.state.pending.player == 1 and last_event(e, "reaction_opened").player == 0, "window for player 0")
	ok(act(e, 0, "react", {"card": hand(e, 0)}) == "", "player 0 reacts")
	ok(e.state.pending.is_empty() and e.state.players[0].reactions == 1, "counter on the reacting player")
	ok(labels(e.state.players[1].hand) == [] and labels(e.state.discard) == ["2", "J", "J"],
		"spell cancelled, numeral stays in the discard", labels(e.state.discard))

	# With numerals_only on, the Besta cannot cast its spells but can still react with a Queen.
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["Q", "3"], "field": [{"main": "2"}]},
		{"hand": ["Q"]}]}, {"numerals_only": true, "reactions": 1})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "numeral": hand(e, 0, 1)}) == "", "Mago Q with the option on")
	ok(not e.state.pending.is_empty() and last_event(e, "reaction_opened").player == 1, "window for the Besta's Queen")
	ok(act(e, 1, "react", {"card": hand(e, 1)}) == "", "Besta reacts with a Queen")
	ok(e.state.pending.is_empty() and e.state.players[1].reactions == 1, "spell countered")


func test_reaction_limits() -> void:
	var e := setup("mago", "besta", {"phase": "strategy", "discard": ["6"],
		"players": [{"hand": ["Q", "Q", "Q", "K", "3"], "field": [{"main": "2"}]},
			{"hand": ["Q", "Q", "Q", "K", "4"], "field": [{"main": "5", "horizontals": ["7"]}]}]},
		{"reactions": 1, "deck": "thematic"})
	var six := e.state.discard[0].id
	# Player 0 casts twice; player 1 may react only once per phase.
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN), "slot": 0, "numeral": hand_rank(e, 0, 3)}) == "", "first Q")
	ok(not e.state.pending.is_empty() and last_event(e, "reaction_opened").player == 1, "player 1 may react")
	ok(act(e, 1, "react", {"card": hand_rank(e, 1, CardData.QUEEN)}) == "", "player 1 reacts")
	ok(e.state.players[1].reactions == 1 and e.state.players[0].reactions == 0, "only the reacting player spends")
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.QUEEN), "slot": 0, "numeral": hand_rank(e, 0, 3)}) == "",
		"second Q resolves at the limit")
	ok(e.state.pending.is_empty() and e.state.players[0].field[0].main.rank == 3, "spell took effect")

	# Player 0 still has its own reaction for player 1's spell.
	ok(act(e, 1, "magic", {"card": hand_rank(e, 1, CardData.QUEEN), "slot": 0, "numeral": six}) == "", "player 1 casts")
	ok(last_event(e, "reaction_opened").player == 0, "player 0 may react")
	ok(act(e, 0, "react", {"card": hand_rank(e, 0, CardData.QUEEN)}) == "", "player 0 reacts")
	ok(e.state.players[0].reactions == 1 and e.state.players[1].reactions == 1, "counters are per player")
	ok(act(e, 1, "magic", {"card": hand_rank(e, 1, CardData.QUEEN), "slot": 0, "numeral": six}) == "",
		"player 1's second Q resolves at the limit")
	ok(e.state.pending.is_empty() and e.state.players[1].field[0].main.id == six, "spell took effect")

	# Next phase resets both counters.
	act(e, 0, "ready")
	act(e, 1, "ready")
	ok(e.state.phase == Phase.COMBAT and e.state.players[0].reactions == 0 and e.state.players[1].reactions == 0,
		"counters reset")
	ok(act(e, 0, "magic", {"card": hand_rank(e, 0, CardData.KING), "slot": 0}) == "", "combat K announced")
	ok(not e.state.pending.is_empty() and last_event(e, "reaction_opened").player == 1, "window open again")
	ok(act(e, 1, "react", {"card": hand_rank(e, 1, CardData.KING)}) == "", "reaction available in the new phase")
	ok(e.state.players[1].reactions == 1, "counter counted again")


func test_reactions_replay() -> void:
	# JSON round trip of a match with reactions enabled.
	for reactions in [1, 3]:
		var runner := MatchRunner.new(MatchConfig.from_dict({"characters": ["mago", "besta"], "seed": 43, "reactions": reactions}))
		runner.run()
		ok(runner.problem == "", "AI match with reactions %d is healthy" % reactions, runner.problem)
		var saved_ai: Dictionary = JSON.parse_string(JSON.stringify({"config": runner.engine.config.to_dict(), "actions": runner.engine.actions}))
		var replay_ai := MatchEngine.new(MatchConfig.from_dict(saved_ai.config))
		for action in saved_ai.actions:
			if replay_ai.apply(action) != "":
				ok(false, "replay accepts every action", action)
				return
		ok(replay_ai.events == runner.engine.events and replay_ai.state.winner == runner.engine.state.winner,
			"same events after a JSON round trip")

	# Pending spells, reactions and passes replay to the same state.
	var scenario := {"phase": "strategy", "players": [{"hand": ["J", "J"]}, {"hand": ["J", "J", "5"]}]}
	var config := MatchConfig.from_dict({"characters": ["mago", "besta"], "seed": 9, "reactions": 2})
	var original := MatchEngine.new(config)
	ok(Scenario.apply(original, scenario) == "", "scenario is valid")
	ok(act(original, 0, "magic", {"card": hand(original, 0), "target": hand(original, 1, 2)}) == "", "first J")
	ok(act(original, 1, "react", {"card": hand(original, 1)}) == "", "reaction")
	ok(act(original, 0, "magic", {"card": hand(original, 0), "target": hand(original, 1, 1)}) == "", "second J")
	ok(act(original, 1, "pass") == "", "pass")
	var saved_manual: Dictionary = JSON.parse_string(JSON.stringify({"config": original.config.to_dict(), "actions": original.actions}))
	var replay_manual := MatchEngine.new(MatchConfig.from_dict(saved_manual.config))
	ok(Scenario.apply(replay_manual, scenario) == "", "replay scenario")
	for action in saved_manual.actions:
		if replay_manual.apply(action) != "":
			ok(false, "replay accepts every reaction action", action)
			return
	ok(replay_manual.events == original.events and replay_manual.state.all_cards().size() == original.state.all_cards().size(),
		"same events and cards after replay")
	ok(replay_manual.state.players[1].reactions == original.state.players[1].reactions, "same reaction counters")


func test_reactions_ai() -> void:
	for reactions in [1, 3]:
		for pair in PAIRS:
			for i in 10:
				var config := MatchConfig.from_dict({"characters": pair, "seed": 1 + i, "reactions": reactions,
					"deck": ["common", "thematic"][i % 2]})
				var runner := MatchRunner.new(config)
				runner.run()
				ok(runner.problem == "", "%s x %s reactions %d seed %d" % [pair[0], pair[1], reactions, 1 + i], runner.problem)


# ---------------------------------------------------------------- engine guarantees

func test_events_hide_information() -> void:
	var e := setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["5", "6!"]}, {}]})
	act(e, 0, "play", {"card": hand(e, 0), "slot": 0})
	ok(last_event(e, "card_played").cards[0].label == "", "a hidden card has no label")
	act(e, 0, "play", {"card": hand(e, 0), "slot": 1})
	ok(last_event(e, "card_played").cards[0].label.begins_with("6"), "a revealed card has one")


func test_bad_actions_change_nothing() -> void:
	var e := setup("mago", "besta")
	var before := e.state.players[0].hand.duplicate()
	for action in [{}, {"type": "draw"}, {"type": "nope", "player": 0}, {"type": "play", "player": 0},
			{"type": "magic", "player": 0, "card": 999}, {"type": "ready", "player": 5}, {"type": "select", "player": 0, "slot": 9}]:
		ok(e.apply(action) != "", "refused", action)
	ok(e.state.players[0].hand == before and e.actions.is_empty(), "state is untouched")


## Any sequence of legal actions keeps every card and never blocks both players.
func test_random_play() -> void:
	var seen := {}
	for i in RANDOM_GAMES:
		var pair: Array = PAIRS[i % PAIRS.size()]
		var e := setup(pair[0], pair[1], {}, {"seed": 100 + i, "deck": ["common", "thematic"][i % 2]})
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var ids := func() -> Array:
			var out := e.state.all_cards().map(func(c: CardData) -> int: return c.id)
			out.sort()
			return out
		var expected: Array = ids.call()
		for n in 400:
			if e.state.winner != -1:
				break
			var options := e.legal_actions(0) + e.legal_actions(1)
			# "ready" is one option among dozens: it gets an extra push so the phases advance.
			var ready := options.filter(func(a: Dictionary) -> bool: return a.type == "ready" and a.value)
			var pool: Array = ready if not ready.is_empty() and rng.randf() < 0.2 else options
			if pool.is_empty():
				ok(false, "someone always has a legal action")
				break
			var action: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
			seen[action.type] = true
			if e.apply(action) != "" or ids.call() != expected:
				ok(false, "legal action applies and keeps all cards", action)
				break
	# Random hands almost never gather a Magia Numeral; test_ai_matches covers it.
	seen.numeral = true
	ok(seen.size() == 13, "random play reaches every action type", seen.keys())


func test_ai_matches() -> void:
	for pair in PAIRS:
		for i in AI_GAMES:
			var config := MatchConfig.from_dict({"characters": pair, "seed": 1 + i, "draw_limit": [0, 4][i % 2],
				"deck": ["common", "thematic"][i % 2], "monster_cards": i % 5 != 0})
			var runner := MatchRunner.new(config)
			runner.run()
			ok(runner.problem == "", "%s x %s seed %d" % [pair[0], pair[1], 1 + i], runner.problem)


## Swapping the cards the AI cannot see must not change what it does.
func test_ai_does_not_cheat() -> void:
	var checked := [0]
	for pair in PAIRS:
		for i in 6:
			var runner := MatchRunner.new(MatchConfig.from_dict({"characters": pair, "seed": 500 + i}))
			runner.before_action = func(ai: AiPlayer, action: Dictionary) -> void:
				var after := ai.rng.state
				var swaps := _scramble_hidden(ai)
				ai.rng.state = ai.get_meta("rng_before")
				var again := ai.decide()
				_undo_scramble(swaps)
				ai.rng.state = after
				checked[0] += 1
				if again != action:
					ok(false, "decision changed with hidden cards", [action, again])
			for ai in runner.ais:
				ai.set_meta("rng_before", ai.rng.state)
			while runner.problem == "" and runner.engine.state.winner == -1:
				for ai in runner.ais:
					ai.set_meta("rng_before", ai.rng.state)
				if not _step_one(runner):
					break
			ok(runner.problem == "", "match is healthy", runner.problem)
	ok(checked[0] > 1000, "enough decisions were checked", checked[0])


## One decision per call, so the saved rng state always belongs to the decision being checked.
func _step_one(runner: MatchRunner) -> bool:
	for ai in runner.ais:
		ai.set_meta("rng_before", ai.rng.state)
		var action := ai.decide()
		if action.is_empty():
			continue
		runner.before_action.call(ai, action)
		runner.problem = runner.engine.apply(action)
		return true
	return false


## Trades rank and suit between the opponent's hidden cards and numerals/spells of the deck.
func _scramble_hidden(ai: AiPlayer) -> Array:
	var state := ai.engine.state
	var foe := state.players[1 - ai.player]
	var deck := state.deck.filter(func(c: CardData) -> bool: return c.is_plain_numeral())
	var hidden: Array = foe.hand.filter(func(c: CardData) -> bool: return not c.revealed and not c.is_raw_ace())
	for slot in foe.field:
		hidden.append_array(slot.cards().filter(func(c: CardData) -> bool: return not c.revealed))
	var swaps := []
	for i in mini(deck.size(), hidden.size()):
		swaps.append([hidden[i], deck[i]])
		_trade(hidden[i], deck[i])
	return swaps


func _undo_scramble(swaps: Array) -> void:
	for pair in swaps:
		_trade(pair[0], pair[1])


func _trade(a: CardData, b: CardData) -> void:
	for key in ["rank", "suit"]:
		var kept: int = a.get(key)
		a.set(key, b.get(key))
		b.set(key, kept)


func test_replay_is_identical() -> void:
	var runner := MatchRunner.new(MatchConfig.from_dict({"characters": ["besta", "anjo"], "seed": 42}))
	runner.run()
	var saved: Dictionary = JSON.parse_string(JSON.stringify({"config": runner.engine.config.to_dict(), "actions": runner.engine.actions}))
	var e := MatchEngine.new(MatchConfig.from_dict(saved.config))
	for action in saved.actions:
		if e.apply(action) != "":
			ok(false, "replay accepts every action", action)
			return
	ok(e.events == runner.engine.events and e.state.winner == runner.engine.state.winner, "same events after a JSON round trip")


# ---------------------------------------------------------------- §12.3, match stats

const STATS_FILE := "user://estatisticas_teste.cfg"  ## never the player's own file


func fresh_stats() -> MatchStats:
	if FileAccess.file_exists(STATS_FILE):
		DirAccess.remove_absolute(STATS_FILE)
	return MatchStats.new(STATS_FILE)


## A followed match in which `winner` takes the last life of the other side.
func finished_match(stats: MatchStats, mine: String, foe: String, winner: int) -> MatchEngine:
	var sides := [{"lives": 1, "field": [{"main": "3"}, {"main": "4"}]}, {"lives": 1, "field": [{"main": "3"}, {"main": "4"}]}]
	sides[winner].field = [{"main": "9"}, {"main": "10"}]
	var e := setup(mine, foe, {"phase": "combat", "players": sides})
	var before := stats.wins(mine) + stats.losses(mine)
	stats.follow(e)
	fight(e, 0, 0)
	ok(stats.wins(mine) + stats.losses(mine) == before, "nothing is recorded before the end")
	fight(e, 1, 1)
	ok(e.state.winner == winner, "the match ended", e.state.winner)
	return e


func test_stats_win_and_loss() -> void:
	var stats := fresh_stats()
	ok(stats.wins("mago") == 0 and stats.losses("mago") == 0, "a missing file reads as zero")
	finished_match(stats, "mago", "besta", 0)
	ok(stats.wins("mago") == 1 and stats.losses("mago") == 0, "a win counts for the player's character")
	ok(stats.wins("besta") == 0 and stats.losses("besta") == 0, "the opponent's character gets nothing")
	stats = fresh_stats()
	finished_match(stats, "mago", "besta", 1)
	ok(stats.wins("mago") == 0 and stats.losses("mago") == 1, "a loss counts for the player's character")
	ok(stats.wins("besta") == 0 and stats.losses("besta") == 0, "the AI's win is not recorded")
	fresh_stats()


func test_stats_two_characters_and_reload() -> void:
	var stats := fresh_stats()
	stats.record("mago", "besta", true)
	stats.record("mago", "anjo", true)
	stats.record("anjo", "mago", false)
	stats.record("mago", "besta", false)
	var again := MatchStats.new(STATS_FILE)
	ok(again.wins("mago") == 2 and again.losses("mago") == 1, "the Mago's numbers survive a reload")
	ok(again.wins("anjo") == 0 and again.losses("anjo") == 1, "the Anjo has numbers of his own")
	fresh_stats()


func test_stats_by_opponent() -> void:
	var stats := fresh_stats()
	for match_played: Array in [["besta", 0], ["besta", 0], ["besta", 1], ["anjo", 1], ["mosqueteiro", 0]]:
		finished_match(stats, "mago", match_played[0], match_played[1])
	stats = MatchStats.new(STATS_FILE)
	ok(stats.wins("mago", "besta") == 2 and stats.losses("mago", "besta") == 1, "2 wins and 1 loss against the Besta")
	ok(stats.wins("mago", "anjo") == 0 and stats.losses("mago", "anjo") == 1, "1 loss against the Anjo")
	ok(stats.wins("mago", "mosqueteiro") == 1 and stats.losses("mago", "mosqueteiro") == 0, "1 win against the Mosqueteiro")
	var won := 0
	var lost := 0
	for foe: String in Characters.IDS:
		won += stats.wins("mago", foe)
		lost += stats.losses("mago", foe)
		if foe != "mago":
			ok(stats.wins(foe) + stats.losses(foe) + stats.wins(foe, "mago") + stats.losses(foe, "mago") == 0, "the AI's character has no record", foe)
	ok(won == 3 and won == stats.wins("mago"), "the wins add up to the total", won)
	ok(lost == 2 and lost == stats.losses("mago"), "the losses add up to the total", lost)
	var file := ConfigFile.new()
	ok(file.load(STATS_FILE) == OK and Array(file.get_sections()) == ["mago"], "only the player's character is in the file", file.get_sections())
	fresh_stats()


func test_stats_player_on_the_other_side() -> void:
	var stats := fresh_stats()
	var e := setup("besta", "anjo", {"phase": "combat", "players": [
		{"lives": 1, "field": [{"main": "3"}, {"main": "4"}]}, {"field": [{"main": "9"}, {"main": "10"}]}]})
	stats.follow(e, 1)
	fight(e, 0, 0)
	fight(e, 1, 1)
	ok(stats.wins("anjo", "besta") == 1 and stats.losses("anjo") == 0, "the opponent is the other side, whichever side you are")
	ok(stats.wins("besta") + stats.losses("besta") == 0, "and it has no record")
	fresh_stats()


func test_stats_file_without_opponents() -> void:
	var stats := fresh_stats()
	var file := FileAccess.open(STATS_FILE, FileAccess.WRITE)
	file.store_string("[mago]\n\nvitorias=5\nderrotas=3\n\n[anjo]\n\nderrotas=2\n")
	file.close()
	ok(stats.wins("mago") == 5 and stats.losses("mago") == 3 and stats.losses("anjo") == 2, "the old totals are kept")
	for foe: String in Characters.IDS:
		ok(stats.wins("mago", foe) + stats.losses("mago", foe) == 0, "the old matches get no opponent", foe)
	finished_match(stats, "mago", "besta", 0)
	ok(stats.wins("mago") == 6 and stats.losses("mago") == 3 and stats.losses("anjo") == 2, "a new match adds to the old total")
	ok(stats.wins("mago", "besta") == 1 and stats.losses("mago", "besta") == 0, "and only it has an opponent")
	fresh_stats()


## The rules record the match inside the action that ends it, so the final animation has not even started.
func test_stats_saved_before_the_ending() -> void:
	var stats := fresh_stats()
	var e := setup("mago", "anjo", {"phase": "combat", "players": [
		{"field": [{"main": "9"}, {"main": "10"}]}, {"lives": 1, "field": [{"main": "3"}, {"main": "4"}]}]})
	stats.follow(e)
	var saved: Array[int] = []
	e.event_emitted.connect(func(event: Dictionary) -> void:
		if event.type == "match_ended":
			saved.append(MatchStats.new(STATS_FILE).wins("mago", "anjo")))
	fight(e, 0, 0)
	fight(e, 1, 1)
	ok(saved == [1], "already in the file when the end is announced", saved)
	fresh_stats()


func test_stats_left_halfway() -> void:
	var stats := fresh_stats()
	var e := setup("mago", "besta", {"phase": "combat", "players": [
		{"field": [{"main": "9"}, {"main": "10"}]}, {"field": [{"main": "3"}, {"main": "4"}]}]})
	stats.follow(e)
	fight(e, 0, 0)
	fight(e, 1, 1)
	ok(e.state.players[1].lives == 2 and e.state.winner == -1, "a life was lost and the match goes on")
	e = null
	ok(not FileAccess.file_exists(STATS_FILE), "leaving halfway writes nothing")


func test_stats_count_once() -> void:
	var stats := fresh_stats()
	var e := setup("mago", "besta", {"phase": "combat", "players": [
		{"field": [{"main": "9"}, {"main": "10"}]}, {"lives": 1, "field": [{"main": "3"}, {"main": "4"}]}]})
	stats.follow(e)
	stats.follow(e)
	fight(e, 0, 0)
	fight(e, 1, 1)
	ok(act(e, 0, "select", {"slot": 2}) != "", "no action is accepted after the end")
	ok(act(e, 0, "ready") != "", "not even ready")
	ok(stats.wins("mago") == 1 and stats.losses("mago") == 0, "followed twice, counted once", stats.wins("mago"))
	ok(stats.wins("mago", "besta") == 1, "once against the opponent too", stats.wins("mago", "besta"))
	fresh_stats()


func test_stats_broken_file() -> void:
	for text: String in ["[mago", "\u0001\u0002 lixo", "", "[mago]\nvitorias=\"dez\"\nderrotas=-4\n", "[mago]\nvitorias=[1, 2]\n"]:
		var stats := fresh_stats()
		var file := FileAccess.open(STATS_FILE, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		ok(stats.wins("mago") == 0 and stats.losses("mago") == 0, "a broken file reads as zero", text)
		stats.record("mago", "besta", true)
		ok(stats.wins("mago") == 1 and stats.losses("mago") == 0, "and the next match is recorded", text)
		ok(stats.wins("mago", "besta") == 1, "with its opponent", text)
	fresh_stats()
