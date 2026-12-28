class_name Mirror
extends SpellFx
## Ilusão Arcana, Espelho, o efeito equipável: um espelho oval, de pé, sai do Coringa e para atrás da carta copiada, com o número dela
## no vidro. Ele desliza girando sobre si até atrás da outra carta, onde o reflexo mente: na mesa ela vale 4 e no vidro, 9. Então
## ele se deita sobre ela, e a carta passa a ser o que o espelho dizia. O movimento vem de magia_mago_blender/ilusao.py.

const SHEET := preload("res://shaders/numero.gdshader")
const CORNER := Vector3(0.268, 0.184, 1.0)  ## o número no canto da carta, do tamanho dele (o do 10 fica em 0.290)
const PIXELS := 540.0                       ## meia tela
const BLANK := 70                           ## uma casa vazia da folha de desenhos
const REST := 1.94                     ## o espelho acabou de se deitar na carta
const DOTS := 44                       ## pontos do contorno
const TALL := 1.43                     ## altura do vidro para a largura 1
const FOOT := 0.16                     ## e a dos pés
const CARD := 0.60                     ## a carta refletida, para a largura 1
const DEEP := 0.075                    ## espessura da moldura

static var _plane: PlaneMesh

var monster: Card
var source: Card                       ## a copiada
var target: Card                       ## a que recebe
var worth := 0
var joker: Array                       ## onde o anúncio deixou o Coringa, visto da câmera
var there: Array                       ## a carta copiada
var here: Array                        ## a que recebe
var _glass: MeshInstance3D             ## o número no vidro
var _leaf: MeshInstance3D              ## o mesmo número, já na carta que recebe
var _posts: Array = []                 ## os três lugares: pé do espelho e largura dele, no mundo
var _hand := 1.0
var _round := 0.0                      ## quanto ele se desvia da carta copiada no caminho


func mimic(main: Node3D, who: int, card: Card, from: Card, to: Card, value: int) -> void:
	monster = card
	source = from
	target = to
	worth = value
	game = main
	rig = main.rig
	fx = main.fx
	side = who
	joker = eye(card.global_transform)
	there = eye(flat(from))
	here = eye(flat(to))
	ready_up()
	await _open(main, who, Illusion.PLOTS.data.espelho)


## O rosto do Mago como oponente ainda não está no jogo, e o gesto de Coringa da Besta desce à mesa e cobriria a carta que recebe:
## até lá quem faz o papel dele fica quieto.
func gesture() -> void:
	pass


# ------------------------------------------------------------------ lugares

## Pose vista da câmera: centro na tela, distância, tamanho dividido pela distância e giro.
func eye(xf: Transform3D) -> Array:
	return game._seen(rig.goal.affine_inverse() * xf)


## A carta deitada no slot com a face para cima, ainda que esteja oculta.
func flat(c: Card) -> Transform3D:
	return Transform3D(Basis(Card.lying(true)), c.global_position + Vector3.UP * 0.03)


# ------------------------------------------------------------------- folhas

func sheet(value := worth, front := ABOVE) -> MeshInstance3D:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.orientation = PlaneMesh.FACE_Z
		_plane.size = Vector2(Card.W, Card.H)
		_plane.subdivide_width = 3
		_plane.subdivide_depth = 26
		_plane.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	var q := MeshInstance3D.new()
	q.mesh = _plane
	q.top_level = true
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.material_override = ShaderMaterial.new()
	q.material_override.shader = SHEET
	for v: Array in [["atlas", Kit.ATLAS], ["ink", Kit.hot(side, 0.0)], ["paper", Kit.VOID], ["number", suit(target) * 13.0 + value - 1.0], ["spot", big(value)], ["front", front]]:
		q.material_override.set_shader_parameter(v[0], v[1])
	q.visible = false
	add_child(q)
	return q


static func suit(c: Card) -> int:
	return int(c._face.y * Kit.ATLAS_COLS + c._face.x) / 13


