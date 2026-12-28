class_name Drum
extends Ricochet
## Munição Infinita (9, 9, 9), o tambor: cada tiro gira um dente de um tambor de nove câmaras, e as cartas que as magias dele
## descartaram nos últimos três turnos saem do Cemitério como cartuchos e o enchem. Três ricochetes devolvem à mão o que o outro
## tinha no campo. O tambor corre, trava e rola pela mão, que abre um lugar por carta contada, com o "+N". Nos dois sentidos.

const SHOTS: Array[float] = [0.04, 0.28, 0.49, 0.67, 0.83, 0.98, 1.13, 1.28]  ## os do gesto dele, que começa 0,40 s antes
const BACK: Array[int] = [2, 4, 6]     ## os tiros que devolvem cada slot
const MID := Vector2(540, 1000)        ## o meio da mesa, acima do nome dito
const NEAR := 2.0                      ## tudo se risca nesta distância da câmera, por cima da mão
const BIG := 172.0

var n: Numeral
var total := 0
var pace := 1.0                        ## o seu lado corre mais
var open_at: Array[float] = []         ## quando cada lugar da mão se abriu
var _rooms: Array[Card] = []           ## cartas invisíveis, só para o leque abrir os lugares
var _lines := {}
var _windows: Array[MeshInstance3D] = []


## As regras já andaram: a conta está no que elas acabaram de avisar.
func count(numeral: Numeral) -> void:
	n = numeral
	var said: Array = n.game.engine.events.filter(func(e: Dictionary) -> bool: return e.type == "hand_bonus_set" and int(e.player) == n.side)
	total = int(said[-1].amount) if not said.is_empty() else 0
	pace = 0.85 if n.side == 0 else 1.0
	n.game._spell = self
	await _open(n.game, n.side, PLANS.data["tambor_seu" if n.side == 0 else "tambor"])
	n.game._spell = null
	_close_rooms()
	n.game._sync()


func gesture() -> void:
	pass  # o gesto dele já começou junto com o nome


func lingers() -> bool:
	return false


## A placa da sua vida se abre onde o tambor passa a caminho da sua mão.
func flying() -> Array[MeshInstance3D]:
	return _windows


func step() -> void:
	_nines(1.50 * pace)
	if once("cala", 1.75 * pace):
		n.hush()
	_seats()
	for i in 8:
		_bullet(i)
	for i in total:
		_load(i)
	_wheel()
	if once("corre", 1.56 * pace):
		fx.sfx("card-flip", 1.8, -6.0)
	if once("trava", 1.99 * pace):
		fx.sfx("combat-tie", 0.9, -3.0)
		fx.sfx("card-play", 1.5, -5.0)
		rig.shake(0.06, 0.15)
		fx.burst(_w3(MID), wide(300.0, NEAR), Kit.hot(side, 0.6), 0.14, false, 14.0, ABOVE - 0.3)
	if once("lugar", 2.10 * pace):
		_make_room()
	if once("pousa", 2.49 * pace):
		fx.sfx("card-play", 0.8, -4.0)
	if piece("D")[2] > 1.0:
		var x := _where().x
		while open_at.size() < total and (x > _seat_px(open_at.size()).x + 10.0 or piece("D")[2] > 1.97):
			_open_seat()


# --------------------------------------------------------------------- tiros

## A boca do mosquete dele, ou o alto do 9 que atira agora.
func _mouth(i: int) -> Vector3:
	return muzzle(Vector3.ZERO) if side == 1 else n._to_slot[i % 3].origin + Vector3(0, 0.12, -0.55)


## O tiro acerta a borda de raspão e ricocheteia para fora da tela.
func _bullet(i: int) -> void:
	if once("tiro%d" % i, SHOTS[i] * pace):
		var from := px(_mouth(i))
		var rim_ := MID + (Vector2(-120, -124) if side == 1 else Vector2([-124, -150, 150][i % 3], [120, 84, 84][i % 3]))
		var out := Vector2(-40.0 if rim_.x < 540.0 else 1120.0, rim_.y + [-60, 40, -150][i % 3])
		_lines[i] = [_w3(from), _w3(rim_), _w3(out)]
		fx.sfx("combat-tie", 1.15 + 0.07 * i, -7.0)
		fx.sfx("card-shatter", 2.0, -17.0)
		rig.shake(0.02 + 0.003 * i, 0.10)
		fx.burst(_lines[i][0], wide(90.0, NEAR), Kit.hot(side, 0.8), 0.11, false, 7.0, ABOVE)
	if not _lines.has(i):
		return
	shot("A%d" % (i + 1), _lines[i])
	if once("raspa%d" % i, SHOTS[i] * pace + 0.055):
		fx.burst(_lines[i][1], wide(70.0, NEAR), Kit.hot(side, 0.7), 0.12, false, 7.0, ABOVE)
		motes(_lines[i][1], 5, 50.0)
		fx.sfx("combat-tie", 2.1, -13.0)
		if i in BACK:
			_send_back(BACK.find(i))


