class_name Voice
extends CanvasLayer
## Anuncio de uma magia, na sequencia do GDD 5.1: anuncio, alvo, aviso com timer (se ligado), reacao e efeito.
## O nome e dito em letras de giz que formam um arco sobre a carta. Vale para os dois lados. Um por magia.
## Quem reage lanca a carta girando da mao e corta a magia ao meio.

const ASIDE := Vector2(952, 1090)  ## ao lado da mesa: com o alvo num slot, a magia nao pode ficar por cima dele
const MIDDLE := [Vector2(540, 1075), 220.0]
const DEEP := 3.0
const WINDOW := 3.0                ## segundos para reagir

signal answered(card: Card)        ## a carta com que se reage; null = o tempo acabou

var game: Node3D
var page := Control.new()
var veil := MeshInstance3D.new()
var side := 0
var aside := false               ## o alvo esta na mesa
var spell: Card
var answer: Card                   ## a carta de quem reage
var prey: Card                     ## a carta alvo, destacada ate o efeito ou a anulacao
var also: Array[Card] = []           ## os outros alvos, so marcados
var prey_front := 0.0
var loose := false                 ## a magia saiu do lugar: quem a leva agora e o contra-ataque
var blown := 0.0                   ## as letras do nome voam para longe da pancada
var slash := []                    ## risco do corte: de onde, ate onde e quanto dele ja apareceu
var trail: Array[Ribbon] = []
var twins: Array[Card] = []        ## os pedacos da magia
var title := ""
var about: Array = []
var from: Array
var back: Array
var tracks := {}                   ## trecho -> onde esta quem se move, para quem mede o movimento
var part := ""
var options: Array[Card] = []      ## com que voce pode reagir agora
var t := 0.0
# Tudo abaixo e levado por tweens.
var enter := 0.0                   ## a carta sai da mao e chega ao meio
var dock := 0.0                    ## e se recolhe para abrir espaco ao alvo
var ink := 0.0                     ## nome escrito
var say := 0.0                     ## explicacao escrita
var dark := 0.0
var clock := -1.0                  ## 1 a 0: tempo que resta; -1 = sem relogio
var clock_side := 0
var hint := ""
var hinted := 0.0
var aim := 0.0
var mid_y := 820.0              ## altura do nome quando ele e dito no meio da tela
var was := Vector2(540, 900)      ## ultimo lugar da carta, para o texto se apagar onde estava
var ticking: Tween
var _aimed: Array = []              ## a mira como foi desenhada: centro, largura e as pontas da linha
var _ghost: Array = []              ## a mira de um alvo ja solto, que se apaga onde estava
var _fade := 0.0
var _wides := {}                    ## largura ja medida: tamanho -> texto -> pixels
var _wides_of: Font                 ## e a fonte em que foram medidas
var _moving: Font                   ## a fonte do nome enquanto ele muda de tamanho: veja Kit.spare_font


func _ready() -> void:
	layer = 2
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.draw.connect(_paint)
	add_child(page)
	veil.mesh = QuadMesh.new()
	veil.mesh.size = Vector2.ONE * 60.0
	veil.material_override = Kit.material("dim")
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.visible = false
	game.add_child(veil)


func _exit_tree() -> void:
	veil.queue_free()
	_shade(0.0)


func _shade(amount: float) -> void:
	for p in game.ui.get_children():
		if p is Plate:
			p.modulate = Color(1.0 - amount, 1.0 - amount, 1.0 - amount, p.modulate.a)  # o que estava escondido continua


func go(what: String, to: float, time: float, trans := Tween.TRANS_SINE, eased := Tween.EASE_IN_OUT) -> Tween:
	var tw := create_tween()
	tw.tween_property(self, what, to, time).set_trans(trans).set_ease(eased)
	return tw


func wait(time: float) -> void:
	await game.fx.wait(time)


func eye(xf: Transform3D) -> Array:
	return game._seen(game.rig.goal.affine_inverse() * xf)


func at(px: Vector2, wide: float, depth := DEEP) -> Array:
	return [px, depth, wide * Rig.HALF / 540.0, Quaternion.IDENTITY]


## Onde a carta espera o alvo: perto de quem lancou, sem tapar a mao do outro.
func rest() -> Array:
	if aside:
		return at(ASIDE, 190)
	return at(Vector2(540, 1050 if side == 0 else 930), 190)


