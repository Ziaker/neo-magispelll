class_name MatchRunner
extends RefCounted
## Debug only: plays AI against AI at full speed and watches the health of the match.

var engine: MatchEngine
var ais: Array[AiPlayer] = []
## Called before each action is applied: func(ai: AiPlayer, action: Dictionary).
var before_action := Callable()
## First problem found; empty while the match is healthy.
var problem := ""

var _card_ids: Array[int]


func _init(config: MatchConfig, profiles: Array = [{}, {}], scenario := {}) -> void:
	engine = MatchEngine.new(config)
	if not scenario.is_empty():
		problem = Scenario.apply(engine, scenario)
	for p in 2:
		ais.append(AiPlayer.new(engine, p, profiles[p]))
	_card_ids = _sorted_ids()


## Runs until someone wins, `max_actions` is reached or a problem appears.
func run(max_actions := 5000) -> void:
	while problem == "" and engine.state.winner == -1:
		if engine.actions.size() >= max_actions:
			problem = "no winner after %d actions" % max_actions
		elif not step():
			problem = "stuck: no AI has anything to do"


## Lets each AI act once, alternating who goes first. False when none of them did anything.
func step() -> bool:
	var first := engine.actions.size() % 2
	if not engine.state.pending.is_empty():
		first = engine.opponent(int(engine.state.pending.player))
	var acted := false
	for p in [first, 1 - first]:
		if engine.state.winner != -1 or problem != "":
			break
		var action: Dictionary = ais[p].decide()
		if action.is_empty():
			continue
		if before_action.is_valid():
			before_action.call(ais[p], action)
		var error := engine.apply(action)
		if error != "":
			problem = "AI of player %d proposed an illegal action (%s): %s" % [p + 1, error, action]
			break
		acted = true
		if _sorted_ids() != _card_ids:
			problem = "cards were lost or duplicated by %s" % action
	return acted


func _sorted_ids() -> Array[int]:
	var out: Array[int] = []
	for card in engine.state.all_cards():
		out.append(card.id)
	out.sort()
	return out
