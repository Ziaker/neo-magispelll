# Receita: Cometa e Três dardos

Dois efeitos criados em 24/12/2026 como opções A e B do K do Mago (Destruição de Reforço). O K ficou com a opção C, o Enxame. **A ideia destes dois será usada nos efeitos do Piromante.**

Ainda não foi decidido qual deles vai para qual carta do Piromante, nem se a cor muda. Pergunte ao criador antes de usar.

**Cometa** (em cima, você lança; embaixo, o oponente lança)

![Cometa: a carta se acende, vira um núcleo com dois fios em volta, voa em arco e estoura o reforço](cometa.jpg)

**Três dardos** (em cima, você lança; embaixo, o oponente lança)

![Três dardos: a carta se parte em três tiras, que viram dardos e saem um a um](tres-dardos.jpg)

---

## O que os dois têm em comum

- São mísseis **mágicos**: luz, nunca foguete. Nada de casco, bico ou aletas.
- Tudo é traço de giz, sem brilho desfocado nem transparência. O desenho do núcleo e da carta muda 14 vezes por segundo, e o da cauda, 18.
- **Núcleo:** miolo branco, com pontas irregulares na cor de quem lança.
- **Cauda:** labareda branca perto do núcleo, que passa para a cor de quem lança, escurece e se solta em fios. É uma fita desenhada pelo caminho que o núcleo acabou de fazer.
- **Voo:** sempre em curva (Bézier de 4 pontos), começando devagar e acelerando até o alvo. Antes de sair, o núcleo recua um pouco e incha.
- **Cor:** `Kit.ACCENT[lado]`, azul para você e vermelho para o oponente.
- Funciona nas duas direções. O oponente lança do lado dele da mesa, 15% maior para compensar a distância.

### A carta vira luz (0 a 0,6 s)

1. Em 0,34 s ela vai do lugar em que o anúncio a deixou até o ponto de lançamento, de frente para a câmera.
2. A partir de 0,16 s, riscos brancos entram pela borda e tomam a carta.
3. A partir de 0,30 s, o papel se rasga de fora para dentro enquanto a carta torce 3,6 rad e se recolhe num ponto. O núcleo nasce antes de ela sumir, para não haver um instante vazio.

### Impacto final

O reforço se parte em 5 cacos que saltam e se desfazem entre 0,42 e 0,84 s. Junto vêm um clarão riscado, um anel baixo na mesa, 70 faíscas em ponto, um tremor curto e um pulo da carta principal, que fica. O reforço pousa no Cemitério 0,34 s depois do impacto, e a magia, 0,62 s.

## Cometa

A carta inteira vira **um** núcleo grande. Um golpe só. Dura 2,2 s.

| Momento | O que acontece |
|---|---|
| 0,34 s | Nasce o núcleo (tamanho 0,40) e dois fios de luz (0,11), com 30 faíscas em ponto |
| 0,34 a 0,72 s | Ele paira. Os fios giram em volta a 13 rad/s, opostos, num círculo de raio 0,62 de frente para a câmera |
| 0,56 a 0,72 s | Carrega: recua 0,22 e incha 22% |
| 0,72 s | Dispara, com 24 faíscas |
| 0,72 a 1,20 s | Voa num arco alto e aberto para a direita. O avanço é `u^1,5`, e os fios fecham o raio de 0,62 para 0,40 |
| 1,20 s | Impacto final |

O círculo dos fios precisa ficar no plano da câmera: deitado, ele vira um polígono na volta. A curva de chegada também precisa ser suave, ou a cauda se embola no alvo.

## Três dardos

A carta se parte em **três tiras** verticais, e cada uma vira um dardo. Dois golpes leves e um forte. Dura 2,4 s.

| Momento | O que acontece |
|---|---|
| 0,38 / 0,43 / 0,48 s | Nascem os dardos da esquerda, do meio e da direita (tamanho 0,24), a 0,62 um do outro; o do meio fica 0,34 mais alto |
| até a saída | Pairam, balançando 0,05 para cima e para baixo, cada um no seu ritmo |
| 0,76 s | Sai o da **esquerda**, abrindo a curva para a esquerda |
| 0,92 s | Sai o da **direita**, abrindo para a direita |
| 1,08 s | Sai o do **meio**, por cima |
| 1,18 s e 1,34 s | Os dois primeiros batem nas pontas do reforço: clarão pequeno, 24 faíscas e um pulinho das cartas |
| 1,50 s | O terceiro acerta o centro: impacto final |

