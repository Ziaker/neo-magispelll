class_name MatchConfig
extends RefCounted
## Options chosen before a match (docs/GDD.md §12.2). The Fusão, Towers and Spotlight variants are
## out of the base code for now (creator, 2026-12-22).

const DECKS := ["common", "thematic"]
const MIN_DISCARD_LIMIT := 4
const MAX_LIMIT := 8

var characters: Array[String] = ["mago", "besta"]
var deck := "common"
var monster_cards := true
var discard_limit := MIN_DISCARD_LIMIT
## Cards each player may draw per turn; 0 = no limit besides the hand.
var draw_limit := 0
var auto_shuffle := true
## Temporary (creator, 2026-12-23): only cards 2-10, Aces, Jacks, Queens and Kings, and only Mago's spells and Magia Numeral, until the other cards have their visuals.
var numerals_only := false
## Reactions each player may make per phase; 0 = variant off.
var reactions := 0
## 0 = random match.
var rng_seed := 0


## Empty string when the options are valid.
func validate() -> String:
	if characters.size() != 2:
		return "a match needs exactly 2 characters"
	for c in characters:
		if not Characters.IDS.has(c):
			return "unknown character: %s" % c
	if characters[0] == characters[1]:
		return "the two characters must be different"
	if not DECKS.has(deck):
		return "unknown deck: %s" % deck
	if discard_limit < MIN_DISCARD_LIMIT or discard_limit > MAX_LIMIT:
		return "discard_limit must be %d-%d" % [MIN_DISCARD_LIMIT, MAX_LIMIT]
	if draw_limit < 0 or draw_limit > MAX_LIMIT:
		return "draw_limit must be 0-%d" % MAX_LIMIT
	if reactions < 0 or reactions > 3:
		return "reactions must be 0-3"
	return ""


func to_dict() -> Dictionary:
	return {"characters": characters.duplicate(), "deck": deck, "monster_cards": monster_cards,
		"discard_limit": discard_limit, "draw_limit": draw_limit, "auto_shuffle": auto_shuffle,
		"numerals_only": numerals_only, "reactions": reactions, "seed": rng_seed}


static func from_dict(d: Dictionary) -> MatchConfig:
	var c := MatchConfig.new()
	if d.has("characters"):
		c.characters.assign(d.characters)
	c.deck = str(d.get("deck", c.deck))
	c.monster_cards = bool(d.get("monster_cards", c.monster_cards))
	c.discard_limit = int(d.get("discard_limit", c.discard_limit))
	c.draw_limit = int(d.get("draw_limit", c.draw_limit))
	c.auto_shuffle = bool(d.get("auto_shuffle", c.auto_shuffle))
	c.numerals_only = bool(d.get("numerals_only", c.numerals_only))
	c.reactions = int(d.get("reactions", c.reactions))
	c.rng_seed = int(d.get("seed", c.rng_seed))
	return c
