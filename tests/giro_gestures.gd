extends SceneTree
## Joga muitos gestos na tela de verdade com o Giro e guarda cada quadro, do arraste ao pouso, para o Motion Lens.
##
## godot --headless --path . --fixed-fps 60 --script res://tests/giro_gestures.gd -- saida.json [part=0/2] [only=nome]
## Termina com erro se uma carta nao parar na pose exata do slot.

const DIRS := {"cima": -90.0, "diag_e": -125.0, "diag_d": -55.0, "lado_e": -155.0, "lado_d": -25.0}
const SPEEDS := {"fraco": 700.0, "medio": 1700.0, "forte": 3500.0}

var game: Node3D
var out := {}
var bad := 0
var fps := 60.0


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var part := [0, 1]
	var only := ""
	for a in args:
		if a.begins_with("part="):
			part = [int(a.get_slice("=", 1).get_slice("/", 0)), int(a.get_slice("/", 1))]
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
		elif a.begins_with("fps="):
			fps = float(a.get_slice("=", 1))
	for i in 3:
		await process_frame
	game = current_scene
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.script_ranks = {"hold": true, "hand": [1, 2, 3, 4, 5, 6, 7, 8]}
	while game.phase != game.Phase.STRATEGY:
		await process_frame
	game.pick_versions(1, 1)
	var cases := _cases()
	var n := 0
	for name: String in cases:
		n += 1
		if (only != "" and not name.contains(only)) or n % int(part[1]) != int(part[0]):
			continue
		await _play(name, cases[name])
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("%d gestos, %d com pouso errado" % [out.size(), bad])
	quit(1 if bad > 0 or out.is_empty() else 0)


## Cada caso: carta da mao, por onde o dedo passa (instante, ponto relativo a carta ou absoluto) e se e reforco ou revelada.
func _cases() -> Dictionary:
	var all := {}
	for card in [0, 3, 7]:
		for slot in 3:
			all["parado_m%d_s%d" % [card, slot]] = {"card": card, "slot": slot, "hold": 0.4}
			all["puxa_e_para_m%d_s%d" % [card, slot]] = {"card": card, "slot": slot, "time": 0.12, "hold": 0.3}
			all["largado_no_slot_m%d_s%d" % [card, slot]] = {"card": card, "slot": slot, "time": 0.25, "hold": 0.0}
		for d in DIRS:
			for s in SPEEDS:
				all["%s_%s_m%d" % [s, d, card]] = {"card": card, "dir": DIRS[d], "speed": SPEEDS[s]}
				if s == "forte":
					all["vira_no_fim_%s_m%d" % [d, card]] = {"card": card, "dir": DIRS[d], "speed": SPEEDS[s], "turn": true}
		all["toque_m%d" % card] = {"card": card, "slot": 1, "tap": true}
	for slot in 3:
		all["reforco_s%d" % slot] = {"card": 3, "slot": slot, "time": 0.2, "hold": 0.0, "under": true}
		all["revelada_s%d" % slot] = {"card": 7, "slot": slot, "time": 0.2, "hold": 0.0, "open": true}
	return all


func _play(name: String, info: Dictionary) -> void:
	Demo.refill(game, [1, 2, 3, 4, 5, 6, 7, 8])
	for i in roundi(0.8 * fps):
		await process_frame
	var c: Card = game.hand[info["card"]]
	c.revealed = info.get("open", false)
	if info.get("under", false):
		var base: Card = game.hand[4]
		game._try_place(base, info["slot"])
		while game._flying > 0:
			await process_frame
		for i in roundi(0.5 * fps):
			await process_frame
	var from: Vector2 = game.rig.unproject_position(c.global_transform * Vector3(-0.22, 0.25, 0))
	var rows := []
	var finger := from
	game.press(finger)
	if info.get("tap", false):
		game.release(finger)
		for i in roundi(0.3 * fps):
			await process_frame
			rows.append(_row(c, finger, false, rows.size()))
		finger = game.rig.unproject_position(Arena.slot_pos(0, info["slot"]))
		game.press(finger)
	else:
		var path := func(t: float) -> Vector2:
			if info.has("slot"):
				var goal: Vector2 = game.rig.unproject_position(Arena.slot_pos(0, info["slot"]))
				return from.lerp(goal, smoothstep(0.0, info.get("time", 0.5), t))
			var along := Vector2.from_angle(deg_to_rad(info["dir"])) * float(info["speed"])
			if info.get("turn", false) and t > 0.12:
				return from + along * 0.12 + Vector2(-along.x - signf(along.x + 0.1) * 1500.0, along.y) * (t - 0.12)
			return from + along * t
		var last: float = info.get("time", 0.5) + info["hold"] if info.has("slot") else 0.18 if info.get("turn", false) else 420.0 / info["speed"] if info["speed"] < 3000.0 else 0.13
		for i in range(1, maxi(roundi(last * fps), 2) + 1):
			await process_frame
			finger = path.call(i / fps)
			game.drag(finger)
			rows.append(_row(c, finger, false, rows.size()))
		await process_frame
		rows.append(_row(c, finger, false, rows.size()))
		# O ultimo quadro do arraste e o estado em que ela esta sendo solta.
		game.release(finger)
	if c in game.hand:
		print("%s: voltou para a mao" % name)
		return
	var slot := -1
	var sideways := false
	for s in 3:
		if game.field[0][s] == c or game.extra[0][s] == c:
			slot = s
			sideways = game.extra[0][s] == c
	await process_frame
	while game._flying > 0:
		rows.append(_row(c, finger, true, rows.size()))
		await process_frame
	rows.append(_row(c, finger, true, rows.size()))
	var goal: Transform3D = game.slot_xf(0, slot, sideways, c.revealed)
	var off := c.global_position.distance_to(goal.origin)
	var twist := rad_to_deg(c.global_basis.get_rotation_quaternion().angle_to(goal.basis.get_rotation_quaternion()))
	if off > 0.001 or twist > 0.1 or absf(c.global_basis.x.length() - goal.basis.x.length()) > 0.001 or not c.body.scale.is_equal_approx(Vector3.ONE) or absf(c.bend()) > 0.0001:
		bad += 1
		print("%s: parou a %.4f m e %.3f graus do slot" % [name, off, twist])
	out["%s_%d" % [name, slot]] = rows


## Pose do lado que se ve: no voo de uma carta oculta, e o verso.
func _row(c: Card, finger: Vector2, flying: bool, i: int) -> Dictionary:
	var b := c.global_basis
	var k := -1.0 if flying and not c.revealed else 1.0
	var px: Vector2 = game.rig.px_from(game.rig.goal, c.global_position)
	return {"t": (i + 1) / fps, "fase": "voo" if flying else "arraste", "dedo": [finger.x, finger.y], "px": [px.x, px.y], "pos": [c.global_position.x, c.global_position.y, c.global_position.z],
		"base": [b.x.x * k, b.x.y * k, b.x.z * k, b.y.x, b.y.y, b.y.z, b.z.x * k, b.z.y * k, b.z.z * k], "corpo": [c.body.scale.x, c.body.scale.y], "bend": c.bend() * k}
