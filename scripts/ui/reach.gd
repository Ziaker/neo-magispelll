class_name Reach
extends RefCounted
## As cartas que a magia levantada pode mirar saem do lugar e chegam perto de quem joga, alem do contorno que ja acendia.
## O resto das cartas e a mesa escurecem enquanto a escolha dura.

const TIME := 0.18
const LEAN := 0.34              ## na mesa ela se ergue pela borda de la, virada para voce
const FOE_GROW := 0.42          ## quanto cresce a carta da mao do oponente
const FOE_DOWN := 52.0          ## e quanto desce para o meio da tela, em pixels

var game: Node3D
var fan := 0.0                  ## o leque do oponente se alarga para as que cresceram
var _near := {}                 ## carta -> de 0 a 1
var _lit_here := {}             ## as que so se acendem por aqui
var _dark := 0.0
var _dimmed: Array = []


func setup(main: Node3D) -> Reach:
	game = main
	return self


## Quem pode ser mirado agora.
func targets() -> Array:
	var out: Array = []
	for c: Variant in game._lit:
		if is_instance_valid(c) and not game._held.has(c):
			out.append(c)
	for c: Variant in game.casting._lit:
		if is_instance_valid(c) and not game._held.has(c):
			out.append(c)
	var jack: Card = game.dragging if game.dragging != null and game.drag_pos.distance_to(game.press_pos) > 24.0 else game.selected
	if game._casts(jack) and game._spell == null:   # o J do Mago mira a mao inteira dele
		for c: Card in game.foe_hand:
			if is_instance_valid(c) and not game._held.has(c):
				out.append(c)
	return out


func near(c: Card) -> float:
	var v: float = _near.get(c, 0.0)
	return v * v * (3.0 - 2.0 * v)


func step(delta: float) -> void:
	if _near.is_empty() and _lit_here.is_empty() and _dark == 0.0 and fan == 0.0 and game._lit.is_empty() and game.casting._lit.is_empty():
		var jack: Card = game.dragging if game.dragging != null and game.drag_pos.distance_to(game.press_pos) > 24.0 else game.selected
		if game._spell != null or not game._casts(jack):
			return
	var now := targets()
	for c: Card in now:
		if not _near.has(c):
			_near[c] = 0.0
			if c in game.foe_hand and not game._lit.has(c) and not game.casting._lit.has(c):
				_lit_here[c] = true
	for c: Variant in _lit_here.keys():   # o J do Mago nao acendia ninguem
		if not is_instance_valid(c):
			_lit_here.erase(c)
		elif c != game._model:
			c.param("glow", 0.5 * near(c))
			if not c in now and near(c) == 0.0:
				_lit_here.erase(c)
	var any_foe := false
	for c: Variant in now:
		if c in game.foe_hand:
			any_foe = true
			break
	fan = move_toward(fan, 1.0 if any_foe else 0.0, delta / TIME)
	for c: Variant in _near.keys():
		if not is_instance_valid(c):
			_near.erase(c)
			continue
		_near[c] = move_toward(_near[c], 1.0 if c in now else 0.0, delta / TIME)
		if c.is_in_group("field"):
			_lift(c, near(c))
		if _near[c] == 0.0:
			_near.erase(c)
	_shade(delta, now)


## Na mesa: sobe na direcao da camera e se inclina. So o desenho sai do lugar: o dedo continua acertando o slot.
func _lift(c: Card, v: float) -> void:
	var go: Vector3 = (game.rig.goal.origin - c.global_position) * 0.16 + Vector3(0, 0.10, 0)
	c.body.global_transform = Transform3D(Basis(Vector3.RIGHT, LEAN * v) * c.global_transform.basis, c.global_position + go * v)
	c.param("front", lerpf(Card.ON_TABLE, Card.ON_TABLE + 0.25, v))


func _shade(delta: float, now: Array) -> void:
	var goal := 1.0 if not now.is_empty() else 0.0
	if _dark == goal and goal == 0.0:
		return
	_dark = move_toward(_dark, goal, delta / TIME)
	var keep := now + _near.keys() + [   # quem esta voltando ao lugar nao pisca
			game.selected, game.dragging, game.fresh, game.mirrored, game.summon]
	for c: Variant in _dimmed:
		if is_instance_valid(c) and (c in keep or _dark == 0.0):
			c.param("dim", 0.0)
	_dimmed = []
	if _dark > 0.0:
		for c: Card in game.get_tree().get_nodes_in_group("cards"):
			if not c in keep:
				c.param("dim", 0.75 * _dark)
				_dimmed.append(c)
	for m: ShaderMaterial in [game.arena._mat] + game.arena._piles:
		m.set_shader_parameter("focus", 1.0 - 0.62 * _dark)
