# Magispelll: o que falta para ser comercial, arcade e infinito

28/12/2026

O Neo Magispelll tem um duelo pronto nas regras e forte na imagem, mas ainda não é um produto: a pessoa só joga de Mago, nada se acumula entre partidas e não existe aplicativo para instalar.

| Meta | Já existe | O que mais falta |
| --- | --- | --- |
| Duelo completo | Regras, IA e os 20 efeitos de 4 personagens | Escolher o personagem, pausar, tela de resultado, tutorial, música |
| Arcade | Partidas de 4 a 7 minutos, sem contar o tempo de pensar | Pontuação, recorde e dificuldade que sobe |
| Infinito | Um motor que serve de base | Toda a Expedição: relíquias, chefes, encantamentos e salvamento |
| Comercial | Godot já compatível com a exigência do Android | Gerar o aplicativo, testar em celular, cadastro na loja, forma de cobrar |

## O jogo original

O original é um duelo de cartas 1 contra 1 completo nas regras e vazio fora da partida: nada se acumula além de vitórias e derrotas. Roda no navegador e em um executável de Windows (v0.8888888.57).

**Como se joga.** Cada jogador escolhe um personagem, arma 3 espaços de campo e disputa combates às cegas. Cada turno tem Compra, Estratégia e Combate. Vencer 2 combates na mesma fase tira 1 das 3 vidas do oponente.

| Área | O que existe | Limite |
| --- | --- | --- |
| Personagens | 8, com 5 efeitos cada (J, Q, K, Monstro e Magia Numeral): 40 no total | Todos liberados desde o início |
| Modos | Contra a IA, 2 pessoas no mesmo aparelho e Espectador | Online aparece como “Em breve” e não existe |
| Variantes | Cartas Monstro, Fusão, Towers, Spotlight e Reações | Escolhidas à mão; nada as sorteia |
| Baralhos | Comum (52 ou 54 cartas) e temático (62) | Um só baralho, dividido pelos dois jogadores |
| IA | Joga com os 8 personagens e não olha cartas ocultas | Um nível de dificuldade; só a velocidade muda |
| Ajuda | Regras com busca, fichas, inspeção de carta e log | O tutorial existe em arquivo, mas nenhuma tela o abre; há textos que contradizem as regras |
| Depois da partida | Revanche e estatísticas por personagem | “VITÓRIA!” aparece mesmo quando a pessoa perde |
| Som | 50 efeitos | Sem música: o botão existe e não faz nada |
| Idioma | Português | Textos escritos direto no código |

Não há campanha, pontuação, recorde, desbloqueio, relíquia, chefe, desafio diário nem partida salva. O que muda de uma partida para outra é o embaralhamento, o confronto e as variantes que a pessoa liga.

## Original × Neo

O Neo já superou o original em imagem e perdeu quase tudo o que ficava em volta da partida. As regras do duelo estão prontas e testadas: 1.819 verificações, nenhuma falha em 28/12/2026.

| Item | Original | Neo hoje |
| --- | --- | --- |
| Visual | 2D, para mouse | Mesa 3D para celular, oponentes animados e efeito próprio em cada magia |
| Personagens no jogo | 8 | 4: Mago, Besta, Anjo e Mosqueteiro |
| Personagens que a pessoa pode usar | 8 | 1: o Mago |
| Modos | 3 | 1: contra a IA |
| Variantes | 5, escolhidas na tela | Reações no menu; Cartas Monstro sempre ligadas. Fusão, Towers e Spotlight não existem |
| Personalização | Nenhuma | 8 abas de efeitos, todos liberados |
| Regras e fichas | Sim | Só um Glossário de 8 palavras |
| Fim de partida | Vitória, revanche e estatísticas | Tela de fim com resumo, Revanche e volta ao título |
| Som | 50 efeitos | 8 efeitos, sem música nem volume |

## O que falta para o duelo ficar completo

O duelo é a base de qualquer modo novo, e hoje falta a ele quase tudo que cerca a mesa.

**Jogar com os outros personagens**

- A pessoa só joga de Mago. Falta a tela de escolha e o toque para usar as magias de Besta, Anjo e Mosqueteiro.
- O Mago não pode ser oponente: ele não tem modelo nem gestos.
- Palhaço, Piromante, Druida e Glacial ainda não existem no Neo.

**Controlar a partida**

