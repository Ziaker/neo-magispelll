class_name Portals
extends AngelFx
## Bênção Divina (J), dois portais: o J vira duas argolas de giz. Uma pousa no baralho e o Ás sobe por dentro dela; a outra
## o devolve acima da mão de quem usou, e ele desce como pluma. No Anjo quem devolve a carta é a auréola dele, no gesto.

const LAID := 0.60                     ## o J reaparece no Cemitério
const MINE := {"desce": 1.20, "guarda": 1.61}  ## no seu lado o Ás desce direto para a sua mão, sem as asas: os sons próprios acompanham
const TALL := 1.43 * Arena.PILE        ## altura da carta no monte

var _spell: Card
var _from: Transform3D
var _rise: Card                        ## o Ás saindo do baralho, de costas
var _ace: Card                         ## o mesmo, chegando à mão
var _top: Vector3
var _way: Array                        ## de onde ele começa a descer
var _in_hand := false


func play(main: Node3D, spell: Card, ace: CardData) -> void:
	_spell = spell
	_from = spell.global_transform
	main._held[spell] = self
	spell.front = ABOVE
	var face := Card.face_of(ace.rank, ace.suit)
	_rise = Card.new().setup(face[0], face[1], spell.side)
	_rise.conceal(true)
	_ace = Card.new().setup(face[0], face[1], spell.side)
	_ace.id = ace.id if spell.side == 0 else -1
	_ace.conceal(spell.side == 1)
	for c: Card in [_rise, _ace]:
		c.visible = false
		c.param("rim", 0.6)
		main.add_child(c)
	_top = Arena.DECK + Vector3.UP * (main.tabletop.deck_top() + 0.02)
	await _open(main, spell.side, PLANS.data["bencao" if spell.side == 0 else "bencao_dele"])


func gesture() -> void:
	if side == 1:
		game.enemy.cast("magic_j")


func step() -> void:
	melt(_spell, _from, piece("J")[3])
	_draw_well()
	_draw_gate()
	if once("sai", 0.02):
		fx.sfx("card-flip", 1.3, -8.0)
	if once("puxa", 0.60):
		fx.sfx("phase-change", 1.3, -14.0)
	if once("deita", LAID):
		lay(_spell)


# ------------------------------------------------------------ a argola do baralho

func _draw_well() -> void:
	var a := piece("A")
	var start := _from.origin
	var over := _top + Vector3.UP * TALL * a[1]
	var at := start.bezier_interpolate(start + rig.goal.basis.y * 0.5, over + Vector3.UP * 1.1, over, a[2])
	var big := lerpf(wide(118.0, depth(start)), 0.74, a[2]) * float(a[3])
	var xf := ring_on_table(at, big, a[5])
	var c := piece("C1")
	if a[3] > 0.02:
		# A luz sobe do baralho até a argola, em poucos riscos.
		var on := smoothstep(0.62, 0.78, t) * (1.0 - smoothstep(0.98, 1.14, t))
		if on > 0.0:
			for i in 7:
				var ang := TAU * i / 7.0 + 0.3
				var foot := _top + Vector3(cos(ang) * 0.60, 0, sin(ang) * 0.60)
				var head := foot + Vector3.UP * TALL * a[1]
				var u := fposmod(t * 2.2 + i * 0.37, 1.0)
				ribbon(PackedVector3Array([foot.lerp(head, u * 0.65), foot.lerp(head, u * 0.65 + 0.17), foot.lerp(head, u * 0.65 + 0.35)]), 3.5, ink(0.35, on * sin(PI * u)), 1.0, false, true)
		chalk(arc(xf), 9.0, 1.0 if a[2] > 0.98 else ABOVE, true)
	_rise.visible = t >= 0.58 and c[1] < 1.52
	if not _rise.visible:
		return
	var face_away := rig.goal.basis.get_rotation_quaternion() * Quaternion(Vector3.UP, PI)
	var turn := Card.lying(false).slerp(face_away, c[3])
	var size := Vector3(Arena.PILE / sqrt(maxf(c[4], 0.1)), Arena.PILE * c[4], Arena.PILE)
	_rise.front = 1.0
	_rise.global_transform = Transform3D(Basis(turn).scaled_local(size), _top + Vector3.UP * TALL * c[1])
	_rise.param("glow", 0.7 * smoothstep(0.58, 0.80, t))
	_clip(_rise, over, Vector3.UP)


## Só aparece o que está abaixo do plano da argola: o resto já passou por ela.
func _clip(c: Card, ring: Vector3, up: Vector3) -> void:
	var slope := c.global_basis.y.dot(up)
	if absf(slope) < 0.05:
		c.param("cut_a", Vector4.ZERO)
		return
	var edge := (ring - c.global_position).dot(up) / slope
	c.param("cut_a", Vector4(0.0, -signf(slope), -edge * signf(slope), 1.0))