Cada voo dura 0,42 s, com avanço `u^1,4`. Antes de sair, o dardo recua 0,16 e incha 25%. O som de saída fica mais agudo a cada dardo.

## Código

É o código dos protótipos, sem a opção C. Ele usa o que já existe no jogo (`Card`, `Arena`, `Kit`, `Rig`, `Fx` e `chalk.gdshaderinc`). Os itens 2 a 6 já estão no jogo por causa do Enxame (`scripts/ui/swarm.gd`), com pequenas diferenças: `Bolt.setup` recebe também a duração da cauda, e os cacos usam só `cuts`. Aproveite os que já existem e traga daqui só o item 1, adaptado a eles.

### 1. `scripts/ui/light_missile.gd`

```gdscript
class_name LightMissile
extends Node
## A carta vira missil magico. a = um cometa, b = tres dardos.

var game: Node3D
var mode := "a"
var side := 0          ## quem lanca
var own := 1           ## de quem e o slot
var slot := 1
var k: Card
var prey: Card         ## o reforco
var stay: Card         ## a principal, que fica
var rows := {}
var name_ := ""
var t := 0.0
var going := false
var fired := {}
var pieces: Array[Card] = []
var seeds := []
var base: Transform3D    ## onde a carta se partiu
var shells: Array[MeshInstance3D] = []
var bolts: Array[Bolt] = []
var from: Transform3D    ## onde o anuncio deixou o K
var ends := 2.0


func flying() -> Array[MeshInstance3D]:
	return []


func once(key: String, at: float) -> bool:
	if t < at or fired.has(key):
		return false
	fired[key] = true
	return true


func part(a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


func ease_out(u: float, p := 3.0) -> float:
	return 1.0 - pow(1.0 - u, p)


func eye(xf: Transform3D) -> Array:
	return game._seen(game.rig.goal.affine_inverse() * xf)


func px_of(p: Vector3) -> Vector2:
	return game.rig.px_from(game.rig.goal, p)


func roll(a: float) -> Quaternion:
	return Quaternion(Vector3.BACK, a)


func pose(px: Vector2, wide: float, depth: float, q := Quaternion.IDENTITY) -> Array:
	return [px, depth, wide * Rig.HALF / 540.0, q]


func mix_(a: Array, b: Array, u: float, ha := Vector2.ZERO, hb := Vector2.ZERO) -> Transform3D:
	var px: Vector2 = (a[0] as Vector2).bezier_interpolate(a[0] + ha, b[0] + hb, b[0], u)
	var depth := 1.0 / lerpf(1.0 / a[1], 1.0 / b[1], u)
	return Transform3D(Basis((a[3] as Quaternion).slerp(b[3], u)).scaled(Vector3.ONE * lerpf(a[2], b[2], u) * depth), game.rig.at(px, depth))


func put(c: Card, xf: Transform3D, what: String) -> void:
	c.global_transform = game.rig.goal * xf
	note(c.global_transform, what)


func note(xf: Transform3D, what: String) -> void:
	var b := xf.basis
	var p := xf.origin
	var px := px_of(p)
	var track: Array = rows.get_or_add(name_ + "_" + what, [])
	track.append({"t": track.size() / 60.0, "px": [px.x, px.y], "pos": [p.x, p.y, p.z], "base": [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z], "corpo": [1.0, 1.0], "bend": 0.0})


func grave_xf(over := 0) -> Transform3D:
	return Transform3D(Basis(Card.lying(true)).scaled(Vector3.ONE * Arena.PILE), Arena.GRAVE + Vector3.UP * game._stack(game.grave.size() + over))


func puff(p: Vector3, r: float, n := 60, speed := 3.0) -> void:
	game.fx.sparks(n, Kit.hot(side, 0.5), {"from": p, "radius": r, "aim": game.rig.goal.basis.y, "spread": 1.0, "speed": speed, "gravity": 4.0, "life": 0.5,
			"size": Vector2(0.028, 0.07), "front": 6.2, "floor_y": 0.05})


func begin(who: int, magic: Card, reinforce: Card, main_: Card, s: int) -> void:
	side = who
	own = 1 - who
	slot = s
	k = magic
	prey = reinforce
	stay = main_
	name_ = "ida" if who == 0 else "volta"
	t = 0.0
	fired.clear()
	from = k.global_transform
	k.front = 99.0
	k.param("rim", 1.0)
	prey.pick_up()
	prey.front = Card.ON_TABLE + 0.2
	game._held[prey] = self
	game.extra[own][slot] = null
	bolts.clear()
	ends = {"a": 2.2, "b": 2.4}[mode]
	game._spell = self
	going = true
	step()


func _process(delta: float) -> void:
	if not going:
		return
	t += delta
	step()


func step() -> void:
	call("play_" + mode)
	if t >= ends:
		going = false
		game._spell = null
		for c in pieces:
			c.queue_free()
		pieces.clear()
		for m in shells:
			m.queue_free()
		shells.clear()


# ------------------------------------------------------------------ pedacos

## Corta a carta nestas celulas: cada uma e a intersecao dos seus meios planos (normal e distancia ao centro).
func split(cells: Array, tear: float, crease: float) -> void:
	for planes: Array in cells:
		var c := Card.new().setup(prey.rank, 0, prey.side)
		game.add_child(c)
		c._face = prey._face
		c.conceal(not prey.revealed)
		c.front = 6.0
		var full: Array = planes.duplicate()
		while full.size() < 4:
			full.append(Vector4.ZERO)
		c.param("cuts", full)
		c.param("tear", tear)
		c.param("crease", crease)
		pieces.append(c)
	prey.visible = false
	base = prey.global_transform


func shards(points: Array) -> Array:
	seeds = points
	var out := []
	for i in points.size():
		var planes := []
		for j in points.size():
			if i == j:
				continue
			var n: Vector2 = (points[i] - points[j]).normalized()
			planes.append(Vector4(n.x, n.y, ((points[i] + points[j]) * 0.5).dot(n), 1.0))
		out.append(planes)
	return out


## Os cacos partem de "base" e seguem por conta propria. "s" = segundos desde a quebra.
func scatter(s: float, push: Array, spin: Array, fade: Array, floor_y := -9.0, grow := 1.0) -> void:
	var big := lerpf(1.0, grow, smoothstep(0.0, 0.28, s))
	for i in pieces.size():
		var c := pieces[i]
		var off := Vector3(seeds[i].x, seeds[i].y, 0.0)
		var p := base * off + (push[i] as Vector3) * s + Vector3.DOWN * 0.5 * 9.0 * s * s
		var turn := Basis(Quaternion((spin[i] as Vector3).normalized(), (spin[i] as Vector3).length() * s))
		if p.y < floor_y:
			p.y = floor_y
		c.global_transform = Transform3D((turn * base.basis).scaled(Vector3.ONE * big), p) * Transform3D(Basis.IDENTITY, -off)
		var gone := smoothstep(fade[0], fade[1], s)
		c.param("burn", gone)
		c.visible = gone < 0.98


# ------------------------------------------------------------- Cemiterio

func lay(c: Card, draw := true) -> void:
	c.visible = true
	c.param("burn", 0.0)
	c.param("glow", 0.0)
	c.param("rim", 0.3)
	c.revealed = true
	c.conceal(false)
	c.spot = Arena.GRAVE
	var xf := grave_xf()
	c.global_transform = xf
	game.grave.append(c)
	c.lie_down(xf.origin.y)
	game._held.erase(c)
	if draw:
		c.tween_param("reveal", 0.0, 1.0, 0.35)


func jolt(power: float) -> void:
	game.rig.shake(0.05 * power, 0.18)
	stay.hop(0.16 * power, 0.26, 0.0, 0.06)



# ---------------------------------------------------------- a carta vira luz

static var _grid: ArrayMesh

static func grid() -> ArrayMesh:
	if _grid == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ix in 12:
			for iy in 30:
				for d in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
					var uv := Vector2((ix + d[0]) / 12.0, (iy + d[1]) / 30.0)
					st.set_uv(uv)
					st.add_vertex(Vector3(uv.x - 0.5, (uv.y - 0.5) * 1.43, 0))
		_grid = st.commit()
		_grid.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	return _grid


## Troca a carta por n tiras dela, no mesmo lugar.
func strips(n: int) -> void:
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = grid()
		m.top_level = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = Bolt.mat("tira", side, 0.0)
		game.add_child(m)
		shells.append(m)
		sp(i, "atlas", Kit.ATLAS)
		sp(i, "cell", k._face)
		sp(i, "paper", Kit.VOID)
		sp(i, "strip", Vector2(float(i) / n, float(i + 1) / n))
		sp(i, "front", 99.0)
	k.visible = false


func sp(i: int, what: String, v: Variant) -> void:
	(shells[i].material_override as ShaderMaterial).set_shader_parameter(what, v)


func bolt(big: float, life := 0.26) -> Bolt:
	var b := Bolt.new().setup(side, big, bolts.size() * 7.3)
	b.life = life
	game.add_child(b)
	bolts.append(b)
	return b


func at_(q: Quaternion, size: Vector3, p: Vector3) -> Transform3D:
	return Transform3D(Basis(q) * Basis.from_scale(size), p)


func bez(p: Array, u: float) -> Vector3:
	return (p[0] as Vector3).bezier_interpolate(p[1], p[2], p[3], u)


func dot_(p: Vector3, what: String) -> void:
	note(Transform3D(game.rig.goal.basis, p), what)


func goal_at() -> Vector3:
	return prey.global_position + Vector3.UP * 0.05


## Onde o K se transforma, no lado de quem lanca.
func pad() -> Vector3:
	return Vector3(1.05, 1.25, 2.7) if side == 0 else Vector3(1.75, 1.35, -2.55)


func upright() -> Quaternion:
	return game.rig.goal.basis.get_rotation_quaternion()


func far() -> float:
	return 1.0 if side == 0 else 1.15


## Faiscas em ponto, soltas: a cara de magia das referencias.
func motes(p: Vector3, r: float, n: int, speed: float) -> void:
	game.fx.sparks(n, Kit.hot(side, 0.55), {"from": p, "radius": r, "aim": game.rig.goal.basis.y, "spread": 1.0, "speed": speed, "gravity": 0.6, "life": 0.6,
			"size": Vector2(0.032, 0.034), "front": 6.2})


func small_hit(p: Vector3, i: int) -> void:
	game.fx.burst(p, 0.55, Kit.hot(side, 0.7), 0.18, false, 9.0, 6.0)
	motes(p, 0.05, 24, 2.2)
	game.fx.sfx("combat-tie", 1.4 + 0.1 * i, -9.0)
	prey.tween_param("flash", 0.9, 0.0, 0.14)
	stay.hop(0.07, 0.16, 0.0, 0.03)


func big_hit() -> void:
	split(shards([Vector2(-0.24, 0.46), Vector2(0.27, 0.36), Vector2(0.02, 0.05), Vector2(-0.31, -0.22), Vector2(0.22, -0.47)]), 1.0, 1.0)
	for c in pieces:
		c.tween_param("glow", 0.9, 0.0, 0.3)
	game.fx.sfx("card-shatter", 0.95, -3.0)
	game.fx.sfx("combat-tie", 0.8, -5.0)
	jolt(1.1)
	game.fx.burst(goal_at() + Vector3.UP * 0.1, 1.15, Kit.hot(side, 0.65), 0.26, false, 11.0, 6.0)
	motes(goal_at(), 0.12, 70, 3.6)
	game.fx.ring(goal_at(), 1.15, Kit.hot(side, 0.5), 0.34, true, 0.10, 0.92, {"front": 3.0})


func fly_apart(s: float) -> void:
	scatter(s, [Vector3(-2.0, 3.9, 0.9), Vector3(-1.6, 4.4, -0.9), Vector3(0.2, 5.1, 1.0), Vector3(2.1, 4.0, 0.9), Vector3(1.7, 4.3, -0.8)],
		[Vector3(4, 2, -3), Vector3(-5, 1, -2), Vector3(3, -4, 2), Vector3(5, 2, 4), Vector3(-4, 3, 3)], [0.42, 0.84], 0.10, 1.75 if own == 1 else 1.35)


func last(at: float) -> void:
	if once("grave", at + 0.34):
		lay(prey)
	if once("k_grave", at + 0.62):
		lay(k)


## A carta vai para o lugar dela, acende e as n tiras se recolhem em pontos de luz.
func become_light(n: int, start: float, spots: Array) -> void:
	if once("strips", 0.0):
		strips(n)
		game.fx.sfx("card-flip", 0.8, -5.0)
	var u := smoothstep(0.0, 0.34, t)
	var q := from.basis.get_rotation_quaternion().slerp(upright(), u)
	var big := lerpf(from.basis.get_scale().x, 1.15 * far(), u)
	var o := from.origin.lerp(pad(), u)
	for i in n:
		var g := part(start + 0.05 * i, start + 0.30 + 0.05 * i)
		var home: Vector3 = o + Basis(q) * Vector3(((i + 0.5) / n - 0.5) * big, 0, 0)
		var xf := at_(q, Vector3(big / n, big, big), home.lerp(spots[i], smoothstep(0.0, 1.0, g)))
		shells[i].global_transform = xf
		shells[i].visible = g < 1.0
		sp(i, "glow", smoothstep(start - 0.14, start + 0.12, t))
		sp(i, "gather", g)
		if g < 1.0:
			note(xf, "k_tira%d" % i)


# ------------------------------------------------------------ a: um cometa

func play_a() -> void:
	const LIGHT := 0.30
	const GO := 0.72
	const HIT := 1.20
	var p := pad()
	var g := goal_at()
	var w := Arena.toward(side)
	var path := [p, p + Vector3(1.5, 1.6, 0.2 * w), g + Vector3(-1.3, 2.6, 0.3 * w), g]
	become_light(1, LIGHT, [p])
	if once("born", LIGHT + 0.04):
		bolt(0.40 * far(), 0.30)
		for j in 2:
			bolt(0.11 * far(), 0.22)
		motes(p, 0.5, 30, 0.8)
	if t >= LIGHT + 0.04 and t < HIT:
		var grow := smoothstep(LIGHT + 0.04, LIGHT + 0.24, t)
		var charge := smoothstep(GO - 0.16, GO, t)
		var u := pow(part(GO, HIT), 1.5)
		var c: Vector3 = bez(path, u) - (path[1] - p).normalized() * 0.22 * charge * (1.0 - smoothstep(0.0, 0.25, u))
		bolts[0].go(c, grow * (1.0 + 0.22 * charge * (1.0 - u)))
		dot_(c, "cometa")
		# Dois fios de luz giram em volta dele.
		var x: Vector3 = game.rig.goal.basis.x
		var y: Vector3 = game.rig.goal.basis.y
		for j in 2:
			var a: float = t * 13.0 + PI * j
			bolts[1 + j].go(c + (x * cos(a) + y * sin(a)) * lerpf(0.62, 0.40, u) * grow * far(), grow)
	if once("go", GO):
		game.fx.sfx("phase-change", 1.7, -8.0)
		motes(p, 0.1, 24, 1.8)
	if once("hit", HIT):
		for b in bolts:
			b.finish()
		big_hit()
	if t >= HIT:
		fly_apart(t - HIT)
	last(HIT)


# --------------------------------------------------------- b: tres dardos

func play_b() -> void:
	const LIGHT := 0.30
	const GO := [0.76, 0.92, 1.08]
	const FLY := 0.42
	var g := goal_at()
	var w := Arena.toward(side)
	var right: Vector3 = game.rig.goal.basis.x
	var up: Vector3 = game.rig.goal.basis.y
	var spots := []
	for i in 3:
		spots.append(pad() + right * (i - 1) * 0.62 * far() + up * (0.34 if i == 1 else 0.0))
	become_light(3, LIGHT, spots)
	var order := [0, 2, 1]
	var bows := [Vector3(-2.6, 0.7, 0), Vector3(2.0, 0.9, 0), Vector3(0.5, 3.2, 0)]
	var marks := [Vector3(-0.42, 0, 0), Vector3(0.42, 0, 0), Vector3.ZERO]
	for i in 3:
		if once("born%d" % i, LIGHT + 0.08 + 0.05 * i):
			bolt(0.24 * far(), 0.24)
	for i in 3:                       # i = ordem de saida
		var n: int = order[i]
		var hit: float = GO[i] + FLY
		if n >= bolts.size() or t >= hit + 0.05:
			continue
		var born := LIGHT + 0.08 + 0.05 * n
		var home: Vector3 = spots[n]
		var end: Vector3 = g + marks[i]
		var path := [home, home + Vector3(bows[i].x * 0.7, bows[i].y, -0.3 * w), end + Vector3(bows[i].x * 0.7, 1.4 + bows[i].y * 0.4, 0.8 * w), end]
		var hover: Vector3 = up * sin((t - born) * 9.0 + n * 2.0) * 0.05 * (1.0 - smoothstep(GO[i] - 0.12, GO[i], t))
		if t < hit:
			var charge := smoothstep(GO[i] - 0.14, GO[i], t)
			var u := pow(part(GO[i], hit), 1.4)
			var c: Vector3 = bez(path, u) + hover - (path[1] - home).normalized() * 0.16 * charge * (1.0 - smoothstep(0.0, 0.25, u))
			bolts[n].go(c, smoothstep(born, born + 0.14, t) * (1.0 + 0.25 * charge * (1.0 - u)))
			dot_(c, "dardo%d" % n)
		if once("go%d" % i, GO[i]):
			game.fx.sfx("phase-change", 1.8 + 0.15 * i, -10.0)
			motes(home, 0.05, 12, 1.4)
		if once("hit%d" % i, hit):
			bolts[n].finish()
			if i < 2:
				small_hit(end, i)
			else:
				big_hit()
	if t >= GO[2] + FLY:
		fly_apart(t - GO[2] - FLY)
	last(GO[2] + FLY)
```

