class_name HelpArt
extends RefCounted
## Riscos de giz das telas de Regras e de fichas: linha, moldura, carta pequena e o desenho de cada regra.
## O desenho cabe num quadrado de lado 200, com o centro em (0, 0).

## Uma lista de pecas por regra. Carta: ["c", x, y, giro, o que diz ("" = verso)]. Texto: ["t", x, y, texto, corpo].
## ["h", x, y, cheio] coracao, ["e", x, y, cheio] estrela, ["v", x, y] espaco vazio, ["s", x1, y1, x2, y2] seta, ["g", x, y] gorro.
const SKETCH := {
	"Objetivo": [["h", -66, 0, true], ["h", 0, 0, true], ["h", 66, 0, false]],
	"Começo": [["c", -48, 6, -0.36, ""], ["c", -17, -4, -0.12, ""], ["c", 17, -4, 0.12, ""], ["c", 48, 6, 0.36, ""]],
	"Turno": [["t", -70, 0, "1", 84], ["s", -48, 0, -22, 0], ["t", 0, 0, "2", 84], ["s", 20, 0, 46, 0], ["t", 70, 0, "3", 84]],
	"Compra": [["c", -61, 0, 0.0, ""], ["c", -55, -6, 0.0, ""], ["s", -17, 0, 27, 0], ["c", 61, 0, 0.1, "7"]],
	"Campo": [["c", -66, 0, 0.0, ""], ["c", 0, 0, 0.0, ""], ["v", 66, 0]],
	"Reforço": [["c", 0, 0, 0.0, "6"], ["c", 0, 26, 1.5708, "5"]],
	"Combate": [["c", -56, 0, -0.12, "9"], ["t", 0, 0, "×", 70], ["c", 56, 0, 0.12, "7"]],
	"Espaço vazio": [["v", -34, 0], ["t", 44, 0, "1", 110]],
	"Fim do Combate": [["e", -42, 0, true], ["e", 42, 0, true]],
	"Valor": [["t", 0, 0, "12 + 5", 76]],
	"Ás": [["c", -56, 0, -0.1, "A"], ["s", -14, 0, 18, 0], ["c", 56, 0, 0.1, "7"]],
	"J, Q e K": [["c", -54, 6, -0.2, "J"], ["c", 0, -4, 0.0, "Q"], ["c", 54, 6, 0.2, "K"]],
	"Magia Numeral": [["c", -54, 6, -0.2, "9"], ["c", 0, -4, 0.0, "9"], ["c", 54, 6, 0.2, "9"]],
	"Coringa": [["g", 0, 0]],
	"Revelada": [["c", -34, 0, -0.1, ""], ["c", 34, 0, 0.1, "7"]],
	"Trancada": [["c", 0, 0, 0.0, "K"], ["l", -52, -52, 52, 52], ["l", 52, -52, -52, 52]],
	"Cartas do baralho": [["c", -10, 8, 0.0, ""], ["c", -3, 2, 0.0, ""], ["c", 4, -4, 0.0, ""], ["c", 11, -10, 0.0, ""]],
	"Baralho vazio": [["v", -56, 0], ["s", 18, 0, -16, 0], ["c", 56, 0, 0.25, "4"], ["c", 62, 4, -0.15, "8"]],
	"Cemitério": [["c", -12, 6, -0.45, "5"], ["c", 12, 4, 0.35, "2"], ["c", 0, 0, -0.08, "8"]],
	"Reações": [["c", -56, 0, -0.1, "Q"], ["l", -92, -44, -20, 44], ["c", 56, 0, 0.1, "Q"]],
}


static func line(c: CanvasItem, a: Vector2, b: Vector2, ink: Color, w: float, rng: RandomNumberGenerator, wobble := 2.5) -> void:
	var pts := PackedVector2Array()
	var n := maxi(2, int(a.distance_to(b) / 60.0))
	for i in n + 1:
		pts.append(a.lerp(b, float(i) / n) + Vector2(rng.randf_range(-wobble, wobble), rng.randf_range(-wobble, wobble)))
	c.draw_polyline(pts, ink, w, true)


static func frame(c: CanvasItem, box: Rect2, ink: Color, w: float, rng: RandomNumberGenerator, fill := true, wobble := 2.5) -> void:
	if fill:
		c.draw_rect(box, Kit.VOID)
	var k := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for again in 2:
		for i in 4:
			line(c, k[i], k[(i + 1) % 4], ink, w, rng, wobble)


