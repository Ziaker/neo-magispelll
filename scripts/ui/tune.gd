class_name Tune
extends Node
## Os sons proprios de uma magia do Mago ou do Anjo: um para cada coisa que acontece na tela, no estilo que o dono dela
## equipou. Os instantes estao em assets/spells/sons.json, em segundos do efeito. Quem gera os sons e os instantes:
## prototypes/audio/magias_mago_anjo/gera.py.

enum {J, Q, K, MONSTER, NUMERAL}
const TIMES: JSON = preload("res://assets/spells/sons.json")
const FILE := "res://assets/sfx/magias/%s-%s-%s.ogg"
const KINDS := ["J", "Q", "K", "Monstro", "Numeral"]
## De cada personagem, na ordem de Kit.HEROES e de KINDS: a magia e os estilos dela, [nome, arquivo]. O primeiro e o de base.
const OWN := [[["mago-j", [["Vidro", "vidro"], ["Pedra rúnica", "pedra"], ["Sussurro", "sussurro"]]],
		["mago-q", [["Tinta", "tinta"], ["Giz e apagador", "giz"], ["Arco", "arco"]]],
		["mago-k", [["Enxame", "enxame"], ["Pavio e pólvora", "polvora"], ["Cordas de arco", "cordas"]]],
		["mago-monstro", [["Marionete", "madeira"], ["Caixinha de música", "caixinha"], ["Violão", "violao"]]],
		["mago-numeral", [["Pálpebra", "palpebra"], ["Taça tibetana", "taca"], ["Astrolábio", "astrolabio"]]]],
	[[], [], [], [], []],
	[["anjo-j", [["Ópera", "opera"]]],
		["anjo-q", [["Ópera", "opera"], ["Asas e coro", "asas"]]],
		["anjo-k", [["Asas de pássaro", "asas"]]],
		["anjo-monstro", [["Sinos de igreja", "sinos"]]],
		["anjo-numeral", [["Coro de vozes", "coro"]]]],
	[[], [], [], [], []]]

static var _kept := {}           ## arquivo -> som ja lido do disco

var fx: Fx
var at := {}                     ## som -> instante
var _sounds := {}
var _file := ""                ## o comeco do nome dos clipes: "mago-j-vidro-"
var _left: Array = []            ## o que ainda vai tocar sozinho
var _playing: Array[AudioStreamPlayer] = []
var _t := 0.0


## O som da magia "kind" deste personagem, ja carregado; nulo se ela ainda nao tem som proprio.
static func of(out: Fx, hero: int, kind: int, style: int) -> Tune:
	var own: Array = OWN[hero][kind]
	if own.is_empty():
		return null
	var it := Tune.new()
	it.fx = out
	var file: String = own[1][clampi(style, 0, own[1].size() - 1)][1]
	it._file = "%s-%s-" % [own[0], file]
	it.at = TIMES.data[own[0]][file]
	for name: String in it.at:
		it._sounds[name] = sound(FILE % [own[0], file, name])
	out.add_child(it)
	it.set_process(false)  # depois de entrar na arvore, que religa o _process
	return it


static func sound(path: String) -> AudioStream:
	if not _kept.has(path):
		_kept[path] = load(path)
	return _kept[path]


## Os arquivos das cinco magias dele nos estilos equipados, para quem quiser le-los antes da hora.
static func files(hero: int, styles: Array) -> Array[String]:
	var out: Array[String] = []
	for kind in OWN[hero].size():
		var own: Array = OWN[hero][kind]
		if own.is_empty():
			continue
		var file: String = own[1][clampi(styles[kind], 0, own[1].size() - 1)][1]
		for name: String in TIMES.data[own[0]][file]:
			out.append(FILE % [own[0], file, name])
	return out


## Comeca junto com o efeito. "skip" = o que desta vez nao acontece na tela.
func start(skip: Array = []) -> void:
	_left = at.keys().filter(func(n: String) -> bool: return not n in skip)
	_left.sort_custom(func(a: String, b: String) -> bool: return at[a] < at[b])
	while not _left.is_empty() and at[_left[0]] < 0.0:  # o crescendo vinha de antes do efeito: entra ja no meio dele
		say(_left[0], -at[_left[0]])
		_left.pop_front()
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	while not _left.is_empty() and _t >= at[_left[0]]:
		say(_left.pop_front())
	if _left.is_empty():
		queue_free()


func say(name: String, from := 0.0) -> AudioStreamPlayer:
	if _file + name in Prefs.hushed:
		return null
	var p := fx.play(_sounds[name], 1.0, 0.0, from)
	if p != null:
		_playing.append(p)
	return p


## Outra escolha interrompeu a magia: o que esta soando some.
func cut() -> void:
	for p: Variant in _playing:
		if is_instance_valid(p):
			fade(p)
	queue_free()


static func fade(p: AudioStreamPlayer) -> void:
	p.create_tween().tween_property(p, "volume_db", -50.0, 0.12).finished.connect(p.queue_free)
