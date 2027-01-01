extends Node
# tira a planta da tela: posicoes de tudo e tres imagens (tudo, so a interface, so os textos da mesa)
func _ready() -> void:
	process_priority = 1000
	go()
func snap(n: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://debug/out/maq_%s.png" % n)
func xf(t: Transform3D) -> Array:
	var o := []
	for v in [t.basis.x, t.basis.y, t.basis.z, t.origin]: o.append_array([v.x, v.y, v.z])
	return o
func go() -> void:
	RenderingServer.render_loop_enabled = false
	var g: Node
	while true:
		await get_tree().process_frame
		g = get_tree().current_scene
		if g != null and g.get("field") != null and g.field[0][1] != null and g.field[0][1].is_in_group("field") and g.field[1][1] != null: break
	await get_tree().create_timer(.25).timeout
	for n in get_tree().root.find_children("*", "", true, false):
		if n.get_script() != null and n.get_script().resource_path.ends_with("ensaio_mesa.gd"):
			n.reveal(1, 0)
	await get_tree().create_timer(.45).timeout
	g.enemy.appear(false)
	g.enemy.visible = false
	get_tree().paused = true
	RenderingServer.render_loop_enabled = true
	await snap("tudo")
	var out := {"cam": xf(g.rig.global_transform), "fov": g.rig.fov, "cards": [], "plates": [], "ties": []}
	for c: Card in get_tree().get_nodes_in_group("cards"):
		if c.is_visible_in_tree():
			var m := c._mats[0]; var v := c._mats[1]
			var cell: Vector2 = m.get_shader_parameter("cell"); var bk: Vector2 = v.get_shader_parameter("cell")
			var ink: Color = m.get_shader_parameter("ink")
			out.cards.append({"xf": xf(c.body.global_transform), "cell": [cell.x, cell.y], "back": [bk.x, bk.y], "side": c.side, "onde": "mao" if c in g.hand else "dele" if c in g.foe_hand else "campo", "front": c.front, "ink": ink.to_html(), "concealed": c.concealed, "rank": c.rank})
	for p in g.find_children("*", "", true, false):
		if p is Plate and not p is Ties and p.is_visible_in_tree() and p.modulate.a > .05:
			var r: Rect2 = p.get_global_rect()
			out.plates.append({"r": [r.position.x, r.position.y, r.size.x, r.size.y], "text": p.text, "cor": p.color.to_html(), "button": p.button, "enabled": p.enabled, "player": p.player, "cls": p.get_script().resource_path})
		if p is MultiMeshInstance3D or (p is MeshInstance3D and p.is_visible_in_tree() and not p is TableText): pass
	out["half"] = [Arena.HALF.x, Arena.HALF.y]; out["deck"] = xf(Transform3D(Basis(), Arena.DECK)); out["grave"] = xf(Transform3D(Basis(), Arena.GRAVE)); out["m0"] = xf(Transform3D(Basis(), Arena.monster_pos(0))); out["m1"] = xf(Transform3D(Basis(), Arena.monster_pos(1)))
	FileAccess.open("res://debug/out/maq.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	g.ui.visible = false
	for c: Node3D in get_tree().get_nodes_in_group("cards"): c.visible = false
	g.arena.visible = false
	await snap("textos")
	g.ui.visible = true
	for c in g.get_children(): if c is Node3D: c.visible = false
	await snap("ui")
	get_tree().quit()
