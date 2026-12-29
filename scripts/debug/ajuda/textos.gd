extends RefCounted
## Todos os textos das telas de Regras e de fichas (prototipo). Cada frase foi conferida com o GDD e com o motor (scripts/core e
## scripts/characters). Nomes, fases e o numero da Magia Numeral vem do motor, para nunca discordarem dele.

## nome, pergunta, lugar da mesa em que a regra mora, desenho (desenho.gd) e frases. "busca": outras palavras que levam ate ela.
const RULES := [
	{"name": "Objetivo", "ask": "Como eu venço?", "place": "vidas", "say": [
		"Tire as 3 vidas do oponente.",
		"Cada combate vencido vale 1 ponto.",
		"Fazer 2 pontos no mesmo Combate tira 1 vida dele."], "busca": "ganhar vitória perder fim coração"},
	{"name": "Começo", "ask": "Como a partida começa?", "place": "turno", "say": [
		"Cada um começa com 3 vidas, 8 cartas e o campo vazio.",
		"Os dois personagens são sempre diferentes.",
		"O baralho e o Cemitério são os mesmos para os dois."], "busca": "preparação início personagem"},
	{"name": "Turno", "ask": "O que acontece em cada turno?", "place": "turno", "say": [
		"São 3 fases: Compra, Estratégia e Combate.",
		"A Compra e a Estratégia são jogadas pelos dois ao mesmo tempo.",
		"A fase muda quando os dois tocam em Pronto.",
		"A cada turno, troca quem escolhe primeiro no Combate."], "busca": "fase pronto vez"},
	{"name": "Compra", "ask": "O que eu faço na Compra?", "place": "baralho", "say": [
		"Descarte até 4 cartas e compre até encher a mão.",
		"A mão cheia tem 8 cartas.",
		"Esses números podem mudar com as opções da partida e com algumas magias."], "busca": "comprar descartar limite mão"},
	{"name": "Campo", "ask": "Como ponho cartas no campo?", "place": "campo", "say": [
		"Na Estratégia, você tem 3 espaços, os slots. Cada um recebe 1 carta de 2 a 10.",
		"Ela entra virada para baixo, a não ser que já esteja revelada.",
		"Você pode trocar a carta de um espaço por outra da mão.",
		"Pode recolher também, se ela não foi revelada nem recebeu efeito.",
		"Não é preciso encher os 3."], "busca": "estratégia posicionar espaço slot desfazer trocar"},
	{"name": "Reforço", "ask": "O que é a carta deitada?", "place": "campo", "say": [
		"É um reforço: uma carta de 2 a 10 deitada sobre outra do seu campo.",
		"O valor dela soma com o da carta de baixo.",
		"É só 1 por turno no campo inteiro. Algumas magias deixam pôr mais."], "busca": "horizontal somar reforçar"},
	{"name": "Combate", "ask": "Como funciona o Combate?", "place": "duelo", "say": [
		"Um jogador escolhe um espaço dele. O outro responde com um seu.",
		"As cartas viram, e o maior valor ganha 1 ponto.",
		"Valores iguais: empate, sem ponto.",
		"As cartas que lutaram vão para o Cemitério, vencendo ou perdendo."], "busca": "lutar empate ponto batalha"},
	{"name": "Espaço vazio", "ask": "E se o meu espaço estiver vazio?", "place": "duelo", "say": [
		"Ele também pode ser escolhido.",
		"Um espaço vazio vale 1."], "busca": "sem carta slot"},
	{"name": "Fim do Combate", "ask": "Quando o Combate acaba?", "place": "duelo", "say": [
		"Quando alguém faz 2 pontos ou depois de 3 combates.",
		"Também quando os dois campos ficam vazios.",
		"Os pontos voltam a zero e o que sobrou no campo vai para o Cemitério.",
		"A sua mão fica com você."], "busca": "terminar pontos turno"},
	{"name": "Valor", "ask": "Como se conta o valor?", "place": "campo", "say": [
		"Some a carta em pé com as deitadas do mesmo espaço.",
		"Um efeito muda só a carta em que ele está.",
		"Um 6 dobrado, com um 5 deitado, vale 12 + 5 = 17."], "busca": "soma conta dobro total"},
	{"name": "Ás", "ask": "Como eu uso o Ás?", "place": "mao", "say": [
		"O Ás precisa copiar o valor de outra carta antes de ir ao campo.",
		"Na Estratégia, escolha uma carta de 2 a 10 da sua mão ou em pé no seu campo.",
		"As duas ficam reveladas.",
		"Ele só copia uma vez. No Cemitério, volta a ser um Ás."], "busca": "transformar copiar as"},
	{"name": "J, Q e K", "ask": "Para que servem o J, o Q e o K?", "place": "mao", "say": [
		"São as magias do seu personagem. Cada personagem tem as dele.",
		"Você usa direto da mão, na fase certa de cada uma.",
		"Depois de usada, a carta vai para o Cemitério.",
		"Não há limite de magias por turno."], "busca": "magia valete rainha rei efeito"},
	{"name": "Magia Numeral", "ask": "O que é a Magia Numeral?", "place": "mao", "say": [
		"É uma magia que pede 3 cartas do mesmo número. Cada personagem tem o seu.",
		"Use na Estratégia, com as 3 na mão e o seu campo vazio.",
		"As cartas do campo do oponente voltam para a mão dele.",
		"O Combate é pulado e começa o turno seguinte."], "busca": "três iguais numeral 999 666 333"},
	{"name": "Coringa", "ask": "Para que serve o Coringa?", "place": "monstro", "say": [
		"É a carta Monstro. Na Estratégia, ponha-a na Zona Monstro.",
		"Ela não luta: ativa o efeito Monstro do seu personagem, na Estratégia ou no Combate.",
		"É 1 uso por turno e 3 no total. O Anjo pode repetir no mesmo turno.",
		"Depois do terceiro uso, ela sai no fim do turno."], "busca": "monstro zona joker usos"},
	{"name": "Revelada", "ask": "O que é uma carta revelada?", "place": "mao", "say": [
		"É uma carta que os dois jogadores veem.",
		"Na sua mão, ela não pode ser descartada na Compra.",
		"No Cemitério, ela perde a revelação e qualquer outro efeito."], "busca": "ver oculta virada"},
	{"name": "Trancada", "ask": "O que é uma carta trancada?", "place": "mao", "say": [
		"É um J, Q, K ou Coringa preso pela Visão Celestial do Anjo.",
		"Ela não pode ser usada até a próxima Compra."], "busca": "bloqueada presa anjo"},
	{"name": "Cartas do baralho", "ask": "Quais cartas tem no baralho?", "place": "baralho", "say": [
		"O comum tem 54: as 52 de sempre e 2 Coringas.",
		"O temático tem 62: ganha mais 2 J, 2 Q, 2 K e 2 Coringas.",
		"O naipe não muda nada."], "busca": "naipe comum temático quantas"},
	{"name": "Baralho vazio", "ask": "E se o baralho acabar?", "place": "baralho", "say": [
		"As cartas do Cemitério são embaralhadas e voltam para ele.",
		"Com o embaralhar automático, metade já volta quando o Cemitério chega a 20 cartas."], "busca": "embaralhar acabar shuffle"},
	{"name": "Cemitério", "ask": "O que vai para o Cemitério?", "place": "cemiterio", "say": [
		"Cartas descartadas, cartas que lutaram e magias já usadas.",
		"Ele é um só para os dois, e os dois podem ver."], "busca": "descarte pilha"},
	{"name": "Reações", "ask": "Dá para anular uma magia?", "place": "mao", "say": [
		"Só se a partida estiver com as Reações ligadas.",
		"Quando o oponente usar um J, Q ou K, gaste uma carta da mesma letra para anular.",
		"As duas vão para o Cemitério.",
		"Não vale contra Magia Numeral nem contra o Monstro."], "busca": "reagir cancelar anular"},
]

