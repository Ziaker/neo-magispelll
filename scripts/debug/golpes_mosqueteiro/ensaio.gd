extends RefCounted
## Arnes do prototipo do golpe do Mosqueteiro: troca so nesta cena o desenho do golpe da partida pelo das ideias e tira uma vida.
## de=1 (rival=3): ele usa e cai em voce. de=0: voce joga com ele e cai no oponente. ultima=1: a ultima vida.

const Ideas := preload("res://scripts/debug/golpes_mosqueteiro/golpes.gd")


func run(demo: Demo) -> void:
	var g: Node3D = demo.game
	var which: String = demo.args.get("golpe", "chumbo")
	var last := demo.args.has("ultima")
	var side := 0 if demo.args.get("de", "1") == "1" else 1
	var ideas := Ideas.new()
	ideas.setup(Rect2())
	ideas.visible = false
	ideas.rig = g.rig
	ideas.enemy = g.enemy
	ideas.fx = g.fx
	ideas.arena = g.arena
	ideas.hit.connect(g._on_wound)
	g.wound.add_sibling(ideas)
	g.wound = ideas
	g._arrange()
	g.phase = g.Phase.BUSY
	g.l_phase.text = "%s%s" % [Ideas.NAMED[which], ": última" if last else ""]
	if last:
		g.lives[side] = 1
	g._sync()
	await demo.wait(0.6)
	demo.mark("golpe")
	# O mesmo caminho de _lose_life(), com o tiro saindo no clarao do gesto Atacar.
	g._face(true)
	await g.fx.wait(0.14)
	g._real_loss = true
	if side == 0:
		var blow: Array = g.enemy.blow(0)
		g.enemy.act(blow[0])
		await g.fx.wait(blow[1])
	await ideas.play(0, side, last, which)
	g._face(true)
	if not (last and await g.enemy.finale(side)):
		await g.fx.wait(1.5 if last else 0.25)
	if g.lives[side] != (0 if last else 2):
		push_error("CONFERE: a vida nao saiu: %s" % [g.lives])
	demo.mark("fim")
	await demo.wait(0.4)
	demo.get_tree().quit()
