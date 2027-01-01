extends Node3D
## Teste de estilo: uma rodada basica em massinha, sem magias e sem personagens. Roteiro fixo, regras do GDD.
## Gravar: --fixed-fps 12 (cada quadro e uma pose). "foto=SEG" depois de -- salva uma imagem e sai.

const AZUL := Color(.13, .29, .55)
const VERM := Color(.62, .15, .11)
const CREME := Color(.80, .66, .44)
const OCRE := Color(.50, .27, .11)
const PAREDE := Color(.36, .20, .12)
const MUSGO := Color(.24, .27, .13)
const NAIPES := {"c": 0, "o": 1, "p": 2, "e": 3}
const CARTA := Vector3(.5, .715, .045)
const COVA := Vector3(3.12, 0.0, 0.0)
const BARRO := Vector3(-3.12, 0.0, 0.0)

var tex := {}
var malhas := {}
var cam := Camera3D.new()
var luz := DirectionalLight3D.new()
var luz2 := DirectionalLight3D.new()
var filtro := ShaderMaterial.new()
var pose := 0.0
var mexe: Array[Peca] = []       ## quem esta na mao do animador: a superficie dela muda a cada pose
var mao := [[], []]
var campo := [[null, null, null], [null, null, null]]
var reforco := [[null, null, null], [null, null, null]]
var fichas := [[null, null, null], [null, null, null]]
var coracoes := [[], []]
var pontos := [[], []]
var bolas: Array[Peca] = []
var resta := 40
var monte: Peca
var conta_monte: Peca
var conta_cova: Peca
var botao: Peca
var placa_turno: Peca
var args := {}
var _fotos := 0


## Uma peca de massa.
class Peca extends MeshInstance3D:
	var mat := ShaderMaterial.new()
	var valor := 0
	var lado := 0
	var estica := Vector3.ONE:
		set(v):
			estica = v
			scale = v * tam
	var tam := 1.0:
		set(v):
			tam = v
			scale = estica * v
	func p(nome: String, v: Variant) -> void:
		mat.set_shader_parameter(nome, v)
	func bola(v: float) -> void:
		p("bola", v)


func _ready() -> void:
	seed(3)
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for n in ["massa_n", "massa_x", "cartas_c", "cartas_n", "numeros_c", "numeros_n", "placas_c", "placas_n", "coracao_c", "coracao_n"]:
		var im := Image.load_from_file("res://tex/%s.png" % n)
		im.generate_mipmaps()
		tex[n] = ImageTexture.create_from_image(im)
	_estudio()
	_cenario()
	_partida()


func _process(_d: float) -> void:
	# A tela inteira anda a 12 poses por segundo.
	var agora := floorf(Engine.get_process_frames() if args.has("grava") or args.has("foto") else Time.get_ticks_msec() * .012)
	if agora != pose:
		pose = agora
		filtro.set_shader_parameter("pose", fmod(pose, 97.0))
		luz.light_energy = 2.5 * (1.0 + randf_range(-.014, .014))
		for m in mexe:
			if is_instance_valid(m):
				m.p("pose", fmod(pose, 23.0))
	if args.has("foto"):   # foto=4,9.5: uma imagem de cada instante, desenhando so perto dele (precisa de --fixed-fps)
		var tempos: PackedStringArray = args["foto"].split(",")
		var n := Engine.get_process_frames()
		var alvo := int(float(tempos[_fotos]) * 12.0)
		RenderingServer.render_loop_enabled = n >= alvo - 3
		if n >= alvo:
			get_viewport().get_texture().get_image().save_png("user://foto%d.png" % _fotos)
			_fotos += 1
			if _fotos == tempos.size():
				get_tree().quit()


# ------------------------------------------------------------ massa