func _process(delta: float) -> void:
	t += delta
	offset = (game.vs - Vector2(1080, 1920)) * 0.5  # aqui tudo e medido na tela de 1080 x 1920 em que a camera foi montada
	veil.visible = dark > 0.0  # transparente, ele ainda custaria a tela inteira
	if veil.visible:
		veil.global_transform = game.rig.goal * Transform3D(Basis.IDENTITY, Vector3(0, 0, -6))
		veil.material_override.set_shader_parameter("amount", dark)
	_shade(dark)
	tracks.clear()
	if spell != null and not loose:
		var mid: Array = at(MIDDLE[0], MIDDLE[1])
		var on: Array = game._seen(game._bow(from, mid, Vector2(0, -60 if side == 0 else 40), Vector2(0, 80 if side == 0 else -60), enter, enter))
		spell.global_transform = game.rig.goal * game._bow(on, rest(), Vector2.ZERO, Vector2.ZERO, dock, dock)
		if part != "":
			tracks[part] = game.rig.goal.affine_inverse() * spell.global_transform
	if dock <= 0.0 or dock >= 1.0:
		_moving = null
	page.queue_redraw()


func spell_px() -> Vector2:
	if spell != null and not loose:
		was = game.rig.px_from(game.rig.goal, spell.global_position)
	return was


func spell_w() -> float:
	return lerpf(MIDDLE[1], rest()[2] * 540.0 / Rig.HALF, dock)


# --------------------------------------------------------------- as etapas

## 1. Anuncio.
func announce(who: int, magic: Card, name_: String, text: Array) -> void:
	side = who
	title = Lang.say(name_)
	about = text.map(Lang.say)
	from = eye(magic.global_transform)
	if who == 1 and magic.concealed:  # a que voce ja conhecia vem de frente mesmo
		magic.conceal(false)
		from[3] = (from[3] as Quaternion) * Stamp.TURNED
	(game.hand if who == 0 else game.foe_hand).erase(magic)
	magic.reparent(game)
	magic.front = 99.0
	magic.param("rim", 1.0)
	game._held[magic] = self
	game._sync()
	spell = magic
	part = "entra"
	_process(0.0)  # ja virada: a face nao pode aparecer no leque nem por um quadro
	game.fx.sfx("spell-announce", 1.06 if who == 0 else 0.92, -3.0)
	go("dark", 0.25, 0.25)
	go("enter", 1.0, 0.36).finished.connect(func(): part = "")
	go("ink", 1.0, 0.75, Tween.TRANS_LINEAR)
	game.enemy.look(Vector2(0, 0.6))
	await wait(0.78)
	_hit(0.5)
	await wait(0.45)


func _hit(k: float) -> void:
	spell.tween_param("glow", 0.0, 0.35, 0.10)
	game.fx.sparks(int(22 * k), Kit.hot(side, 0.5), {"from": spell.global_position, "radius": 0.45 * spell.scale.x, "aim": game.rig.goal.basis.z, "spread": 1.0,
			"speed": 5.0 * spell.scale.x, "gravity": 3.0 * spell.scale.x, "life": 0.5, "size": Vector2(0.03 * spell.scale.x, 0.07), "front": 99.0, "floor_y": -99.0})


## 2. Alvejar: a carta se recolhe para abrir espaco ao alvo, e a escolhida fica destacada.
func open_target() -> void:
	part = "recolhe"
	go("dock", 1.0, 0.36)
	go("dark", 0.0, 0.30)
	await wait(0.38)
	part = ""