- Não há pausa, desistir, reiniciar nem voltar ao título. Pelo padrão do Godot, o botão Voltar do Android fecha o jogo.
- A tela de fim já existe (Mesa Erguida). Faltam o som da derrota e ligar o botão Escolher Personagens.
- Fechar o aplicativo perde a partida.

**Entender o jogo**

- Não há tutorial, regras nem fichas. Com as opções padrão, nada na tela explica o que J, Q, K e Coringa fazem.
- Faltam na mesa itens que o GDD pede: abrir o Cemitério, contar o baralho, ver quem vira primeiro, efeitos em vigor e o registro de jogadas.

**Som**

- Não há música, volume nem mudo.
- O GDD pede um som próprio para cada magia. Hoje os 20 efeitos dividem os mesmos 8 sons.

**Equilíbrio**

- Em 2.400 partidas de IA contra IA, a Besta venceu 77%, o Anjo 57%, o Mosqueteiro 34% e o Mago 33%. O teste mede também o quanto a IA sabe usar cada um, mas a distância é grande.

**Defeitos encontrados nesta leitura**

- O Cemitério não é limpo entre partidas: a segunda começa com 12 cartas da anterior na mesa.
- O Glossário explica Fusão e Spotlight, que não existem no Neo.
- O Mosqueteiro ainda não tem golpe próprio e usa o Coração.
- O GDD ainda diz que o Mosqueteiro está sem magias; as 5 já funcionam.

## O que falta para ser arcade

