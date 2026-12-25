extends SceneTree
## Headless rule tests, one function per GDD section: every func starting with "test_" runs.

const Phase := MatchState.Phase
const PAIRS := [["mago", "besta"], ["besta", "mago"], ["mago", "anjo"], ["anjo", "mago"], ["besta", "anjo"],
	["anjo", "besta"]]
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


func test_numerals_only() -> void:
	var e := setup("mago", "besta", {}, {"numerals_only": true})
	ok(e.state.all_cards().size() == 52, "only the 36 numerals, the 4 aces, the 4 jacks, the 4 queens and the 4 kings are in play")
	ok(e.state.all_cards().all(func(c: CardData) -> bool:
		return c.is_plain_numeral() or c.rank in [CardData.ACE, CardData.JACK, CardData.QUEEN, CardData.KING]),
		"no joker")
	ok(e.state.all_cards().filter(func(c: CardData) -> bool: return c.rank == CardData.KING).size() == 4, "the 4 kings are in")
	ok(e.state.all_cards().filter(func(c: CardData) -> bool: return c.rank == CardData.ACE).size() == 4, "the 4 aces are in")
	ok(e.state.all_cards().filter(func(c: CardData) -> bool: return c.rank == CardData.QUEEN).size() == 4, "the 4 queens are in")
	ok(MatchConfig.from_dict(e.config.to_dict()).numerals_only, "the option survives a replay")
	e = setup("besta", "mago", {"phase": "strategy", "discard": ["2"], "players": [{"hand": ["Q"]}, {"field": [{"main": "10!"}]}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 0, "numeral": e.state.discard[0].id}) == "disabled", "Besta's spells wait for their visuals")
	e = setup("besta", "mago", {"phase": "strategy", "discard": ["2"], "players": [{"hand": ["Q"]}, {"field": [{"main": "10!"}]}]})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "target_player": 1, "slot": 0, "numeral": e.state.discard[0].id}) == "", "Besta's Q works with the option off")
	e = setup("mago", "besta", {"phase": "strategy", "players": [{"hand": ["Q", "3"], "field": [{"main": "2"}]}, {}]}, {"numerals_only": true})
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 0, "numeral": hand(e, 0, 1)}) == "", "Mago's Queen works with the option on")
	for reactions in [0, 1]:
		for pair in PAIRS:
			for i in 5:
				var config := MatchConfig.from_dict({"characters": pair, "numerals_only": true, "reactions": reactions, "seed": 1 + i})
				var runner := MatchRunner.new(config)
				runner.run()
				ok(runner.problem == "", "%s x %s reactions %d seed %d" % [pair[0], pair[1], reactions, 1 + i], runner.problem)
				ok(runner.engine.events.all(func(v: Dictionary) -> bool:
					return v.type != "monster_placed" and (v.type != "numeral_cast"
						or runner.engine.state.players[v.player].character == "mago")),
					"no monster, and only the Mago casts Magia Numeral")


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
	ok(e.state.players[0].hand.size() == 6, "Benção Eterna raises the draw limit per activation")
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
	ok(e.state.players[0].hand_limit() == 9, "Benção Eterna: +1 hand limit")
	e = setup("anjo", "mago", {"phase": "strategy", "players": [{"hand": ["3", "3", "A=3"]}, {"hand": [], "monster": 3}]})
	ok(act(e, 0, "numeral") == "" and e.state.players[1].hand.is_empty(), "ace counts; spent monster is discarded")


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
	e.state.players[0].hand[0].monster_uses = 3
	ok(act(e, 0, "place_monster", {"card": hand(e, 0)}) == "monster_spent", "a spent joker is dead for good")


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
	ok(act(e, 0, "magic", {"card": hand(e, 0), "slot": 1, "target_slot": 0}) == "disabled",
		"Besta's K waits for its visual")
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
	ok(act(e, 0, "numeral") == "disabled", "Besta's Magia Numeral waits for its visual")
	e = setup("besta", "mago", {"phase": "strategy", "players": [{"hand": ["6", "6", "6"]}, {}]})
	ok(act(e, 0, "numeral") == "", "Besta's Magia Numeral works with the option off")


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
