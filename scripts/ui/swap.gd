class_name Swap
extends Rend
## Troca Predatória (Q da Besta): o que os três efeitos têm em comum. Pele é o de base; os outros são equipáveis. As regras já trocaram as cartas; aqui só a tela.
## O movimento vem de prototypes/visual_base/tools/magias_besta/troca.py, no Blender.

const OWN := [["Marionete", "Espelho"], ["Pele", "Emboscada", "Briga"], [], []]  ## as opções da aba Magia, na ordem de Kit.HEROES: o Monstro do Mago e o Q da Besta
const MOVES: JSON = preload("res://assets/spells/troca.json")
## Segundos que cada som começa antes da sua batida (prototypes/audio/gera_magias_besta.py escreve esta tabela).
const LEAD := {"garrada": 0.120, "corta": 0.080, "engole": 0.210, "dentro0": 0.070, "dentro1": 0.070, "dentro2": 0.070, "solta": 0.187, "bate": 0.000, "mergulha": 0.121, "cava": 0.000, "abre": 0.169, "prende": 0.070, "salta": 0.130, "cospe": 0.080, "choque": 0.127, "golpe0": 0.060, "golpe1": 0.060, "golpe2": 0.060, "golpe3": 0.060, "golpe4": 0.060, "golpe5": 0.060, "risca": 0.000, "agarra": 0.070, "puxa0": 0.057, "puxa1": 0.050, "arranca": 0.191, "gira": 0.200, "crava": 0.020, "racha": 0.060, "parte0": 0.076, "parte1": 0.060, "separa": 0.160, "cresce": 0.280, "junta": 0.120, "marca": 0.000, "pulso0": 0.050, "pulso1": 0.050, "ruge": 0.200, "morde": 0.040, "seis0": 0.060, "seis1": 0.060, "seis2": 0.060, "disco": 0.080, "ida0": 0.000, "ida1": 0.000, "volta0": 0.000, "volta1": 0.000, "acende": 0.146, "unha0": 0.030, "unha1": 0.030, "tiras0": 0.060, "tiras1": 0.060, "tiras2": 0.061}

var prey: Card                         ## a que sai do slot e vai para o Cemitério
var fresh: Card                        ## a numeral do Cemitério, que entra oculta
var owner_side := 0                    ## de quem é o slot
var slot := 0
var _slot_at: Transform3D              ## a presa no slot
var _grave_at: Transform3D             ## a numeral no Cemitério
var _bits: Array[Card] = []


static func make(which: int) -> Swap:
	return [Pelt, Ambush, Brawl][which].new()


func plan() -> String:
	return ""


## Os sons do efeito: [nome, instante da batida]. Quem tem os seus não toca nenhum som de carta por cima.
func score() -> Array:
	return []


func swap(main: Node3D, magic: Card, old: Card, nova: Card, who: int, s: int) -> void:
	spell = magic
	prey = old
	fresh = nova
	owner_side = who
	slot = s
	_home_spell = magic.global_transform
	_slot_at = main.slot_xf(who, s, false, old.revealed)
	_grave_at = nova.global_transform
	magic.front = ABOVE
	for c: Card in [magic, old, nova]:
		main._held[c] = self
	old.pick_up()
	old.front = 6.5
	nova.pick_up()
	nova.front = 6.0
	main.keywords.forget(old)
	old.conceal(false)                 # deitada de costas: a face só aparece se ela se virar
	main.field[who][s] = nova
	t = -WIND if magic.side == 1 else 0.0
	await _open(main, magic.side, MOVES.data[plan()])


func step() -> void:
	if side == 1 and once("gesto dela", -WIND):
		game.enemy.cast("magic_j")
	act()
	cues()


func cues() -> void:
	for s: Array in score():
		if once("som " + s[0], s[1] - LEAD[s[0]]):
			fx.sfx("besta-" + s[0], 1.0, 0.0)


func act() -> void:
	pass


# --------------------------------------------------------------- lugares

func pit() -> Vector3:
	return Arena.GRAVE + Vector3.UP * 0.10


func den() -> Vector3:
	return Arena.slot_pos(owner_side, slot)


## Uma carta de frente para quem vê, com o centro em "p" e "w" pixels de largura.
func stage(p: Vector2, w: float, roll := 0.0) -> Transform3D:
	var d := depth(Vector3(0, 0, 0)) * 0.80
	return Transform3D((rig.goal.basis.orthonormalized() * Basis(Vector3.BACK, deg_to_rad(roll))).scaled_local(Vector3.ONE * wide(w, d)), spot(p, d))


## O lugar da próxima carta do monte.
func pile() -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(game.grave.size()))


# --------------------------------------------------------------- a numeral entra, a presa sai

## A numeral passa a ser do dono do slot e só mostra o verso.
func hide_fresh() -> void:
	if fresh.side != owner_side:
		own(fresh, owner_side)
	fresh.revealed = false
	fresh.conceal(true)


## Bate de costas no slot: contorno, lascas e as outras cartas saltam. Os talhos na mesa ficam mais um instante.
func slam(when: float) -> void:
	var to: Transform3D = game.slot_xf(owner_side, slot, false, false)
	if once("bate", when):
		hide_fresh()
		fresh.global_transform = to
		fresh.param("glow", 0.0)
		fresh.param("sunk", 0.0)
		fresh.param("bend", 0.0)
		fresh.param("rim", 0.3)
		fresh.spot = den()
		fresh.lie_down(Arena.CARD_Y)
		fresh.squash(1.3, 1.2, 0.26)
		game._held.erase(fresh)
		game.throws._impact(fresh, to, true)
		rig.shake(0.05, 0.16)
		motes(den(), 12, 130.0, Vector3.UP, 6.0)
		for lane: Array in game.field:
			for c: Card in lane:
				if c != null and c != fresh and c.is_in_group("field"):
					c.hop(0.10, 0.22, 0.03 * c.global_position.distance_to(den()), 0.12)
	spikes(den(), 150.0, t - when, 12, 5)
	scars(when)


