class_name Numeral
extends Node
## A Magia Numeral na tela, igual para todo personagem. Enquanto voce pode usa-la, as tres cartas sobem com borda
## rabiscada e numero claro, e um botao se risca na mesa, deitado abaixo dos slots. Ativada, as tres caem no campo em um
## golpe so, o nome e dito, o efeito acontece e elas vao para o Cemiterio. As regras ja andaram quando ela comeca.

const TITLE := "Magia Numeral"
const MID := Vector3(0, 0.012, 2.46)
const HALF := Vector2(2.02, 0.46)  ## a mesma largura dos tres slots
const GUILLOTINE := 0
const UNDER := 1

var game: Node3D
var entrance := GUILLOTINE     ## a que esta equipada na tela de efeitos
var side := 0                  ## quem ativa: 0 = voce, 1 = o oponente
var k := 0.0                   ## 0 = ausente, 1 = inteiro
var hit := 0.0
var held := 1.0                ## a borda fica nas cartas ate elas sairem da mao
var busy := false              ## ja foi ativada
var on := false
var nines: Array[Card] = []
var frames: Array[Scrawl] = []
var slab := MeshInstance3D.new()
var text := Label3D.new()
var rows := {}                 ## a gravacao que vai para o Motion Lens
var recording := false
var _mat: ShaderMaterial
var _tw: Tween
var _view: Transform3D
var _from: Array[Transform3D] = []
var _to_slot: Array[Transform3D] = []
var _shut: Array[bool] = []             ## as que saem de costas, porque voce ainda nao as conhecia
var _hand := 1.0               ## distancia da mao ate a camera
var _trail: Array[Ribbon] = []
var _clock := 0.0
var _watch := {}               ## quem o Motion Lens acompanha agora: nome -> carta
var _leaping := false
var tune: Tune                 ## os sons proprios da Magia Numeral de quem ativa
var cry: Voice                 ## o nome da magia, enquanto e dito


func setup(main: Node3D) -> Numeral:
	game = main
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := HALF + Vector2(0.08, 0.08)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_uv(c * h)
		st.add_vertex(Vector3(c.x * h.x, 0, c.y * h.y))
	slab.mesh = st.commit()
	_mat = Kit.material("laje", {"half_size": HALF, "ink": Kit.CREAM, "paper": Kit.VOID})
	slab.material_override = _mat
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slab.position = MID
	slab.visible = false
	text.text = TITLE
	text.font = Kit.FONT
	text.font_size = 128
	text.outline_size = 0
	text.pixel_size = 0.0036
	text.modulate = Kit.CREAM
	text.shaded = false
	text.rotation.x = -PI * 0.5
	text.scale = Vector3(1, 1.35, 1)  # deitada, a letra encurta: devolve parte da altura
	text.position = Vector3(0, 0.004, 0)
	text.render_priority = 1
	slab.add_child(text)
	game.arena.add_child(slab)
	return self


## Uma magia no meio do caminho nao apaga o botao: so quando ela acaba se sabe se ele ainda vale.
func _usable() -> bool:
	if game.phase != game.Phase.STRATEGY or not game._deals.is_empty():
		return false
	return on if not game.engine.state.pending.is_empty() else game.engine.check({"type": "numeral", "player": 0}) == ""


func _process(delta: float) -> void:
	_clock += delta
	if busy:
		for name: String in _watch:
			_write(name, _clock, _watch[name].global_transform)
	else:
		var ids: Array = game.engine.numeral_cards(0).map(func(c: CardData) -> int: return c.id) if _usable() else []
		if on != not ids.is_empty() or (on and ids != nines.map(func(c: Card) -> int: return c.id if is_instance_valid(c) else -1)):
			_show(ids)
	for f in frames:
		if is_instance_valid(f):
			f.drawn = held if busy else k
	for c in nines:
		if is_instance_valid(c) and not _leaping:
			c.param("pale", 1.0 if busy else k)
	_mat.set_shader_parameter("drawn", k)
	_mat.set_shader_parameter("hit", hit)
	slab.visible = k > 0.0
	text.modulate = Color(Kit.CREAM.lerp(Kit.VOID, clampf(hit * 1.6, 0.0, 1.0)), smoothstep(0.55, 0.95, k))


