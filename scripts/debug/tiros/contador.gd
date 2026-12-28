extends "res://scripts/debug/tiros/nove.gd"
## Protótipo. O contador do Mosqueteiro em três ideias: a soma das cartas que o J e o Q dele descartaram nos últimos três turnos.
## Aqui ele começa em 4, três cartas novas entram na conta, e na virada do turno as três do turno mais velho saem dela.
##   placa    uma etiqueta presa à placa de vida, com um cartucho e o número
##   tambor   um tambor pequeno ao lado do baralho, uma câmara cheia por carta, com o número no meio
##   estojos  cartuchos em pé na beira da mesa, um por carta, e o número no fim da fila

const COUNT: JSON = preload("res://scripts/debug/tiros/contador.json")
const COMES: Array[float] = [0.95, 1.25, 1.55]   ## quando cada carta nova entra na conta
const GOES: Array[float] = [2.75, 2.84, 2.93]    ## e quando cada carta velha sai
const FLY := 0.36
const START := 4

var look := ""
var said := START
var _end := -1.0                        ## onde o número dos estojos está agora
var jump := -9.0                       ## quando o número mudou pela última vez


func show_it(main: Node3D, who: int, idea: String) -> void:
	PLANS.data.merge(COUNT.data, true)
	look = idea
	await _open(main, who, "contador")


func step() -> void:
	for i in 3:
		if once("sai do monte%d" % i, COMES[i] - FLY):
			motes(Arena.GRAVE + Vector3.UP * 0.2, 4, 40.0, Vector3.UP, ABOVE)
			fx.sfx("card-flip", 1.3 + 0.1 * i, -12.0)
		if once("entra%d" % i, COMES[i]):
			said += 1
			jump = t
			fx.sfx("combat-tie", 1.5 + 0.12 * i, -9.0)
		if once("vai%d" % i, GOES[i]):
			said -= 1
			jump = t
			fx.sfx("combat-tie", 1.1 - 0.1 * i, -14.0)
	if once("vira", GOES[0] - 0.25):
		game.turn += 1
		game._status("Estratégia")
	call(look)


## Os cartuchos que vêm do Cemitério até "to".
func arrive(to: Callable, long: float) -> void:
	for i in 3:
		var u := t - (COMES[i] - FLY)
		if u < 0.0 or u >= FLY:
			continue
		var v := piece_at("E", u)
		var from := px(Arena.GRAVE + Vector3.UP * 0.2)
		var goal: Vector2 = to.call(i)
		var bend := Vector2(lerpf(from.x, goal.x, 0.5), minf(from.y, goal.y) - 150.0)
		var at := from.lerp(bend, v[2]).lerp(bend.lerp(goal, v[2]), v[2])
		var way := bend.lerp(goal, v[2]) - from.lerp(bend, v[2])
		cartridge(at, way.angle() + PI * 0.5, long * v[3], 3.6, 1.0, 0.6)


## Os que saem da conta tombam de "from" e se apagam.
func leave(from: Callable, long: float) -> void:
	for i in 3:
		var u := t - GOES[i]
		if u < 0.0 or u >= 0.46:
			continue
		var v := piece_at("S", u)
		var at: Vector2 = from.call(i)
		cartridge(at + Vector2(-26.0 * u / 0.46, -v[1] * long), deg_to_rad(v[5]), long, 3.6, v[4], 0.2)


func number(at: Vector2, high: float) -> void:
	write(str(said), at, high * piece_at("N", t - jump)[3])


# --------------------------------------------------------------------- placa

func _tag() -> Rect2:
	var plate: Plate = game.panels[side]
	var at := plate.position + (Vector2(0, plate.size.y + 8.0) if side == 1 else Vector2(0, -84.0))
	return Rect2(at, Vector2(172, 76))


func placa() -> void:
	var box := _tag()
	var a := box.position
	var b := box.end
	var rng := dice(5)
	var edge := PackedVector3Array()
	for p: Vector2 in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]:
		edge.append(w3(p + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))))
	fill(edge, hollow(0.95), ABOVE)
	ribbon(edge, 4.0, ink(0.1), ABOVE, true)
	var icon := a + Vector2(48, 38)
	var hit := piece_at("L", t - jump)
	cartridge(icon, 0.28 + deg_to_rad(hit[5]), 54.0 * hit[4], 4.0, 1.0, 0.35)
	number(a + Vector2(116, 39), 48.0)
	arrive(func(_i: int) -> Vector2: return icon, 54.0)
	leave(func(i: int) -> Vector2: return Vector2(b.x + 40.0 + 34.0 * i, icon.y - 4.0), 48.0)  # cospe para o lado


# -------------------------------------------------------------------- tambor

func tambor() -> void:
	var at := Vector2(78, 838 if side == 1 else 1100)
	var r := 62.0
	var spin := 40.0 * START
	var kick := 0.0
	for i in 3:
		if t >= COMES[i]:
			var g := piece_at("G", t - COMES[i])
			spin += g[5]
			kick += g[1]
		if t >= GOES[i]:
			spin -= piece_at("G", t - GOES[i])[5]
	r *= 1.0 + kick
	var edge := PackedVector3Array()
	for i in 72:
		var a := TAU * i / 72.0
		edge.append(w3(at + Vector2.from_angle(a + deg_to_rad(spin) - PI * 0.5 + PI / 9.0) * r * (1.0 - 0.09 * pow(maxf(0.0, cos(a * 9.0)), 6.0))))
	fill(edge, hollow(0.97), ABOVE)
	chalk(edge, 4.5, ABOVE, true)
	for i in 9:
		var hole_ := at + _way(i, spin) * r * 0.76
		if i < said:
			fill(_circle(hole_, r * 0.125), ink(0.55), ABOVE)
		ribbon(_circle(hole_, r * 0.135), 2.6, ink(0.3), ABOVE, true)
	number(at, 52.0)
	arrive(func(_i: int) -> Vector2: return at + Vector2(0, -r * 0.76), 44.0)
	leave(func(i: int) -> Vector2: return at + Vector2(r * 1.1 + 26.0 * i, -r * 0.75), 44.0)


func _way(i: int, spin: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(spin - 90.0 - 40.0 * i))


func _circle(at: Vector2, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 20:
		out.append(w3(at + Vector2.from_angle(TAU * i / 20.0) * r))
	return out


# ------------------------------------------------------------------- estojos

func estojos() -> void:
	var long := 66.0 if side == 0 else 42.0
	var gap := 34.0 if side == 0 else 22.0
	var foot := Vector2(158, 1396) if side == 0 else Vector2(366, 818)
	var stand := func(i: int) -> Vector2: return foot + Vector2(gap * i, -long * 0.5)
	for i in said:
		var v := piece_at("L", t - COMES[i - START] if i >= START and i < START + 3 and t < GOES[0] else 9.0)
		cartridge(foot + Vector2(gap * i, -long * v[4] * 0.5), deg_to_rad(v[5]), long * v[4], 3.4 if side == 0 else 2.8, 1.0, 0.35)
	var goal := foot.x + gap * said + (24.0 if side == 0 else 18.0)
	_end = goal if _end < 0.0 or goal > _end else lerpf(_end, goal, 0.12 if t > GOES[2] + 0.30 else 0.0)  # espera os que tombam
	var mid := Vector2(_end, foot.y - long * 0.52)
	fill(_circle(mid, long * 0.62), hollow(0.9), ABOVE)
	number(mid, 60.0 if side == 0 else 42.0)
	arrive(func(i: int) -> Vector2: return stand.call(START + i), long)
	leave(func(i: int) -> Vector2: return stand.call(START + 2 - i), long)
