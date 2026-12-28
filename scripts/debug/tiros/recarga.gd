extends "res://scripts/debug/tiros/tiro.gd"
## Protótipo. A base da Recarga Rápida: do Coringa sai a munição e a mão do oponente passa a ser o pente. Nada é descartado agora:
## a marca fica na mão até o próximo J ou Q. O movimento vem de recarga.py, no Blender; as batidas são as do gesto dele.

const LOAD: JSON = preload("res://scripts/debug/tiros/recarga.json")
const NEAR := 2.0                      ## tudo se risca nesta distância da câmera, por cima da mão

var joker: Card
var row: Array[Card] = []
var pace := 1.0                        ## o seu lado corre mais
var big := 1.0                         ## a mão de lá é pequena; a sua, grande
var _rest: Array[Transform3D] = []


func start_m(main: Node3D, monster: Card, plan: String) -> void:
	PLANS.data.merge(LOAD.data, true)
	joker = monster
	pace = 0.80 if monster.side == 0 else 1.0
	big = 0.62 if monster.side == 0 else 1.0
	for c: Card in main.hand if monster.side == 1 else main.foe_hand:
		row.append(c)
		_rest.append(c.global_transform)
		main._held[c] = self
	stay = 1.3  # no jogo, até o próximo J ou Q
	await _open(main, monster.side, plan + ("_seu" if monster.side == 0 else ""))


func gesture() -> void:
	if side == 1:
		game.enemy.cast("monster")


func pump() -> void:
	var v := piece("J")
	joker.body.scale = Vector3.ONE * v[3]
	joker.param("glow", 0.5 * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(1.4 * pace, 1.8 * pace, t)))
	for i in 3:
		if once("soco%d" % i, [0.51, 0.765, 0.93][i] * pace):
			fx.sfx("card-play", 1.15 + 0.12 * i, -5.0)
			motes(joker.global_position, 5, 55.0, Vector3.UP, 6.0)


## Cada carta com o salto do plano, atrasado por "lag" segundos por carta a partir da direita, por onde a munição chega.
func hop(lag: float, when: Array = []) -> void:
	for i in row.size():
		if not game._held.has(row[i]):
			continue
		var v := piece_at("M", when[i] if not when.is_empty() else t - lag * (row.size() - 1 - i))
		var xf := _rest[i]
		var s := xf.basis.get_scale().x
		xf.origin += xf.basis.y.normalized() * v[1] * s
		row[i].global_transform = Transform3D(xf.basis * Basis(Vector3.BACK, deg_to_rad(v[5])) * Basis.from_scale(Vector3.ONE * v[3]), xf.origin)


func free_hand() -> void:
	if not once("solta", _plan.fim - 0.03):
		return
	joker.body.scale = Vector3.ONE
	for i in row.size():
		row[i].global_transform = _rest[i]
		game._held.erase(row[i])


## Um ponto da carta "i" na tela: x e y em larguras de carta, com o meio na origem.
func on(i: int, x: float, y: float) -> Vector2:
	return px(row[i].global_transform * Vector3(x, y, 0.0))


func at_joker() -> Vector2:
	return px(joker.global_position)


func w3(p: Vector2) -> Vector3:
	return spot(p, NEAR)


## Um cartucho: o estojo com o friso e a bala na ponta. "a" é para onde a ponta olha, "long" o comprimento em pixels.
func cartridge(at: Vector2, a: float, long: float, w := 4.0, left := 1.0, white := 0.35) -> void:
	if long < 2.0:
		return
	var edge := PackedVector3Array()
	for p: Vector2 in [Vector2(-0.17, 0.5), Vector2(-0.17, -0.10), Vector2(-0.12, -0.30), Vector2(0.0, -0.5), Vector2(0.12, -0.30), Vector2(0.17, -0.10), Vector2(0.17, 0.5)]:
		edge.append(w3(at + p.rotated(a) * long))
	fill(edge, hollow(left), ABOVE)
	ribbon(edge, w, ink(white), ABOVE, true, false, left)
	for y: float in [-0.10, 0.36]:
		ribbon(PackedVector3Array([w3(at + Vector2(-0.17, y).rotated(a) * long), w3(at + Vector2(0.17, y).rotated(a) * long)]), w * 0.8, ink(white), ABOVE, false, false, left)


## A linha que vai do Coringa à mão e a atravessa da direita para a esquerda, à altura "y" das cartas.
func road(y: float, over := 0.55) -> PackedVector2Array:
	var pts: Array[Vector2] = []
	var from := at_joker()
	var into := on(row.size() - 1, over, y)
	var mid := from.lerp(into, 0.5) + Vector2(70.0 if side == 0 else 90.0, 0.0)
	for i in 14:
		var u := i / 14.0
		pts.append(from.lerp(mid, u).lerp(mid.lerp(into, u), u))
	pts.append(into)
	for i in range(row.size() - 1, -1, -1):
		pts.append(on(i, 0.0, y))
	pts.append(on(0, -over, y))
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		for k in 4:
			out.append(pts[i].lerp(pts[i + 1], k / 4.0))
	out.append(pts[-1])
	return _soft(out)


func _soft(line: PackedVector2Array) -> PackedVector2Array:
	for pass_ in 5:
		var next := line.duplicate()
		for i in range(1, line.size() - 1):
			next[i] = (line[i - 1] + line[i] * 2.0 + line[i + 1]) * 0.25
		line = next
	return line


## Comprimento somado em cada ponto da linha, e o ponto e o rumo a uma distância do começo.
func measure(line: PackedVector2Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		out.append(out[-1] + line[i].distance_to(line[i - 1]))
	return out


func along(line: PackedVector2Array, run: PackedFloat32Array, d: float) -> Array:
	var i := clampi(run.bsearch(d) - 1, 0, line.size() - 2)
	var u := clampf((d - run[i]) / maxf(run[i + 1] - run[i], 0.001), 0.0, 1.0)
	return [line[i].lerp(line[i + 1], u), (line[i + 1] - line[i]).angle()]


## A inclinação da carta na tela.
func lean(i: int) -> float:
	return (on(i, 0.0, 0.5) - on(i, 0.0, -0.5)).angle() + PI * 0.5


## A placa da sua vida se abre onde a munição passa a caminho da sua mão.
func open_plate(line: PackedVector2Array, run: PackedFloat32Array, from: float, to: float) -> void:
	if side == 0:
		return
	for i in line.size():
		if line[i].y > 1440.0:
			var passes := to > run[i] - 40.0 and from < run[i] + 60.0
			window(0, w3(line[i]) if passes else rig.goal.origin + rig.goal.basis.z * 3.0, 120.0)
			return