func pick(c: Card) -> void:
	prey = c
	prey_front = c.front
	c.front = 99.0
	c.param("prey", Color(Kit.hot(side, 0.15), 1.0))
	if c.side == 0:
		game._raised[c] = true
	else:
		c.create_tween().tween_property(c.body, "scale", Vector3.ONE * 1.35, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hinted = 0.0
	go("aim", 1.0, 0.28)
	await wait(0.50)


## Varios alvos, um depois do outro: os ja escolhidos continuam marcados.
func pick_each(cards: Array[Card]) -> void:
	for i in cards.size():
		if i > 0:
			drop_prey()
			aim = 0.0
			for c: Card in cards.slice(0, i):
				c.param("prey", Color(Kit.hot(side, 0.15), 1.0))
				also.append(c)
		await pick(cards[i])


## 3. Aviso com timer, so com a opcao ligada.
func pause(seconds: float) -> void:
	hinted = 0.0
	if dock > 0.0 and not aside:
		part = "volta"
		go("dock", 0.0, 0.30)
	go("dark", 0.62, 0.25)
	go("say", 1.0, 0.45, Tween.TRANS_LINEAR)
	await wait(0.32)
	part = ""
	clock_side = side
	clock = 1.0
	await go("clock", 0.0, seconds, Tween.TRANS_LINEAR).finished
	clock = -1.0
	await go("say", 0.0, 0.15).finished


## 4. Reacao: quem tem a mesma letra tem tres segundos. Devolve a carta escolhida, ou null.
func ask(mine: Array) -> Card:
	options.assign(mine)
	clock_side = 1 - side
	hint = Lang.say("Reaja com %s!") % spell.label.left(1) if side == 1 else Lang.say("O oponente pode reagir")
	go("hinted", 1.0, 0.2)
	go("dark", 0.55, 0.25)
	for c in options:
		c.front = 99.0
		c.tween_param("glow", 0.0, 0.5, 0.2)
	clock = 1.0
	game.fx.sfx("reaction-alert", 1.0 if side == 1 else 0.88, -2.0)
	ticking = go("clock", 0.0, WINDOW, Tween.TRANS_LINEAR)
	ticking.finished.connect(func(): answered.emit(null))
	var chosen: Card = await answered
	ticking.kill()
	clock = -1.0
	hinted = 0.0
	for c in options:
		c.tween_param("glow", 0.5, 0.0, 0.12)
		if c != chosen:
			c.front = game.HAND_FRONT
	options = []
	return chosen


func react(c: Card) -> void:
	if aside:  # volta ao meio: na beira da tela, o Corte sairia dela
		go("aim", 0.0, 0.16)
		part = "volta"
		await go("dock", 0.0, 0.24).finished
		aside = false
	if c == prey:  # voce reagiu com a propria carta que era o alvo
		drop_prey()
	answer = c
	c.param("glow", 0.0)
	back = eye(c.global_transform)
	if c.side == 1 and c.concealed:
		c.conceal(false)
		back[3] = (back[3] as Quaternion) * Stamp.TURNED
	(game.hand if c.side == 0 else game.foe_hand).erase(c)
	c.reparent(game)
	c.front = 99.0
	c.param("rim", 1.0)
	game._held[c] = self
	game._sync()
	part = "corta"
	pose(c, back[0], back[2] * 540.0 / Rig.HALF, back[3], back[1])  # ja virada: a face nao pode aparecer no leque nem por um quadro
	go("aim", 0.0, 0.20)
	await _slice()
	part = ""
	drop_prey()
	var gone := [spell, answer]
	spell = null
	answer = null
	loose = false
	for k: Card in twins:
		k.queue_free()
	twins.clear()
	for k: Card in gone:
		k.param("cut_a", Vector4.ZERO)
		k.body.scale = Vector3.ONE
		lay(k)


## Chama "step" com 0 a 1 durante "time" segundos, uma vez por quadro.
func over(time: float, step: Callable) -> void:
	var u := 0.0
	while u < 1.0:
		await get_tree().process_frame
		u = minf(u + get_process_delta_time() / time, 1.0)
		step.call(u)


## Poe a carta em "px", com "wide" pixels de largura e o giro "q" visto da camera.
func pose(c: Card, px: Vector2, wide: float, q: Quaternion, depth := 2.8) -> void:
	var before := c.global_transform
	c.global_transform = game.rig.goal * Transform3D(Basis(q).scaled(Vector3.ONE * wide * Rig.HALF / 540.0 * depth), game.rig.at(px, depth))
	if c == answer:
		if part != "":
			tracks[part] = game.rig.goal.affine_inverse() * c.global_transform
		for j in 6:  # pontos entre um quadro e outro, para o rastro sair curvo
			var now: Transform3D = before.interpolate_with(c.global_transform, (j + 1) / 6.0)
			for i in trail.size():
				if is_instance_valid(trail[i]):
					trail[i].add(now * Vector3(0.46 if i == 0 else -0.46, 0.66 if i == 0 else -0.66, 0))


static func roll(a: float) -> Quaternion:
	return Quaternion(Vector3.BACK, a)


static func pitch(a: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, a)


## Recua um pouco e dispara. "from" e "to" sao as velocidades na saida e na chegada (1 = media).
static func throw(u: float, to: float, from := -0.9) -> float:
	return u * u * (3.0 - 2.0 * u) + from * u * (1.0 - u) * (1.0 - u) + to * u * u * (u - 1.0)


func tails(on: bool) -> void:
	if on:
		for i in 2:
			var r: Ribbon = game.fx.ribbon(Kit.hot(1 - side, 0.45), 0.075, 0.20)
			r.material_override.set_shader_parameter("front", 99.0)
			trail.append(r)
		return
	for r in trail:
		if is_instance_valid(r):
			r.finish()
	trail.clear()


## A pancada: um tranco curto, poucas lascas e as letras do nome voam.
func strike(px: Vector2, shake: float, chips: int) -> void:
	game.rig.shake(shake, 0.22)
	game.fx.sfx("card-shatter", 0.8, -3.0)
	game.fx.sparks(chips, Kit.hot(1 - side, 0.5), {"from": game.rig.goal * game.rig.at(px, 2.9), "radius": 0.25, "aim": game.rig.goal.basis.y, "spread": 1.0,
			"speed": 3.2, "gravity": 4.0, "life": 0.5, "size": Vector2(0.022, 0.05), "front": 99.0, "floor_y": -99.0})
	go("blown", 1.0, 0.55, Tween.TRANS_LINEAR)
	drop_prey()


## Aberturas no painel de baixo, para o rastro passar por cima dele.
func cuts() -> PackedVector2Array:
	var out := PackedVector2Array()
	for r in trail:
		if not is_instance_valid(r):
			continue
		for back_ in [1, 5, 9]:
			var n: int = r._pts.size() - back_
			if n < 4:
				continue
			var a: Vector2 = game.rig.unproject_position(r._pts[n - 4])
			var b: Vector2 = game.rig.unproject_position(r._pts[n])
			var d := (b - a).normalized() * 16.0
			var w := d.orthogonal()
			for p in [a - d - w, b + d - w, b + d + w, a - d + w]:
				out.append(p)
	return out


## Copia da magia que mostra so um pedaco dela.
func piece(a: Vector4) -> Card:
	var c := Card.new().setup(spell.rank, 0, spell.side)
	game.add_child(c)
	c._face = spell._face
	c.conceal(false)
	c.front = 99.0
	c.param("rim", 1.0)
	c.param("cut_a", a)
	twins.append(c)
	return c


## Gira deitada como um disco, abre uma curva larga e atravessa a magia, que se parte em duas.
func _slice() -> void:
	var s := 1.0 if answer.side == 0 else -1.0
	var p0: Vector2 = back[0]
	var w0: float = back[2] * 540.0 / Rig.HALF
	var hit := spell_px()
	var wide := spell_w()
	var way := Vector2(-0.86 * s, -0.51 * s)
	var c1 := p0 + Vector2(420.0 * s, -120.0 * s)
	c1.x = clampf(c1.x, 130.0, 950.0)
	var c2 := hit - way * 330.0
	var turns := TAU * 2.5 * s
	tails(true)
	game.fx.sfx("card-throw", 1.0, 0.0)
	await over(0.56, func(u: float):
		var k := throw(u, 2.2)
		var near := smoothstep(0.0, 0.5, u)
		pose(answer, p0.bezier_interpolate(c1, c2, hit, k), lerpf(w0, wide, near),
			pitch(-1.0 * near) * roll(turns * u * u) * (back[3] as Quaternion).slerp(Quaternion.IDENTITY, near), lerpf(back[1], 2.6, near)))
	# O golpe: um instante parado, com o risco atravessando a magia.
	strike(hit, 0.10, 18)
	loose = true
	var at_: Transform3D = game.rig.goal.affine_inverse() * spell.global_transform
	var normal := Vector2(-way.y, -way.x).normalized()  # na carta o y aponta para cima
	spell.param("cut_a", Vector4(normal.x, normal.y, 0, 1))
	var half := piece(Vector4(-normal.x, -normal.y, 0, 1))
	half.global_transform = spell.global_transform
	go_slash(hit - way * wide * 1.25, hit + way * wide * 1.25)
	await wait(0.06)
	var show := Vector2(540.0 - 310.0 * s, hit.y)
	var out1 := hit + way * 300.0
	var out2 := show + Vector2(-90.0 * s, -150.0 * s)
	var side_way := Vector2(-way.y, way.x)
	if side_way.dot(Vector2(normal.x, -normal.y)) < 0.0:
		side_way = -side_way
	var parts := [spell, half]
	var fall := func(u: float):
		for i in 2:
			var sign_ := 1.0 if i == 0 else -1.0
			var apart := 1.0 - pow(1.0 - minf(u / 0.45, 1.0), 3.0)
			var down := maxf(u - 0.30, 0.0) / 0.70
			var p := hit + side_way * sign_ * 38.0 * apart + way * sign_ * 26.0 * apart + Vector2(sign_ * 40.0 * down, 250.0 * down * down)
			pose(parts[i], p, wide, roll(-0.10 * sign_ * apart - 0.55 * sign_ * down * down), -at_.origin.z)
			parts[i].param("burn", clampf((u - 0.55) / 0.33, 0.0, 1.0))
			parts[i].visible = u < 0.88  # desfeito, nao abre mais o painel
	over(0.95, fall)
	await over(0.52, func(u: float):
		var k := 1.0 - pow(1.0 - u, 3.0)
		pose(answer, hit.bezier_interpolate(out1, out2, show, k), lerpf(wide, wide * 0.92, k), pitch(-1.0 * (1.0 - smoothstep(0.2, 1.0, u))) * roll(turns + TAU * 1.5 * s * k), lerpf(2.6, 2.8, k)))
	tails(false)
	await wait(0.42)
	await burn_answer()


func go_slash(a: Vector2, b: Vector2) -> void:
	slash = [a, b, 0.0, 9.0]
	await over(0.09, func(u: float): slash = [a, b, u, 9.0])
	await over(0.26, func(u: float): slash = [a.lerp(b, u * 0.6), b, 1.0, 9.0 * (1.0 - u)])
	slash = []


func burn_answer() -> void:
	go("dark", 0.0, 0.30)
	answer.tween_param("burn", 0.0, 1.0, 0.32)
	await wait(0.36)
	ink = 0.0


func lay(c: Card) -> void:
	game._held.erase(c)
	c.visible = true
	c.param("burn", 0.0)
	c.param("glow", 0.0)
	c.clean(0.0001)
	c.spot = Arena.GRAVE
	var height: float = game._stack(game.grave.size())
	c.global_transform = Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * 0.76), Arena.GRAVE + Vector3.UP * height)
	game.grave.append(c)
	c.lie_down(height)
	c.tween_param("reveal", 0.0, 1.0, 0.35)


