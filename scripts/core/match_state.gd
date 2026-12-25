class_name MatchState
extends RefCounted
## Plain data of a match. Only MatchEngine changes it.

enum Phase { DRAW, STRATEGY, COMBAT }

const PHASE_NAMES := ["draw", "strategy", "combat"]

var turn := 1
var phase := Phase.DRAW
## Who picks the slot first in every combat of this turn (0 or 1).
var first_player := 0
var players: Array[PlayerState] = [PlayerState.new(), PlayerState.new()]
## The last element is the top of the deck.
var deck: Array[CardData] = []
var discard: Array[CardData] = []
## Slot picked by each player for the combat being set up; -1 = not picked.
var selection: Array[int] = [-1, -1]
var combats := 0
var winner := -1
## Spell waiting for the opponent's reaction: {player, card, action}; {} = none.
var pending: Dictionary = {}


## Every card in play, in any zone.
func all_cards() -> Array[CardData]:
	var out: Array[CardData] = []
	out.append_array(deck)
	out.append_array(discard)
	if not pending.is_empty():
		var spell: CardData = pending.card
		out.append(spell)
	for p in players:
		out.append_array(p.hand)
		for slot in p.field:
			out.append_array(slot.cards())
		if p.monster != null:
			out.append(p.monster)
	return out


static func build_deck(config: MatchConfig) -> Array[CardData]:
	var out: Array[CardData] = []
	for suit in 4:
		for rank in range(2, CardData.ACE + 1):
			out.append(CardData.new(out.size(), rank, suit))
	if config.numerals_only:
		return out.filter(func(c: CardData) -> bool:
			return c.is_plain_numeral() or c.rank in [CardData.ACE, CardData.JACK,
				CardData.QUEEN, CardData.KING])
	var jokers := 2 if config.monster_cards else 0
	if config.deck == "thematic":
		for suit in 2:
			for rank in [CardData.JACK, CardData.QUEEN, CardData.KING]:
				out.append(CardData.new(out.size(), rank, suit))
		jokers = 4 if config.monster_cards else 0
		if not config.monster_cards:
			for i in 4:
				out.append(CardData.new(out.size(), CardData.ACE, i % 2))
	for i in jokers:
		out.append(CardData.new(out.size(), CardData.JOKER))
	return out