static func word(c: CanvasItem, at: Vector2, text: String, fs: int, ink: Color) -> void:
	var w := Kit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(Kit.FONT, at + Vector2(-w * 0.5, (Kit.FONT.get_ascent(fs) - Kit.FONT.get_descent(fs)) * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


static func hatch(c: CanvasItem, box: Rect2, ink: Color, w: float, step: float) -> void:
	var x := -box.size.y
	while x < box.size.x:
		var a := Vector2(maxf(x, 0.0), box.size.y + minf(x, 0.0))
		var b := Vector2(minf(x + box.size.y, box.size.x), maxf(x + box.size.y - box.size.x, 0.0))
		c.draw_line(box.position + a, box.position + b, ink, w, true)
		x += step


## O desenho da regra "name" com o centro em "at"; "size" e o lado do quadrado, em pixels.
static func sketch(c: Control, name: String, at: Vector2, size: float, ink: Color, tick: int) -> void:
	var k := size / 200.0
	var rng := RandomNumberGenerator.new()
	for part: Array in SKETCH[name]:
		rng.seed = tick % 3 + int(part[1]) * 7 + 11
		var spin: float = part[3] if part[0] == "c" else 0.0
		c.draw_set_transform(at + Vector2(part[1], part[2]) * k if part[0] in ["c", "t", "h", "e", "v", "g"] else at, spin, Vector2.ONE * k)
		var w := 4.0
		match part[0]:
			"c":
				var box := Rect2(-27, -39, 54, 78)
				frame(c, box, ink, w, rng, true, 1.4)
				if part[4] == "":
					hatch(c, box.grow(-7), Color(ink, 0.55), 2.5, 11.0)
				else:
					word(c, Vector2.ZERO, part[4], 58, ink)
			"v":
				var box := Rect2(-27, -39, 54, 78)
				var q := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
				for i in 4:
					for d in 3:
						line(c, q[i].lerp(q[(i + 1) % 4], d / 3.0 + 0.05), q[i].lerp(q[(i + 1) % 4], d / 3.0 + 0.24), ink, w, rng, 1.0)
			"t":
				word(c, Vector2.ZERO, part[3], part[4], ink)
			"h", "e":
				var shape := Shapes.heart(26.0) if part[0] == "h" else Shapes.star(34.0, 0.38)
				if part[3]:
					c.draw_colored_polygon(shape, Color(ink, 0.55))
				c.draw_polyline(Shapes.closed(shape), ink, w, true)
			"l":
				line(c, Vector2(part[1], part[2]), Vector2(part[3], part[4]), ink, 7.0, rng)
			"s":
				var a := Vector2(part[1], part[2])
				var b := Vector2(part[3], part[4])
				var d := (b - a).normalized() * 13.0
				line(c, a, b, ink, w, rng, 1.0)
				line(c, b, b - d.rotated(0.6), ink, w, rng, 0.5)
				line(c, b, b - d.rotated(-0.6), ink, w, rng, 0.5)
			"g":
				c.draw_texture_rect(_hat(), Rect2(-70, -84, 140, 167), false, ink)
	c.draw_set_transform(Vector2.ZERO)


static var _joker: ImageTexture

## O gorro do Coringa, tirado da folha das cartas com o vazio transparente.
static func _hat() -> ImageTexture:
	if _joker == null:
		var sheet := Kit.ATLAS.get_image()
		if sheet.is_compressed():
			sheet.decompress()
		var part := sheet.get_region(Rect2i(54 % Kit.ATLAS_COLS * 336 + 28, 54 / Kit.ATLAS_COLS * 480 + 42, 280, 334))
		part.convert(Image.FORMAT_RGBA8)
		for y in part.get_height():
			for x in part.get_width():
				part.set_pixel(x, y, Color(1, 1, 1, clampf(part.get_pixel(x, y).r * 1.15, 0.0, 1.0)))
		part.generate_mipmaps()
		_joker = ImageTexture.create_from_image(part)
	return _joker


## Frases uma embaixo da outra, cada uma com um risco na frente. Devolve a altura; com "ink" transparente, so mede.
static func phrases(c: CanvasItem, say: Array, at: Vector2, wide: float, fs: int, ink: Color, gap := 26.0, dash := true) -> float:
	var y := at.y
	var lead := 46.0 if dash else 0.0
	for s: String in say:
		var h := Kit.FONT.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, wide - lead, fs).y
		if ink.a > 0.0:
			if dash:
				c.draw_line(Vector2(at.x + 2.0, y + fs * 0.62), Vector2(at.x + 28.0, y + fs * 0.56), Color(ink, ink.a * 0.7), 5.0, true)
			c.draw_multiline_string(Kit.FONT, Vector2(at.x + lead, y + Kit.FONT.get_ascent(fs)), s, HORIZONTAL_ALIGNMENT_LEFT, wide - lead, fs, -1, ink)
		y += h + gap
	return y - at.y - gap
