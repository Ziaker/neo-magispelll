class_name Lang
extends RefCounted
## Os idiomas do jogo. O texto em portugues, como esta no codigo, e a chave; aqui mora o ingles dele.
## Label e Label3D se traduzem sozinhos; quem desenha a propria letra, ou monta a frase, passa por say().
## Texto novo na tela pede uma linha nova aqui.

const CODES := ["pt", "en"]
const NAMES := ["Português", "English"]   ## cada um no proprio idioma, para quem se perdeu achar o seu

const EN := {
	# personagens e o que e so deles
	"Mago": "Mage", "Besta": "Beast", "Anjo": "Angel", "Mosqueteiro": "Musketeer",
	"MAGO": "MAGE", "BESTA": "BEAST", "ANJO": "ANGEL", "MOSQUETEIRO": "MUSKETEER",
	"Revelação Forçada": "Forced Reveal", "Substituição Arcana": "Arcane Swap", "Destruição de Reforço": "Destroy Support",
	"Ilusão Arcana": "Arcane Illusion", "Visão Arcana": "Arcane Vision",
	"Recuperação Selvagem": "Wild Recovery", "Troca Predatória": "Predatory Trade", "Roubo Brutal": "Brutal Theft",
	"Fúria Selvagem": "Wild Fury", "Fúria Sanguinária": "Blood Fury",
	"Bênção Divina": "Divine Blessing", "Visão Celestial": "Celestial Vision", "Reforço Angelical": "Angelic Support",
	"Proteção Divina": "Divine Protection", "Bênção Eterna": "Eternal Blessing",
	"Tiro de Cobertura": "Covering Fire", "Rajada Reveladora": "Revealing Volley", "Tiro Certeiro": "Sure Shot",
	"Recarga Rápida": "Quick Reload", "Munição Infinita": "Infinite Ammo", "Magia Numeral": "Numeral Spell",
	# o que cada magia faz
	"Escolha um slot do oponente que ainda não lutou.": "Choose an opponent's slot that hasn't fought yet.",
	"O reforço dele é destruído.": "Its support is destroyed.",
	"Escolha 1 carta da mão do oponente.": "Choose 1 card in the opponent's hand.",
	"Se estiver oculta, ela é revelada.": "If it is hidden, it is revealed.",
	"Se já estiver revelada, ela é descartada.": "If it is already revealed, it is discarded.",
	"Busque um Ás no baralho.": "Search the deck for an Ace.",
	"Ele vai para a sua mão.": "It goes to your hand.",
	"Neste turno, você pode posicionar": "This turn, you can place",
	"mais uma carta horizontal.": "one more sideways card.",
	"Escolha uma carta oculta do oponente.": "Choose one of the opponent's hidden cards.",
	"Ela fica revelada. Se for J, Q, K ou Coringa, também trancada.": "It is revealed. If it's a J, Q, K or Joker, also locked.",
	"Pegue até 2 numerais do Cemitério.": "Take up to 2 numerals from the Graveyard.",
	"Troque a carta de um slot por uma numeral do Cemitério.": "Swap a slot's card for a numeral from the Graveyard.",
	"A nova entra oculta.": "The new one enters hidden.",
	"A antiga vai para o Cemitério.": "The old one goes to the Graveyard.",
	"Troque uma carta oculta sua": "Swap one of your hidden cards",
	"por uma oculta do oponente.": "for one of the opponent's hidden cards.",
	"Copie o valor de uma carta revelada": "Copy the value of a revealed card",
	"para uma numeral do seu campo.": "onto a numeral on your field.",
	"Descarte 1 carta da mão.": "Discard 1 card from your hand.",
	"Neste turno, cabe mais um reforço.": "This turn, you can place one more support.",
	"Descarte até 3 cartas da mão.": "Discard up to 3 cards from your hand.",
	"Revele até a mesma quantidade do oponente.": "Reveal up to that many of the opponent's.",
	"Neste turno, o próximo J ou Q": "This turn, your next J or Q",
	"descarta da mão do oponente, às cegas.": "discards from the opponent's hand, blindly.",
	"Uma carta do campo do oponente perde 1 por carta": "A card on the opponent's field loses 1 for each card",
	"que suas magias descartaram neste turno e no anterior.": "your spells discarded this turn and the last.",
	"Escolha um slot seu.": "Choose one of your slots.",
	"Neste turno, as magias do oponente não podem mirá-lo.": "This turn, the opponent's spells can't target it.",
	"Escolha uma carta do seu campo.": "Choose a card on your field.",
	"O valor dela dobra neste turno.": "Its value doubles this turn.",
	"Troque a carta de um slot por uma numeral.": "Swap a slot's card for a numeral.",
	"A nova entra revelada.": "The new one enters revealed.",
	"A antiga volta para a mão do dono do slot.": "The old one returns to the slot owner's hand.",
	# a sua mao
	"Arrumar": "Sort", "resta %d no baralho": "%d left in the deck", "restam %d no baralho": "%d left in the deck",
	# as magias, contadas pelas cartas
	"Revela a mão do oponente. No turno seguinte, o que ele comprar também chega revelado.": "Reveals the opponent's hand. Next turn, the cards they draw also arrive revealed.",
	"O oponente descarta a mão e compra outra. Até o fim do turno seguinte, as numerais acima de 6 dele são descartadas.": "The opponent discards their hand and draws a new one. Until the end of next turn, their numerals above 6 are discarded.",
	"Seu limite de mão aumenta em 1 até o fim da partida.": "Your hand limit goes up by 1 for the rest of the match.",
	"No turno seguinte, seu limite de mão aumenta em 1 por carta que suas magias descartaram nos últimos 3 turnos.": "Next turn, your hand limit goes up by 1 for each card your spells discarded in the last 3 turns.",
	"O campo do oponente volta para a mão dele, e o Combate é pulado.": "The opponent's field returns to their hand, and Combat is skipped.",
	"Estratégia ou Combate": "Strategy or Combat", "carta %s": "card %s", "três 3": "three 3s", "três 6": "three 6s", "três 9": "three 9s",
	"Dá para usar agora": "You can use it now", "Você tem %d das 3": "You have %d of the 3", "Só com o seu campo vazio": "Only with your field empty",
	"A outra ainda está valendo": "The last one is still in effect", "Já gastou os 3 usos": "All 3 charges used", "Já usou neste turno": "Already used this turn",
	"Só na Estratégia e no Combate": "Only in Strategy and Combat", "Sem alvo agora": "No target now", "Sem Coringa": "No Joker",
	"Ponha o Coringa na Zona Monstro": "Place the Joker in the Monster Zone", "Sem a carta": "You don't have the card",
	"última": "last", "anulada": "countered", "usada no turno %d": "used on turn %d", "anulada no turno %d": "countered on turn %d",
	"neste turno": "this turn", "a partida toda": "all match", "mais %d turnos": "%d more turns",
	# palavras-chave
	"Revelada": "Revealed", "O oponente também vê esta carta.": "The opponent sees this card too.",
	"Ás Transformado": "Transformed Ace", "Este valor foi copiado de outra carta.": "This value was copied from another card.",
	"Trancada": "Locked", "Esta magia não pode ser ativada até a próxima Compra.": "This card can't be used until the next Draw.",
	"Magias do oponente não podem mirar esta carta.": "The opponent's spells can't target this card.",
	"Fusão": "Fusion", "Nasceu da soma de duas cartas da mão.": "Made by adding two cards from the hand.",
	"O número está em destaque: vale ×3.": "This number is in the spotlight: worth ×3.",
	"O número está em destaque: vale 1.": "This number is in the spotlight: worth 1.",
	"O valor desta carta dobra neste turno.": "This card's value doubles this turn.",
	"Nenhuma palavra-chave à vista": "No keywords in sight", "Mostrar todas": "Show all",
	"Ocultar as que não estão à vista": "Hide the ones not in sight",
	# a partida
	"Turno %d · %s": "Turn %d · %s", "Compra": "Draw", "Estratégia": "Strategy", "Combate": "Combat", "Fim": "End",
	"Opções": "Options", "Glossário": "Glossary", "Fechar": "Close", "Pronto": "Ready", "Pronta": "Ready", "Lutar": "Fight",
	"Esperando": "Waiting", "Devolver": "Take back", "Trocar": "Swap", "Descartar": "Discard", "Usar": "Use",
	"Trancada até a próxima Compra": "Locked until the next Draw", "Toque no baralho para comprar": "Tap the deck to draw",
	"Vale na próxima partida": "Applies to the next match", "Você já está pronto": "You are already ready",
	"Só %d descartes por turno": "Only %d discards per turn", "Carta revelada não se descarta": "Revealed cards can't be discarded",
	"Agora não": "Not now", "Não dá agora": "Can't do that now", "Mão cheia": "Hand is full", "Não dá para comprar agora": "Can't draw now",
	"Só %d reforço%s por turno": "Only %d support%s per turn", "Essa carta não sai mais daí": "That card is staying there",
	"A Zona Monstro já está ocupada": "The Monster Zone is taken", "Este Coringa já gastou os 3 usos": "This Joker has used all 3 charges",
	"%s só uma vez por turno": "%s only once per turn",
	"Escolha o slot": "Choose the slot", "Escolha a carta da mão": "Choose a card from your hand",
	"Escolha a sua numeral": "Choose your numeral", "Escolha a sua carta": "Choose your card",
	"Escolha a carta que entra": "Choose the card to bring in", "Escolha a carta do oponente": "Choose the opponent's card",
	"Escolha o reforço": "Choose the support", "Nenhum reforço para destruir": "No support to destroy",
	"Escolha a carta a revelar": "Choose the card to reveal", "Nada para revelar agora": "Nothing to reveal now",
	"Escolha a carta a descartar": "Choose the card to discard", "Nada para descartar agora": "Nothing to discard now",
	"Nenhuma carta para acertar": "No card to hit", "Escolha a carta copiada": "Choose the card to copy",
	"Nada para copiar agora": "Nothing to copy now", "Nada para dobrar agora": "Nothing to double now",
	"Nada para proteger agora": "Nothing to protect now", "Nada para trocar agora": "Nothing to swap now",
	"Reaja com %s!": "React with %s!", "O oponente pode reagir": "The opponent may react",
	"Empate": "Tie", "%s vence: %d a %d": "%s wins: %d to %d", "%s vence o duelo!": "%s wins the duel!", "%s perde 1 vida": "%s loses 1 life",
	"Esperar": "Wait", "Pular": "Skip",
	# o toque de cada magia
	"Só na Compra": "Only in Draw", "Só na Estratégia": "Only in Strategy", "Só no Combate": "Only in Combat",
	"Falta uma carta oculta de cada lado": "Each side needs a hidden card",
	"Escolha a sua carta e a dele": "Choose your card and theirs", "Arraste a carta para a mesa": "Drag the card to the table",
	"Marque as que ele descarta": "Mark the ones they discard", "Marque as suas e as dele": "Mark yours and theirs",
	"O Cemitério mudou: escolha de novo": "The Graveyard changed: choose again",
	"Pegar": "Take", "Atirar": "Fire", "Descartar %d": "Discard %d", "Agora as que se revelam": "Now the ones to reveal",
	"Arraste para a mesa para usar": "Drag to the table to use", "Nenhuma numeral no Cemitério": "No numerals in the Graveyard",
	"Não há mais Ás para buscar": "No Aces left to find",
	"Pegue até 2 cartas": "Take up to 2 cards", "Mais uma, ou Pegar": "One more, or Take", "Duas escolhidas": "Two chosen",
	"Agora a carta dele": "Now their card", "Agora a sua carta": "Now your card",
	"Primeiro uma carta para descartar": "First, a card to discard", "Essa já está revelada": "That one is already revealed",
	"Só até 3 cartas": "Up to 3 cards only", "Descarte mais uma para revelar mais": "Discard one more to reveal more",
	"Essa não vale agora": "That one doesn't work now",
	# opcoes da partida
	"Perder vida": "Losing a life", "Golpe próprio": "Signature", "Estilhaço": "Shatter", "Coração": "Heart",
	"Reações": "Reactions", "Desligadas": "Off", "Pausa": "Pause", "Não": "Off",
	"Descarte": "Discard", "Tocar": "Tap", "Arrastar": "Drag", "Automática": "Automatic", "Manual": "Manual",
	"Visão": "View", "Alta": "High", "Inclinada": "Tilted", "Baixa": "Low", "Você": "You",
	# a tela de efeitos
	"Contra": "Versus", "Efeitos": "Effects", "Jogar": "Play",
	"Lançamento": "Throw", "Rasante": "Skim", "Giro": "Spin", "Cometa": "Comet",
	"Chegada": "Landing", "Cravar": "Stab", "Onda": "Wave", "Redesenho": "Redraw",
	"Guilhotina": "Guillotine", "Por baixo": "From below", "Fonte": "Font", "Giz": "Chalk",
	"Golpe": "Strike", "Magia": "Spell", "Coringa": "Joker",
	"Bolinha": "Paper ball", "Aviãozinho": "Paper plane", "Apagador": "Eraser", "Arremesso": "Toss",
	"Número": "Number", "Fichas": "Chips", "Vela": "Candle", "Cisão": "Cleave", "Rugido": "Roar",
	"Garra": "Claw", "Auréola": "Halo", "Coluna de luz": "Pillar of light", "Penas": "Feathers", "Círculo arcano": "Arcane circle",
	"Estrela": "Star", "Raio": "Lightning", "Chumbo": "Lead", "Corrente": "Chain", "Picote": "Perforation",
	"Marionete": "Puppet", "Espelho": "Mirror", "Pele": "Pelt", "Emboscada": "Ambush", "Briga": "Brawl",
	# o registro das jogadas
	"Registro": "Log", "Todos": "All", "Cartas": "Cards", "Ases": "Aces", "Magias": "Spells", "Fases": "Phases",
	"Turno %d": "Turn %d", "Nada com esses filtros": "Nothing with these filters", "A partida começou": "The match began",
	"%s de %s": "%s of %s", "espadas": "spades", "copas": "hearts", "ouros": "diamonds", "paus": "clubs", " (vale %s)": " (worth %s)",
	"uma carta": "a card", "%d cartas": "%d cards", "%s e mais %s": "%s and %s more", "%s e %s": "%s and %s", "slot %d": "slot %d",
	"Combate: %s vira primeiro": "Combat: %s flips first",
	"%s comprou %s": "%s drew %s", "%s descartou %s": "%s discarded %s", "%s perdeu %s pela fúria": "%s lost %s to the fury",
	"%s pôs %s no %s": "%s played %s in %s", "%s pôs %s no %s, como reforço": "%s played %s in %s, as support",
	"%s: %s voltou para a mão": "%s: %s went back to the hand", "%s: %s voltaram para a mão": "%s: %s went back to the hand",
	"%s: entrou %s e saiu %s no %s": "%s: %s in and %s out, in %s",
	"%s trocou a carta do %s com a do slot %d de %s": "%s swapped the card in %s with slot %d of %s",
	"%s transformou um Ás em %s": "%s turned an Ace into %s", "outra carta": "another card", "%s buscou um Ás": "%s fetched an Ace",
	"%s pôs o Coringa na Zona Monstro": "%s placed the Joker in the Monster Zone", "%s usou %s (%d de 3)": "%s used %s (%d of 3)",
	"%s usou %s": "%s used %s", "%s reagiu e anulou a magia": "%s reacted and cancelled the spell",
	"%s: a carta do %s copiou o valor %d": "%s: the card in %s copied the value %d",
	"%s teve a mão vazia revelada": "%s had an empty hand revealed", "%s teve revelada: %s": "%s had revealed: %s", "%s teve reveladas: %s": "%s had revealed: %s",
	"%s: a carta do %s perdeu os efeitos": "%s: the card in %s lost its effects",
	"%s perdeu o reforço do %s: %s": "%s lost the support in %s: %s", "%s perdeu os reforços do %s: %s": "%s lost the supports in %s: %s",
	"%s recuperou %s": "%s recovered %s", "%s: a carta do %s dobrou de valor": "%s: the card in %s doubled its value",
	"%s: a carta do %s está com %s": "%s: the card in %s is at %s", "%s pode pôr até %d reforços": "%s can place up to %d supports",
	"%s protegeu o %s": "%s protected %s", "%s: a mão agora vai até %d cartas": "%s: the hand now holds up to %d cards",
	"%s preparou a Recarga": "%s readied the Reload", "%s: limite de mão +%d no próximo turno": "%s: hand limit +%d next turn",
	"empate": "tie", "%s venceu": "%s won", "restam %d": "%d left", "resta 1": "1 left", "nenhuma resta": "none left",
	"%s perdeu uma vida: %s": "%s lost a life: %s", "%s venceu a partida": "%s won the match", "Saiu da mesa: %s": "Left the table: %s",
	"Do Cemitério para o baralho: %s": "From the Graveyard to the deck: %s",
	# o que a mesa conta: o anuncio das fases, a conta do valor e quem escolhe primeiro
	"Descarte até %d e receba outras": "Discard up to %d and draw others", "Descarte até %d e compre no baralho": "Discard up to %d, draw from the deck",
	"Posicione até 3 cartas e 1 reforço": "Place up to 3 cards and 1 support", "carta": "card", "oculta": "hidden", "reforço": "support",
	"reforço\noculto": "hidden\nsupport", "era %d": "was %d", "Ás virou\n%d": "Ace became\n%d", "1º": "1st",
	# o Cemiterio aberto
	"Cemitério": "Graveyard", "Nenhuma carta ainda": "No cards yet", "Ordem: mais novas": "Order: newest", "Ordem: do 2 ao Ás": "Order: 2 to Ace",
	# a tela de fim
	"VITÓRIA": "VICTORY", "DERROTA": "DEFEAT", "turno": "turn", "turnos": "turns", "sua vida": "your life", "suas vidas": "your lives",
	"do Mago": "Mage's lives", "da Besta": "Beast's lives", "do Anjo": "Angel's lives", "do Mosqueteiro": "Musketeer's lives",
	"%d a %d": "%d to %d", "combates": "combats", "seu maior golpe": "your biggest hit",
	"Revanche": "Rematch", "Escolher Personagens": "Choose Characters", "Voltar ao título": "Back to title",
	# a tela de escolha de personagem
	"Quem é você?": "Who are you?", "Contra quem?": "Against whom?", "Oponente": "Opponent", "Aleatório": "Random",
	# a tela de opcoes principal
	"Idioma": "Language", "Som": "Sound", "Volume": "Volume", "Vibração": "Vibration", "Tremor": "Screen shake", "Clarão": "Flashes",
	"Partículas": "Particles", "Desempenho": "Performance", "Quadros por segundo": "Frames per second",
	"Qualidade": "Quality", "Média": "Medium", "Partida": "Match", "Pausa após magia": "Pause after spell", "Ritmo": "Pace", "Escolher": "Choose",
	"Estilos de efeito": "Effect styles", "Abrir": "Open", "Tutorial": "Tutorial", "Mão na mão": "Hands-on", "Assistir": "Watch",
	"Desafios": "Challenges", "Ver": "Watch", "Voltar": "Back",
	# a pausa
	"Continuar": "Resume", "Reiniciar": "Restart", "Sair": "Quit", "Certeza?": "Sure?",
}

static var _ready := false


## O do aparelho: portugues continua portugues, todo o resto comeca em ingles.
static func from_device() -> int:
	return 0 if OS.get_locale_language() == "pt" else 1


static func now() -> int:
	return maxi(0, CODES.find(TranslationServer.get_locale().left(2)))


static func use(which: int) -> void:
	if not _ready:
		_ready = true
		var en := Translation.new()
		en.locale = "en"
		for key: String in EN:
			en.add_message(key, EN[key])
		TranslationServer.add_translation(en)
	TranslationServer.set_locale(CODES[clampi(which, 0, CODES.size() - 1)])


## O texto no idioma de agora. O que nao tem traducao, como numeros e letras de carta, volta igual.
static func say(text: String) -> String:
	return String(TranslationServer.translate(text)) if text != "" else ""