O Neo não tem hoje nenhum dos traços que costumam definir um arcade: pontuação, recorde e dificuldade que sobe. Já está definido que a Expedição guarda três recordes: pontuação, batalhas vencidas e o maior valor que uma carta alcançou, contando Torre e Spotlight. O resto do sentido de “arcade” segue em aberto. A tabela usa a [definição corrente](https://gamedesignskills.com/game-design/arcade/) só como referência.

| Traço | Neo hoje | O que falta |
| --- | --- | --- |
| Partida curta (2 a 5 minutos, na referência) | De 3min45 a 6min37 em três partidas automáticas, jogadas sem pausa para pensar. Com uma pessoa, demora mais | Medir com pessoas e poder acelerar ou pular as animações |
| Entrar rápido | Partida Rápida e Novo Jogo levam ao mesmo lugar: a tela de efeitos, antes de toda partida | Um caminho direto para jogar |
| Dificuldade que sobe | Um nível de IA. Ela já tem 18 ajustes internos, sem uso no jogo | Curva de dificuldade e implementação (já definido: o oponente joga melhor e ganha relíquias) |
| Pontuação | Não existe | O valor de cada ponto: combate vencido, vida tirada e batalha sem perder vida |
| Recorde | Nada é guardado além das opções | Gravação no aparelho e a tela dos três recordes |
| Placar entre pessoas | Não existe | Um serviço online, se você quiser placar |
| Fácil de aprender | Sem tutorial | Uma primeira partida guiada |

## O que falta para ser infinito

Infinito, aqui, é cada tentativa ser diferente e seguir até a pessoa perder. Hoje só mudam o embaralhamento e o oponente, e nenhuma partida se liga à seguinte.

A direção já descrita é a **Expedição**: relíquias passivas que se acumulam, encantamentos em cartas, chefes, conquistas e personagens secretos. Nada disso está no GDD nem no código.

### O que já foi definido para a Expedição

Estas definições vêm da auditoria do Neo feita no ChatGPT, que resume uma conversa anterior, e das respostas dadas em 28/12/2026. A última coluna mostra o que ainda não está definido.

| Definição | Neo hoje | Detalhe que falta |
| --- | --- | --- |
| Relíquias passivas, que se acumulam | Não existem | Lista de relíquias e limite de acúmulos |
| Encantamentos em cartas individuais | Não existem | Lista, e o que ocorre ao trocar, descartar e reembaralhar a carta |
| Chefes com relíquias e equipamento próprios | Não existem | Quais chefes, e se a pessoa ganha a relíquia deles |
| Relíquia Congelamento Glacial: mais alvos a cada acúmulo; no terceiro, −2 nas cartas congeladas do oponente | O estado Congelada está no GDD, mas não no motor | Quantos alvos por acúmulo e se o −2 vale para a Magia Numeral |
| Conquista Glacinata | Não existe | Como se ganha e o que libera |
| Elenco inicial: Mago, Anjo e Mosqueteiro | Os três existem, mas só o Mago é jogável | Nada: falta poder jogar de Anjo e de Mosqueteiro |
| Personagens secretos: Bardo, Assassino e Artesão | Não existem | As 5 magias de cada um |
| Batalhas secretas, com regras convencionais | Não existem | Como aparecem e o que liberam |
| Compra dos personagens secretos | Não existe | Preço, e se também dá para liberar jogando |
| 5 revives por dia, custando 1, 2, 3, 4 e 5 anúncios (15 no total) | Não existem | Com quantas vidas e em que ponto a pessoa volta |
| Modo Normal com todos os personagens regulares | 4 dos 8 existem e 1 é jogável | Nada: falta construir |
| Recordes: pontuação, batalhas vencidas e maior valor de uma carta, com Torre e Spotlight | Nada é guardado; Towers e Spotlight não existem | Nada: falta construir |
| Dão pontos: vencer combates, tirar vidas e terminar a batalha sem perder vida | Não existe pontuação | Quanto vale cada um |
| Dificuldade sobe com o oponente jogando melhor e ganhando relíquias | Um nível de IA; relíquias não existem | A curva de progressão |
| Sistema de conquistas, com 80 no total por ora | Não existe | A lista das 80 e o que cada uma libera |

### O que o motor já permite

| Peça | O que o motor já permite | O que falta |
| --- | --- | --- |
| Tentativa (várias batalhas ligadas) | Partidas isoladas | Começo, caminho sem fim e o que passa de uma batalha para outra |
| Relíquias | Avisa cada acontecimento, mas só depois do fato | Gatilhos que mudem uma compra, um valor ou um dano, e as regras de acúmulo |
| Encantamentos | Cada carta tem identidade própria | Um efeito que sobreviva ao descarte; hoje ele apaga os marcadores |
| Chefes | Vidas diferentes por jogador, se alteradas depois de criar a partida | Regras e baralho por jogador; o painel só desenha 3 corações |
| IA para tudo isso | Joga com os 4 personagens | Entender relíquias e baralhos alterados; ela supõe 4 cópias de cada número |
| Sorteio da tentativa | Semente por partida, com repetição exata | Uma semente para a tentativa inteira |
| Sair e voltar | Refaz a partida a partir das jogadas | Gravar em arquivo, guardar o sorteio da IA e remontar a mesa |
| Conquistas e desbloqueios | Nada | Todo o sistema, as 80 conquistas e o que vem fechado no começo |

O motor atual serve de base: regras, IA e tela estão separadas. O maior trabalho técnico são os gatilhos das relíquias, porque quase todo o resto se apoia neles.

### Como encaixar no código

A mesma auditoria recomenda manter o projeto atual e fazê-lo crescer em seis pontos.

1. **Um só motor.** A Expedição configura a batalha e o `MatchEngine` continua decidindo as regras. Um segundo motor duplicaria tudo.
2. **Um sistema único de efeitos.** Cada efeito tem gatilho, condição, alvo, duração, acúmulo e origem. Relíquias, encantamentos, chefes e personagens usam o mesmo.
3. **Estado da campanha separado do estado da partida.** Ele guarda relíquias, progresso, desbloqueios e conquistas.
4. **Encantamento preso à carta física.** Ele precisa de regra para troca, descarte e reembaralhamento.
5. **Tela dividida em partes.** O `main.gd` passou de cerca de 2.259 linhas em 25/12 para 3.637 em 28/12 e concentra menus, toque e animação.
6. **Salvamento, anúncios e compras como serviços à parte,** sem tocar no motor.

### Quanto conteúdo outros jogos de cartas têm

| Jogo | Conteúdo | Preço (App Store dos EUA) |
| --- | --- | --- |
| [Balatro](https://apps.apple.com/us/app/balatro/id6502453075) | [150 curingas](https://balatrowiki.org/w/Jokers), [28 chefes](https://balatrowiki.org/w/Blinds_and_Antes), 8 dificuldades, modo sem fim | US$ 5,99 |
| [Slay the Spire](https://apps.apple.com/us/app/slay-the-spire/id1491530147) | 4 personagens, mais de 350 cartas e 200 itens, [20 dificuldades](https://slaythespire.wiki.gg/wiki/Ascension) | US$ 6,99 |
| [Pirates Outlaws](https://apps.apple.com/us/app/pirates-outlaws/id1442776789) | 16 heróis, 200 relíquias, mais de 60 chefes | US$ 0,99 e compras |
| [Meteorfall: Journey](https://apps.apple.com/us/app/meteorfall-journey/id1269922212) | 6 heróis, mais de 150 cartas, 7 chefes, desafio diário | US$ 3,99 |

O Neo tem 4 personagens, nenhuma relíquia e nenhum chefe. Meteorfall mostra que dá para vender com bem menos do que Balatro: a série rendeu [mais de US$ 1,1 milhão líquido](https://slothwerks.substack.com/p/bramble-royale-steam-launch-retro) desde 2017.

## O que falta para vender

O Neo ainda não gera um aplicativo de Android e nunca foi medido em um celular. Esses são os dois primeiros bloqueios.

### Para publicar no Google Play

| Exigência | Situação do Neo |
| --- | --- |
| [Android 16 (API 36)](https://support.google.com/googleplay/android-developer/answer/11926878) e pacote AAB assinado | O Godot 4.7.2 já mira a API 36. Faltam o Android SDK neste PC, a configuração de exportação, o nome do pacote e a chave de assinatura |
| [Páginas de memória de 16 KB](https://developer.android.com/guide/practices/page-sizes), obrigatórias em atualizações a partir de 01/02/2027 | Só dá para testar com o aplicativo gerado |
| [Conta de US$ 25](https://support.google.com/googleplay/android-developer/answer/6112435), paga uma vez | Não sei se você já tem |
| [Teste fechado com 12 pessoas por 14 dias seguidos](https://support.google.com/googleplay/android-developer/answer/14151465), para conta pessoal criada depois de 13/11/2023 | Depende do tipo e da data da conta |
| [Política de privacidade](https://support.google.com/googleplay/android-developer/answer/10144311), na loja e no jogo | Não existe |
| [Segurança dos dados](https://support.google.com/googleplay/android-developer/answer/10787469), público-alvo e [classificação etária](https://support.google.com/googleplay/android-developer/answer/9859655) | A preencher no cadastro |
| Ícone, abertura e material da loja | O ícone é provisório, com as letras NM |

### Para funcionar bem no celular

- Medir quadros por segundo, memória, calor e bateria em aparelhos reais. As cartas sozinhas ocupam cerca de 62 MB de memória por fonte carregada (cálculo).
- Salvar quando o aplicativo vai para o fundo e tratar o botão Voltar.
- Respeitar o recorte da câmera; os painéis ficam colados ao topo.
- Criar opções de qualidade e as de desligar tremor, clarão e partículas, que o GDD promete.
- Receber relatórios de erro. Hoje ninguém saberia que o jogo travou no aparelho de um comprador.
- Traduzir, se for vender fora do Brasil. Todos os textos estão fixos em português no código.

### Direitos e licenças

- Nem o original nem o Neo dizem quem é o dono do código, e o original tem trabalho de mais de uma pessoa. Convém um acordo escrito antes de vender.
- O repositório do Neo é público e sem licença.
- O jogo precisa mostrar os créditos do [Godot](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html) e das 4 fontes. Não existe tela de créditos.
- Os 8 sons atuais são livres para uso comercial. Cinco sons do original (Mosqueteiro K e Q, Palhaço J, Q e K) não têm licença conhecida e não devem vir para o Neo.
- Falta registrar a origem de dois arquivos: `noise.png` e `besta.glb`.

### Lei brasileira

O [ECA Digital](https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm) vale desde 17/03/2026 e proíbe caixas de recompensa pagas em jogos que menores provavelmente acessem. Comprar um personagem específico não é sorteio. Pagar por uma relíquia sorteada seria. A lei também proíbe usar o perfil de menores para anúncios, o que afeta reviver assistindo a vídeos. Um advogado deve confirmar os dois pontos.

### O que muda conforme a cobrança

| Modelo | Exemplo | O que o Neo precisaria |
| --- | --- | --- |
| Pago uma vez | Balatro | Nenhuma integração dentro do jogo |
| Grátis para testar, com desbloqueio | [Card Crawl](https://apps.apple.com/us/app/card-crawl/id950955524) (US$ 4,99) | Compras: há um [complemento oficial do Godot](https://github.com/godot-sdk-integrations/godot-google-play-billing) |
| Grátis com anúncios para reviver | Direção já descrita: até 5 por dia, custando de 1 a 5 anúncios | Anúncios: há um [complemento ativo para o 4.7](https://github.com/poingstudios/godot-admob-plugin), mais consentimento e proteção de menores |

No Brasil, o Google fica com [15% do primeiro US$ 1 milhão por ano](https://support.google.com/googleplay/android-developer/answer/112622). A Apple cobra [10% da maioria, mais 5% pelo pagamento dela](https://www.apple.com/newsroom/2026/06/apple-announces-changes-to-ios-in-brazil/). O iPhone exige ainda [um Mac](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html) e US$ 99 por ano.

## O que depende do quê

```mermaid
flowchart TD
    subgraph F1["Frente 1 — Duelo e Expedição"]
        D["Duelo completo<br/>Escolher personagem, pausa, fim de partida<br/>Tutorial, som e equilíbrio"]
        DE["Decisão: regras da Expedição<br/>O que é arcade, relíquias, chefes, elenco<br/>Escrita no GDD"]
        M["Motor da tentativa<br/>Gatilhos das relíquias, regras por jogador<br/>Semente e salvamento da tentativa"]
        C["Conteúdo da Expedição<br/>Relíquias, encantamentos, chefes<br/>Personagens, dificuldade, conquistas"]
        D --> DE --> M --> C
    end

    subgraph F2["Frente 2 — Celular e Loja"]
        CL["Jogo rodando no celular<br/>Gerar o aplicativo e medir em aparelho<br/>Salvar, botão Voltar, segundo plano"]
        DC["Decisão: como cobrar<br/>Pago, desbloqueio ou anúncios<br/>Público com ou sem menores"]
        I["Compras ou anúncios, se houver<br/>Complementos prontos para o Godot 4.7<br/>Consentimento e proteção de menores"]
        CA["Cadastro na loja<br/>Conta, privacidade, classificação etária<br/>Direitos, créditos, ícone, imagens"]
        CL --> DC --> I --> CA
    end

    T["Teste fechado<br/>12 pessoas por 14 dias seguidos<br/>Obrigatório em conta pessoal nova"]
    L["Lançamento"]

    C --> T
    CA --> T
    T --> L

    classDef decision stroke-width:2.5px
    class DE,DC decision
```

*Ordem do trabalho · o que depende do quê — duas frentes podem começar já; as duas decisões (`Decisão: regras da Expedição` e `Decisão: como cobrar`) travam o resto.*

Completar o duelo e pôr o jogo no celular não dependem das regras da Expedição nem da cobrança. As caixas destacadas são suas.

## Decisões que só você pode tomar

As perguntas sem marcação abaixo ainda aguardam decisão.

**O jogo**

- O que “arcade” significa para o Magispelll?
- [x] A Expedição tem um fim, ou segue até a pessoa perder?
  - **Respondido (28/12/2026):** segue até a pessoa perder.
- A Expedição começa com Mago, Anjo e Mosqueteiro. O trio do GDD (Mago, Besta e Anjo) continua valendo para outro modo?
- [x] O Pistoleiro é o Mosqueteiro?
  - **Respondido (28/12/2026):** sim, são o mesmo personagem.
- Palhaço, Piromante, Druida e Glacial entram antes do lançamento?
- Bardo, Assassino e Artesão entram antes do lançamento?
- Towers e Spotlight contam para o recorde da Expedição. A Fusão também volta?
- Na relíquia do Glacial, o −2 do terceiro acúmulo muda o número da carta também para a Magia Numeral?
- A Proteção Divina do Anjo bloqueia a Rajada Reveladora do Mosqueteiro? É a pendência P-03 do GDD, e os dois já estão no jogo.
- Que diferença de vitórias entre personagens você aceita?

**A venda**

- Como o jogo cobra?
- O público inclui menores de 18 anos?
- Sai só no Android, ou também no iPhone e no PC?
- Em que idiomas?
- Quem é o dono do jogo, e em nome de quem fica a conta da loja?

## Fontes

- **Original:** código de `Ziaker/magispelll`, commit `b707d90` (26/09/2026).
- **Neo:** código de `Ziaker/neo-magispelll`, commit `19c36a6` (28/12/2026), e o GDD. A auditoria do ChatGPT leu o commit anterior, de 25/12/2026.
- **Medições do Neo (28/12/2026), numa cópia do projeto:** a suíte de testes; 200 partidas de IA em cada um dos 12 confrontos; três partidas completas automáticas, uma contra cada oponente. O jogo não foi testado em um celular.
- **Lojas, leis e outros jogos:** páginas ligadas no texto, consultadas em 28/12/2026. Os preços são dos Estados Unidos e podem ter promoção de fim de ano.