## Caixa de quinas redondas com malha fina, para o relevo e a bolinha.
func caixa(m: Vector3, r: float, passo: float) -> ArrayMesh:
	var chave := "%s %s %s" % [m, r, passo]
	if malhas.has(chave):
		return malhas[chave]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	for eixo in 3:
		for s in [-1.0, 1.0]:
			var u := (eixo + 1) % 3
			var w := (eixo + 2) % 3
			var nu := clampi(ceili(m[u] * 2.0 / passo), 6, 90)
			var nw := clampi(ceili(m[w] * 2.0 / passo), 6, 90)
			var base := v.size()
			for i in nu + 1:
				for j in nw + 1:
					var q := Vector3.ZERO
					q[eixo] = m[eixo] * s
					q[u] = _passo(float(i) / nu, m[u], r)
					q[w] = _passo(float(j) / nw, m[w], r)
					var dentro := q.clamp(-m + Vector3.ONE * r, m - Vector3.ONE * r)
					var d := (q - dentro).normalized()
					v.append(dentro + d * r)
					n.append(d)
			for i in nu:
				for j in nw:
					var a := base + i * (nw + 1) + j
					var b := a + nw + 1
					ix.append_array([a, b + 1, b, a, a + 1, b + 1] if s > 0.0 else [a, b, b + 1, a, b + 1, a + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malhas[chave] = mesh
	return mesh


## Mais pontos perto da quina, onde a curva esta.
func _passo(f: float, m: float, r: float) -> float:
	var x := f * 2.0 - 1.0
	return lerpf(x, sin(x * PI * .5), clampf(r / m, .15, .6)) * m


func peca(m: Vector3, r: float, passo: float, cor: Color, pai: Node3D = self) -> Peca:
	var q := Peca.new()
	q.mesh = caixa(m, r, passo)
	q.mat.shader = preload("res://massa.gdshader")
	q.material_override = q.mat
	q.p("massa_n", tex.massa_n)
	q.p("massa_x", tex.massa_x)
	q.p("cor", cor)
	q.p("meia", m)
	q.p("semente", randf() * 50.0)
	q.extra_cull_margin = 1.0
	pai.add_child(q)
	return q


func rosto(q: Peca, folha: String, i: int, col: int, lin: int, verso := -1) -> void:
	q.p("face_c", tex[folha + "_c"])
	q.p("face_n", tex[folha + "_n"])
	q.p("verso_c", tex[folha + "_c"])
	q.p("casa", Vector4(float(i % col) / col, float(i / col) / lin, 1.0 / col, 1.0 / lin))
	if verso >= 0:
		q.p("casa_v", Vector4(float(verso % col) / col, float(verso / col) / lin, 1.0 / col, 1.0 / lin))


func carta(nome: String, lado: int) -> Peca:
	var q := peca(CARTA, .044, .030, [AZUL, VERM][lado])
	q.valor = int(nome.substr(1))
	q.lado = lado
	rosto(q, "cartas", NAIPES[nome[0]] * 10 + q.valor - 1, 7, 6, 40 + lado)
	q.p("cor2", CREME)
	q.p("raio", .25)
	q.p("relevo", .030)
	q.p("escala", .27)
	q.p("caroco", .035)
	return q


func ficha(v: int, cor: Color, t := .27) -> Peca:
	var q := peca(Vector3(t, t, .055), .054, .03, cor)
	rosto(q, "numeros", v, 7, 6)
	q.p("escala", .5)
	return q


func troca_numero(q: Peca, v: int) -> void:
	rosto(q, "numeros", v, 7, 6)
	_toca(q, .25)
	q.estica = Vector3(1.18, .84, 1.0)
	create_tween().tween_property(q, "estica", Vector3.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func placa(i: int, t: Vector2, cor: Color) -> Peca:
	var q := peca(Vector3(t.x, t.y, .07), .068, .035, cor)
	rosto(q, "placas", i, 2, 4)
	q.p("escala", .25)
	q.p("relevo", .05)
	return q


func olha_camera(q: Node3D, quanto := 1.0) -> void:
	q.rotation.x = -atan2(cam.position.y - q.position.y, cam.position.z - q.position.z) * quanto


# ---------------------------------------------------------- cenario

func _estudio() -> void:
	cam.position = Vector3(0, 13.0, 7.9)
	cam.fov = 50
	add_child(cam)
	cam.look_at(Vector3(0, 0, .45))
	luz.rotation_degrees = Vector3(-46, -50, 0)
	luz.light_color = Color(1.0, .93, .80)
	luz.light_energy = 2.5
	luz.shadow_enabled = true
	luz.shadow_blur = 1.6
	luz.shadow_bias = .03
	luz.shadow_normal_bias = 1.2
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	luz.directional_shadow_max_distance = 26
	add_child(luz)
	luz2.rotation_degrees = Vector3(-35, 120, 0)
	luz2.light_color = Color(.62, .74, 1.0)
	luz2.light_energy = .42
	add_child(luz2)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(.05, .035, .04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.75, .62, .58)
	e.ambient_light_energy = .36
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var cl := CanvasLayer.new()
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	filtro.shader = preload("res://imagem.gdshader")
	filtro.set_shader_parameter("forca", float(args.get("velho", "1")))
	cr.material = filtro
	cl.add_child(cr)
	add_child(cl)


func _cenario() -> void:
	var chao := peca(Vector3(9, .3, 9), .25, .25, OCRE)
	chao.position = Vector3(0, -.95, 0)
	chao.p("caroco", .16)
	chao.p("escala", .16)
	var fundo := peca(Vector3(9, 5, .5), .45, .25, PAREDE)
	fundo.position = Vector3(0, 2.2, -8.2)
	fundo.p("caroco", .22)
	fundo.p("escala", .08)
	for m in [[-4.3, 2.2, 2.0, MUSGO], [4.5, 2.4, 2.4, MUSGO.darkened(.15)]]:   # dois morros, e so
		var morro := peca(Vector3(m[1], m[2], 1.0), .99, .2, m[3])
		morro.position = Vector3(m[0], -1.4, -6.9)
		morro.p("bola", .75)
		morro.p("fosco", .8)
		morro.p("raio", m[1])
		morro.p("caroco", .14)
		morro.p("escala", .13)
	var mesa := peca(Vector3(2.42, .32, 2.75), .16, .055, AZUL)
	mesa.position.y = -.33
	mesa.p("cor2", VERM)
	mesa.p("divide", 1.0)
	mesa.p("cova", 1.0)
	mesa.p("caroco", .035)
	mesa.p("escala", .17)
	# barro de onde saem as cartas
	monte = peca(Vector3(.62, .46, .64), .41, .05, CREME)
	monte.p("caroco", .05)
	monte.p("escala", .26)
	conta_monte = ficha(resta, CREME)
	# tigela do Cemiterio
	var prato := peca(Vector3(.66, .10, .66), .098, .05, Color(.33, .30, .33))
	prato.position = COVA + Vector3(0, -.50, 0)
	prato.p("escala", .5)
	var aro := peca(Vector3.ONE, 1, 1, Color(.33, .30, .33))
	var tor := TorusMesh.new()
	tor.inner_radius = .52
	tor.outer_radius = .76
	tor.rings = 48
	tor.ring_segments = 14
	aro.mesh = tor
	aro.p("caroco", .05)
	aro.p("escala", .5)
	aro.position = COVA + Vector3(0, -.36, 0)
	conta_cova = ficha(0, CREME)
	for par in [[monte, BARRO + Vector3(0, -.28, 0)], [conta_monte, BARRO + Vector3(0, -.28, .80)], [conta_cova, COVA + Vector3(0, -.28, .98)]]:
		par[0].position = par[1]
	olha_camera(conta_monte, .8)
	olha_camera(conta_cova, .8)
	# calhas que seguram as maos
	for l in 2:
		var calha := peca(Vector3(2.75 if l == 0 else 2.0, .22, .26), .2, .06, [AZUL, VERM][l].darkened(.25))
		calha.position = [Vector3(0, -.52, 5.94), Vector3(0, -.42, -3.85)][l]
		calha.p("caroco", .06)
		calha.p("escala", .22)
	_placar(0, Vector3(-1.10, -.30, 3.62))
	_placar(1, Vector3(-.95, 1.35, -6.6))
	botao = placa(3, Vector2(.98, .33), Color(.20, .42, .16))
	botao.position = Vector3(1.90, -.30, 3.62)
	olha_camera(botao, .9)
	placa_turno = placa(6, Vector2(.95, .31), OCRE.lightened(.1))
	placa_turno.position = Vector3(2.35, 1.35, -6.6)
	olha_camera(placa_turno, .8)


func _placar(l: int, onde: Vector3) -> void:
	var g := Node3D.new()
	add_child(g)
	g.position = onde
	olha_camera(g, .9 if l == 0 else .8)
	var tab := peca(Vector3(1.85, .40, .07), .068, .05, [AZUL, VERM][l], g)
	tab.p("escala", .22)
	var nome := placa(4 + l, Vector2(.80, .27), [AZUL, VERM][l].darkened(.35))
	nome.reparent(g, false)
	nome.position = Vector3(-.95, 0, .08)
	for i in 3:
		var c := peca(Vector3(.21, .21, .06), .05, .02, [AZUL, VERM][l], g)
		rosto(c, "coracao", 0, 1, 1)
		c.p("relevo", .11)
		c.p("caroco", .0)
		c.p("escala", .6)
		c.position = Vector3(.12 + i * .43, .0, -.005)
		coracoes[l].append(c)
	for i in 2:
		var f := peca(Vector3(.10, .10, .03), .028, .03, [AZUL, VERM][l].darkened(.6), g)
		f.position = Vector3(1.50, .15 - i * .30, .07)
		pontos[l].append(f)


# -------------------------------------------------------- movimento

func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Quem e tocado muda de superficie enquanto durar.
func _toca(q: Peca, s: float) -> void:
	mexe.append(q)
	await espera(s)
	mexe.erase(q)


## Leva a peca por um arco, esticando no caminho e achatando na chegada.
func vai(q: Peca, onde: Vector3, giro: Quaternion, s: float, alto := .6, tam := 1.0, pancada := .22) -> void:
	_toca(q, s + .25)
	var a := q.position
	var g := q.quaternion
	var t := q.tam
	var tw := create_tween()
	tw.tween_method(func(f: float):
		q.position = a.lerp(onde, f) + Vector3.UP * alto * 4.0 * f * (1.0 - f)
		q.quaternion = g.slerp(giro, smoothstep(0.0, .9, f))
		q.tam = lerpf(t, tam, f)
		var e := sin(f * PI) * .16
		q.estica = Vector3(1.0 - e * .6, 1.0 + e, 1.0), 0.0, 1.0, s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	q.estica = Vector3(1.0 + pancada, 1.0 + pancada, .5)
	tw = create_tween()
	tw.tween_property(q, "estica", Vector3(1.0 - pancada * .3, 1.0 - pancada * .3, 1.25), .09)
	tw.tween_property(q, "estica", Vector3.ONE, .17)
	await tw.finished


func deitada(lado: int, aberta: bool, torta := 0.0) -> Quaternion:
	var q := Quaternion(Vector3.RIGHT, -PI / 2)
	if not aberta:
		q = Quaternion(Vector3.FORWARD, PI) * Quaternion(Vector3.RIGHT, -PI / 2)
	return Quaternion(Vector3.UP, (PI if lado == 1 else 0.0) + torta) * q


func lugar_mao(l: int, i: int, n: int) -> Transform3D:
	var c := i - (n - 1) / 2.0
	var ang := c * (-.030 if l == 0 else .05)
	if l == 0:
		var b := Basis(Vector3.RIGHT, -.80) * Basis(Vector3.UP, .16) * Basis(Vector3.BACK, ang)
		return Transform3D(b, Vector3(c * minf(.78, 5.0 / n), .22 - absf(c) * .025, 5.62 + i * .012))
	var b2 := Basis(Vector3.RIGHT, -.35) * Basis(Vector3.UP, PI + .16) * Basis(Vector3.BACK, ang)
	return Transform3D(b2, Vector3(-c * minf(.46, 3.4 / n), .25 - absf(c) * .03, -3.80 - i * .012))


const TAM_MAO := [1.24, .92]


func arruma(l: int, s := .25) -> void:
	for i in mao[l].size():
		var q: Peca = mao[l][i]
		var tr := lugar_mao(l, i, mao[l].size())
		if q.position.distance_to(tr.origin) > .02:
			_toca(q, s)
			var tw := create_tween().set_parallel()
			tw.tween_property(q, "position", tr.origin, s)
			tw.tween_property(q, "quaternion", tr.basis.get_rotation_quaternion(), s)


## Uma bolinha sai do barro, pula ate a mao e se abre em carta.
func compra(nome: String, l: int, i: int, total: int) -> void:
	var q := carta(nome, l)
	mao[l].insert(mini(i, mao[l].size()), q)
	q.bola(1.0)
	q.position = monte.position + Vector3(0, .25, 0)
	q.tam = .3
	resta -= 1
	troca_numero(conta_monte, resta)
	monte.estica = Vector3(.90, 1.16, .90)
	var tw := create_tween()
	tw.tween_property(monte, "estica", Vector3.ONE * (.70 + .30 * resta / 40.0), .25)
	_toca(monte, .3)
	var tr := lugar_mao(l, i, total)
	await vai(q, tr.origin, tr.basis.get_rotation_quaternion(), .42, 1.1, TAM_MAO[l], .30)
	_toca(q, .4)
	tw = create_tween()
	tw.tween_method(q.bola, 1.0, 0.0, .30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(q, "estica", Vector3.ONE, .3).from(Vector3(.7, .7, 1.6))
	await tw.finished


## A carta se enrola numa bolinha e rola para a tigela.
func enterra(q: Peca) -> void:
	_toca(q, .9)
	var tw := create_tween()
	tw.tween_method(q.bola, 0.0, 1.0, .33).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(q, "estica", Vector3.ONE, .33)
	tw.parallel().tween_method(func(v: float): q.p("amassa", v), .0, 0.0, .1)
	tw.parallel().tween_property(q, "position:y", maxf(q.position.y, 0.0) + .35, .33)
	await tw.finished
	var n := bolas.size()
	bolas.append(q)
	var camada := n / 6
	var a := n * 2.4 + camada
	var onde := COVA + Vector3(cos(a) * (.34 - camada * .10), -.27 + camada * .27, sin(a) * (.34 - camada * .10))
	if n % 6 == 5:
		onde = COVA + Vector3(0, -.12 + camada * .27, 0)
	await vai(q, onde, Quaternion(Vector3(1, .4, .2).normalized(), 4.0), .40, .8, .82, .18)
	troca_numero(conta_cova, bolas.size())


func anuncia(i: int) -> void:
	var q := placa(i, Vector2(1.75, .52), CREME.darkened(.25) if false else Color(.20, .15, .17))
	q.position = Vector3(0, 6.0, .55)
	q.rotation.x = -.84
	q.tam = 1.25
	_toca(q, 1.0)
	var tw := create_tween()
	tw.tween_property(q, "position:y", 1.05, .25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(q, "estica", Vector3(1.20, .62, 1.1), .01)
	tw.tween_property(q, "estica", Vector3(.93, 1.15, 1.0), .12)
	tw.tween_property(q, "estica", Vector3.ONE, .14)
	tw.tween_interval(.75)
	tw.tween_property(q, "estica", Vector3(1.15, .7, 1.0), .12)
	tw.tween_property(q, "position:y", 7.5, .25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(q, "estica", Vector3(.8, 1.4, 1.0), .1)
	await tw.finished
	q.queue_free()


func aperta() -> void:
	_toca(botao, .4)
	var tw := create_tween()
	tw.tween_property(botao, "estica", Vector3(1.10, .92, .35), .09)
	tw.tween_interval(.10)
	tw.tween_property(botao, "estica", Vector3(.95, 1.06, 1.2), .09)
	tw.tween_property(botao, "estica", Vector3.ONE, .12)
	await tw.finished


func posto(l: int, s: int) -> Vector3:
	return Vector3((s - 1) * 1.42, .03, .94 if l == 0 else -.94)


func da_mao(l: int, v: int) -> Peca:
	for q: Peca in mao[l]:
		if q.valor == v:
			mao[l].erase(q)
			return q
	return null


func joga(l: int, v: int, s: int) -> void:
	var q := da_mao(l, v)
	campo[l][s] = q
	arruma(l)
	await vai(q, posto(l, s), deitada(l, false, randf_range(-.04, .04)), .42, 1.0, 1.0, .26)
	if l == 0:
		poe_ficha(l, s, v)


func reforca(l: int, v: int, s: int) -> void:
	var q := da_mao(l, v)
	reforco[l][s] = q
	arruma(l)
	await vai(q, posto(l, s) + Vector3(0, .12, .16 if l == 0 else -.16), deitada(l, false, PI / 2), .42, 1.0, .92, .26)
	if l == 0:
		poe_ficha(l, s, campo[l][s].valor + v)


func poe_ficha(l: int, s: int, v: int) -> void:
	if fichas[l][s] == null:
		var q := ficha(v, CREME, .25)
		q.position = posto(l, s) + Vector3(0, .16, 1.10 if l == 0 else -1.22)
		q.rotation.x = -1.05
		q.tam = .1
		fichas[l][s] = q
		_toca(q, .3)
		create_tween().tween_property(q, "tam", 1.0, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		troca_numero(fichas[l][s], v)


func vira(l: int, s: int) -> void:
	for q: Peca in [campo[l][s], reforco[l][s]]:
		if q != null:
			var ref: bool = q == reforco[l][s]
			vai(q, q.position, deitada(l, true, PI / 2 if ref else 0.0), .33, .55, q.tam, .2)
	await espera(.42)
	poe_ficha(l, s, campo[l][s].valor + (reforco[l][s].valor if reforco[l][s] != null else 0))


func luta(meu: int, dele: int) -> void:
	var s := [meu, dele]
	for l in 2:                                     # os dois se erguem um pouco: foram escolhidos
		for q: Peca in [campo[l][s[l]], reforco[l][s[l]]]:
			if q != null:
				_toca(q, .25)
				create_tween().tween_property(q, "position:y", q.position.y + .28, .2)
		if l == 0:
			await espera(.45)
	await espera(.3)
	vira(0, meu)
	await vira(1, dele)
	await espera(.9)
	var total := [0, 0]
	for l in 2:
		total[l] = campo[l][s[l]].valor + (reforco[l][s[l]].valor if reforco[l][s[l]] != null else 0)
	var v := 0 if total[0] > total[1] else 1
	var p := 1 - v
	# o vencedor recua, salta e cai em cima do outro
	var g: Peca = campo[v][s[v]]
	var x: Peca = campo[p][s[p]]
	var gr: Peca = reforco[v][s[v]]
	var xr: Peca = reforco[p][s[p]]
	var sent := -1.0 if v == 0 else 1.0
	_toca(g, 1.3)
	_toca(x, 1.3)
	var casa := g.position
	var tw := create_tween()
	tw.tween_property(g, "estica", Vector3(1.10, .78, 1.3), .17)
	tw.parallel().tween_property(g, "position", casa + Vector3(0, .1, -sent * .25), .17)
	tw.tween_property(g, "position", x.position + Vector3(0, 1.9, -sent * .1), .25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(g, "estica", Vector3(.82, 1.28, 1.0), .17)
	if gr != null:
		tw.parallel().tween_property(gr, "position", x.position + Vector3(0, 2.15, 0), .25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(.09)
	tw.tween_property(g, "position", x.position + Vector3(0, .02, 0), .09)
	if gr != null:
		tw.parallel().tween_property(gr, "position", x.position + Vector3(0, .16, 0), .09)
	await tw.finished
	# esborracha: o de baixo vira panqueca, e a camera so estremece
	g.estica = Vector3(1.22, 1.16, .5)
	x.estica = Vector3(1.75, 1.45, .22)
	x.p("amassa", .0)
	x.p("caroco", .085)
	x.position.y = .03
	if xr != null:
		xr.estica = Vector3(1.5, 1.6, .25)
		xr.p("caroco", .08)
		xr.position = x.position + Vector3(0, .03, 0)
	var base := cam.position
	tw = create_tween()
	tw.tween_property(cam, "position", base + Vector3(0, -.06, .02), .01)
	tw.tween_property(cam, "position", base + Vector3(0, .03, 0), .09)
	tw.tween_property(cam, "position", base, .09)
	_toca(monte, .2)
	tw = create_tween()
	tw.tween_property(g, "estica", Vector3(.95, .95, 1.2), .12)
	tw.tween_property(g, "estica", Vector3.ONE, .12)
	await espera(.55)
	# o vencedor sai de cima: da para ver o estrago
	tw = create_tween()
	tw.tween_property(g, "position", casa + Vector3(0, .0, 0), .33).set_trans(Tween.TRANS_QUAD)
	if gr != null:
		tw.parallel().tween_property(gr, "position", casa + Vector3(0, .14, .16 if v == 0 else -.16), .33)
	await espera(.25)
	await ponto(v)
	await espera(.25)
	for l in 2:
		var f: Peca = fichas[l][s[l]]
		create_tween().tween_property(f, "tam", .01, .2).finished.connect(f.queue_free)
		fichas[l][s[l]] = null
	for q: Peca in [x, xr, g, gr]:
		if q != null:
			enterra(q)
			await espera(.17)
	for l in 2:
		campo[l][s[l]] = null
		reforco[l][s[l]] = null
	await espera(.8)


func ponto(l: int) -> void:
	var livre: Peca = null
	for f: Peca in pontos[l]:
		if livre == null and not f.has_meta("cheio"):
			livre = f
	livre.set_meta("cheio", true)
	var b := peca(Vector3(.13, .13, .13), .128, .04, Color(.86, .58, .10), livre.get_parent())
	b.p("escala", .8)
	b.position = livre.position + Vector3(0, 0, 1.6)
	_toca(b, .5)
	var tw := create_tween()
	tw.tween_property(b, "position:z", livre.position.z + .08, .25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(b, "estica", Vector3(1.35, 1.35, .5), .01)
	tw.tween_property(b, "estica", Vector3.ONE, .2)
	await tw.finished


## Um dedo que ninguem ve afunda o coracao.
func perde_vida(l: int) -> void:
	var c: Peca = coracoes[l][2 if l == 1 else 2]
	_toca(c, 1.2)
	var tw := create_tween()
	for i in 3:
		tw.tween_property(c, "estica", Vector3(1.16, 1.16, 1.2), .12)
		tw.tween_property(c, "estica", Vector3.ONE, .12)
	tw.tween_property(c, "estica", Vector3(1.5, 1.28, .25), .05)
	tw.parallel().tween_method(func(v: float): c.p("caroco", v), 0.0, .10, .05)
	tw.tween_interval(.2)
	tw.tween_method(func(v: Color): c.p("tinge", Vector3(v.r, v.g, v.b)), Color(1, 1, 1), Color(.35, .33, .36), .3)
	await tw.finished


# ---------------------------------------------------------- partida

func _partida() -> void:
	var minha := ["e2", "c3", "p4", "o5", "e7", "c8", "p8", "o9"]
	var outra := ["e3", "p2", "c4", "e6", "o7", "o8", "c9", "o10"]
	await espera(.5)
	for i in 8:
		compra(minha[i], 0, i, 8)
		await espera(.09)
		compra(outra[i], 1, i, 8)
		await espera(.12)
	await espera(1.0)
	await anuncia(0)
	# Compra: descarta 2 e 3, compra 6 e 10
	for v in [2, 3]:
		var q := da_mao(0, v)
		_toca(q, .2)
		create_tween().tween_property(q, "position", q.position + Vector3(0, .35, -.25), .17)
		await espera(.3)
		enterra(q)
		arruma(0)
		await espera(.35)
	var d := da_mao(1, 2)
	enterra(d)
	arruma(1)
	await espera(.8)
	var novas := [["c6", 2], ["p10", 7]]
	compra("e5", 1, 7, 8)
	for n in novas:
		for i in mao[0].size():   # abre o lugar dela
			var tr := lugar_mao(0, i if i < n[1] else i + 1, mao[0].size() + 1)
			create_tween().tween_property(mao[0][i], "position", tr.origin, .2)
		await compra(n[0], 0, n[1], mao[0].size() + 1)
		await espera(.1)
	arruma(0)
	await espera(.4)
	await aperta()
	await espera(.3)
	# Estrategia
	await anuncia(1)
	joga(1, 6, 0)
	await joga(0, 9, 0)
	await espera(.25)
	joga(1, 8, 1)
	await joga(0, 10, 1)
	await espera(.25)
	joga(1, 10, 2)
	await joga(0, 7, 2)
	await espera(.25)
	reforca(1, 4, 1)
	await reforca(0, 5, 2)
	await espera(.5)
	await aperta()
	await espera(.3)
	# Combate
	await anuncia(2)
	await luta(0, 0)
	await luta(1, 1)
	await luta(2, 2)
	await perde_vida(1)
	await espera(1.6)
	get_tree().quit()