## Os lugares da mesa, na ordem em que aparecem na opcao 2.
const PLACES := {"vidas": "Vidas", "turno": "Turno", "duelo": "Combate", "campo": "Seu campo", "baralho": "Baralho",
	"cemiterio": "Cemitério", "monstro": "Zona Monstro", "mao": "Sua mão"}

const PHASES := ["Compra", "Estratégia", "Combate"]
const KINDS := ["J", "Q", "K", "Monstro", "Numeral"]

## Uma linha sobre cada personagem e o que faz cada efeito, na ordem de KINDS.
const HEROES := {
	"mago": {"line": "Vê a mão do oponente e troca cartas de lugar.", "does": [
		"Revela 1 carta da mão do oponente. Se ela já estava revelada, é descartada.",
		"Troca a carta em pé de um espaço por uma de 2 a 10. O espaço pode ser seu ou, se estiver revelado, do oponente. A carta vem da sua mão ou, se estiver revelada, da mão dele.",
		"Destrói todos os reforços de um espaço do oponente e tira os efeitos da carta em pé.",
		"Uma carta em pé do seu campo, menos um Ás, copia o valor de outra em pé e revelada, de qualquer campo.",
		"Revela a mão inteira do oponente. No próximo turno, o que ele comprar também chega revelado."]},
	"besta": {"line": "Recupera cartas do Cemitério e ataca a mão do oponente.", "does": [
		"Pega até 2 cartas de 2 a 10 do Cemitério. Elas chegam reveladas.",
		"Troca a carta em pé de um espaço por uma de 2 a 10 do Cemitério, que entra oculta. O espaço pode ser seu ou, se estiver revelado, do oponente.",
		"Troca uma carta em pé e oculta do seu campo por uma em pé e oculta do oponente. As duas continuam ocultas.",
		"Dobra o valor de uma carta do seu campo neste turno.",
		"O oponente descarta a mão e compra outra. Até o fim do próximo turno, ele perde na hora as cartas de 7 a 10 que tiver na mão."]},
	"anjo": {"line": "Aumenta os próprios limites e protege o próprio campo.", "does": [
		"Busca um Ás no baralho e põe na sua mão.",
		"Revela 1 carta oculta do oponente, da mão ou em pé no campo. Se for J, Q, K ou Coringa, ela fica trancada até a próxima Compra.",
		"Neste turno, você pode pôr mais 1 reforço no campo.",
		"Protege 1 espaço seu até o fim do turno: as magias do oponente não podem mirá-lo. Só a Rajada Reveladora do Mosqueteiro ainda acerta.",
		"Pelo resto da partida, o seu limite de mão aumenta em 1. O de compras também, quando a partida usa esse limite."]},
	"mosqueteiro": {"line": "Descarta cartas para atirar melhor.", "does": [
		"Descarta 1 carta da sua mão. Neste turno, você pode pôr mais 1 reforço.",
		"Descarta até 3 cartas da sua mão e revela até a mesma quantidade de cartas ocultas do oponente, às cegas.",
		"Uma carta do campo do oponente perde 1 de valor para cada carta que o seu J e o seu Q descartaram neste turno e no anterior.",
		"O seu próximo J ou Q deste turno descarta da mão do oponente, às cegas, em vez da sua.",
		"No próximo turno, o seu limite de mão aumenta em 1 para cada carta que o seu J e o seu Q descartaram nos últimos 3 turnos."]},
}


