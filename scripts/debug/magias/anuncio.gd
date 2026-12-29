extends RefCounted
## Protótipo. O anúncio das magias e dos efeitos de Monstro: a mesma sequência de main._announce, com os textos e as que não têm alvo.

const TEXT := {"Bênção Divina": ["Busque um Ás no baralho.", "Ele vai para a sua mão."],
		"Visão Celestial": ["Escolha uma carta oculta do oponente.", "Ela fica revelada. Se for J, Q, K ou Coringa, também trancada."],
		"Reforço Angelical": ["Neste turno, você pode posicionar", "mais uma carta horizontal."],
		"Proteção Divina": ["Escolha um slot seu.", "Neste turno, as magias do oponente não podem mirá-lo."],
		"Troca Predatória": ["Troque a carta de um slot", "por uma numeral do Cemitério."]}
const BACK := 0.30                     ## o Coringa volta para a Zona Monstro


func diz(game: Node3D, spell: Card, title: String, prey: Card) -> void:
	var voice := _voz(game)
	await voice.announce(spell.side, spell, title, TEXT[title])
	if prey != null:
		voice.aside = prey.is_in_group("field")
		if spell.side == 0 or voice.aside:
			await voice.open_target()
		await voice.pick(prey)
	voice.release()
	game._flying -= 1


## O Coringa sai da Zona Monstro para o anúncio e marca os alvos, um depois do outro. Fica no ar, ao lado da mesa: quem o leva de
## volta é o efeito (veja "volta").
func monstro(game: Node3D, joker: Card, title: String, alvos: Array[Card]) -> void:
	joker.pick_up()
	var voice := _voz(game)
	voice.aside = true
	await voice.announce(joker.side, joker, title, TEXT[title])
	await voice.open_target()
	await voice.pick_each(alvos)
	voice.release()
	game._flying -= 1


## O Coringa bate de volta na Zona Monstro. O brilho dele fica para o efeito que vem depois, e "alvo" só ganha o selo quando esse
## efeito acabar: quem chama o tira de "_raised".
func volta(game: Node3D, joker: Card, alvo: Card = null) -> void:
	if alvo != null:
		game._raised[alvo] = true
	game._spell = null  # o anúncio se apaga sozinho enquanto o Coringa volta
	game._flying += 1
	var from: Array = game._seen(game.rig.goal.affine_inverse() * joker.global_transform)
	var tw := joker.create_tween()
	tw.tween_method(func(u: float): game.fly_home(joker, from, u), 0.0, 1.0, BACK).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	game.at_home(joker)
	game._flying -= 1


func _voz(game: Node3D) -> Voice:
	var voice := Voice.new()
	voice.game = game
	game._spell = voice
	game._flying += 1
	game.add_child(voice)
	return voice