## O número grande no meio da folha. O 10 é mais largo.
static func big(value: int) -> Vector3:
	return Vector3(0.5, 0.48, 1.85 if value == 10 else 2.7)


func corner() -> Vector3:
	return Vector3(0.290, CORNER.y, 1.0) if worth == 10 else CORNER


func set_(q: MeshInstance3D, what: String, v: Variant) -> void:
	q.material_override.set_shader_parameter(what, v)


# ------------------------------------------------------------------ a cópia

## A folha acabou de cobrir a carta que recebe: por baixo dela o número antigo vai para o lugar dele, pequeno, embaixo do naipe, e
## o canto fica vazio à espera do novo. Quando o papel se desfaz só há um número grande.
func blank() -> void:
	if target.concealed or not once("apaga", 0.0):
		return
	var index := target._face.y * Kit.ATLAS_COLS + target._face.x
	for v: Array in [["base", index], ["to_rank", BLANK - index], ["copy", 1.0]]:
		target._mats[0].set_shader_parameter(v[0], v[1])


## A carta que recebe ganha o valor.
func imprint() -> void:
	target.copied = worth
	target._printed = true
	target._mats[0].set_shader_parameter("copy", 1.0)
	target.conceal(target.concealed)


## Em cima da face da carta que recebe, onde quer que ela esteja. Na oculta, em cima do verso.
func on_card() -> Transform3D:
	var xf := target.body.global_transform
	return xf * Transform3D(Basis(Vector3.UP, PI) if target.concealed else Basis.IDENTITY, Vector3.ZERO)


## A folha já encostada na carta que recebe: o papel se desfaz e "u" leva o número do meio para o canto. Na carta oculta ele fica
## grande no verso e afunda no meio dele. No quadro em que ele chega a folha sai e quem o mostra é a carta.
func settle(q: MeshInstance3D, u: float, paper: float) -> void:
	blank()
	q.global_transform = on_card()
	if target.concealed:
		set_(q, "spot", big(worth) * Vector3(1, 1, lerpf(1.0, 0.12, u)))
		q.visible = paper < 0.91
	else:
		set_(q, "spot", big(worth).lerp(corner(), u))
		set_(q, "aura", 1.0 - smoothstep(0.55, 0.95, u))
		q.visible = not _done.has("copia")
	set_(q, "burn", paper)


## O valor passa para a carta quando o número chega ao lugar dele. Não depende da folha estar à vista: num celular lento ela pode
## sumir entre um quadro e outro.
func hand_over(u: float) -> void:
	if u > 0.995 and once("copia", 0.0):
		imprint()


## O Coringa bate de volta na Zona Monstro.
func dock(u: float, at: float) -> void:
	if t < at:
		game.fly_home(monster, joker, u)
	elif once("bate", at):
		game.at_home(monster, true)


# ------------------------------------------------------------------ o espelho

func ready_up() -> void:
	_glass = sheet(worth, 0.0)
	set_(_glass, "pale", 1.0)
	_leaf = sheet(worth, 1.3)
	set_(_leaf, "pale", 1.0)
	_hand = 1.0 if target.global_position.x >= source.global_position.x - 0.1 else -1.0
	_posts = [[game.monster_home(side).origin, 0.3], _behind(source, 280.0), _behind(target, 300.0 if here[1] < there[1] + 0.3 else 250.0)]
	if absf(target.global_position.x - source.global_position.x) < 0.3:  # na mesma coluna ele fica ao lado, para a carta copiada não sumir
		var out := -1.0 if source.global_position.x > 0.1 else 1.0
		_hand = out
		if side == 1:
			_round = out * 1.5
		else:
			_posts[2] = _behind(target, 270.0)
			_posts[2][0].x += out * wide(there[2] / Rig.HALF * PIXELS * 0.5 + 135.0 + 18.0, depth(_posts[2][0]))