## A marca que fica: quatro talhos riscados na mesa, atravessados por baixo da carta.
func scars(when: float) -> void:
	if t < when:
		return
	var way := Vector3(-0.62, 0, 1.22)
	var over := Vector3.RIGHT
	for i in 4:
		var k := i - 1.5
		var path := func(u: float) -> Vector3: return den() + Vector3.DOWN * 0.035 + way * (2.0 * u - 1.0) * (1.0 - 0.10 * absf(k)) + over * k * 0.27
		cut(path, 0.0, ramp(when - 0.04, when + 0.05), 19.0 - 3.0 * absf(k), 1.0, 1.0 - ramp(when + 0.26, when + 0.62), 1.0 - ramp(when + 0.05, when + 0.30))


## A presa cai no topo do monte.
func drop(when: float) -> void:
	if not once("cai", when):
		return
	prey.clean(0.0001)
	prey.param("sunk", 0.0)
	prey.param("bend", 0.0)
	prey.param("rim", 0.3)
	prey.visible = true
	prey.revealed = true
	prey.spot = Arena.GRAVE
	prey.global_transform = pile()
	game.grave.append(prey)
	prey.lie_down(prey.global_position.y)
	prey.squash(1.15, 1.1, 0.2)
	game._held.erase(prey)
	motes(pit(), 6, 90.0, Vector3.UP, 6.0)


func finish_spell(when: float) -> void:
	if once("deita", when):
		lay(spell, not score().is_empty())


# --------------------------------------------------------------- desenho

## O talho afina quando fica curto: sem isso ele nasce e morre como uma bolinha.
func cut(path: Callable, tail: float, head: float, w: float, front := ABOVE, left := 1.0, hot := 1.0) -> void:
	super(path, tail, head, w * smoothstep(0.0, 0.42, head - tail), front, left, hot)


## Uma ferida aberta na carta "xf", nas medidas dela: uma lente vazia de bordas de giz. Nasce como um talho branco.
func slit(xf: Transform3D, a: Vector2, b: Vector2, bow_: float, w: float, grow: float, hot: float, front := ABOVE - 1.0) -> void:
	if grow <= 0.02:
		return
	var o := (b - a).orthogonal().normalized()
	var path := func(u: float) -> Vector3:
		var p := a.lerp(b, u) + o * bow_ * 4.0 * u * (1.0 - u)
		return xf * Vector3(p.x, p.y, 0.02)
	if hot > 0.45:
		cut(path, 0.5 - 0.5 * grow, 0.5 + 0.5 * grow, w, front, 1.0, hot)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 1000.0) + int(b.y * 77.0)
	var rim := PackedVector3Array()
	var other := PackedVector3Array()
	var deep := depth(xf.origin)
	for i in 15:
		var u := i / 14.0
		var at := px(path.call(u))
		var n := (px(path.call(minf(u + 0.03, 1.0))) - px(path.call(maxf(u - 0.03, 0.0)))).normalized().orthogonal()
		var half := w * 0.62 * pow(sin(PI * clampf(u, 0.01, 0.99)), 0.8)
		rim.append(spot(at + n * half * (1.0 if i % 2 == 0 else 0.74), deep - 0.03))
		other.append(spot(at - n * half * (0.76 if i % 2 == 0 else 1.0) * rng.randf_range(0.9, 1.1), deep - 0.03))
	other.reverse()
	rim.append_array(other)
	fill(rim, hollow(1.0), front)
	ribbon(rim, 6.0, ink(0.35), front, true)


## Uma garra: unha curva, vazia por dentro, da raiz à ponta. "curl" em pixels, para o lado.
func talon(root: Vector2, tip: Vector2, curl: float, w: float, deep: float, front := ABOVE, white := 0.15) -> void:
	if root.distance_to(tip) < 8.0:
		return
	var o := (tip - root).normalized().orthogonal()
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var c := PackedVector3Array()
	for i in 13:
		var u := i / 12.0
		var p := root.lerp(tip, u) + o * curl * 4.0 * u * (1.0 - u)
		var q := root.lerp(tip, u + 0.02) + o * curl * 4.0 * (u + 0.02) * (0.98 - u)
		var n := (q - p).normalized().orthogonal()
		var half := w * 0.5 * pow(1.0 - u, 0.72)
		a.append(spot(p + n * half, deep))
		b.append(spot(p - n * half, deep))
		if u < 0.8:
			c.append(spot(p - n * half * 0.35 * signf(curl), deep))
	var back := b.duplicate()
	back.reverse()
	var edge := a.duplicate()
	edge.append_array(back.slice(1))
	fill(edge, hollow(1.0), front)
	ribbon(edge, clampf(w * 0.15, 3.5, 8.0), ink(white), front)
	ribbon(c, clampf(w * 0.08, 2.4, 4.5), ink(0.0, 0.8), front, false, true)


func _exit_tree() -> void:
	super()
	for c in _bits:
		if is_instance_valid(c):
			c.queue_free()
