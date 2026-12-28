class_name AngelFx
extends SpellFx
## O que as magias do Anjo tem em comum: a aureola, a asa e a pena dele, riscadas soltas no espaco.

const PLANS: JSON = preload("res://assets/spells/anjo.json")
const WING: JSON = preload("res://assets/spells/asa_do_anjo.json")

var _windows: Array[MeshInstance3D] = []


## O jogo abre a sua placa de vida onde estes quadrados passam: sem isso o giz some atrás dela.
func flying() -> Array[MeshInstance3D]:
	return _windows


## Um quadrado de "size" pixels de lado, de frente para quem vê.
func window(i: int, at: Vector3, size: float, roll := 0.0) -> void:
	while _windows.size() <= i:
		_windows.append(MeshInstance3D.new())
		_windows[-1].top_level = true
		add_child(_windows[-1])
	_windows[i].global_transform = Transform3D((rig.goal.basis * Basis(Vector3.BACK, roll)).scaled_local(Vector3.ONE * wide(size, depth(at))), at)


# -------------------------------------------------------------------- lugares

## De frente para quem vê, com tantos pixels por unidade.
func facing(at: Vector2, deep: float, pixels: float, roll := 0.0) -> Transform3D:
	return Transform3D((rig.goal.basis * Basis(Vector3.BACK, roll)).scaled_local(Vector3.ONE * wide(pixels, deep)), spot(at, deep))


## Uma argola vista de lado: "tilt" 90 é de frente, 0 é de perfil. "spin" a inclina na tela.
func ring_at(at: Vector3, radius: float, tilt: float, spin := 0.0) -> Transform3D:
	return Transform3D((rig.goal.basis * Basis(Vector3.BACK, spin) * Basis(Vector3.RIGHT, deg_to_rad(tilt))).scaled_local(Vector3.ONE * radius), at)


## A mesma argola entre deitada na mesa (tilt 0) e de frente para a câmera (90).
func ring_on_table(at: Vector3, radius: float, tilt: float) -> Transform3D:
	var front := rig.goal.basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, PI * 0.5)
	return Transform3D(Basis(Quaternion.IDENTITY.slerp(front, tilt / 90.0)).scaled_local(Vector3.ONE * radius), at)


## Leva uma carta da pose "a" à pose "b" pela tela, como as outras magias fazem.
func bow(a: Array, b: Array, ha: Vector2, hb: Vector2, u: float, turn: float) -> Transform3D:
	return rig.goal * game._bow(a, b, ha, hb, u, turn)


func eye(xf: Transform3D) -> Array:
	return game._seen(rig.goal.affine_inverse() * xf)


func hand_of(who: int) -> Array:
	return game.hand if who == 0 else game.foe_hand


## O lugar de uma carta na mão, no mundo.
func home(who: int, i: int, n: int) -> Transform3D:
	if who == 1:
		return game._foe_xf(i, n)
	return rig.goal * game._hand_xf(i).scaled_local(Vector3.ONE * game.HAND_SCALE)


# ----------------------------------------------------------------------- giz

## Um arco no plano xz de "xf" (raio 1), com o tremor de quem risca à mão.
func arc(xf: Transform3D, from := 0.0, to := TAU, wobble := 0.012, rx := 1.0, rz := 1.0) -> PackedVector3Array:
	var rng := dice(int(rx * 40.0) + 3)
	var n := maxi(4, int(60.0 * absf(to - from) / TAU))
	var whole := absf(to - from) >= TAU - 0.001
	var out := PackedVector3Array()
	for i in n if whole else n + 1:
		var a := from + (to - from) * i / n
		var k := 1.0 + rng.randf_range(-wobble, wobble)
		out.append(xf * Vector3(cos(a) * rx * k, 0.0, sin(a) * rz * k))
	return out


