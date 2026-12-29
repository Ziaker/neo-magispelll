class_name Notice
extends Control
## O anuncio da Compra e da Estrategia, da familia do anuncio de Combate: a mesma placa, no mesmo lugar e com a mesma batida, e a frase
## do que fazer escrita a mao embaixo. Ocupa o lugar de uma magia em andamento: enquanto ele esta na tela, nenhuma jogada e aceita.

const TIME := 1.75


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func flying() -> Array[MeshInstance3D]:
	return []


func play(game: Node3D, title: String, phrase: String) -> void:
	var p := Plate.new().setup(Rect2(game.vs.x * 0.5 - 380.0, game.vs.y * game.TOAST_TABLE, 760, 104), title, 50)
	p.color = Kit.CREAM
	add_child(p)
	p.pop(0.6)
	game.fx.sfx("phase-change", 1.0, -8.0)
	var fs := 58
	fs = int(fs * minf(1.0, 800.0 / _width(phrase, fs)))
	var wide := _width(phrase, fs)
	var paper := ColorRect.new()
	paper.color = Color(Kit.VOID, 0.90)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.size = Vector2(wide + 56.0, 92)
	paper.position = Vector2((game.vs.x - paper.size.x) * 0.5, p.position.y + 116.0)
	add_child(paper)
	var l := Label.new()
	l.text = phrase
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # ja chega traduzida
	l.add_theme_font_override("font", Kit.FONT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", Kit.CREAM)
	l.position = Vector2(28, 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.material = Kit.material("giz2d", {"box": Vector4(0, 0, wide, 80), "drawn": 0.0})
	paper.add_child(l)
	l.create_tween().tween_method(func(v: float) -> void: l.material.set_shader_parameter("drawn", v), 0.0, 1.0, 0.50).set_delay(0.12)
	await game.fx.wait(TIME)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	await tw.finished


func _width(t: String, fs: int) -> float:
	return Kit.FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
