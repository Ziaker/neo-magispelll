class_name MatchStats
extends RefCounted
## Wins and losses per character, in total and against each opponent, kept on the device. Only finished matches count
## (GDD §12.3). Matches saved before the opponent was kept stay in the total only.

const FILE := "user://estatisticas.cfg"
const WINS := "vitorias"
const LOSSES := "derrotas"
const AGAINST := "_contra_"      ## "vitorias_contra_besta", next to the total "vitorias"

var path := FILE


func _init(file := FILE) -> void:
	path = file


## Records the match when the rules end it, from the side of `player`. One that is left halfway never gets there.
func follow(engine: MatchEngine, player := 0) -> void:
	var players := engine.state.players
	var heard := _on_event.bind(players[player].character, players[engine.opponent(player)].character, player)
	if not engine.event_emitted.is_connected(heard):
		engine.event_emitted.connect(heard)


## Without `foe`, the total against everyone.
func wins(character: String, foe := "") -> int:
	return _count(_read(), character, _key(WINS, foe))


func losses(character: String, foe := "") -> int:
	return _count(_read(), character, _key(LOSSES, foe))


func record(character: String, foe: String, won: bool) -> void:
	var file := _read()
	var result := WINS if won else LOSSES
	for key: String in [result, _key(result, foe)]:
		file.set_value(character, key, _count(file, character, key) + 1)
	var error := file.save(path)
	if error != OK:
		push_warning("match stats not saved: %s" % error_string(error))


func _on_event(event: Dictionary, character: String, foe: String, player: int) -> void:
	if event.type == "match_ended":
		record(character, foe, int(event.winner) == player)


func _key(result: String, foe: String) -> String:
	return result if foe == "" else result + AGAINST + foe


## A missing or broken file reads as empty, and the next record writes a good one.
func _read() -> ConfigFile:
	var file := ConfigFile.new()
	return file if file.load(path) == OK else ConfigFile.new()


func _count(file: ConfigFile, character: String, key: String) -> int:
	var value: Variant = file.get_value(character, key, 0)
	return maxi(value, 0) if value is int else 0
