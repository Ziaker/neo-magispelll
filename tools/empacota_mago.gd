extends SceneTree
## Junta os quadros do Mago (debug/out/mago, feitos por prototypes/visual_base/tools/mago_volume/quadros_jogo.py) em
## assets/models/mago_quadros.res: a tinta em R e o corpo em G, sem perda, 60 por segundo.
##   godot --headless --path . --script res://tools/empacota_mago.gd

const CUT := Rect2i(36, 36, 640, 628)      ## o que o desenho ocupa no quadro de 720, com o susto inteiro


func _init() -> void:
	var out := Resource.new()
	for clip in {"repouso": [1, 10, 19], "ri": range(1, 182), "susto": range(1, 173)}.keys():
		var which: Array = {"repouso": [1, 10, 19], "ri": range(1, 182), "susto": range(1, 173)}[clip]
		var frames: Array[PackedByteArray] = []
		for q: int in which:
			var from := Image.load_from_file("res://debug/out/mago/%s/%04d.png" % [clip, q]).get_region(CUT).get_data()
			var to := PackedByteArray()
			to.resize(from.size() / 4 * 3)
			for i in from.size() / 4:
				var body := from[i * 4 + 3]
				to[i * 3] = clampi((from[i * 4 + 2] - 11) * body / 244, 0, 255) / 17 * 17
				to[i * 3 + 1] = body / 17 * 17
			frames.append(Image.create_from_data(CUT.size.x, CUT.size.y, false, Image.FORMAT_RGB8, to).save_webp_to_buffer())
		out.set_meta(clip, frames)
	ResourceSaver.save(out, "res://assets/models/mago_quadros.res")
	quit()