## O pé do espelho, atrás de uma carta, com tantos pixels de largura.
func _behind(c: Card, pixels: float) -> Array:
	var at := c.global_position + Vector3(0, 0.02, -0.80)
	return [at, wide(pixels, depth(at + Vector3.UP * 0.8))]


func step() -> void:
	var j := piece("J")
	dock(j[2], 0.28)
	if t >= 0.28:
		monster.body.scale = Vector3(j[3], j[4], 1.0)
	var c := piece("C")
	if t > 1.0:
		target.body.scale = Vector3(c[3], c[4], 1.0)
	target.param("pale", 0.0 if target.concealed else piece("G")[4])
	_mirror()
	var n := piece("O" if target.concealed else "N")
	hand_over(n[2])
	_leaf.visible = t >= REST
	if _leaf.visible:
		settle(_leaf, n[2], n[3])
	_beats()


## Do pé em "at", com a largura "w": em pé e de frente (lay 0) ou deitado na carta com a face para cima (lay 1).
func _pose(at: Vector3, w: float, yaw: float, lay: float) -> Transform3D:
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -lerpf(deg_to_rad(8.0), PI * 0.5, lay))
	return Transform3D(turn.scaled(Vector3.ONE * w), at)


func _mirror() -> void:
	var m := piece("M")
	_glass.visible = false
	if m[3] < 0.03 or t < 0.28:
		return
	var k := clampi(int(m[2]), 0, 1)
	var u := m[2] - k
	var a: Array = _posts[k]
	var b: Array = _posts[k + 1]
	var at: Vector3 = (a[0] as Vector3).lerp(b[0], u)
	if k == 1:
		if b[0].z > a[0].z + 0.5:  # vem para perto: primeiro sai de lado, depois avança, sem passar na frente da carta copiada
			at.x = lerpf(a[0].x, b[0].x, smoothstep(0.0, 0.55, u))
			at.z = lerpf(a[0].z, b[0].z, smoothstep(0.42, 1.0, u))
		at.x += _round * sin(PI * clampf(u, 0.0, 1.0))
	var w: float = lerpf(a[1], b[1], u) * m[3]
	var lay := m[1]
	if lay > 0.0:  # deita-se em cima da carta: o pé escorrega para a borda de baixo dela e a moldura fica do tamanho dela
		at = at.lerp(target.global_position + Vector3(0, 0.05, 0.715), lay)
		w = lerpf(w, 1.0, lay)
	var xf := _pose(at, w, deg_to_rad(m[0] * 360.0 * _hand + m[5]), lay)
	var facing := xf.basis.z.dot(rig.goal.origin - (xf * Vector3(0, 0.7, 0))) > 0.0
	var soft := smoothstep(0.0, 1.0, lay)
	var line := _outline(soft)
	var fade := 1.0 - smoothstep(0.0, 1.0, piece("K")[3])
	_draw(xf, line, w, facing, fade, soft)
	var g := piece("K")[4]  # o reflexo
	if facing and g > 0.02 and t < REST:
		_glass.visible = true
		var size := lerpf(CARD * minf(g, 1.0) if g < 1.0 else CARD * g, 1.0, soft)
		_glass.global_transform = xf * Transform3D(Basis.from_scale(Vector3(size, size, 1.0)), Vector3(0, lerpf(FOOT, 0.0, soft) + TALL * 0.5, 0.02))
		set_(_glass, "front", ABOVE)


