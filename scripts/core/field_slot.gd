class_name FieldSlot
extends RefCounted
## One of the 3 field slots: a main card plus its horizontal reinforcements.

## Combat value of a slot with no main card.
const EMPTY_VALUE := 1

var main: CardData = null
var horizontals: Array[CardData] = []


func is_empty() -> bool:
	return main == null


func is_revealed() -> bool:
	return main != null and main.revealed


## Has horizontals or combat markers: what Destruição de Reforço can destroy.
func is_reinforced() -> bool:
	return not horizontals.is_empty() or (main != null and not main.modifiers.is_empty())


func cards() -> Array[CardData]:
	var out: Array[CardData] = []
	if main != null:
		out.append(main)
	out.append_array(horizontals)
	return out


func combat_value() -> int:
	var total := main.combat_value() if main != null else EMPTY_VALUE
	for card in horizontals:
		total += card.combat_value()
	return total


## Empties the slot and returns what was in it.
func clear() -> Array[CardData]:
	var out := cards()
	main = null
	horizontals.clear()
	return out