## O que o outro tinha no slot volta para a mão dele.
func _send_back(s: int) -> void:
	for c in n.beside(s):
		c.tween_param("glow", 1.0, 0.0, 0.3)
		n.fly_home(c, 0.02, 0.46, 0.9 if side == 1 else 0.35, 1)


## Os três 9 deitados nos slots: acendem, recuam quando atiram e se desfazem em giz.
func _nines(gone_at: float) -> void:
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


# -------------------------------------------------------------------- tambor

## Em que tiro a carta "i" entra, e em que câmara: espalhadas do segundo ao último, uma por câmara enquanto houver vaga.
func _beat(i: int) -> int:
	return 1 + i % 7 if total > 7 else 1 + roundi(i * 6.0 / maxi(total - 1, 1))


func _chamber(i: int) -> int:
	return _beat(i) if i < 7 else [8, 0][i - 7] if i < 9 else i % 9


func _lands(i: int) -> float:
	return (SHOTS[_beat(i)] + 0.06 * (i / 7)) * pace + 0.035


func _load(i: int) -> void:
	var lands := _lands(i)
	var start := lands - 0.26
	if t < start or t >= lands:
		return
	var v := piece_at("C", t - start)
	var from := px(Arena.GRAVE + Vector3.UP * 0.2)
	var to := MID + Vector2(0, -BIG * 0.63) if i < 7 else MID + _way(_chamber(i)) * BIG * 0.63
	var bend := Vector2(lerpf(from.x, to.x, 0.45), minf(from.y, to.y) - 190.0)
	var at := from.lerp(bend, v[2]).lerp(bend.lerp(to, v[2]), v[2])
	var ahead := bend.lerp(to, minf(v[2] + 0.1, 1.0)) - from.lerp(bend, minf(v[2] + 0.1, 1.0))
	if once("sobe%d" % i, start):
		motes(_w3(from), 4, 45.0)
	_cartridge(at, ahead.angle() + PI * 0.5, 84.0 * v[3])


## O estojo com o friso e a bala na ponta. "a" é para onde a ponta olha, "long" o comprimento em pixels.
func _cartridge(at: Vector2, a: float, long: float) -> void:
	if long < 2.0:
		return
	var edge := PackedVector3Array()
	for p in Reload.SHAPE:
		edge.append(_w3(at + p.rotated(a) * long))
	fill(edge, hollow(), ABOVE)
	ribbon(edge, 4.5, ink(0.7), ABOVE, true)
	for y: float in [-0.10, 0.36]:
		ribbon(PackedVector3Array([_w3(at + Vector2(-0.17, y).rotated(a) * long), _w3(at + Vector2(0.17, y).rotated(a) * long)]), 3.6, ink(0.7), ABOVE)


## Do meio da mesa à mão, em curva, e depois por cima dos lugares, da esquerda para a direita.
func _where() -> Vector2:
	var z := piece("D")[2]
	if z <= 0.0 or _rooms.is_empty():
		return MID
	var a := _seat_px(0) - Vector2(80.0 if side == 0 else 60.0, 0.0)
	var b := _seat_px(_rooms.size() - 1) + Vector2(110.0 if side == 0 else 60.0, 0.0)
	b.x = minf(b.x, 990.0)  # com a mão cheia, ele para antes da borda da tela
	if z <= 1.0:
		var bend := MID.lerp(a, 0.5) + Vector2(-170, -60)
		return MID.lerp(bend, z).lerp(bend.lerp(a, z), z)
	return a.lerp(b, z - 1.0)


## O rumo da câmara "i", com o tambor girado como está agora.
func _way(i: int) -> Vector2:
	return Vector2.from_angle(deg_to_rad(piece("D")[5]) - PI * 0.5 - TAU * i / 9.0)


