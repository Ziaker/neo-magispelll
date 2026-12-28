class_name Toss
extends Swap
## O descarte voluntário da Compra: o que as animações têm em comum. Cada personagem equipa a sua na aba Descarte.
## As cartas já saíram da mão nas regras e na tela; aqui elas sobem, abertas, e acabam deitadas no topo do Cemitério.
## O movimento vem de prototypes/visual_base/tools/descarte/descarte.py, no Blender.

const TITLES := ["Bolinha", "Aviãozinho", "Apagador", "Arremesso"]  ## na ordem da aba
const PATHS: JSON = preload("res://assets/spells/descarte.json")
const NAMES := ["bolinha", "aviaozinho", "apagador", "arremesso"]

var old: Array[Card] = []
var near := false                      ## solta em cima do Cemitério, e não escolhida na mão
var gap := 0.08                        ## de uma carta para a outra, em segundos
var _froms := {}
var _sheets := {}                      ## carta -> a folha que se dobra no lugar dela
var _down := {}                        ## as que já estão no monte


static func of(which: int) -> Toss:
	return [Crumple, Glider, Duster, Fling][which].new()


## Quando a mão já está livre para comprar.
func leaves() -> float:
	return 0.60 + gap * (old.size() - 1)


func throw(main: Node3D, who: int, cards: Array[Card], dropped := false) -> void:
	old = cards
	near = dropped
	for c in cards:
		main._held[c] = self
		main._deals.erase(c)
		main._coming_back.erase(c)
		main.keywords.forget(c)
		var here := c.global_transform
		c.pick_up()
		if c.get_parent() != main:
			c.reparent(main)
		c.body.scale = Vector3.ONE
		c.param("bend", 0.0)
		c.param("prey", Vector4.ZERO)
		if c.concealed:  # dali só se via o verso: ela se vira no caminho
			here.basis = here.basis * Basis(Vector3.UP, PI)
			c.conceal(false)
		c.global_transform = here
		c.param("rim", 0.4)
		_froms[c] = here
	var path: Dictionary = PATHS.data[NAMES[kind()]].duplicate()
	path.fim += gap * (cards.size() - 1)
	await _open(main, who, path)


func kind() -> int:
	return 0


func step() -> void:
	act()


## Onde a carta "i" para, de frente para quem vê.
func perch(i: int) -> Transform3D:
	var n := old.size()
	var k := i - (n - 1) * 0.5
	if near:
		return stage(px(Arena.GRAVE) + Vector2(-120, -250), 190.0)
	var w := (250.0 if n <= 3 else 220.0) if side == 0 else (190.0 if n <= 3 else 170.0)
	return stage(Vector2(540.0 + k * w * 1.10, (1190.0 if side == 0 else 880.0) + absf(k) * 8.0), w, -k * 2.5)


## Sai da mão e para diante de quem joga.
func rise(i: int, _at := Vector3.ZERO) -> void:
	var c := old[i]
	var u := piece_at("U", t - gap * i)
	if once("sobe%d" % i, gap * i + 0.02):
		fx.sfx("card-flip", 0.95 + 0.06 * i, -8.0)
	c.front = ABOVE - 4.0 + 0.05 * i
	leap(c, _froms[c], perch(i), u[2], 0.0, u[5], u[3])


## A carta fica deitada no monte, do jeito que o efeito a deixou.
func settle(c: Card, drawn := 1.0) -> void:
	_down[c] = true
	_drop_sheet(c)
	lay(c)
	c.tween_param("reveal", drawn, 1.0, 0.36)


# ------------------------------------------------------------- a folha de papel

## Troca a carta por uma folha que se dobra, no mesmo lugar e com o mesmo desenho. Ela recebe tudo o que a carta recebe.
func sheet(c: Card, shape: Mesh) -> ShaderMaterial:
	var m := Kit.material("dobra", {"atlas": Kit.ATLAS, "paper": Kit.VOID, "ink": c._mats[0].get_shader_parameter("ink"),
			"cell": c._mats[0].get_shader_parameter("cell"), "back": c._mats[1].get_shader_parameter("cell"), "front": c.front})
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	c.body.add_child(mi)
	c._mats.append(m)
	for part: Node3D in c.body.get_children():  # o desenho e, no Coringa, a contagem dos usos
		part.visible = part == mi
	_sheets[c] = mi
	return m


func _drop_sheet(c: Card) -> void:
	if not _sheets.has(c):
		return
	var mi: MeshInstance3D = _sheets[c]
	_sheets.erase(c)
	c._mats.erase(mi.material_override)
	mi.queue_free()
	for part: Node3D in c.body.get_children():
		part.visible = true


## Interrompida no meio (na tela de efeitos), a carta volta a ser uma carta.
func _exit_tree() -> void:
	for c: Variant in _sheets.keys():
		if is_instance_valid(c):
			_drop_sheet(c)
	super()