func _show(ids: Array) -> void:
	var again := on and not ids.is_empty()  # outra carta entrou no lugar de uma das tres
	on = not ids.is_empty()
	if on:
		_forget()
		nines.assign(game.hand.filter(func(c: Card) -> bool: return c.id in ids))
		nines.sort_custom(func(a: Card, b: Card) -> bool: return ids.find(a.id) < ids.find(b.id))
		for i in nines.size():
			frames.append(Scrawl.new().wrap(nines[i], i))
		game.fx.sfx("card-flip", 1.5, -13.0)
	if not again:
		_to(1.0 if on else 0.0, 0.75 if on else 0.18)


func _forget() -> void:
	for f in frames:
		if is_instance_valid(f):
			f.queue_free()
	for c in nines:
		if is_instance_valid(c):
			c.param("pale", 0.0)
	frames.clear()
	nines.clear()


## Quanto a carta da mao sobe por fazer parte das tres.
func raised(c: Card) -> float:
	return k if not busy and c in nines else 0.0


func _to(goal: float, time: float) -> void:
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "k", goal, time).set_trans(Tween.TRANS_SINE)


## O toque vale dentro do contorno, na perspectiva em que ele aparece.
func touches(p: Vector2) -> bool:
	if k < 0.6 or busy:
		return false
	var poly := PackedVector2Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		poly.append(game.rig.unproject_position(slab.global_transform * Vector3(c.x * HALF.x, 0, c.y * HALF.y)))
	return Geometry2D.is_point_in_polygon(p, poly)


func hot() -> Vector2:
	return game.rig.unproject_position(slab.global_position)


## O botao afunda. As cartas esperam o que ainda estiver no ar para sair da mao.
func press() -> void:
	busy = true
	side = 0
	on = false
	game.fx.sfx("card-play", 0.8, -8.0)
	hit = 1.0
	var tw := create_tween()
	tw.tween_property(self, "hit", 0.0, 0.26).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_callback(func() -> void: _to(0.0, 0.24)).set_delay(0.10)


## O toque ja valeu, mas a carta que ainda voava mudou tudo: o botao volta a ser o que as regras disserem.
func give_up() -> void:
	busy = false
	on = false
	game._update_ready()


## A animacao inteira. "cards" sao as tres que estao na mao de quem ativa.
func play(who: int, cards: Array[Card], title: String, said: Array = []) -> void:
	side = who
	_hear(title)
	await _enter(who, cards)
	await effect(title, said)
	game.fx.only = ""
	tune = null


## So a entrada, para a tela de efeitos: as cartas dela nao sao da partida.
func rehearse(cards: Array[Card]) -> void:
	await _enter(0, cards)
	game.field[0].fill(null)
	frames.clear()
	nines.clear()
	held = 1.0
	_leaping = false
	busy = false


func _enter(who: int, cards: Array[Card]) -> void:
	busy = true
	side = who
	if nines != cards:
		_forget()
		nines = cards.duplicate()
	held = 1.0 if side == 0 else 0.0
	_watch.clear()
	_from.clear()
	_to_slot.clear()
	_shut.clear()
	_view = game.rig.goal
	_hand = game.HAND_DEPTH - 0.27 * Rig.FAR
	for i in 3:
		game._held[nines[i]] = true
		_from.append(nines[i].global_transform)
		_shut.append(side == 1 and nines[i].concealed)
		nines[i].conceal(false)
		_to_slot.append(game.slot_xf(side, i, false, true))
	if entrance == UNDER:
		await _under()
	else:
		await _guillotine()
	for c in nines:
		game._held.erase(c)


