class_name Fling
extends Toss
## Arremesso: a carta sai da mão num arco só e cai aberta no topo do Cemitério. É o descarte sem enfeite, e o padrão.


func kind() -> int:
	return 3


func _init() -> void:
	gap = 0.07


func leaves() -> float:
	return 0.26 + gap * (old.size() - 1)


func act() -> void:
	for i in old.size():
		if not _down.has(old[i]):
			one(i, old[i], t - gap * i)


func one(i: int, c: Card, u: float) -> void:
	var v := piece_at("V", u)
	var far := maxf(v[2], 0.0) if near else v[2]  # solta em cima do monte, ela só cai
	var k := clampf(far, 0.0, 1.0)
	var way := 1.0 if side == 0 else -1.0
	var high := (40.0 if near else 170.0 if side == 0 else 110.0) * 4.0 * k * (1.0 - k)
	var from: Transform3D = _froms[c]
	var flip := 0.0
	if from.basis.z.dot(rig.goal.basis.z) < 0.0:  # de costas: todas se viram para o mesmo lado, logo na saída
		from.basis = from.basis * Basis(Vector3.UP, PI)
		flip = 180.0 * (1.0 - smoothstep(0.06, 0.27, u))
	leap(c, from, pile(), far, high, v[5] * way * (0.4 if near else 1.0), v[3], flip)
	c.param("bend", 0.13 * sin(PI * k) * (1.0 if side == 0 else 0.4))
	c.front = ABOVE - 4.0 + 0.05 * i if k < 0.9 else 5.0 + 0.1 * i
	if once("joga%d" % i, gap * i + 0.08):
		fx.sfx("card-flip", 1.05 + 0.06 * i, -7.0)
	if u >= 0.44:
		c.param("bend", 0.0)
		settle(c)
		c.squash(1.14, 1.09, 0.20)
		motes(Arena.GRAVE + Vector3.UP * 0.10, 4, 80.0, Vector3.UP, 6.0)