### 2. `scripts/ui/bolt.gd`

```gdscript
class_name Bolt
extends Node3D
## Missil magico: um nucleo de luz e a cauda que ele deixa pelo caminho que fez.

var size := 0.3
var life := 0.26
var side := 0
var _head := MeshInstance3D.new()
var _tail := MeshInstance3D.new()
var _pts: Array[Vector3] = []
var _ages: Array[float] = []
var _open := true


static func mat(name_: String, who: int, seed_: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name_)
	m.set_shader_parameter("ink", Kit.ACCENT[who])
	m.set_shader_parameter("seed", seed_)
	return m


func setup(who: int, big: float, seed_: float) -> Bolt:
	side = who
	size = big
	top_level = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	_head.mesh = q
	_head.material_override = mat("orbe", who, seed_)
	_tail.mesh = ImmediateMesh.new()
	_tail.material_override = mat("cauda", who, seed_)
	for m in [_tail, _head]:
		m.top_level = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	_head.visible = false
	return self


func go(p: Vector3, scale_ := 1.0) -> void:
	_head.visible = scale_ > 0.01
	var eye := get_viewport().get_camera_3d().global_basis.orthonormalized()
	_head.global_transform = Transform3D(eye.scaled(Vector3.ONE * maxf(size * scale_, 0.001)), p)
	_pts.append(p)
	_ages.append(0.0)


func finish() -> void:
	_open = false
	_head.visible = false


func _process(delta: float) -> void:
	for i in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > life:
		_ages.remove_at(0)
		_pts.remove_at(0)
	_draw_tail()
	if _pts.size() < 2 and not _open:
		queue_free()


func _draw_tail() -> void:
	var m: ImmediateMesh = _tail.mesh
	m.clear_surfaces()
	var n := _pts.size()
	if n < 3:
		return
	var total := 0.0
	for i in range(1, n):
		total += _pts[i].distance_to(_pts[i - 1])
	if total < size * 0.8:
		return
	var eye := get_viewport().get_camera_3d().global_position
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var run := 0.0
	for i in range(n - 1, -1, -1):
		if i < n - 1:
			run += _pts[i].distance_to(_pts[i + 1])
		var d := _pts[mini(i + 1, n - 1)] - _pts[maxi(i - 1, 0)]
		var w := d.cross(eye - _pts[i]).normalized() * size * 1.05
		for s in [-1.0, 1.0]:
			m.surface_set_color(Color(clampf(run / 24.0, 0.0, 1.0), 0, 0))
			m.surface_set_uv(Vector2(maxf(_ages[i] / life, run / maxf(total, 0.01)), s))
			m.surface_add_vertex(_pts[i] + w * s)
	m.surface_end()
```

