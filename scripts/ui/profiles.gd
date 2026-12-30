class_name Profiles
extends Help
## As fichas dos personagens, Na mao: o personagem em pe e as cinco cartas dele em leque. A tocada sobe e o efeito aparece ao lado.

const DEEP := 2.9

var at := 0                       ## qual personagem
var card := -1                    ## qual das cinco subiu
var figures: Array[Figure] = []
var cards: Array[Card] = []
var up: Array[float] = [0, 0, 0, 0, 0]
var effects: Array[Dictionary] = []
var fresh := 0.0


## Abre na ficha de "who", na ordem de Kit.HEROES.
func of(who: int) -> Profiles:
	at = who
	return self


func build() -> void:
	for i in Characters.IDS.size():
		var f := Figure.new()
		add_child(f)
		figures.append(f.setup(rig, i))
	_meet(at)


func _meet(i: int) -> void:
	at = posmod(i, figures.size())
	card = -1
	fresh = 0.0
	effects = HelpText.effects(Characters.IDS[at])
	for c in cards:
		c.queue_free()
	cards.clear()
	for k in 5:
		var rank: int = [CardData.JACK, CardData.QUEEN, CardData.KING, CardData.JOKER, effects[4].value][k]
		var face := Card.face_of(rank, 3 if k < 3 else -1 if k == 3 else 0)
		var c := Card.new().setup(face[0], face[1], 0)
		c.remove_from_group("cards")
		c.param("ink", Kit.TONES[at][1])
		add_child(c)
		cards.append(c)
		up[k] = 0.0
		c.visible = false
	for k in figures.size():
		figures[k].appear(open and k == at, 0.3)


func entered() -> void:
	figures[at].appear(true, 0.3)
	figures[at].act("laugh")


func leave() -> void:
	if open:
		figures[at].appear(false, 0.25)
	super()


func swiped(way: int) -> void:
	_meet(at + way)
	figures[at].act("laugh")
	sound("card-flip", 1.0)


func _home(k: int) -> Vector2:
	var o := k - 2.0
	return Vector2(vs.x * 0.5 + o * 190.0, vs.y - 395.0 + o * o * 10.0)


func tapped(p: Vector2) -> void:
	if p.y > vs.y - 560.0:
		var k := clampi(roundi((p.x - vs.x * 0.5) / 190.0) + 2, 0, 4)
		card = -1 if card == k else k
		sound("card-flip", 1.0 + 0.05 * k)
	elif p.y < 940.0 and (p.x < 200.0 or p.x > vs.x - 200.0):
		swiped(-1 if p.x < 200.0 else 1)


func live(delta: float) -> void:
	fresh = minf(1.0, fresh + delta / 0.4)
	var read := smoothstep(0.0, 1.0, up.max())   # com uma carta aberta ele encolhe: a boca da Besta, escancarada, taparia o nome
	figures[at].place(Vector2(vs.x * 0.5, lerpf(580.0, 510.0, read)), lerpf(430.0, 330.0, read))
	for k in 5:
		up[k] = move_toward(up[k], 1.0 if k == card else 0.0, delta / 0.30)
		var e := smoothstep(0.0, 1.0, up[k])
		var rise := smoothstep(0.0, 1.0, clampf(minf(seen, fresh) * 1.6 - k * 0.12, 0.0, 1.0))
		var px := _home(k).lerp(Vector2(200, 1210), e) + Vector2(0, lerpf(700.0, 1100.0, e) * (1.0 - rise))
		var wide := lerpf(212.0, 290.0, e)
		var turn := Basis(Vector3.BACK, lerpf(-(k - 2.0) * 0.07, 0.04, e))
		var c := cards[k]
		c.visible = seen > 0.0
		c.front = 6.0 + k * 0.05 + (2.0 if up[k] > 0.0 else 0.0)
		c.global_transform = rig.here * Transform3D(turn.scaled(Vector3.ONE * wide * Rig.HALF * DEEP / 540.0), rig.at(px + Vector2(0, (1920.0 - vs.y) * 0.5), DEEP))


func paint() -> void:
	var a := smoothstep(0.3, 1.0, seen)
	var ink := Color(Kit.CREAM, a)
	var tone := Color(Kit.TONES[at][1], a)
	var id: String = Characters.IDS[at]
	HelpArt.word(page, Vector2(vs.x * 0.5, 150), Lang.say(Kit.HEROES[at]), 130, tone)
	HelpArt.word(page, Vector2(vs.x - 105.0, 150), Lang.say("%d de %d") % [at + 1, figures.size()], 50, Color(ink, a * 0.75))
	for w: float in [-1.0, 1.0]:      # as setas dos lados
		var c := Vector2(vs.x * 0.5 + w * 460.0, 580)
		var rng := rough(int(w) + 3)
		HelpArt.line(page, c + Vector2(-w * 18, -48), c + Vector2(w * 18, 0), ink, 8.0, rng, 1.5)
		HelpArt.line(page, c + Vector2(w * 18, 0), c + Vector2(-w * 18, 48), ink, 8.0, rng, 1.5)
	var shown := smoothstep(0.55, 1.0, up[card]) if card >= 0 else 0.0
	if card < 0:
		var rest := 1.0 - (up.max() as float)
		var t := Lang.say(HelpText.HEROES[id].line)
		page.draw_multiline_string(Kit.FONT, Vector2(110, 1080), t, HORIZONTAL_ALIGNMENT_CENTER, vs.x - 220.0, 66, -1, Color(ink, a * rest))
		HelpArt.word(page, Vector2(vs.x * 0.5, 1290), Lang.say("Toque em uma carta"), 50, Color(ink, a * rest * 0.7))
		return
	var e := effects[card]
	var x := 385.0
	var wide := vs.x - x - 50.0
	var name_h := Kit.FONT.get_multiline_string_size(e.name, HORIZONTAL_ALIGNMENT_LEFT, wide, 68).y
	page.draw_multiline_string(Kit.FONT, Vector2(x, 838 + Kit.FONT.get_ascent(68)), e.name, HORIZONTAL_ALIGNMENT_LEFT, wide, 68, -1, Color(tone, a * shown))
	page.draw_string(Kit.FONT, Vector2(x, 838 + name_h + 42), e.when, HORIZONTAL_ALIGNMENT_LEFT, wide, 46, Color(ink, a * shown * 0.75))
	var fs := 52
	while fs > 44 and 838.0 + name_h + 70.0 + HelpArt.phrases(page, [e.does], Vector2.ZERO, wide, fs, Color(0, 0, 0, 0), 0.0, false) > 1385.0:
		fs -= 2
	HelpArt.phrases(page, [e.does], Vector2(x, 838.0 + name_h + 70.0), wide, fs, Color(ink, a * shown), 0.0, false)
