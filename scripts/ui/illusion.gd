class_name Illusion
extends Swap
## Ilusão Arcana (Monstro do Mago): as duas cartas sobem para o meio da tela, a que recebe muda diante de quem joga, e elas voltam
## para os slots. A Marionete é o efeito de base; o Espelho é equipável. As regras já copiaram o valor; aqui só a tela.
## O movimento vem de prototypes/visual_base/tools/magia_mago_blender/ilusao.py, no Blender.

const PLOTS: JSON = preload("res://assets/spells/ilusao.json")
const NUMBER := preload("res://shaders/numero.gdshader")

var monster: Card
var source: Card                       ## a copiada
var target: Card                       ## a que recebe
var worth := 0
var _hand := 1.0                       ## 1 = a copiada fica à esquerda no palco
var _joker: Array                      ## onde o anúncio deixou o Coringa, visto da câmera
var _s0: Transform3D                   ## as duas nos slots
var _t0: Transform3D
var _digit: MeshInstance3D             ## o número no verso da carta oculta


## O efeito equipado, na ordem de Swap.OWN. Todos se chamam com "mimic".
static func of(which: int) -> SpellFx:
	return [Puppet, Mirror][which].new()


func mimic(main: Node3D, who: int, card: Card, from: Card, to: Card, value: int) -> void:
	game = main
	rig = main.rig
	monster = card
	source = from
	target = to
	worth = value
	side = who
	_joker = main._seen(rig.goal.affine_inverse() * card.global_transform)
	_s0 = from.global_transform
	_t0 = to.global_transform
	_hand = 1.0 if px(_s0.origin).x <= px(_t0.origin).x + 4.0 else -1.0
	for c: Card in [from, to]:
		main._held[c] = self
		c.pick_up()
	_digit = _number()
	await _open(main, who, PLOTS.data[plan()])


func step() -> void:
	act()


## O rosto do Mago como oponente ainda não está no jogo: quem faz o papel dele fica quieto.
func gesture() -> void:
	pass


func dock(from: Array, u: float, at: float) -> void:
	if _done.has("bate_coringa"):
		return
	if t < at:
		game.fly_home(monster, from, u)
	elif once("bate_coringa", at):
		game.at_home(monster, true)


## A carta que recebe ganha o valor. O antigo fica pequeno, embaixo do naipe, como no Ás Transformado.
func imprint(c: Card) -> void:
	c.copied = worth
	c._printed = true
	c._mats[0].set_shader_parameter("copy", 1.0)
	c.conceal(c.concealed)


## De volta ao slot, com a batida só na que mudou.
func lands(c: Card, home: Transform3D, when: float) -> void:
	if not once("pousa%d" % c.get_instance_id(), when):
		return
	c.visible = true
	c.global_transform = home
	for p in ["glow", "bend", "pale"]:
		c.param(p, 0.0)
	c.lie_down(home.origin.y)
	c.squash(1.2, 1.14, 0.24)
	game._held.erase(c)
	if c == target:
		game.throws._impact(c, home)
		motes(home.origin, 10, 120.0, Vector3.UP, 6.0)
		rig.shake(0.04, 0.14)
		fx.sfx("card-shatter", 1.2, -10.0)
	else:
		fx.sfx("card-play", 1.0, -6.0)


# --------------------------------------------------------------- o número no verso

func _number() -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.orientation = PlaneMesh.FACE_Z
	plane.size = Vector2(Card.W, Card.H)
	plane.subdivide_depth = 8
	q.mesh = plane
	q.top_level = true
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.material_override = ShaderMaterial.new()
	q.material_override.shader = NUMBER
	for v: Array in [["atlas", Kit.ATLAS], ["ink", Kit.hot(side, 0.0)], ["paper", Kit.VOID], ["number", _suit(target) * 13.0 + worth - 1.0], ["front", ABOVE], ["burn", 0.92], ["empty", 1.0], ["line", 0.0], ["pale", 1.0]]:
		q.material_override.set_shader_parameter(v[0], v[1])
	q.visible = false
	add_child(q)
	return q


static func _suit(c: Card) -> int:
	return int(c._face.y * Kit.ATLAS_COLS + c._face.x) / 13


## Só na oculta: o número grande no verso, com o tamanho "k", preso à carta.
func on_back(k: float, front := ABOVE) -> void:
	_digit.visible = target.concealed and k > 0.04
	if _digit.visible:
		_digit.global_transform = target.body.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.03))
		_digit.material_override.set_shader_parameter("spot", Vector3(0.5, 0.48, (1.85 if worth == 10 else 2.7) * k))
		_digit.material_override.set_shader_parameter("front", front)


func arc(mid: Vector2, r: Vector2, a: float, b: float, deep: float) -> PackedVector3Array:
	var line := PackedVector3Array()
	for i in 19:
		line.append(spot(mid + Vector2.from_angle(lerpf(a, b, i / 18.0)) * r, deep))
	return line
