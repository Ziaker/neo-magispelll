class_name Kit
extends RefCounted
## Cores, fonte e materiais do rabisco.

enum Side { MAGO, BESTA }

const NAMES := ["MAGO", "BESTA"]
const VOID := Color("08090B")
const CREAM := Color("EFE7D6")
const PRIMARY := [Color("4A90E2"), Color("E24A4A")]
const ACCENT := [Color("6BB6FF"), Color("FF6B6B")]
const FONT := preload("res://assets/fonts/Giz.ttf")
const ATLAS := preload("res://assets/cards/cards.png")
const ATLAS_COLS := 9

const SHADERS := {
	"table": preload("res://shaders/table.gdshader"), "pile": preload("res://shaders/pile.gdshader"),
	"card": preload("res://shaders/card.gdshader"),
	"icon": preload("res://shaders/icon.gdshader"),
	"spark": preload("res://shaders/spark.gdshader"),
	"ribbon": preload("res://shaders/ribbon.gdshader"),
	"ring": preload("res://shaders/ring.gdshader"),
	"scratch": preload("res://shaders/scratch.gdshader"),
	"focus": preload("res://shaders/focus.gdshader"),
	"invert": preload("res://shaders/invert.gdshader"),
	"plate": preload("res://shaders/plate.gdshader"),
	"dim": preload("res://shaders/dim.gdshader"),
	"rune": preload("res://shaders/rune.gdshader"),
}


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
	return ACCENT[side].lerp(Color.WHITE, white)


## Face (naipe * 13 + valor) ou verso (52 = Mago, 53 = Besta).
static func card(index: int, side: int) -> ShaderMaterial:
	return material("card", {"atlas": ATLAS, "cell": Vector2(index % ATLAS_COLS, index / ATLAS_COLS), "ink": ACCENT[side], "paper": VOID})