## Tudo se apaga e o anuncio acaba.
func leave(time := 0.22) -> void:
	hinted = 0.0
	for v in ["ink", "say", "aim", "dark"]:
		go(v, 0.0, time)
	create_tween().tween_callback(queue_free).set_delay(time + 0.05)


## 5. Efeito: a carta anunciada fica livre para ele.
func release() -> Card:
	drop_prey()
	leave()
	var c := spell
	spell = null
	return c


# ------------------------------------------------------------------- traco

func rough(a: Vector2, b: Vector2, col: Color, w: float, salt: int, j := 4.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t * 7.0) % 3 * 100 + salt
	var n := maxi(2, int(a.distance_to(b) / 40.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(a.lerp(b, float(i) / n) + Vector2(rng.randf_range(-j, j), rng.randf_range(-j, j)))
	page.draw_polyline(pts, col, w, true)


func width(s: String, fs: int, font := Kit.FONT) -> float:
	if _wides_of != Kit.FONT:
		_wides_of = Kit.FONT
		_wides.clear()
	if not _wides.has(fs):
		_wides[fs] = {}
	var known: Dictionary = _wides[fs]
	if not known.has(s):
		known[s] = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return known[s]


## Texto escrito letra a letra; cada uma cai no lugar e treme como o resto do giz.
func write(s: String, mid: Vector2, fs: int, col: Color, k: float, left := false, tilt := 0.0) -> void:
	if k <= 0.0:
		return
	var turn := Transform2D(tilt, mid)
	for pass_ in 2:  # os contornos antes das letras: o de uma nao pode comer a letra vizinha
		var x := 0.0 if left else -width(s, fs) * 0.5
		for i in s.length():
			var u := clampf(k * (s.length() + 4) - i, 0.0, 4.0) / 4.0
			var wide := width(s[i], fs)
			if u > 0.0:
				var jit := Vector2(sin(i * 7.3 + floor(t * 7.0) * 2.1), cos(i * 5.1 + floor(t * 7.0) * 3.7)) * 1.6
				page.draw_set_transform_matrix(turn * Transform2D(0.0, Vector2.ONE * lerpf(1.7, 1.0, u), 0.0, Vector2(x, 0) + jit))
				var base := Vector2(0, (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5)
				if pass_ == 0:
					page.draw_string_outline(Kit.FONT, base, s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(Kit.VOID, u))
				else:
					page.draw_string(Kit.FONT, base, s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, u))
			x += wide
	page.draw_set_transform_matrix(Transform2D())


func _paint() -> void:
	var col := Kit.hot(side, 0.25)
	if _fade > 0.0:
		_mark(_ghost, col, _fade, 1.0)
	if aim > 0.0 and prey != null:
		reticle(col)
	if spell != null or ink > 0.0:
		_say_name(col)
	if not slash.is_empty():
		var a: Vector2 = slash[0]
		var b: Vector2 = slash[1]
		var k: float = slash[2]
		var w: float = slash[3]
		if w > 0.0:
			var n := (b - a).orthogonal().normalized()
			var tip := a.lerp(b, k)
			var mid := a.lerp(tip, 0.55)
			page.draw_colored_polygon([a, mid + n * w, tip, mid - n * w], Kit.hot(1 - side, 0.75))


## O alvo volta ao lugar dele na mao.
func drop_prey() -> void:
	for c in also:
		c.param("prey", Color(0, 0, 0, 0))
	also.clear()
	if prey == null:
		return
	var c := prey
	if aim > 0.0 and not _aimed.is_empty():
		_ghost = _aimed
		_fade = aim
		go("_fade", 0.0, 0.20)
	_aimed = []
	prey = null
	c.param("prey", Color(0, 0, 0, 0))
	c.front = prey_front
	game._raised.erase(c)
	if c.side == 1:
		c.create_tween().tween_property(c.body, "scale", Vector3.ONE, 0.16)


## A mira, fechada e presa a carta, e a linha que liga a magia a ela.
func reticle(col: Color) -> void:
	var p: Vector2 = game.rig.unproject_position(prey.body.global_position) - offset
	var side_px: Vector2 = game.rig.unproject_position(prey.body.global_transform * Vector3(0.5, 0, 0)) - offset
	var wide := p.distance_to(side_px) * 2.0
	_aimed = [p, wide]
	if spell != null and not loose:
		var o := spell_px()
		var way := (p - o).normalized()
		var first := o + way * spell_w() * 0.85
		var last := p - way * (wide * 0.72 + 22.0)
		if (last - first).dot(way) > 0.0:
			_aimed += [first, last]
	_mark(_aimed, col, aim, lerpf(2.4, 1.0, aim))


func _mark(mark: Array, col: Color, k: float, open: float) -> void:
	var p: Vector2 = mark[0]
	var wide: float = mark[1]
	var r := open * maxf(wide * 0.34, 34.0)
	var thick := clampf(wide * 0.035, 4.5, 7.0)
	for ink_ in [[Color(Kit.VOID, k), thick + 7.0], [Color(col.lerp(Color.WHITE, 0.25), k), thick]]:
		var pts := PackedVector2Array()
		for j in 37:
			pts.append(p + Vector2.from_angle(j * TAU / 36.0) * (r + sin(j * 3.7 * TAU / 36.0 * 3.0 + floor(t * 7.0) * 2.0) * 1.2))
		pts[36] = pts[0]
		page.draw_polyline(pts, ink_[0], ink_[1], true)
		for i in 4:
			var way := Vector2.from_angle(t * 1.4 + i * PI * 0.5)
			page.draw_line(p + way * r * 0.62, p + way * r * 1.34, ink_[0], ink_[1], true)
		page.draw_circle(p, thick * 0.5 + ink_[1] * 0.5, ink_[0])
	if mark.size() < 4:
		return
	var first: Vector2 = mark[2]
	var last: Vector2 = mark[3]
	var n := maxi(1, int(first.distance_to(last) / 34.0))
	for i in n:
		var u := (i + fmod(t * 3.0, 1.0)) / n
		if (u < k or open == 1.0) and u + 0.5 / n < 1.0:
			rough(first.lerp(last, u), first.lerp(last, u + 0.5 / n), Color(col, k), 6.0, i, 1.5)


## fundo escuro atras do texto, para a linha de mira passar por tras
func plate(text: String, at: Vector2, fs: int, k: float) -> void:
	var w := width(text, fs) + 36.0
	page.draw_rect(Rect2(at.x - w * 0.5, at.y - fs * 0.6, w, fs * 1.2), Color(Kit.VOID, 0.92 * clampf(k, 0.0, 1.0)))


func tell(col: Color, y: float) -> void:
	for i in about.size():
		plate(about[i], Vector2(540, y + i * 45), 38, say)
	for i in about.size():
		write(about[i], Vector2(540, y + i * 45), 38, Kit.CREAM, clampf(say * about.size() - i, 0.0, 1.0))


# ------------------------------------------------------------------- a voz
## As letras saem de quem lancou, voam e formam o nome em arco. No timer, elas se apagam uma a uma.
func _say_name(col: Color) -> void:
	var source := Vector2(540, 480) if side == 1 else Vector2(540, 1560)
	var mid := Vector2(540, lerpf(mid_y, 795.0 if aside else spell_px().y - 185, dock))
	var words := title.split(" ")
	var total := title.length() - words.size() + 1
	var fs := int(lerpf(minf(112.0, 112.0 * 980.0 / width(title, 112)), 50, dock))
	var font := Kit.FONT
	if dock > 0.0 and dock < 1.0:
		if _moving == null:
			_moving = Kit.spare_font()
		font = _moving
	var base_y := (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
	for pass_ in 2:  # os contornos antes das letras
		var n := 0
		for w in words.size():
			var y := mid.y
			var x := mid.x - width(title, fs, font) * 0.5 + (0.0 if w == 0 else width(" ".join(words.slice(0, w)) + " ", fs, font))
			for i in words[w].length():
				var ch := words[w][i]
				var wide := width(ch, fs, font)
				var u := smoothstep(0.0, 1.0, clampf(ink * (total + 7) - n, 0.0, 7.0) / 7.0)
				var k := (x + wide * 0.5 - 540.0) / 540.0
				var goal := Vector2(x + wide * 0.5, y + k * k * 70.0 * (1.0 - dock))
				var from_ := source + Vector2(sin(n * 2.4) * 60.0, 0)
				var p := from_.bezier_interpolate(from_ + Vector2(sin(n * 1.7) * 420.0, (goal.y - from_.y) * 0.4), goal + Vector2(0, (from_.y - goal.y) * 0.25), goal, u)
				var out := 1.0
				if clock >= 0.0:
					out = clampf(clock * total - n, 0.0, 1.0)
				if u > 0.0:
					var away := (p - was).normalized() if p.distance_to(was) > 1.0 else Vector2.UP
					p += (away * 330.0 + Vector2(sin(n * 5.1) * 90.0, -60.0)) * (1.0 - pow(1.0 - blown, 2.0)) + Vector2(0, 260.0 * blown * blown)
					var jit := Vector2(sin(n * 7.3 + floor(t * 7.0) * 2.1), cos(n * 5.1 + floor(t * 7.0) * 3.7)) * 2.0
					page.draw_set_transform_matrix(Transform2D(k * 0.16 * (1.0 - dock) + (1.0 - u) * sin(n * 3.0) * 1.2 + blown * sin(n * 2.3) * 2.6, Vector2.ONE * lerpf(0.35, 1.0, u), 0.0, p + jit))
					var base := Vector2(-wide * 0.5, base_y)
					if pass_ == 0:
						page.draw_string_outline(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 18, Color(Kit.VOID, u * (1.0 - blown)))
					else:
						var tone := col.lerp(Color.WHITE, 0.3)
						if clock >= 0.0:
							tone = Color(col, 0.28).lerp(Kit.hot(clock_side, 0.3), out)
						page.draw_string(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(tone, tone.a * minf(u * 2.0, 1.0) * (1.0 - blown)))
				x += wide
				n += 1
	page.draw_set_transform_matrix(Transform2D())
	tell(col, 1300)
	if hinted > 0.0:
		plate(hint, Vector2(540, 1250.0 if aside else spell_px().y + (200 if dock > 0.5 else 225)), 48, hinted)
		write(hint, Vector2(540, 1250.0 if aside else spell_px().y + (200 if dock > 0.5 else 225)), 48, Kit.hot(clock_side, 0.2) if clock >= 0.0 else Kit.CREAM, hinted)
	if clock >= 0.0 and hint != "":
		write(str(ceili(clock * 3.0)), spell_px() + (Vector2(0, -215) if aside else Vector2(-260, 0)), 120, Kit.hot(clock_side, 0.2), 1.0)
