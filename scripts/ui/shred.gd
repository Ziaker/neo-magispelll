class_name Shred
extends Saw
## O turno seguinte à Fúria Sanguinária: cada numeral acima de 6 que chega à mão de quem a sofreu sobe acesa, a Besta a rasga com as quatro
## garras e as tiras voam para o Cemitério, onde se juntam rasgadas. O movimento vem de magias_besta/furor.py, no Blender.

const RAKE := Vector2(-0.62, 0.78)     ## o sentido da garrada, na tela
const STEP := 0.13                     ## de uma carta para a outra
const CLAW := 0.46                     ## quando as unhas chegam na primeira
const BITE := 0.21                     ## daí até a carta se partir

var _strips_of := {}                   ## carta -> as tiras dela
var _across := {}                      ## carta -> a direção de uma tira para a outra, nas medidas dela
var _torn := {}                        ## carta -> onde ela estava ao ser rasgada


func rip(main: Node3D, caster: int, prey: Array[Card]) -> void:
	old = prey
	vic = 1 - caster
	var plan_: Dictionary = FUROR.data["rasga"].duplicate()
	plan_.fim = CLAW + STEP * (prey.size() - 1) + BITE + 0.86
	await _open(main, caster, plan_)


func score() -> Array:
	return [["cospe", 0.10]]


func act() -> void:
	if side == 1 and once("gesto dela", 0.18):
		game.enemy.cast("magic_j")
	for i in old.size():
		var c := old[i]
		if not froms.has(c):
			seize(c)
			c.tween_param("flash", 0.5, 0.0, 0.2)
		if not dead.has(c):
			lift(i, c)
		scraps(c, CLAW + STEP * i + BITE)
		claw(i)
		for s: Array in [["unha%d" % (i % 2), CLAW + STEP * i + 0.07], ["tiras%d" % (i % 3), CLAW + STEP * i + BITE]]:
			if once("som %s %d" % [s[0], i], s[1] - LEAD[s[0]]):
				fx.sfx("besta-" + s[0], 1.0, 0.0)


## Onde a carta "i" para no ar, de frente para quem vê.
func perch(i: int) -> Transform3D:
	var k := i - (old.size() - 1) * 0.5
	var w := 240.0 if old.size() <= 3 else 205.0 if old.size() <= 4 else 180.0
	return stage(Vector2(540.0 + k * minf(w * 1.42, (1000.0 - w) / maxf(old.size() - 1, 1)), (1060.0 if vic == 0 else 770.0) + absf(k) * 14.0), w, -k * 3.0)


func lift(i: int, c: Card) -> void:
	var u := piece_at("U", t - 0.04 * i)
	var goal := perch(i)
	var hit := clampf((t - CLAW - STEP * i - 0.05) / 0.05, 0.0, 1.0)  # as unhas cravam: ela é empurrada e treme
	var shake_ := hit * 0.035
	goal.origin += rig.goal.basis.x * sin(t * 95.0 + i * 2.0) * shake_ + (rig.goal.basis.x * RAKE.x - rig.goal.basis.y * RAKE.y) * 0.05 * hit
	c.front = ABOVE - 4.0 + 0.05 * i
	leap(c, froms[c], goal, u[2], 0.0, u[5], u[3])
	c.param("glow", 0.55 * ramp(0.10, 0.36))
	if t >= CLAW + STEP * i + BITE:
		_torn[c] = c.global_transform
		tear(i, c)


## As quatro unhas cravam no alto da carta, param um instante e descem rasgando. O talho fica aberto e esfria na cor dela.
func claw(i: int) -> void:
	var age := t - CLAW - STEP * i
	var g := piece_at("G", age)
	if age < 0.0 or g[0] >= 1.0:
		return
	var at := perch(i)
	var w := card_px(at.origin, at.basis.get_scale().x)
	var way := RAKE.normalized()
	var over := way.orthogonal()
	var a := px(at.origin) - way * w * 1.20
	var b := px(at.origin) + way * w * 1.20
	var deep := depth(at.origin) - 0.3
	rake(a, b, over * w * 0.05, deep, maxf(g[0], 0.10), g[2], w * 0.21, w * 0.17, ABOVE, 1.0, 1.0 - ramp(CLAW + STEP * i + 0.16, CLAW + STEP * i + 0.30))
	if once("crava%d" % i, CLAW + STEP * i + 0.06):
		motes(at.origin + rig.goal.basis.y * 0.4, 5, 110.0, Vector3.UP, ABOVE)
	var there := clampf(age / 0.05, 0.0, 1.0) * (1.0 - clampf((age - 0.27) / 0.08, 0.0, 1.0))
	if there < 0.2:
		return
	for k in 4:
		var tip := a.lerp(b, g[2]) + over * (k - 1.5) * w * 0.21 + way * (0.06 - 0.05 * absf(k - 1.5)) * w
		talon(tip - way * w * 0.62 * there - over * w * 0.10, tip, w * 0.10, w * 0.20 * there, deep - 0.05, ABOVE, 0.35)


func tear(i: int, c: Card) -> void:
	var before := _bits.size()
	var way := Vector2(RAKE.x, -RAKE.y).normalized()  # na carta o y sobe
	var nrm := Vector2(-way.y, way.x)
	slice(c, atan2(nrm.x, nrm.y), [-9.0, -0.315, -0.105, 0.105, 0.315, 9.0], Vector2.ZERO)
	_halves.clear()
	_strips_of[c] = _bits.slice(before)
	_across[c] = nrm
	motes(_torn[c].origin, 8, 170.0, -rig.goal.basis.y, ABOVE)
	rig.shake(0.035, 0.12)


## As tiras se abrem, ficam um instante no ar e vão para o monte, onde caem no lugar delas.
func scraps(c: Card, since: float) -> void:
	if not _strips_of.has(c) or _done.has(c):
		return
	var strips_: Array = _strips_of[c]
	var nrm: Vector2 = _across[c]
	var from: Transform3D = _torn[c]
	var to := pile()
	for j in strips_.size():
		var bit: Card = strips_[j]
		var k := j - 2.0
		var v := piece_at("T", t - since - 0.035 * j)
		var off := Vector3(nrm.x, nrm.y, 0) * k * 0.21
		var slide := Vector3(nrm.y, -nrm.x, 0) * (0.22 if j % 2 == 0 else -0.18)
		var open := from * Transform3D(Basis(Vector3.BACK, (-k * 0.12 + (0.13 if j % 2 == 0 else -0.13)) * v[0]), off + (Vector3(nrm.x, nrm.y, 0) * k * 0.25 + slide) * v[0]) * Transform3D(Basis.IDENTITY, -off)
		if v[2] <= 0.0:
			bit.global_transform = open
		else:
			leap(bit, open, to, v[2], (90.0 + 45.0 * k) * sin(PI * clampf(v[2], 0.0, 1.0)), (k * 40.0 + (55.0 if j % 2 == 0 else -55.0)) * sin(PI * clampf(v[2], 0.0, 1.0)))
		bit.front = ABOVE - 0.6 + 0.02 * j if v[2] < 0.9 else 6.0 + 0.02 * j
	if t >= since + 0.80:
		_done[c] = true
		_to_lay.erase(c)
		lay(c, true)
		land(0.0)
		c.tween_param("reveal", 0.75, 1.0, 0.25)
		for bit: Card in strips_:
			bit.visible = false