## Depois do golpe, com as tres ja no campo: o nome e dito e a magia acontece. "said" = o que as regras avisaram.
func effect(title: String, said: Array = []) -> void:
	await wait(0.16)
	if tune != null:
		game.fx.only = "magia"  # a entrada do Mago guarda os sons do golpe; do nome em diante, so os da magia
	cry = Voice.new()
	cry.game = game
	cry.mid_y = 1290.0
	cry.side = side
	cry.title = Lang.say(title)
	game.add_child(cry)
	game.fx.sfx("phase-change", 1.1 if side == 0 else 0.8, -8.0)
	_extra("sobe")
	cry.go("ink", 1.0, 0.60, Tween.TRANS_LINEAR)
	await wait(0.22)
	if side == 1:
		game.enemy.cast("numeral")
	await wait(0.40)
	var scene: Node = {"Visão Arcana": Vision, "Bênção Eterna": Sun, "Munição Extra": Drum, "Fúria Sanguinária": Saw}[title].new()
	if scene is Drum:
		await scene.count(self)
	elif scene is Saw:
		await scene.unleash(self, said)
	else:
		await scene.play(self)
	scene.queue_free()
	if cry != null:
		hush()
		await wait(0.32)
	_forget()
	held = 1.0
	_leaping = false
	busy = false
	on = false


## O nome dito some.
func hush() -> void:
	create_tween().tween_property(cry.page, "modulate:a", 0.0, 0.30).finished.connect(cry.queue_free)
	cry = null


## A cena so do efeito, para os testes: as tres ja estao no campo.
func only_effect(who: int, cards: Array[Card], title: String) -> void:
	busy = true
	side = who
	nines = cards.duplicate()
	_leaping = true
	for c in nines:
		c.param("pale", 1.0)
	_view = game.rig.goal
	_hear(title)
	await effect(title)
	game.fx.only = ""
	tune = null


## Munição Extra tem os proprios sons; durante ela, os das cartas e do golpe calam.
func _hear(title: String) -> void:
	if title in ["Visão Arcana", "Bênção Eterna"]:
		var hero: int = game.role(side)
		tune = Tune.of(game.fx, hero, Tune.NUMERAL, game.tunes[hero][Tune.NUMERAL])
		if tune != null and tune.at.has("tres"):  # o Coro canta desde a entrada
			game.fx.only = "magia"
			if not _leaping:
				get_tree().create_timer(0.297, false).timeout.connect(tune.say.bind("tres"))
	if title != "Munição Extra":
		return
	game.fx.only = "mosqueteiro-extra"
	for i in 3:
		get_tree().create_timer([0.13, 0.33, 0.53][i], false).timeout.connect(game.fx.sfx.bind("mosqueteiro-extra-vai%d" % i, 1.0, 0.0))


## So toca durante a Munição Extra.
func _extra(name: String) -> void:
	if game.fx.only == "mosqueteiro-extra":
		game.fx.sfx("mosqueteiro-extra-" + name, 1.0, 0.0)


func wait(t: float) -> void:
	await get_tree().create_timer(t, false).timeout


## Acompanha uma carta para o Motion Lens, quando um teste esta gravando.
func follow(c: Card) -> void:
	if not recording:
		return
	_watch["volta%d" % _watch.size()] = c


func _write(name: String, t: float, xf: Transform3D) -> void:
	var b := xf.basis
	var px: Vector2 = game.rig.to_px(xf.origin)
	rows.get_or_add(name, []).append({"t": t, "px": [px.x, px.y], "pos": [xf.origin.x, xf.origin.y, xf.origin.z],
			"base": [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z], "corpo": [1.0, 1.0], "bend": 0.0})


func _note(t: float) -> void:
	if recording:
		for i in 3:
			_write("carta%d" % i, t, nines[i].global_transform)


# --------------------------------------------------------------- as duas entradas

