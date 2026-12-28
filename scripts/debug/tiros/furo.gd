extends "res://scripts/debug/tiros/rajada.gd"
## Rajada Reveladora, ideia 3, Furo que se abre: as descartadas viram cartuchos. Cada bala fura o verso de um alvo e o furo
## cresce até comer o verso inteiro: por baixo estava a face. Sua carta vira de costas para levar o tiro.

static var _torn: Shader

var _veils: Array = [null, null, null]


func play(main: Node3D, magic: Card, discards: Array[Card], targets: Array[Card]) -> void:
	await start3(main, magic, discards, targets, "furo")


## O shader da carta com um furo a mais. Só no protótipo: o do jogo não muda.
static func torn() -> Shader:
	if _torn == null:
		var code: String = load("res://shaders/card.gdshader").code
		code = code.replace("uniform float reveal = 1.0;", "uniform vec4 shot = vec4(0.0);\nuniform float reveal = 1.0;")
		code = code.replace("	ALBEDO = mix(col, col * 0.30, dim);", """	float gap = 1.0;
	if (shot.z > 0.0) {
		vec2 off = place - shot.xy;
		float ang = atan(off.y, off.x);
		float away = length(off) - shot.z * (1.0 + 0.16 * sin(ang * 5.0 + 1.0) + 0.09 * sin(ang * 11.0)) + torn;
		gap = step(0.0, away);
		col = mix(col, mix(ink.rgb, vec3(1.0), 0.75), step(away, 0.034));
	}
	ALBEDO = mix(col, col * 0.30, dim);""")
		code = code.replace("dim);\n	// O papel", "dim);\n	// O papel").replace("* whole;", "* whole * gap;")
		_torn = Shader.new()
		_torn.code = code
	return _torn


## O verso, solto por cima da carta que já mostra a face.
func veil(i: int) -> Card:
	var c := Card.new().setup(0, 0, marks[i].side)
	c.remove_from_group("cards")
	c.conceal(true)
	for m in c._mats:
		m.shader = torn()
	add_child(c)
	c.top_level = true
	c.param("rim", marks[i]._mats[0].get_shader_parameter("rim"))
	c.param("shot", Vector4(HOLE.x, HOLE.y, 0.001, 0))
	return c


func step() -> void:
	open_fan()
	arm()
	for i in ammo.size():
		var a: float = SHOTS[i]
		var when := a + 0.07
		var goal := rest(i) * HOLE if in_hand(i) else rest(i).origin
		var c := piece("C%d" % (i + 1))
		if once("tiro%d" % i, a):
			_lines[i] = [mouth(i), goal]
			bang(mouth(i), goal)
		if not buried(i):
			var card := ammo[i]
			var gun_xf := Transform3D(rig.goal.basis, spell.global_position if side == 0 else mouth(i)).scaled_local(Vector3.ONE * _from[i].basis.get_scale().x)
			if c[2] <= 1.0:
				fly(card, _from[i], gun_xf, c[2], 0.0, 0.0, c[3])
				card.visible = c[2] < 0.97
				if c[2] >= 0.97 and once("carrega%d" % i, 0.0):
					fx.sfx("card-play", 1.6 + 0.15 * i, -8.0)
					if side == 0:
						spell.tween_param("flash", 0.35, 0.0, 0.10)
			else:
				card.visible = true
				card.conceal(false)
				fly(card, gun_xf, grave_xf(), c[2] - 1.0, c[1] * 1.0, c[5], c[3])
		bury(i, a + 0.67)
		if not _lines[i].is_empty():
			shot("B%d" % (i + 1), _lines[i])
		if once("bate%d" % i, when):
			hit(i)
			_veils[i] = veil(i)
			show_face(i)
		ping("q%d" % i, when, goal, 1.3)
		if landed(i):
			continue
		var v := piece("T%d" % (i + 1))
		var own := side == 1 and in_hand(i)
		var turn := 0.0
		if t < when:
			turn = v[5] if own else 0.0
		elif not in_hand(i):
			turn = 180.0
		put(i, v, turn)
		if _veils[i] != null:
			var skin: Card = _veils[i]
			skin.global_transform = marks[i].global_transform
			skin.front = marks[i].front + 0.3
			skin.param("shot", Vector4(HOLE.x, HOLE.y, piece("H%d" % (i + 1))[3], 0))
		if t >= when + 0.60:
			if _veils[i] != null:
				_veils[i].queue_free()
				_veils[i] = null
			settle(i, when + 0.60)
