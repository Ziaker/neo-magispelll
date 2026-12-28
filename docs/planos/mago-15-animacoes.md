# Mago: planejamento das 15 animações, do zero

25/12/2026, terceira versão. **Proposta, nenhuma ideia aprovada e nenhum gesto refeito.** A versão de `docs/art-previews/mago-quinze-gestos-2026-12-25` foi recusada pelo criador. O que ele disse, na ordem:

- "Não parecem ter 1 pingo de qualidade semelhante às outras, não parece que mudou absolutamente nada."
- "Comparado ao Anjo, que é de alta qualidade, ele não é completamente 2D, ele usa de ângulos e perspectiva, coisa que o Mago não tá usando. Eu queria que fosse mais amplo. Não parece que usou bem o Motion Lens."
- Sobre o primeiro ensaio do corpo: "não é pra absolutamente tudo ser perspectiva ou 3D, você exagerou, mas de resto está bom, só não queria que fosse 100% 3D assim."
- Sobre o segundo ensaio (`mago-corpo-dose-2026-12-25`): "eu não gostei do resultado do mago, faça as melhorias."

**Quarto ensaio, julgado em 25/12/2026: "o golpe n tem sentido nenhu, de resto aprovo tudo".** Aprovadas: pula, gargalha, susto, vira olho, vira serpente e derrete. O golpe volta: `docs/art-previews/mago-ritmo-2026-12-25`. Ele aceitou ("sim") cortar cada história para uma ideia principal, com menos movimentos, mais longos e ligados um no outro. Movimentos de 0,3 a 0,7 s que começam antes de o anterior acabar, sem pausas inseridas. Medido: cada movimento dura perto de 0,43 s (era 0,27; o Anjo, 0,65).

**Terceiro ensaio, substituído pelo quarto:** `docs/art-previews/mago-atuacao-2026-12-25`, sete atuações. Primeira reação dele: "pq o personagem parece estar na velocidade 1.5x". A gravação está certa (60 quadros por segundo); a causa é a animação: cerca de 2,4 arrancadas por segundo contra 1,4 do Anjo, e cada movimento dura perto de 0,27 s contra 0,65 s. O que faltava no segundo e entrou neste: história em cada trecho, trocas de pose em 4 a 7 quadros, peças que chegam em tempos diferentes, pausas para ler e o squash e stretch da Motion Lens, escolhido batida por batida.

## Por que falhou

**1. O chapéu é um recorte de frente.** A auréola do Anjo é um aro de verdade no espaço: deitada parece uma linha, de pé vira um círculo, e gira inteira. A copa e a aba do Mago são folhas quase planas. Se viram de lado, só estreitam, como papelão. Não existe boca redonda, lado de baixo, topo nem costas.

| Quanto a peça principal tomba no espaço | Anjo (auréola) | Mago recusado (chapéu) |
|---|---|---|
| Gestos que passam de 50 graus | 11 de 15 | nenhum |
| Maior tombo | 448 graus (Atacar) | 29 graus (Receber dano) |
| Volta completa do corpo | sim (Lançar 2) | não |

No Atacar o Mago até avança para a tela, mas como folha de frente: só aumenta de tamanho.

**2. Nada se transforma.** A auréola vira boca, olho e portal. O Mago era sempre o mesmo chapéu curvando.

| Quanto a silhueta se afasta do Parado (média por gesto) | |
|---|---|
| Anjo | 0,41 a 0,72 |
| Mago antigo | 0,28 a 0,38 |
| Mago recusado | 0,32 a 0,49 |

**3. Amplitude só de lado.** O Mago ocupa na tela quase a mesma área que o Anjo. A falta de amplitude vem de poses parecidas entre si, não do tamanho.

**4. A Motion Lens só deu nota no fim.** Ela mediu defeitos e squash depois do gesto pronto. A criação de squash, a de smear, a comparação de ritmo com vídeo e a escolha do ângulo mais claro ficaram sem uso.

## O que não muda (já decidido)

**Decidido em 25/12/2026:** no meio do gesto o chapéu pode virar outra coisa (olho, canhão, serpente, poça) e volta a ser chapéu no fim. Palavras do criador: "sim pode".

Ícone parado = Chapéu, com 3 figuras: copa com cauda, aba, estrela. A aba é a boca, a cauda é um tentáculo vivo, a estrela é uma criatura à parte. 60 quadros por segundo, efeitos contidos, Blender MCP com Motion Lens. Todo gesto sai do Parado e volta a ele. A câmera fica parada, como no Anjo.

## A dose de 3D (proposta, em julgamento)

O Anjo é quase todo desenho plano. Só a auréola vira no espaço. O Mago passa a seguir a mesma proporção:

| Dose | O que acontece | Onde |
|---|---|---|
| Plano | copa, cauda e estrela são desenho: curvam, esticam, amassam e mudam de forma | na maior parte do tempo, em todos os gestos |
| Só a aba | a aba vira como a auréola: de perfil, deitada ou de frente; a copa continua plana | quando a ideia pede boca, olho, portal ou chão |
| Perspectiva inteira | a copa também vai ao fundo ou vem à tela | um golpe curto, só no Atacar |

O corpo com volume continua por baixo e parado é o mesmo ícone. Só não se exibe o tempo todo.

## As 15 ideias, com a dose de cada uma

**Dia a dia**
1. **Parado.** Boceja com a aba, a estrela entra sem querer e ele a engole. O caroço sobe pela copa, e a ponta a cospe. *Plano.*
2. **Pensando.** A copa afina num "?", com a estrela de ponto; vira "!", e murcha. *Plano.*
3. **Susto.** A copa dispara para o alto. A aba fica de frente, em O. A estrela se esconde atrás da copa. *Só a aba.*