## Uma, duas, tres: cada carta salta e fica em pe no ar sobre o seu slot. Um suspiro, e as tres caem juntas.
func _guillotine() -> void:
	var keys := []
	var cues := [[0.20, _let_go]]
	for i in 3:
		var j := i - 1.0
		var l := i * 0.10
		var at: Vector2 = game.rig.to_px(_from[i].origin)
		var over := _to_slot[i].origin + (Vector3(0, 1.75, 0.55) if side == 0 else Vector3(0, 1.15, 0.40))
		var k := [_start(i)]
		if i > 0:
			k.append([l, 0.0, _from[i].origin, _from[i].basis.get_scale().x, _roll(i), 0.0, 0.0])
		k.append_array([[0.07 + l, 0.0, spot(at + Vector2(0, 46), _hand) if side == 0 else _from[i].origin - _view.basis.y * 0.14, wide(182, _hand) if side == 0 else _from[i].basis.get_scale().x * 1.05, _roll(i) * 0.5, 0.22, 0.0],
			[0.27 + l, 0.35, over + Vector3(0, 0.20, 0), 1.16, 0.0, -0.14, 0.0], [0.36 + l, 0.0, over, 1.16, 0.0, 0.0, 0.0],
			[0.63, 0.0, over + Vector3(0, 0.02, 0), 1.16, 0.0, 0.0, 0.0],
			[0.77, 0.35, over + Vector3(0, 0.46, 0.30), 1.24, 0.0, 0.36, 0.0], [0.84, 0.0, over + Vector3(0, 0.50, 0.34), 1.25, 0.0, 0.40, 0.0],
			[0.97, 1.6, _to_slot[i].origin, _to_slot[i].basis.get_scale().x, 0.0, 0.0, 1.0]])
		keys.append(k)
		cues.append([0.09 + l, func() -> void: _flick(0.95 + 0.14 * i)])
		cues.append([0.31 + l, func() -> void:
			game.fx.burst(nines[i].global_position + _view.basis.z * -0.1, 1.15, Kit.hot(side, 0.35), 0.18, false, 13.0)
			game.fx.sfx("card-play", 0.95 + 0.12 * i, -9.0)
			game.rig.shake(0.05, 0.12)])
	cues.append([0.84, func() -> void: _trails()])
	await _run(keys, 0.97, cues)
	_blow()


## As cartas mergulham na mesa, correm por baixo dela como tres calombos, a mesa incha e elas rompem para cima.
func _under() -> void:
	var keys := []
	var dive := 3.0
	for i in 3:
		var at: Vector2 = game.rig.to_px(_from[i].origin)
		var x := _to_slot[i].origin.x
		var s := _to_slot[i].basis.get_scale().x
		keys.append([_start(i), [0.08, 0.0, spot(at + Vector2(0, 30), _hand), wide(180, _hand), _roll(i) * 0.6, 0.12, 0.0],
			[0.24, 0.5, Vector3(x, 1.55, dive + 0.1), 0.86, 0.0, 0.10, 0.0], [0.36, 1.2, Vector3(x, -0.95, dive - 0.25), 0.86, 0.0, -0.25, 0.0],
			[0.37, 0.0, Vector3(x, -1.0, dive - 0.3), 0.86, 0.0, 0.0, 0.0], [0.86, 0.0, _to_slot[i].origin + Vector3(0, -0.85, 0.2), 1.0, 0.0, 0.0, 0.0],
			[1.02, 0.45, _to_slot[i].origin + Vector3(0, 1.75, 0.55), 1.20, 0.0, 0.20, 0.0], [1.12, 0.0, _to_slot[i].origin + Vector3(0, 2.05, 0.7), 1.24, 0.0, 0.40, 0.0],
			[1.24, 1.6, _to_slot[i].origin, s, 0.0, 0.0, 1.0]])
		nines[i].param("sunk", 1.0)
	var tunnel := func(t: float) -> void:
		for c in nines:
			c.visible = t < 0.325 or t > 0.862
			if t > 0.27 and t < 0.5:
				c.front = 0.8  # mergulhando, ja nao passa por cima do painel
		if t < 0.29 or t > 0.96:
			return
		for i in 3:
			var run := smoothstep(0.31 + 0.015 * i, 0.64 + 0.015 * i, t)
			var z := lerpf(dive - 0.1, _to_slot[i].origin.z, run)
			var tall := 0.42 * smoothstep(0.29, 0.40, t) + 0.33 * run + 0.75 * smoothstep(0.66, 0.85, t)
			if t > 0.70 and t < 0.87:
				tall += 0.07 * sin(t * 170.0 + i * 2.0)
			tall *= 1.0 - smoothstep(0.88, 0.96, t)
			game.arena._waves[i] = Vector4(_to_slot[i].origin.x, z, 0.0, tall)
			game.arena._wave_pace[i] = 0.0
	var cues := [[0.10, func() -> void: _flick(0.9)], [0.20, _let_go],
		[0.32, func() -> void:
			for i in 3:
				_spill(Vector3(_to_slot[i].origin.x, 0.05, dive - 0.15), 26, 3.2)
			game.fx.sfx("card-play", 0.7, -5.0)
			game.rig.shake(0.08, 0.16)],
		[0.66, func() -> void: game.rig.shake(0.10, 0.34)],
		[0.89, func() -> void:
			for i in 3:
				_spill(_to_slot[i].origin + Vector3(0, 0.25, 0), 46, 5.4)
				game.fx.burst(_to_slot[i].origin + Vector3(0, 0.08, 0), 1.25, Kit.hot(side, 0.5), 0.20, true, 15.0)
			game.fx.sfx("card-shatter", 0.9, -6.0)
			game.rig.shake(0.12, 0.2)],
		[1.12, func() -> void:
			for c in nines:
				c.param("sunk", 0.0)
			_trails()]]
	await _run(keys, 1.24, cues, 0.0, tunnel)
	for i in 3:
		game.arena._waves[i] = Vector4.ZERO
	_blow()


