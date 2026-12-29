class_name PlayerState
extends RefCounted

const START_LIVES := 3
const BASE_HAND_LIMIT := 8

var character := ""
var hand: Array[CardData] = []
var field: Array[FieldSlot] = [FieldSlot.new(), FieldSlot.new(), FieldSlot.new()]
var monster: CardData = null
var lives := START_LIVES
## Combats won in the current combat phase; 2 close the dispute.
var wins := 0
var ready := false
var draws := 0
var discards := 0
## Reactions used in the current phase.
var reactions := 0
## Bênção Eterna: +1 hand limit and +1 draw limit per activation, for the whole match.
var permanent_bonus := 0
## Reforço Angelical: extra horizontals allowed this turn.
var horizontal_bonus := 0
## Proteção Divina: own slots that opposing spells cannot target this turn.
var protected_slots: Array[int] = []
## Fúria Sanguinária suffered: last turn in which numerals above 6 burn in hand.
var rage_until := 0
## Visão Arcana cast: last turn in which the opponent's draws arrive revealed.
var vision_until := 0
## Mosqueteiro: cards his own J and Q sent to the discard in this turn and the two previous ones.
var spell_discards: Array[int] = [0, 0, 0]
## Mosqueteiro: next J or Q takes its cards from the opponent's hand.
var redirect_discard := false
## Munição Infinita: hand limit bonus waiting for the next turn.
var next_hand_bonus := 0
## Hand limit bonus of the current turn.
var hand_bonus := 0


func hand_limit() -> int:
	return BASE_HAND_LIMIT + permanent_bonus + hand_bonus


func horizontal_count() -> int:
	return field.reduce(func(n: int, s: FieldSlot) -> int: return n + s.horizontals.size(), 0)


func filled_slots() -> Array[int]:
	var out: Array[int] = []
	for i in field.size():
		if not field[i].is_empty():
			out.append(i)
	return out


func find_in_hand(card_id: int) -> CardData:
	for card in hand:
		if card.id == card_id:
			return card
	return null