# -------------------------------------------------------------- a argola da mão

func _gate() -> Vector2:
	return Vector2(540, 1172) if side == 0 else Vector2(540, 528)


func _draw_gate() -> void:
	var b := piece("B")
	var start := _from.origin
	var deep := 3.0
	var over := spot(_gate(), deep)
	var at := start.bezier_interpolate(start + rig.goal.basis.y * -0.35, over + rig.goal.basis.y * (0.35 if side == 0 else -0.5), over, b[2])
	var big := wide(lerpf(118.0, 138.0 if side == 0 else 78.0, b[2]) * b[3], depth(at))
	if b[3] > 0.02:
		var strokes := [piece("T1")[4], piece("T2")[4], piece("T3")[4]] if side == 0 else []
		halo(ring_at(at, big, b[5]), 10.0 if side == 0 else lerpf(9.0, 4.0, b[2]), strokes, ABOVE)  # chega ao rosto com o traço dele
	var c := piece("C2")
	if side == 0:
		_float_down(c, over)
	else:
		_tuck_in(c)


## Sai de dentro da argola e plana até o lugar dela no leque, que se abre para recebê-la.
func _float_down(c: PackedFloat32Array, over: Vector3) -> void:
	if t < 0.84 or _in_hand:
		return
	if once("abre", 1.10):
		game._held[_ace] = self
		game.hand.append(_ace)
	_ace.visible = true
	_ace.front = ABOVE
	var tall := 152.0 * 1.43
	var a := [_gate() + Vector2(0, tall * (c[1] - 0.5) + 4.0), 3.0, 152.0 * Rig.HALF / 540.0, Quaternion.IDENTITY]
	var n: int = game.hand.size()
	var b: Array = eye(home(0, maxi(game.hand.find(_ace), 0), n)) if _ace in game.hand else a
	var xf: Transform3D = game._bow(a, b, Vector2.ZERO, Vector2(0, -60), c[2], c[2])
	var mid: Vector2 = rig.px_from(Transform3D.IDENTITY, xf.origin) + Vector2(c[0] * 118.0, 0)
	xf = Transform3D((xf.basis * Basis(Vector3.BACK, -deg_to_rad(c[5]))).scaled_local(Vector3(c[3], c[4], 1.0)), rig.at(mid, -xf.origin.z))
	_ace.global_transform = rig.goal * xf
	_ace.param("glow", 0.55 * (1.0 - smoothstep(1.2, 1.9, t)))
	_ace.param("bend", 0.10 * c[0])
	if t < 1.24:
		_clip(_ace, over, rig.goal.basis.y)
	else:
		_ace.param("cut_a", Vector4.ZERO)
	for i in 2:
		var p := piece("P%d" % (i + 1))
		if p[3] > 0.03:
			var way := _gate() + Vector2(p[0] * 92.0, 60.0 + 175.0 * p[2])  # somem antes da barra de vida, que as cobriria
			feather(facing(way, 3.0, 74.0 * p[3], -deg_to_rad(p[5])), 4.0, ABOVE)
	if once("pousa", 2.03):
		fx.sfx("card-play", 1.1, -8.0)
	if t >= 2.24:
		_settle()


func _settle() -> void:
	_in_hand = true
	_ace.reparent(game.holder)
	_ace.front = game.HAND_FRONT
	_ace.param("rim", 0.3)
	_ace.param("glow", 0.0)
	_ace.param("bend", 0.0)
	game._held.erase(_ace)
	game._sync()


## Do lado dele: a carta que as asas abraçaram no gesto escorrega para o leque.
func _tuck_in(c: PackedFloat32Array) -> void:
	if t < 2.30 or _in_hand:
		return
	if once("abre", 2.30):
		game._held[_ace] = self
		game.foe_hand.append(_ace)
	_ace.visible = true
	_ace.front = 0.0
	var b := eye(home(1, game.foe_hand.find(_ace), game.foe_hand.size()))
	var a := [Vector2(540, 545), b[1], b[2] * 0.9, Quaternion.IDENTITY]
	var xf: Transform3D = game._bow(a, b, Vector2(0, 40), Vector2(0, -50), c[2], c[2])
	xf = Transform3D((xf.basis * Basis(Vector3.BACK, -deg_to_rad(c[5]))).scaled_local(Vector3(c[3], c[4], 1.0)), xf.origin)
	_ace.global_transform = rig.goal * xf
	_ace.param("rim", 0.3)
	if once("pousa", 2.68):
		fx.sfx("card-play", 1.1, -10.0)
	if t >= 2.86:
		_in_hand = true
		_ace.param("rim", 0.3)
		_ace.param("glow", 0.0)
		game._held.erase(_ace)
		game._sync()


func _exit_tree() -> void:
	_rise.queue_free()