**Lançamentos**
4. **Lançar 1, estilingue.** A ponta puxa a própria copa para trás, estica até tremer e solta, disparando a carta. *Plano.*
5. **Lançar 2, carrossel.** A aba gira como um disco embaixo da copa, e a carta sai na tangente. *Só a aba.*
6. **Lançar 3, chicote.** A copa afina, faz um laço no ar e estala a carta. *Plano.*

**Batalha**
7. **Atacar.** A aba se solta e fica de frente: é o círculo arcano. A copa recua lá no fundo do anel e o atravessa num bote. *Perspectiva inteira, só no bote.*
8. **Receber dano.** A pancada o dobra ao meio e o vira do avesso, como guarda-chuva no vento. Desvira num estalo. *Plano.*
9. **Venceu.** Gargalha com a aba de boca, a copa sacudindo em cima. Depois tira o chapéu numa reverência. *Plano.*
10. **Perdeu.** Derrete numa poça no chão. A estrela puxa a ponta como fio, ela escapa; na segunda vez ele se levanta. *Só a aba.*

**Magias**
11. **J, Revelação Forçada.** A copa vira serpente e cruza a mesa até a mão do oponente; volta com uma carta laçada, mostra a face e a devolve. *Plano.*
12. **Q, Substituição Arcana.** A copa salta, e a aba se abre como a boca de um caldeirão. Uma carta mergulha, a estrela mexe pela borda, sai outra. *Só a aba.*
13. **K, Destruição de Reforço.** Deita de lado e vira canhão. Sete estrelas saem uma a uma, com coice; a última é a própria estrela, contrariada. *Plano.*
14. **Monstro, Ilusão Arcana (copia um valor).** Estica para os lados até se partir em dois chapéus iguais, cada um com uma estrela. Os dois se estranham e se fundem. *Plano.*
15. **Numeral 9-9-9, Visão Arcana.** A aba abre como pálpebra num olho enorme, com a estrela de pupila e a copa de sobrancelha. O olho varre a mão do oponente e pisca. *Só a aba.*

Os gestos valem nos dois sentidos, para quando o Mago é o jogador e quando é o oponente.

## Como a Motion Lens entra, do começo ao fim

| Quando | O que faz |
|---|---|
| Antes de animar | lê o ritmo dos vídeos do Anjo: quanto dura cada pose, onde ele segura e onde explode |
| Nas poses | silhuetas pela câmera, para ver se cada pose se lê sozinha |
| No movimento | trilhas da ponta, da aba e da estrela, para os arcos ficarem largos e sem quina |
| No impacto | cria o squash e stretch nas batidas (força 1, já escolhida pelo criador) |
| No instante mais rápido | pode criar smear rasgado; o visual dele ainda espera o julgamento do criador, então só entra se ele quiser |
| No fim | compara o ritmo com o mesmo gesto do Anjo e procura defeitos |

Nota da Motion Lens não conta como qualidade.

## Etapas, com parada para o criador julgar

1. **Ideias.** Ele corta, troca ou aprova cada uma das 15.
2. **O corpo.** Primeiro ensaio (`docs/art-previews/mago-corpo-volume-2026-12-25`): 3D demais, o resto ele achou bom. Segundo ensaio, na dose acima: `docs/art-previews/mago-corpo-dose-2026-12-25`, recusado. Terceiro, com atuação: `docs/art-previews/mago-atuacao-2026-12-25`, parecia acelerado. Quarto, mais calmo: `docs/art-previews/mago-ritmo-2026-12-25`: ele aprovou tudo menos o golpe ("n tem sentido nenhu"). De três golpes novos (`docs/art-previews/mago-golpe-2026-12-25`), ele escolheu a estrela: "estrela aprovado" (25/12/2026). Código em `prototypes/visual_base/tools/mago_volume` (`cenas.py`).
3. **Poses.** Uma folha com a imagem principal de cada gesto, ao lado do Anjo: `docs/art-previews/mago-poses-2026-12-25`. **"aprovado" (25/12/2026): as 15 ideias ficam, nenhuma cortada nem trocada.** O acabamento dos dez rascunhos ainda falta. Cinco vêm dos ensaios que ele aprovou (Susto, Atacar, Venceu, Perdeu, Numeral). Os outros dez são rascunhos em movimento (`quinze.py`; carta e estrelas extras em `pecas.py`; folha em `folha.py`). Mudou em relação à lista acima: Atacar é a estrela arremessada; no Q o chapéu fica de ponta-cabeça e é o próprio caldeirão; no K a aba é a roda e a cauda é o pavio; no Receber dano ele é jogado para trás, com a aba do avesso. O "pula" aprovado ainda não tem lugar nos 15.
4. **Três gestos-piloto:** Parado, Atacar e Q. Os outros 12 esperam o julgamento destes.
5. **Os outros 12,** em três blocos: dia a dia e lançamentos; batalha; magias.
6. **Página final** com as 15, à esquerda grande e à direita na partida.

## O que barra um gesto antes de chegar ao criador

- Há mais 3D do que no mesmo gesto do Anjo.
- A copa aparece em perspectiva fora do golpe do Atacar.
- Uma peça virada parece folha de papelão.
- A pose principal, só em silhueta, não diz o que é.
- A silhueta muda menos que a do mesmo gesto do Anjo.
- Parece o gesto da versão recusada ou da antiga, ou repete a ideia de outro.
- Falta começo, virada e desfecho, ou a estrela só acompanha.
- Conta a regra da carta errado, ou não se lê no tamanho do celular.

## Cuidados

- O Blender é dividido com outra conversa (gestos do Mosqueteiro): trabalhar em cena própria e retirá-la ao fim de cada passo.
- O PC tem 8 GB: um processo pesado por vez.
