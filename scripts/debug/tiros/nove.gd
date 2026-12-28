extends "res://scripts/debug/tiros/recarga.gd"
## Protótipo. A base da Munição Infinita, a Magia Numeral do Mosqueteiro: oito tiros, cada carta que as magias dele descartaram
## nos últimos três turnos vira munição, e a mão ganha um lugar por carta, com o "+N". Os tiros são os do gesto dele, que
## começa 0,40 s antes; do seu lado quem atira são os três 9. O movimento vem de municao.py, no Blender.

const NINE: JSON = preload("res://scripts/debug/tiros/nove.json")
const SHOTS: Array[float] = [0.04, 0.28, 0.49, 0.67, 0.83, 0.98, 1.13, 1.28]
const MID := Vector2(540, 1000)        ## o meio da mesa, acima do nome dito
const DEEP := 3.0

var n: Numeral
var turns := [1, 3, 1]                 ## cartas contadas: há dois turnos, no anterior e neste
var total := 5
var open_at: Array[float] = []         ## quando cada lugar da mão se abriu
var _rooms: Array[Card] = []           ## cartas invisíveis, só para o leque abrir os lugares
var _lines := {}


func begin(numeral: Numeral, counted: Array, plan: String) -> void:
	PLANS.data.merge(NINE.data, true)
	n = numeral
	turns = counted
	total = turns.reduce(func(a: int, b: int) -> int: return a + b, 0)
	pace = 0.85 if n.side == 0 else 1.0
	stay = 0.0
	await _open(n.game, n.side, plan + ("_seu" if n.side == 0 else ""))


func gesture() -> void:
	pass  # o gesto dele já começou junto com o nome


# --------------------------------------------------------------------- tiros

## A boca do mosquete dele, ou o alto do 9 que atira agora.
func mouth(i: int) -> Vector3:
	if side == 1:
		var bones: Skeleton3D = game.enemy._skeleton
		return bones.global_transform * bones.get_bone_global_pose(bones.find_bone("Clarao")).origin
	return n._to_slot[i % 3].origin + Vector3(0, 0.12, -0.55)


## Verdadeiro uma vez, no quadro em que o tiro "i" sai. "from" fica guardado em _lines.
func fires(i: int) -> bool:
	if not once("tiro%d" % i, SHOTS[i] * pace):
		return false
	var at := w3(px(mouth(i)))
	_lines[i] = [at]
	fx.sfx("combat-tie", 1.15 + 0.07 * i, -7.0)
	fx.sfx("card-shatter", 2.0, -17.0)
	rig.shake(0.02 + 0.003 * i, 0.10)
	fx.burst(at, wide(90.0, NEAR), Kit.hot(side, 0.8), 0.11, false, 7.0, ABOVE)
	return true


# ----------------------------------------------------------------------- 9

## Os três 9 deitados nos slots: acendem, recuam quando atiram e se desfazem em giz.
func nines(gone_at: float) -> void:
	if _done.has("deita"):
		return
	var gone := smoothstep(gone_at, gone_at + 0.30, t)
	for i in 3:
		var v := piece("Q%d" % (i + 1))
		var seat := n._to_slot[i]
		n.nines[i].global_transform = Transform3D(seat.basis.scaled_local(Vector3.ONE * v[3]), seat.origin + Vector3(0, 0.02, -v[1]))
		n.nines[i].param("glow", 0.8 * v[4])
		n.nines[i].param("burn", gone)
		n.nines[i].visible = gone < 1.0
	if once("deita", gone_at + 0.36):
		n.bury()


func quiet(at: float) -> void:
	if once("cala", at):
		n.hush()


# ------------------------------------------------------------------- lugares

## O leque abre espaço para mais "much" cartas, ainda sem riscar nada.
func make_room(much: int) -> void:
	for i in much:
		var c := Card.new().setup(1, 0, side)
		c.visible = false
		var last: Card = hand_of(side).back() if not hand_of(side).is_empty() else null
		if side == 0:
			game.holder.add_child(c)
			c.scale = Vector3.ONE * game.HAND_SCALE
			c.position = last.position if last != null else Vector3(0, -1.2, -game.HAND_DEPTH)
		else:
			game.add_child(c)
			c.global_transform = last.global_transform if last != null else game._foe_xf(0, 1)
		hand_of(side).append(c)
		_rooms.append(c)


## O lugar "i" na tela, seguindo o leque.
func seat_px(i: int) -> Vector2:
	return px(_rooms[clampi(i, 0, _rooms.size() - 1)].global_position)


func open_seat() -> void:
	open_at.append(t)
	var i := open_at.size() - 1
	fx.sfx("card-flip", 0.95 + 0.07 * i, -8.0)
	motes(w3(seat_px(i)), 4, 45.0 * lerpf(0.6, 1.0, 1.0 - side), Vector3.UP, ABOVE)


func seats() -> void:
	if _rooms.is_empty():
		return
	if side == 1:
		game.foe_open = maxf(game.foe_open, 0.3)
	var left := 1.0 - smoothstep(_plan.fim - 0.30, _plan.fim - 0.04, t)
	for i in open_at.size():
		var v := piece_at("V", t - open_at[i])
		var xf := _rooms[i].global_transform.scaled_local(Vector3.ONE * v[3])
		var body := PackedVector3Array()
		for c: Vector2 in [Vector2(-0.48, 0.69), Vector2(0.48, 0.69), Vector2(0.48, -0.69), Vector2(-0.48, -0.69)]:
			body.append(xf * Vector3(c.x, c.y, 0))
		fill(body, hollow(v[4] * left), ABOVE)
		dashes(xf, 6.0 if side == 0 else 3.4, v[4], ABOVE, left, 0.25)
	if not open_at.is_empty():
		var mid := (seat_px(0) + seat_px(open_at.size() - 1)) * 0.5  # no meio dos que já abriram
		plus(mid, 150.0 if side == 0 else 74.0, open_at.size(), piece_at("P", t - open_at[-1])[3], left)


func _exit_tree() -> void:
	for c in _rooms:
		hand_of(side).erase(c)
		c.queue_free()


# ----------------------------------------------------------------- algarismos

## "+N" riscado à mão sobre um papel escuro. "high" é a altura em pixels.
func plus(at: Vector2, high: float, much: int, size: float, left := 1.0) -> void:
	var said := "+%d" % much
	var paper := PackedVector3Array()
	for i in 20:
		var a := TAU * i / 20.0
		paper.append(w3(at + Vector2(cos(a) * (0.42 + said.length() * 0.27), sin(a) * 0.76) * high * size))
	fill(paper, hollow(0.94 * left), ABOVE)
	write(said, at, high * size, 0.0, left)


func write(said: String, at: Vector2, high: float, roll := 0.0, left := 1.0) -> void:
	for i in said.length():
		var x := (i - (said.length() - 1) * 0.5) * 0.66
		for path: Array in [[-0.22, 0.0, 0.22, 0.0], [0.0, 0.22, 0.0, -0.22]] if said[i] == "+" else Scar.DIGITS[int(said[i])]:
			var line := PackedVector3Array()
			for k in path.size() / 2:
				line.append(w3(at + (Vector2(path[k * 2] + x, -path[k * 2 + 1]) * high).rotated(roll)))
			chalk(line, clampf(high * 0.085, 4.0, 17.0), ABOVE, false, false, left, 0.4, 0.45)
