class_name Characters
extends RefCounted
## Roster. A new character is one CharacterRules script plus one line here.

const SCRIPTS := {
	"mago": preload("res://scripts/characters/mago.gd"),
	"besta": preload("res://scripts/characters/besta.gd"),
	"anjo": preload("res://scripts/characters/anjo.gd"),
	"mosqueteiro": preload("res://scripts/characters/mosqueteiro.gd"),
}
const IDS := ["mago", "besta", "anjo", "mosqueteiro"]

static var _rules := {}


static func get_rules(id: String) -> CharacterRules:
	if not _rules.has(id):
		_rules[id] = SCRIPTS[id].new()
	return _rules[id]
