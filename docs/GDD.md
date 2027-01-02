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
| Personagens | **Mago, Besta e Anjo** (os 3 originais) e **Mosqueteiro**, com as 5 magias de cada um. Você joga com qualquer um dos quatro e enfrenta qualquer um dos outros três |
| Regras | Iguais às do original, com as mudanças abaixo |
| Primeiro modo de jogo | Contra a IA |
| Orientação | "Em geral é de pé"; a definição depende de protótipos |
| O que é 3D | Em aberto; protótipo com as 3 opções (mesa e cartas; mesa, cartas e personagens; personagens que lutam) |

Os outros 5 personagens estão documentados na [seção 9](#9-os-outros-5-personagens) porque já existem e funcionam no original. Desses, só o Mosqueteiro já está no Neo, como oponente. Palhaço, Piromante, Druida e Glacial não fazem parte da primeira entrega.

### Mudanças em relação ao original

Decididas por você em 22/12/2026, exceto o anúncio, de 23/12/2026. As regras deste documento já as incluem.

| Regra | No original | No Neo |
|---|---|---|
| **Recuperação Selvagem** (Besta J) | Exige 2 numerais no descarte | Ativa com **1 ou mais** |
| **Bênção Eterna** (Anjo 3, 3, 3) | Só aumenta o limite de mão | Também dá **+1 no limite de compras por turno**, quando ele está ligado |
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

A fase termina quando os dois marcam **Pronto**. Nas Opções, dentro da pausa, cada jogador escolhe como prefere jogá-la:

- **Descarte:** *Tocar* (marcar as cartas e confirmar no botão Descartar; é o padrão) ou *Arrastar* (soltar a carta no Cemitério).
- **Compra:** *Automática* (a mão se enche sozinha; é o padrão) ou *Manual* (cada toque no baralho compra 1 carta, também no começo do turno).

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

Com 2 cartas ou mais no campo, o jogador escolhe o slot. Com uma ou nenhuma, vale o **ritmo do combate**, que ele troca nas três palavras acima do "Lutar", que só aparecem nessa hora, ou na tela de opções principal:

- **Esperar** (padrão): o jogo espera o jogador tocar em "Lutar". A pausa também serve para usar magias de Combate.
- **Pular:** a escolha é automática, sem espera.
- **Escolher:** o jogador escolhe mesmo assim, e pode ser um slot vazio.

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

**Efeito de Monstro:** é anunciado como as magias J, Q e K e escolhe o alvo do mesmo jeito, mas não aceita reação nem tem aviso com timer (respondido em 2026-12-25).

---

## 6. Magia Numeral

Cada personagem tem uma. Ela exige 3 cartas específicas.

**Condições:** fase de Estratégia, as 3 cartas na mão, **nenhuma carta principal no próprio campo** e não ter uma Magia Numeral sua ainda em vigor. Só a Visão Arcana do Mago fica em vigor.

**Ao ativar:**

1. As 3 cartas vão reveladas para o campo.
2. Todo o campo do oponente volta para a mão dele, junto com a carta Monstro, que volta **com os 3 usos cheios** e pode ser posicionada e usada de novo. Se o Monstro já gastou os 3 usos, ele é descartado.
3. As 3 cartas são descartadas e o efeito acontece.
4. **O Combate é pulado.** Começa o turno seguinte, na Compra.

Uma Magia Numeral é resolvida por inteiro antes de qualquer outra ação.

---

## 7. Carta Monstro

- Fica na **Zona Monstro**, uma por vez. É posicionada na Estratégia.
- **Nunca luta.** Serve para ativar o efeito do personagem, na Estratégia ou no Combate.
- **1 uso por turno e 3 usos no total.** O Anjo é exceção: pode usar mais de uma vez no mesmo turno, respeitando os 3 no total.
- Continua na zona entre turnos. No fim do turno em que completa o 3º uso, vai para o descarte.
- **Coringa nunca volta gasto:** ao sair da Zona Monstro, para a mão ou para o Cemitério, ele recomeça com os **3 usos cheios**, e quem o tiver pode posicioná-lo e usá-lo de novo.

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
| **J · Bênção Divina** | Compra | Busque um Ás no baralho e coloque na mão. Se não houver nenhum, o descarte é reembaralhado antes. Exige espaço na mão, contando a vaga do próprio Valete. |
| **Q · Visão Celestial** | Estratégia | Revele 1 carta oculta do oponente, da mão ou principal do campo. Se for J, Q, K ou Coringa, ela também fica **Trancada** até a próxima Compra: a magia não pode ser ativada e o Coringa não pode ser posicionado. |
| **K · Reforço Angelical** | Estratégia | Neste turno, você pode posicionar +1 carta horizontal. Acumula sem limite: 2 Reis permitem 3 horizontais no total. Podem ir todas no mesmo slot. |
| **Monstro · Proteção Divina** | Estratégia ou Combate | Escolha 1 slot seu. Até o fim do turno, as magias do oponente não podem mirá-lo. Pode repetir no mesmo turno, em outro slot, gastando mais um dos 3 usos. |
| **Numeral · Bênção Eterna (3, 3, 3)** | Estratégia | **Permanente:** +1 no limite de mão e +1 no limite de compras por turno, quando a partida usa esse limite. Acumula a cada ativação. |

---

## 9. Os outros 5 personagens

Já funcionam no original. O Mosqueteiro já está no Neo como oponente, com J, Q, K, Monstro e Magia Numeral; ainda falta o golpe próprio dele. Os outros 4 estão documentados para quando entrarem.

### 9.1 Mosqueteiro: descarte e precisão

"Pistoleiro", nome usado nas anotações da Expedição, é o próprio Mosqueteiro (resposta do criador, 28/12/2026).

**Contador:** quantas cartas o Valete e a Rainha dele descartaram, sem contar a própria magia. Guarda os últimos 3 turnos. Na tela, é um tambor pequeno ao lado do baralho, com a soma dos 3 turnos.

| Carta | Fase | Efeito |
|---|---|---|
| **J · Tiro de Cobertura** | Estratégia | Descarte 1 carta da sua mão. Neste turno, você pode posicionar +1 horizontal. |
| **Q · Rajada Reveladora** | Estratégia | Descarte até 3 cartas da sua mão e revele até a mesma quantidade de cartas ocultas do oponente (mão ou campo), às cegas **[P-03]**. |
| **K · Tiro Certeiro** | Combate | Uma carta do campo do oponente perde 1 de valor por carta contada neste turno e no anterior. Repetir na mesma carta acumula. |
| **Monstro · Recarga Rápida** | Estratégia ou Combate | O próximo Valete ou Rainha deste turno descarta da mão do **oponente**, às cegas, em vez da sua. |
| **Numeral · Munição Extra (9, 9, 9)** | Estratégia | No próximo turno, +1 no limite de mão por carta contada nos últimos 3 turnos. |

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
- **Expedição** (modo novo do Neo, ainda não construído): começa com Mago, Anjo e Mosqueteiro liberados e segue até a pessoa perder, sem um fim (respostas do criador, 28/12/2026).
  - **Recordes:** pontuação, número de batalhas vencidas e o maior valor que uma carta alcançou, contando [Torre](#112-towers) e [Spotlight](#113-spotlight).
  - **Pontuação:** dão pontos vencer combates, tirar vidas e terminar a batalha sem perder vida. Os valores ainda não foram definidos.
  - **Dificuldade:** sobe com o oponente jogando melhor e ganhando relíquias. A curva ainda não foi definida.
- **Conquistas** (ainda não construídas): 80 no total, por ora (resposta do criador, 28/12/2026). A lista ainda não foi definida.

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
- **Tela de título (Mesa, escolhida em 2026-12-25):** um oponente sorteado a cada abertura, entre todos os que existem, aparece no escuro; a mesa se desenha, o nome é escrito e os botões são cartas na mão: Novo Jogo, Partida Rápida e, desde 2026-12-30, Regras. As duas primeiras voam para a mesa com o Giro; Regras abre a tela dela. O sorteio vale só para esta tela: quem se enfrenta é o escolhido na tela de escolha de personagem. O nome tem um L por personagem, na cor dele, e se ajusta sozinho a cada personagem novo. Novo Jogo e Partida Rápida levam à tela de escolha de personagem. Código em `scripts/ui/title.gd`.
- **Tela de escolha de personagem (Cartas na mão, escolhida e aprovada em 2026-12-28):** vem depois do título e antes da tela de efeitos. Cada personagem é uma carta. A primeira lançada é você, a segunda é o oponente, e quem cai na mesa se levanta da carta. A mão corre: as cartas ficam grandes, poucas por vez, e se arrasta para o lado para ver as outras, para caber muito mais personagens que os 4 de hoje. Para o oponente, a mão ganha a carta "?" do aleatório nas duas pontas: é a primeira e a última. "Voltar" desfaz. Os dois são sempre diferentes. O sorteado só aparece quando a partida começa: até lá a tela de efeitos mostra "Aleatório" e só os seus efeitos. A tela abre com a última escolha; na primeira vez, vazia. Os quatro podem ser o oponente; o Mago, desde 2027-01-01. Código em `scripts/ui/choose.gd`.
- Do Início também se acessa Regras (com busca), Personagens (fichas), Configurações e Estatísticas.
- **Cemitério aberto = Espalhadas** (escolhida em 2026-12-29): tocar no monte abre as cartas em fileiras grandes. Cartas do mesmo valor se empilham, e um selo diz quantas cópias estão lá. A pilha da carta que saiu por último vem primeiro, e um botão reordena do 2 ao Ás. Cada carta tem a cor de quem a usou, e o anel do selo tem um pedaço por cópia, na mesma cor. Aprovado em 2026-12-29. "Folhear" e "Quadro" foram descartadas. Só abre quando o jogo espera por você, e fecha sozinho quando o oponente usa uma magia. Código em `scripts/ui/graveyard.gd` (`demo=cemiterio`).
- **Tela de pausa = Duas barras** (escolhida em 2026-12-29): o sinal de pausa cai dos dois lados do oponente, com Reiniciar e Sair; Continuar e Opções ficam embaixo e, desde 2026-12-30, Regras e Personagens numa segunda fileira; a mesa continua à vista. Opções abre as mesmas opções da partida e volta para a pausa. "Mesa virada" e "Partida na carta" foram descartadas. **Abre pela placa do turno** (escolhido em 2026-12-29): ela ganha o sinal de pausa, e o botão Opções sai da mesa. No golpe a placa não responde. **Reiniciar e Sair pedem dois toques:** o primeiro troca a palavra por "Certeza?", o segundo confirma e tocar em outro lugar cancela. Reiniciar recomeça a partida com os mesmos personagens; Sair volta ao título. A partida largada no meio não entra nas estatísticas. **O Voltar do Android abre a pausa** a qualquer momento da partida e, com ela aberta, continua a partida. **Sair do aplicativo no meio da partida pausa sozinho:** quem volta encontra a pausa aberta. Código em `scripts/ui/pause.gd`; prova em `demo=pausa`.
- **Registro das jogadas** (aprovado em 2026-12-29): as 3 últimas jogadas ficam escritas no espaço vazio à esquerda de Opções e Glossário; tocar nelas abre o registro completo. O registro em perspectiva, escrito no tampo, foi recusado: a folha é reta. Só abre quando o jogo espera por você, e fecha sozinho quando o oponente usa uma magia. Código em `scripts/ui/journal.gd`; as frases, em `scripts/ui/tale.gd` (`demo=registro`).
- **Tutorial = os três jeitos** (decisão em 2026-12-29): Mão na mão, Assistir e Desafios. Abrem na aba Tutorial da tela de opções principal e voltam para ela. A partida da aula é sempre Mago contra Besta, com as cartas arrumadas, e não muda as opções nem as estatísticas de quem joga. A placa do turno pausa a aula: Reiniciar a recomeça, Sair volta para a aba, e Opções não aparece. Código em `scripts/ui/lesson.gd` e `lesson_hands.gd`, `lesson_watch.gd` e `lesson_dares.gd` (`demo=tutorial opcao=1..3`).
- **Opções principal** (em 2026-12-29): entram Idioma, Som (volume dos efeitos e mudo), Vibração, Efeitos visuais (tremor, clarão e partículas), Desempenho (30 ou 60 quadros por segundo e qualidade da imagem), as opções da partida, que continuam também dentro dela, e a aba de tutorial. **Forma = O oponente mostra** (escolhida em 2026-12-29): a mesa continua viva em cima e mostra cada mudança na hora; embaixo ficam as escolhas e uma fila de sinais, um por assunto; no título, abre pela engrenagem no canto. "Mão de assuntos" e "Folha corrida" foram descartadas. Estilos de efeito abre a Roda e volta para cá; Reações já vale na primeira partida. Código em `scripts/ui/settings.gd` (`demo=config`). As escolhas do aparelho moram em `scripts/ui/prefs.gd`. Por ora o celular não vibra em momento nenhum (decisão em 2026-12-29): Vibração só guarda a escolha. A opção Animações saiu da tela (decisão em 2026-12-29).
- **Idiomas = português e inglês** (decisão em 2026-12-29): em inglês, os nomes dos personagens e das magias também são traduzidos. Na primeira abertura vale o idioma do celular: português abre em português, qualquer outro abre em inglês. As traduções moram em `scripts/ui/lang.gd`; as palavras desenhadas nas cartas, em `prototypes/visual_base/tools/ingles/folhas.py`.
- **Tela de Regras = Cartas na mesa** (escolhida em 2026-12-29): cada assunto é uma carta deitada na mesa; a tocada levanta, vira e traz a explicação no verso. A busca deixa só as que servem. "A mesa explica" e "Perguntas" foram descartadas. **Entradas (escolhidas em 2026-12-30):** a terceira carta da mão do título, "Regras", e a placa Regras da pausa. Código em `scripts/ui/rulebook.gd`; os textos, em `scripts/ui/help_text.gd` (`demo=ajuda`).
- **Fichas dos personagens = Na mão** (escolhida em 2026-12-29): o personagem em cima e as cinco cartas dele em leque; a tocada sobe e conta o efeito. "Folha" e "Lado a lado" foram descartadas. **Entradas (escolhidas em 2026-12-30):** o livrinho no canto de cada carta da escolha de personagem, que abre na ficha daquele personagem, e a placa Personagens da pausa, que abre na sua. Código em `scripts/ui/profiles.gd` (`demo=ajuda`).
- **Tela de fim (Mesa Erguida, escolhida em 2026-12-28):** a mesa se levanta e vira o placar. Mostra vitória ou derrota, os turnos, as vidas que sobraram a quem venceu (na derrota, as do oponente), os combates vencidos por cada um e o seu maior golpe. **Revanche** começa direto, contra o mesmo oponente e com os mesmos efeitos, sem passar pela tela de efeitos. **Escolher Personagens** abre a tela de escolha, com a última escolha, e depois a de efeitos. **Voltar ao título** recomeça do início. Não mostra o total de vitórias e derrotas. Código em `scripts/ui/ending.gd`.
- **Estatísticas:** vitórias e derrotas por personagem, só de partidas contra a IA que chegaram ao fim. Sair no meio não registra nada. Decisões do criador (28/12/2026):
  - Cada vitória e cada derrota guarda também contra qual personagem foi.
  - Só conta o personagem de quem joga. O personagem usado pela IA não ganha vitória nem derrota própria.
  - Partida já decidida pelas regras conta, mesmo que a pessoa feche o jogo durante a animação final.

### 12.4 O que a partida precisa mostrar

- Turno, fase, vidas, pontos da disputa e quem vira primeiro.
- Quantidade de cartas na mão e limite, baralho e Cemitério (consultável).
- Prontidão dos dois jogadores.
- Efeitos em vigor e quanto duram; a última magia de cada jogador.
- **Palavras-chave** (estados da carta): Revelada, Ás Transformado, Trancada, Congelada, Fusão, Proteção Divina, Spotlight (+ e −) e marcadores. No original, cada uma é um selo com ícone na carta, que explica o que significa; vários podem aparecer juntos. Segurar uma carta do campo por 1,5 s abre a inspeção, com todos os efeitos e a conta do valor. No Neo o visual é o **Selo** (escolhido em 2026-12-25): selos redondos carimbados na borda esquerda da carta; segurar a carta a traz para perto, com o nome e a explicação de cada selo ao lado. Cada palavra-chave tem uma cor só dela (escolhida em 2026-12-25): Revelada turquesa `3FE0D0`, Ás Transformado verde `6CD67A`, Trancada laranja-dourado `F0A92E`, Proteção Divina rosa `FF9BD5`, Fusão roxo `B184FF`, Spotlight + amarelo-limão `F4EC4A`, Spotlight − cinza `9BA0B5`, Fúria Selvagem laranja forte `FF7A2F`. Na carta oculta o selo fica no verso e passa para a face quando ela vira no combate. O toque longo está em 0,30 s, como no protótipo (no original, 1,5 s); o tempo ainda não foi confirmado. **Glossário** (pedido em 2026-12-25): botão abaixo de Opções que mostra o que cada palavra-chave faz, com as que o jogador não vê em nenhuma carta escurecidas. Contam os dois campos e as duas mãos (na do oponente, só as reveladas). Um botão no próprio Glossário oculta as que não estão à vista e volta a mostrar todas; a escolha fica guardada e o jogo começa mostrando todas. Fusão e Spotlight (+ e −) ficam fora dele até as regras existirem no Neo (28/12/2026). Está no jogo, aprovado pelo criador em 2026-12-25.
- Valor final da carta com a conta detalhada: **verde** se subiu, **vermelho** se caiu.
- **Inspeção:** segurar uma carta do campo por 1,5 s abre a carta ampliada com cada efeito explicado e pausa o jogo. Não vale para cartas ocultas da IA.
- Log de ações filtrável, usando os nomes dos personagens.
- Informação oculta nunca vaza, nem no log.
- Aviso antes de sair da Estratégia com magia ou Monstro ainda disponível. Avisa, não bloqueia. **No jogo desde 30/12/2026:** o primeiro toque em Pronto vira "Certeza?", como na pausa, e diz o que ainda dá para usar; as estrelas dessas magias crescem. Tocar de novo confirma, tocar em outro lugar desiste. Conta J, Q e K da mão, o Monstro já na zona e a Magia Numeral, só se servirem naquela hora. Desmarcar o Pronto não pergunta (`demo=certeza`).

### 12.5 Controles aprovados

- Posicionar por **arrastar ou tocar**, com opção de usar só um deles.
- Arrastar uma magia até o alvo a ativa, nas magias que só pedem um alvo. Ao soltar, o alvo já está escolhido e a [sequência de ativação](#51-sequência-de-ativação) começa pelo anúncio.
- A **Substituição Arcana** pede duas escolhas, e é toda por toque: a magia, depois a numeral que entra, depois o slot. As opções válidas acendem a cada passo. Feitas as escolhas, a sequência de ativação começa pelo anúncio.
- **Besta:** no J, toque nele e em **Usar**; o Cemitério abre, e você toca em 1 ou 2 cartas e em **Pegar**. No Q, toque nele, no slot e na carta do Cemitério que entra. No K, toque nele, na sua carta e na do oponente, em qualquer ordem.
- **Anjo:** o J e o K são arrastados para a mesa. Um toque no J só o marca para o descarte.
- **Mosqueteiro:** no Q, toque nele, marque até 3 cartas suas e os alvos do oponente, e toque em **Atirar**.
- Arrastar um Ás sobre uma carta transforma; arrastar uma numeral sobre outra funde.
- Dois toques no Coringa da mão o posicionam; dois toques em um slot desfazem o posicionamento (dois toques rápidos na mesma carta do campo; no reforço, só ele volta).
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
| Besta | `#E24A4A` | `#FF6B6B` | Mandíbulas: um olho dentro de uma boca, com as arcadas como pálpebras | Rasgos de garra, mordida e tremor errático |
| Anjo | `#E2B84A` | `#FFD76B` | Auréola com 3 traços e duas asas | Colunas de luz, penas e clarão |
| Mosqueteiro | `#8C9199` | `#C3C9D1` | Chapéu, olhos e cano apontado | Projéteis e ricochete |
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
| 28/12/2026 | **Tela de escolha de personagem = Cartas na mão,** escolhida entre três porque o jogo terá muito mais personagens que os 4 de hoje. Frente a frente e Tabuleiro foram descartadas. Aprovada e no jogo no mesmo dia. O comportamento está em 12.3. |
| 28/12/2026 | **Tela de fim = Mesa Erguida,** escolhida entre três; Cara a Cara e Sete Cartas foram descartadas. Na vitória a mesa sobe reta, na sua cor, e o oponente chora atrás dela; na derrota ele a tomba sobre você, torta e rachada, na cor dele, e ri por cima. A faixa "vence o duelo!" deixou de existir. O criador deixou os outros dados do resumo a cargo do agente: entraram os combates vencidos e o maior golpe. O comportamento está em 12.3. |
| 29/12/2026 | **Sons do fim da partida:** a tela de fim toca a vitória e a derrota aprovadas na Fase 3 de sons (Fita Lo-Fi). O som cai quando a mesa trava e a palavra começa a ser escrita, e não no golpe; a tela não tem sons de carta (pedidos do criador, 28/12/2026). Os três pares feitos antes disso (Sinos, Alaúde e Trompas) foram descartados. |
| 29/12/2026 | **O fim chega mais cedo** (pedido do criador): a palavra e o som vêm cerca de 0,9 s depois da batida que tira a última vida, e não mais perto de 3 s. A mesa já se ergue enquanto o golpe se desfaz, sem limpar o campo carta por carta. Na vitória com o Estilhaço leva mais 0,25 s, para o rosto dele só voltar depois que os cacos caem. |
| 30/12/2026 | **Por onde se abrem as Regras e as fichas:** no título, uma terceira carta na mão ("Livro no canto" foi descartado); na escolha de personagem, um livrinho em cada carta ("Botão Fichas" e "Segurar a carta" foram descartados); na partida, duas placas novas na pausa ("Glossário vira Ajuda" foi descartado). |
| 30/12/2026 | **Evitar erro, feito direto, sem protótipo** (pedido do criador), aprovado no mesmo dia: o aviso do Pronto na Estratégia e os dois toques que devolvem a carta. O comportamento está em 12.4 e 12.5. |
| 30/12/2026 | **Ajustes adiados:** velocidade das animações, velocidade do oponente, só arrastar ou só tocar, mais contraste e esconder o registro ficam para outra hora. Não oferecer de novo agora. |
| 31/12/2026 | **Sons de virar, comprar e lançar carta = Carta pousando (opção D):** quatro gravações de uma carta de verdade (Casino Audio, da Kenney, livre), sorteadas sem repetir a anterior e com pouca mudança de tom. No lugar de `card-flip`, `card-deal` e `card-throw` do Papel & Giz, que irritavam por serem quase só chiado e sempre a mesma gravação. Cartão, Baralho folheado e Corda abafada (feitos por cálculo), Carta deslizando e Carta puxada do monte foram descartados. |
| 23/12/2026 | **Todo efeito funciona nas duas direções:** quando você o usa contra o oponente e quando o oponente o usa contra você. Vale para todas as animações, as que já existem e as próximas. |
| 23/12/2026 | **Efeitos contidos:** sem exagero de faíscas, brilho ou tremor. |
| 23/12/2026 | **Anúncio de magias = Voz:** o nome sai letra por letra e se forma em arco sobre a carta; o tempo de pausa ou de reação vai apagando as letras. |
| 23/12/2026 | **A carta alvo fica destacada** quando uma magia que a mira pode ser anulada. |
| 24/12/2026 | **Contra-ataque = Corte:** a carta de quem reage sai da mão girando e corta a magia ao meio. |
| 24/12/2026 | **Q do Mago = Redesenho (versão original):** a Rainha se desfaz em dois traços de giz, que apagam os dois desenhos e os refazem trocados. A versão com círculos mágicos foi descartada. |
| 24/12/2026 | **Escolhas da Substituição Arcana = tudo por toque:** magia, numeral e slot, nessa ordem. |
| 24/12/2026 | **Giro aprovado e encerrado:** o arremesso da carta da mão para o campo fica como está no jogo, em todos os casos. Isso inclui os que o Motion Lens ainda acusa: as 16 quinas e as 8 saídas fora da direção da mão. |
| 24/12/2026 | **K do Mago = Enxame:** o Rei explode em sete mísseis mágicos de luz, que giram em roda e disparam em rajada; o último estoura o reforço. |
| 24/12/2026 | **Ícone do ritmo do combate = Leque:** fica flutuando à esquerda, abaixo do baralho. Um toque abre os outros dois modos com o nome, e outro toque escolhe. Substituído em 29/12/2026 por Só na hora. |
| 24/12/2026 | **No máximo 3 figuras por personagem:** o desenho de cada personagem tem até 3 figuras diferentes, e não mais. Peças iguais contam juntas como uma figura. Exemplo, o Anjo: a auréola, os 3 traços e as duas asas são 3 figuras. |
| 24/12/2026 | **Ícone do Anjo = Dos lados:** auréola pequena e fina, 3 traços finos acima dela e duas asas pequenas, uma de cada lado, sem encostar na auréola. É a opção 3 da folha e do vídeo. As opções Embaixo e Abertas foram descartadas. |
| 25/12/2026 | **A terceira figura da Besta é a sobrancelha:** ela entra no lugar da língua, que foi descartada no mesmo dia em que a Bifurcada tinha sido escolhida. As figuras da Besta são os olhos, a boca e a sobrancelha. Desenho escolhido no mesmo dia: a **Monocelha** (opção 1 da página), peça única em V, **riscada** por dentro como os olhos e a boca. Par e Uma só foram descartadas. Ainda não está no jogo. |
| 26/12/2026 | **A sobrancelha da Besta é só expressão:** nunca sai do lugar nem vira objeto. Só sobe, desce e franze para mostrar raiva, susto ou deboche. Olhos, boca e corpo fazem a ação em todos os gestos. Os 15 gestos de 26/12 em que ela virava mão, arma ou piada foram reprovados. |
| 26/12/2026 | **A sobrancelha da Besta foi removida:** as duas linhas acima deixam de valer. A Besta volta a ter olhos e boca, e a terceira figura está em escolha: Chifres, Orelhas ou Garras. |
| 26/12/2026 | **A Besta será redesenhada do zero:** olhos, boca e terceira figura mudam juntos, como um personagem novo. Ficam só o vermelho, o traço riscado e o limite de 3 figuras. A linha acima deixa de valer. Opções mostradas: Caveira, Mandíbulas e Pegada. Nada mudou no jogo. |
| 26/12/2026 | **Desenho da Besta = Mandíbulas:** um olho dentro de uma boca, com as arcadas como pálpebras. As 3 figuras são as arcadas, o olho e a pupila. Caveira e Pegada foram descartadas. Os 15 gestos foram refeitos com ela. |
| 26/12/2026 | **Gestos da Besta = os 15 do protótipo com as Mandíbulas:** Parado, Pensando, três lançamentos, Susto, Atacar, Receber dano, Venceu, Perdeu e um para cada efeito dela (J, Q, K, Monstro e Magia Numeral). |
| 26/12/2026 | **A Besta nova entra na partida como oponente,** no lugar da antiga. Usa Atacar e Receber dano a cada vida e fica na tela para o Venceu ou o Perdeu no fim. O golpe dela continua sendo a Garra. Os gestos de J, Q, K, Monstro e Magia Numeral já estão no modelo e só tocam quando cada efeito for liberado. À espera do julgamento do criador. |
| 27/12/2026 | **Giro da Besta = Chicotada:** ela morde a carta, vira para o lado para se preparar e, num arco rápido como um chicote, solta a carta no Giro até o slot. Está no jogo. |
| 27/12/2026 | **Rasante da Besta = Bote:** ela abocanha a carta, encolhe, salta, espera no alto e se lança contra quem joga; trava de boca escancarada e a carta segue rente à mesa. Está no jogo. |
| 27/12/2026 | **Cometa da Besta = Estilingue:** ela morde a carta, deita a boca e puxa a arcada de baixo como um elástico; quando solta, o estalo dos dentes atira a carta. Está no jogo. |
| 27/12/2026 | **Efeito da Recuperação Selvagem (J da Besta) = Rasgo:** quatro garras rasgam a carta da magia e, com ela, a mesa. Outra garrada abre o Cemitério, que perde as numerais escolhidas por um rasgo pequeno; elas sobem pelo rasgo grande, cada uma puxada por um talho, e voam reveladas para a mão. O rasgo se fecha com um estalo, junto com a boca dela. O gesto do J da Besta foi refeito para ele. Vale nas duas direções. Escolhido entre três opções; Bocada e Caçada foram descartadas. Está no jogo. |
| 27/12/2026 | **Efeito da Ilusão Arcana (Monstro do Mago) = o Espelho, com um olho novo no lugar do espelho.** Escolhido entre três ideias; Duplo e Leque foram descartados. O desenho do olho é protótipo e aguarda o seu julgamento; ainda não está no jogo. |
| 28/12/2026 | **Efeito da Troca Predatória (Q da Besta) = Pele:** as garras abrem um corte na carta do slot, a numeral do Cemitério entra por ele e rasga a carta por dentro até sair, oculta. **Emboscada** e **Briga** também entram no jogo, como efeitos alternativos dessa magia nos equipamentos da Besta. A escolha fica numa sexta aba da tela de equipamentos, chamada **Magia**. Está no jogo, à espera do julgamento do criador. |
| 28/12/2026 | **Efeito da Ilusão Arcana (Monstro do Mago) = Marionete:** o Coringa sobe com uma cruzeta e pendura as duas cartas por fios; a que recebe imita a outra, elas rodopiam juntas e param com o mesmo número; os fios arrebentam e elas caem nos slots. O **Espelho** fica como efeito alternativo, na aba **Magia** do Mago. Olho e Vertigem foram descartados; a linha de 27/12 deixa de valer. O efeito e a aba já estão no jogo. |
| 28/12/2026 | **Roubo Brutal (K) e Fúria Selvagem (Monstro) da Besta: os dois protótipos foram aprovados pelo criador.** **Naco**, no K: as garras arrancam o pedaço da mesa com as duas cartas, giram meia-volta e o cravam de volta. **Rugido**, no Monstro: a carta rasgada vira uma boca que ruge ×2. O **Naco entrou no jogo em 28/12/2026**, nos dois sentidos; o Rugido entrou no mesmo dia, como alternativa à Cisão. |
| 28/12/2026 | **Mais duas ideias para a Fúria Selvagem, em protótipo.** A **Cisão foi aprovada** pelo criador em 28/12/2026; a **Juba foi descartada** por ele no mesmo dia. Ele pediu ideias novas, uma delas com um efeito que continua na carta. **Juba**: a carta estoura em juba e uma aura menor fica em volta dela enquanto o valor estiver dobrado. **Cisão**: a carta é rachada e arrancada em duas, que se completam, se chocam e viram uma com ×2. A Cisão entrou no jogo no mesmo dia. |
| 28/12/2026 | **Três ideias para a Fúria Sanguinária (6, 6, 6), em protótipo: as três foram reprovadas pelo criador.** Sobre a Serra ele disse que queria que ela usasse mais a perspectiva; ela foi refeita no espaço da mesa, com a fila de cartas e a serra em profundidade, e **foi aprovada por ele em 28/12/2026**. **Serra**: os três 6 viram uma serra que corta a mão e o campo do outro e volta para cortar as novas acima de 6. **Sangria**: os 6 são rasgados, o sangue vira uma maré que engole tudo, e as novas acima de 6 sangram até sumir. **Abate**: os 6 se desenrolam em três garras que esmagam tudo e depois fisgam as novas acima de 6. A Serra entrou no jogo no mesmo dia. |
| 28/12/2026 | **Turno seguinte da Fúria Sanguinária:** quem sofreu compra de novo até encher a mão, e cada numeral acima de 6 que chega é descartada na hora. Ela sobe da mão, a Besta a rasga e os restos vão para o Cemitério. O efeito foi **aprovado pelo criador em 28/12/2026**: quatro garras cravam no alto da carta e descem rasgando, e cinco tiras voam para o Cemitério. A Fúria Sanguinária está no jogo, nos dois sentidos. |
| 28/12/2026 | **Monstro da Besta (Fúria Selvagem) = Cisão é o padrão.** O Rugido fica como efeito alternativo na aba **Magia** dos equipamentos dela. |
| 28/12/2026 | **Tela do Coringa:** ele vai para a Zona Monstro por dois toques ou arrastando. Para usar o efeito, toca-se nele na zona. Na Ilusão Arcana, primeiro se escolhe a carta copiada e depois a sua numeral. É 1 uso por turno e 3 no total; no fim do turno do terceiro uso ele vai para o Cemitério. Vale nas duas direções. |
| 28/12/2026 | **O Coringa na Zona Monstro:** do seu lado a figura some da carta e dá lugar à contagem dos usos; o do oponente mantém a figura, com a contagem ao lado. |
| 28/12/2026 | **K do Mosqueteiro com o contador em zero e Q sem alvo continuam permitidos.** No K, o Rei é anunciado, mira e vai ao Cemitério sem atirar, sem furo e sem número. No Q, as cartas são descartadas e contadas, sem revelar nada. |
| 28/12/2026 | **Contagem dos usos do Coringa = Número que desce** (padrão). **Fichas 3D**, empilhadas uma em cima da outra, e **Vela** são as alternativas. Escolhe-se na aba nova **Coringa** da Roda, para cada personagem. Os guizos foram descartados. Aprovado no jogo. |
| 28/12/2026 | **Páginas de revisão não vão para o repositório:** vídeos e imagens de protótipo ficam só em `docs/art-previews/`, fora do Git, e são apagados depois de decididos. |
| 28/12/2026 | **Trabalho na nuvem** (Claude Code na web): o próprio agente escreve também o código não visual. Os gestos podem ser feitos lá com o Blender sem janela, sem Blender MCP nem Motion Lens; se não funcionar, ficam só para o PC. |
| 28/12/2026 | **Fase 1 de sons · Cartas = Papel & Giz (opção A):** nove sons próprios em `assets/sfx/` (`card-pick`, `card-flip`, `card-deal`, `card-throw`, `card-apex`, `card-land-light`, `card-land-heavy`, `card-pat`, `card-return`), gerados por `prototypes/audio/gera_cartas_papel_giz.py`. Aprovado pelo criador. |
| 28/12/2026 | **Fase 2 de sons · Feedback & Interface = Pedra & Sopro Rúnico (opção D):** dez sons próprios em `assets/sfx/` (`ui-tap`, `ui-toggle`, `ui-wheel-tick`, `ui-equip`, `ui-ready`, `phase-change`, `seal-stamp`, `inspect-open`, `spell-announce`, `reaction-alert`), gerados por `prototypes/audio/gera_feedback_pedra_sopro.py`. Aprovado pelo criador. |
| 29/12/2026 | **Animação do golpe = Golpe na Mesa (1 batida, opção B):** a perdedora cai direto na mesa enquanto a vencedora sobe em arco único e crava em cima dela uma vez só (~3,85 s no total, contra 5,50 s do golpe em 2 batidas). Empate continua com choque e rasura. Aprovado pelo criador. |
| 29/12/2026 | **Fase 3 de sons · Impacto & Combate = Fita Lo-Fi & Tinta Seca (opção B):** doze sons próprios em `assets/sfx/` (`pair-snap`, `combat-anticipate`, `combat-clash`, `combat-tie`, `combat-win-light`, `combat-win-mid`, `combat-win-heavy`, `combat-win`, `card-shatter`, `life-hit`, `victory` e **`defeat`** separada da vitória), gerados por `prototypes/audio/gera_impacto_fita_analogica.py`. Aprovado pelo criador. |
| 29/12/2026 | **Fase 4 de sons · Besta = Fita Mordida (opção C):** é o timbre do Rasgo, parente do som do combate. A **Recuperação Selvagem (Rasgo)** tem cinco sons próprios em `assets/sfx/` (`besta-rasga`, `besta-cova`, `besta-corre`, `besta-sobe`, `besta-fecha`), gerados por `prototypes/audio/gera_magias_besta.py`, sem som de carta por cima. Aprovado pelo criador. |
| 29/12/2026 | **Som da Troca Predatória (Dama da Besta) = Garras no Ar (opção C):** quatro garras cortando o ar, com pouco grave. A **Pele** tem oito sons próprios em `assets/sfx/` (`besta-garrada`, `besta-corta`, `besta-engole`, `besta-dentro0` a `2`, `besta-solta`, `besta-bate`), do mesmo gerador `prototypes/audio/gera_magias_besta.py`, sem som de carta por cima. Fita Macia e Couro foram descartadas; a primeira versão, no timbre Fita Mordida, foi recusada por soar pixelizada. A **Emboscada** e a **Briga** seguem o mesmo timbre, com golpes próprios (`mergulha`, `cava`, `abre`, `prende`, `salta`, `cospe`; `choque`, `golpe0` a `5`). Os três aprovados e no jogo. |
| 29/12/2026 | **Som do Roubo Brutal (Rei da Besta), Naco = Pedra (opção A):** a mesa raspa, racha e volta com um baque pesado. Sete sons próprios em `assets/sfx/` (`besta-risca`, `besta-agarra`, `besta-puxa0` e `1`, `besta-arranca`, `besta-gira`, `besta-crava`), mais a `besta-garrada` da Pele no começo; mesmo gerador, sem som de carta por cima. Madeira e Vácuo foram descartadas. Aprovado e no jogo. |
| 30/12/2026 | **Som da Fúria Selvagem (Monstro da Besta): Cisão = Tendão (opção B), Rugido = Garganta (opção A).** Na **Cisão**, a carta estica como couro, cede de uma vez e volta com um tapa cheio: `besta-racha`, `besta-parte0` e `1`, `besta-separa`, `besta-cresce`, `besta-junta` e `besta-marca`. No **Rugido**, a boca puxa o ar e ruge com voz de bicho grande: `besta-pulso0` e `1`, `besta-ruge` e `besta-morde`, com a `besta-garrada` da Pele no começo. Os dois sobem com `besta-cospe` e batem no slot com `besta-bate`; mesmo gerador, sem som de carta por cima. Descartadas: Rocha e Lâmina na Cisão, Trovão e Caverna no Rugido. Aprovados e no jogo. |
| 30/12/2026 | **Som da Fúria Sanguinária (Magia Numeral da Besta) = Fera (opção B):** a serra rosna com a garganta do Rugido, mais forte perto da câmera e mais fraca no fundo da mesa, e cada corte é uma mordida em couro. **Serra:** `besta-seis0` a `2`, `besta-disco`, `besta-ida0` e `volta0` (você usa), `besta-ida1` e `volta1` (ela usa), `besta-leva0` a `2`, `besta-fatia0` a `3`, `besta-acende`, `besta-pousa0` e `1`. **Rasga:** `besta-unha0` e `1`, `besta-tiras0` a `2`, mais `cospe` e `pousa`. Mesmo gerador, sem som de carta por cima. Mó e Hélice foram descartadas. Aprovado e no jogo: com ela, todas as magias da Besta têm som próprio. |
| 28/12/2026 | **Descarte da Compra:** funciona por toque ou arrastando, com a compra automática ou manual em Opções (4.1). A animação é equipada na aba nova **Descarte**, igual para todos os personagens; cada um usa a sua. **Arremesso** é o padrão: a carta é jogada no Cemitério, sem enfeite. **Bolinha**, **Aviãozinho** e **Apagador** são as alternativas. As quatro foram **aprovadas pelo criador** e estão no jogo. |
| 01/01/2027 | **Qualidade da imagem na primeira abertura:** Média no celular, Alta no computador. Depois vale o que o jogador escolher em Opções. |
| 01/01/2027 | **Lista de sons nas opções** (pedido do criador: poder desligar cada clipe e testar na hora). São todos os clipes do jogo, 299, em sete abas: Cartas, Luta, Tela, Mago, Besta, Anjo e Mosqueteiro. O toque no nome toca o clipe, mesmo desligado; a chave o liga e desliga na hora, e fica guardada no aparelho. Abre pelas opções do título, em Som, e pelas opções da pausa, no meio da partida. Tudo vem ligado. Virar, comprar e lançar carta têm a chave deles e dividem quatro gravações, que também têm cada uma a sua. Código em `sound_list.gd` e `sound_names.gd`; ensaio `demo=sons`. |
| 01/01/2027 | **Alvos de magia = Perto e escuro (opção B):** com a magia ou o Coringa levantado, as cartas que podem ser miradas crescem e vêm na direção do jogador, com o contorno aceso, e o resto das cartas e da mesa escurece. O J do Mago, que não acendia ninguém, acende a mão inteira do oponente. Só aproximar, sem escurecer, foi descartado. Aprovado pelo criador. Código em `scripts/ui/reach.gd`; ensaio `demo=alvos`. |
| 01/01/2027 | **Coringa nunca volta gasto:** devolvido à mão por uma Magia Numeral ou comprado de novo depois do Cemitério, ele vem com os usos cheios e pode ser usado, dos dois lados (pedido do criador: no original não existe Coringa sem usos). O número na carta volta a 3 no caminho para a mão. |
| 01/01/2027 | **Desempenho, antes do Android ("faça todas correções"):** sem mudar o desenho. Os números a giz da mesa guardam as letras já montadas (`table_text.gd`); o pincel mede cada linha uma vez só (`rend.gd`), o que alivia a serra da Fúria Sanguinária; a tela de fim monta uma palavra por quadro; a folha das cartas fica na memória com os dois canais que usa (`kit.gd`), e por isso os `cards*.png` são importados como imagem; e a abertura prepara todos os shaders (`fx.gd`, `warm_up`), para nenhum efeito travar na primeira vez. Em processador de nuvem, numa partida inteira, os quadros acima de 16,6 ms foram de 48 a 5. Falta medir no aparelho. |
| 02/01/2027 | **Desempenho, segunda parte ("juntar e melhorar"):** junta ao jogo o que estava separado e continua sem mudar o desenho. Textos, cartas e telas só se refazem quando algo muda; as folhas do Mago são preparadas em segundo plano (`quadros.gd`); as da pausa quase não ocupam memória com ela fechada. Neste PC, a memória de vídeo no fim das cenas medidas caiu de 206 a 248 MB para 141 a 153 MB. As travadas isoladas variam a cada medição, e não dá para dizer que diminuíram. As cenas foram comparadas quadro a quadro com a versão anterior: fora os efeitos com sorteio, restam 7 quadros com diferença de ordem ou de instante do giz. Para medir: `perf=1` junto com um `demo=`. Falta medir no aparelho. |
| 01/01/2027 | **Magia do oponente no meio da sua escolha = cancela a escolha:** se ele ativou antes, o que você já tinha tocado (a carta levantada, o slot e as cartas marcadas) se desfaz, sem gastar nada, e você pode ativar a sua depois. O jogo não guarda a escolha. |
| 01/01/2027 | **Ver a mesa com o Cemitério aberto:** na Recuperação Selvagem e na Troca Predatória, um botão no canto inferior direito tira o quadro da frente e o traz de volta, um toque para cada. É o mesmo círculo com o olho da mesa: fechado com o quadro na frente, aberto vendo a mesa. O que já foi marcado continua marcado, e tocar na mesa enquanto isso não faz nada. |
| 01/01/2027 | **O Mago entra no jogo como oponente,** com os 15 gestos aprovados em 25/12/2026, exatamente como estão ("Pode colocar"). Aparece na escolha de personagem, na tela de efeitos, no sorteio do aleatório e no da tela de título. Nos três lançamentos a carta é a de verdade. O gesto de cada magia toca junto com o efeito dela. Código em `scripts/ui/wizard.gd`; os quadros vêm de `quadros_mesa.py`, em `prototypes/visual_base/tools/mago_volume`. |
| 02/01/2027 | **Sons das cartas, pedido do criador:** cada ação tem o seu som, todos de gravações reais: comprar (`card-deal`), virar (`card-flip`), lançar (`card-throw`), pousar (`card-land-light` e `-heavy`) e descartar (`card-discard`); a carta que volta para a mão tem o dela (`card-return`). Cada um tem de 3 a 5 tomadas, sorteadas sem repetir a anterior. Menus, opções, telas de leitura e tutorial ficam sem som de carta; pegar, marcar e arrumar a mão ficam mudos. Substitui os sons Papel & Giz da Fase 1. Gerados por `prototypes/audio/prepara_cartas.py`. Na Lista de sons, cada ação e cada gravação se desligam em separado. Ouvidos no jogo e aprovados pelo criador. |
| 01/01/2027 | **Sons do Mago, um estilo por magia:** J = Vidro, Q = Tinta, K = Enxame, Monstro = Marionete, Magia Numeral = Pálpebra. Um som para cada coisa que acontece na tela, sem som de carta do anúncio ao fim, iguais nas duas direções. Arquivos em `assets/sfx/magias/`, instantes em `assets/spells/sons.json`, os dois gerados por `prototypes/audio/magias_mago_anjo/gera.py`; quem toca é `scripts/ui/tune.gd`. O efeito alternativo Espelho continua com os sons de antes. |
| 01/01/2027 | **Os outros dez sons do Mago são extras equipáveis** na aba nova **Som** da Roda, dois por magia: Pedra rúnica e Sussurro (J), Giz e apagador e Arco (Q), Pavio e pólvora e Cordas de arco (K), Caixinha de música e Violão (Monstro), Taça tibetana e Astrolábio (Numeral). O toque equipa e toca o som; o arraste só passeia. |
| 01/01/2027 | **Sons do Anjo:** J = Ópera, Q = Ópera (com **Asas e coro** de extra na aba Som), K = Asas de pássaro, Monstro = Sinos de igreja, Bênção Eterna = Coro de vozes. No Monstro o criador tirou os sininhos do brasão que encolhe: o fim é só o clique do selo. Os outros foram recusados e não viram extras. |
| 31/12/2026 | **Som da Recarga Rápida e da Magia Numeral do Mosqueteiro = Som do jogo original** (opção 1 de 3 em cada). O `monster-mosqueteiro.ogg` (engatilhar de espingarda) e o `numeral-mosqueteiro.ogg` (recarga de arma) do Magispelll original, cortados e afinados para cada momento (`mosqueteiro-recarga-*` e `mosqueteiro-extra-*`). Do anúncio ao fim tocam só eles, o sopro do anúncio e o selo, nos dois sentidos. |
| 31/12/2026 | **A Magia Numeral do Mosqueteiro passa a se chamar Munição Extra** (antes Munição Infinita; as linhas antigas guardam o nome da época). Em inglês, Extra Ammo. |
| 31/12/2026 | **Som do Tiro de Cobertura (J do Mosqueteiro) = Assobio na frente** (opção 3 de 4 misturas). O tiro é o arquivo do jogo original (`mosqueteiro-tiro`); cada quique é uma síntese que imita o assobio do ricochete do original, com uma gravação real mais baixa por baixo (`mosqueteiro-quique0` a `3`, `-fura`, `-vaga0` e `1`), gerados por `prototypes/audio/gera_magias_mosqueteiro.py`. Do anúncio ao fim da magia não toca som de carta (pedido do criador). Ficam o sopro do anúncio e o clique do tambor. Descartados: Pólvora, Chicote, Tambor, só gravações, só síntese e as outras três misturas. Vale nas duas direções. |
| 31/12/2026 | **Som do Tiro Certeiro (K do Mosqueteiro) = Disparo gravado, longo** (opção 3 de 3). Um disparo de verdade com o eco comprido (`mosqueteiro-certeiro`), um ricochete gravado a cada passagem pela carta (`-bate`) e outro, mais baixo, a cada beirada da mesa (`-quina`), subindo de tom. Sem som de carta do anúncio ao fim da magia. Descartadas: Imitação do original e Como o Tiro de Cobertura, mais pesado. Vale nas duas direções. |
| 31/12/2026 | **Som da Rajada Reveladora (Q do Mosqueteiro) = Disparo gravado** (opção 3 de 3). Cada bala é um disparo com ricochete gravado de verdade, sem som separado na carta (`mosqueteiro-rajada0` a `2`). Sem som de carta do anúncio ao fim da magia. Ficam o sopro do anúncio, o clique do tambor e o selo de carta revelada. Descartadas: Como o Tiro de Cobertura e Só o ricochete. Vale nas duas direções. |
| 29/12/2026 | **Mão = Laços**, escolhido pelo criador entre seis propostas; Montes, Estante, Régua, Lousa e Lupa foram descartadas. Um traço de giz amarra as cartas iguais, com quantas são ("×3"); valor com uma carta só não leva nada. **Ordem:** a mão se arruma sozinha (2 a 10, Ás, J, Q, K e Coringa; o Ás transformado fica com o valor que copiou). Segurar uma carta e levar para o lado muda ela de lugar e passa a mão para a ordem do jogador, em que a carta nova entra no fim; o botão **Arrumar**, que só então aparece, volta para a automática. A escolha fica guardada entre partidas. **Baralho:** segurar uma carta diz quantas do mesmo valor ainda estão nele, com a conta do original (sem o Cemitério, o campo e a mão do oponente), mesmo ajudando a deduzir a mão dele. **Compra:** os descartes do turno ficam ao lado do Cemitério (feitos, marcados e o limite), a carta marcada desce e o laço conta só as que ficam. **Carta nova:** sem marca nenhuma; o contorno claro de 3 segundos foi recusado pelo criador em 29/12/2026 e saiu do jogo. **Limite de mão** no painel, ao lado da quantidade (8/8). Aprovado no jogo pelo criador. Código em `scripts/ui/ties.gd`. |
| 28/12/2026 | **Toque das seis magias que faltavam, escolhido pelo criador entre três jeitos de cada:** Besta J com o botão Usar, Besta Q com o slot primeiro, Besta K com dois toques, Anjo J e K arrastados para a mesa, e Mosqueteiro Q com marcar e atirar. O passo a passo está em 12.5. Os outros jeitos foram descartados. |
| 25/12/2026 | **Desenho do Mosqueteiro = Na mira:** chapéu de aba larga com um lado dobrado para cima, dois olhos e o cano do mosquete apontado para quem joga. São 3 figuras. Para mirar, ele fecha um olho. É a opção 3 da folha e do vídeo. |
| 25/12/2026 | **Gestos do Mosqueteiro aprovados:** os 15 gestos (Parado, Pensando, três lançamentos, Susto, Atacar, Receber dano, Venceu, Perdeu, J, Q, K, Monstro e Numeral) valem como estão nos vídeos. O arquivo do Blender e os gestos estão em `prototypes/visual_base/tools/mosqueteiro_blender/`. Estão no jogo desde 25/12/2026. |
| 25/12/2026 | **O Mosqueteiro entra no jogo como oponente:** você continua de Mago e escolhe na Roda, ou ele sai no sorteio da tela de título. J, Q, K, Monstro e Magia Numeral dele ainda não têm regra: os gestos já estão no jogo e só tocam quando cada um for liberado. Na tela ele é 30% maior que no desenho original dos gestos. |
| 25/12/2026 | **Efeito do Tiro de Cobertura (J do Mosqueteiro) = Ricochete:** a bala fura a carta descartada, que vai ao Cemitério, e quica até riscar metade de uma vaga ao lado da fileira de quem usou; o segundo tiro quica pelo outro lado e risca a outra metade, com um "+1". A vaga fica na mesa enquanto o reforço extra ainda pode ser posicionado e depois se apaga. Vale nas duas direções. |
| 25/12/2026 | **Efeito da Rajada Reveladora (Q do Mosqueteiro) = Furo que se abre:** cada carta descartada vira um cartucho; cada bala fura o verso de um alvo, e o furo cresce até sobrar só a face, que fica revelada. A carta da sua mão vira de costas antes de levar o tiro. É um tiro para cada alvo, da esquerda para a direita, e todos ficam marcados desde o anúncio. Vale nas duas direções. |
| 25/12/2026 | **Efeito do Tiro Certeiro (K do Mosqueteiro) = Bala que volta:** uma bala só atravessa a carta uma vez por carta contada, quicando nas beiradas da mesa, e o número riscado sobe a cada passagem (−1, −2, −3). Os furos e o "−N" ficam na carta, também no golpe, até ela ir para o Cemitério ou o marcador acabar. No golpe, o valor da carta muda para o valor com o marcador. Repetir na mesma carta continua a conta. Vale nas duas direções. |
| 25/12/2026 | **Efeito da Recarga Rápida (Monstro do Mosqueteiro) = Cápsulas:** o Coringa cospe três cápsulas, que quicam pela mesa até a mão do oponente, e cada carta dela ganha um cartucho riscado. A marca vale para a mão inteira: quem sai da mão perde o cartucho e quem entra ganha um. Ela some quando o próximo J ou Q começa, ou no fim do turno; se a magia for anulada, a marca continua. O J e o Q tiram então as cartas da mão do oponente, com os mesmos efeitos de sempre. Vale nas duas direções. |
| 25/12/2026 | **O reforço extra do Tiro de Cobertura leva um tiro:** quando a carta que o "+1" liberou é jogada, ela sobe da mão, o Mosqueteiro atira nela e ela quica nas bordas até cair no slot. O primeiro reforço do turno continua com o lançamento escolhido na Roda. Do seu lado, o tiro vem de baixo da tela. |
| 25/12/2026 | **Efeito da Munição Infinita (Numeral do Mosqueteiro) = Tambor:** cada um dos oito tiros gira um dente de um tambor de nove câmaras; as cartas contadas saem do Cemitério como cartuchos e o enchem. Três dos ricochetes devolvem à mão as cartas do campo do oponente, um slot por vez. O tambor corre, trava e rola pela mão de quem usou, que abre um lugar tracejado por carta contada, com o "+N". A mão enche até o novo limite na Compra seguinte. Vale nas duas direções. |
| 26/12/2026 | **Contador do Mosqueteiro na tela = Tambor pequeno ao lado do baralho:** um número só, a soma dos 3 turnos (este e os dois anteriores). Cada carta descartada pelo J ou pelo Q, ao cair no Cemitério, vira um cartucho e gira o tambor um dente. Na virada do turno, os cartuchos do turno mais velho são cuspidos. São nove câmaras; acima de 9, só o número continua subindo. Só aparece para quem joga com o Mosqueteiro. Vale nas duas direções. |
| 25/12/2026 | **A IA só usa o Tiro de Cobertura quando vai jogar o reforço extra:** primeiro ela gasta o reforço normal, confere se sobra carta para o extra e o joga logo depois do Valete, antes de qualquer outra coisa. |
| 25/12/2026 | **Gestos do Anjo = os 15 do protótipo:** Parado, Pensando, três lançamentos, Susto, Venceu, Perdeu, Atacar, Receber dano e um para cada efeito dele (J, Q, K, Monstro e Magia Numeral). A Proteção Divina é o **brasão**; a ideia das asas juntas em escudo foi deixada de lado. |
| 25/12/2026 | **O Anjo entra no jogo como oponente:** você continua de Mago e escolhe na Roda, antes de cada partida, se enfrenta a Besta ou o Anjo. |
| 25/12/2026 | **Batalha do Anjo = Golpe por vida:** ele toca Atacar quando tira uma vida sua e Receber dano quando perde uma dele. Venceu e Perdeu ficam para o fim da partida. |
| 25/12/2026 | **Magias do Anjo:** os cinco gestos já estão no jogo e só tocam quando cada magia for liberada. O efeito de cada uma ainda vai passar por protótipo. |
| 25/12/2026 | **Efeito da Bênção Divina (J do Anjo):** o Valete vira duas argolas de giz; o Ás sobe do baralho por dentro de uma e desce pela outra até a mão, planando com duas penas. Quando é o Anjo que usa, a segunda argola é a auréola dele. |
| 25/12/2026 | **Efeito da Visão Celestial (Q do Anjo):** um facho de luz acha a carta e a ergue, revelada; se for J, Q, K ou Coringa, duas auréolas a trancam. Aprovado com uma mudança pedida pelo criador: o facho não passa pelas outras cartas, vai direto na que será revelada. A versão refeita foi aprovada no mesmo dia. |
| 25/12/2026 | **Efeito do Reforço Angelical (K do Anjo):** o Rei vira o contorno de uma carta deitada, com asas e um +1, que passa pelos slots e pousa ao lado da fileira. |
| 25/12/2026 | **Efeito da Proteção Divina (Monstro do Anjo):** a auréola sai do Coringa e vira o brasão, que bate na carta e se recolhe no selo de Proteção Divina; o contorno dourado fica no slot até o fim do turno. |
| 25/12/2026 | **Efeito da Bênção Eterna (Numeral do Anjo):** cada 3 devolve um slot do oponente e põe um aro num sol, que desce na mão de quem usou e abre mais um lugar, com o +1. |
| 25/12/2026 | **As magias aprovadas do Anjo entram no jogo:** ele já usa Bênção Divina, Reforço Angelical e Bênção Eterna na partida. As três foram aprovadas também na partida. A Visão Celestial entrou depois delas e foi aprovada na partida no mesmo dia. |
| 25/12/2026 | **Coringas no baralho da partida:** os 2 Coringas do baralho comum entram, para os dois jogadores, e com eles a Proteção Divina do Anjo. O Mago, o Anjo e o Mosqueteiro têm efeito de Monstro desenhado; falta o da Besta. O da Besta foi escolhido em 28/12/2026, e a tela do Coringa entrou no mesmo dia: eles estão ligados na partida. |
| 25/12/2026 | **Coringa na Zona Monstro = lançamento equipado:** o Coringa sai da mão para a Zona Monstro com o lançamento escolhido na Roda, como as outras cartas. |
| 25/12/2026 | **Efeito de Monstro é anunciado:** o nome dele é dito pela Voz, como em J, Q e K, sem reação e sem timer. |
| 25/12/2026 | **Golpe próprio de cada personagem:** ao tirar uma vida, cada um bate do seu jeito. **Anjo:** Auréola (base), com Coluna de luz e Penas de extras. **Mago:** Círculo arcano (base), com Estrela e Raio de extras; o X riscado deixou de existir. **Besta:** só a Garra, que é só dela. O golpe de cada personagem se escolhe na **aba Golpe da Roda**. No menu Opções, "Golpe próprio" fica no lugar de Garra; Estilhaço e Coração continuam lá, iguais para todos. |
| 28/12/2026 | **Golpe próprio do Mosqueteiro = Chumbo (base), com Corrente e Picote de extras:** os três foram aprovados pelo criador e se escolhem na aba Golpe da Roda, no lugar do Coração provisório. **Chumbo:** uma bala enorme se achata no alvo, escorre e cai. **Corrente:** duas balas presas por uma corrente dão a volta no alvo, se chocam na frente e a corrente arrebenta. **Picote:** a carga fura o contorno de uma carta em volta do alvo, e ela tomba na mesa. O tiro sai no clarão do gesto Atacar. Vale nas duas direções. |
| 24/12/2026 | **Entrada da Magia Numeral = Guilhotina (base):** uma a uma, as três cartas saltam da mão e param em pé no ar, cada uma acima do seu slot; sobem mais um pouco e despencam juntas, em um golpe só. |
| 24/12/2026 | **Entrada extra da Magia Numeral = Por baixo da mesa:** as três cartas mergulham na mesa, correm por baixo dela como calombos e rompem para cima nos slots, antes de bater juntas. É uma alternativa à Guilhotina: o jogador escolhe qual das duas usar, antes da partida. |
| 24/12/2026 | **Equipamento de efeitos:** antes da partida, o jogador equipa um efeito para cada tipo: lançamento da carta, chegada ao slot, Magia Numeral, fonte e outros futuros. Cada efeito vale para o personagem escolhido ou, se for universal, para todos. A fonte é universal. A tela é a **Roda** (escolhida entre três): cinco abas (Lançamento, Chegada, Magia Numeral, Fonte e Golpe) mostram o que está equipado, as opções da aba aberta giram numa roda e a do alto é a equipada; cada escolha se demonstra na mesa. Abre antes da partida; a Revanche começa direto, sem ela (28/12/2026). Lançamento e Chegada saíram do menu Opções: só se escolhem na Roda. |
| 24/12/2026 | **Efeito da Visão Arcana = Olho:** as três cartas se fundem numa linha, que se abre num olho gravado, com a estrela do verso das cartas do Mago na pupila. Ele olha para o campo do oponente, e as cartas voltam para a mão; depois percorre a mão, e cada carta se revela quando é vista. Fecha, e as três vão para o Cemitério. Onda, Números e Mesa que tomba foram descartadas porque não têm nada de visão nem de arcano; o processo está em [mesa-que-tomba.md](prompts/mesa-que-tomba.md) e [onda-e-numeros.md](prompts/onda-e-numeros.md). |
| 24/12/2026 | **Piromante:** os efeitos dele usarão a ideia do Cometa e dos Três dardos, as outras duas opções do K do Mago: [receita dos dois](prompts/misseis-magicos.md). |
| 29/12/2026 | **Nome das magias do Anjo = Bênção:** Bênção Divina e Bênção Eterna, com o acento certo, no jogo e nos documentos. |
| 29/12/2026 | **Idiomas:** português e inglês, com todos os nomes traduzidos; na primeira abertura, o idioma do celular. |
| 29/12/2026 | **Opções da partida nos dois lugares:** na tela de opções principal e dentro da partida. |
| 29/12/2026 | **Comodidades da mesa = mistura de Giz na mesa com Debruçar.** O valor de cada slot fica escrito a giz no tampo, 15% menor que no protótipo. O total do baralho e o do Cemitério ficam em cima dos montes, e não ao lado; no Cemitério ele entra no lugar do naipe grande da carta do topo, e o número e o naipe pequeno dela continuam à vista. Um olho no canto de baixo, à direita, mostra todas as suas cartas, no lugar de puxar a mesa. Quem escolhe primeiro é um "1º" pequeno junto ao painel dele. Slot vazio mostra o 1. Segurar uma carta do campo abre o Selo com a conta em uma linha; o total fica verde se subiu, contando o reforço, e vermelho se caiu. No Combate, segurar só lê, e o toque curto escolhe. Compra e Estratégia são anunciadas em todo turno, com uma frase do que fazer. O baralho é creme e a moldura do Cemitério é cinza; só a carta que entra no Cemitério guarda a de quem a usou. As cartas do Cemitério voltam ao baralho em fila, pela linha do meio. "Peças e espiada" foi descartada. **Aprovado pelo criador em 29/12/2026** e posto no jogo no mesmo dia: `scripts/ui/tabletop.gd` (montes, valores, anúncios e olho), `inspect.gd` (segurar a carta), `notice.gd` e `table_text.gd`; ensaio `demo=mesa`. |
| 29/12/2026 | **Tela de opções principal = O oponente mostra**, com a engrenagem no canto do título. "Mão de assuntos" e "Folha corrida" foram descartadas. |
| 29/12/2026 | **Ritmo do combate = Só na hora:** o ícone parecia um botão de pausa e distraía, e saiu da mesa. Três palavras (Esperar, Pular, Escolher) aparecem acima do "Lutar" só quando você tem uma carta ou nenhuma no campo. "Pausar" passou a se chamar "Esperar". "Sai da mesa" e "Ampulheta" foram descartadas. |
| 29/12/2026 | **Pausa no jogo:** Reiniciar e Sair pedem um segundo toque ("Certeza?"), o Voltar do Android abre a pausa e, com ela aberta, continua, e sair do aplicativo pausa sozinho. O botão Opções saiu da mesa. |
| 29/12/2026 | **Magias = Cartas**, escolhido pelo criador entre três propostas; Grimório e Colunas foram descartadas. Nada fica fixo na tela além de uma estrela nas magias que servem agora. **Ler antes de usar:** segurar uma magia da mão a traz para perto, com o que ela faz, quando serve e se dá para usar, ou o que falta. **Quadro:** tocar no painel de qualquer um dos dois abre as dez magias, as dele em cima e as suas embaixo; tocar numa a lê. "Última" marca a última que cada um usou, contando o Monstro e a Magia Numeral. **Efeitos em vigor:** abaixo do Registro, na cor de quem lançou, com quanto duram; os que já estão escritos numa carta (Fúria Selvagem, Tiro Certeiro) não se repetem ali. As duas escolhas (o que "Última" conta e o que fica fora da lista) foram confirmadas pelo criador em 29/12/2026. As magias do oponente nunca se acendem: o original fazia isso conforme a mão oculta dele. Como as outras telas, o quadro só abre quando o jogo espera por você e fecha se o oponente usar uma magia. Código em `scripts/ui/spells.gd` e `spell_facts.gd` (`demo=quadro`). |
| 23/12/2026 | O círculo rotatório de runas não foi usado no anúncio e ficou guardado para uso futuro: [prompt do círculo arcano](prompts/circulo-arcano.md). |
| 02/01/2027 | **Glacial, dois lançamentos (ideias do criador):** um usa o nariz como **taco de sinuca**. O outro, o giratório, é uma **tacada de beisebol**: o nariz é o taco e as 4 bolinhas de neve da boca são as mãos que o seguram. A tacada tem preparação, um largo arco completo que usa a perspectiva a favor e o rastro smear do Motion Lens; mãos e taco terminam bem à direita dos olhos, nunca em cima deles; os olhos têm bastante expressão e movimento. **O beisebol foi aprovado pelo criador em 02/01/2027**; a sinuca está em protótipo e aguarda o julgamento dele. |
| 02/01/2027 | **Glacial, animação de ataque (ideia do criador):** as 4 bolinhas da boca formam o **cabo** e o nariz é a **ponta de uma lança**, que espeta o jogador. O criador pediu 3 interpretações: **justa** (galopa e espeta), **dardo** (arremessa, crava e puxa de volta) e **Pinóquio** (o nariz cresce pedra a pedra e dispara). **As três foram aprovadas pelo criador em 02/01/2027.** As três ficam no personagem ao mesmo tempo: a cada ataque, um valor aleatório decide qual animação toca. |
| 02/01/2027 | **Nariz do Glacial precisa de volume 3D:** o criador viu que o cone é um desenho plano, e não um prisma. Corrigido no protótipo no mesmo dia: virou um cone 3D com a mesma cara de frente, usado nas três lanças aprovadas. Fonte: `prototypes/visual_base/tools/glacial_blender/corpo.py`. |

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

P-01 e P-02 foram respondidas em 22/12/2026, assim como a parte da P-10 sobre carta Trancada (ver [Mudanças em relação ao original](#mudanças-em-relação-ao-original)). De P-03 a P-12, nenhuma afeta Mago, Besta ou Anjo entre si. A P-15 (o efeito de Monstro é anunciado, sem reação) foi respondida em 25/12/2026. A P-13 (arrastar a magia até o alvo continua valendo) e a P-14 (o aviso com timer é a Pausa após magias) foram respondidas no mesmo dia.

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
