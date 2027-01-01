class_name CardData
extends RefCounted
## One physical card. Rules in docs/GDD.md §2.

const JOKER := 0
const JACK := 11
const QUEEN := 12
const KING := 13
const ACE := 14
const SUITS := ["♠", "♥", "♦", "♣"]
const LETTERS := {JOKER: "JOKER", JACK: "J", QUEEN: "Q", KING: "K", ACE: "A"}

var id := -1
var rank := 2
var suit := -1
## Both players can see it. A revealed card cannot be discarded in the draw phase.
var revealed := false
## Value copied by an Ace or by Ilusão Arcana; 0 = none.
var transformed := 0
## Visão Celestial: a locked spell cannot be cast, a locked joker cannot be placed.
var locked := false
## Combat markers in the order they were applied: {source, mode: "mul"|"add", amount}.
var modifiers: Array[Dictionary] = []
var monster_used := false
## Refilled only when a Magia Numeral sends the joker back to the hand; one that spent its 3 uses is dead for the whole match.
var monster_uses := 0


func _init(card_id := -1, card_rank := 2, card_suit := -1) -> void:
	id = card_id
	rank = card_rank
	suit = card_suit


func value() -> int:
	return transformed if transformed > 0 else rank


func combat_value() -> int:
	var total := value()
	for m in modifiers:
		total = total * int(m.amount) if m.mode == "mul" else total + int(m.amount)
	return total


func is_joker() -> bool:
	return rank == JOKER


func is_magic() -> bool:
	return rank >= JACK and rank <= KING


func is_raw_ace() -> bool:
	return rank == ACE and transformed == 0


## 2-10 or an Ace that was already transformed: the only cards allowed in a field slot.
func is_numeral() -> bool:
	return is_plain_numeral() or (rank == ACE and transformed > 0)


## 2-10 by face; an Ace never counts, transformed or not.
func is_plain_numeral() -> bool:
	return rank >= 2 and rank <= 10


## An effect already reached this card, so its placement can no longer be undone.
func is_touched() -> bool:
	return revealed or not modifiers.is_empty() or (transformed > 0 and rank != ACE)


## Everything temporary is lost in the discard pile (monster_uses stays on purpose).
func reset() -> void:
	revealed = false
	transformed = 0
	locked = false
	modifiers.clear()
	monster_used = false


func label() -> String:
	var face: String = LETTERS.get(rank, str(rank))
	var text: String = face + (SUITS[suit] if suit >= 0 else "")
	return text + "=%d" % transformed if transformed > 0 else text