## O contorno do vidro, em pé sobre os pés e com a largura 1: um oval que, deitado, vira a borda da carta.
func _outline(soft: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var e := 2.0 / lerpf(2.0, 14.0, soft)
	for i in DOTS:
		var a := TAU * (i + 0.5) / DOTS
		out.append(Vector2(signf(cos(a)) * pow(absf(cos(a)), e) * 0.5, lerpf(FOOT, 0.0, soft) + TALL * 0.5 * (1.0 + signf(sin(a)) * pow(absf(sin(a)), e))))
	return out


func _draw(xf: Transform3D, line: PackedVector2Array, w: float, facing: bool, fade: float, soft: float) -> void:
	var front_ := PackedVector3Array()
	var back := PackedVector3Array()
	var inner := PackedVector3Array()
	var mid := Vector2(0, lerpf(FOOT, 0.0, soft) + TALL * 0.5)
	for p in line:
		front_.append(xf * Vector3(p.x, p.y, 0.0))
		back.append(xf * Vector3(p.x, p.y, -DEEP))
		var q := mid + (p - mid) * Vector2(0.88, 0.915)
		inner.append(xf * Vector3(q.x, q.y, 0.012))
	var thick := clampf(w / wide(1.0, depth(xf.origin)) * 0.032, 3.0, 10.0)
	var left := 1.0 - soft * 2.0
	if left > 0.0:  # o pé: um arco apoiado na mesa
		var base := PackedVector3Array()
		for i in 13:
			var u := i / 6.0 - 1.0
			base.append(xf * Vector3(u * 0.36, FOOT * 0.5 * (1.0 - u * u), 0.0))
		chalk(base, thick * 0.9, ABOVE, false, false, left, 0.34, 0.1)
	var near := front_ if facing else back
	var away := back if facing else front_
	if t < REST:  # deitado, quem cobre a carta é a folha com o número
		fill(away, hollow(), ABOVE)
		fill(near, hollow(), ABOVE)
	ribbon(away, thick * 0.6, ink(0.0, 0.85), ABOVE, true, false, fade)
	for i: int in [0, DOTS / 4, DOTS / 2, DOTS * 3 / 4]:  # a espessura
		ribbon(PackedVector3Array([front_[i], back[i]]), thick * 0.5, ink(0.0, 0.85), ABOVE, false, false, fade)
	chalk(near, thick, ABOVE, true, false, fade, 0.34, 0.1)
	if left > 0.0:  # e a haste que o prende à moldura, por cima dos dois
		ribbon(PackedVector3Array([xf * Vector3(0, FOOT * 0.48, 0.0), xf * Vector3(0, FOOT + 0.005, 0.0)]), thick * 2.2, ink(0.1), ABOVE, false, false, left)
	if facing:
		ribbon(inner, thick * 0.45, ink(0.0, 0.9), ABOVE, true, false, fade)
		if soft < 0.3:
			for g: Array in [[-0.33, 0.93, 0.22, 0.9], [-0.35, 0.78, 0.30, 0.55], [0.14, 0.32, 0.18, 0.6]]:  # o brilho do vidro
				ribbon(PackedVector3Array([xf * Vector3(g[0], FOOT + g[1], 0.05), xf * Vector3(g[0] + g[2], FOOT + g[1] + g[2] * 1.15, 0.05)]), thick * g[3], ink(0.5), ABOVE, false, true, 1.0 - soft * 3.0)
	else:  # nas costas, a estrela do verso
		var star := PackedVector3Array()
		for i in 40:
			var a := TAU * i / 40.0
			star.append(xf * Vector3(signf(cos(a)) * pow(absf(cos(a)), 3.2) * 0.30, mid.y + signf(sin(a)) * pow(absf(sin(a)), 3.2) * 0.42, -DEEP - 0.01))
		ribbon(star, thick * 0.6, ink(0.1), ABOVE, true, false, fade)


func _beats() -> void:
	if once("ergue", 0.32):
		fx.sfx("card-flip", 0.7, -5.0)
	if once("reflete", 0.80):
		fx.sfx("combat-tie", 1.4, -12.0)
	if once("gira", 0.98):
		fx.sfx("card-flip", 1.1, -5.0)
	if once("deita", REST):
		fx.sfx("card-play", 0.8, -3.0)
		fx.ring(target.global_position + Vector3.UP * 0.02, 1.25, Kit.hot(side, 0.35), 0.32, true, 0.5, 0.95, {"width": 0.05})


func _exit_tree() -> void:
	for c: Card in [monster, source, target]:
		if is_instance_valid(c):
			c.body.scale = Vector3.ONE
			c.param("pale", 0.0)
