class_name Kit
extends RefCounted
## Cores, fonte e materiais do rabisco.

enum Side { MAGO, BESTA }

const HEROES := ["Mago", "Besta", "Anjo", "Mosqueteiro"]  ## na ordem de Characters.IDS
const TONES := [[Color("4A90E2"), Color("6BB6FF")], [Color("E24A4A"), Color("FF6B6B")], [Color("E2B84A"), Color("FFD76B")], [Color("8C9199"), Color("C3C9D1")]]
const VOID := Color("08090B")
const CREAM := Color("EFE7D6")
const FONTS := ["Giz", "barlow", "fredoka", "playfair"]
const SHEETS := ["cards", "cards_barlow", "cards_fredoka", "cards_playfair"]  ## a mesma folha, com os numeros em cada fonte
const ATLAS_COLS := 9
const ATLAS_ROWS := 8
## Nome e cores de cada lado: voce, e quem esta do outro lado da mesa.
static var NAMES := ["MAGO", "BESTA"]
static var PRIMARY := [TONES[0][0], TONES[1][0]]
static var ACCENT := [TONES[0][1], TONES[1][1]]
static var FONT: Font = preload("res://assets/fonts/Giz.ttf")
static var ATLAS: Texture2D = _sheet(0)
static var swapped := false      ## so na tela de efeitos: a Besta demonstra do lado de ca

const SHADERS := {
	"table": preload("res://shaders/table.gdshader"), "pile": preload("res://shaders/pile.gdshader"),
	"card": preload("res://shaders/card.gdshader"),
	"icon": preload("res://shaders/icon.gdshader"),
	"besta": preload("res://shaders/besta.gdshader"),
	"mago": preload("res://shaders/mago.gdshader"),
	"anjo": preload("res://shaders/anjo.gdshader"),
	"mosqueteiro": preload("res://shaders/mosqueteiro.gdshader"),
	"spark": preload("res://shaders/spark.gdshader"),
	"ribbon": preload("res://shaders/ribbon.gdshader"),
	"ring": preload("res://shaders/ring.gdshader"),
	"scratch": preload("res://shaders/scratch.gdshader"),
	"focus": preload("res://shaders/focus.gdshader"),
	"invert": preload("res://shaders/invert.gdshader"),
	"plate": preload("res://shaders/plate.gdshader"),
	"dim": preload("res://shaders/dim.gdshader"),
	"rune": preload("res://shaders/rune.gdshader"),
	"tira": preload("res://shaders/tira.gdshader"),
	"orbe": preload("res://shaders/orbe.gdshader"),
	"cauda": preload("res://shaders/cauda.gdshader"),
	"folha": preload("res://shaders/folha.gdshader"),
	"selo": preload("res://shaders/selo.gdshader"),
	"selo2d": preload("res://shaders/selo2d.gdshader"),
	"giz2d": preload("res://shaders/giz2d.gdshader"),
	"rabisco": preload("res://shaders/rabisco.gdshader"),
	"laje": preload("res://shaders/laje.gdshader"),
	"olho": preload("res://shaders/olho.gdshader"),
	"dobra": preload("res://shaders/dobra.gdshader"),
	"tampo": preload("res://shaders/tampo.gdshader"),
	"apagado": preload("res://shaders/apagado.gdshader"),
	"peca": preload("res://shaders/peca.gdshader"),
	"letra": preload("res://shaders/letra.gdshader"),
	"placar": preload("res://shaders/placar.gdshader"),
}


## Quem se senta deste lado da mesa: 0 = o seu, 1 = o outro.
static func sit(side: int, who: int) -> void:
	NAMES[side] = HEROES[who].to_upper()
	PRIMARY[side] = TONES[who][0]
	ACCENT[side] = TONES[who][1]


## Quem se senta do outro lado.
static func face(who: int) -> void:
	sit(1, who)


## A fonte equipada vale para os textos e para os numeros das cartas.
static func use_font(i: int) -> void:
	FONT = load("res://assets/fonts/%s.ttf" % FONTS[i])
	if i > 0:
		var bold := FontVariation.new()
		bold.base_font = FONT
		bold.variation_opentype = {"wght": 650}
		FONT = bold
	ATLAS = _sheet(i)


## A folha so usa dois canais, o traco e a ordem dele: sem os outros dois, ela ocupa metade da memoria de video.
static func _sheet(i: int) -> Texture2D:
	var drawn: Image = load("res://assets/cards/%s.png" % SHEETS[i]).duplicate()
	drawn.convert(Image.FORMAT_RG8)
	drawn.generate_mipmaps()
	return ImageTexture.create_from_image(drawn)


static func material(shader: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADERS[shader]
	for key in params:
		m.set_shader_parameter(key, params[key])
	return m


static func flat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Cor do lado puxada para o branco: 0 = cor cheia, 1 = giz branco.
static func hot(side: int, white: float) -> Color:
	return ACCENT[1 - side if swapped else side].lerp(Color.WHITE, white)


## Face (naipe * 13 + valor) ou verso (52 = o seu, 53 = o do oponente).
static func card(index: int, side: int) -> ShaderMaterial:
	return material("card", {"atlas": ATLAS, "cell": Vector2(index % ATLAS_COLS, index / ATLAS_COLS), "ink": ACCENT[side], "paper": VOID})
