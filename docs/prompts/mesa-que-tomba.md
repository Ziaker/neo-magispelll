# Receita: Mesa que tomba

Efeito criado em 24/12/2026 como opção 3 do que acontece depois do golpe da **Visão Arcana**, a Magia Numeral do Mago.

**Descartado pelo criador nesse mesmo dia**, junto com a Onda e os Números: "não tem nada de visão e muito menos arcana". Fica guardado como técnica. Não foi decidido se será usado em outra carta: pergunte ao criador antes de usar.

O código das três versões está em [depois-do-golpe.gd.txt](depois-do-golpe.gd.txt). As outras duas estão em [onda-e-numeros.md](onda-e-numeros.md).

**Em cima, você ativa; embaixo, o oponente ativa**

![A mesa inclina, as cartas escorregam para a mão, a mesa cai e a mão é exibida em leque](mesa-que-tomba.jpg)

---

## A ideia

A mesa inteira é um objeto físico. Quem ativa a inclina **para o lado do outro**, e as cartas dele escorregam pela borda até a mão. A mesa cai de volta com um baque. Aí a mão inteira sai do lugar, vem para o meio da tela virando a face, fica parada para ser lida e volta.

São duas partes que funcionam separadas:

1. **O tombo:** devolve o campo à mão.
2. **O leque exibido:** revela a mão.

O que faz funcionar:

- **Tudo o que está na mesa inclina junto**, como um corpo só: tabuleiro, cartas do campo, baralho e Cemitério. Só as cartas atingidas se soltam.
- **Antecipação:** a mesa recua um pouco para o lado contrário antes de tombar.
- **As cartas demoram a ceder:** o escorregão começa quando a mesa já está quase no ângulo máximo, e acelera.
- **A queda é mais rápida que a subida** e termina em tremor, som e onda. É ela que dá peso.
- **O leque para.** São 0,8 s sem nada se mexendo, para dar tempo de ler.

## Linha do tempo

O zero é o instante em que a mesa começa a se mover. Antes dele, o nome da magia é dito pela Voz: espera 0,16 s, letras voando por 0,60 s, e a mesa se move 0,72 s depois de a Voz começar. Os tempos do leque valem para 9 cartas na mão.

| Momento | O que acontece |
|---|---|
| 0 a 0,14 s | **Recuo:** a mesa inclina 0,05 rad (3°) para o lado contrário. Curva seno |
| 0,14 s | Som grave de madeira: `card-play`, tom 0,5, −5 dB |
| 0,14 a 0,44 s | **Tombo:** vai até 0,42 rad (24°) para o lado do outro. Curva `BACK` de saída: passa um pouco do ângulo e volta |
| 0,26 a 0,62 s | **Escorregão:** as cartas dele deslizam sobre a mesa inclinada, na direção da mão dele |
| 0,55 s em diante | Cada carta se solta na borda, 0,015 s depois da anterior, e voa 0,34 s até a mão |
| 0,62 a 0,84 s | A mesa segura inclinada enquanto as cartas chegam |
| 0,84 a 1,01 s | **Queda:** a mesa volta a zero acelerando (quadrática de entrada) |
| 1,01 s | **Baque:** tremor de câmera 0,16 por 0,26 s, som (tom 0,55, −2 dB) e uma onda baixa que nasce na borda de quem ativou e corre até a do outro |
| 1,21 s | A mão começa a sair, uma carta a cada 0,03 s |
| 0,40 s por carta | **Vai para o meio**, dando meia volta no caminho |
| 0,80 s por carta | **Parada**, com a face à mostra |
| 0,36 s por carta | **Volta** para a mão |
| 3,10 s | As três cartas da Magia Numeral vão para o Cemitério, em 0,75 s |
| 3,85 s | O nome some em 0,30 s |

## Parte 1: o tombo

### Inclinar tudo como um corpo só

1. Antes de mexer, guarde a transformação de repouso de cada objeto: `game.arena` e tudo no grupo `field`, que inclui o campo, o baralho e o Cemitério. (O código também procura um grupo `deck`, que não existe no jogo; esse trecho pode sair.)
2. A cada quadro, monte **uma** rotação em torno do eixo X do mundo, passando pela origem, que é o centro da mesa.
3. Aplique: `objeto = rotação * repouso`. Sempre a partir do repouso, nunca acumulando sobre o quadro anterior, senão a mesa não volta exatamente ao lugar.

O sentido é `way`: −1 quando você ativa (a borda do oponente desce) e +1 quando ele ativa (a sua borda desce).