# --------------------------------------------------------------- pecas

func spot(px: Vector2, depth: float) -> Vector3:
	return _view * game.rig.at(px, depth)


## Tamanho que ocupa tantos pixels de largura a essa distancia.
func wide(px: float, depth: float) -> float:
	return px * Rig.HALF * depth / 540.0


func _roll(i: int) -> float:
	var x := _view.basis.inverse() * _from[i].basis.x
	return atan2(x.y, x.x)


func _start(i: int) -> Array:
	return [0.0, 0.0, _from[i].origin, _from[i].basis.get_scale().x, _roll(i), 0.0, 0.0]


func _run(keys: Array, end: float, cues: Array, since := 0.0, extra := Callable()) -> void:
	var step := func(t: float) -> void:
		while not cues.is_empty() and t >= cues[0][0]:
			(cues.pop_front()[1] as Callable).call()
		for i in 3:
			var p := _track(keys[i], t)
			var turn := _view.basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, p[4]) * Quaternion(Vector3.RIGHT, p[5])
			if _shut[i]:  # sai de costas da mao dele e vira no salto; a que voce ja conhecia vem de frente
				turn = turn * Quaternion(Vector3.UP, PI * (1.0 - smoothstep(0.07 + i * 0.10, 0.27 + i * 0.10, t)))
			turn = turn.slerp(_to_slot[i].basis.get_rotation_quaternion(), clampf(p[6], 0.0, 1.0))
			nines[i].front = 99.0 + i
			nines[i].global_transform = Transform3D(Basis(turn).scaled(Vector3.ONE * p[3]), p[2])
			for k in 2:
				if not _trail.is_empty():
					_trail[i * 2 + k].add(nines[i].global_transform * Vector3(k - 0.5, 0.0, 0))
		if extra.is_valid():
			extra.call(t)
		_note(since + t)
	cues.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var tw := create_tween()
	tw.tween_method(step, 0.0, end, end)
	await tw.finished
	for r in _trail:
		r.finish()
	_trail.clear()


func _trails() -> void:
	for k in 6:
		_trail.append(game.throws._ribbon(side, Kit.hot(side, 0.35), 0.05, 0.13))


static func _pace(keys: Array, k: int, v: int) -> Variant:
	if k == 0:
		return (keys[1][v] - keys[0][v]) * 0.0
	var ha: float = keys[k][0] - keys[k - 1][0]
	var before: Variant = (keys[k][v] - keys[k - 1][v]) / ha
	if k == keys.size() - 1:
		return before * keys[k][1]
	var hb: float = keys[k + 1][0] - keys[k][0]
	return (before * hb + (keys[k + 1][v] - keys[k][v]) / hb * ha) / (ha + hb) * keys[k][1]


