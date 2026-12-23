extends SceneTree
## AI debug lab. Reads debug/ai_lab.json; any key can be overridden in the command line. Usage in README.md.

const DEFAULT_CONFIG := "res://debug/ai_lab.json"
const OUT_DIR := "res://debug/out"
const DEFAULTS := {
	"mode": "matches",          # matches | decision | replay
	"p1": "mago", "p2": "besta",
	"all_matchups": false,
	"games": 100,
	"seed": 1,                  # match N uses seed + N - 1
	"log": "summary",           # summary | actions | trace
	"max_actions": 5000,
	"save_replays": false,      # matches with a problem are always saved
	"replay": "",
	"match": {},
	"profiles": [{}, {}],
	"scenario": {},
}

var options := DEFAULTS.duplicate(true)
var failures := 0


func _init() -> void:
	var error := _load_options()
	if error == "":
		match options.mode:
			"matches": _run_matches()
			"decision": _show_decision()
			"replay": error = _run_replay()
			_: error = "unknown mode: %s" % options.mode
	if error != "":
		printerr("ai_lab: " + error)
	quit(1 if error != "" or failures > 0 else 0)


func _load_options() -> String:
	var overrides := {}
	for arg in OS.get_cmdline_user_args():
		var key := arg.trim_prefix("--").get_slice("=", 0).replace("-", "_")
		var text := arg.substr(arg.find("=") + 1) if "=" in arg else "true"
		var parsed := JSON.new()
		overrides[key] = parsed.data if parsed.parse(text) == OK else text
	var path := str(overrides.get("config", DEFAULT_CONFIG))
	overrides.erase("config")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return "%s is missing or is not a JSON object" % path
	for source in [data, overrides]:
		for key in source:
			if not options.has(key):
				return "unknown option: %s" % key
			options[key] = source[key]
	for profile in options.profiles:
		for key in profile:
			if not AiPlayer.DEFAULT_PROFILE.has(key):
				return "unknown AI profile key: %s" % key
	return _config(str(options.p1), str(options.p2), int(options.seed)).validate()


func _config(p1: String, p2: String, match_seed: int) -> MatchConfig:
	var data: Dictionary = options.match.duplicate()
	data.characters = [p1, p2]
	data.seed = match_seed
	return MatchConfig.from_dict(data)


# ---------------------------------------------------------------- matches

func _run_matches() -> void:
	var pairs := [[str(options.p1), str(options.p2)]]
	if options.all_matchups:
		pairs.clear()
		for a in Characters.IDS:
			for b in Characters.IDS:
				if a != b:
					pairs.append([a, b])
	var by_character := {}
	for pair in pairs:
		var stats := {"wins": [0, 0], "turns": 0, "finished": 0, "counts": {}}
		for i in int(options.games):
			_play(pair, int(options.seed) + i, stats)
		_report(pair, stats)
		for p in 2:
			var total: Array = by_character.get_or_add(pair[p], [0, 0])
			total[0] += stats.wins[p]
			total[1] += stats.finished
	if options.all_matchups:
		print("\nWin rate by character")
		for id in by_character:
			print("  %-6s %5.1f%%  (%d matches)" % [id, _percent(by_character[id][0], by_character[id][1]),
				by_character[id][1]])
	print("\n%d match(es) with a problem" % failures)


func _play(pair: Array, match_seed: int, stats: Dictionary) -> void:
	var runner := MatchRunner.new(_config(pair[0], pair[1], match_seed), options.profiles, options.scenario)
	if options.log != "summary":
		print("\n===== %s x %s, seed %d" % [pair[0], pair[1], match_seed])
		runner.engine.event_emitted.connect(_print_event.bind(runner.engine))
		if options.log == "trace":
			runner.before_action = _print_trace
	runner.run(int(options.max_actions))
	var state := runner.engine.state
	if runner.problem != "":
		failures += 1
		print("PROBLEM in %s x %s, seed %d: %s" % [pair[0], pair[1], match_seed, runner.problem])
	else:
		stats.wins[state.winner] += 1
		stats.turns += state.turn
		stats.finished += 1
	for event in runner.engine.events:
		if event.type in ["magic_cast", "monster_activated", "numeral_cast"]:
			var key := "%s · %s" % [state.players[event.player].character, event.name]
			stats.counts[key] = stats.counts.get(key, 0) + 1
	if runner.problem != "" or options.save_replays:
		_save_replay(runner, pair, match_seed)