### 3. `shaders/tira.gdshader`: a carta que vira luz

```glsl
shader_type spatial;
// Uma tira da carta que se acende e se recolhe num ponto de luz. gather: 0 = tira, 1 = ponto.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
const vec2 GRID = vec2(9.0, 7.0);
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell = vec2(0.0);
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform vec2 strip = vec2(0.0, 1.0);
uniform float gather = 0.0;
uniform float glow = 0.0;
uniform float front = 6.0;
varying vec2 face;
void vertex() {
	face = vec2(mix(strip.x, strip.y, UV.x), 1.0 - UV.y);
	// As pontas chegam primeiro ao centro e torcem no caminho.
	float far = length(VERTEX.xy);
	float g = smoothstep(0.0, 1.0, clamp(gather * 1.6 - (0.75 - far) * 0.6, 0.0, 1.0));
	float a = g * 3.6;
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * (1.0 - g);
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	float b = boil(TIME);
	vec2 uv = face + (vec2(vnoise(face * 9.0 + b * 3.1), vnoise(face * 9.0 + 40.0 + b * 2.3)) - 0.5) * 0.016;
	float mark = smoothstep(0.30, 0.62, texture(atlas, (cell + clamp(uv, vec2(0.004), vec2(0.996))) / GRID).r);
	float fast = floor(mod(TIME, 60.0) * 14.0);
	// A luz entra em riscos pela borda, e o papel se rasga em giz de fora para dentro.
	vec2 m = min(face, 1.0 - face) * vec2(1.0, 1.43);
	float deep = min(m.x, m.y) * 2.0;
	float grain = vnoise(face * vec2(16.0, 22.0) + fast) * 0.6 + vnoise(face * vec2(5.0, 7.0) + fast * 0.7) * 0.4;
	if (grain + deep * 0.5 < gather * 1.7 - 0.10) {
		discard;
	}
	float lines = step(0.52, vnoise(vec2((face.x + face.y) * 34.0, (face.x - face.y) * 7.0 + fast)));
	float lit = lines * step(deep + grain * 0.35, glow * 1.5);
	vec3 white = mix(ink.rgb, vec3(1.0), 0.7);
	vec3 col = mix(paper.rgb, mix(ink.rgb, white, glow), mark);
	ALBEDO = mix(col, white, max(lit, step(0.55, gather + grain * 0.3)));
}
```