## Curva suave por todos os passos, tambem no tempo.
static func _track(keys: Array, t: float) -> Array:
	var i := 0
	while i < keys.size() - 2 and t > keys[i + 1][0]:
		i += 1
	var h: float = keys[i + 1][0] - keys[i][0]
	var u := clampf((t - keys[i][0]) / h, 0.0, 1.0)
	var out := [t, 0.0]
	for v in range(2, 7):
		out.append(keys[i][v] * (2 * u * u * u - 3 * u * u + 1) + _pace(keys, i, v) * ((u * u * u - 2 * u * u + u) * h)
				+ keys[i + 1][v] * (3 * u * u - 2 * u * u * u) + _pace(keys, i + 1, v) * ((u * u * u - u * u) * h))
	return out


func _flick(pitch: float) -> void:
	game.fx.sfx("card-flip", pitch, -6.0)


func _spill(at: Vector3, count: int, speed: float) -> void:
	game.throws._chips(side, count, 0.3, {"from": at, "radius": 0.35, "aim": Vector3.UP, "spread": 0.45, "speed": speed, "gravity": 13.0, "life": 0.55, "size": Vector2(0.036, 0.07)})


func _rest(fat: float) -> void:
	for i in 3:
		nines[i].global_transform = _to_slot[i]
		nines[i].lie_down(_to_slot[i].origin.y)
		nines[i].squash(fat, fat * 0.93, 0.24)


func _let_go() -> void:
	create_tween().tween_property(self, "held", 0.0, 0.10)
	_leaping = true
	for i in 3:
		var c := nines[i]
		c.revealed = true
		(game.hand if side == 0 else game.foe_hand).erase(c)
		game.field[side][i] = c
		c.reparent(game)
		c.tween_param("rim", 0.3, 1.0, 0.12)
		c.spot = Arena.slot_pos(side, i)
	game._sync()
	game.fx.sfx("card-flip", 0.7, -3.0)


## Um golpe so, com o centro no meio das tres: mais forte que o de qualquer carta sozinha.
func _blow() -> void:
	var to := _to_slot
	var fx: Fx = game.fx
	var mid := Vector3(0, 0.05, to[1].origin.z)
	# A onda nasce na borda do grupo: debaixo delas, ergueria as dos lados antes da do meio.
	var w: int = game.arena._next_wave
	game.arena.wave(to[1].origin, 0.80, 1.15)
	game.arena._waves[w].z = 2.75
	fx.burst(mid, 3.6, Color.WHITE, 0.24, true, 21.0)
	for i in 3:
		game.throws._outline(to[i], 1.7, Color.WHITE, 0.18, 0.45, 0.12)
	_rest(1.42)
	game.throws._chips(side, 150, 0.15, {"from": mid, "radius": 1.9, "aim": Vector3.UP, "spread": 0.34, "speed": 8.6, "gravity": 14.0, "life": 0.80, "size": Vector2(0.046, 0.085)})
	game.throws._chips(side, 150, 0.45, {"from": mid, "radius": 1.7, "aim": Vector3.UP * 0.25, "spread": 1.0, "flat_disc": 1.0, "speed": 8.0, "gravity": 7.0, "life": 0.55, "size": Vector2(0.036, 0.07)})
	game.rig.shake(0.36, 0.55)
	fx.sfx("card-play", 0.50, 2.0)
	fx.sfx("card-shatter", 0.62, -4.0)
	fx.sfx("besta-k", 0.80, -5.0)
	_extra("bate")
	if tune != null and tune.at.has("clarao"):
		tune.say("clarao")
	fx.slow(0.10, 0.09, 0.14)
	if side == 0 or not game.enemy is Wizard:  # o Susto dele e longo, e o gesto da propria magia o cortaria no meio
		game.enemy.react()


# --------------------------------------------------------------- pecas dos efeitos

## As cartas do outro lado: principal e reforco, de slot em slot, e o Coringa da Zona Monstro.
func theirs() -> Array[Card]:
	var out: Array[Card] = []
	for s in 3:
		for line in [game.field, game.extra]:
			if line[1 - side][s] != null:
				out.append(line[1 - side][s])
				out.append_array(line[1 - side][s].mates)
	if game.monsters[1 - side] != null:
		out.append(game.monsters[1 - side])
	return out


## O que volta junto com o slot "s": o Coringa vai com o slot vizinho da zona dele.
func beside(s: int) -> Array[Card]:
	return theirs().filter(func(c: Card) -> bool: return s == 2 if c in game.monsters else absf(c.global_position.x - Arena.slot_pos(0, s).x) < 0.5)