A câmera, o rosto do oponente, as mãos e os painéis **não** inclinam. É esse contraste que mostra que a mesa se mexeu.

### Escorregar

Cada carta atingida ganha um deslocamento em Z **antes** da rotação. Assim ela desliza colada na superfície inclinada:

```
deslocamento = 2,3 * limitar(t * 1,25 - 0,05 * i, 0, 1)²
```

- `t` vai de 0 a 1 em 0,36 s, e `i` é a ordem da carta (slot por slot, a principal e depois o reforço).
- O quadrado faz a carta começar presa e acelerar.
- O `0,05 * i` desencontra as cartas. Sem ele, elas descem como um bloco.

### Sair da borda sem tranco

A carta sai da mesa e passa a ser guiada por uma curva Bézier de 4 pontos até o lugar dela na mão. **Ela precisa continuar na velocidade em que vinha.** Na primeira versão a curva começava parada, e a carta freava na borda antes de voar. A correção tem duas partes:

- **O avanço já começa rápido:** `u = 1 - (1 - t)^2,2`, em vez de uma curva que arranca do zero.
- **O primeiro ponto de controle segue o escorregão:** 1,3 para a frente em Z e só 0,15 para cima, em vez de apontar para o alto.

A mão abre espaço assim que a carta se solta, porque ela entra na lista da mão nesse instante. O destino é recalculado a cada quadro, já que o leque ainda está se ajeitando. A escala vai da do campo para a da mão pelo mesmo `u`.

### Cair

A queda dura 0,17 s, pouco mais da metade da subida, e acelera até o fim. No quadro em que a mesa chega a zero disparam, juntos, tremor, som e onda. A onda é baixa (altura 0,20, ritmo 1,2): marca o baque sem competir com o golpe de entrada.

## Parte 2: o leque exibido

### Onde cada carta para

Tudo é medido na tela (1080 × 1920) e depois levado para uma profundidade fixa de 3,0 à frente da câmera. `k` é a posição da carta contada do meio do leque: com 9 cartas, vai de −4 a 4.

| O quê | Valor |
|---|---|
| Largura da carta | 196 px |
| Distância entre cartas | 112 px, ou 800 ÷ (n − 1) se não couber |
| Centro horizontal | 540 |
| Altura, mão do oponente | 900 px |
| Altura, a sua mão | 1010 px |
| Curva do leque | cada carta desce `3,2 * k²` px |
| Inclinação | `-0,045 * k` rad |

O limite de 800 px impede que uma mão grande saia da tela. Com 9 cartas a distância cai para 100 px, e o número de todas continua visível.

### O caminho

- Posição e escala andam em linha reta entre a mão e o leque, com `smoothstep`, mais uma barriga de `0,10 * sen(π * u)` para cima.
- A carta gira em torno do próprio eixo vertical enquanto anda.
- `front = 99 + 0,2 * i`: o leque fica por cima de tudo, e cada carta por cima da anterior. Sem a diferença por carta, elas se atravessam ao virar.

### O giro, que muda de lado para lado

| | Mão do oponente (você ativa) | A sua mão (ele ativa) |
|---|---|---|
| Começa | De costas para você | De frente para você |
| Na ida | Meia volta: mostra a face | Meia volta: a face fica para ele, e você vê o verso |
| Parada | Você lê a mão dele | Ele lê a sua |
| Na volta | Sem giro: continua revelada | Mais meia volta: a face volta para você |

**Cuidado com o verso do oponente.** Carta oculta tem verso dos dois lados, para nenhuma animação vazar o valor. Por isso, no meio da ida (`u = 0,5`, com a carta de perfil) ela é revelada (`conceal(false)`) e o ângulo desconta meia volta. A troca acontece com a carta de lado, e ninguém vê.

## Nos dois sentidos

Só mudam três coisas: o sinal `way`, a altura do leque (900 ou 1010 px) e o giro da tabela acima. Quando a sua borda desce, a mesa se abre para você. Quando a dele desce, ela fica quase de perfil.

## Cor e som

- Nenhuma cor nova. A mesa e as cartas ficam com as próprias cores, e o nome vai na cor de quem ativou.
- Cada carta que sai no leque toca `card-flip`, subindo o tom: `1,0 + 0,04 * i`, −11 dB.
- Cada carta que volta à mão toca `card-flip` com tom sorteado entre 0,85 e 1,1, −9 dB.

## Limites conhecidos

