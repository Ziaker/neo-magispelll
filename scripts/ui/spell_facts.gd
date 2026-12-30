class_name SpellFacts
extends RefCounted
## O que o jogo conta sobre as magias dos dois, lido das regras: o que cada uma faz, se a sua serve agora, a ultima usada e os
## efeitos em vigor. Aqui nao se desenha nada, e nada diz o que o oponente tem na mao.

const KEYS := ["J", "Q", "K", "M", "N"]  ## as tres magias, o Monstro e a Magia Numeral
const RANKS := {"J": CardData.JACK, "Q": CardData.QUEEN, "K": CardData.KING}
const PHASES := ["Compra", "Estratégia", "Combate"]
const ONLY := ["Só na Compra", "Só na Estratégia", "Só no Combate"]
const THREE := {3: "três 3", 6: "três 6", 9: "três 9"}
## Do GDD, secoes 6, 8 e 9.1. A frase do fim vale para todas.
const NUMERAL := {
	"Visão Arcana": "Revela a mão do oponente. No turno seguinte, o que ele comprar também chega revelado.",
	"Fúria Sanguinária": "O oponente descarta a mão e compra outra. Até o fim do turno seguinte, as numerais acima de 6 dele são descartadas.",
	"Bênção Eterna": "Seu limite de mão aumenta em 1 até o fim da partida.",
	"Munição Infinita": "No turno seguinte, seu limite de mão aumenta em 1 por carta que suas magias descartaram nos últimos 3 turnos."}
const AFTER := "O campo do oponente volta para a mão dele, e o Combate é pulado."

var game: Node3D


func _init(main: Node3D) -> void:
	game = main


func rules(p: int) -> CharacterRules:
	return game.engine.rules_of(p)


func spell(p: int, key: String) -> String:
	return rules(p).monster_name if key == "M" else rules(p).numeral_name if key == "N" else rules(p).magic_name[RANKS[key]]


## O que ela faz.
func text(p: int, key: String) -> String:
	var name := spell(p, key)
	if key == "N":
		return Lang.say(NUMERAL[name]) + " " + Lang.say(AFTER)
	return " ".join(game.SPELL_TEXT[name].map(Lang.say))


## Quando ela serve e do que precisa.
func when(p: int, key: String) -> String:
	if key == "M":
		return Lang.say("Estratégia ou Combate") + " · " + Lang.say("Coringa")
	if key == "N":
		return Lang.say("Estratégia") + " · " + Lang.say(THREE[rules(p).numeral_value])
	return Lang.say(PHASES[rules(p).magic_phase[RANKS[key]]]) + " · " + Lang.say("carta %s") % key


## A sua, agora: ready = da para usar; have = voce tem a carta; why = o que falta, em poucas palavras.
func state(key: String) -> Dictionary:
	var e: MatchEngine = game.engine
	var me: PlayerState = e.state.players[0]
	if key == "N":
		var many := e.numeral_cards(0).size()
		var error := e.check({"type": "numeral", "player": 0})
		var why := "Dá para usar agora"
		if error != "":
			why = Lang.say("Você tem %d das 3") % many if many < 3 else {"wrong_phase": ONLY[1], "field_not_empty": "Só com o seu campo vazio", "numeral_active": "A outra ainda está valendo"}.get(error, "Agora não")
		return {"ready": error == "", "have": many > 0, "why": why, "many": many}
	if key == "M":
		if me.monster != null:
			var ok := _any(rules(0).monster_options(e, 0), {"type": "monster"})
			var uses := me.monster.monster_uses
			var why := "Dá para usar agora" if ok else "Já gastou os 3 usos" if uses >= MatchEngine.MAX_MONSTER_USES else "Já usou neste turno" if me.monster.monster_used \
					else "Só na Estratégia e no Combate" if e.state.phase == MatchState.Phase.DRAW else "Sem alvo agora"
			return {"ready": ok, "have": true, "why": why}
		var jokers := me.hand.filter(func(c: CardData) -> bool: return c.is_joker())
		return {"ready": false, "have": not jokers.is_empty(), "why": "Sem Coringa" if jokers.is_empty() else "Ponha o Coringa na Zona Monstro"}
	var row := me.hand.filter(func(c: CardData) -> bool: return c.rank == RANKS[key])
	if row.is_empty():
		return {"ready": false, "have": false, "why": "Sem a carta"}
	for card: CardData in row:
		if _any(rules(0).magic_options(e, 0, card), {"type": "magic", "card": card.id}):
			return {"ready": true, "have": true, "why": "Dá para usar agora"}
	var phase: int = rules(0).magic_phase[RANKS[key]]
	return {"ready": false, "have": true, "why": "Trancada até a próxima Compra" if row.all(func(c: CardData) -> bool: return c.locked) else ONLY[phase] if phase != e.state.phase else "Sem alvo agora"}


func _any(options: Array[Dictionary], action: Dictionary) -> bool:
	return options.any(func(o: Dictionary) -> bool: return game.engine.check(o.merged(action).merged({"player": 0})) == "")


## O que ainda da para usar agora: os nomes das magias da mao, do Monstro na zona e da Magia Numeral.
func unused() -> Array[String]:
	var out: Array[String] = []
	for key: String in KEYS:
		if state(key).ready:
			out.append(spell(0, key))
	return out


## As cartas da sua mao que servem de magia agora.
func usable(card: CardData) -> bool:
	return card != null and card.is_magic() and _any(rules(0).magic_options(game.engine, 0, card), {"type": "magic", "card": card.id})


## A ultima que ele usou: {key, name, turn, countered}, ou {} se ainda nenhuma.
func last(p: int) -> Dictionary:
	var events: Array = game.engine.events
	var countered := false
	for i in range(events.size() - 1, -1, -1):
		var e: Dictionary = events[i]
		if e.type == "magic_countered" and int(e.player) != p:
			countered = true
		elif e.type in ["magic_cast", "monster_activated", "numeral_cast"] and int(e.player) == p:
			for key: String in KEYS:
				if spell(p, key) == e.name:
					return {"key": key, "name": e.name, "turn": int(e.turn), "countered": countered}
	return {}


## Os efeitos em vigor que nao estao escritos numa carta: [{who = de quem e a magia, key, name, turns}]. turns = quantos ainda
## valem, contando este; 0 = a partida toda.
func effects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var state: MatchState = game.engine.state
	for p in 2:
		var ps := state.players[p]
		var foe := state.players[1 - p]
		var add := func(key: String, turns: int) -> void: out.append({"who": p, "key": key, "name": spell(p, key), "turns": turns})
		if ps.permanent_bonus > 0:
			add.call("N", 0)
		if ps.vision_until >= state.turn:
			add.call("N", ps.vision_until - state.turn + 1)
		if foe.rage_until >= state.turn:
			add.call("N", foe.rage_until - state.turn + 1)
		if ps.hand_bonus > 0:
			add.call("N", 1)
		if ps.horizontal_bonus > 0:
			add.call("K" if ps.character == "anjo" else "J", 1)
		if not ps.protected_slots.is_empty():
			add.call("M", 1)
		if ps.redirect_discard:
			add.call("M", 1)
	return out


static func lasts(turns: int) -> String:
	return Lang.say("a partida toda") if turns == 0 else Lang.say("neste turno") if turns == 1 else Lang.say("mais %d turnos") % turns
