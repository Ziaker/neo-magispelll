class_name Scenario
extends RefCounted
## Debug only: puts a fresh match in an exact situation. Cards are taken from the deck, so the match always keeps
## its full set of cards.
##
## {"phase": "combat", "turn": 3, "first_player": 0,
##  "discard": ["8", "9"], "deck_top": ["A"],            deck_top[0] is the next card drawn
##  "players": [{"hand": ["J", "9♠", "A=7"], "lives": 1, "monster": 2, "protected": [0],
##               "permanent_bonus": 1, "horizontal_bonus": 1, "rage_until": 4, "vision_until": 4,
##               "field": [{"main": "9!", "horizontals": ["3"]}, null, null]}, {}]}
##
## Card text: face, optional suit (♠♥♦♣ or s h d c), "=N" for a transformed value, "!" for revealed.
## "monster" is the number of uses already spent. A player's "hand" replaces the dealt one; without it the
## dealt hand stays.

const SUIT_LETTERS := "shdc"
const ZONES := ["phase", "turn", "first_player", "discard", "deck_top", "players"]
const PLAYER_KEYS := ["hand", "field", "monster", "protected", "lives", "permanent_bonus", "horizontal_bonus",
	"rage_until", "vision_until"]


## Returns an empty string, or what is wrong with `data`.
static func apply(engine: MatchEngine, data: Dictionary) -> String:
	var state := engine.state
	for key in data:
		if not ZONES.has(key):
			return "unknown scenario key: %s" % key
	var phase := MatchState.PHASE_NAMES.find(data.get("phase", "draw"))
	if phase == -1:
		return "unknown phase: %s" % data.phase
	var players: Array = data.get("players", [])
	for p in players.size():
		if players[p].has("hand"):
			state.deck.append_array(state.players[p].hand)
			state.players[p].hand.clear()
	engine.shuffle(state.deck)
	state.phase = phase as MatchState.Phase
	state.turn = int(data.get("turn", 1))
	state.first_player = int(data.get("first_player", 0))
	for p in players.size():
		var error := _apply_player(engine, state.players[p], players[p])
		if error != "":
			return "player %d: %s" % [p + 1, error]
	for text in data.get("discard", []):
		var card := _take(state, text)
		if card == null:
			return _missing(text)
		card.reset()
		state.discard.append(card)
	var top: Array[CardData] = []
	for text in data.get("deck_top", []):
		var card := _take(state, text)
		if card == null:
			return _missing(text)
		top.push_front(card)
	state.deck.append_array(top)
	return ""


static func _apply_player(engine: MatchEngine, ps: PlayerState, data: Dictionary) -> String:
	for key in data:
		if not PLAYER_KEYS.has(key):
			return "unknown key: %s" % key
	for text in data.get("hand", []):
		var card := _take(engine.state, text)
		if card == null:
			return _missing(text)
		ps.hand.append(card)
	var field: Array = data.get("field", [])
	for i in field.size():
		if field[i] == null:
			continue
		ps.field[i].main = _take(engine.state, field[i].main)
		if ps.field[i].main == null:
			return _missing(field[i].main)
		for text in field[i].get("horizontals", []):
			var card := _take(engine.state, text)
			if card == null:
				return _missing(text)
			ps.field[i].horizontals.append(card)
	if data.has("monster"):
		ps.monster = _take(engine.state, "JOKER")
		if ps.monster == null:
			return _missing("JOKER")
		ps.monster.monster_uses = int(data.monster)
	for slot in data.get("protected", []):
		ps.protected_slots.append(int(slot))
	for key in ["lives", "permanent_bonus", "horizontal_bonus", "rage_until", "vision_until"]:
		if data.has(key):
			ps.set(key, int(data[key]))
	return ""


## Takes the described card out of the deck, or returns null when the deck has no such card.
static func _take(state: MatchState, text: String) -> CardData:
	var face := text.trim_suffix("!")
	var transformed := 0
	if "=" in face:
		transformed = int(face.get_slice("=", 1))
		face = face.get_slice("=", 0)
	var suit := -1
	if face != "JOKER" and face.length() > 1:
		var last := face.right(1)
		suit = CardData.SUITS.find(last) if CardData.SUITS.has(last) else SUIT_LETTERS.find(last)
		if suit != -1:
			face = face.left(-1)
	var rank: int = CardData.LETTERS.find_key(face) if CardData.LETTERS.values().has(face) else int(face)
	for card in state.deck:
		if card.rank == rank and (suit == -1 or card.suit == suit):
			state.deck.erase(card)
			card.transformed = transformed
			card.revealed = text.ends_with("!") or transformed > 0
			return card
	return null


static func _missing(text: String) -> String:
	return "no such card left in the deck: %s" % text
