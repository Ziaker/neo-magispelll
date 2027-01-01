class_name Sniper
extends Ricochet
## O Tiro Certeiro do Mosqueteiro: uma bala so, que volta. Atravessa a carta uma vez por carta contada, quicando nas beiradas da
## mesa, e o numero sobe a cada passagem. Quem fica na carta depois e a Scar. Nos dois sentidos.

const STAND := Vector2(540, 1255)      ## onde a sua magia fica para atirar
const FLIGHT := 0.06                   ## da boca a carta
const LAP := 0.22                      ## de uma passagem a outra
const LONG := 1.10                     ## com muitas cartas contadas as voltas encurtam para caber nisto

var count := 1
var _shot := 1.58
var _lap := LAP
var _line: Array = []
var _scar: Scar


func snipe(main: Node3D, magic: Card, target: Card, counted: int) -> void:
	spell = magic
	prey = target
	count = counted  # com zero as regras nao poem marcador: nao ha tiro, furo nem numero
	home_spell = magic.global_transform
	home_prey = target.global_transform
	magic.front = ABOVE
	main._held[magic] = self
	main._held[target] = self
	target.param("prey", Color(Kit.hot(magic.side, 0.15), 1.0) if count > 0 else Color(0, 0, 0, 0))
	_shot = 1.15 if magic.side == 0 else 1.58
	_lap = minf(LAP, LONG / maxi(count - 1, 1))
	if count > 0:
		_scar = Scar.of(main, target, magic.side)
	await _open(main, magic.side, _laps(PLANS.data["certeiro_seu" if magic.side == 0 else "certeiro"]))


## O plano tem tres passagens: as do meio se repetem, ou somem, ate dar uma por carta contada.
func _laps(base: Dictionary) -> Dictionary:
	if count == 0:
		return base
	var hit := _shot + FLIGHT
	var out := {"gesto": base.gesto, "fim": base.fim + _lap * (count - 1) - LAP * 2.0, "pecas": {"J": base.pecas.J, "B": [], "T": [], "N": []}}
	for q in int(ceil(out.fim * 60.0)) + 2:
		var now := q / 60.0
		var lap := clampi(int((now - hit) / _lap), 0, count - 1)
		var from := 2 if lap == count - 1 else lap % 2
		var then := now if now < hit else hit + from * LAP + (now - hit - lap * _lap) * (LAP / _lap if from < 2 else 1.0)
		for name: String in ["B", "T", "N"]:
			var rows: Array = base.pecas[name]
			var row: Array = rows[mini(roundi(then * 60.0), rows.size() - 1)].duplicate()
			if name == "B" and now >= hit:
				row[2] += 2.0 * (lap - from)
			out.pecas[name].append(row)
	return out


## O tiro e gravado; cada beirada da mesa sobe um pouco o tom.
func _own(part: String) -> bool:
	if part == "tiro":
		fx.sfx("mosqueteiro-certeiro", 1.0, 0.0)
	else:
		var edge := _done.keys().filter(func(k: String) -> bool: return k.begins_with("quina")).size()
		fx.sfx("mosqueteiro-certeiro-quina", 0.95 + 0.1 * mini(edge, 4), 0.0)
	return true


func gesture() -> void:
	if side == 1:
		game.enemy.cast("magic_k")


func lingers() -> bool:
	return false


func step() -> void:
	_arm()
	if count == 0:
		if side == 1 and once("recolhe", _shot - 0.10):
			game.enemy.drop_cast("magic_k")
		if once("assenta", _shot):
			game._held.erase(prey)
		return
	var v := piece("T")
	if not _done.has("assenta"):
		prey.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(v[5])) * home_prey.basis * Basis.from_scale(Vector3.ONE * v[3]),
				home_prey.origin + Vector3(0, v[1], -Arena.toward(side) * v[0] * 0.5))
	if once("tiro", _shot):
		_aim()
		bang(_line[0], _line[1])
	if not _line.is_empty():
		shot("B", _line)
	for i in count:
		var when := _shot + FLIGHT + _lap * i
		if once("bate%d" % i, when):
			_strike(i)
		if i < count - 1 and not _line.is_empty():
			ping("quina%d" % i, when + _lap * 0.5, _line[i * 2 + 2])
	_scar.pop = piece("N")[3] if t >= _shot + FLIGHT else 1.0
	if once("assenta", _shot + FLIGHT + _lap * (count - 1) + 0.42):
		prey.global_transform = home_prey
		_scar.pop = 1.0
		game._held.erase(prey)


## O caminho inteiro: a boca, e entao a carta e uma beirada da mesa, uma de cada lado.
func _aim() -> void:
	var z := home_prey.origin.z * Arena.toward(side)
	_line = [muzzle(Vector3.ZERO) if side == 1 else spell.global_transform * Vector3(0, 0.74, 0)]
	for i in count:
		_line.append(_scar.aim(i))
		if i < count - 1 and not _line.is_empty():
			var right := i % 2 == 0
			_line.append(table(2.42 if right else -2.42, z + (0.5 if right else -0.4)))


func _strike(i: int) -> void:
	var at: Vector3 = _line[i * 2 + 1]
	var big := 0.95 + 0.2 * mini(i, 2)
	prey.param("prey", Color(0, 0, 0, 0))
	prey.tween_param("flash", 0.9, 0.0, 0.14)
	_scar.bore(at + prey.global_position - home_prey.origin)
	rig.shake(0.05, 0.14)
	fx.sfx("mosqueteiro-certeiro-bate", 1.0 + 0.1 * mini(i, 4), 0.0)
	fx.burst(at, wide(95.0 * big, depth(at)), Kit.hot(side, 0.7), 0.13, false, 8.0, ABOVE)
	motes(at, 8, 70.0 * big, Vector3.UP, ABOVE)


## A sua magia desce para junto da mao, respira e atira. Do lado dele quem atira e o mosquete.
func _arm() -> void:
	if side == 1:
		melt(spell, home_spell, lerpf(1.08, 0.5, smoothstep(0.14, 0.40, t)))
		if once("deita", 0.60):
			lay(spell)
		return
	if not _done.has("deita"):
		var v := piece("J") if count > 0 else piece_at("J", minf(t, _shot - 0.15))  # sem tiro, sem coice
		var down := smoothstep(0.0, 0.36, t)
		var here := px(home_spell.origin).lerp(STAND, down)
		var a := (px(home_prey.origin) - here).normalized()
		var lean := Vector2.UP.angle_to(a) * 0.55 * smoothstep(0.05, 0.40, t) * (1.0 - smoothstep(_shot + 0.25, _shot + 0.5, t))
		spell.global_transform = Transform3D(Basis(rig.goal.basis.z.normalized(), -lean + deg_to_rad(v[5]) * 0.4) * home_spell.basis * Basis.from_scale(Vector3.ONE * v[3] * lerpf(1.0, 0.78, down)),
				spot(here + Vector2.UP.rotated(lean) * v[1] * 75.0, depth(home_spell.origin)))
		spell.param("glow", lerpf(0.35, 0.9, smoothstep(0.0, _shot, t)))
	fade(_shot + 0.50)
