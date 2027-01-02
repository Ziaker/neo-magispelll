class_name SoundNames
extends RefCounted
## O nome de cada clipe do jogo na Lista de sons (sound_list.gd), por assunto. Os sons das magias do Mago e do Anjo saem sozinhos de
## Tune.OWN. Um teste confere que nenhum clipe fica de fora.

const CARDS := [["Cartas", [["card-deal", "Comprar cartas"], ["card-flip", "Virar carta"], ["card-throw", "Lançar carta"], ["card-land-light", "Pouso leve"],
			["card-land-heavy", "Pouso forte"], ["card-discard", "Descartar carta"], ["card-return", "Voltar para a mão"], ["card-play", "Batida de carta"],
			["card-shatter", "Carta se quebra"]]]]
const FIGHT := [["Luta", [["pair-snap", "Reforço encaixa"], ["combat-anticipate", "Preparo do golpe"], ["combat-clash", "Choque das cartas"], ["combat-tie", "Empate"],
			["combat-win-light", "Batida fraca"], ["combat-win-mid", "Batida média"], ["combat-win-heavy", "Batida forte"], ["combat-win", "Batida com brilho"],
			["life-hit", "Perder vida"], ["besta-k", "Pancada"]]],
		["Fim da partida", [["victory", "Vitória"], ["defeat", "Derrota"]]]]
const SCREEN := [["Partida", [["phase-change", "Troca de fase"], ["spell-announce", "Anúncio de magia"], ["reaction-alert", "Aviso de reação"], ["seal-stamp", "Selo"], ["ui-ready", "Pronto"]]],
		["Botões e menus", [["ui-tap", "Toque em botão"], ["ui-toggle", "Trocar opção"], ["ui-equip", "Equipar estilo"], ["ui-wheel-tick", "Giro da Roda"], ["inspect-open", "Ler carta"]]]]
## Da Besta e do Mosqueteiro: [magia, estilo, comeco do arquivo, partes]. O clipe usado por mais de um efeito fica no primeiro.
const BEAST := [["Recuperação Selvagem", "Rasgo", "besta-", ["rasga", "cova", "corre", "sobe", "fecha"]],
		["Troca Predatória", "Pele", "besta-", ["garrada", "corta", "engole", "dentro0", "dentro1", "dentro2", "solta", "bate"]],
		["Troca Predatória", "Emboscada", "besta-", ["mergulha", "cava", "abre", "prende", "salta", "cospe"]],
		["Troca Predatória", "Briga", "besta-", ["choque", "golpe0", "golpe1", "golpe2", "golpe3", "golpe4", "golpe5"]],
		["Roubo Brutal", "Naco", "besta-", ["risca", "agarra", "puxa0", "puxa1", "arranca", "gira", "crava"]],
		["Fúria Selvagem", "Cisão", "besta-", ["racha", "parte0", "parte1", "separa", "cresce", "junta", "marca"]],
		["Fúria Selvagem", "Rugido", "besta-", ["pulso0", "pulso1", "ruge", "morde"]],
		["Fúria Sanguinária", "Serra", "besta-", ["seis0", "seis1", "seis2", "disco", "ida0", "volta0", "ida1", "volta1", "leva0", "leva1", "leva2",
			"fatia0", "fatia1", "fatia2", "fatia3", "acende", "pousa0", "pousa1"]],
		["Fúria Sanguinária", "Rasgo", "besta-", ["unha0", "unha1", "tiras0", "tiras1", "tiras2"]]]
const MUSKETEER := [["Tiro de Cobertura", "", "mosqueteiro-", ["tiro", "quique0", "quique1", "quique2", "quique3", "fura", "vaga0", "vaga1"]],
		["Rajada Reveladora", "", "mosqueteiro-", ["rajada0", "rajada1", "rajada2"]],
		["Tiro Certeiro", "", "mosqueteiro-", ["certeiro", "certeiro-bate", "certeiro-quina"]],
		["Recarga Rápida", "", "mosqueteiro-recarga-", ["abre", "vai0", "conta0", "conta1", "conta2", "conta3", "conta4", "conta5", "bate"]],
		["Munição Extra", "", "mosqueteiro-extra-", ["sobe", "vai0", "vai1", "vai2", "bate", "pousa", "conta0", "conta1", "conta2", "conta3", "conta4",
			"conta5", "conta6", "conta7", "conta8", "conta9"]]]
const SPELLS := [["Revelação Forçada", "Substituição Arcana", "Destruição de Reforço", "Ilusão Arcana", "Visão Arcana"], [],
		["Bênção Divina", "Visão Celestial", "Reforço Angelical", "Proteção Divina", "Bênção Eterna"]]
