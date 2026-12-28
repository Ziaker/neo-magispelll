class_name MatchStats
extends RefCounted
## Wins and losses per character, kept on the device. Only finished matches count (GDD §12.3).

const FILE := "user://estatisticas.cfg"
const WINS := "vitorias"
const LOSSES := "derrotas"

var path := FILE


func _init(file := FILE) -> void:
	path = file


## Records the match when the rules end it, from the side of `player`. One that is left halfway never gets there.
func follow(engine: MatchEngine, player := 0) -> void:
	var heard := _on_event.bind(engine.state.players[player].character, player)
	if not engine.event_emitted.is_connected(heard):
		engine.event_emitted.connect(heard)


func wins(character: String) -> int:
	return _count(_read(), character, WINS)


func losses(character: String) -> int:
	return _count(_read(), character, LOSSES)


func record(character: String, won: bool) -> void:
	var file := _read()
	var key := WINS if won else LOSSES
	file.set_value(character, key, _count(file, character, key) + 1)
	var error := file.save(path)
	if error != OK:
		push_warning("match stats not saved: %s" % error_string(error))


func _on_event(event: Dictionary, character: String, player: int) -> void:
	if event.type == "match_ended":
		record(character, int(event.winner) == player)


## A missing or broken file reads as empty, and the next record writes a good one.
func _read() -> ConfigFile:
	var file := ConfigFile.new()
	return file if file.load(path) == OK else ConfigFile.new()


func _count(file: ConfigFile, character: String, key: String) -> int:
	var value: Variant = file.get_value(character, key, 0)
	return maxi(value, 0) if value is int else 0