func _circle(at: Vector2, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 28:
		out.append(_w3(at + Vector2.from_angle(TAU * i / 28.0) * r))
	return out


func _wheel() -> void:
	var v := piece("D")
	var at := _where()
	if side == 0:
		_window(at, BIG * v[3] * 1.9 if v[2] > 0.0 and v[3] >= 0.10 else 0.0)
	if v[3] < 0.10:
		return
	var r := BIG * v[3] * (1.0 if side == 0 or v[2] <= 0.0 else lerpf(1.0, 0.66, minf(v[2], 1.0)))
	var w := clampf(r * 0.055, 3.0, 9.0)
	var spin := deg_to_rad(v[5])
	# a borda tem um dente entre cada câmara
	var edge := PackedVector3Array()
	for i in 72:
		var a := TAU * i / 72.0
		edge.append(_w3(at + Vector2.from_angle(a + spin - PI * 0.5 + PI / 9.0) * r * (1.0 - 0.10 * pow(maxf(0.0, cos(a * 9.0)), 6.0))))
	fill(edge, hollow(0.97), ABOVE)
	chalk(edge, w, ABOVE, true)
	var full := {}
	for i in total:
		if t >= _lands(i):
			full[_chamber(i)] = true
	var fast := smoothstep(1.60, 1.72, t / pace) * (1.0 - smoothstep(1.86, 1.96, t / pace))
	if fast > 0.0:  # correndo, as câmaras viram riscos em volta
		for i in 9:
			var a := spin + TAU * i / 9.0
			var line := PackedVector3Array()
			for k in 7:
				line.append(_w3(at + Vector2.from_angle(a + k * 0.09) * r * 0.63))
			ribbon(line, w * (1.6 if full.has(i) else 0.8), ink(0.5 if full.has(i) else 0.1, fast), ABOVE, false, true)
	if fast < 0.99:
		for i in 9:
			var hole_ := at + _way(i) * r * 0.63
			if full.has(i):
				fill(_circle(hole_, r * 0.165), ink(0.55, 1.0 - fast), ABOVE)
				fill(_circle(hole_, r * 0.075), hollow(1.0 - fast), ABOVE)
			ribbon(_circle(hole_, r * 0.175), w * 0.7, ink(0.35, 1.0 - fast), ABOVE, true)
	ribbon(_circle(at, r * 0.20), w * 0.7, ink(0.2), ABOVE, true)


func _window(at: Vector2, size: float) -> void:
	if _windows.is_empty():
		_windows.append(MeshInstance3D.new())
		_windows[0].top_level = true
		add_child(_windows[0])
	var there := _w3(at) if size > 0.0 else rig.goal.origin + rig.goal.basis.z * 3.0
	_windows[0].global_transform = Transform3D(rig.goal.basis.scaled_local(Vector3.ONE * wide(maxf(size, 1.0), NEAR)), there)


# ------------------------------------------------------------------- lugares

func _hand() -> Array:
	return game.hand if side == 0 else game.foe_hand


## O leque abre espaço para as cartas a mais, ainda sem riscar nada.
func _make_room() -> void:
	for i in total:
		var c := Card.new().setup(1, 0, side)
		c.visible = false
		var last: Card = _hand().back() if not _hand().is_empty() else null
		if side == 0:
			game.holder.add_child(c)
			c.scale = Vector3.ONE * game.HAND_SCALE
			c.position = last.position if last != null else Vector3(0, -1.2, -game.HAND_DEPTH)
		else:
			game.add_child(c)
			c.global_transform = last.global_transform if last != null else game._foe_xf(0, 1)
		_hand().append(c)
		_rooms.append(c)


## O lugar "i" na tela, seguindo o leque.
func _seat_px(i: int) -> Vector2:
	return px(_rooms[clampi(i, 0, _rooms.size() - 1)].global_position)


func _open_seat() -> void:
	open_at.append(t)
	var i := open_at.size() - 1
	fx.sfx("card-flip", minf(0.95 + 0.07 * i, 1.8), -8.0)
	motes(_w3(_seat_px(i)), 4, 45.0 if side == 0 else 27.0)


func _seats() -> void:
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
		var mid := (_seat_px(0) + _seat_px(open_at.size() - 1)) * 0.5  # no meio dos que já abriram
		mid.y = minf(mid.y, 1790.0)  # com muitos lugares o leque desce, e o número não sai da tela com ele
		_plus(mid, (150.0 if side == 0 else 74.0) * piece_at("P", t - open_at[-1])[3], left)


## "+N" riscado à mão sobre um papel escuro. "high" é a altura em pixels.
func _plus(at: Vector2, high: float, left: float) -> void:
	var said := "+%d" % open_at.size()
	var paper := PackedVector3Array()
	for i in 20:
		var a := TAU * i / 20.0
		paper.append(_w3(at + Vector2(cos(a) * (0.42 + said.length() * 0.27), sin(a) * 0.76) * high))
	fill(paper, hollow(0.94 * left), ABOVE)
	for i in said.length():
		var x := (i - (said.length() - 1) * 0.5) * 0.66
		for path: Array in [[-0.22, 0.0, 0.22, 0.0], [0.0, 0.22, 0.0, -0.22]] if said[i] == "+" else Scar.DIGITS[int(said[i])]:
			var line := PackedVector3Array()
			for k in path.size() / 2:
				line.append(_w3(at + Vector2(path[k * 2] + x, -path[k * 2 + 1]) * high))
			chalk(line, clampf(high * 0.085, 4.0, 17.0), ABOVE, false, false, left, 0.4, 0.45)


func _exit_tree() -> void:
	_close_rooms()


func _close_rooms() -> void:
	for c in _rooms:
		_hand().erase(c)
		c.queue_free()
	_rooms.clear()


func _w3(p: Vector2) -> Vector3:
	return spot(p, NEAR)