## A auréola do Anjo: o aro e os três traços dele, que ficam acima do aro na tela. A metade de trás pode ir atrás de uma carta.
func halo(xf: Transform3D, w: float, strokes: Array, front := 3.0, behind := -1.0, left := 1.0) -> void:
	if behind < 0.0:
		chalk(arc(xf), w, front, true, false, left)
	else:
		chalk(arc(xf, PI, TAU), w, behind, false, false, left)  # z negativo é o fundo
		chalk(arc(xf, 0.0, PI), w, front, false, false, left)
	var up := rig.goal.basis.y
	var r := xf.basis.x.length()
	for i in strokes.size():
		var long: float = strokes[i]
		if long <= 0.15:
			continue
		var a := (i - 1) * 0.62
		var way := rig.goal.basis.x * sin(a) + up * cos(a)
		var high := absf(xf.basis.z.dot(up))
		var base := xf.origin + rig.goal.basis.x * sin(a) * r * 0.86 + up * (cos(a) * high + 0.30 * r)
		chalk(PackedVector3Array([base, base + way * r * 0.21 * long, base + way * r * 0.42 * long]), w * 0.95, front, false, false, left)


## A mesma asa do rosto dele. "bend" são os giros, em graus, do braço, das três penas e das pontas delas. x cresce para fora.
func wing(xf: Transform3D, bend: Array, w: float, front := 3.0, left := 1.0, paper := 0.92, white := 0.0) -> void:
	var joints: Array = WING.data.juntas
	var turned: Array[Transform2D] = []
	for i in 7:
		var parent := -1 if i == 0 else (0 if i % 2 == 1 else i - 1)
		var pivot := Vector2(joints[i][0], joints[i][1])
		var here := Transform2D(0.0, pivot) * Transform2D(deg_to_rad(bend[i]), Vector2.ZERO) * Transform2D(0.0, -pivot)
		turned.append(here if parent < 0 else turned[parent] * here)
	var shape := []
	for line: Dictionary in WING.data.linhas:
		var out := PackedVector3Array()
		for p: Array in line.pts:
			var rest := Vector2(p[0], p[1])
			var at := Vector2.ZERO
			var sum := 0.0
			for much: Array in p[2]:
				at += turned[int(much[0])] * rest * float(much[1])
				sum += much[1]
			at /= maxf(sum, 0.001)
			out.append(xf * Vector3(at.x, at.y, 0.0))
		shape.append([out, line.fecha])
	if paper > 0.0 and left > 0.5:
		fill(shape[0][0], hollow(paper), front)
	for i in range(1, shape.size()):
		ribbon(shape[i][0], w * 0.42, ink(white, 0.80), front, false, false, left)
	chalk(shape[0][0], w, front, true, false, left, 0.30, white)


## Uma pena solta: cabo, contorno e algumas barbas. A ponta do cabo fica na origem de "xf" e ela cresce para cima.
func feather(xf: Transform3D, w: float, front := 3.0, left := 1.0) -> void:
	var edge := [PackedVector3Array(), PackedVector3Array()]
	for i in 11:
		var k := i / 10.0
		var bulge := pow(sin(PI * pow(k, 0.72)), 0.75) * 0.17
		for s in 2:
			edge[s].append(xf * Vector3(bulge * (s * 2 - 1) + 0.08 * sin(k * 2.4), lerpf(0.22, 1.0, k), 0.0))
	var poly: PackedVector3Array = edge[0].duplicate()
	var back: PackedVector3Array = edge[1].duplicate()
	back.reverse()
	poly.append_array(back.slice(1, 10))
	fill(poly, hollow(0.92 * left), front)
	var shaft := PackedVector3Array()
	for i in 7:
		var k := i / 6.0
		shaft.append(xf * Vector3(0.08 * sin(maxf(0.0, (k - 0.22) / 0.78) * 2.4), k * 0.97, 0.0))
	for i in range(2, 10, 2):
		for s in 2:
			ribbon(PackedVector3Array([shaft[clampi(int(lerpf(0.22, 1.0, i / 10.0) * 6.0) - 1, 1, 5)], edge[s][i]]), w * 0.55, ink(0.0, 0.8), front, false, false, left)
	ribbon(poly, w, ink(0.1), front, true, false, left)
	ribbon(shaft, w * 1.1, ink(0.75), front, false, false, left)
