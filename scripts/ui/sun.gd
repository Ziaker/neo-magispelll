class_name Sun
extends AngelFx
## Bênção Eterna (3, 3, 3), o sol em três pulsos: cada 3 solta um anel de luz na mesa, que devolve à mão um slot do outro, e
## põe um aro no sol. Com os três traços girando em volta, ele desce na mão de quem usou e abre mais um lugar no leque: "+1".

const SUN := Vector2(540, 1006)
const BIG := 152.0                     ## raio do sol inteiro, em pixels
const DEEP := 3.2
const BEAT: Array[float] = [0.38, 0.94, 1.58]

var n: Numeral
var _room: Card                        ## uma carta invisível, só para o leque abrir o lugar novo


## A entrada das tres e o nome sao do Numeral, como nas outras.
func play(numeral: Numeral) -> void:
	n = numeral
	await _open(n.game, n.side, PLANS.data["sol"])


func step() -> void:
	for i in 3:
		_beat(i)
	_draw_room()
	_draw_sun()
	if once("cala", 2.05):
		n.hush()
	if once("deita", 2.28):
		n.bury()
	for s: String in ["sol", "mao"]:
		if n.tune != null and once(s, n.tune.at[s]):
			n.tune.say(s)
	if once("gira", 1.98):
		fx.sfx("combat-win", 0.9, -11.0)
	if once("desce", 2.50):
		fx.sfx("card-flip", 0.7, -7.0)
	if once("pousa", 2.87):
		fx.sfx("card-play", 0.8, -4.0)
		rig.shake(0.04, 0.12)


# -------------------------------------------------------------------- os pulsos

func _beat(i: int) -> void:
	var card := n.nines[i]
	var seat: Transform3D = n._to_slot[i]
	var c := piece("C%d" % (i + 1))
	var gone := smoothstep(1.98, 2.26, t)
	if not _done.has("deita"):
		card.global_transform = Transform3D(seat.basis.scaled_local(Vector3.ONE * c[3]), seat.origin + Vector3.UP * maxf(c[1], 0.0))
		card.param("glow", 0.75 * c[4])
		card.param("burn", gone)
		card.visible = gone < 1.0
	if once("pulso%d" % i, BEAT[i]):
		if n.tune != null:
			n.tune.say("pulso%d" % i)
		fx.sfx("card-play", 0.7 + 0.12 * i, -5.0)
		fx.sfx("phase-change", 1.0 + 0.2 * i, -14.0)
		rig.shake(0.03 + 0.015 * i, 0.12)
	if once("volta%d" % i, BEAT[i] + 0.16):
		for other in n.beside(i):
			other.tween_param("glow", 1.0, 0.0, 0.3)
			n.fly_home(other, 0.02, 0.46, 0.9 if side == 1 else 0.35, 1)
	var p := piece("P%d" % (i + 1))
	if p[4] > 0.02:  # o anel corre pela mesa, e um eco mais fino vai atrás
		var far := 1.55 if side == 0 else 2.0  # do seu lado a mesa está mais perto
		var flat := Transform3D(Basis.IDENTITY, Arena.slot_pos(side, i) + Vector3.UP * 0.05)
		chalk(arc(flat, 0.0, TAU, 0.006, 0.45 + far * p[3], 0.45 + far * p[3]), lerpf(10.0, 6.0, p[3]), 0.6, true, false, p[4])
		if p[3] > 0.3:
			ribbon(arc(flat, 0.0, TAU, 0.006, 0.9 * far * p[3], 0.9 * far * p[3]), 4.0, ink(0.3), 0.6, true, false, p[4] * 0.8)


# ----------------------------------------------------------------------- o sol

func _palm() -> Vector2:
	if _room != null:
		return px(_room.global_position)
	return Vector2(860, 1700) if side == 0 else Vector2(760, 700)


