extends Control
## O anuncio de uma fase, da familia do anuncio de Combate: a mesma placa, no mesmo lugar e com a mesma batida, e a frase do que fazer.
## Ocupa o lugar de uma magia em andamento: enquanto ele esta na tela, nenhuma jogada e aceita.

var _parts: Array[CanvasItem] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func flying() -> Array[MeshInstance3D]:
	return []


## A placa do Combate: mesmo tamanho, mesma letra.
func plate(game: Node3D, t: String, down := 0.0, fs := 50, high := 104.0) -> Plate:
	var p := Plate.new().setup(Rect2(game.vs.x * 0.5 - 380.0, game.vs.y * game.TOAST_TABLE + down, 760, high), t, fs)
	p.color = Kit.CREAM
	add_child(p)
	_parts.append(p)
	return p


func leave() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	await tw.finished