### 4. `shaders/orbe.gdshader`: o núcleo

```glsl
shader_type spatial;
// Nucleo do missil magico: miolo branco, coroa na cor de quem lanca e pontas de luz tremidas.
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform float front = 6.0;
uniform float seed = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float fast = floor(mod(TIME, 60.0) * 14.0);
	float r = length(p);
	vec2 d = p / max(r, 0.001);
	float ragged = vnoise(d * 2.6 + fast * 1.7 + seed) * 0.5 + vnoise(d * 6.0 + fast * 2.3 + seed) * 0.5;
	float edge = 0.44 + 0.52 * pow(ragged, 2.2);
	if (r > edge) {
		discard;
	}
	float core = step(r, 0.36 + 0.10 * ragged);
	ALBEDO = mix(mix(ink.rgb, vec3(1.0), 0.18), vec3(1.0), core);
}
```

### 5. `shaders/cauda.gdshader`: a cauda

```glsl
shader_type spatial;
// Cauda do missil magico: UV.x = 0 no nucleo e 1 na ponta, UV.y = -1 a 1. Labaredas que correm para tras e se soltam em fios.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/chalk.gdshaderinc"
uniform vec4 ink : source_color = vec4(1.0);
uniform float front = 6.0;
uniform float seed = 0.0;
void vertex() {
	POSITION = in_front(PROJECTION_MATRIX, MODELVIEW_MATRIX * vec4(VERTEX, 1.0), front);
}
void fragment() {
	float x = UV.x;
	float fast = floor(mod(TIME, 60.0) * 18.0) / 18.0;
	float run = COLOR.r * 24.0 + fast * 9.0;       // distancia ate o nucleo: o desenho corre para a ponta
	float wave = (vnoise(vec2(run * 0.55, seed)) - 0.5) * 0.75 * smoothstep(0.05, 0.6, x);
	float y = UV.y - wave;
	float ragged = vnoise(vec2(run * 1.5, sign(y) * 3.0 + seed + 11.0));
	float wide = mix(0.72, 0.08, pow(x, 0.85)) * (0.60 + 0.80 * ragged);
	float d = abs(y);
	// fios que se separam do corpo
	float thread = 0.0;
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? 1.0 : -1.0;
		float c = s * (0.20 + 0.55 * x) + (vnoise(vec2(run * 0.8, seed + 30.0 * float(i + 1))) - 0.5) * 0.5;
		thread = max(thread, step(abs(y - c), 0.075 * (1.0 - x)) * step(0.12, x));
	}
	float body = step(d, wide);
	float gap = step(0.66, vnoise(vec2(run * 0.7, y * 7.0 + seed))) * smoothstep(0.18, 0.45, x);
	body *= 1.0 - gap;
	if (max(body, thread) < 0.5) {
		discard;
	}
	float core = step(d, wide * mix(0.62, 0.10, smoothstep(0.0, 0.55, x))) * step(x, 0.62);
	vec3 col = mix(ink.rgb, vec3(1.0), 0.12);
	col = mix(col, ink.rgb * 0.62, step(0.52, x + (ragged - 0.5) * 0.5) * (1.0 - thread));
	ALBEDO = mix(col, vec3(1.0), core);
}
```