func _draw_sun() -> void:
	var s := piece("S")
	if s[3] < 0.03:
		return
	var palm := _palm()
	var mid := SUN.bezier_interpolate(SUN + Vector2(0, -130), palm + Vector2(-60 if side == 0 else 90, -330 if side == 0 else 40), palm, s[2]) + Vector2(0, -120.0 * s[1])
	var size: float = BIG * s[3] * (1.0 if side == 0 else 0.94)
	var spin := deg_to_rad(s[5])
	var full := smoothstep(1.90, 2.06, t)
	for i in 3:  # três quadrados girados são quase um disco
		window(i, spot(mid, DEEP), size * 1.40, i * PI / 6.0)
	if full > 0.0:  # riscado por dentro, como o resto do giz
		var disk := PackedVector3Array()
		for i in 28:
			disk.append(spot(mid + Vector2.from_angle(TAU * i / 28.0) * size * 0.97, DEEP))
		fill(disk, hollow(0.75 * full), ABOVE)
		for i in 9:
			var off := (i - 4) / 4.6
			var half := sqrt(maxf(0.0, 1.0 - off * off)) * 0.93
			var dir := Vector2.from_angle(-0.9 + spin)
			var a := mid + (dir.orthogonal() * off - dir * half) * size
			var b := mid + (dir.orthogonal() * off + dir * half) * size
			ribbon(PackedVector3Array([spot(a, DEEP), spot(a.lerp(b, 0.5), DEEP), spot(a.lerp(b, full), DEEP)]), maxf(3.0, size * 0.026), ink(0.1, 0.55), ABOVE, false, true)
	for i in 3:
		var h := piece("H%d" % (i + 1))
		if h[3] < 0.03:
			continue
		var from := Arena.slot_pos(side, i) + Vector3.UP * 0.2
		var goal := spot(mid, DEEP)
		var at := from.bezier_interpolate(from + Vector3.UP * 0.9, goal, goal, h[2])
		var r := lerpf(0.75, wide(size, DEEP), h[2]) * float(h[3])
		chalk(arc(ring_on_table(at, r, 90.0 * h[2]), 0.0, TAU, 0.010), maxf(4.0, 10.0 * minf(1.0, s[3] * 1.2)), ABOVE, true)
	for i in 3:
		var ray := piece("R%d" % (i + 1))
		if ray[4] < 0.22:
			continue
		var way := Vector2.UP.rotated((i - 1) * 0.62 + spin)
		var a := mid + way * size * 1.20
		var b := a + way * size * 0.46 * ray[4]
		chalk(PackedVector3Array([spot(a, DEEP), spot(a.lerp(b, 0.5), DEEP), spot(b, DEEP)]), maxf(4.0, 11.0 * s[3]) * minf(1.0, ray[4] * 2.0), ABOVE)


# ------------------------------------------------------------------ o lugar novo

func _draw_room() -> void:
	if t >= 2.40 and _room == null:
		_room = Card.new().setup(1, 0, side)
		_room.visible = false
		if side == 0:
			game.holder.add_child(_room)
			_room.scale = Vector3.ONE * game.HAND_SCALE
			_room.position = game._hand_xf(maxi(game.hand.size() - 1, 0)).origin if not game.hand.is_empty() else Vector3(0, -1.2, -game.HAND_DEPTH)
		else:
			game.add_child(_room)
			_room.global_transform = game._foe_xf(maxi(game.foe_hand.size() - 1, 0), maxi(game.foe_hand.size(), 1))
		hand_of(side).append(_room)
	var v := piece("V")
	if _room != null and once("fecha", 3.58):
		hand_of(side).erase(_room)  # o leque volta ao meio enquanto a vaga se apaga
	var fades := 1.0 if t < 3.40 else smoothstep(0.05, 0.85, v[4])
	if _room == null or v[4] < 0.05:
		return
	var xf := _room.global_transform.scaled_local(Vector3.ONE * v[3])
	var body := PackedVector3Array()
	for c: Vector2 in [Vector2(-0.48, 0.69), Vector2(0.48, 0.69), Vector2(0.48, -0.69), Vector2(-0.48, -0.69)]:
		body.append(xf * Vector3(c.x, c.y, 0))
	fill(body, hollow(smoothstep(0.45, 0.85, v[4]) if t < 3.40 else fades), ABOVE)
	dashes(xf, 7.0 if side == 0 else 4.0, minf(v[4] * 1.4, 1.0) if t < 3.40 else 1.0, ABOVE, fades, 0.2)
	plus_one(xf.scaled_local(Vector3.ONE * 0.62), 10.0 if side == 0 else 5.0, ABOVE, smoothstep(0.35, 0.9, v[4]))


func _exit_tree() -> void:
	if _room != null:
		hand_of(side).erase(_room)
		_room.queue_free()