func row() -> Array:
	return game.foe_hand if side == 0 else game.hand


func _home(c: Card) -> Transform3D:
	var i := row().find(c)
	if c.side == 1:
		return game._foe_xf(i, row().size())
	return game.holder.global_transform * game._hand_xf(i).scaled_local(Vector3.ONE * game.HAND_SCALE)


## Uma carta do campo volta para a mao do dono, em arco e dando "flips" cambalhotas.
func fly_home(c: Card, delay: float, time: float, high: float, flips: int) -> void:
	if delay > 0.0:
		await wait(delay)
	for line in [game.field, game.extra]:
		var s: int = line[c.side].find(c)
		if s >= 0:
			line[c.side][s] = null
	if c in game.monsters:
		game.monsters[c.side] = null
		if game.uses.has(c):
			game.uses[c].leave(0.10)
		var kept: CardData = game.engine.state.players[c.side].find_in_hand(c.id)
		if kept == null:  # com os 3 usos gastos ele vai para o Cemiterio
			c.pick_up()
			game.uses.erase(c)
			game._held[c] = true
			await game._bury(c, 0)
			game._held.erase(c)
			return
		c.revealed = kept.revealed
		if game.uses.has(c):
			game.uses[c].refill(kept.monster_uses, 0.26)
	c.mates.clear()  # os outros reforcos do slot voam por conta propria
	c.pick_up()
	game._held[c] = true
	if c.side == 0:
		c.conceal(false)
		c.reparent(game.holder)
	row().append(c)
	game._sync()
	c.front = 90.0
	c.param("rim", 0.3)
	game.fx.sfx("card-flip", randf_range(0.85, 1.1), -9.0)
	var p0 := c.global_position
	var q0 := c.global_transform.basis.get_rotation_quaternion()
	var s0 := c.global_transform.basis.get_scale().x
	follow(c)
	var view: Transform3D = game.rig.goal
	var aim := {}  # outra carta que chega abre o leque: o destino desliza ate o lugar novo em vez de saltar
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var u := t * t * (3.0 - 2.0 * t) * 0.55 + t * 0.45
		if flips == 0:  # ja vem escorregando: sai da borda na mesma velocidade
			u = 1.0 - pow(1.0 - t, 2.2)
		var real := _home(c)
		if aim.is_empty():
			aim["p"] = real.origin
		aim["p"] = aim["p"].lerp(real.origin, maxf(0.14, pow(t, 8.0)))
		var goal := Transform3D(real.basis, aim["p"])
		var spot := p0.bezier_interpolate(p0 + (Vector3.UP * high if flips > 0 else Vector3(0, 0.15, 1.3 if c.side == 0 else -1.3)), goal.origin + view.basis.y * high * 0.55, goal.origin, u)
		var turn := q0.slerp(goal.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, t))
		turn = Quaternion(view.basis.x, TAU * flips * smoothstep(0.0, 1.0, t) * (-1.0 if c.side == 1 else 1.0)) * turn
		c.global_transform = Transform3D(Basis(turn).scaled(Vector3.ONE * lerpf(s0, goal.basis.get_scale().x, u)), spot), 0.0, 1.0, time)
	await tw.finished
	c.front = 0.0 if c.side == 1 else game.HAND_FRONT
	game._held.erase(c)


## Reaparece ja deitada no topo do Cemiterio.
func _bury(c: Card) -> void:
	c.pick_up()
	c.visible = true
	c.param("burn", 0.0)
	c.param("pale", 0.0)
	c.param("rim", 1.0)
	c.clean(0.0001)
	c.spot = Arena.GRAVE
	var height: float = game._stack(game.grave.size())
	c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * 0.76), Arena.GRAVE + Vector3.UP * height)
	game.grave.append(c)
	c.lie_down(height)
	c.tween_param("reveal", 0.0, 1.0, 0.30)


## As tres reaparecem no Cemiterio.
func bury(quiet := false) -> void:
	for i in 3:
		game.field[side][i] = null
		_bury(nines[i])
	if not quiet:
		game.fx.sfx("card-play", 1.0, -10.0)