### 6. Cacos em `shaders/card.gdshader`

Troque `uniform float base = -1.0;` por:

```glsl
uniform vec4 cuts[4];
uniform float tear = 1.0;
uniform float crease = 1.0;
uniform vec2 crack_from = vec2(0.0);
uniform float crack = 9.0;
uniform float base = -1.0;
```

E troque `ALBEDO = mix(col, col * 0.30, dim);` por:

```glsl
	if (distance(place, crack_from) + torn * 4.0 < crack) {
		for (int i = 0; i < 4; i++) {
			if (cuts[i].w > 0.0) {
				float d = dot(place, cuts[i].xy) - cuts[i].z + torn * tear;
				whole *= step(0.0, d);
				col = mix(col, mix(ink.rgb, vec3(1.0), 0.6), step(d, 0.024 * crease * cuts[i].w));
			}
		}
	}
	ALBEDO = mix(col, col * 0.30, dim);
```

### 7. Uso

Depois do anúncio, com a carta da magia onde ele a deixou:

```gdscript
var missile := LightMissile.new()
missile.game = self              # a tela da partida (main.gd)
missile.mode = "a"               # "a" = Cometa, "b" = Três dardos
add_child(missile)
missile.begin(lado, magia, reforco, principal, slot)   # lado: 0 = você, 1 = oponente
while missile.going:
	await get_tree().process_frame
```

## Conferência

1. Os dois sentidos funcionam: azul quando você lança, vermelho quando o oponente lança.
2. Não há instante vazio entre a carta sumir e o núcleo aparecer.
3. A cauda não se embola na chegada, e os fios do Cometa giram em círculo.
4. O Motion Lens avisa sobre o ritmo, porque o míssil paira e dispara de repente. É proposital.
5. Compare com `cometa.jpg` e `tres-dardos.jpg`. Quem aprova o visual é o criador.
