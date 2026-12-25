# Neo Magispelll: Game Design Document

**Data:** 22/12/2026
**Base:** Magispelll original, `Ziaker/magispelll`, commit `b707d90` (v0.8888888.57)

## Como ler este documento

As regras abaixo foram reescritas do zero a partir do **comportamento que funciona hoje no jogo original**. Quando um texto antigo do jogo (tela de Regras, fichas, tutorial, documentos de 2025) dizia uma coisa e o jogo fazia outra, vale o jogo, exceto onde você decidiu mudar (ver [Mudanças em relação ao original](#mudanças-em-relação-ao-original)). Essas correções estão listadas na [seção 14](#14-textos-antigos-corrigidos).

Quando o próprio jogo se comporta de um jeito que contraria um pedido seu, ou que tem mais de uma leitura, a regra aparece com a marca **[P-nn]**. Cada marca é uma pergunta aberta na [seção 15](#15-pendências-para-o-criador). Nada ali foi decidido.

### Escopo atual do Neo

Respostas suas de 22/12/2026, na conversa "Magispelll 3D mobile":

| Tema | Situação |
|---|---|
| Motor e plataforma | Godot, 3D, foco em celular |
| Personagens | Por ora, só os 3 originais: **Mago, Besta e Anjo** |
| Regras | Iguais às do original, com as mudanças abaixo |
| Primeiro modo de jogo | Contra a IA |
| Orientação | "Em geral é de pé"; a definição depende de protótipos |
| O que é 3D | Em aberto; protótipo com as 3 opções (mesa e cartas; mesa, cartas e personagens; personagens que lutam) |

Os outros 5 personagens estão documentados na [seção 9](#9-personagens-fora-do-escopo-atual) porque já existem e funcionam no original. Eles não fazem parte da primeira entrega.

### Mudanças em relação ao original

Decididas por você em 22/12/2026, exceto o anúncio, de 23/12/2026. As regras deste documento já as incluem.

| Regra | No original | No Neo |
|---|---|---|
| **Recuperação Selvagem** (Besta J) | Exige 2 numerais no descarte | Ativa com **1 ou mais** |
| **Benção Eterna** (Anjo 3, 3, 3) | Só aumenta o limite de mão | Também dá **+1 no limite de compras por turno**, quando ele está ligado |
| **Reações** | Carta Trancada pode reagir | Carta Trancada **não pode reagir** |
| **Anúncio de magias** | Só há anúncio quando o oponente pode reagir | **Toda magia é anunciada** (ver [5.1](#51-sequência-de-ativação)) |

---

## 1. O jogo

Magispelll é um duelo de cartas 1 contra 1. Cada jogador escolhe um personagem com magias próprias, arma 3 espaços de campo com cartas de baralho e disputa combates às cegas. Montar o campo certo importa tanto quanto saber a hora de usar cada magia.

**Objetivo:** tirar as 3 vidas do oponente.

- Vencer um **combate** vale 1 ponto.
- Somar **2 pontos na mesma fase de Combate** fecha a **disputa**, e o oponente perde 1 vida.
- Quem chega a 0 vidas perde. Não existe empate de partida.

---

## 2. Cartas

### 2.1 Baralho

O baralho é único e compartilhado, assim como a pilha de descarte (o **Cemitério**, visível aos dois).

| Baralho | Cartas Monstro ligadas | Cartas Monstro desligadas |
|---|---|---|
| **Comum** | 54: 52 cartas + 2 Coringas | 52 |
| **Temático** | 62: 52 + 2 Valetes, 2 Rainhas, 2 Reis + 4 Coringas | 62: os 4 Coringas viram 4 Ases |

O naipe nunca muda o efeito de uma carta.

### 2.2 Tipos

| Carta | Uso | Valor |
|---|---|---|
| **2 a 10** (numeral) | Vai ao campo, como principal ou horizontal | O próprio número |
| **Ás** | Precisa ser transformado antes de ir ao campo | 2 a 10, depois de transformado |
| **Valete (J), Rainha (Q), Rei (K)** | Magias do personagem, ativadas da mão. Não vão ao campo | não se aplica |
| **Coringa** (carta Monstro) | Vai para a Zona Monstro | Não luta |

Palhaço, Druida e Glacial têm exceções próprias (seção 9).

### 2.3 O Ás

- O Ás cru **nunca** pode ser posicionado no campo, nem como principal, nem como horizontal, em nenhum modo.
- **Transformar:** na Estratégia, com o Ás na mão, escolha uma carta de referência na sua mão ou uma carta principal do seu campo. O Ás assume o valor dela.
- A referência pode ser uma numeral ou outro Ás já transformado. Nunca um Ás cru, J, Q, K ou Coringa.
- O Ás **e a referência ficam revelados**.
- Cada Ás só se transforma **uma vez**. Ele volta a ser um Ás cru quando vai para o descarte.
- O Ás transformado conta para a Magia Numeral. O Ás cru conta como valor 14, o que só importa para Druida e Glacial.

### 2.4 Cartas reveladas

- Uma carta revelada é vista pelos dois jogadores.
- **Carta revelada na mão não pode ser descartada** na fase de Compra.
- Carta já revelada entra no campo com a face para cima.
- Revelar a carta principal de um slot não revela as horizontais dele, e vice-versa.
- Ao ir para o descarte, a carta perde tudo: revelação, transformação, marcadores e estados.

### 2.5 Descarte e reembaralhamento

- Se alguém precisa comprar e o baralho está vazio, **todo** o descarte volta embaralhado.
- **Shuffle automático** (opção, ligada por padrão): quando o descarte chega a 20 cartas, metade delas, sorteada, volta ao baralho.

---

## 3. Preparação

1. Cada jogador escolhe um personagem. **Os dois precisam ser diferentes.**
2. Embaralha-se o baralho.
3. Cada jogador recebe **8 cartas**. Limite de mão inicial: **8**.
4. Cada jogador começa com **3 vidas** e campo vazio.
5. O Jogador 1 vira primeiro no turno 1. A partida começa na fase de Compra.

**Área de cada jogador:** mão, 3 slots de campo e uma Zona Monstro separada, fora dos slots.

---

## 4. O turno

Cada turno tem 3 fases: **Compra → Estratégia → Combate**.

- Os dois jogadores agem ao mesmo tempo em cada fase.
- A fase avança quando **os dois marcam "Pronto"**. Dá para desmarcar enquanto o outro não marcou.
- A cada turno, alterna quem vira primeiro no combate.

### 4.1 Compra

Cada jogador pode, em qualquer ordem:

- **Descartar** até **4 cartas por turno** (não reveladas).
- **Comprar** do baralho até encher a mão. Por padrão não há limite de compras por turno, só o limite de mão.
- Ativar magias de Compra.
- Fundir cartas, se a variante Fusão estiver ligada.

Se o limite de mão cair, ninguém é obrigado a descartar o excesso; só não pode comprar.

### 4.2 Estratégia

- **Posicionar cartas principais:** 1 por slot, até 3. Entram viradas para baixo, a menos que já estejam reveladas.
- **Posicionar 1 carta horizontal** (reforço) sobre uma principal sua. O limite é de **1 por turno no campo inteiro**, não por slot. Alguns efeitos aumentam esse limite.
- **Trocar** a carta principal de um slot por outra da mão. A antiga volta para a mão. Vale mesmo se o slot já foi revelado; não vale para carta congelada, Torre ou Broto.
- **Desfazer** um posicionamento. Só vale se nenhuma carta do slot foi revelada nem recebeu efeito. Uma horizontal pode ser recolhida sozinha.
- Transformar Ases.
- Posicionar a carta Monstro na Zona Monstro e ativar seu efeito.
- Ativar magias de Estratégia ou a Magia Numeral.

Ninguém é obrigado a preencher os 3 slots.

### 4.3 Combate

São no máximo **3 combates por fase**. Em cada um:

1. Quem vira primeiro neste turno escolhe um slot seu.
2. O oponente escolhe um slot dele, já sabendo qual foi escolhido.
3. Os dois slots são revelados, com as horizontais.
4. O **maior valor total** vence e ganha 1 ponto. Valores iguais: empate, sem ponto.

Entre os combates, os jogadores podem ativar magias de Combate e efeitos de Monstro.

**Slot vazio pode ser escolhido e vale 1.**

Com 2 cartas ou mais no campo, o jogador escolhe o slot. Com uma ou nenhuma, vale o **ritmo do combate**, que ele troca quando quiser no ícone flutuante da tela:

- **Pausar** (padrão): o jogo espera o jogador tocar em "Lutar". A pausa também serve para usar magias de Combate.
- **Pular:** a escolha é automática, sem espera.
- **Escolher slot:** o jogador escolhe mesmo assim, e pode ser um slot vazio.

**Depois de cada combate:** as cartas dos dois slots que lutaram vão para o descarte, vencendo ou perdendo. Torres e Broto seguem regras próprias (11.2 e 9.4).

**A fase termina quando:**

- alguém soma 2 pontos (disputa fechada: o oponente perde 1 vida);
- os 3 combates foram resolvidos;
- os dois marcam "Pronto"; ou
- não há mais cartas em nenhum dos dois campos.

Ao terminar, **os pontos zeram** e todas as cartas dos campos vão para o descarte. As exceções são Torres e Broto. As cartas da mão e a carta Monstro continuam.

### 4.4 Cálculo do valor

Para cada carta do slot, nesta ordem:

1. Valor da carta (ou valor transformado).
2. Spotlight, se a variante estiver ligada: ×3 ou fixado em 1.
3. Marcadores de combate, na ordem em que foram aplicados: ×2, +N ou −N.

**Total do slot = principal + horizontais** (+ cartas empilhadas, se for Torre). Marcadores negativos não têm piso.

> **Exemplo:** principal 6 com Fúria Selvagem (×2) e uma horizontal 5 → 12 + 5 = **17**.

---

## 5. Magias (J, Q, K)

- São ativadas da mão, na fase indicada em cada uma.
- Toda magia passa pela [sequência de ativação](#51-sequência-de-ativação). No fim dela, a carta vai para o descarte.
- Só podem ser ativadas se houver um alvo válido.
- Não há limite por turno: com 2 Valetes na mão, dá para usar os 2.
- Marcadores e bloqueios duram até a próxima fase de Compra, salvo indicação contrária.

### 5.1 Sequência de ativação

**Anúncio → Alvejar → Aviso com timer → Reação → Efeito**

1. **Anúncio.** Toda magia é anunciada e revelada aos dois jogadores, mesmo quando o oponente não pode reagir.
2. **Alvejar.** Só nas magias que pedem um ou mais alvos: eles são escolhidos aqui, antes do efeito. Arrastar a magia direto até o alvo também vale: o alvo já fica escolhido ao soltar, e o anúncio toca em seguida.
3. **Aviso com timer.** É a opção [Pausa após magias](#122-opções-da-partida). Só aparece se ela estiver ligada, em toda magia J, Q e K, antes da reação e do efeito.
4. **Reação.** Só com a variante [Reações](#114-reações) ligada, e só se o oponente puder reagir. Vem logo depois da escolha do alvo.
5. **Efeito.** Acontece se a magia não foi anulada.

**Magia Numeral:** é anunciada, mas não aceita reação nem tem aviso com timer. Do anúncio, vai direto para o efeito, como no original.

Efeito de Monstro: **[P-15]**.

---

## 6. Magia Numeral

Cada personagem tem uma. Ela exige 3 cartas específicas.

**Condições:** fase de Estratégia, as 3 cartas na mão, **nenhuma carta principal no próprio campo** e não ter uma Magia Numeral sua ainda em vigor. Só a Visão Arcana do Mago fica em vigor.

**Ao ativar:**

1. As 3 cartas vão reveladas para o campo.
2. Todo o campo do oponente volta para a mão dele, junto com a carta Monstro. Se o Monstro já gastou os 3 usos, ele é descartado.
3. As 3 cartas são descartadas e o efeito acontece.
4. **O Combate é pulado.** Começa o turno seguinte, na Compra.

Uma Magia Numeral é resolvida por inteiro antes de qualquer outra ação.

---

## 7. Carta Monstro

- Fica na **Zona Monstro**, uma por vez. É posicionada na Estratégia.
- **Nunca luta.** Serve para ativar o efeito do personagem, na Estratégia ou no Combate.
- **1 uso por turno e 3 usos no total.** O Anjo é exceção: pode usar mais de uma vez no mesmo turno, respeitando os 3 no total.
- Continua na zona entre turnos. No fim do turno em que completa o 3º uso, vai para o descarte.
- Um Coringa com os 3 usos gastos **não pode ser posicionado de novo por ninguém**, mesmo que volte ao baralho e seja comprado.

---

## 8. Os 3 personagens originais

### 8.1 Mago: informação e controle

Expõe a mão do oponente e troca peças do campo.

| Carta | Fase | Efeito |
|---|---|---|
| **J · Revelação Forçada** | Estratégia | Escolha 1 carta da mão do oponente. Se estiver oculta, ela é revelada. Se já estiver revelada, ela é **descartada**. |
| **Q · Substituição Arcana** | Estratégia | Troque a carta principal de um slot por uma numeral (2 a 10, vale Ás transformado). O slot pode ser seu, ou do oponente se estiver revelado. A numeral vem da sua mão, ou da mão do oponente se estiver revelada. A nova carta entra revelada; a antiga volta para a mão do dono do slot. |
| **K · Destruição de Reforço** | Combate | Escolha um slot do oponente que ainda não lutou. Destrói **todas** as horizontais dele e remove os marcadores de combate das cartas do slot. Também funciona em slot só com marcador. |
| **Monstro · Ilusão Arcana** | Estratégia ou Combate | Copie o valor de uma carta principal revelada, de qualquer campo, para uma numeral principal do seu campo. Não pode mirar um Ás. |
| **Numeral · Visão Arcana (9, 9, 9)** | Estratégia | Revela agora a mão inteira do oponente. Durante todo o próximo turno, as cartas que ele comprar também chegam reveladas. |

### 8.2 Besta: agressão e recuperação

Recicla o descarte e ataca a mão do oponente.

| Carta | Fase | Efeito |
|---|---|---|
| **J · Recuperação Selvagem** | Compra | Pegue até 2 numerais (2 a 10) do descarte. Não vale Ás, magia nem Coringa. Chegam reveladas. O efeito entrega as cartas mesmo que a mão passe do limite. Exige pelo menos 1 numeral no descarte e espaço na mão, contando a vaga do próprio Valete. |
| **Q · Troca Predatória** | Estratégia | Troque a carta principal de um slot por uma numeral (2 a 10) do descarte. O slot pode ser seu, ou do oponente se estiver revelado. A nova carta entra **oculta**; a antiga vai para o descarte. |
| **K · Roubo Brutal** | Combate | Troque uma carta principal sua por uma do oponente. As duas precisam estar ocultas e continuam ocultas. |
| **Monstro · Fúria Selvagem** | Estratégia ou Combate | Escolha uma carta do seu campo, principal ou horizontal. O valor dela **dobra** neste turno. |
| **Numeral · Fúria Sanguinária (6, 6, 6)** | Estratégia | O oponente descarta a mão inteira e compra de volta o maior número entre 7 e o limite de mão dele. Até o fim do próximo turno, toda numeral **acima de 6** (7 a 10) que estiver na mão dele é descartada na hora, inclusive as recém-compradas. Ases e magias não são afetados. Com a Fusão ligada, vale também para o resultado de fusões. |

### 8.3 Anjo: crescimento e suporte

Acumula vantagens permanentes e protege o próprio campo.

| Carta | Fase | Efeito |
|---|---|---|
| **J · Benção Divina** | Compra | Busque um Ás no baralho e coloque na mão. Se não houver nenhum, o descarte é reembaralhado antes. Exige espaço na mão, contando a vaga do próprio Valete. |
| **Q · Visão Celestial** | Estratégia | Revele 1 carta oculta do oponente, da mão ou principal do campo. Se for J, Q, K ou Coringa, ela também fica **Trancada** até a próxima Compra: a magia não pode ser ativada e o Coringa não pode ser posicionado. |
| **K · Reforço Angelical** | Estratégia | Neste turno, você pode posicionar +1 carta horizontal. Acumula sem limite: 2 Reis permitem 3 horizontais no total. Podem ir todas no mesmo slot. |
| **Monstro · Proteção Divina** | Estratégia ou Combate | Escolha 1 slot seu. Até o fim do turno, as magias do oponente não podem mirá-lo. Pode repetir no mesmo turno, em outro slot, gastando mais um dos 3 usos. |
| **Numeral · Benção Eterna (3, 3, 3)** | Estratégia | **Permanente:** +1 no limite de mão e +1 no limite de compras por turno, quando a partida usa esse limite. Acumula a cada ativação. |

---

## 9. Personagens fora do escopo atual

Já funcionam no original. Documentados para quando entrarem no Neo.

### 9.1 Mosqueteiro: descarte e precisão

**Contador:** quantas cartas o Valete e a Rainha dele descartaram, sem contar a própria magia. Guarda os últimos 3 turnos.

| Carta | Fase | Efeito |
|---|---|---|
| **J · Tiro de Cobertura** | Estratégia | Descarte 1 carta da sua mão. Neste turno, você pode posicionar +1 horizontal. |
| **Q · Rajada Reveladora** | Estratégia | Descarte até 3 cartas da sua mão e revele até a mesma quantidade de cartas ocultas do oponente (mão ou campo), às cegas **[P-03]**. |
| **K · Tiro Certeiro** | Combate | Uma carta do campo do oponente perde 1 de valor por carta contada neste turno e no anterior. Repetir na mesma carta acumula. |
| **Monstro · Recarga Rápida** | Estratégia ou Combate | O próximo Valete ou Rainha deste turno descarta da mão do **oponente**, às cegas, em vez da sua. |
| **Numeral · Munição Infinita (9, 9, 9)** | Estratégia | No próximo turno, +1 no limite de mão por carta contada nos últimos 3 turnos. |

### 9.2 Palhaço: armadilhas e sabotagem

J, Q, K e Coringa dele **não são ativados**. São posicionados ocultos no campo, na Estratégia, e reagem sozinhos.

- **Na Estratégia**, reagem quando um efeito do oponente mira a carta, mesmo sem revelá-la.
- **No Combate**, reagem quando o slot é revelado.

| Carta | Onde vai | Mirada na Estratégia | No Combate |
|---|---|---|---|
| **J · Isca de Fumaça** | Só horizontal. Não conta no limite de horizontais | É descartada, dá **+5** à carta em que estava montada, e o Palhaço compra 1 carta se houver espaço | Vale 1 |
| **Q · Disfarce Duplo** | Só principal | Volta oculta para a mão, que é embaralhada | Copia o valor de uma carta revelada do campo do oponente, à escolha do Palhaço. Sem alvo, vale 1 |
| **K · Explosão de Fumaça** | Só principal | É descartada, e o Palhaço compra um Ás se houver espaço | Força **empate**. As cartas do slot do oponente voltam ocultas para a mão dele. Contra Torre, volta só o topo |
| **Coringa · Carta Palhaço** | Principal ou horizontal. Não usa a Zona Monstro | Volta oculta para a mão, que é embaralhada | Vale 15 |

- **Escudo do Valete:** se, na Estratégia, o oponente mirar a carta principal que está sob um Valete, o efeito é **bloqueado por completo**, a magia dele não é gasta e só o Valete reage.
- **Numeral · Mão de Ferro (7, 7, 7):** no próximo turno, o Palhaço pode transformar J, Q e K da mão em numerais 11, 12 e 13. A carta deixa de ser armadilha até ir para o descarte.

### 9.3 Piromante: combustão e dano em área

**Bola de Fogo:** contador próprio, guardado entre turnos. Teto de **20** (30 no modo Towers).

Cada magia oferece uma escolha: o efeito próprio, na fase da carta, **ou lançar a Bola de Fogo, sempre no Combate**.

| Carta | Fase do efeito próprio | Efeito próprio |
|---|---|---|
| **J · Combustão** | Compra | Descarta todos os 2, 3 e 4 da sua mão. A soma vai para a Bola de Fogo. |
| **Q · Roubo Flamejante** | Compra | Queima uma carta revelada do oponente valendo 2 a 10, da mão ou horizontal. O valor vai para a Bola de Fogo **[P-03]**. |
| **K · Queima do Reforço** | Combate | Queima uma horizontal do oponente que ainda não lutou. O valor vai para a Bola de Fogo. |
| **Monstro · Brasa** | Estratégia ou Combate | +5 na Bola de Fogo. |
| **Numeral · Chama Repartida (6, 6, 6)** | Estratégia | O próximo lançamento atinge os 3 slots, cada um com 1/3 do valor, arredondado para baixo. Fica armado até ser usado. |

**Lançamento** contra um slot do oponente:

- Bola **maior ou igual** ao total do slot: tudo ali é destruído.
- Bola **menor**: as cartas são descartadas e fica uma **brasa** com o valor restante. A brasa luta normalmente e desaparece ao sair do campo **[P-07]**.
- A Bola volta a 0, mesmo que o alvo esteja protegido ou vazio **[P-12]**.
- O Spotlight nunca altera o valor do combustível.

### 9.4 Druida: crescimento e simbiose

**Broto:** plantado com J, Q ou K na Estratégia, como carta principal, revelado, valendo 1. Só um por vez.

- **Cresce a cada troca de fase:** +1 por carta empilhada no Broto.
- Plantar outra carta empilha nele: +1 de valor na hora e +1 na taxa de crescimento.
- Não aceita horizontais e permanece entre turnos.
- Sai do campo, com todas as cartas, se **perder** um combate. No empate, hoje também sai **[P-04]**.
- Quando só resta o Broto no campo, o jogador pode escolher um slot vazio no lugar dele.

| Carta | Fase | Efeito |
|---|---|---|
| **J · Broto** | Estratégia | Só planta ou empilha. |
| **Q · Simbiose** | Estratégia | O Broto cai pela metade, arredondada para baixo, e uma carta sua ganha esse mesmo valor. Exige Broto valendo 2 ou mais. Em vez de ativar, pode plantar ou empilhar. |
| **K · Urtiga** | Combate | O Broto cai pela metade, arredondada para baixo, e uma carta do oponente perde esse mesmo valor. Exige Broto valendo 2 ou mais. Em vez de ativar, pode plantar ou empilhar na Estratégia. |
| **Coringa · Broto Espelhado** | Estratégia | Vai a um slot vazio seu com o valor atual do Broto, sem mudar depois. Exige Broto em campo **[P-09]**. |
| **Numeral · Fotossíntese (Ás, 3, 7)** | Estratégia | **Permanente e acumulável:** +1 no crescimento do Broto e nos marcadores de Simbiose e Urtiga. |

### 9.5 Glacial: congelamento e controle

**Carta congelada:**

- Não pode ser revelada por magia **[P-06]**. O combate revela normalmente.
- Se for magia, não pode ser ativada. Se for numeral, pode ser jogada e luta normalmente.
- Não recebe aumento de valor vindo de outro jogador. Reduções funcionam.
- Fica congelada até ser descartada ou descongelada.

**Descongelar:** na Estratégia, qualquer jogador pode descartar 1 carta não congelada da mão para descongelar uma carta **sua**.

**Reativação:** o Glacial pode ativar as próprias magias congeladas. O efeito acontece, a carta descongela e **fica na mão**. Só a ativação seguinte a gasta.

| Carta | Fase | Efeito |
|---|---|---|
| **J · Criogenar** | Estratégia | Congele 1 carta da mão ou principal do campo, de qualquer jogador. |
| **Q · Crioespinho** | Estratégia | Congele 1 carta do campo, de qualquer jogador. Sua: +2. Do oponente: −2. |
| **K · Crioescudo** | Combate | +1 em todas as suas cartas congeladas em campo e −1 em todas as do oponente **[P-03]**. |
| **K · Crioescudo** | Estratégia | Congele 1 carta sua, da mão ou do campo. |
| **Coringa · Criogolem** | **Só Combate** | Vai a um slot vazio seu valendo 8 + 1 por carta congelada em jogo (mãos e campos), sem mudar depois. Se ele próprio estava congelado, toda carta em campo do oponente recebe −2 **[P-09]**. |
| **Numeral · Criogênese (Ás, Ás, Ás)** | Estratégia | Congela todos os J, Q e K nas duas mãos. No próximo turno, os que forem comprados já chegam congelados **[P-11]**. |

---

## 10. Interações entre efeitos

| Situação | Resultado |
|---|---|
| **Proteção Divina** | Bloqueia Substituição Arcana, Destruição de Reforço, Troca Predatória, Roubo Brutal, Visão Celestial, Tiro Certeiro, Urtiga, Criogenar, Crioespinho, o −2 do Criogolem, Queima do Reforço e Bola de Fogo. Exceções: **[P-03]** |
| Magia bloqueada pela Proteção Divina | A magia não é gasta, com exceção da Bola de Fogo |
| **Carta congelada como alvo** | Não pode ser alvo de Revelação Forçada, Substituição Arcana, Roubo Brutal, Visão Celestial, Simbiose nem Urtiga. Troca Predatória: **[P-05]** |
| Troca (Mago Q, Besta Q) sobre **Torre** | Se o valor da carta trazida for igual ao do topo, ela entra na Torre. Se for diferente, ela não entra, e a Torre só perde o topo |
| Troca (Mago Q, Besta Q) sobre **Broto** | **[P-08]** |
| Tiro Certeiro e Crioescudo repetidos na mesma carta | Os marcadores se somam |
| Simbiose ou Urtiga repetida na mesma carta | O marcador novo substitui o anterior |

---

## 11. Variantes

Escolhidas antes da partida. Todas podem ser combinadas.

| Variante | Padrão | Ajustes |
|---|---|---|
| Cartas Monstro | **Ligada** | |
| Fusão | Desligada | 1 a 6 por turno (padrão 2) |
| Towers | Desligada | |
| Spotlight | Desligada | 1 a 3 números; positivo, negativo ou ambos |
| Reações | Desligada | 1 a 3 por fase (padrão 1) |

**Perfis rápidos:** *Básico* (só Monstro), *Avançado* (Monstro, Fusão e Towers), *Completo* (todas).

### 11.1 Fusão

Na Compra, junte 2 numerais (2 a 10) da mão em uma carta nova. Ases transformados não podem ser fundidos.

| Soma | Resultado |
|---|---|
| 4 a 10 | Numeral desse valor |
| 11 / 12 / 13 | Valete / Rainha / Rei, com a magia do seu personagem |
| 14 ou mais | Ás |
| **Ás cru + Ás cru** | Carta Monstro (só com Cartas Monstro ligadas) |

- A carta nasce revelada. Cartas reveladas também podem ser fundidas, e o resultado pode ser fundido de novo.
- No descarte, ela se desfaz nas cartas originais.

### 11.2 Towers

- Cada jogador ganha +1 no limite de mão (e começa com 9 cartas), +1 descarte e +1 no limite de compras, se este estiver ligado. O baralho ganha 20 numerais e 2 Ases.
- **Formar:** na Estratégia, empilhe 2 ou mais cartas de mesmo valor em um slot vazio, ou sobre uma carta de mesmo valor sem horizontais. Vale Ás transformado; não vale carta congelada.
- **Reforçar:** adicione 1 ou mais cartas do mesmo valor a uma Torre sua, mesmo formada em turno anterior.
- Os 3 slots podem ser Torres.
- **Valor:** a soma de todas as cartas. É sempre revelada e não aceita horizontal.
- **Combate contra carta comum:** a Torre perde só a carta do topo, vencendo ou perdendo.
- **Torre contra Torre:** as duas são descartadas inteiras.
- Torres com 2 ou mais cartas permanecem entre turnos, mesmo quando a disputa fecha.
- **Ataque à Torre:** se só um jogador tem Torre, e ela é a única coisa no campo dele, a fase é anunciada com esse nome. A mesma Torre é atacada a cada combate, perdendo o topo.

### 11.3 Spotlight

- A cada turno, são sorteados 1 a 3 números diferentes, de 2 a 10.
- **Positivo:** cartas desse valor valem **×3**. **Negativo:** valem **1**. Com os dois ligados, cada número sorteia o seu.
- Vale para combate, Torres e Magia Numeral. Um 9 em destaque deixa de contar como 9 para a Visão Arcana.

### 11.4 Reações

- É a 4ª etapa da [sequência de ativação](#51-sequência-de-ativação), depois do anúncio e da escolha do alvo.
- Se o oponente tem na mão uma carta da **mesma letra** da magia anunciada, ele tem **3 segundos** para reagir.
- **Reagiu:** o efeito é anulado e as duas cartas são descartadas.
- **Não reagiu:** o efeito acontece normalmente.
- Sem carta para reagir, ou com o limite da fase esgotado, a magia é anunciada, mas não há tempo de reação.
- Não vale para Magia Numeral nem efeito de Monstro.
- Carta **Trancada** pela Visão Celestial não pode reagir. Se for a única da mesma letra, a magia é anunciada, mas não há tempo de reação.
- Reagir com carta congelada: **[P-10]**.

---

## 12. Modos, opções e telas

### 12.1 Modos

- **Contra a IA** (padrão), **Hotseat** (2 pessoas no mesmo aparelho) e **Espectador** (IA contra IA).
- Online nunca foi implementado no original.

### 12.2 Opções da partida

| Opção | Padrão | Valores |
|---|---|---|
| Descartes por turno | 4 | 4 a 8 |
| Limite de compras por turno | Desligado | 1 a 8. Não afeta cartas ganhas por magia |
| Shuffle automático | Ligado | |
| Pausa após magias | Desligada | 1 a 5 s. É o aviso com timer da [sequência de ativação](#51-sequência-de-ativação), antes do efeito. Escurece a tela, destaca a carta ativada e explica o efeito |
| Inspeção de carta | Ligada | Fecha sozinha: sem timer (padrão) ou 8 a 30 s, com espera de 5 a 20 s para reabrir |
| Velocidade de pensamento da IA | 100% | 30% a 300% |

### 12.3 Fluxo de telas

Abertura → Início → Configuração → Personagens → Resumo → Partida.

- **Partida Rápida** repete a última configuração e vai direto à escolha de personagens.
- Do Início também se acessa Regras (com busca), Personagens (fichas), Configurações e Estatísticas.
- **Fim de partida:** vitória, depois *Revanche* ou *Escolher Personagens*.
- **Estatísticas:** vitórias e derrotas por personagem, só de partidas contra a IA que chegaram ao fim. Sair no meio não registra nada.

### 12.4 O que a partida precisa mostrar

- Turno, fase, vidas, pontos da disputa e quem vira primeiro.
- Quantidade de cartas na mão e limite, baralho e Cemitério (consultável).
- Prontidão dos dois jogadores.
- Efeitos em vigor e quanto duram; a última magia de cada jogador.
- **Palavras-chave** (estados da carta): Revelada, Ás Transformado, Trancada, Congelada, Fusão, Proteção Divina, Spotlight (+ e −) e marcadores. No original, cada uma é um selo com ícone na carta, que explica o que significa; vários podem aparecer juntos. Segurar uma carta do campo por 1,5 s abre a inspeção, com todos os efeitos e a conta do valor. No Neo o visual é o **Selo** (escolhido em 2026-12-25): selos redondos carimbados na borda esquerda da carta; segurar a carta a traz para perto, com o nome e a explicação de cada selo ao lado. Cada palavra-chave tem uma cor só dela (escolhida em 2026-12-25): Revelada turquesa `3FE0D0`, Ás Transformado verde `6CD67A`, Trancada laranja-dourado `F0A92E`, Proteção Divina rosa `FF9BD5`, Fusão roxo `B184FF`, Spotlight + amarelo-limão `F4EC4A`, Spotlight − cinza `9BA0B5`, Fúria Selvagem laranja forte `FF7A2F`. Na carta oculta o selo fica no verso e passa para a face quando ela vira no combate. O toque longo está em 0,30 s, como no protótipo (no original, 1,5 s); o tempo ainda não foi confirmado. **Glossário** (pedido em 2026-12-25): botão abaixo de Opções que mostra o que cada palavra-chave faz, com as que o jogador não vê em nenhuma carta escurecidas. Contam os dois campos e as duas mãos (na do oponente, só as reveladas). Um botão no próprio Glossário oculta as que não estão à vista e volta a mostrar todas; a escolha fica guardada e o jogo começa mostrando todas. Está no jogo, aprovado pelo criador em 2026-12-25.
- Valor final da carta com a conta detalhada: **verde** se subiu, **vermelho** se caiu.
- **Inspeção:** segurar uma carta do campo por 1,5 s abre a carta ampliada com cada efeito explicado e pausa o jogo. Não vale para cartas ocultas da IA.
- Log de ações filtrável, usando os nomes dos personagens.
- Informação oculta nunca vaza, nem no log.
- Aviso antes de sair da Estratégia com magia ou Monstro ainda disponível. Avisa, não bloqueia.

### 12.5 Controles aprovados

- Posicionar por **arrastar ou tocar**, com opção de usar só um deles.
- Arrastar uma magia até o alvo a ativa, nas magias que só pedem um alvo. Ao soltar, o alvo já está escolhido e a [sequência de ativação](#51-sequência-de-ativação) começa pelo anúncio.
- A **Substituição Arcana** pede duas escolhas, e é toda por toque: a magia, depois a numeral que entra, depois o slot. As opções válidas acendem a cada passo. Feitas as escolhas, a sequência de ativação começa pelo anúncio.
- Arrastar um Ás sobre uma carta transforma; arrastar uma numeral sobre outra funde.
- Dois toques no Coringa da mão o posicionam; dois toques em um slot desfazem o posicionamento.
- Nenhuma ação é aceita enquanto o anúncio de troca de fase está na tela.

---

## 13. IA e identidade visual do original

### 13.1 IA

Há um único nível de dificuldade. Ela segue as mesmas regras e decide com base na própria mão, no descarte e nas cartas reveladas.

- Coloca pelo menos 2 cartas no campo sempre que pode, mesmo abrindo mão da Magia Numeral.
- Guarda cartas para a Magia Numeral a partir de 2 das 3.
- Funde só quando há necessidade concreta.
- Guarda o último uso do Monstro, a menos que esteja perdendo em vidas ou o ganho seja alto.
- Arrisca mais quando perde em vidas e se poupa quando vence por 2 ou mais.
- No combate, se conhece o valor do slot do oponente, tende a responder com a **menor carta que vence**. Sem saber, estima a chance de cada slot e às vezes varia a escolha.
- Pensa mais quando está em desvantagem. Reage a magias em 50% das vezes.

### 13.2 Base visual já aprovada no original

Registro do que existe, como ponto de partida. **O visual do Neo ainda será definido por protótipos.**

**Tema:** mágico, semimedieval, escuro, com pergaminho, dourado envelhecido e runas (ᚱ ᛟ ᚻ ᛗ).

| Uso | Cor |
|---|---|
| Fundo | `#0F1113` |
| Pergaminho / painéis | `#1E1A16` |
| Dourado das runas | `#C59E4F` |
| Texto / texto secundário | `#EFE7D6` / `#BFB6A6` |
| Separadores | `#8F6A30` |
| Positivo / negativo | `#6CC47A` / `#D45D4A` |
| Compra / Estratégia / Combate | `#6CC47A` / `#C59E4F` / `#D45D4A` |

**Títulos:** Playfair Display.

**Cartas:** numerais claras (`#EFE7D6`) com naipe vermelho ou preto; magias escuras com texto e borda dourados; verso na cor do personagem, com runas nos cantos.

**Logo:** MAGISPE seguido de um "L" por personagem, cada um na sua cor. Com 3 personagens: MAGISPE**LLL** em azul, vermelho e dourado.

| Personagem | Cor | Destaque | Ícone | Motivo das magias |
|---|---|---|---|---|
| Mago | `#4A90E2` | `#6BB6FF` | Varinha | Portal girando com runas e anéis de energia |
| Besta | `#E24A4A` | `#FF6B6B` | Rosto da besta | Rasgos de garra, mordida e tremor errático |
| Anjo | `#E2B84A` | `#FFD76B` | Auréola com 3 traços e duas asas | Colunas de luz, penas e clarão |
| Mosqueteiro | `#8C9199` | `#C3C9D1` | Mira | Projéteis e ricochete |
| Palhaço | `#3B4CCB` | `#E23F5C` | Chapéu de bobo | Fumaça e riso; azul e vermelho sem degradê |
| Piromante | `#CC5500` | `#FF8033` | Chama | Fogo; a carta queima e se despedaça |
| Druida | `#0F8A19` | `#3FD452` | Broto | Gavinhas e folhas |
| Glacial | `#0ADEFF` | `#7FF2FF` | Floco de neve | Cristais; o gelo quebra ao descongelar |

**Momentos com animação própria:**

- **Cartas:** impacto ao pousar no campo, giro 3D ao revelar, voo até o descarte, retorno do descarte ao baralho.
- **Efeitos:** roleta de números no Ás, estilhaços na Destruição de Reforço, correntes na carta Trancada, reunião das 3 cartas na Magia Numeral, X gigante na magia anulada.
- **Combate:** cartas escolhidas flutuam, valores aparecem dos dois lados das espadas, tremor e clarão ao fechar a disputa.
- **Vidas:** o coração racha e se esvazia; na última vida, em câmera lenta.
- **Turno:** anúncio temático por fase, contador tipo hodômetro, selo rúnico de "Pronto".

**Preferências que você já expressou:** efeitos grandes e fáceis de notar, ligados à identidade do jogo, nunca discretos ou genéricos. O jogador pode desligar animações, partículas, tremor e clarão.

**Som:** cada magia, Monstro e Magia Numeral de cada personagem tem som próprio. O original não tem música.

### 13.3 Decisões visuais do Neo

| Data | Decisão |
|---|---|
| 23/12/2026 | **Todo efeito funciona nas duas direções:** quando você o usa contra o oponente e quando o oponente o usa contra você. Vale para todas as animações, as que já existem e as próximas. |
| 23/12/2026 | **Efeitos contidos:** sem exagero de faíscas, brilho ou tremor. |
| 23/12/2026 | **Anúncio de magias = Voz:** o nome sai letra por letra e se forma em arco sobre a carta; o tempo de pausa ou de reação vai apagando as letras. |
| 23/12/2026 | **A carta alvo fica destacada** quando uma magia que a mira pode ser anulada. |
| 24/12/2026 | **Contra-ataque = Corte:** a carta de quem reage sai da mão girando e corta a magia ao meio. |
| 24/12/2026 | **Q do Mago = Redesenho (versão original):** a Rainha se desfaz em dois traços de giz, que apagam os dois desenhos e os refazem trocados. A versão com círculos mágicos foi descartada. |
| 24/12/2026 | **Escolhas da Substituição Arcana = tudo por toque:** magia, numeral e slot, nessa ordem. |
| 24/12/2026 | **Giro aprovado e encerrado:** o arremesso da carta da mão para o campo fica como está no jogo, em todos os casos. Isso inclui os que o Motion Lens ainda acusa: as [16 quinas](art-previews/quinas-do-giro-2026-12-24/index.html) e as 8 saídas fora da direção da mão. |
| 24/12/2026 | **K do Mago = Enxame:** o Rei explode em sete mísseis mágicos de luz, que giram em roda e disparam em rajada; o último estoura o reforço. |
| 24/12/2026 | **Ícone do ritmo do combate = Leque:** fica flutuando à esquerda, abaixo do baralho. Um toque abre os outros dois modos com o nome, e outro toque escolhe. |
| 24/12/2026 | **No máximo 3 figuras por personagem:** o desenho de cada personagem tem até 3 figuras diferentes, e não mais. Peças iguais contam juntas como uma figura. Exemplo, o Anjo: a auréola, os 3 traços e as duas asas são 3 figuras. |
| 24/12/2026 | **Ícone do Anjo = Dos lados:** auréola pequena e fina, 3 traços finos acima dela e duas asas pequenas, uma de cada lado, sem encostar na auréola. É a opção 3 da [folha](art-previews/icone-anjo-2026-12-24/anjo-folha-2.png) e do [vídeo](art-previews/icone-anjo-2026-12-24/icone-anjo-2.mp4). As opções Embaixo e Abertas foram descartadas. |
| 24/12/2026 | **Entrada da Magia Numeral = Guilhotina (base):** uma a uma, as três cartas saltam da mão e param em pé no ar, cada uma acima do seu slot; sobem mais um pouco e despencam juntas, em um golpe só. [Vídeo](art-previews/magia-numeral-2026-12-24/guilhotina.mp4). |
| 24/12/2026 | **Entrada extra da Magia Numeral = Por baixo da mesa:** as três cartas mergulham na mesa, correm por baixo dela como calombos e rompem para cima nos slots, antes de bater juntas. É uma alternativa à Guilhotina: o jogador escolhe qual das duas usar, antes da partida. [Vídeo](art-previews/magia-numeral-2026-12-24/por-baixo-da-mesa.mp4). |
| 24/12/2026 | **Equipamento de efeitos:** antes da partida, o jogador equipa um efeito para cada tipo: lançamento da carta, chegada ao slot, Magia Numeral, fonte e outros futuros. Cada efeito vale para o personagem escolhido ou, se for universal, para todos. A fonte é universal. A tela é a **Roda** (escolhida entre três): quatro abas mostram o que está equipado, as opções da aba aberta giram numa roda e a do alto é a equipada; cada escolha se demonstra na mesa. Abre antes de cada partida, inclusive na revanche. Lançamento e Chegada saíram do menu Opções: só se escolhem na Roda. |
| 24/12/2026 | **Efeito da Visão Arcana = Olho:** as três cartas se fundem numa linha, que se abre num olho gravado, com a estrela do verso das cartas do Mago na pupila. Ele olha para o campo do oponente, e as cartas voltam para a mão; depois percorre a mão, e cada carta se revela quando é vista. Fecha, e as três vão para o Cemitério. [Vídeo](art-previews/magia-numeral-2026-12-24/olho.mp4). Onda, Números e Mesa que tomba foram descartadas porque não têm nada de visão nem de arcano; o processo está em [mesa-que-tomba.md](prompts/mesa-que-tomba.md) e [onda-e-numeros.md](prompts/onda-e-numeros.md). |
| 24/12/2026 | **Piromante:** os efeitos dele usarão a ideia do Cometa e dos Três dardos, as outras duas opções do K do Mago: [receita dos dois](prompts/misseis-magicos.md). |
| 23/12/2026 | O círculo rotatório de runas não foi usado no anúncio e ficou guardado para uso futuro: [prompt do círculo arcano](prompts/circulo-arcano.md). |

---

## 14. Textos antigos corrigidos

O que ainda aparece em telas ou documentos do original e **não vale**:

| Texto antigo | Regra real |
|---|---|
| Compra-se 1 carta por turno | Compra-se até encher a mão |
| Ás cru vale 14 em combate | Ás cru não entra em campo |
| Escolha livremente um número de 2 a 10 para o Ás | Copia o valor de uma carta sua |
| Revelação Forçada é de Compra e só descarta com a mão toda revelada | É de Estratégia e descarta qualquer carta já revelada |
| Destruição de Reforço remove 1 horizontal | Remove todas do slot e os marcadores |
| Ilusão Arcana copia qualquer carta revelada | Só cartas principais em campo |
| Troca Predatória entra revelada | Entra oculta |
| Visão Celestial pode revelar carta da sua mão | Só cartas do oponente |
| Só 1 Torre por turno | Até 3 |
| Fusão: 1 a 4 por turno, padrão 1 | 1 a 6, padrão 2 |
| Tiro Certeiro reforça carta sua | Enfraquece carta do oponente |
| Bola de Fogo pode ser lançada em qualquer fase | Só no Combate |
| Roubo Flamejante é de Estratégia | É de Compra |
| Simbiose e Urtiga podem aumentar o Broto em 2 | Essa opção foi removida; a carta pode ser plantada |
| Descongelar vale para carta do oponente | Só para carta sua |
| Personagem "Coringa" | Chama-se **Palhaço**; "Coringa" é só a carta física |
| Vencer um combate faz o oponente descartar 1 carta (tutorial) | Não existe |

---

## 15. Pendências para o criador

Os comportamentos de P-03 a P-12 foram confirmados executando o motor original. Até você responder, o GDD só registra o que o jogo faz hoje.

P-01 e P-02 foram respondidas em 22/12/2026, assim como a parte da P-10 sobre carta Trancada (ver [Mudanças em relação ao original](#mudanças-em-relação-ao-original)). De P-03 a P-12, nenhuma afeta Mago, Besta ou Anjo entre si. A P-15 afeta: veio da sequência de ativação das magias, em 23/12/2026. A P-13 (arrastar a magia até o alvo continua valendo) e a P-14 (o aviso com timer é a Pausa após magias) foram respondidas no mesmo dia.

- **P-03 · Proteção Divina.** Não bloqueia a Rajada Reveladora nem o −1 do Crioescudo. No Roubo Flamejante, o jogo sempre verifica o slot 1, não o slot da carta. Deve bloquear os três?
- **P-04 · Broto no empate.** Você pediu que ele só saísse "se for derrotado", e a tela de Regras diz que o empate o mantém. Hoje o empate o destrói. Deve ficar?
- **P-05 · Troca Predatória em carta congelada.** Hoje é permitida; as trocas do Mago e o Roubo Brutal não permitem. Deve ser bloqueada?
- **P-06 · Visão Arcana em carta congelada.** Hoje revela, embora carta congelada "nunca possa ser revelada". Deve revelar?
- **P-07 · Brasa e Magia Numeral.** Se uma Magia Numeral devolve o campo à mão, a brasa vai junto e pode ser jogada de novo. Deve desaparecer?
- **P-08 · Trocas sobre o Broto.** Hoje a numeral toma o lugar do topo e o slot continua tratado como Broto. Qual deve ser o resultado?
- **P-09 · Broto Espelhado e Criogolem como horizontal.** O motor aceita, mas a carta fica sem valor. Deve ser proibido ou valer o valor normal?
- **P-10 · Reagir com carta congelada.** Hoje pode, embora ela não possa ser ativada. Deve poder?
- **P-11 · Criogênese.** O texto fala em congelar "a próxima magia" comprada; o jogo congela todas as do turno. Qual vale?
- **P-12 · Bola de Fogo em slot vazio.** Hoje pode ser mirada e é gasta sem efeito. Deve ser impedida?
- **P-15 · Anúncio do efeito de Monstro.** Ele não aceita reação. Também é anunciado como as magias J, Q e K? (A parte da Magia Numeral foi respondida em 24/12/2026: é anunciada, sem reação e sem timer.)