func _report(pair: Array, stats: Dictionary) -> void:
	var done: int = stats.finished
	print("\n%s x %s: %d matches" % [pair[0], pair[1], done])
	if done == 0:
		return
	print("  wins: %s %.1f%%, %s %.1f%% · average length: %.1f turns" % [pair[0], _percent(stats.wins[0], done),
		pair[1], _percent(stats.wins[1], done), float(stats.turns) / done])
	var names: Array = stats.counts.keys()
	names.sort()
	for name in names:
		print("  %-32s %.2f per match" % [name, float(stats.counts[name]) / done])


func _percent(part: int, total: int) -> float:
	return 100.0 * part / total if total > 0 else 0.0


# ---------------------------------------------------------------- single decision

## What each AI would do right now in the configured situation, and which checks led there.
func _show_decision() -> void:
	var config := _config(str(options.p1), str(options.p2), int(options.seed))
	var runner := MatchRunner.new(config, options.profiles, options.scenario)
	if runner.problem != "":
		failures += 1
		printerr("scenario: " + runner.problem)
		return
	_print_table(runner.engine)
	for ai in runner.ais:
		_print_trace(ai, ai.decide())


# ---------------------------------------------------------------- replays

func _save_replay(runner: MatchRunner, pair: Array, match_seed: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var path := "%s/%s-%s-%d.json" % [OUT_DIR, pair[0], pair[1], match_seed]
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"config": runner.engine.config.to_dict(), "scenario": options.scenario,
		"actions": runner.engine.actions}, "\t"))
	print("replay saved: %s" % ProjectSettings.globalize_path(path))


func _run_replay() -> String:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(options.replay)))
	if not data is Dictionary:
		return "cannot read replay: %s" % options.replay
	var engine := MatchEngine.new(MatchConfig.from_dict(data.config))
	engine.event_emitted.connect(_print_event.bind(engine))
	if not data.scenario.is_empty():
		var error := Scenario.apply(engine, data.scenario)
		if error != "":
			return error
	for action in data.actions:
		var error := engine.apply(action)
		if error != "":
			return "the replay diverged (%s) at %s" % [error, action]
	print("\nreplay finished: turn %d, winner %d" % [engine.state.turn, engine.state.winner + 1])
	return ""


# ---------------------------------------------------------------- output

func _print_event(event: Dictionary, engine: MatchEngine) -> void:
	if event.type == "phase_started":
		_print_table(engine)
		return
	var data := event.duplicate()
	for key in ["type", "turn", "phase", "player"]:
		data.erase(key)
	for key in data:
		data[key] = _short(data[key])
	var who: String = engine.state.players[event.player].character if event.has("player") else "-"
	print("  %-6s %-22s %s" % [who, event.type, data if not data.is_empty() else ""])


## Card lists as plain labels; a hidden card is shown by its id.
func _short(value: Variant) -> Variant:
	if value is Array:
		return value.map(_short)
	if value is Dictionary and value.has("label"):
		return value.label if value.label != "" else "#%d" % value.id
	return value


func _print_trace(ai: AiPlayer, action: Dictionary) -> void:
	print("  [%s] %s" % [ai.engine.state.players[ai.player].character, action if not action.is_empty() else "wait"])
	for step in ai.trace:
		print("      %s %s" % ["✓" if step.matched else "·", step.name])


## The debug view shows both hands; "!" marks what the opponent can already see.
func _print_table(engine: MatchEngine) -> void:
	var state := engine.state
	print("\n— turn %d · %s · %s picks first" % [state.turn, MatchState.PHASE_NAMES[state.phase],
		state.players[state.first_player].character])
	for ps in state.players:
		var slots := ps.field.map(func(s: FieldSlot) -> String:
			return "+".join(s.cards().map(_face)) if not s.is_empty() else "_")
		print("  %-6s lives %d · field [%s] · monster %s · hand %s" % [ps.character, ps.lives, " | ".join(slots),
			"%d/3" % ps.monster.monster_uses if ps.monster != null else "-", " ".join(ps.hand.map(_face))])


func _face(card: CardData) -> String:
	return card.label() + ("!" if card.revealed else "")
