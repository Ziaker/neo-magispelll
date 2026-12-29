extends RefCounted
## As contas da mao, iguais as do original (src/app/lib/handQol.ts). Aqui so ha conta: quem desenha sao as tres opcoes.
##
## Uma carta e contada pelo que ela vale agora: o As que copiou um 8 e um 8. A chave de cada valor e tambem a ordem dele:
## 2 a 10, As cru, J, Q, K e Coringa.

const ACE := 800
const JACK := 900
const QUEEN := 901
const KING := 902
const JOKER := 1000


## De uma carta na tela.
static func key(c: Card) -> int:
	if c.rank == 54:
		return JOKER
	if c.rank >= 10:
		return JACK + c.rank - 10
	if c.rank == 0:
		return c.copied if c.copied > 0 else ACE
	return c.rank + 1


## A mesma chave, da carta das regras. Serve para conferir a tela.
static func key_of(card: CardData) -> int:
	if card.is_joker():
		return JOKER
	if card.is_magic():
		return JACK + card.rank - CardData.JACK
	return ACE if card.is_raw_ace() else card.value()


static func label(k: int) -> String:
	return {ACE: "A", JACK: "J", QUEEN: "Q", KING: "K", JOKER: "Coringa"}.get(k, str(k))


## Quantas ha de cada valor: [[chave, quantas], ...], na ordem dos valores.
static func counts(keys: Array) -> Array:
	var sum := {}
	for k: int in keys:
		sum[k] = sum.get(k, 0) + 1
	var out: Array = sum.keys()
	out.sort()
	return out.map(func(k: int) -> Array: return [k, sum[k]])


## Quantas deste valor ainda estao no baralho. So o baralho: nem o Cemiterio, nem o campo, nem a mao do oponente.
static func left(state: MatchState, k: int) -> int:
	var rank: int = {ACE: CardData.ACE, JACK: CardData.JACK, QUEEN: CardData.QUEEN, KING: CardData.KING, JOKER: CardData.JOKER}.get(k, k)
	return state.deck.filter(func(card: CardData) -> bool: return card.rank == rank).size()
