extends SceneTree
## Poe num arquivo so os quadros que tools/empacota_mago_mesa.py preparou: assets/models/mago_mesa.res.
##   godot --headless --path . --script res://tools/empacota_mago_mesa.gd

const FROM := "res://debug/out/mago_mesa/pacote/"


func _init() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FROM + "indice.json"))
	var out := Resource.new()
	out.set_meta("pecas", index.pecas)
	for clip: String in index.clipes:
		var about: Dictionary = index.clipes[clip]
		var frames: Array[PackedByteArray] = []
		for q in int(about.n):
			frames.append(FileAccess.get_file_as_bytes(FROM + "%s_%04d.webp" % [clip, q + 1]))
		out.set_meta(clip, {"frames": frames, "from": Vector2(about.de[0], about.de[1]), "scale": float(about.escala), "card": about.get("carta", [])})
	ResourceSaver.save(out, "res://assets/models/mago_mesa.res")
	quit()
