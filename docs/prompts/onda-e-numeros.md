# Processo: Onda e Números

As opções 1 e 2 do que acontece depois do golpe da **Visão Arcana**, criadas em 24/12/2026 e **descartadas pelo criador** nesse mesmo dia, junto com a [Mesa que tomba](mesa-que-tomba.md): "não tem nada de visão e muito menos arcana".

O código completo das três está em [depois-do-golpe.gd.txt](depois-do-golpe.gd.txt). Antes de reaproveitar, pergunte ao criador.

**Onda** (em cima, você ativa; embaixo, o oponente ativa)

![Onda: atravessa a mesa, arranca as cartas e a mão vira uma a uma](depois-onda.jpg)

**Números** (em cima, você ativa; embaixo, o oponente ativa)

![Números: os três 9 saltam das cartas, derrubam os slots e caem sobre a mão](depois-numeros.jpg)

---

## Como as três foram feitas

1. **O que a regra pede:** o nome é dito, o campo do outro volta para a mão dele, a mão é revelada e as três cartas são descartadas. Sem reação e sem timer.
2. **Uma causa diferente para cada ideia:** a força do golpe (Onda), os números das cartas (Números) e a própria mesa (Mesa que tomba).
3. **Partes comuns:** a Voz, a carta que voa para a mão, a carta que se mostra e o descarte. Só a causa muda.
4. **Dois sentidos desde o início:** `side` diz quem ativa, e tudo é calculado a partir dele.
5. **Correções depois de olhar os quadros e medir no Motion Lens:** as cartas se atravessavam ao virar na mão (cada uma ganhou sua camada, `front = 99 + 0,2 * i`), e as cartas da mesa freavam na borda (a curva passou a sair na velocidade do escorregão).

**Por que não serviu:** as três partem do impacto e da devolução das cartas. Nenhuma tem um elemento de visão nem de magia arcana, que é o nome e a identidade da carta.

## Onda

O zero é o fim do anúncio do nome.

| Momento | O que acontece |
|---|---|
| 0 s | Uma onda nasce no slot do meio de quem ativou (altura 0,62, ritmo 0,72), com tremor 0,12 e som grave |
| quando a onda passa | Cada carta do outro é arrancada: voa 0,50 s até a mão, num arco de 1,35, com uma cambalhota completa. O atraso é a distância até a onda dividida pela velocidade dela |
| 0,86 s | A mão vira carta por carta, a cada 0,065 s. Cada virada dura 0,30 s, com um salto e 22% de aumento |
| depois | As três cartas vão para o Cemitério |

A carta do oponente vira meia volta e fica revelada. A sua dá a volta inteira: no meio dela, a face está para ele.

## Números

| Momento | O que acontece |
|---|---|
| 0 / 0,09 / 0,18 s | Cada 9 salta da sua carta e cresce de 30 para 190 px em 0,30 s. É desenhado na tela, branco, com contorno na cor de quem ativou e tremor de giz a 9 quadros por segundo |
| + 0,18 s | Recua 34 px e incha 12%: a antecipação |
| + 0,17 s | Atira-se no slot do outro, acelerando. Clarão, 22 lascas e tremor 0,13. As cartas daquele slot voam para a mão |
| + 0,44 s | Quica em curva até a mão e cai sobre um terço dela, que vira para se revelar |
| 1,55 s | As três cartas, já sem número, se desfazem em giz em 0,36 s e reaparecem no Cemitério |

Na sua mão, que está perto da câmera, os números caem com 215 px. Na do oponente, com 135 px.
