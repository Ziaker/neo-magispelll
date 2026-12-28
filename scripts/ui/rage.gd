class_name Rage
extends Swap
## Fúria Selvagem (o Monstro da Besta): o que os efeitos dela têm em comum. O Coringa que sai da Zona e volta, a carta que
## dobra, o "×2" riscado e a queda no slot. Oculta, a carta fica de costas o tempo todo. A Cisão é a de base; o Rugido é equipável.
## O movimento vem de prototypes/visual_base/tools/magias_besta/fera.py, no Blender.

const FERA: JSON = preload("res://assets/spells/fera.json")
const MID := Vector2(540, 830)
const WIDE := 300.0
const TWO := [-0.25, 0.27, -0.12, 0.44, 0.10, 0.45, 0.24, 0.30, 0.20, 0.08, -0.02, -0.18, -0.27, -0.44, 0.02, -0.41, 0.29, -0.45]

var joker: Card
var pet: Card                          ## a carta que dobra
var _joker_at: Transform3D
var _joker_from: Array
var _pet_at: Transform3D


## O efeito equipado, na ordem de Gear.RAGES.
static func of(which: int) -> Rage:
	return [Cleave, Howl][which].new()


func roar(main: Node3D, monster: Card, target: Card) -> void:
	joker = monster
	pet = target
	_joker_at = monster.global_transform
	_pet_at = target.global_transform
	for c: Card in [monster, target]:
		main._held[c] = self
		c.pick_up()
	monster.front = ABOVE
	target.front = 6.5
	t = -WIND if monster.side == 1 else 0.0
	await _open(main, monster.side, FERA.data[plan()])


## O Coringa volta para a Zona Monstro; "u" de 0 a 1.
func go_home(u: float) -> void:
	if once("solta", 0.0):
		_joker_from = game._seen(rig.goal.affine_inverse() * joker.global_transform)
	if u < 1.0:
		game.fly_home(joker, _joker_from, u)
	elif once("em_casa", 0.0):
		game.at_home(joker, true)


## De frente para quem vê. Oculta, é o verso que olha para quem vê.
func facing(xf: Transform3D) -> Transform3D:
	return xf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) if pet.concealed else xf


## A carta como ela é vista, com o x para a direita.
func seen_xf() -> Transform3D:
	return facing(pet.global_transform)


## Onde o "×2" fica marcado na carta sem cobrir o valor.
func mark_at() -> Vector2:
	return Vector2(0.0 if pet.concealed else 0.255 if pet.rank == 9 else 0.19, 0.40)


func mark_size() -> float:
	return 0.58 if pet.concealed or pet.rank == 9 else 0.70


## "×2": dois talhos que se cruzam e um 2 riscado. "drawn" os risca um depois do outro.
func two_marks(at: Transform3D, j: Vector2, drawn := 1.0) -> void:
	var thick := card_px(at.origin, at.basis.get_scale().x)
	var lines: Array[PackedVector3Array] = []
	for pair: Array in [[-0.70, 0.27, -0.16, -0.27], [-0.16, 0.27, -0.70, -0.27]]:
		var line := PackedVector3Array()
		for k in 9:
			var u := k / 8.0
			line.append(at * Vector3(lerpf(pair[0], pair[2], u) + j.x, lerpf(pair[1], pair[3], u) + j.y + 0.03 * sin(PI * u), 0))
		lines.append(line)
	var two := Curve2D.new()
	for k in TWO.size() / 2:
		two.add_point(Vector2(TWO[k * 2], TWO[k * 2 + 1]))
	var line2 := PackedVector3Array()
	for k in 25:
		var p := two.sample_baked(two.get_baked_length() * k / 24.0)
		line2.append(at * Vector3(p.x * 1.05 + 0.37 - j.x, p.y * 1.05 + j.y, 0))
	lines.append(line2)
	if drawn < 1.0:
		for i in 3:
			var from: float = [0.0, 0.25, 0.50][i]
			var part := clampf((drawn - from) / (0.25 if i < 2 else 0.50), 0.0, 1.0)
			lines[i] = lines[i].slice(0, int(ceilf(part * lines[i].size())))
	var front := ABOVE - 0.8
	for line in lines:
		ribbon(line, thick * 0.29, hollow(1.0), front)
	for i in 3:
		ribbon(lines[i], thick * 0.17, ink(0.25), front, false, i < 2)
	for i in 3:
		ribbon(lines[i], thick * 0.10, ink(1.0), front, false, i < 2)


## A carta bate no slot de onde saiu, e os talhos ficam mais um instante na mesa.
func fall(when: float) -> void:
	if once("bate", when):
		pet.visible = true
		pet.global_transform = _pet_at
		for p in ["glow", "bend"]:
			pet.param(p, 0.0)
		pet.param("rim", 0.3)
		pet.lie_down(_pet_at.origin.y)
		pet.squash(1.3, 1.2, 0.26)
		game._held.erase(pet)
		game._raised.erase(pet)  # o selo da Fúria já pode nascer
		game.throws._impact(pet, _pet_at)
		fx.sfx("card-shatter", 0.8, -7.0)
		rig.shake(0.05, 0.16)
		motes(_pet_at.origin, 12, 130.0, Vector3.UP, 6.0)
	spikes(_pet_at.origin, 160.0, t - when, 12, 5)
	if t >= when:
		var at := _pet_at.origin
		for i in 4:
			var k := i - 1.5
			var path := func(u: float) -> Vector3: return at + Vector3.DOWN * 0.035 + Vector3(-0.62, 0, 1.22) * (2.0 * u - 1.0) * (1.0 - 0.10 * absf(k)) + Vector3.RIGHT * k * 0.27
			cut(path, 0.0, ramp(when - 0.04, when + 0.05), 19.0 - 3.0 * absf(k), 1.0, 1.0 - ramp(when + 0.22, when + 0.50), 1.0 - ramp(when + 0.05, when + 0.30))


## As outras cartas da mesa saltam.
func startle(high: float) -> void:
	for lane: Array in game.field:
		for c: Card in lane:
			if c != null and c != pet and c.is_in_group("field"):
				c.hop(high, 0.30, 0.05 + 0.03 * c.global_position.distance_to(_pet_at.origin), 0.18)