const TABS := ["Cartas", "Luta", "Tela", "Mago", "Besta", "Anjo", "Mosqueteiro"]
## O que acontece na tela em cada clipe de magia; o numero no fim do arquivo vira a ordem dele.
const WORDS := {"abre": "Abre", "acende": "Acende", "agarra": "Agarra", "amassa": "Amassa", "ampara": "Ampara", "anel": "Anel", "apaga": "Apaga", "aperta": "Aperta",
	"argola": "Argola", "arranca": "Arranca", "arrebenta": "Arrebenta", "asas": "Asas", "aureola": "Auréola", "balanca": "Balança", "bate": "Bate", "brota": "Brota",
	"cava": "Cava", "certeiro": "Disparo", "choque": "Choque", "clarao": "Clarão", "conta": "Contagem", "corre": "Corre", "corta": "Corta", "cospe": "Cospe",
	"cova": "Cova", "crava": "Crava", "cresce": "Cresce", "decola": "Decola", "dentro": "Por dentro", "desce": "Desce", "disco": "Disco", "engole": "Engole",
	"ergue": "Ergue", "estoura": "Estoura", "explode": "Explode", "fatia": "Fatia", "fecha": "Fecha", "feixe": "Feixe", "fios": "Fios", "fura": "Fura",
	"garrada": "Garrada", "gira": "Gira", "golpe": "Golpe", "guarda": "Guarda", "ida": "Ida", "iguala": "Iguala", "junta": "Junta", "leva": "Leva", "linha": "Linha",
	"mao": "Mão", "marca": "Marca", "mergulha": "Mergulha", "morde": "Morde", "naipe": "Naipe", "numero": "Número", "olha": "Olha", "parte": "Parte",
	"pedacos": "Pedaços", "plana": "Plana", "pousa": "Pousa", "prende": "Prende", "pulo": "Pulo", "pulso": "Pulso", "puxa": "Puxa", "quebra": "Quebra",
	"queda": "Queda", "quina": "Beirada da mesa", "quique": "Quique", "racha": "Racha", "rajada": "Rajada", "rasga": "Rasga", "recolhe": "Recolhe", "revela": "Revela",
	"risca": "Risca", "roda": "Roda", "ruge": "Ruge", "runas": "Runas", "salta": "Salta", "seis": "Seis", "selo": "Selo", "separa": "Separa", "sobe": "Sobe",
	"sol": "Sol", "solta": "Solta", "tiras": "Tiras", "tiro": "Tiro", "torce": "Torce", "traco": "Traço", "tres": "Três cartas", "troca": "Troca", "unha": "Unha",
	"vaga": "Bala perdida", "vai": "Vai", "varre": "Varre", "vira": "Vira", "voam": "Voam", "volta": "Volta"}


## As secoes de uma aba: [titulo, [[clipe, nome], ...]].
static func of(tab: int) -> Array:
	match tab:
		0: return _said(CARDS) + [_takes()]
		1: return _said(FIGHT)
		2: return _said(SCREEN)
		3: return _tuned(0)
		4: return _parts(BEAST)
		5: return _tuned(2)
	return _parts(MUSKETEER)


## Cada gravacao das acoes com a carta, para ouvir e desligar uma a uma.
static func _takes() -> Array:
	var out := []
	for row: Array in CARDS[0][1]:
		for i in Fx.TAKES.get(row[0], []).size():
			out.append([row[0] + str(i), "%s %d" % [Lang.say(row[1]), i + 1]])
	return [Lang.say("Gravações das cartas"), out]


static func _said(rows: Array) -> Array:
	return rows.map(func(s: Array) -> Array: return [Lang.say(s[0]), s[1].map(func(r: Array) -> Array: return [r[0], Lang.say(r[1])])])


static func _parts(rows: Array) -> Array:
	return rows.map(func(s: Array) -> Array: return [_title(s[0], s[1]), s[3].map(func(p: String) -> Array: return [s[2] + p, word(p)])])


static func _tuned(hero: int) -> Array:
	var out := []
	for kind in 5:
		var own: Array = Tune.OWN[hero][kind]
		for style: Array in own[1]:
			var names: Array = Tune.TIMES.data[own[0]][style[1]].keys()
			out.append([_title(SPELLS[hero][kind], style[0]), names.map(func(n: String) -> Array: return ["%s-%s-%s" % [own[0], style[1], n], word(n)])])
	return out


static func _title(spell: String, style: String) -> String:
	return Lang.say(spell) if style == "" else "%s · %s" % [Lang.say(spell), Lang.say(style)]


static func word(part: String) -> String:
	var bare := part.get_slice("-", part.get_slice_count("-") - 1)
	var digits := bare.lstrip("abcdefghijklmnopqrstuvwxyz")
	var said := Lang.say(WORDS[bare.trim_suffix(digits)])
	if digits == "":
		return said
	return "%s %d" % [said, int(digits) + (0 if bare.begins_with("pulo") else 1)]   # so os pulos ja contam a partir do 1