## Os 5 efeitos de um personagem: {kind, name, when, does}.
static func effects(id: String) -> Array[Dictionary]:
	var r := Characters.get_rules(id)
	var out: Array[Dictionary] = []
	for k in 5:
		var rank: int = [CardData.JACK, CardData.QUEEN, CardData.KING, 0, 0][k]
		out.append({"kind": KINDS[k],
			"name": r.magic_name[rank] if k < 3 else r.monster_name if k == 3 else r.numeral_name,
			"when": PHASES[int(r.magic_phase[rank]) - int(MatchState.Phase.DRAW)] if k < 3 else "Estratégia ou Combate" if k == 3 else "Estratégia, com três %d" % r.numeral_value,
			"value": r.numeral_value, "does": HEROES[id].does[k]})
	return out


## Sem acento e minusculo, para a busca achar "as" e "Ás".
static func plain(t: String) -> String:
	t = t.to_lower()
	for pair: Array in [["áâãà", "a"], ["éê", "e"], ["í", "i"], ["óôõ", "o"], ["ú", "u"], ["ç", "c"]]:
		for ch: String in pair[0]:
			t = t.replace(ch, pair[1])
	return t


const SMALL := ["a", "as", "o", "os", "e", "de", "do", "da", "um", "uma", "no", "na", "que", "em", "eu"]

## Os indices das regras em que toda palavra procurada comeca alguma palavra; as que tem no nome ou na pergunta vem primeiro.
static func find(what: String) -> Array[int]:
	var words := Array(plain(what).split(" ", false))
	var big := words.filter(func(w: String) -> bool: return not w in SMALL)
	if not big.is_empty():            # "as cartas" procura so "cartas"
		words = big
	elif not words.is_empty():        # "as" sozinho e o nome de uma carta, e nao o artigo
		var named: Array[int] = []
		for i in RULES.size():
			if words[0] in Array(plain(RULES[i].name).replace(",", "").split(" ")):
				named.append(i)
		return named
	var first: Array[int] = []
	var rest: Array[int] = []
	for i in RULES.size():
		var r: Dictionary = RULES[i]
		var top: String = " " + plain(r.name + " " + r.ask).replace(",", " ")
		var all: String = top + " " + plain(" ".join(r.say) + " " + r.busca)
		var in_top := true
		var in_all := true
		for w in words:
			in_top = in_top and top.contains(" " + w)
			in_all = in_all and all.contains(" " + w)
		if in_top:
			first.append(i)
		elif in_all:
			rest.append(i)
	first.append_array(rest)
	return first
