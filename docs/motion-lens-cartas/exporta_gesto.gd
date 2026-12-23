extends SceneTree
## Grava o arraste inteiro e o Giro que vem depois, na mesma trilha: o que muda no instante de soltar.
var game: Node3D
func _initialize() -> void:
	change_scene_to_file("res://main.tscn"); _run()
func row(c: Card, t: float, finger: Vector2, phase: String) -> Dictionary:
	var x := c.global_transform; var b := x.basis; var px: Vector2 = game.rig.to_px(x.origin)
	return {"t": t, "fase": phase, "dedo": [finger.x, finger.y], "px": [px.x, px.y], "pos": [x.origin.x, x.origin.y, x.origin.z],
		"base": [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z], "corpo": [c.body.scale.x, c.body.scale.y], "bend": c._mats[0].get_shader_parameter("bend")}
func _run() -> void:
	seed(3)
	for i in 3: await process_frame
	game = current_scene
	game.script_ranks = {"hold": true, "hand": [1, 2, 3, 4, 5, 6, 7, 8]}
	while game.phase != game.Phase.STRATEGY: await process_frame
	game.view = 1; game.away = [1.15, 1.8]; game._place_camera(); game.pick_versions(1, 1)
	var out := {}
	for speed in [["calmo", 40, 1.0, 12], ["medio", 16, 0.75, 0], ["rapido", 6, 0.55, 0]]:
		for slot in 3:
			if game.hand.size() < 6: game._fill([1, 2, 3])
			for i in 60: await process_frame
			var c: Card = game.hand[3]
			var a: Vector2 = game.rig.unproject_position(c.global_transform * Vector3(-0.3, 0.2, 0))
			var z: Vector2 = a + (game.rig.unproject_position(Arena.slot_pos(0, slot)) - a) * speed[2]
			var rows := []; var t := 0.0
			game.press(a)
			for k in speed[1]:
				await process_frame
				t += 1 / 60.0
				rows.append(row(game.hand[3] if game.dragging == null else game.dragging, t, a.lerp(z, float(k) / speed[1]), "arraste"))
				game.drag(a.lerp(z, (k + 1.0) / speed[1]))
			for k in speed[3] + 1:
				await process_frame
				t += 1 / 60.0
				rows.append(row(c, t, z, "arraste"))
			game.release(z)
			var last_n := 0
			while game._flying > 0:
				await process_frame
				t += 1 / 60.0
				rows.append(row(c, t, z, "voo"))
			out["Giro_%s_%d" % [speed[0], slot]] = rows
			var cut := 0
			while rows[cut]["fase"] == "arraste": cut += 1
			var v := []
			for i in range(cut - 2, cut + 7):
				v.append(Vector2(rows[i]["px"][0] - rows[i - 1]["px"][0], rows[i]["px"][1] - rows[i - 1]["px"][1]) * 60.0)
			var txt := "GESTO %s slot %d | px/s por quadro (soltou em |): " % [speed[0], slot]
			for i in v.size(): txt += ("| " if i == 2 else "") + "%d@%d " % [v[i].length(), rad_to_deg(v[i].angle())]
			txt += " corpo %.2f->%.2f bend %.2f->%.2f" % [rows[cut - 1]["corpo"][1], rows[cut]["corpo"][1], rows[cut - 1]["bend"], rows[cut]["bend"]]
			print(txt)
			for i in 40: await process_frame
			for f in [game.field, game.extra]:
				for s in 3:
					if f[0][s] != null: f[0][s].queue_free(); f[0][s] = null
			game.extra_used = false
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); quit()
