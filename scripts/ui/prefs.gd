class_name Prefs
extends RefCounted
## O que o jogador escolhe para o aparelho dele, em qualquer partida: idioma, som, vibracao, efeitos e desempenho.
## As opcoes da partida continuam em main.gd (SAVED).

const FILE := "user://geral.cfg"
const KEYS := ["language", "volume", "sound", "vibration", "shake", "flash", "particles", "frames", "quality", "hushed"]
const FRAMES := [30, 60]
const QUALITY := [[0.60, Viewport.MSAA_DISABLED], [0.80, Viewport.MSAA_2X], [1.0, Viewport.MSAA_4X]]  ## escala da mesa e serrilhado; a interface fica sempre inteira
const BUS := "Efeitos"           ## a musica, quando existir, tera a dela

static var language := 0         ## na ordem de Lang.CODES
static var volume := 1.0
static var sound := true
static var vibration := true     ## so guarda a escolha: por ora o celular nao vibra em momento nenhum
static var shake := true
static var flash := true
static var particles := true
static var frames := 1           ## indice em FRAMES
static var quality := 2          ## indice em QUALITY
static var hushed := []          ## os clipes que o jogador desligou na Lista de sons
static var _dirty := false       ## ha escolha que ainda nao foi para o arquivo
static var _keeps := false       ## os roteiros de debug nao leem nem gravam as escolhas do jogador


## "saves" falso e o debug: tudo de fabrica, em portugues.
static func start(saves: bool, screen: Viewport, forced := "") -> void:
	_keeps = saves
	if saves:
		language = Lang.from_device()
		quality = first_quality(OS.has_feature)
		var file := ConfigFile.new()
		if file.load(FILE) == OK:
			for key: String in KEYS:
				var v: Variant = file.get_value("geral", key, _get_one(key))
				if typeof(v) == typeof(_get_one(key)):  # um arquivo estragado nao impede o jogo de abrir
					_put(key, v)
		language = clampi(language, 0, Lang.CODES.size() - 1)
		volume = clampf(volume, 0.0, 1.0)
		frames = clampi(frames, 0, FRAMES.size() - 1)
		quality = clampi(quality, 0, QUALITY.size() - 1)
	if forced != "":
		language = maxi(0, Lang.CODES.find(forced))
	apply(screen)


## Antes de o jogador escolher: Media no celular, Alta no computador.
static func first_quality(has: Callable) -> int:
	return 1 if ["mobile", "web_android", "web_ios"].any(has) else 2


static func change(key: String, value: Variant, screen: Viewport) -> void:
	_put(key, value)
	_dirty = true
	if key == "volume":  # a regua muda dezenas de vezes por segundo: o arquivo espera o dedo soltar
		_hear()
		return
	apply(screen)
	save()


## Grava o que mudou e ainda nao foi gravado.
static func save() -> void:
	if not _dirty or not _keeps:
		return
	_dirty = false
	var file := ConfigFile.new()
	for k: String in KEYS:
		file.set_value("geral", k, _get_one(k))
	file.save(FILE)


## Liga ou desliga um clipe.
static func hush(clip: String, on: bool, screen: Viewport) -> void:
	var now := hushed.filter(func(c: Variant) -> bool: return c != clip)
	change("hushed", now + [clip] if on else now, screen)


static func value(key: String) -> Variant:
	return _get_one(key)


static func _hear() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		bus = AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, BUS)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(bus, not sound or volume <= 0.0)


static func apply(screen: Viewport) -> void:
	Lang.use(language)
	_hear()
	screen.scaling_3d_scale = QUALITY[quality][0]
	screen.msaa_3d = QUALITY[quality][1]
	if _keeps:  # um limite de quadros so atrasaria os testes
		Engine.max_fps = FRAMES[frames]


static func _get_one(key: String) -> Variant:
	return (Prefs as GDScript).get(key)


static func _put(key: String, v: Variant) -> void:
	(Prefs as GDScript).set(key, v)
