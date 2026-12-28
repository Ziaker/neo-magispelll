class_name CharacterRules
extends RefCounted
## Everything that is exclusive to one character. MatchEngine already checked phase, locks and ownership when it
## calls these; an override only validates its targets and applies its effect.

const Phase := MatchState.Phase

var id := ""
var display_name := ""
var color := Color.WHITE
## Rank (J/Q/K) -> phase in which the spell can be cast / spell name.
var magic_phase := {}
var magic_name := {}
## Ranks whose spell already has its visual: the only ones allowed under `numerals_only`.
var drawn_magic: Array[int] = []
## Whether the Magia Numeral of this character already has its visual: needed to allow it under `numerals_only`.
var drawn_numeral := false
## Whether the monster effect of this character already has its visual: needed to allow a Joker and the effect under `numerals_only`.
var drawn_monster := false
var monster_name := ""
## True when the monster effect can be used more than once in the same turn.
var monster_repeats := false
var numeral_name := ""
## The 3 cards of the Magia Numeral must have this value.
var numeral_value := 0
## False while the spells, monster and Magia Numeral of this character are not implemented yet.
var effects_ready := true


## Empty string when the targets in `action` are legal.
func check_magic(_e: MatchEngine, _p: int, _card: CardData, _action: Dictionary) -> String:
	return "not_implemented"


## Applies the spell and returns the cards that go to the discard pile along with it.
func do_magic(_e: MatchEngine, _p: int, _card: CardData, _action: Dictionary) -> Array[CardData]:
	return []


## Target fields worth trying for this spell; MatchEngine filters them through check().
func magic_options(_e: MatchEngine, _p: int, _card: CardData) -> Array[Dictionary]:
	return []


func check_monster(_e: MatchEngine, _p: int, _action: Dictionary) -> String:
	return "not_implemented"


func do_monster(_e: MatchEngine, _p: int, _action: Dictionary) -> void:
	pass


func monster_options(_e: MatchEngine, _p: int) -> Array[Dictionary]:
	return []


## Runs after both fields were emptied and before the next turn starts.
func do_numeral(_e: MatchEngine, _p: int) -> void:
	pass


## Slot of a player's field named by action[player_key]/action[slot_key], or null when it holds no card.
func filled_slot(e: MatchEngine, owner: int, slot: Variant) -> FieldSlot:
	if (owner != 0 and owner != 1) or not e.valid_slot(slot):
		return null
	var found := e.state.players[owner].field[int(slot)]
	return null if found.is_empty() else found


## Target slot shared by Substituição Arcana and Troca Predatória: any own card, or a revealed and unprotected
## card of the opponent.
func check_exchange_slot(e: MatchEngine, p: int, action: Dictionary) -> String:
	var owner := int(action.get("target_player", p))
	var slot := filled_slot(e, owner, action.get("slot", -1))
	if slot == null:
		return "bad_target"
	if owner == p:
		return ""
	if not slot.is_revealed():
		return "hidden_target"
	return "protected" if e.is_protected(owner, int(action.slot)) else ""


## Room for one more card once the spell itself has left the hand.
func has_room_after_cast(e: MatchEngine, p: int) -> bool:
	return e.state.players[p].hand.size() - 1 < e.state.players[p].hand_limit()