- O leque exibido cobre o campo e parte da mesa por mais de 1 s.
- Quando é a sua mão que é exibida, você só vê versos.
- Com o ângulo máximo e você ativando, o campo do oponente fica quase de perfil e ilegível. Por isso a mesa só segura 0,22 s.
- No Motion Lens, as notas ficaram entre 82 e 92. Restaram avisos de ritmo e de trajetória. A causa provável são as pausas de propósito e o tremor da câmera, mas isso não foi isolado.

## Como ver de novo

O protótipo rodava numa cópia do jogo, e não há código dele no projeto. Para refazer:

1. Coloque os trechos de `depois-do-golpe.gd.txt` numa classe `Trio` que estende `Control`.
2. Coloque as cenas `_lies` e `depois`, do fim do mesmo arquivo, em `scripts/debug/demo.gd`.
3. Em `voice.gd`, troque a altura fixa 820 do nome por uma variável `mid_y` (o protótipo usa 1290, para o nome ficar abaixo dos slots).
4. Rode com `demo=depois de=0 fim=3` (você ativa) ou `demo=depois de=1 fim=3 foe=mago` (o oponente ativa).

## O código

```gdscript
func _tip() -> void:
	var way := -1.0 if side == 0 else 1.0
	var theirs := _theirs()
	var rest := {game.arena: game.arena.global_transform}
	for c: Card in get_tree().get_nodes_in_group("field"):
		rest[c] = c.global_transform
	for extra_node in game.get_children():
		if extra_node is Node3D and extra_node.is_in_group("deck"):
			rest[extra_node] = extra_node.global_transform
	var slip := {}
	for c in theirs:
		slip[c] = 0.0
	var state := {"angle": 0.0}
	var lean := func(a: float) -> void:
		state["angle"] = a
		var turn := Transform3D(Basis(Vector3.RIGHT, a * way), Vector3.ZERO)
		for n: Node3D in rest:
			var xf: Transform3D = rest[n]
			if slip.has(n):
				xf.origin.z += slip[n] * way
			n.global_transform = turn * xf
	var tw := create_tween()
	tw.tween_method(lean, 0.0, -0.05, 0.14).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: game.fx.sfx("card-play", 0.5, -5.0))
	tw.tween_method(lean, -0.05, 0.42, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.26)
	var slide := create_tween()
	slide.tween_method(func(t: float) -> void:
		for i in theirs.size():
			if slip.has(theirs[i]):
				slip[theirs[i]] = 2.3 * pow(clampf(t * 1.25 - 0.05 * i, 0.0, 1.0), 2.0)
		lean.call(state["angle"]), 0.0, 1.0, 0.36)
	for i in theirs.size():
		var c := theirs[i]
		slide.parallel().tween_callback(func() -> void:
			rest.erase(c)
			slip.erase(c)
			_fly_home(c, 0.0, 0.34, 0.45, 0)).set_delay(0.29 + 0.015 * i)
	await slide.finished
	await _wait(0.22)
	var fall := create_tween()
	fall.tween_method(lean, 0.42, 0.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	game.rig.shake(0.16, 0.26)
	game.fx.sfx("card-play", 0.55, -2.0)
	game.arena.wave(Vector3(0, 0, -3.0 * way), 0.20, 1.2)
	await _wait(0.20)
	# A mao inteira vem para o meio.
	var row := _row().duplicate()
	var n := row.size()
	for i in n:
		_present(row[i], i, n)
	await _wait(0.03 * n + 0.40 + 0.80 + 0.42)
	await _bury_all()


func _present(c: Card, i: int, n: int) -> void:
	await _wait(0.001 + 0.03 * i)
	game._held[c] = true
	var name := "leque%d" % i
	_watch[name] = c
	var k := i - (n - 1) * 0.5
	var depth := 3.0
	var px := Vector2(540 + k * minf(112.0, 800.0 / maxf(n - 1, 1)), (900.0 if side == 0 else 1010.0) + k * k * 3.2)
	var view: Transform3D = game.rig.goal
	var stage := Transform3D((view.basis * Basis(Vector3.BACK, -k * 0.045)).scaled(Vector3.ONE * _wide(196, depth)), _spot(px, depth))
	var start := _home(c)
	var open := {"yes": false}
	var move := func(t: float, a: Transform3D, b: Transform3D, y0: float, y1: float) -> void:
		var u := smoothstep(0.0, 1.0, t)
		if c.side == 1 and u >= 0.5 and not open["yes"]:
			open["yes"] = true
			c.revealed = true
			c.conceal(false)
		c.front = 99.0 + 0.2 * i
		var yaw := lerpf(y0, y1, u)
		if c.side == 1 and y0 != y1 and u >= 0.5:
			yaw -= PI
		var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u) * Quaternion(Vector3.UP, yaw)
		c.global_transform = Transform3D(Basis(q).scaled(Vector3.ONE * lerpf(a.basis.get_scale().x, b.basis.get_scale().x, u)), a.origin.lerp(b.origin, u) + view.basis.y * sin(PI * u) * 0.10)
	game.fx.sfx("card-flip", 1.0 + 0.04 * i, -11.0)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void: move.call(t, start, stage, 0.0, PI), 0.0, 1.0, 0.40)
	tw.tween_interval(0.80)
	tw.tween_method(func(t: float) -> void: move.call(t, stage, _home(c), 0.0 if c.side == 1 else PI, 0.0 if c.side == 1 else TAU), 0.0, 1.0, 0.36)
	await tw.finished
	_drop(c)


## Uma carta do campo volta para a mao do dono, em arco e dando "flips" cambalhotas.
func _fly_home(c: Card, delay: float, time: float, high: float, flips: int) -> void:
	if delay > 0.0:
		await _wait(delay)
	for line in [game.field, game.extra]:
		var s: int = line[c.side].find(c)
		if s >= 0:
			line[c.side][s] = null
	c.pick_up()
	game._held[c] = true
	if c.side == 0:
		c.conceal(false)
		c.reparent(game.holder)
	_row().append(c)
	c.front = 90.0
	c.param("rim", 0.3)
	game.fx.sfx("card-flip", randf_range(0.85, 1.1), -9.0)
	var p0 := c.global_position
	var q0 := c.global_transform.basis.get_rotation_quaternion()
	var s0 := c.global_transform.basis.get_scale().x
	var name := "volta%d" % _watch.size()
	_watch[name] = c
	var view: Transform3D = game.rig.goal
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var u := t * t * (3.0 - 2.0 * t) * 0.55 + t * 0.45
		if flips == 0:  # ja vem escorregando: sai da borda na mesma velocidade
			u = 1.0 - pow(1.0 - t, 2.2)
		var goal := _home(c)
		var spot := p0.bezier_interpolate(p0 + (Vector3.UP * high if flips > 0 else Vector3(0, 0.15, 1.3 if c.side == 0 else -1.3)), goal.origin + view.basis.y * high * 0.55, goal.origin, u)
		var turn := q0.slerp(goal.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, t))
		turn = Quaternion(view.basis.x, TAU * flips * smoothstep(0.0, 1.0, t) * (-1.0 if c.side == 1 else 1.0)) * turn
		c.global_transform = Transform3D(Basis(turn).scaled(Vector3.ONE * lerpf(s0, goal.basis.get_scale().x, u)), spot), 0.0, 1.0, time)
	await tw.finished
	_drop(c)


## As cartas do campo do outro lado: principal e reforco, de slot em slot.
func _theirs() -> Array[Card]:
	var out: Array[Card] = []
	for s in 3:
		for line in [game.field, game.extra]:
			if line[1 - side][s] != null:
				out.append(line[1 - side][s])
	return out


func _home(c: Card) -> Transform3D:
	var i := _row().find(c)
	if c.side == 1:
		return game._foe_xf(i, _row().size())
	return game.holder.global_transform * game._hand_xf(i).scaled_local(Vector3.ONE * game.HAND_SCALE)


func _drop(c: Card) -> void:
	c.front = 0.0 if c.side == 1 else game.HAND_FRONT
	game._held.erase(c)
```

## Texto pronto para pedir de novo

> Depois do golpe, incline a mesa inteira como um objeto físico para o lado do jogador atingido: recuo de 3° em 0,14 s, tombo até 24° em 0,30 s passando um pouco do ponto. Tabuleiro, cartas e montes inclinam juntos em torno do centro da mesa; câmera, mãos, rosto e painéis ficam parados. As cartas do campo dele demoram a ceder, escorregam acelerando, desencontradas, e saem pela borda na mesma velocidade, voando em curva até a mão. Segure 0,22 s e deixe a mesa cair em 0,17 s, acelerando, com tremor curto, som grave e uma onda baixa que corre da borda de quem ativou até a do outro. Em seguida, a mão inteira sai carta por carta (0,03 s entre elas) para um leque grande no meio da tela, dando meia volta no caminho para mostrar a face a quem ativou. O leque para por 0,8 s e volta à mão. Tem que funcionar nos dois sentidos. Traço de giz, sem brilho desfocado.
